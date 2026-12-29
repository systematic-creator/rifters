--!strict
-- Raid quest tracker (OT-138; docs/quests.md section 8, docs/ui-style.md). A small card at the
-- top left of the raid HUD, inside the TV-safe area, that lists the contracts the player holds
-- and their progress. It reads only the `ex_quest` player attribute that QuestService keeps
-- (one "<offerKey>=<progress>/<count>" per open contract): no remote per objective event. The
-- titles, factions and map scopes come from the contract pools in Shared/Quests/contracts, and
-- the last QuestState snapshot (QuestClient) is used for a title when the pool has no entry.
--   * collapsed: one line per contract (at most 5 lines), faction accent colour; the card
--     pulses once when progress moves;
--   * hold D-pad Left on a controller, or tap the card on a phone, to expand it: two lines per
--     contract, two contracts a page, LB / RB to page (View is the Roblox menu's: never bound);
--   * grey (never red) for a contract that cannot move here: lost (you died), expired, or
--     not counted on this map. Red is kept for danger (the chase).
-- The pure parts (parse, model, cardRect) are tested offline; start() is the Roblox side and
-- only runs in a raid (it waits for the RaidHud ScreenGui, which the hub never has).
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local InputMode = require(Shared:WaitForChild("InputMode"))
local MapList = require(Shared:WaitForChild("MapList"))
local Quests = require(Shared:WaitForChild("Quests"))
local SafeArea = require(Shared:WaitForChild("SafeArea"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))

local QuestTracker = {}

QuestTracker.Attribute = "ex_quest" -- QuestService.Attribute
QuestTracker.MaxLines = 5 -- the card never shows more lines than this
QuestTracker.PerPage = 2 -- contracts on one expanded page (two lines each, plus the header)
QuestTracker.Width = 250 -- card width at HUD scale 1 (shrinks to stay clear of the timer)
QuestTracker.LineHeight = 20 -- one line at HUD scale 1 (grows with the 10-foot text floor)
QuestTracker.Pad = 6 -- inside the card
QuestTracker.MinText = 12 -- ui-style.md section 2: primary text is at least 12
QuestTracker.Grey = UiTheme.Palette.TextDim -- lost, expired or off-map; never Danger
QuestTracker.Freelance = UiTheme.Palette.Info -- a contract with no faction

export type Rect = SafeArea.Rect
export type Entry = { key: string, id: string, tag: string, period: number, progress: number, count: number }
export type Line = { text: string, color: { number }, key: string?, status: string? }
export type TrackerModel = { lines: { Line }, page: number, pages: number, count: number }
export type Options = {
	contracts: { [string]: any }?, -- contract id -> contract (the pools)
	titles: { [string]: string }?, -- offer key -> title (QuestState), when the pool has none
	accents: { [string]: { number } }?, -- faction id -> RGB accent
	mapId: string?, -- the raid's map (nil: everything counts)
	mapList: { any }?,
	now: number?, -- os.time(), for expiry
	lost: boolean?, -- the player died: this raid's progress is gone
	expanded: boolean?,
	page: number?,
	-- OT-197: a contract's "Rec. Lv N to M" and, when the player's level is known, the warning
	-- word ("Under-levelled" / "Outgrown"); mount() builds it from LevelDisplay
	recOf: ((c: any) -> (string?, string?))?,
}

-- The attribute as entries, sorted by key. Malformed parts are skipped.
function QuestTracker.parse(attr: any): { Entry }
	local out: { Entry } = {}
	if type(attr) ~= "string" or attr == "" then
		return out
	end
	for _, part in string.split(attr, ";") do
		local key, p, c = string.match(part, "^([^=]+)=(%d+)/(%d+)$")
		local id, tag, period = Quests.parseKey(key)
		local progress, count = tonumber(p), tonumber(c)
		if id and tag and period and progress and count and count > 0 then
			table.insert(out, {
				key = key :: string,
				id = id,
				tag = tag,
				period = period,
				progress = math.min(progress, count),
				count = count,
			})
		end
	end
	table.sort(out, function(a: Entry, b: Entry): boolean
		return a.key < b.key
	end)
	return out
end

-- "active" (counts here), "done" (bank it by extracting), "lost", "expired" or "offmap".
function QuestTracker.status(e: Entry, c: any, opts: Options): string
	if e.progress >= e.count then
		return "done"
	end
	if opts.lost then
		return "lost"
	end
	local now = opts.now
	if now and e.tag ~= "l" then
		local current = Quests.period(if e.tag == "w" then "weekly" else "daily", now)
		if e.period < current then
			return "expired"
		end
	end
	if opts.mapId and c and type(c.scope) == "table" then
		if not Quests.mapCounts(c, opts.mapId, opts.mapList or MapList) then
			return "offmap"
		end
	end
	return "active"
end

local DETAIL: { [string]: string } = {
	active = "counts on this map",
	done = "done: extract to bank it",
	lost = "lost: you were downed",
	expired = "expired",
	offmap = "not on this map",
}

local function colorFor(c: any, status: string, opts: Options): { number }
	if status == "lost" or status == "expired" or status == "offmap" then
		return QuestTracker.Grey
	end
	local accent = c and c.faction and opts.accents and opts.accents[c.faction]
	return accent or QuestTracker.Freelance
end

-- The card's lines for the attribute. Collapsed: one line per contract (the last line says how
-- many more when they do not fit). Expanded: a header line, then two lines per contract, a page
-- of PerPage contracts. Never more than MaxLines lines; no lines at all with no contracts.
function QuestTracker.model(attr: any, opts: Options?): TrackerModel
	local o: Options = opts or {}
	local entries = QuestTracker.parse(attr)
	local lines: { Line } = {}
	local n = #entries
	if n == 0 then
		return { lines = lines, page = 1, pages = 1, count = 0 }
	end
	local function info(e: Entry): (any, string, string)
		local c = if o.contracts then o.contracts[e.id] else nil
		local title = (c and c.title) or (o.titles and o.titles[e.key]) or e.id
		return c, title, QuestTracker.status(e, c, o)
	end
	if not o.expanded then
		local room = if n > QuestTracker.MaxLines then QuestTracker.MaxLines - 1 else n
		for i = 1, room do
			local e = entries[i]
			local c, title, status = info(e)
			table.insert(lines, {
				text = `{title}  {e.progress}/{e.count}`,
				color = colorFor(c, status, o),
				key = e.key,
				status = status,
			})
		end
		if n > room then
			table.insert(lines, { text = `+{n - room} more`, color = UiTheme.Palette.TextDim })
		end
		return { lines = lines, page = 1, pages = 1, count = n }
	end
	local per = QuestTracker.PerPage
	local pages = math.max(1, math.ceil(n / per))
	local page = math.clamp(o.page or 1, 1, pages)
	table.insert(lines, { text = `Contracts  {page}/{pages}`, color = UiTheme.Palette.Text })
	for i = (page - 1) * per + 1, math.min(n, page * per) do
		local e = entries[i]
		local c, title, status = info(e)
		local color = colorFor(c, status, o)
		table.insert(lines, { text = title, color = color, key = e.key, status = status })
		local detail = `{e.progress}/{e.count} · {DETAIL[status]}`
		-- OT-383: an active hunted contract leads with the warning, so a phone's cut-off keeps it
		if status == "active" and c and c.warn == "hunted" then
			detail = `Hunted · {detail}`
		end
		if c and o.recOf then
			local rec, warn = o.recOf(c)
			if rec then
				detail ..= ` · {rec}`
			end
			if warn then
				detail ..= ` · {warn}`
			end
		end
		table.insert(lines, {
			text = detail,
			color = if status == "active" or status == "done" then UiTheme.Palette.TextDim else color,
			key = e.key,
			status = status,
		})
	end
	return { lines = lines, page = page, pages = pages, count = n }
