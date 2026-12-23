--!strict
-- The hub's Drop Select screen (OT-206; docs/rift_points.md section 4). After a squad's gather
-- countdown the server sends SquadState with phase = "select" (OT-205); HubHud hands it here.
--   * Region cards across the top (name, band hook, a lock and "Opens <date>" when locked; a
--     locked card cannot be picked). A map with one region shows no region row.
--   * The rift list for the highlighted region (name, blurb, "Default" and "Last drop" tags),
--     the highlighted row being the current pick.
--   * A timer bar, the leader's Drop in button (focused on open, so one A drops at the opening
--     pick), "Waiting for <leader> to choose" for members, and a Leave squad button (B).
-- Touch: tap a card, a row, Drop in. Gamepad: LB / RB switch region, the D-pad moves the
-- selection (the focus stack owns it inside the modal), A selects, B leaves. The panel traps
-- focus and is closed off the focus stack when the select ends.
-- Display only: every pick is one DropPick request and the server decides (DropSelect in
-- Shared). The pure parts (view, controls, cardWidth, rect) are tested offline; build() takes
-- the Ui helpers so a test can build the panel with fake ones.
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Controls = require(Shared:WaitForChild("Controls"))
local SafeArea = require(Shared:WaitForChild("SafeArea"))
local Strings = require(Shared:WaitForChild("Strings"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))

local DropSelectScreen = {}

DropSelectScreen.Panel = "drop_select" -- the Nav id
DropSelectScreen.MinText = 12 -- ui-style.md section 2
DropSelectScreen.Width = 520
DropSelectScreen.Height = 400
DropSelectScreen.CardGap = 6
DropSelectScreen.MinCardWidth = 96
DropSelectScreen.RowHeight = 56

export type Card = { id: string, name: string, open: boolean, note: string?, selected: boolean }
export type Row = { id: string, name: string, blurb: string?, tags: { string }, selected: boolean }
export type View = {
	leader: boolean,
	leaderName: string,
	mapName: string,
	regionId: string,
	riftId: string?,
	cards: { Card }, -- empty: a one-region map (no region row)
	rows: { Row },
	secondsLeft: number,
	fraction: number, -- of the timer left, 0..1
	timerText: string,
	waitingText: string?,
}

-- A region id as words ("old_town" -> "Old Town"); the default region is the map's name.
local function regionName(info: any, regionId: string): string
	if regionId == info.id and type(info.name) == "string" then
		return info.name
	end
	local words: { string } = {}
	for _, w in string.split(regionId, "_") do
		if w ~= "" then
			table.insert(words, string.upper(string.sub(w, 1, 1)) .. string.sub(w, 2))
		end
	end
	return table.concat(words, " ")
end

