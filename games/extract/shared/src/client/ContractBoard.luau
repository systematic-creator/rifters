--!strict
-- Hub contract board panel (OT-138; docs/quests.md sections 1 and 8, docs/ui-style.md). Opened
-- by the board prop in the plaza (OpenPanel "contracts", HubContractBoard on the server) or
-- from a faction panel's Quests tab (ContractBoard.link). Two tabs:
--   * Faction contracts: the contracts the open factions post (daily, weekly, questline steps)
--   * Freelance jobs: contracts with no faction
-- Each tab lists the contracts you hold (Claim when ready, Share, Abandon) and then the ones
-- posted (Accept; a rank lock says why it cannot be taken). Display only: every button sends
-- one QuestAction (QuestClient.request) and the server decides; the list follows QuestState.
-- Controller: the panel traps the selection (Nav), A selects, B closes, LB / RB switch tabs,
-- Y jumps to the tab bar. It docks inside the TV-safe area like the other hub panels and every
-- text is at least the ui-style floor (12; 18 on a TV through Ui.MinText).
-- The pure parts (actions, rows, controls, rect) are tested offline; build() takes the Ui
-- helpers so a test can build the panel with fake ones.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Controls = require(Shared:WaitForChild("Controls"))
local SafeArea = require(Shared:WaitForChild("SafeArea"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))

local ContractBoard = {}

ContractBoard.Panel = "contracts" -- the OpenPanel name
ContractBoard.Tabs = table.freeze({ "faction", "freelance" })
ContractBoard.TabNames = table.freeze({ faction = "Faction contracts", freelance = "Freelance jobs" })
ContractBoard.MinText = 12 -- ui-style.md section 2: primary text is at least 12
ContractBoard.Width = 440
ContractBoard.Height = 460
ContractBoard.ActionNames =
	table.freeze({ accept = "Accept", abandon = "Abandon", share = "Share", claim = "Claim reward" })

export type Row = {
	kind: string, -- "header" | "contract" | "empty" | "caps"
	text: string,
	detail: string?,
	story: string?,
	warning: string?,
	key: string?,
	faction: string?,
	actions: { string }?,
	rec: string?, -- OT-197: "Rec. Lv 1 to 8"
	chip: string?, -- OT-197: "Under-levelled" or "Outgrown" when the player is outside the band
	chipColor: { number }?,
}
-- OT-197: a contract card's level line: the recommended band text, and the warning chip and its
-- RGB colour (nil in range or when the level is not known). mount() builds it from
-- LevelDisplay; the pure parts take it as an optional argument.
export type Levels = (card: any) -> (string?, string?, { number }?, string?)

-- The buttons a card shows: an offer can be accepted (unless its rank is locked); a held
-- contract can be claimed when ready, shared while active (once) and abandoned.
function ContractBoard.actions(card: any): { string }
	if type(card) ~= "table" then
		return {}
	end
	local state = card.state
	if state == "offered" or state == nil then
		return if card.locked then {} else { "accept" }
	elseif state == "ready" then
		return { "claim" }
	elseif state == "active" then
		return if card.shared then { "abandon" } else { "share", "abandon" }
	end
	return {}
end

local function inTab(card: any, tab: string): boolean
	if tab == "freelance" then
		return card.faction == nil
	end
	return card.faction ~= nil
end

local realmNames: { [string]: string } = {
	horror = "Horror",
	western = "Rust Lands",
	postapoc = "Rust Lands",
	cartoon = "Wacky World",
	fantasy = "Sundered Realm",
	scifi = "Neon Spire",
	cyberpunk = "Neon Spire",
}