end

-- Text size for the card: the ui-style floor, or the 10-foot floor on a TV.
function QuestTracker.textSize(tenFoot: boolean): number
	return math.max(QuestTracker.MinText, InputMode.minText(tenFoot))
end

-- The card's rectangle in screen pixels below the top bar (Device.screen coordinates): the top
-- left of the title-safe area, `lines` lines tall, and narrowed so it never reaches a rect in
-- `avoid` (the timer, the status line where the chase banner shows, a compass when one lands)
-- that shares its rows. Always inside SafeArea.area(w, h, margin).
function QuestTracker.cardRect(
	w: number,
	h: number,
	scale: number,
	margin: number,
	lines: number,
	tenFoot: boolean,
	avoid: { Rect }?
): Rect
	local s = math.max(0.1, scale)
	local area = SafeArea.area(w, h, margin)
	local gap = InputMode.Gap
	local lineH = math.max(QuestTracker.LineHeight, QuestTracker.textSize(tenFoot) + 6) * s
	local n = math.clamp(lines, 1, QuestTracker.MaxLines)
	local x, y = area.x + gap, area.y + gap
	local width = QuestTracker.Width * s
	local height = n * lineH + 2 * QuestTracker.Pad * s
	if avoid then
		for _, r in avoid do
			local rowsMeet = r.y < y + height and y < r.y + r.h
			if rowsMeet and r.x >= x then
				width = math.min(width, r.x - gap - x)
			end
		end
	end
	local rect = { x = x, y = y, w = math.max(0, width), h = height }
	return SafeArea.clampRect(rect, area)
