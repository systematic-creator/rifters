--!strict
-- Gamepad navigation for every panel and popup (Roblox console guidelines: reach every
-- button with the four directions, A = select, B = back).
-- GUI selection (GuiNavigationEnabled / AutoSelectGuiEnabled) is off during gameplay so
-- the D-pad can toggle the flashlight, drop and open settings; it turns on with a panel.
--   * Nav.open(id, ...) puts a panel on the focus stack (shared/Focus.luau, tested): the
--     controller's selection (GuiService.SelectedObject) jumps into it, it can trap the
--     selection inside (SelectionGroup + SelectionBehavior = Stop), and the hint bar shows
--     "A Select / B Back".
--   * B (ButtonB) closes the top panel (its onClose hides it) and the selection goes back to
--     what was selected before (or the same row, if that button was rebuilt meanwhile).
--   * Selection only moves while a controller is the input; keyboard and touch just keep
--     the stack so the same code runs everywhere.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Controls = require(Shared:WaitForChild("Controls"))
local Focus = require(Shared:WaitForChild("Focus"))
local InputMode = require(Shared:WaitForChild("InputMode"))

local Device = require(script.Parent.Device)
local Hints = require(script.Parent.Hints)

local Nav = {}

export type Options = {
	root: GuiObject,
	first: (GuiObject | (() -> GuiObject?))?, -- what to select first (default: the first button in `root`)
	onClose: (() -> ())?, -- hide the panel (B calls this)
	trap: boolean?, -- keep the selection inside `root` (modal popups)
	hints: { string }?, -- hint action ids while open (default: select + back)
	returnTo: GuiObject?, -- list the previous selection lives in (reselect the same row after a rebuild)
}

local stack = Focus.new()
local started = false
local prune: () -> () -- drops panels that were hidden without telling Nav (set below)

local function shown(obj: Instance): boolean
	local cur: Instance? = obj
	while cur and cur ~= game do
		if cur:IsA("GuiObject") and not cur.Visible then
			return false
		end
		if cur:IsA("ScreenGui") and not cur.Enabled then
			return false
		end
		cur = cur.Parent
	end
	return cur == game
end

-- Visible, selectable buttons under `root`, in creation order (top to bottom, left to right).
local function selectables(root: Instance): { GuiObject }
	local out: { GuiObject } = {}
	for _, d in root:GetDescendants() do
		if d:IsA("GuiButton") and d.Selectable and shown(d) then
			table.insert(out, d)
		end
	end
	return out
end

function Nav.first(root: Instance): GuiObject?
	return selectables(root)[1]
end

local function indexOf(list: { GuiObject }, obj: Instance): number?
	return table.find(list, obj :: any)
end

local function setSelected(obj: GuiObject?)
	if Device.mode == "gamepad" then
		GuiService.SelectedObject = obj
	end
end

-- True while a controller user is inside a panel: gameplay buttons should step aside so
-- the D-pad and triggers do not fire in the middle of a menu.
function Nav.blocking(): boolean
	prune()
	return Device.mode == "gamepad" and Focus.depth(stack) > 0
end

function Nav.active(): boolean
	prune()
	return Focus.depth(stack) > 0
end

-- While a controller user is in a menu the world must not react: the character stands
-- still and the camera does not turn (the thumbsticks move the selection instead), and
-- world prompts (X to search or pick up) are off so X, A and B only mean the menu.
-- Everything is handed back when the last menu closes, or when the player picks up a
-- keyboard or touch (see applyGuiNavigation). All calls are guarded: failing to freeze
-- must never leave the player unable to move.
local frozen = false
local controlsCache: any = nil
local function playerControls(): any
	if controlsCache then
		return controlsCache
	end
	local player = Players.LocalPlayer
	local scripts = if player then player:FindFirstChild("PlayerScripts") else nil
	local module = if scripts then scripts:FindFirstChild("PlayerModule") else nil
	if not module then
		return nil
	end
	local ok, controls = pcall(function()
		return (require(module :: ModuleScript) :: any):GetControls()
	end)
	if ok and controls then
		controlsCache = controls
	end
	return controlsCache
end

local function setGameplayFrozen(on: boolean)
	if on == frozen then
		return
	end
	frozen = on
	pcall(function()
		ProximityPromptService.Enabled = not on
	end)
	local controls = playerControls()
	if controls then
		pcall(function()
			if on then
				controls:Disable()
			else
				controls:Enable()
			end
		end)
	end
	if on then
		ContextActionService:BindActionAtPriority("EX_MenuCameraLock", function()
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value + 50, Enum.KeyCode.Thumbstick2)
	else
		ContextActionService:UnbindAction("EX_MenuCameraLock")
	end
end

function Nav.frozen(): boolean
	return frozen
end

-- Gameplay keeps the D-pad; a panel borrows it for UI selection. Also drop a leftover
-- SelectedObject when leaving menus so the next D-pad press is not treated as navigation.
local function applyGuiNavigation()
	local enable = InputMode.guiNavigation(Device.mode, Focus.depth(stack) > 0)
	pcall(function()
		GuiService.GuiNavigationEnabled = enable
		GuiService.AutoSelectGuiEnabled = enable
	end)
	setGameplayFrozen(enable)
	if not enable and Device.mode == "gamepad" then
		GuiService.SelectedObject = nil
	end
end

local function entryTarget(entry: Focus.Entry): GuiObject?
	local first: any = entry.first
	local target: GuiObject? = if type(first) == "function" then first() else first
	if target and shown(target) then
		return target
	end
	return Nav.first(entry.root)
end

local function updateHints()
	local top = Focus.top(stack)
	Hints.setOverlay(if top then top.hints else nil)
end