-- OT-267 (D167): the words on a region the leader has not unlocked yet. Kept here until the
-- Strings table gets a "drop.finish_line" entry (Strings.luau is outside this job's Scope).
DropSelectScreen.FinishLineText = "Locked · Finish {region}'s main questline"

-- Is the region open at `todayUtc`, and if not, the words for its lock. Mirrors the server's
-- DropSelect.regionOpen (the default region is always open; others need MapList `unlocks`).
-- OT-267: `questUnlocks` / `questLocks` come from the select state (the leader's unlock state,
-- worked out on the server); a gated region follows them, with any date lock on top.
function DropSelectScreen.regionStatus(
	info: any,
	regionId: string,
	todayUtc: string,
	questUnlocks: { [string]: boolean }?,
	questLocks: { [string]: string }?
): (boolean, string?)
	local regions = if type(info.regions) == "table" and #info.regions > 0 then info.regions else { info.id }
	if regionId == regions[1] then
		return true, nil
	end
	local unlocks = info.unlocks
	local u = if type(unlocks) == "table" then unlocks[regionId] else nil
	local gated = if type(questUnlocks) == "table" then questUnlocks[regionId] else nil
	if gated == false then
		local after = if type(questLocks) == "table" then questLocks[regionId] else nil
		local afterName = if type(after) == "string" then regionName(info, after) else regionName(info, regions[1])
		return false, Strings.format(DropSelectScreen.FinishLineText, { region = afterName })
	elseif gated == true then
		if type(u) == "table" and u.kind == "date" then
			if type(u.utc) ~= "string" or not string.match(u.utc, "^%d%d%d%d%-%d%d%-%d%d$") then
				return false, Strings.get("drop.opening_soon")
			elseif todayUtc < u.utc then
				return false, Strings.get("drop.opens", { date = u.utc })
			end
		end
		return true, nil
	end
	if type(u) == "table" then
		if u.kind == "open" then
			return true, nil
		end
		if u.kind == "date" and type(u.utc) == "string" and string.match(u.utc, "^%d%d%d%d%-%d%d%-%d%d$") then
			if todayUtc >= u.utc then
				return true, nil
			end
			return false, Strings.get("drop.opens", { date = u.utc })
		end
	end
	return false, Strings.get("drop.opening_soon")
end

local function riftsOf(info: any, regionId: string): { any }
	local all = info.rifts
	local list = if type(all) == "table" then all[regionId] else nil
	return if type(list) == "table" then list else {}
end

local function defaultRift(info: any, regionId: string): string?
	local first: string? = nil
	for _, r in riftsOf(info, regionId) do
		if type(r) == "table" and type(r.id) == "string" then
			if r.default == true then
				return r.id
			end
			if first == nil or r.id < first then
				first = r.id
			end
		end
	end
	return first
end

-- What the screen shows for a select state. `info` is the MapList entry; `myUserId` the local
-- player; `leaderName` the leader's display name (looked up by the caller); `total` the timer
-- length (Config.DropSelectSeconds). `bandNote` (OT-197, optional) gives an open region's band
-- line, "Lv 1 to 8 · In range"; mount() builds it from Regions and LevelDisplay.
function DropSelectScreen.view(
	state: any,
	info: any,
	myUserId: number,
	leaderName: string,
	todayUtc: string,
	total: number,
	bandNote: ((regionId: string) -> string?)?
): View
	local regionId: string = if type(state.regionId) == "string" then state.regionId else info.id
	local riftId: string? = if type(state.riftId) == "string" then state.riftId else nil
	local leader = state.leaderId == myUserId
	local cards: { Card } = {}
	local regions = if type(info.regions) == "table" then info.regions else { info.id }
	if #regions > 1 then
		for _, id in regions do
			local open, note = DropSelectScreen.regionStatus(
				info,
				id,
				todayUtc,
				if type(state.questUnlocks) == "table" then state.questUnlocks else nil,
				if type(state.questLocks) == "table" then state.questLocks else nil
			)
			-- OT-197: an open region's note is its band and the player's status word; a locked
			-- region keeps "Opens <date>"
			if open and bandNote then
				note = bandNote(id)
			end
			table.insert(
				cards,
				{ id = id, name = regionName(info, id), open = open, note = note, selected = id == regionId }
			)
		end
	end
	local rows: { Row } = {}
	local default = defaultRift(info, regionId)
	for _, r in riftsOf(info, regionId) do
		if type(r) == "table" and type(r.id) == "string" then
			local tags: { string } = {}
			if r.id == default then
				table.insert(tags, Strings.get("drop.tag_default"))
			end
			if state.lastRiftId ~= nil and r.id == state.lastRiftId then
				table.insert(tags, Strings.get("drop.tag_last"))
			end
			table.insert(rows, {
				id = r.id,
				name = if type(r.name) == "string" then r.name else r.id,
				blurb = if type(r.blurb) == "string" then r.blurb else nil,
				tags = tags,
				selected = r.id == riftId,
			})
		end
	end
	local secondsLeft = math.max(0, math.floor(tonumber(state.secondsLeft) or 0))
	return {
		leader = leader,
		leaderName = leaderName,
		mapName = if type(info.name) == "string" then info.name else info.id,
		regionId = regionId,
		riftId = riftId,
		cards = cards,
		rows = rows,
		secondsLeft = secondsLeft,
		fraction = if total > 0 then math.clamp(secondsLeft / total, 0, 1) else 0,
		timerText = Strings.get("drop.timer", { seconds = secondsLeft }),
		waitingText = if leader then nil else Strings.get("drop.waiting", { name = leaderName }),
	}
end

-- May the local player send this pick? Only the leader; a locked region never.
function DropSelectScreen.canPick(v: View, kind: string, id: string?): boolean
	if not v.leader then
		return false
	end
	if kind == "region" then
		for _, c in v.cards do
			if c.id == id then
				return c.open
			end
		end
		return false
	elseif kind == "rift" then
		for _, r in v.rows do
			if r.id == id then
				return true
			end
		end
		return false
	end
	return kind == "confirm"
end

-- The focus order (control ids): the leader's Drop in first, then the rift rows, the open
-- region cards and Leave squad. A member has no picks: Leave squad only.
function DropSelectScreen.controls(v: View): { string }
	if not v.leader then
		return { "leave" }
	end
	local out = { "drop_in" }
	for _, r in v.rows do
		table.insert(out, "rift:" .. r.id)
	end
	for _, c in v.cards do
		if c.open then
			table.insert(out, "region:" .. c.id)
		end
	end
	table.insert(out, "leave")
	return out
end

-- The width of one region card for `n` cards across `width` pixels (0: no region row).
function DropSelectScreen.cardWidth(n: number, width: number): number
	if n <= 1 then
		return 0
	end
	return math.max(DropSelectScreen.MinCardWidth, (width - DropSelectScreen.CardGap * (n - 1)) / n)
end

-- Where the modal sits: centred in the title-safe area below the top bar and above the hint
-- strip, shrunk to fit (1024x473 phones landscape included).
function DropSelectScreen.rect(w: number, h: number, scale: number, margin: number, hints: boolean): SafeArea.Rect
	local s = math.max(0.1, scale)
	local area = SafeArea.area(w, h, margin)
	local top = SafeArea.TopReserve * s
	local bottom = if hints then SafeArea.HintReserve * s else 0
	local inner = { x = area.x, y = area.y + top, w = area.w, h = math.max(0, area.h - top - bottom) }
	return SafeArea.centered(
		inner,
		DropSelectScreen.Width * s,
		DropSelectScreen.Height * s,
		DropSelectScreen.Width * s,
		DropSelectScreen.Height * s
	)
end

export type Built = {
	title: TextLabel,
	regionRow: Frame,
	list: ScrollingFrame,
	timerFill: Frame,
	timerText: TextLabel,
	dropIn: TextButton,
	waiting: TextLabel,
	leave: TextButton,
	buttons: { [string]: GuiButton }, -- by control id
}
export type Handlers = { onPick: (string, string?) -> (), onLeave: () -> () }

-- Refills the region row, the rift list and the timer for a view; the frame, the title and
-- the two bottom buttons stay, so the controller keeps its place when the state updates.
function DropSelectScreen.fill(built: Built, ui: any, v: View, handlers: Handlers)
	local min = DropSelectScreen.MinText
	local touch = UiTheme.Touch
	built.title.Text = Strings.get("drop.title", { map = v.mapName })
	for id in built.buttons do
		if id ~= "drop_in" and id ~= "leave" then
			built.buttons[id] = nil
		end
	end
	ui.clear(built.regionRow)
	built.regionRow.Visible = #v.cards > 0
	for i, card in v.cards do
		local text = if card.open then card.name else `{Strings.get("drop.lock_icon")} {card.name}`
		local b = ui.button(built.regionRow, text, UDim2.new(1 / #v.cards, -DropSelectScreen.CardGap, 1, 0), function()
			if DropSelectScreen.canPick(v, "region", card.id) then
				handlers.onPick("region", card.id)
			end
		end)
		b.Name = "Region_" .. card.id
		b.Position = UDim2.fromScale((i - 1) / #v.cards, 0)
		b.AutoButtonColor = card.open and v.leader
		b.Selectable = card.open and v.leader
		b.BackgroundColor3 = if card.selected then ui.Colors.Accent else ui.Colors.Button
		b.TextColor3 = if card.selected then ui.Colors.Panel elseif card.open then ui.Colors.Text else ui.Colors.Dim
		ui.minText(b, min)
		if card.note then
			local note = ui.label(b, card.note, UDim2.new(1, -8, 0, 16), {
				Name = "Note",
				Position = UDim2.new(0, 4, 1, -18),
				TextColor3 = ui.Colors.Dim,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			ui.minText(note, min)
		end
		if card.open and v.leader then
			built.buttons["region:" .. card.id] = b
		end
	end
	ui.clear(built.list)
	if #v.rows == 0 then
		local l = ui.label(built.list, Strings.get("drop.no_rifts"), UDim2.new(1, -8, 0, 36), {
			Name = "Empty",
			TextColor3 = ui.Colors.Dim,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		ui.minText(l, min)
	end
	for order, row in v.rows do
		local label = row.name
		if #row.tags > 0 then
			label ..= " · " .. table.concat(row.tags, " · ")
		end
		local b = ui.button(
			built.list,
			label,
			UDim2.new(1, -8, 0, math.max(touch, DropSelectScreen.RowHeight)),
			function()
				if DropSelectScreen.canPick(v, "rift", row.id) then
					handlers.onPick("rift", row.id)
				end
			end
		)
		b.Name = "Rift_" .. row.id
		b.LayoutOrder = order
		b.TextXAlignment = Enum.TextXAlignment.Left
		b.TextYAlignment = if row.blurb then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center
		b.Selectable = v.leader
		b.AutoButtonColor = v.leader
		b.BackgroundColor3 = if row.selected then ui.Colors.Accent else ui.Colors.Button
		b.TextColor3 = if row.selected then ui.Colors.Panel else ui.Colors.Text
		ui.minText(b, min)
		if row.blurb then
			local blurb = ui.label(b, row.blurb, UDim2.new(1, -12, 0, 20), {
				Name = "Blurb",
				Position = UDim2.new(0, 6, 1, -24),
				TextColor3 = if row.selected then ui.Colors.Panel else ui.Colors.Dim,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			ui.minText(blurb, min)
		end
		if v.leader then
			built.buttons["rift:" .. row.id] = b
		end
	end
	built.timerFill.Size = UDim2.fromScale(v.fraction, 1)
	built.timerText.Text = v.timerText
	built.dropIn.Visible = v.leader
	built.dropIn.Selectable = v.leader
	built.waiting.Visible = not v.leader
	built.waiting.Text = v.waitingText or ""
end

-- Builds the panel's content into `content` with the Ui helpers `ui`: title, region row, rift
-- list, timer bar, then Drop in (or the waiting line) and Leave squad along the bottom.
function DropSelectScreen.build(content: GuiObject, ui: any, v: View, handlers: Handlers): Built
	local min = DropSelectScreen.MinText
	local touch = UiTheme.Touch
	local title = ui.label(content, "", UDim2.new(1, 0, 0, 28), {
		Name = "Title",
		Font = Enum.Font.GothamBold,
		Scale = UiTheme.Type.Title,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	ui.minText(title, min)
	local regionRow = ui.make("Frame", {
		Name = "Regions",
		Size = UDim2.new(1, 0, 0, touch + 18),
		Position = UDim2.fromOffset(0, 34),
		BackgroundTransparency = 1,
		Parent = content,
	})
	local top = if #v.cards > 0 then 34 + touch + 26 else 34
	local bottom = touch + 30
	local list = ui.list(content, UDim2.new(1, 0, 1, -top - bottom))
	list.Name = "Rifts"
	list.Position = UDim2.fromOffset(0, top)
	local bar = ui.make("Frame", {
		Name = "Timer",
		Size = UDim2.new(1, 0, 0, 20),
		Position = UDim2.new(0, 0, 1, -bottom + 4),
		BackgroundColor3 = ui.Colors.Button,
		Parent = content,
	})
	local fill = ui.make("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = ui.Colors.Accent,
		Parent = bar,
	})
	local timerText = ui.label(bar, "", UDim2.fromScale(1, 1), { Name = "Text" })
	ui.minText(timerText, min)
	local dropIn = ui.button(content, Strings.get("drop.drop_in"), UDim2.new(0.5, -4, 0, touch), function()
		handlers.onPick("confirm", nil)
	end)
	dropIn.Name = "DropIn"
	dropIn.Position = UDim2.new(0, 0, 1, -touch)
	dropIn.BackgroundColor3 = ui.Colors.Accent -- the one primary action (ui-style section 3)
	dropIn.TextColor3 = ui.Colors.Panel
	ui.minText(dropIn, min)
	local waiting = ui.label(content, "", UDim2.new(0.5, -4, 0, touch), {
		Name = "Waiting",
		Position = UDim2.new(0, 0, 1, -touch),
		TextColor3 = ui.Colors.Dim,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	ui.minText(waiting, min)
	local leave = ui.button(content, Strings.get("drop.leave"), UDim2.new(0.5, -4, 0, touch), handlers.onLeave)
	leave.Name = "Leave"
	leave.Position = UDim2.new(0.5, 4, 1, -touch)
	ui.minText(leave, min)
	local built: Built = {
		title = title,
		regionRow = regionRow,
		list = list,
		timerFill = fill,
		timerText = timerText,
		dropIn = dropIn,
		waiting = waiting,
		leave = leave,
		buttons = { drop_in = dropIn, leave = leave },
	}
	DropSelectScreen.fill(built, ui, v, handlers)
	return built
end

-- Runtime ----------------------------------------------------------------------------------

type Api = { update: (any) -> () }
local api: Api? = nil

-- HubHud hook: every SquadState goes here; a select-phase state opens (or refreshes) the
-- panel, anything else closes it.
function DropSelectScreen.update(state: any)
	if api then
		api.update(state)
	end
end

-- Mounts the panel in the hub's safe frame. hubPanel / closeHubPanel: the hub's docked panel,
-- closed when Drop Select opens so only one panel is ever up (ui-style section 1).
function DropSelectScreen.mount(gui: Instance, hubPanel: GuiObject?, closeHubPanel: (() -> ())?)
	local Players = game:GetService("Players")
	local Ui = require(script.Parent:WaitForChild("Ui"))
	local Device = require(script.Parent:WaitForChild("Device"))
	local Nav = require(script.Parent:WaitForChild("Nav"))
	local Net = require(Shared:WaitForChild("Net"))
	local MapList = require(Shared:WaitForChild("MapList"))
	local Config = require(Shared:WaitForChild("Config"))
	local LevelDisplay = require(Shared:WaitForChild("LevelDisplay"))
	local Regions = require(Shared:WaitForChild("Regions"))
	local me = Players.LocalPlayer
	-- OT-197: the player's level, from the hub state (nil until the first one arrives)
	local playerLevel: number? = nil
	Net.get("HubState").OnClientEvent:Connect(function(s: any)
		if type(s) == "table" and type(s.level) == "number" then
			playerLevel = s.level
		end
	end)
	local function bandNoteFor(mapId: string): (regionId: string) -> string?
		return function(regionId: string): string?
			local band = Regions.bandOf(mapId, regionId)
			if not band then
				return nil
			end
			local _, word = LevelDisplay.status(playerLevel, band)
			local text = LevelDisplay.bandText(band)
			return if word then `{text} · {word}` else text
		end
	end

	local panel = Ui.panel(gui, UDim2.fromOffset(DropSelectScreen.Width, DropSelectScreen.Height), UDim2.new(), nil)
	panel.Name = "DropSelect"
	panel.Visible = false
	local content = Ui.make("Frame", {
		Name = "Content",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Parent = panel,
	})

	local function place()
		local w, h = Device.screen()
		local hints = Device.mode == "gamepad" and Device.settings.showHints
		local r = Device.toSafeFrame(DropSelectScreen.rect(w, h, Device.hudScale, Device.margin(), hints))
		panel.Position = UDim2.fromOffset(r.x, r.y)
		panel.Size = UDim2.fromOffset(r.w, r.h)
	end
	place()
	Device.onChange(place)

	local function infoFor(mapId: string): any
		for _, e in MapList do
			if e.id == mapId then
				return e
			end
		end
		return { id = mapId, name = mapId, regions = { mapId } }
	end
	local function leaderNameOf(id: any): string
		local p = if type(id) == "number" then Players:GetPlayerByUserId(id) else nil
		return if p then p.DisplayName else Strings.get("drop.leader_fallback")
	end

	local current: View? = nil
	local built: Built? = nil
	local bound = false
	local handlers: Handlers = {
		onPick = function(kind: string, id: string?)
			Net.get("DropPick"):FireServer({ kind = kind, id = id })
		end,
		onLeave = function()
			Net.get("LeaveSquad"):FireServer()
		end,
	}

	local function unbind()
		if bound then
			bound = false
			ContextActionService:UnbindAction("EX_DropSelect")
		end
	end
	local function hide()
		unbind()
		current = nil
		if panel.Visible then
			Ui.showPanel(panel, false)
			Nav.close(DropSelectScreen.Panel) -- a hidden panel leaves the focus stack (bible 9)
		end
	end
	local function switchRegion(step: number)
		local v = current
		if not v or not v.leader or #v.cards == 0 then
			return
		end
		local at = 1
		for i, c in v.cards do
			if c.id == v.regionId then
				at = i
			end
		end
		for n = 1, #v.cards do
			local c = v.cards[(at - 1 + step * n) % #v.cards + 1]
			if c.open then
				if c.id ~= v.regionId then
					handlers.onPick("region", c.id)
				end
				return
			end
		end
	end

	local function show(state: any)
		local info = infoFor(state.mapId)
		local today = os.date("!%Y-%m-%d") :: string
		local v = DropSelectScreen.view(
			state,
			info,
			me.UserId,
			leaderNameOf(state.leaderId),
			today,
			Config.DropSelectSeconds,
			bandNoteFor(state.mapId)
		)
		local opening = not panel.Visible
		current = v
		if not built then
			built = DropSelectScreen.build(content, Ui, v, handlers)
		else
			local b = built :: Built
			Nav.rebuild(b.list, function()
				DropSelectScreen.fill(b, Ui, v, handlers)
			end)
		end
		if not opening then
			return
		end
		if closeHubPanel and hubPanel and hubPanel.Visible then
			closeHubPanel()
		end
		Ui.showPanel(panel, true)
		local b = built :: Built
		Nav.open(DropSelectScreen.Panel, {
			root = panel,
			first = function()
				local now = current
				return if now and now.leader then b.dropIn else b.leave
			end,
			onClose = function()
				-- B: Nav has taken the panel off the focus stack; hide it and leave the squad
				unbind()
				current = nil
				Ui.showPanel(panel, false)
				handlers.onLeave()
			end,
			trap = true,
			hints = Controls.DropSelectHints,
		})
		if not bound then
			bound = true
			-- above the hub's own LB / RB (High) while the screen is open
			ContextActionService:BindActionAtPriority(
				"EX_DropSelect",
				function(_: string, inputState: Enum.UserInputState, input: InputObject)
					if inputState ~= Enum.UserInputState.Begin or not panel.Visible then
						return Enum.ContextActionResult.Pass
					end
					switchRegion(if input.KeyCode == Enum.KeyCode.ButtonL1 then -1 else 1)
					return Enum.ContextActionResult.Sink
				end,
				false,
				Enum.ContextActionPriority.High.Value + 1,
				Enum.KeyCode.ButtonL1,
				Enum.KeyCode.ButtonR1
			)
		end
	end

	api = {
		update = function(state: any)
			if type(state) == "table" and state.phase == "select" and type(state.mapId) == "string" then
				show(state)
			else
				hide()
			end
		end,
	}
end

return DropSelectScreen