end

-- The pools by contract id and the faction accents (client side, display only).
local function catalogue(): ({ [string]: any }, { [string]: { number } })
	local byId: { [string]: any } = {}
	local folder = Shared:WaitForChild("Quests"):FindFirstChild("contracts")
	if folder then
		for _, m in folder:GetChildren() do
			if m:IsA("ModuleScript") then
				local ok, pool = pcall(require, m)
				if ok and type(pool) == "table" and not pool.testOnly and type(pool.contracts) == "table" then
					for _, c in pool.contracts do
						if type(c) == "table" and type(c.id) == "string" then
							byId[c.id] = c
						end
					end
				end
			end
		end
	end
	local accents: { [string]: { number } } = {}
	local factions = Shared:FindFirstChild("Factions")
	if factions then
		for _, m in factions:GetChildren() do
			if m:IsA("ModuleScript") then
				local ok, f = pcall(require, m)
				if ok and type(f) == "table" and type(f.id) == "string" and type(f.booth) == "table" then
					accents[f.id] = f.booth.accent
				end
			end
		end
	end
	return byId, accents
end

local started = false

-- Builds the card on the RaidHud ScreenGui once it exists (raid places only).
function QuestTracker.start()
	if started then
		return
	end
	started = true
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local hud = playerGui:FindFirstChild("RaidHud")
	if not hud then
		local conn: RBXScriptConnection? = nil
		conn = playerGui.ChildAdded:Connect(function(child: Instance)
			if child.Name == "RaidHud" and child:IsA("ScreenGui") then
				if conn then
					conn:Disconnect()
				end
				QuestTracker.mount(child)
			end
		end)
		return
	end
	QuestTracker.mount(hud :: ScreenGui)
end