local function focusTop()
	local top = Focus.top(stack)
	if top and Device.mode == "gamepad" then
		task.defer(function()
			if Focus.top(stack) == top then
				setSelected(entryTarget(top))
			end
		end)
	end
end

-- The panel `id` is on top and its content was swapped for another view (a new tab, a faction
-- opened from the list): start again on the first element instead of the same row index.
function Nav.refocus(id: string)
	local top = Focus.top(stack)
	if top and top.id == id then
		focusTop()
	end
end

function Nav.open(id: string, opts: Options)
	local previous = GuiService.SelectedObject
	local at = Focus.find(stack, id)
	local existing = if at then stack.entries[at] else nil
	local prevIndex: number? = if existing then existing.prevIndex else nil
	if not existing and previous and opts.returnTo and previous:IsDescendantOf(opts.returnTo) then
		prevIndex = indexOf(selectables(opts.returnTo), previous)
	end
	Focus.push(stack, {
		id = id,
		previous = previous,
		prevIndex = prevIndex,
		root = opts.root,
		first = opts.first,
		onClose = opts.onClose,
		hints = opts.hints or Controls.ModalHints,
		returnTo = opts.returnTo,
	})
	if opts.trap then
		local r = opts.root
		r.SelectionGroup = true
		r.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
		r.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
		r.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
		r.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
	end
	updateHints()
	applyGuiNavigation()
	focusTop()
end

local function valid(obj: any): boolean
	return typeof(obj) == "Instance" and obj:IsDescendantOf(game) and shown(obj)
end

local function afterClose(entry: Focus.Entry)
	updateHints()
	-- what was selected before, else the same row of the list it was in (rebuilt meanwhile)
	local target: GuiObject? = Focus.restore(entry, valid)
	if not target and entry.returnTo and entry.prevIndex then
		local list = selectables(entry.returnTo)
		local i = Focus.keepIndex(entry.prevIndex, #list)
		target = if i then list[i] else nil
	end
	if target then
		setSelected(target)
	elseif Focus.depth(stack) > 0 then
		focusTop() -- back into the panel below
	else
		setSelected(nil)
	end
	applyGuiNavigation()
end

-- Closes `id` (the top panel when nil) and anything opened above it. runOwn: also call its
-- own onClose (B does; a panel closing itself has already hidden itself).
local function close(id: string?, runOwn: boolean)
	local entry, children = Focus.remove(stack, id)
	if not entry then
		return
	end
	for _, child in children do
		if child.onClose then
			child.onClose()
		end
	end
	if runOwn and entry.onClose then
		entry.onClose()
	end
	afterClose(entry)
end

function Nav.close(id: string)
	close(id, false)
end

-- A panel that got hidden without closing itself through Nav (a server message, a tween, a
-- bug) would keep the stack non-empty: gameplay buttons would Pass forever and the player
-- would be stuck in a dead state. Anything whose root is no longer shown is dropped here.
prune = function()
	local i = 1
	while i <= #stack.entries do
		local entry = stack.entries[i]
		if shown(entry.root) then
			i += 1
		else
			close(entry.id, false) -- also removes the panels opened above it
			i = math.min(i, #stack.entries + 1)
		end
	end
end

-- B: close the top panel. Returns true if there was one.
function Nav.back(): boolean
	prune()
	if Focus.depth(stack) == 0 then
		return false
	end
	close(nil, true)
	return true
end

-- Rebuilds a list (fn clears and refills `container`) and keeps the controller on the
-- same row afterwards instead of losing the selection when its button is destroyed.
function Nav.rebuild(container: GuiObject, fn: () -> ())
	local index: number? = nil
	local sel = GuiService.SelectedObject
	if Device.mode == "gamepad" and sel and sel:IsDescendantOf(container) then
		index = indexOf(selectables(container), sel)
	end
	fn()
	if index then
		task.defer(function()
			local list = selectables(container)
			local i = Focus.keepIndex(index, #list)
			if i and GuiService.SelectedObject == nil then
				setSelected(list[i])
			end
		end)
	end
end

function Nav.start()
	if started then
		return
	end
	started = true
	-- B is bound for good and steps aside (Pass) when nothing is open, so the Roblox menu
	-- and other B uses keep working. Start/Select are never bound (Roblox menu).
	ContextActionService:BindActionAtPriority("EX_Back", function(_name: string, state: Enum.UserInputState)
		if state ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Pass
		end
		if Device.mode == "gamepad" and Nav.back() then
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.ContextActionPriority.High.Value + 100, Enum.KeyCode.ButtonB)
	-- A controller user just woke up with a panel already open: select into it.
	-- Turn GUI navigation off immediately so the D-pad is free from the first frame.
	applyGuiNavigation()
	-- Focus must always sit on a visible element inside the open menu. If the selection is
	-- lost (its button was rebuilt or hidden) or lands outside the top panel, put it back
	-- after a beat (a rebuild gets the first chance to restore the same row).
	local refocus = 0
	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
		if Device.mode ~= "gamepad" or Focus.depth(stack) == 0 then
			return
		end
		refocus += 1
		local token = refocus
		task.delay(0.12, function()
			if token ~= refocus or Device.mode ~= "gamepad" then
				return
			end
			prune()
			local top = Focus.top(stack)
			if not top then
				return
			end
			local cur = GuiService.SelectedObject
			if cur and cur:IsDescendantOf(top.root) and shown(cur) then
				return
			end
			setSelected(entryTarget(top))
		end)
	end)
	Device.onChange(function()
		if Device.mode == "gamepad" and Focus.depth(stack) > 0 and GuiService.SelectedObject == nil then
			focusTop()
		end
		updateHints()
		applyGuiNavigation()
	end)
end

return Nav
