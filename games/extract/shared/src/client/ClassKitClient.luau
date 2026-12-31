--!strict
-- Class combat kit buttons (OT-286, Bible rev 39 D169), raid places only. Sends the Dodge and
-- UseSkill requests (no values but the slot) and shows a small cooldown strip. The server
-- (ClassSkills) decides everything; this only draws what its attributes say:
-- ClassKit, SkillSlots, DodgeReadyAt and SkillReadyAt1..4 (server times).
--
-- The class resource (OT-294, D171): one bar above the strip, labeled with the class's own
-- name (Mana, Valor, Focus ...) and its value in text, so it never relies on colour alone.
-- Charges classes see pips. It only draws ClassResource, ClassResourceMax,
-- ClassResourceName and ClassResourceFamily; a skill the pool cannot pay for is dimmed and
-- shows its cost.
--
-- Inputs (Controls.luau):
--   * Dodge: B on a controller (only in the world: Nav takes B first while a panel is open),
--     C on a keyboard, and a Dodge touch button.
--   * Skills: hold LB, then A / X / B for slots 1 to 3 (A does not jump and X does not open a
--     prompt while LB is held); Q / R / Z on a keyboard; one Skills touch button: tap for
--     slot 1, hold for a short fan with the other open slots.
--   * Vanish swap (OT-486, D319): Vanish sits in slot 3 by default. Hold LB and press RB, press
--     H, or tap "Move Vanish" in the touch fan to move it to slot 2, then 1, then swap it out
--     (the signature skill comes back), then back to slot 3. The server (SetVanishSlot)
--     validates the slot and keeps every cooldown running.
-- Every bind steps aside while a panel is open (Nav.active).
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClassKits = require(Shared:WaitForChild("ClassKits"))
local ClassResources = require(Shared:WaitForChild("ClassResources"))
local Controls = require(Shared:WaitForChild("Controls"))
local Net = require(Shared:WaitForChild("Net"))

local Device = require(script.Parent.Device)
local MobileControls = require(script.Parent.MobileControls)
local Nav = require(script.Parent.Nav)
local Ui = require(script.Parent.Ui)

local ClassKitClient = {}

ClassKitClient.DodgeAction = "EX_Dodge"
ClassKitClient.SkillsAction = "EX_Skills"
ClassKitClient.PadLayerAction = "EX_SkillPad"
ClassKitClient.SwapAction = "EX_VanishSwap"
ClassKitClient.SwapKey = Enum.KeyCode.H -- T is the old Vanish control (StealthClient), V the camera
ClassKitClient.SwapPad = Enum.KeyCode.ButtonR1 -- with LB held (RB + Y is the old Vanish)
ClassKitClient.HoldSeconds = 0.3 -- touch: hold the Skills button this long for the fan
ClassKitClient.FanSeconds = 3 -- the fan closes on its own after this

local started = false

local function readyIn(player: Player, attr: string): number
	local at = player:GetAttribute(attr)
	if type(at) ~= "number" then
		return 0
	end
	return math.max(0, at - workspace:GetServerTimeNow())
end

