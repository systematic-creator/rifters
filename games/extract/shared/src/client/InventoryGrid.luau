--!strict
-- A slot grid for the raid backpack, the hub stash, the loadout and the trader
-- (docs/ui-style.md). One slot per stack (GridLayout.cells), rarity-coloured, with a count
-- badge, an optional "packed" marker and the item icon (initials until ItemIcons has an id).
--   * tap (or A on a controller) selects: onSelect(itemId)
--   * drag a slot and release over another grid: onDrop(itemId, screenPosition)
-- The screen decides what select and drop mean for stacks.
--
-- Weapon instances (OT-072): one slot per gear instance, never a stack. The instances come
-- from `view.gear`, or else from the latest HubState `gear` list (the hub sends one entry per
-- owned weapon: uid, id, rarity, level, prefixes, durability, value, bound, packed). A slot
-- shows the instance rarity tint, the catalog icon and the WeaponAffix.display title, no count
-- badge. Tapping it opens a small inspect popup (title, level chip, the display lines) whose
-- buttons send that instance's uid: Pack / Unpack (SetLoadout) and Sell. Dragging it between
-- the hub's StashGrid and LoadoutGrid packs or unpacks that uid. These are the only remotes
-- the grid fires, and only for gear slots; the raid backpack gets no gear list, so it is
-- unchanged.
--
-- One gear inventory (OT-489, spec 05 section 2, D328 step 1): the hub stash grid also draws
-- the rolled pieces (`ownedGear`, from `view.ownedGear` or the HubState `ownedGear` list)
-- beside the catalog weapons, through Inventory.gearView, with no save change. A rolled
-- piece shows its rarity, base, item level, slot and affixes, and "Equipped" when it is in
-- its slot; its inspect popup has no actions yet (the server's pack and sell requests take
-- catalog weapon uids only).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local GearAffixes = require(Shared:WaitForChild("GearAffixes"))
local GearSlots = require(Shared:WaitForChild("GearSlots"))
local GridLayout = require(Shared:WaitForChild("GridLayout"))
local ItemDb = require(Shared:WaitForChild("ItemDb"))
local Inventory = require(Shared:WaitForChild("Inventory"))
local ItemIcons = require(Shared:WaitForChild("ItemIcons"))
local Net = require(Shared:WaitForChild("Net"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local WeaponAffix = require(Shared:WaitForChild("WeaponAffix"))
local Weapons = require(Shared:WaitForChild("Weapons"))

local Device = require(script.Parent.Device)
local Nav = require(script.Parent.Nav)
local Ui = require(script.Parent.Ui)

local InventoryGrid = {}

export type Options = {
	name: string,
	minCells: number?, -- show empty slots up to this many (the backpack size)
	split: boolean?, -- one slot per stack (default); false = one slot per item with its whole count
	onSelect: (itemId: string) -> (),
	onDrop: ((itemId: string, at: Vector2) -> ())?,
}
-- One weapon instance as the hub sends it (HubServer gearView). Only uid and id are required.
export type Gear = {
	uid: string,
	id: string,
	rarity: string?,
	level: number?,
	prefixes: { string }?,
	durability: number?,
	value: number?,
	bound: boolean?,
	packed: boolean?,
	-- OT-489: a rolled piece (ownedGear) drawn in the same grid
	kind: string?, -- "gear" for a rolled piece; nil for a catalog weapon
	name: string?,
	slot: string?,
	affixes: { { id: string, value: number } }?,
	equipped: boolean?,
}
export type View = {
	selected: string?,
	marks: { [string]: number }?, -- itemId -> number shown in the corner marker (packed count)
	gear: { Gear }?, -- weapon instances; default: the latest HubState gear list
	ownedGear: { any }?, -- OT-489: rolled pieces; default: the latest HubState ownedGear list
	equipped: { [string]: string }?, -- OT-489: { [slot] = uid }; default: HubState equipped
}
export type Grid = {
	frame: ScrollingFrame,
	set: (items: { [string]: number }, view: View?) -> (),
	contains: (at: Vector2) -> boolean,
	destroy: () -> (),
}

local DRAG_START = 12 -- pixels of movement before a press becomes a drag
local ghostGui: ScreenGui? = nil

local function ghostLayer(): ScreenGui
	if ghostGui and ghostGui.Parent then
		return ghostGui
	end
	local gui = Ui.make("ScreenGui", {
		Name = "InventoryDrag",
		ResetOnSpawn = false,
		DisplayOrder = 50,
		IgnoreGuiInset = false,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	ghostGui = gui
	return gui
end

local function rarityRgb(rarity: string): { number }
	local r = ItemDb.Rarities[rarity]
	return if r then r.color else { 255, 255, 255 }
end

local function rarityOrder(rarity: string?): number
	local r = if rarity then ItemDb.Rarities[rarity] else nil
	return if r then r.order else 0
end

function InventoryGrid.slotSize(): number
	local w, h = Device.screen()
	return UiTheme.slotSize(w, h, Device.tenFoot)
end

-- Weapon instances -------------------------------------------------------------------------

-- The hub's two grids (HubHud names them); only these get gear actions.
local ROLE: { [string]: string } = { StashGrid = "stash", LoadoutGrid = "loadout" }

type Live = {
	frame: ScrollingFrame,
	role: string?,
	contains: (at: Vector2) -> boolean,
	refresh: () -> (),
}
local live: { [ScrollingFrame]: Live } = {}
local hubGear: { Gear }? = nil
local hubOwned: { any }? = nil
local hubEquipped: { [string]: string }? = nil
local watching = false

-- A rolled piece's lines: its slot, each affix with its saved value, and Equipped.
local function pieceDisplay(g: Gear): any
	local lines: { string } = { `{GearSlots.SlotNames[g.slot or ""] or "Gear"} slot` }
	local affixes: { { id: string, value: number } } = g.affixes or {}
	for _, r in affixes do
		local a = GearAffixes.get(r.id)
		local text = if a then string.gsub(a.name, "{v}", tostring(r.value)) else `{r.id} {r.value}`
		table.insert(lines, text)
	end
	if g.equipped then
		table.insert(lines, "Equipped")
	end
	local rarity = g.rarity or "common"
	return {
		title = `{GearSlots.RarityNames[rarity] or rarity} {g.name or g.id}`,
		color = rarityRgb(rarity),
		level = g.level or 1,
		rarity = rarity,
		lines = lines,
	}
end

local function display(g: Gear): any
	if g.kind == "gear" then
		return pieceDisplay(g)
	end
	return WeaponAffix.display(g, ItemDb, Config.WeaponAffix, Weapons)
end

local function gearKey(list: { Gear }): string
	local parts = table.create(#list)
	for i, g in list do
		parts[i] = `{g.kind}:{g.uid}:{g.rarity}:{g.level}:{g.durability}:{g.packed}:{g.bound}:{g.equipped}`
	end
	return table.concat(parts, ",")
end

-- OT-489: the rolled pieces as grid gear (one slot each), through the shared gear view.
local function ownedSlots(owned: { any }?, equipped: { [string]: string }?): { Gear }
	local out: { Gear } = {}
	for _, row in Inventory.gearView(nil, owned, equipped, ItemDb, GearSlots) do
		table.insert(out, {
			uid = row.uid,
			id = row.base,
			rarity = row.rarity,
			level = row.level,
			durability = row.durability,
			bound = row.bound,
			packed = false,
			kind = "gear",
			name = row.name,
			slot = row.slot,
			affixes = row.affixes,
			equipped = row.equipped,
		})
	end
	return out
end

-- Each grid draws the latest HubState gear list; a grid whose gear changed after the screen
-- last drew it draws again (the screen may handle HubState before or after this listener).
local function watchHubGear()
	if watching then
		return
	end
	watching = true
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild(Net.FolderName, 30)
		local event = if folder then folder:WaitForChild("HubState", 30) else nil
		if not (event and event:IsA("RemoteEvent")) then
			return
		end
		event.OnClientEvent:Connect(function(s: any)
			hubGear = if type(s) == "table" and type(s.gear) == "table" then s.gear else nil
			hubOwned = if type(s) == "table" and type(s.ownedGear) == "table" then s.ownedGear else nil
			hubEquipped = if type(s) == "table" and type(s.equipped) == "table" then s.equipped else nil
			task.defer(function()
				for _, g in live do
					g.refresh()
				end
			end)
		end)
	end)
end

-- Split a count map into the gear instances it holds and the counts left for stacks. A
-- catalog id counted `n` times shows up to `n` of its instances, packed ones first (so the
-- loadout, which counts packed gear, shows exactly the packed instances). Sorted best rarity
-- first, then title, then level.
local function splitGear(items: { [string]: number }, gear: { Gear }?): ({ [string]: number }, { Gear })
	if not gear or #gear == 0 then
		return items, {}
	end
	local byId: { [string]: { Gear } } = {}
	for _, g in gear do
		if type(g) == "table" and type(g.uid) == "string" and type(g.id) == "string" and ItemDb.get(g.id) then
			local list = byId[g.id]
			if not list then
				list = {}
				byId[g.id] = list
			end
			table.insert(list, g)
		end
	end
	local rest = table.clone(items)
	local shown: { Gear } = {}
	for id, list in byId do
		local count = items[id]
		local n = if type(count) == "number" then math.min(math.floor(count), #list) else 0
		if n > 0 then
			table.sort(list, function(a: Gear, b: Gear): boolean
				if (a.packed == true) ~= (b.packed == true) then
					return a.packed == true
				end
				return a.uid < b.uid
			end)
			for i = 1, n do
				table.insert(shown, list[i])
			end
			local left = (count :: number) - n
			if left >= 1 then
				rest[id] = left
			else
				rest[id] = nil
			end
		end
	end
	local titles: { [string]: string } = {}
	for _, g in shown do
		titles[g.uid] = display(g).title
	end
	table.sort(shown, function(a: Gear, b: Gear): boolean
		local ra, rb = rarityOrder(a.rarity), rarityOrder(b.rarity)
		if ra ~= rb then
			return ra > rb
		end
		if titles[a.uid] ~= titles[b.uid] then
			return titles[a.uid] < titles[b.uid]
		end
		if (a.level or 1) ~= (b.level or 1) then
			return (a.level or 1) > (b.level or 1)
		end
		return a.uid < b.uid
	end)
	return rest, shown
end

local function onScreen(obj: Instance): boolean
	local cur: Instance? = obj
	while cur and not cur:IsA("LayerCollector") do
		if cur:IsA("GuiObject") and not cur.Visible then
			return false
		end
		cur = cur.Parent
	end
	return cur ~= nil and (cur :: LayerCollector).Enabled
end

-- The inspect popup (the grid's tooltip hook): title in the instance rarity colour, a level
-- chip, the WeaponAffix.display lines, and buttons that send the instance uid.
local INSPECT = "gear_inspect"
local inspectGui: ScreenGui? = nil
local inspectPanel: Frame? = nil

local function inspectLayer(): ScreenGui
	if inspectGui and inspectGui.Parent then
		return inspectGui
	end
	local gui = Ui.make("ScreenGui", {
		Name = "GearInspect",
		ResetOnSpawn = false,
		DisplayOrder = 40,
		IgnoreGuiInset = false,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	inspectGui = gui
	return gui
end

local function closeInspect()
	Nav.close(INSPECT)
	if inspectPanel then
		inspectPanel:Destroy()
		inspectPanel = nil
	end
end

type Action = { text: string, send: () -> () }

local function gearActions(g: Gear, role: string?, stashTab: boolean): { Action }
	if g.kind == "gear" then
		return {} -- a rolled piece: inspect only until the server takes its uid
	end
	local packIt = {
		text = "Pack",
		send = function()
			Net.get("SetLoadout"):FireServer(g.uid, 1)
		end,
	}
	local unpackIt = {
		text = "Unpack",
		send = function()
			Net.get("SetLoadout"):FireServer(g.uid, 0)
		end,
	}
	if role == "loadout" then
		return { unpackIt }
	elseif role == "stash" and stashTab then
		return { if g.packed then unpackIt else packIt }
	elseif role == "stash" and not g.bound then
		local value = if type(g.value) == "number" then g.value else 0
		return { {
			text = `Sell {value}C`,
			send = function()
				Net.get("Sell"):FireServer(g.uid, 1)
			end,
		} }
	end
	return {}
end

local function capitalize(s: string): string
	return string.upper(string.sub(s, 1, 1)) .. string.sub(s, 2)
end

local function openInspect(g: Gear, actions: { Action }, returnTo: GuiObject)
	closeInspect()
	local d = display(g)
	local tint = Ui.rgb(d.color)
	local lineH, pad = 20, UiTheme.Components.PanelPadding
	local info = { capitalize(d.rarity) }
	if g.packed then
		table.insert(info, "Packed")
	end
	if g.bound then
		table.insert(info, "Bound")
	end
	local lines = { table.concat(info, " · ") }
	for _, line in d.lines do
		table.insert(lines, line)
	end
	local height = pad * 2 + 30 + 6 + #lines * (lineH + 2) + 8 + UiTheme.Touch
	local panel =
		Ui.panel(inspectLayer(), UDim2.fromOffset(300, height), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	panel.Name = "GearInspect"
	inspectPanel = panel
	Ui.make("UIScale", { Scale = math.max(0.1, Device.hudScale), Parent = panel })
	Ui.make("UIStroke", { Color = tint, Thickness = UiTheme.SlotStroke, Parent = panel })
	Ui.label(panel, d.title, UDim2.new(1, -64, 0, 30), {
		Name = "Title",
		Font = Enum.Font.GothamBold,
		TextColor3 = tint,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Scale = UiTheme.Type.Title,
	})
	Ui.chip(panel, `L{d.level}`, UDim2.fromOffset(56, UiTheme.Components.ChipHeight), {
		Name = "Level",
		Position = UDim2.new(1, 0, 0, 1),
		AnchorPoint = Vector2.new(1, 0),
		TextColor3 = tint,
	})
	for i, line in lines do
		Ui.label(panel, line, UDim2.new(1, 0, 0, lineH), {
			Name = "Line" .. i,
			Position = UDim2.fromOffset(0, 36 + (i - 1) * (lineH + 2)),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = if i == 1 then Ui.Colors.Dim else Ui.Colors.Text,
		})
	end
	local buttons: { GuiObject } = {}
	local count = #actions + 1
	local gap = UiTheme.Space.Sm
	local function place(b: TextButton, index: number)
		b.Size = UDim2.new(1 / count, -gap * (count - 1) / count, 0, UiTheme.Touch)
		b.AnchorPoint = Vector2.new(0, 1)
		b.Position = UDim2.new((index - 1) / count, (index - 1) * gap / count, 1, 0)
		table.insert(buttons, b)
	end
	for i, a in actions do
		local b = Ui.button(panel, a.text, UDim2.new(), function()
			a.send()
			closeInspect()
		end)
		b.Name = "Action" .. i
		place(b, i)
	end
	local close = Ui.button(panel, "Close", UDim2.new(), closeInspect)
	close.Name = "Close"
	place(close, count)
	Nav.open(INSPECT, {
		root = panel,
		first = buttons[1],
		onClose = function()
			panel:Destroy()
			if inspectPanel == panel then
				inspectPanel = nil
			end
		end,
		trap = true,
		returnTo = returnTo,
	})
end

-- Grids ------------------------------------------------------------------------------------

function InventoryGrid.new(parent: Instance, opts: Options): Grid
	local slot = InventoryGrid.slotSize()
	local gap = UiTheme.SlotGap
	local role = ROLE[opts.name]
	local frame = Ui.make("ScrollingFrame", {
		Name = opts.name,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		ScrollBarImageTransparency = 0,
		ScrollBarImageColor3 = Ui.Colors.Text,
		Selectable = false,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = parent,
	})
	Ui.make("UIGridLayout", {
		CellSize = UDim2.fromOffset(slot, slot),
		CellPadding = UDim2.fromOffset(gap, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		Parent = frame,
	})
	Ui.make("UIPadding", {
		PaddingTop = UDim.new(0, 3),
		PaddingLeft = UDim.new(0, 3),
		PaddingRight = UDim.new(0, 13),
		PaddingBottom = UDim.new(0, 3),
		Parent = frame,
	})

	local connections: { RBXScriptConnection } = {}
	local lastDragEnd = 0
	local lastItems: { [string]: number } = {}
	local lastView: View? = nil
	local lastColumns = 0
	local lastGearKey = ""

	local function columns(): number
		local width = frame.AbsoluteSize.X / math.max(0.1, Device.hudScale) - 16
		return GridLayout.columns(width, slot, gap)
	end

	local function contains(at: Vector2): boolean
		local p, s = frame.AbsolutePosition, frame.AbsoluteSize
		return at.X >= p.X and at.X <= p.X + s.X and at.Y >= p.Y and at.Y <= p.Y + s.Y
	end

	-- `canDrag` false: a press is only ever a tap. `dropped(at)` runs when a drag ends.
	local function startDrag(
		c: { number },
		initials: string,
		canDrag: boolean,
		dropped: (at: Vector2) -> (),
		input: InputObject,
		button: GuiButton
	)
		local origin = input.Position
		local ghost: Frame? = nil
		local moveConn: RBXScriptConnection? = nil
		local endConn: RBXScriptConnection? = nil
		local function finish()
			if moveConn then
				moveConn:Disconnect()
			end
			if endConn then
				endConn:Disconnect()
			end
			frame.ScrollingEnabled = true
			if ghost then
				ghost:Destroy()
				ghost = nil
			end
		end
		moveConn = UserInputService.InputChanged:Connect(function(changed: InputObject)
			if changed ~= input and changed.UserInputType ~= Enum.UserInputType.MouseMovement then
				return
			end
			local p = Vector2.new(changed.Position.X, changed.Position.Y)
			if not ghost then
				if canDrag and (p - Vector2.new(origin.X, origin.Y)).Magnitude > DRAG_START then
					frame.ScrollingEnabled = false
					local g = Ui.make("Frame", {
						Size = UDim2.fromOffset(slot * 0.8, slot * 0.8),
						AnchorPoint = Vector2.new(0.5, 0.5),
						BackgroundColor3 = Ui.rgb(UiTheme.tint(UiTheme.Palette.Surface, c, 0.3)),
						BackgroundTransparency = 0.15,
						Parent = ghostLayer(),
					})
					Ui.corner(g, UiTheme.Radius.Slot)
					Ui.make("UIStroke", { Color = Ui.rgb(c), Thickness = UiTheme.SlotStroke, Parent = g })
					Ui.label(g, initials, UDim2.fromScale(1, 1), {
						Font = Enum.Font.GothamBold,
						TextColor3 = Ui.rgb(c),
						Scale = UiTheme.Type.Title,
					})
					ghost = g
				end
			end
			if ghost then
				ghost.Position = UDim2.fromOffset(p.X, p.Y)
			end
		end)
		endConn = UserInputService.InputEnded:Connect(function(ended: InputObject)
			if ended ~= input then
				return
			end
			local wasDrag = ghost ~= nil
			local at = Vector2.new(ended.Position.X, ended.Position.Y)
			finish()
			if wasDrag then
				lastDragEnd = os.clock()
				dropped(at)
			end
		end)
		button.Destroying:Once(finish)
	end

	local function emptySlot(order: number)
		local empty = Ui.make("TextButton", {
			Text = "",
			AutoButtonColor = false,
			Name = "Empty",
			LayoutOrder = order,
			BackgroundColor3 = Ui.Colors.Surface,
			BackgroundTransparency = 0.7,
			BorderSizePixel = 0,
			Parent = frame,
		})
		empty.SelectionImageObject = Ui.selectionImage()
		Ui.corner(empty, UiTheme.Radius.Slot)
	end

	-- The look shared by stack and gear slots: rarity tint, icon (or initials), name, an
	-- optional count badge and corner mark. Returns the button; the caller wires it.
	local function slotButton(
		name: string,
		id: string,
		itemName: string,
		c: { number },
		order: number,
		selected: boolean,
		label: string,
		count: number,
		mark: string?
	): TextButton
		local button = Ui.make("TextButton", {
			Name = name,
			LayoutOrder = order,
			Text = "",
			AutoButtonColor = true,
			BackgroundColor3 = Ui.rgb(UiTheme.tint(UiTheme.Palette.Surface, c, if selected then 0.28 else 0.12)),
			BorderSizePixel = 0,
			Parent = frame,
		})
		button:SetAttribute("ItemId", id)
		Ui.corner(button, UiTheme.Radius.Slot)
		button.SelectionImageObject = Ui.selectionImage()
		Ui.make("UIStroke", {
			Color = if selected then Ui.Colors.Accent else Ui.rgb(c),
			Thickness = if selected then 3 else UiTheme.SlotStroke,
			Transparency = if selected then 0 else 0.35,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = button,
		})
		local image = ItemIcons.imageFor(id)
		if image then
			Ui.make("ImageLabel", {
				Name = "Icon",
				BackgroundTransparency = 1,
				Image = image,
				Size = UDim2.fromScale(0.6, 0.6),
				Position = UDim2.fromScale(0.5, 0.4),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Parent = button,
			})
		else
			Ui.label(button, ItemIcons.initials(itemName), UDim2.fromScale(0.7, 0.4), {
				Name = "Initials",
				Position = UDim2.fromScale(0.5, 0.36),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Font = Enum.Font.GothamBold,
				TextColor3 = Ui.rgb(c),
				Scale = { 12, 24 },
			})
		end
		Ui.make("TextLabel", {
			Name = "Name",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -4, 0.26, 0),
			Position = UDim2.new(0, 2, 0.74, 0),
			Text = label,
			TextSize = math.max(10, Ui.MinText),
			TextTruncate = Enum.TextTruncate.AtEnd,
			Font = Enum.Font.Gotham,
			TextColor3 = Ui.Colors.Dim,
			Parent = button,
		})
		if count > 1 then
			Ui.make("TextLabel", {
				Name = "Count",
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(slot * 0.5, 14),
				Position = UDim2.new(1, -3, 0, 2),
				AnchorPoint = Vector2.new(1, 0),
				Text = "x" .. tostring(count),
				TextSize = math.max(11, Ui.MinText),
				TextXAlignment = Enum.TextXAlignment.Right,
				Font = Enum.Font.GothamBold,
				TextColor3 = Ui.Colors.Text,
				TextStrokeTransparency = 0.5,
				Parent = button,
			})
		end
		if mark then
			local pill = Ui.make("TextLabel", {
				Name = "Mark",
				Size = UDim2.fromOffset(18, 14),
				Position = UDim2.fromOffset(3, 3),
				BackgroundColor3 = Ui.Colors.Accent,
				Text = mark,
				TextSize = 11,
				Font = Enum.Font.GothamBold,
				TextColor3 = Ui.Colors.Panel,
				Parent = button,
			})
			Ui.corner(pill, 7)
		end
		return button
	end

	local function wire(button: TextButton, onTap: () -> (), press: (input: InputObject) -> ())
		button.Activated:Connect(Ui.once(function()
			if os.clock() - lastDragEnd < 0.25 then
				return
			end
			onTap()
		end))
		table.insert(
			connections,
			button.InputBegan:Connect(function(input: InputObject)
				if
					input.UserInputType == Enum.UserInputType.Touch
					or input.UserInputType == Enum.UserInputType.MouseButton1
				then
					press(input)
				end
			end)
		)
	end

	-- marksLeft: itemId -> packed count not yet shown (gear slots take theirs first)
	local function buildSlot(cell: GridLayout.Cell, order: number, view: View?, marksLeft: { [string]: number })
		local id = cell.id
		if not id then
			emptySlot(order)
			return
		end
		local item = ItemDb.get(id)
		if not item then
			return
		end
		local c = rarityRgb(item.rarity)
		local selected = view ~= nil and view.selected == id
		local left = marksLeft[id]
		local mark = if left and left > 0 then tostring(left) else nil
		if mark then
			marksLeft[id] = 0
		end
		local button = slotButton("Slot_" .. id, id, item.name, c, order, selected, item.name, cell.count or 0, mark)
		wire(button, function()
			opts.onSelect(id)
		end, function(input: InputObject)
			startDrag(c, ItemIcons.initials(item.name), opts.onDrop ~= nil, function(at: Vector2)
				if opts.onDrop then
					opts.onDrop(id, at)
				end
			end, input, button)
		end)
	end

	local function stashTab(): boolean
		return lastView ~= nil and lastView.marks ~= nil
	end

	-- A gear slot dropped on the other hub grid packs (stash -> loadout, Stash tab only) or
	-- unpacks (loadout -> stash) that instance.
	local function dropGear(g: Gear, at: Vector2)
		if g.kind == "gear" then
			return -- rolled pieces are not packed by drag yet
		end
		for _, other in live do
			if other.frame ~= frame and other.role and onScreen(other.frame) and other.contains(at) then
				if role == "stash" and other.role == "loadout" and stashTab() and not g.packed then
					Net.get("SetLoadout"):FireServer(g.uid, 1)
				elseif role == "loadout" and other.role == "stash" then
					Net.get("SetLoadout"):FireServer(g.uid, 0)
				end
				return
			end
		end
	end

	local function buildGearSlot(g: Gear, order: number, view: View?, marksLeft: { [string]: number })
		local catalogItem = ItemDb.get(g.id)
		if not catalogItem and g.kind ~= "gear" then
			return
		end
		-- a rolled base (Rift Edge ...) has no catalog entry: its row name stands in
		local item = catalogItem or { name = g.name or g.id }
		local d = display(g)
		local c = d.color
		local selected = view ~= nil and view.selected == g.uid
		local mark: string? = nil
		if g.packed and (marksLeft[g.id] or 0) > 0 then
			marksLeft[g.id] -= 1
			mark = "1"
		end
		local button = slotButton("Gear_" .. g.uid, g.id, item.name, c, order, selected, d.title, 1, mark)
		button:SetAttribute("GearUid", g.uid)
		wire(button, function()
			openInspect(g, gearActions(g, role, stashTab()), frame)
		end, function(input: InputObject)
			startDrag(c, ItemIcons.initials(item.name), role ~= nil, function(at: Vector2)
				dropGear(g, at)
			end, input, button)
		end)
	end

	local cue = Ui.label(parent, "▼", UDim2.fromOffset(16, 20), {
		AnchorPoint = Vector2.one,
		Position = UDim2.fromScale(1, 1),
		ZIndex = frame.ZIndex + 1,
		Visible = false,
	})
	local function updateCue()
		cue.Visible = frame.Visible
			and frame.CanvasPosition.Y + frame.AbsoluteWindowSize.Y < frame.AbsoluteCanvasSize.Y - 1
	end
	for _, property in { "CanvasPosition", "AbsoluteWindowSize", "AbsoluteCanvasSize", "Visible" } do
		frame:GetPropertyChangedSignal(property):Connect(updateCue)
	end

	local function linkSlots(slots: { TextButton }, cols: number)
		for i, button in slots do
			button.Selectable = true
			if (i - 1) % cols > 0 then
				button.NextSelectionLeft = slots[i - 1]
			end
			if i % cols > 0 and i < #slots then
				button.NextSelectionRight = slots[i + 1]
			end
			button.NextSelectionUp = slots[i - cols]
			button.NextSelectionDown = slots[i + cols]
			table.insert(
				connections,
				button.SelectionGained:Connect(function()
					local pitch = (slot + gap) * Device.hudScale
					local top = math.floor((i - 1) / cols) * pitch
					local bottom = top + pitch
					local height = frame.AbsoluteWindowSize.Y
					local y = frame.CanvasPosition.Y
					frame.CanvasPosition = Vector2.new(0, math.clamp(y, math.min(top, bottom - height), top))
				end)
			)
		end
	end

	-- OT-489: the stash grid (or a grid given ownedGear) shows the rolled pieces too, merged
	-- with the catalog weapons best rarity first.
	local function withOwned(gear: { Gear }, view: View?): { Gear }
		local owned = if view and view.ownedGear then view.ownedGear elseif role == "stash" then hubOwned else nil
		if not owned or #owned == 0 then
			return gear
		end
		local merged = table.clone(gear)
		for _, g in ownedSlots(owned, if view and view.equipped then view.equipped else hubEquipped) do
			table.insert(merged, g)
		end
		local titles: { [Gear]: string } = {}
		for _, g in merged do
			titles[g] = display(g).title
		end
		table.sort(merged, function(a: Gear, b: Gear): boolean
			local ra, rb = rarityOrder(a.rarity), rarityOrder(b.rarity)
			if ra ~= rb then
				return ra > rb
			end
			if titles[a] ~= titles[b] then
				return titles[a] < titles[b]
			end
			return `{a.kind}:{a.uid}` < `{b.kind}:{b.uid}`
		end)
		return merged
	end

	local function set(items: { [string]: number }, view: View?)
		lastItems, lastView = items, view
		lastColumns = columns()
		for _, c in frame:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		for _, conn in connections do
			conn:Disconnect()
		end
		table.clear(connections)
		local rest, gear = splitGear(items, if view and view.gear then view.gear else hubGear)
		gear = withOwned(gear, view)
		lastGearKey = gearKey(gear)
		local stacks = GridLayout.cells(rest, ItemDb, nil, nil, opts.split)
		local marksLeft: { [string]: number } = if view and view.marks then table.clone(view.marks) else {}
		-- gear and stacks merged best rarity first (gear first on a tie), then empty slots up to
		-- minCells and the end of the row
		local order, gi, si = 0, 1, 1
		while gi <= #gear or si <= #stacks do
			local g, cell = gear[gi], stacks[si]
			local cellItem = if cell and cell.id then ItemDb.get(cell.id) else nil
			order += 1
			if g and (not cellItem or rarityOrder(g.rarity) >= rarityOrder(cellItem.rarity)) then
				buildGearSlot(g, order, view, marksLeft)
				gi += 1
			else
				buildSlot(cell, order, view, marksLeft)
				si += 1
			end
		end
		local target = math.max(opts.minCells or 0, order)
		if lastColumns > 0 then
			target = math.ceil(target / lastColumns) * lastColumns
		end
		while order < target do
			order += 1
			emptySlot(order)
		end
		local slots: { TextButton } = {}
		for _, child in frame:GetChildren() do
			if child:IsA("TextButton") then
				slots[child.LayoutOrder] = child
			end
		end
		linkSlots(slots, lastColumns)
		updateCue()
	end

	-- the grid is laid out again when its width changes the number of columns (the first
	-- frame after parenting, rotation, a different HUD scale)
	local sizeConn = frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if columns() ~= lastColumns then
			task.defer(function()
				if frame.Parent then
					set(lastItems, lastView)
				end
			end)
		end
	end)

	-- a new HubState gear list redraws this grid only if the gear it shows changed
	local function refresh()
		if not frame.Parent or (lastView and lastView.gear) then
			return
		end
		local _, gear = splitGear(lastItems, hubGear)
		gear = withOwned(gear, lastView)
		if gearKey(gear) ~= lastGearKey then
			Nav.rebuild(frame, function()
				set(lastItems, lastView)
			end)
		end
	end
	live[frame] = { frame = frame, role = role, contains = contains, refresh = refresh }
	watchHubGear()

	local grid: Grid
	grid = {
		frame = frame,
		set = set,
		contains = contains,
		destroy = function()
			sizeConn:Disconnect()
			cue:Destroy()
			for _, conn in connections do
				conn:Disconnect()
			end
			live[frame] = nil
			frame:Destroy()
		end,
	}
	return grid
end

return InventoryGrid