function QuestTracker.mount(hud: ScreenGui)
	local player = Players.LocalPlayer
	local contracts, accents = catalogue()
	-- OT-197: the recommended band of each contract (the raid has no player level, so no warning
	-- word here; the hub's contract board shows it)
	local LevelDisplay = require(Shared:WaitForChild("LevelDisplay"))
	local function recOf(c: any): (string?, string?)
		return LevelDisplay.recText(LevelDisplay.contractBand(c, MapList)), nil
	end
	local tenFoot = GuiService:IsTenFootInterface()
	local mapId: string? = nil
	local titles: { [string]: string } = {}
	local expanded, page, lost = false, 1, false

	local gui = Instance.new("ScreenGui")
	gui.Name = "QuestTracker"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.DisplayOrder = hud.DisplayOrder
	gui.Parent = hud.Parent

	local card = Instance.new("TextButton")
	card.Name = "Card"
	card.AutoButtonColor = false
	card.Text = ""
	card.Selectable = false -- the controller expands it with D-pad Left, never by selecting it
	card.BackgroundColor3 = Color3.fromRGB(table.unpack(UiTheme.Palette.Ink))
	card.BackgroundTransparency = UiTheme.PanelTransparency
	card.BorderSizePixel = 0
	card.Visible = false
	card.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, UiTheme.Radius.Panel)
	corner.Parent = card
	local padding = Instance.new("UIPadding")
	padding.Parent = card
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = card

	local function screen(): (number, number)
		local camera = workspace.CurrentCamera
		local size = if camera then camera.ViewportSize else Vector2.new(1000, 600)
		return size.X, size.Y - GuiService:GetGuiInset().Y
	end

	-- The raid HUD's own scale and TV-safe margin (Device.applyScale put them on its Root frame),
	-- so the card lines up with the timer and the status line it stays clear of.
	local function hudScale(): (number, number)
		local root = hud:FindFirstChild("Root")
		local uiScale = root and root:FindFirstChildOfClass("UIScale")
		local safe = root and root:FindFirstChild("Safe")
		local pad = safe and safe:FindFirstChildOfClass("UIPadding")
		local margin = if pad then pad.PaddingLeft.Scale else InputMode.safeMarginFor(tenFoot, "touch")
		return if uiScale then uiScale.Scale else 1, margin
	end

	local function render()
		local model = QuestTracker.model(player:GetAttribute(QuestTracker.Attribute), {
			contracts = contracts,
			titles = titles,
			accents = accents,
			mapId = mapId,
			mapList = MapList,
			now = os.time(),
			lost = lost,
			expanded = expanded,
			page = page,
			recOf = recOf,
		})
		page = model.page
		for _, child in card:GetChildren() do
			if child:IsA("TextLabel") then
				child:Destroy()
			end
		end
		card.Visible = #model.lines > 0
		if not card.Visible then
			return
		end
		local w, h = screen()
		local scale, margin = hudScale()
		local rects = InputMode.raidHudRects({}, w, h, "keyboard", 1, false, scale, margin)
		local rect = QuestTracker.cardRect(w, h, scale, margin, #model.lines, tenFoot, { rects.timer, rects.status })
		card.Position = UDim2.fromOffset(rect.x, rect.y)
		card.Size = UDim2.fromOffset(rect.w, rect.h)
		local pad = QuestTracker.Pad
		padding.PaddingLeft, padding.PaddingRight = UDim.new(0, pad + 2), UDim.new(0, pad)
		padding.PaddingTop, padding.PaddingBottom = UDim.new(0, pad), UDim.new(0, pad)
		local lineH = (rect.h - 2 * pad) / #model.lines
		for i, line in model.lines do
			local label = Instance.new("TextLabel")
			label.LayoutOrder = i
			label.BackgroundTransparency = 1
			label.Size = UDim2.new(1, 0, 0, lineH)
			label.Font = if i == 1 or line.status == nil then Enum.Font.GothamBold else Enum.Font.Gotham
			label.TextScaled = false
			label.TextSize = QuestTracker.textSize(tenFoot)
			label.TextColor3 = Color3.fromRGB(table.unpack(line.color))
			label.TextXAlignment = Enum.TextXAlignment.Left
			label.TextTruncate = Enum.TextTruncate.AtEnd
			label.Text = line.text
			label.Parent = card
		end
	end

	-- progress moved: redraw and pulse the card once (quests.md section 1)
	local lastAttr = player:GetAttribute(QuestTracker.Attribute)
	player:GetAttributeChangedSignal(QuestTracker.Attribute):Connect(function()
		local attr = player:GetAttribute(QuestTracker.Attribute)
		render()
		if attr ~= lastAttr and card.Visible then
			card.BackgroundTransparency = 0.05
			TweenService:Create(card, TweenInfo.new(0.4), { BackgroundTransparency = UiTheme.PanelTransparency }):Play()
		end
		lastAttr = attr
	end)
	card.Activated:Connect(function()
		local n = #QuestTracker.parse(player:GetAttribute(QuestTracker.Attribute))
		if expanded and page < math.ceil(n / QuestTracker.PerPage) then
			page += 1 -- a tap on an expanded card shows the next page, then collapses
		else
			expanded = not expanded
			page = 1
		end
		render()
	end)

	-- D-pad Left held: expanded; LB / RB page while it is held. (The listing asked for View, but
	-- View and Menu belong to the Roblox menu and are never bound: Controls.Reserved.) Inside a
	-- menu the D-pad moves the selection, so the tracker steps aside while something is selected.
	ContextActionService:BindActionAtPriority(
		"EX_QuestTracker",
		function(_: string, state: Enum.UserInputState, input: InputObject)
			if input.KeyCode == Enum.KeyCode.DPadLeft then
				if GuiService.SelectedObject ~= nil and not expanded then
					return Enum.ContextActionResult.Pass
				end
				expanded = state == Enum.UserInputState.Begin
				page = 1
				render()
				return Enum.ContextActionResult.Sink
			end
			if expanded and state == Enum.UserInputState.Begin then
				page += if input.KeyCode == Enum.KeyCode.ButtonL1 then -1 else 1
				render()
				return Enum.ContextActionResult.Sink
			end
			return Enum.ContextActionResult.Pass
		end,
		false,
		Enum.ContextActionPriority.High.Value + 1,
		Enum.KeyCode.DPadLeft,
		Enum.KeyCode.ButtonL1,
		Enum.KeyCode.ButtonR1
	)

	local function onCharacter(character: Model)
		lost = false
		render()
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Connect(function()
				lost = true
				render()
			end)
		end
	end
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	player.CharacterAdded:Connect(onCharacter)

	local Net = require(Shared:WaitForChild("Net"))
	Net.get("RaidState").OnClientEvent:Connect(function(s: any)
		if type(s) == "table" and type(s.mapName) == "string" then
			for _, m in MapList do
				if m.name == s.mapName and m.id ~= mapId then
					mapId = m.id
					render()
				end
			end
		end
	end)
	local QuestClient = require(script.Parent:WaitForChild("QuestClient"))
	QuestClient.onChanged(function(s: any)
		if type(s) == "table" and type(s.active) == "table" then
			for _, c in s.active do
				if type(c) == "table" and type(c.key) == "string" and type(c.title) == "string" then
					titles[c.key] = c.title
				end
			end
			render()
		end
	end)
	QuestClient.start()
	render()
end

return QuestTracker