function ClassKitClient.start()
	if started then
		return
	end
	started = true
	local player = Players.LocalPlayer

	local function kit(): ClassKits.Kit
		return ClassKits.forClass(player:GetAttribute("Class"))
	end
	local function openSlots(): number
		local n = player:GetAttribute("SkillSlots")
		return if type(n) == "number" then n else 1
	end
	-- OT-486: the skill a slot casts, with Vanish where the server placed it (VanishSlot,
	-- slot 3 by default). The server decides; this only draws it.
	local function slotSkill(slot: number): ClassKits.Skill?
		return ClassKits.slotSkill(kit(), slot, math.huge, player:GetAttribute("VanishSlot"))
	end
	-- Vanish shares one cooldown with the old Vanish control (Stealth's VanishReadyAt).
	local function slotReadyIn(slot: number): number
		local s = slotSkill(slot)
		if s and s.effect.kind == "vanish" then
			return math.max(readyIn(player, "SkillReadyAt" .. slot), readyIn(player, "VanishReadyAt"))
		end
		return readyIn(player, "SkillReadyAt" .. slot)
	end
	local function cast(slot: number)
		if slot < 1 or slot > openSlots() or not slotSkill(slot) then
			return
		end
		if slotReadyIn(slot) > 0 then
			return
		end
		Net.get("UseSkill"):FireServer(slot)
	end
	-- OT-486: move Vanish to its next placement (3, 2, 1, swapped out, 3 ...). Only a request.
	local function placementText(at: number): string
		return if at == ClassKits.NoVanish then "off" else `slot {at}`
	end
	local function swapVanish()
		Net.get("SetVanishSlot"):FireServer(ClassKits.nextVanishSlot(player:GetAttribute("VanishSlot")))
	end
	local function dodge()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 or humanoid.MoveDirection.Magnitude <= 0.1 then
			return -- a dodge goes the way you move
		end
		if readyIn(player, "DodgeReadyAt") > 0 then
			return
		end
		Net.get("Dodge"):FireServer()
	end
	local function lbHeld(): boolean
		return UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonL1)
	end

	-- Hold-LB layer: A / X / B cast slots 1 to 3. Above the world binds (A jump, X prompts,
	-- B dodge), below Nav's B (High + 100), so panels keep their back button.
	local padSlots: { [Enum.KeyCode]: number } = {}
	for i = 1, ClassKits.MaxSkills do
		padSlots[(Enum.KeyCode :: any)[Controls.SkillPad[i]]] = i
	end
	ContextActionService:BindActionAtPriority(
		ClassKitClient.PadLayerAction,
		function(_name: string, inputState: Enum.UserInputState, input: InputObject)
			if Nav.active() or not lbHeld() then
				return Enum.ContextActionResult.Pass
			end
			if inputState == Enum.UserInputState.Begin then
				local slot = padSlots[input.KeyCode]
				if input.KeyCode == ClassKitClient.SwapPad then
					swapVanish() -- LB + RB: RB stays the utility layer when LB is up
				elseif slot then
					cast(slot)
				end
			end
			return Enum.ContextActionResult.Sink
		end,
		false,
		Enum.ContextActionPriority.High.Value + 50,
		Enum.KeyCode.ButtonA,
		Enum.KeyCode.ButtonX,
		Enum.KeyCode.ButtonB,
		ClassKitClient.SwapPad
	)

	-- Keyboard: H moves Vanish.
	ContextActionService:BindActionAtPriority(
		ClassKitClient.SwapAction,
		function(_name: string, inputState: Enum.UserInputState)
			if Nav.active() then
				return Enum.ContextActionResult.Pass
			end
			if inputState == Enum.UserInputState.Begin then
				swapVanish()
			end
			return Enum.ContextActionResult.Sink
		end,
		false,
		Enum.ContextActionPriority.Medium.Value,
		ClassKitClient.SwapKey
	)

	-- Dodge: B (world), C, and a touch button.
	ContextActionService:BindActionAtPriority(
		ClassKitClient.DodgeAction,
		function(_name: string, inputState: Enum.UserInputState)
			if Nav.active() then
				return Enum.ContextActionResult.Pass
			end
			if inputState == Enum.UserInputState.Begin then
				dodge()
			end
			return Enum.ContextActionResult.Sink
		end,
		true,
		Enum.ContextActionPriority.Medium.Value,
		Enum.KeyCode.C,
		Enum.KeyCode.ButtonB
	)
	ContextActionService:SetTitle(ClassKitClient.DodgeAction, Controls.Actions.dodge.label)

	-- Keyboard skill keys Q / R / Z (slot 4 waits for a fourth kit skill).
	for i = 1, ClassKits.MaxSkills do
		local key = Controls.SkillKeys[i]
		ContextActionService:BindActionAtPriority(
			`EX_Skill{i}`,
			function(_name: string, inputState: Enum.UserInputState)
				if Nav.active() then
					return Enum.ContextActionResult.Pass
				end
				if inputState == Enum.UserInputState.Begin then
					cast(i)
				end
				return Enum.ContextActionResult.Sink
			end,
			false,
			Enum.ContextActionPriority.Medium.Value,
			(Enum.KeyCode :: any)[key]
		)
	end

	-- UI: a cooldown strip (bottom centre) and the touch fan.
	local gui = Ui.make("ScreenGui", {
		Name = "EX_ClassKit",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local strip = Ui.make("Frame", {
		Name = "Cooldowns",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.fromOffset(440, 26),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	Ui.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 6),
		Parent = strip,
	})
	-- the swap hint for keyboard and controller (touch has the fan button)
	local swapHint = Ui.label(gui, "", UDim2.fromOffset(160, 20), {
		Name = "VanishSwapHint",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -64),
		TextColor3 = Ui.Colors.Dim,
		Visible = false,
	})
	local chips: { TextLabel } = {}
	for i = 1, ClassKits.MaxSkills + 1 do
		local chip = Ui.label(strip, "", UDim2.fromOffset(104, 24), {
			BackgroundTransparency = 0.35,
			BackgroundColor3 = Ui.Colors.Panel,
			LayoutOrder = i,
			Visible = false,
		})
		Ui.corner(chip, 6)
		chips[i] = chip
	end

	-- The class resource bar (or pips) above the strip.
	local resource = Ui.make("Frame", {
		Name = "ClassResource",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -40),
		Size = UDim2.fromOffset(240, 22),
		BackgroundTransparency = 0.35,
		BackgroundColor3 = Ui.Colors.Panel,
		Visible = false,
		Parent = gui,
	})
	Ui.corner(resource, 6)
	local resourceLabel = Ui.label(resource, "", UDim2.new(0, 96, 1, -4), {
		Position = UDim2.fromOffset(6, 2),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local track = Ui.make("Frame", {
		Position = UDim2.new(0, 106, 0.5, -4),
		Size = UDim2.new(1, -114, 0, 8),
		BackgroundColor3 = Ui.Colors.Surface,
		BorderSizePixel = 0,
		Parent = resource,
	})
	Ui.corner(track, 4)
	local fill = Ui.make("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Ui.Colors.Info,
		BorderSizePixel = 0,
		Parent = track,
	})
	Ui.corner(fill, 4)
	local pipRow = Ui.make("Frame", {
		Position = UDim2.new(0, 106, 0.5, -6),
		Size = UDim2.new(1, -114, 0, 12),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = resource,
	})
	Ui.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
		Parent = pipRow,
	})
	local pips: { Frame } = {}
	for i = 1, ClassResources.MaxPips do
		local pip = Ui.make("Frame", {
			Size = UDim2.fromOffset(18, 12),
			BackgroundColor3 = Ui.Colors.Info,
			BorderSizePixel = 0,
			LayoutOrder = i,
			Parent = pipRow,
		})
		Ui.corner(pip, 3)
		-- an outline, so empty and full pips differ by more than colour
		Ui.make("UIStroke", { Color = Ui.Colors.Line, Thickness = 1, Parent = pip })
		pips[i] = pip
	end
	local function poolNow(): (number, number, string, string)
		local v = player:GetAttribute("ClassResource")
		local m = player:GetAttribute("ClassResourceMax")
		local n = player:GetAttribute("ClassResourceName")
		local f = player:GetAttribute("ClassResourceFamily")
		return if type(v) == "number" then v else -1,
			if type(m) == "number" then m else 0,
			if type(n) == "string" then n else "",
			if type(f) == "string" then f else ""
	end
	local function drawResource(show: boolean)
		local value, max, name, family = poolNow()
		resource.Visible = show and max > 0 and value >= 0
		if not resource.Visible then
			return
		end
		resourceLabel.Text = `{name} {value}/{max}`
		local isPips = ClassResources.family(family).pips
		track.Visible = not isPips
		pipRow.Visible = isPips
		if isPips then
			for i, pip in pips do
				pip.Visible = i <= max
				pip.BackgroundTransparency = if i <= value then 0 else 0.85
			end
		else
			fill.Size = UDim2.fromScale(math.clamp(value / max, 0, 1), 1)
		end
	end

	local fan = Ui.make("Frame", {
		Name = "SkillFan",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -190),
		Size = UDim2.fromOffset(150, 120),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = gui,
	})
	Ui.make("UIListLayout", { Padding = UDim.new(0, 6), Parent = fan })
	local fanToken = 0
	local function closeFan()
		fanToken += 1
		fan.Visible = false
	end
	local function openFan()
		for _, child in fan:GetChildren() do
			if child:IsA("GuiButton") then
				child:Destroy()
			end
		end
		for slot = 2, math.min(openSlots(), ClassKits.MaxSkills) do
			local s = slotSkill(slot)
			if s then
				Ui.button(fan, s.name, UDim2.fromOffset(150, 52), function()
					cast(slot)
					closeFan()
				end)
			end
		end
		-- touch: the Vanish swap lives in the fan, shown with where Vanish sits now
		local at = ClassKits.vanishSlot(player:GetAttribute("VanishSlot"))
		Ui.button(fan, `Move Vanish ({placementText(at)})`, UDim2.fromOffset(150, 52), function()
			swapVanish()
			closeFan()
		end)
		fanToken += 1
		local token = fanToken
		fan.Visible = true
		task.delay(ClassKitClient.FanSeconds, function()
			if fanToken == token then
				closeFan()
			end
		end)
	end

	-- Skills touch button: tap = slot 1, hold = the fan of the other open slots.
	local pressedAt: number? = nil
	ContextActionService:BindActionAtPriority(
		ClassKitClient.SkillsAction,
		function(_name: string, inputState: Enum.UserInputState)
			if Nav.active() then
				return Enum.ContextActionResult.Pass
			end
			if inputState == Enum.UserInputState.Begin then
				pressedAt = os.clock()
			elseif inputState == Enum.UserInputState.End and pressedAt then
				local held = os.clock() - pressedAt
				pressedAt = nil
				if held >= ClassKitClient.HoldSeconds then
					openFan()
				else
					closeFan()
					cast(1)
				end
			elseif inputState == Enum.UserInputState.Cancel then
				pressedAt = nil
			end
			return Enum.ContextActionResult.Sink
		end,
		true,
		Enum.ContextActionPriority.Medium.Value
	)
	ContextActionService:SetTitle(ClassKitClient.SkillsAction, Controls.Actions.skills.label)
	MobileControls.manage({ ClassKitClient.DodgeAction, ClassKitClient.SkillsAction })

	local function hint(padKey: string?, keyName: string?): string
		if Device.isGamepad() and padKey then
			return Device.glyph(padKey) .. " "
		elseif not Device.isTouch() and keyName then
			return keyName .. " "
		end
		return ""
	end
	local function line(prefix: string, name: string, left: number): string
		if left > 0 then
			return `{prefix}{name} {math.ceil(left)}`
		end
		return prefix .. name
	end
	task.spawn(function()
		while gui.Parent do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local show = humanoid ~= nil and humanoid.Health > 0 and not Nav.active()
			strip.Visible = show
			swapHint.Visible = show and not Device.isTouch()
			if swapHint.Visible then
				local at = ClassKits.vanishSlot(player:GetAttribute("VanishSlot"))
				local keys = if Device.isGamepad()
					then `{Device.glyph("ButtonL1")}+{Device.glyph("ButtonR1")}`
					else ClassKitClient.SwapKey.Name
				swapHint.Text = `{keys} Move Vanish ({placementText(at)})`
			end
			drawResource(show)
			if show then
				local dodgeLeft = readyIn(player, "DodgeReadyAt")
				chips[1].Visible = true
				chips[1].Text = line(hint("ButtonB", "C"), "Dodge", dodgeLeft)
				chips[1].TextColor3 = if dodgeLeft > 0 then Ui.Colors.Dim else Ui.Colors.Text
				local open = openSlots()
				for slot = 1, ClassKits.MaxSkills do
					local chip = chips[slot + 1]
					local s = slotSkill(slot)
					chip.Visible = s ~= nil
					if s then
						if slot > open then
							chip.Text = `{s.name}: level {ClassKits.SlotLevels[slot]}`
							chip.TextColor3 = Ui.Colors.Dim
						else
							local left = slotReadyIn(slot)
							local prefix = if Device.isGamepad()
								then `{Device.glyph("ButtonL1")}+{Device.glyph(Controls.SkillPad[slot])} `
								else hint(nil, Controls.SkillKeys[slot])
							local value, _, _, family = poolNow()
							-- Vanish costs no class resource (OT-486)
							local cost = if s.effect.kind == "vanish" then 0 else ClassResources.costOf(family, s)
							local short = value >= 0 and value < cost
							chip.Text = if left <= 0 and short
								then `{prefix}{s.name} ({cost})`
								else line(prefix, s.name, left)
							chip.TextColor3 = if left > 0 or short then Ui.Colors.Dim else Ui.Colors.Accent
						end
					end
				end
			end
			task.wait(0.1)
		end
	end)
end

return ClassKitClient