function ContractBoard.scopeText(contract: any, mapList: { any }): string?
	local scope = contract and contract.scope
	if not scope then
		return nil
	end
	if scope.maps then
		local names: { string } = {}
		for _, id in scope.maps do
			for _, map in mapList do
				if map.id == id or (map.legacyIds and table.find(map.legacyIds, id)) then
					if not table.find(names, map.name) then
						table.insert(names, map.name)
					end
					break
				end
			end
		end
		return if #names > 0 then "On " .. table.concat(names, " or ") else nil
	end
	local realm = realmNames[scope.genre]
	return if realm then `Any {realm} map` else nil
end

local function detailOf(card: any, held: boolean): string
	local tier = if card.tier == "weekly" then "Weekly" elseif card.tier == "line" then "Story" else "Daily"
	local reward = `{card.coins or 0} Credits`
	if (card.cp or 0) > 0 then
		reward ..= ` · {card.cp} FP`
	end
	if not held then
		return if card.locked then `{tier} · {reward} · needs a higher rank` else `{tier} · {reward}`
	end
	local state = if card.state == "ready" then "ready to claim" else `{card.progress or 0}/{card.count or 0}`
	return `{tier} · {state} · {reward}`
end

-- The rows of one tab for a QuestState snapshot. `factionId` (from a faction panel) puts that
-- faction's contracts first.
function ContractBoard.rows(view: any, tab: string, factionId: string?, levels: Levels?): { Row }
	local rows: { Row } = {}
	if type(view) ~= "table" then
		table.insert(rows, { kind = "empty", text = "Reading the board..." })
		return rows
	end
	local function sorted(list: any): { any }
		local out = {}
		for _, card in (if type(list) == "table" then list else {}) do
			if type(card) == "table" and type(card.key) == "string" and inTab(card, tab) then
				table.insert(out, card)
			end
		end
		table.sort(out, function(a: any, b: any): boolean
			local fa, fb = a.faction == factionId, b.faction == factionId
			if fa ~= fb then
				return fa
			end
			return a.key < b.key
		end)
		return out
	end
	local function addCardInfo(row: Row, card: any)
		if type(card.story) == "string" and card.story ~= "" then
			row.story = card.story
		end
		if card.warn == "hunted" then
			row.warning = "You will be hunted"
		end
		if levels then
			local scope: string?
			row.rec, row.chip, row.chipColor, scope = levels(card)
			if scope then
				row.detail = `{row.detail} · {scope}`
			end
		end
	end
	local held, posted = sorted(view.active), sorted(view.offers)
	table.insert(rows, { kind = "header", text = "Your contracts" })
	for _, card in held do
		table.insert(rows, {
			kind = "contract",
			text = card.title or card.id or card.key,
			detail = detailOf(card, true),
			key = card.key,
			faction = card.faction,
			actions = ContractBoard.actions(card),
		})
		addCardInfo(rows[#rows], card)
	end
	if #held == 0 then
		table.insert(rows, { kind = "empty", text = "None yet. Accept one below, then raid to finish it." })
	end
	table.insert(rows, { kind = "header", text = if tab == "freelance" then "Jobs posted" else "Posted today" })
	for _, card in posted do
		table.insert(rows, {
			kind = "contract",
			text = card.title or card.id or card.key,
			detail = detailOf(card, false),
			key = card.key,
			faction = card.faction,
			actions = ContractBoard.actions(card),
		})
		addCardInfo(rows[#rows], card)
	end
	if #posted == 0 then
		table.insert(rows, {
			kind = "empty",
			text = if tab == "freelance"
				then "No freelance jobs posted yet."
				else "Nothing new posted. Check back after the next reset.",
		})
	end
	local caps = view.caps
	if type(caps) == "table" and type(caps.payoutsLeft) == "number" then
		table.insert(rows, { kind = "caps", text = `Payouts left today: {caps.payoutsLeft}` })
	end
	return rows
end

-- Every control the panel shows for a tab, in the order the controller reaches them: the
-- close button, the tabs, then each contract's buttons ("<action>:<offerKey>").
function ContractBoard.controls(view: any, tab: string, factionId: string?): { string }
	local out = { "close" }
	for _, t in ContractBoard.Tabs do
		table.insert(out, "tab:" .. t)
	end
	for _, row in ContractBoard.rows(view, tab, factionId) do
		local actions: { string } = row.actions or {}
		for _, action in actions do
			table.insert(out, `{action}:{row.key}`)
		end
	end
	return out
end

-- Where the panel docks (screen pixels below the top bar): at the right of the title-safe area,
-- clear of the gear button and the controller hints, like the other hub panels.
function ContractBoard.rect(w: number, h: number, scale: number, margin: number, hints: boolean): SafeArea.Rect
	local s = math.max(0.1, scale)
	return SafeArea.dockRight(
		SafeArea.area(w, h, margin),
		ContractBoard.Width * s,
		ContractBoard.Height * s,
		ContractBoard.Width * s,
		ContractBoard.Height * s,
		SafeArea.TopReserve * s,
		if hints then SafeArea.HintReserve * s else 0
	)
end

export type Built = {
	close: TextButton,
	tabs: { [string]: TextButton },
	list: ScrollingFrame,
	buttons: { [string]: TextButton }, -- by control id
}
export type Handlers = { onAction: (string, string) -> (), onTab: (string) -> (), onClose: () -> () }

-- Refills the list (and the tab highlight) for a snapshot; the title, close button and tabs
-- stay, so the controller keeps its place (Nav.rebuild) when the board updates.
function ContractBoard.fill(
	built: Built,
	ui: any,
	view: any,
	tab: string,
	factionId: string?,
	handlers: Handlers,
	levels: Levels?
)
	local min = ContractBoard.MinText
	local touch = UiTheme.Touch
	for t, b in built.tabs do
		b.BackgroundColor3 = if t == tab then ui.Colors.Accent else ui.Colors.Button
		b.TextColor3 = if t == tab then ui.Colors.Panel else ui.Colors.Text
	end
	for id in built.buttons do
		if id ~= "close" and string.sub(id, 1, 4) ~= "tab:" then
			built.buttons[id] = nil
		end
	end
	local list = built.list
	ui.clear(list)
	for order, row in ContractBoard.rows(view, tab, factionId, levels) do
		if row.kind == "header" then
			local l = ui.label(list, row.text, UDim2.new(1, -8, 0, 24), {
				Name = "Header",
				LayoutOrder = order,
				Font = Enum.Font.GothamBold,
				TextColor3 = ui.Colors.Warn,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			ui.minText(l, min)
		elseif row.kind == "contract" then
			local actions: { string } = row.actions or {}
			-- Allow 24 px per wrapped line at the console text floor (18), with
			-- room for word breaks across the panel. A 140-character story gets five lines.
			local warningHeight = if row.warning then 24 else 0
			local storyHeight = if row.story then 24 * math.ceil(#row.story / 28) else 0
			local actionY = 52 + warningHeight + storyHeight
			local frame = ui.make("Frame", {
				Name = "Contract_" .. tostring(row.key),
				Size = UDim2.new(1, -8, 0, actionY + (if #actions > 0 then touch else 0)),
				BackgroundTransparency = 1,
				LayoutOrder = order,
				Parent = list,
			})
			local chipWidth = if row.chip then 118 else 0
			local name = ui.label(frame, row.text, UDim2.new(1, -chipWidth, 0, 24), {
				Name = "Name",
				Font = Enum.Font.GothamBold,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			ui.minText(name, min)
			if row.chip then
				-- OT-197: amber (under) or grey (outgrown), never red; guidance only
				local c = row.chipColor or UiTheme.Palette.Warn
				local chip = ui.label(frame, row.chip, UDim2.fromOffset(chipWidth - 4, 22), {
					Name = "LevelChip",
					Position = UDim2.new(1, 0, 0, 1),
					AnchorPoint = Vector2.new(1, 0),
					Font = Enum.Font.GothamBold,
					TextColor3 = Color3.fromRGB(c[1], c[2], c[3]),
				})
				ui.minText(chip, min)
			end
			local detailText = row.detail or ""
			if row.rec then
				detailText = if detailText ~= "" then `{detailText} · {row.rec}` else row.rec
			end
			local detail = ui.label(frame, detailText, UDim2.new(1, 0, 0, 22), {
				Name = "Detail",
				Position = UDim2.fromOffset(0, 26),
				TextColor3 = ui.Colors.Dim,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			ui.minText(detail, min)
			local function wrapped(labelName: string, text: string, y: number, height: number, color: Color3)
				local label = ui.label(frame, text, UDim2.new(1, 0, 0, height), {
					Name = labelName,
					Position = UDim2.fromOffset(0, y),
					TextColor3 = color,
					TextWrapped = true,
					TextXAlignment = Enum.TextXAlignment.Left,
				})
				ui.minText(label, min)
			end
			if row.warning then
				wrapped("Warning", row.warning, 48, warningHeight, ui.Colors.Warn)
			end
			if row.story then
				wrapped("Story", row.story, 48 + warningHeight, storyHeight, ui.Colors.Dim)
			end
			local width = 1 / math.max(1, #actions)
			for i, action in actions do
				local key = row.key :: string
				local b = ui.button(
					frame,
					ContractBoard.ActionNames[action] or action,
					UDim2.new(width, -4, 0, touch),
					function()
						handlers.onAction(action, key)
					end
				)
				b.Name = "Action_" .. action
				b.Position = UDim2.new((i - 1) * width, 0, 0, actionY)
				ui.minText(b, min)
				if action == "claim" or action == "accept" then
					-- the one primary action on the row (ui-style section 3): Go fill, Ink text
					b.BackgroundColor3 = ui.Colors.Accent
					b.TextColor3 = ui.Colors.Panel
				end
				built.buttons[`{action}:{key}`] = b
			end
		else
			local l = ui.label(list, row.text, UDim2.new(1, -8, 0, 36), {
				Name = if row.kind == "caps" then "Caps" else "Empty",
				LayoutOrder = order,
				TextColor3 = ui.Colors.Dim,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			ui.minText(l, min)
		end
	end
end

-- Builds the panel's content into `content` (an empty frame inside the panel) with the Ui
-- helpers `ui` (the real Ui module in the game): title, close button, the tab bar and the list.
function ContractBoard.build(
	content: GuiObject,
	ui: any,
	view: any,
	tab: string,
	factionId: string?,
	handlers: Handlers
): Built
	local min = ContractBoard.MinText
	local touch = UiTheme.Touch
	local title = ui.label(content, "Contract board", UDim2.new(1, -touch - 8, 0, 28), {
		Name = "Title",
		Font = Enum.Font.GothamBold,
		Scale = UiTheme.Type.Title,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	ui.minText(title, min)
	local buttons: { [string]: TextButton } = {}
	local close = ui.button(content, "X", UDim2.fromOffset(touch, touch), handlers.onClose)
	close.Name = "Close"
	close.Position = UDim2.new(1, -touch, 0, -8)
	ui.minText(close, min)
	buttons.close = close

	local bar = ui.make("Frame", {
		Name = "TabBar",
		Size = UDim2.new(1, 0, 0, touch),
		Position = UDim2.fromOffset(0, 36),
		BackgroundTransparency = 1,
		Parent = content,
	})
	local tabs: { [string]: TextButton } = {}
	for i, t in ContractBoard.Tabs do
		local b = ui.button(bar, ContractBoard.TabNames[t], UDim2.new(0.5, -4, 1, 0), function()
			handlers.onTab(t)
		end)
		b.Name = "Tab_" .. t
		b.Position = UDim2.new((i - 1) / 2, if i == 1 then 0 else 4, 0, 0)
		ui.minText(b, min)
		tabs[t] = b
		buttons["tab:" .. t] = b
	end

	local top = 36 + touch + 8
	local list = ui.list(content, UDim2.new(1, 0, 1, -top))
	list.Name = "List"
	list.Position = UDim2.fromOffset(0, top)
	local built: Built = { close = close, tabs = tabs, list = list, buttons = buttons }
	ContractBoard.fill(built, ui, view, tab, factionId, handlers)
	return built
end

-- Runtime ----------------------------------------------------------------------------------

type Api = { open: (string?) -> (), close: () -> () }
local api: Api? = nil

-- Opens the board (from a faction panel: that faction's contracts first). No-op outside the hub.
function ContractBoard.open(factionId: string?)
	if api then
		api.open(factionId)
	end
end

-- A row for a faction panel's Quests tab with a button that opens the board. Returns the next
-- free layout order.
function ContractBoard.link(list: Instance, factionId: string, order: number): number
	local Ui = require(script.Parent:WaitForChild("Ui")) :: any
	local b = Ui.button(list, "Open the contract board", UDim2.new(1, -8, 0, UiTheme.Touch), function()
		ContractBoard.open(factionId)
	end)
	b.Name = "ContractBoardLink"
	b.LayoutOrder = order + 1
	Ui.minText(b, ContractBoard.MinText)
	return order + 1
end

-- Hub HUD hook: mounts the panel in the hub's safe frame. hubPanel / closeHubPanel: the hub's
-- own docked panel, so only one panel is ever open (ui-style section 1).
function ContractBoard.mount(gui: Instance, hubPanel: GuiObject?, closeHubPanel: (() -> ())?)
	local Ui = require(script.Parent:WaitForChild("Ui"))
	local Device = require(script.Parent:WaitForChild("Device"))
	local Nav = require(script.Parent:WaitForChild("Nav"))
	local QuestClient = require(script.Parent:WaitForChild("QuestClient"))
	local Net = require(Shared:WaitForChild("Net"))
	local LevelDisplay = require(Shared:WaitForChild("LevelDisplay"))
	local MapList = require(Shared:WaitForChild("MapList"))

	-- OT-197: the player's level (hub state) and each contract's band, from the contract pools
	-- (the cards carry no scope); a contract with no pool entry shows no level line.
	local playerLevel: number? = nil
	local contractsById: { [string]: any }? = nil
	local function contractOf(id: any): any
		if not contractsById then
			local byId: { [string]: any } = {}
			local folder = Shared:WaitForChild("Quests"):FindFirstChild("contracts")
			for _, m in (if folder then folder:GetChildren() else {}) do
				if m:IsA("ModuleScript") then
					local ok, pool = pcall(require, m)
					if ok and type(pool) == "table" and type(pool.contracts) == "table" then
						for _, c in pool.contracts do
							if type(c) == "table" and type(c.id) == "string" then
								byId[c.id] = c
							end
						end
					end
				end
			end
			contractsById = byId
		end
		return if type(id) == "string" then (contractsById :: any)[id] else nil
	end
	local function levels(card: any): (string?, string?, { number }?, string?)
		local c = contractOf(card.id)
		if not c then
			return nil, nil, nil, nil
		end
		local band = LevelDisplay.contractBand(c, MapList)
		local chip, color = LevelDisplay.chip(playerLevel, band)
		return LevelDisplay.recText(band), chip, color, ContractBoard.scopeText(c, MapList)
	end

	local panel = Ui.panel(gui, UDim2.fromOffset(ContractBoard.Width, ContractBoard.Height), UDim2.new(), nil)
	panel.Name = "ContractBoard"
	panel.Visible = false
	local content = Ui.make("Frame", {
		Name = "Content",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Parent = panel,
	})
	local tab, factionId = "faction", nil :: string?
	local bound = false

	local function place()
		local w, h = Device.screen()
		local hints = Device.mode == "gamepad" and Device.settings.showHints
		local r = Device.toSafeFrame(ContractBoard.rect(w, h, Device.hudScale, Device.margin(), hints))
		panel.Position = UDim2.fromOffset(r.x, r.y)
		panel.Size = UDim2.fromOffset(r.w, r.h)
	end
	place()
	Device.onChange(place)

	local close: () -> ()
	local render: () -> ()
	local function setTab(t: string)
		if t ~= tab then
			tab = t
			render()
			Nav.refocus(ContractBoard.Panel)
		end
	end
	local handlers: Handlers = {
		onAction = function(action: string, key: string)
			QuestClient.request(action, key)
		end,
		onTab = setTab,
		onClose = function()
			close()
		end,
	}
	local built = ContractBoard.build(content, Ui, QuestClient.state(), tab, factionId, handlers)
	render = function()
		Nav.rebuild(built.list, function()
			ContractBoard.fill(built, Ui, QuestClient.state(), tab, factionId, handlers, levels)
		end)
	end

	local function unbind()
		if bound then
			bound = false
			ContextActionService:UnbindAction("EX_ContractBoard")
		end
	end
	close = function()
		unbind()
		Ui.showPanel(panel, false)
		Nav.close(ContractBoard.Panel)
	end

	local function open(from: string?)
		if closeHubPanel and hubPanel and hubPanel.Visible then
			closeHubPanel()
		end
		factionId = from
		if from then
			tab = "faction"
		end
		render()
		Ui.showPanel(panel, true)
		Nav.open(ContractBoard.Panel, {
			root = panel,
			first = function()
				return Nav.first(built.list) or built.tabs[tab]
			end,
			onClose = function()
				unbind()
				Ui.showPanel(panel, false)
			end,
			trap = true, -- the selection stays in the board; LB / RB tabs, Y the tab bar, B closes
			hints = Controls.PanelHints,
		})
		if not bound then
			bound = true
			-- above the hub's own LB / RB / Y (High) while the board is open
			ContextActionService:BindActionAtPriority(
				"EX_ContractBoard",
				function(_: string, state: Enum.UserInputState, input: InputObject)
					if state ~= Enum.UserInputState.Begin or not panel.Visible then
						return Enum.ContextActionResult.Pass
					end
					if input.KeyCode == Enum.KeyCode.ButtonY then
						GuiService.SelectedObject = built.tabs[tab]
					else
						local at = table.find(ContractBoard.Tabs, tab) or 1
						local step = if input.KeyCode == Enum.KeyCode.ButtonL1 then -1 else 1
						setTab(ContractBoard.Tabs[(at - 1 + step) % #ContractBoard.Tabs + 1])
					end
					return Enum.ContextActionResult.Sink
				end,
				false,
				Enum.ContextActionPriority.High.Value + 1,
				Enum.KeyCode.ButtonL1,
				Enum.KeyCode.ButtonR1,
				Enum.KeyCode.ButtonY
			)
		end
	end

	api = {
		open = open,
		close = function()
			if panel.Visible then
				close()
			end
		end,
	}

	if hubPanel then
		-- a hub tab opened over the board: the board steps aside
		hubPanel:GetPropertyChangedSignal("Visible"):Connect(function()
			if hubPanel.Visible and panel.Visible then
				close()
			end
		end)
	end
	Net.get("OpenPanel").OnClientEvent:Connect(function(name: any)
		if name == ContractBoard.Panel then
			if panel.Visible then
				close() -- a second use of the board closes it
			else
				open(nil)
			end
		elseif panel.Visible then
			close()
		end
	end)
	QuestClient.onChanged(function()
		if panel.Visible then
			render()
		end
	end)
	Net.get("HubState").OnClientEvent:Connect(function(s: any)
		local level = if type(s) == "table" and type(s.level) == "number" then s.level else nil
		if level ~= playerLevel then
			playerLevel = level
			if panel.Visible then
				render()
			end
		end
	end)
	QuestClient.start()
end

return ContractBoard
