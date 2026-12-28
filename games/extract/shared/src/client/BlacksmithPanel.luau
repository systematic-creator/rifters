--!strict
-- The Hub Blacksmith panel (OT-289; D169, D174, docs/ui-style.md). Opened by the Blacksmith's
-- prompt in the plaza (HubBlacksmith on the server sends the state with `open`). Three tabs:
--   * Salvage: your gear (not what you wear) and what each piece breaks into;
--   * Craft: Weapon, Armor or Relic at each rarity your Smithing allows, with the cost;
--   * Upgrade: raise a piece one level, or reroll one of its affixes, with the cost.
-- Gear shows as a slot grid of tiles in rarity colours. Display only: every button sends one
-- request (an action and ids, never a value) and the server decides. Costs say Credits (C).
-- Controller: the panel traps the selection (Nav), LB/RB or the tabs switch, A selects, B
-- closes. It docks inside the TV-safe area; every text is at least 12 (18 on a TV through
-- Ui.MinText) and every button at least the 44 px touch target.
-- The pure parts (costText, yieldText, tiles, craftRows, rect) are tested offline.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Controls = require(Shared:WaitForChild("Controls"))
local ItemDb = require(Shared:WaitForChild("ItemDb"))
local SafeArea = require(Shared:WaitForChild("SafeArea"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))

local BlacksmithPanel = {}

BlacksmithPanel.Panel = "blacksmith" -- the Nav id
BlacksmithPanel.MinText = 12
BlacksmithPanel.Width = 640
BlacksmithPanel.Height = 480
BlacksmithPanel.Tabs = table.freeze({ "salvage", "craft", "upgrade" })
BlacksmithPanel.TabNames = table.freeze({ salvage = "Salvage", craft = "Craft", upgrade = "Upgrade" })
BlacksmithPanel.SlotNames = table.freeze({ weapon = "Weapon", armor = "Armor", relic = "Relic" })
BlacksmithPanel.RarityNames =
	table.freeze({ common = "Common", uncommon = "Uncommon", rare = "Rare", epic = "Epic", legendary = "Legendary" })
-- The Smithing level each rarity needs (D174 ladder, mirrored from SkillLevels.RarityLadder).
BlacksmithPanel.SmithingLevels = table.freeze({ common = 1, uncommon = 15, rare = 35, epic = 60, legendary = 85 })

local function itemName(id: string): string
	local def = ItemDb.get(id)
	return if def then def.name else id
end

-- "2 Cloth, 3 Scrap Metal": components in name order.
function BlacksmithPanel.yieldText(items: { [string]: number }?): string
	local parts: { { name: string, n: number } } = {}
	local list: { [string]: number } = items or {}
	for id, n in list do
		if n > 0 then
			table.insert(parts, { name = itemName(id), n = n })
		end
	end
	table.sort(parts, function(a, b)
		return a.name < b.name
	end)
	local out: { string } = {}
	for _, p in parts do
		table.insert(out, `{p.n} {p.name}`)
	end
	return table.concat(out, ", ")
end

-- "1,500 C + 10 Scrap Metal, 4 Wire".
function BlacksmithPanel.costText(cost: any): string
	if type(cost) ~= "table" then
		return ""
	end
	local coins = tostring(math.floor(cost.coins or 0))
	local formatted = string.reverse((string.gsub(string.reverse(coins), "(%d%d%d)", "%1,")))
	if string.sub(formatted, 1, 1) == "," then
		formatted = string.sub(formatted, 2)
	end
	local items = BlacksmithPanel.yieldText(cost.items)
	return if items ~= "" then `{formatted} C + {items}` else `{formatted} C`
end

-- Whether a view's wallet covers a cost (to grey out buttons; the server still decides).
function BlacksmithPanel.canPay(view: any, cost: any): boolean
	if type(view) ~= "table" or type(cost) ~= "table" then
		return false
	end
	if (view.coins or 0) < (cost.coins or 0) then
		return false
	end
	for id, n in cost.items or {} do
		if ((view.components or {})[id] or 0) < n then
			return false
		end
	end
	return true
end

export type Tile = { uid: string, title: string, sub: string, rarity: string, color: Color3, equipped: boolean }

-- The gear tiles of a tab: Salvage leaves out what you wear; Upgrade shows everything.
function BlacksmithPanel.tiles(view: any, tab: string): { Tile }
	local out: { Tile } = {}
	if type(view) ~= "table" or type(view.pieces) ~= "table" then
		return out
	end
	for _, p in view.pieces do
		if not (tab == "salvage" and p.equipped) then
			local rarity = ItemDb.Rarities[p.rarity]
			local c = if rarity then rarity.color else { 255, 255, 255 }
			table.insert(out, {
				uid = p.uid,
				title = p.name,
				sub = (BlacksmithPanel.SlotNames[p.slot] or p.slot) .. (if p.equipped then " · Equipped" else ""),
				rarity = p.rarity,
				color = Color3.fromRGB(c[1], c[2], c[3]),
				equipped = p.equipped == true,
			})
		end
	end
	return out
end

-- The craft options of one slot: every rarity, allowed or with the Smithing level it needs.
function BlacksmithPanel.craftRows(view: any, slot: string): { any }
	local out = {}
	if type(view) ~= "table" or type(view.craft) ~= "table" then
		return out
	end
	for _, c in view.craft do
		if c.slot == slot then
			table.insert(out, {
				rarity = c.rarity,
				label = BlacksmithPanel.RarityNames[c.rarity] or c.rarity,
				allowed = c.allowed == true,
				cost = BlacksmithPanel.costText(c.cost),
				affordable = BlacksmithPanel.canPay(view, c.cost),
			})
		end
	end
	return out
end

-- One craft row's button text: an allowed row names the slot and cost; a locked row names
-- the Smithing level its rarity needs, or stays vague for a rarity the ladder does not know.
function BlacksmithPanel.craftRowText(row: any, slotName: string): string
	if row.allowed then
		return `{row.label} {slotName}: {row.cost}`
	end
	local needed = BlacksmithPanel.SmithingLevels[row.rarity]
	return if needed then `{row.label}: needs Smithing {needed}` else `{row.label}: needs more Smithing`
end

-- The rect the panel docks in: centred in the TV-safe area.
function BlacksmithPanel.rect(w: number, h: number, margin: number): SafeArea.Rect
	return SafeArea.centered(SafeArea.area(w, h, margin), BlacksmithPanel.Width, BlacksmithPanel.Height)
end

-- ---------------------------------------------------------------- the panel

function BlacksmithPanel.mount(gui: Instance)
	local Ui = require(script.Parent:WaitForChild("Ui")) :: any
	local Nav = require(script.Parent:WaitForChild("Nav")) :: any
	local Device = require(script.Parent:WaitForChild("Device")) :: any

	local folder = ReplicatedStorage:WaitForChild("Blacksmith")
	local request = folder:WaitForChild("Request") :: RemoteEvent
	local stateEvent = folder:WaitForChild("State") :: RemoteEvent

	local touch = UiTheme.Touch
	local view: any = nil
	local tab = "salvage"
	local picked: string? = nil
	local craftSlot = "weapon"

	local function minText(t: any)
		Ui.minText(t, BlacksmithPanel.MinText)
	end
	local function label(parent: Instance, text: string, size: UDim2, props: { [string]: any }?): TextLabel
		local l = Ui.label(parent, text, size, props)
		minText(l)
		return l
	end
	local function button(parent: Instance, text: string, size: UDim2, fn: () -> ()): TextButton
		local b = Ui.button(parent, text, size, fn)
		minText(b)
		return b
	end
	local function dim(b: TextButton, on: boolean)
		b.AutoButtonColor = on
		b.TextTransparency = if on then 0 else 0.45
	end

	local panel = Ui.panel(gui, UDim2.fromOffset(BlacksmithPanel.Width, BlacksmithPanel.Height), UDim2.new(), nil)
	panel.Name = "BlacksmithPanel"
	panel.Visible = false
	local function place()
		local w, h = Device.screen()
		local r = Device.toSafeFrame(BlacksmithPanel.rect(w, h, Device.margin()))
		panel.Position = UDim2.fromOffset(r.x, r.y)
		panel.Size = UDim2.fromOffset(r.w, r.h)
	end
	place()
	Device.onChange(place)

	local top = touch + 40
	label(panel, "Blacksmith", UDim2.new(1, -(touch + 24), 0, 32), {
		Position = UDim2.fromOffset(12, 6),
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamBlack,
	})
	local close: () -> () = function() end
	local closeButton = button(panel, "X", UDim2.fromOffset(touch, touch), function()
		close()
	end)
	closeButton.Position = UDim2.new(1, -(touch + 8), 0, 4)

	local tabBar = Ui.make("Frame", {
		Size = UDim2.new(1, -24, 0, touch),
		Position = UDim2.fromOffset(12, 40),
		BackgroundTransparency = 1,
	})
	tabBar.Parent = panel
	Ui.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 8),
	}).Parent =
		tabBar
	local wallet = label(panel, "", UDim2.new(1, -24, 0, 22), {
		Position = UDim2.new(0, 12, 1, -28),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local left = Ui.list(panel, UDim2.new(0.5, -18, 1, -(top + 40)))
	left.Position = UDim2.fromOffset(12, top + 6)
	local right = Ui.list(panel, UDim2.new(0.5, -18, 1, -(top + 40)))
	right.Position = UDim2.new(0.5, 6, 0, top + 6)

	local render: () -> () = function() end
	local tabButtons: { [string]: TextButton } = {}
	for _, id in BlacksmithPanel.Tabs do
		tabButtons[id] = Ui.tab(tabBar, BlacksmithPanel.TabNames[id], function()
			tab = id
			picked = nil
			render()
		end)
		minText(tabButtons[id])
	end

	local function send(...: any)
		request:FireServer(...)
	end
	local function pieceOf(uid: string?): any
		for _, p in (if view then view.pieces else {}) or {} do
			if p.uid == uid then
				return p
			end
		end
		return nil
	end

	render = function()
		for id, b in tabButtons do
			Ui.setTabSelected(b, id == tab)
		end
		Ui.clear(left)
		Ui.clear(right)
		if not view then
			return
		end
		wallet.Text =
			`{BlacksmithPanel.costText({ coins = view.coins })} · Smithing {view.smithing} · Level {view.level}`
		if tab == "craft" then
			for _, slot in { "weapon", "armor", "relic" } do
				local b = button(left, BlacksmithPanel.SlotNames[slot], UDim2.new(1, -8, 0, touch), function()
					craftSlot = slot
					render()
				end)
				if slot == craftSlot then
					b.BackgroundColor3 = Ui.Colors.Accent
					b.TextColor3 = Ui.Colors.Panel
				end
			end
			for _, row in BlacksmithPanel.craftRows(view, craftSlot) do
				local text = BlacksmithPanel.craftRowText(row, BlacksmithPanel.SlotNames[craftSlot])
				local b = button(right, text, UDim2.new(1, -8, 0, touch), function()
					if row.allowed and row.affordable then
						send("craft", craftSlot, row.rarity)
					end
				end)
				dim(b, row.allowed and row.affordable)
			end
			return
		end
		local tiles = BlacksmithPanel.tiles(view, tab)
		if #tiles == 0 then
			label(
				left,
				if tab == "salvage" then "No gear to salvage." else "No gear yet. Craft some.",
				UDim2.new(1, -8, 0, touch)
			)
		end
		for _, t in tiles do
			local b = button(left, `{t.title}\n{t.sub}`, UDim2.new(1, -8, 0, touch + 12), function()
				picked = t.uid
				render()
			end)
			Ui.rarityGlow(b, t.color)
			if t.uid == picked then
				b.BackgroundColor3 = Ui.Colors.Accent
				b.TextColor3 = Ui.Colors.Panel
			end
		end
		local p = pieceOf(picked)
		if not p then
			label(right, "Pick a piece on the left.", UDim2.new(1, -8, 0, touch))
			return
		end
		label(right, p.name, UDim2.new(1, -8, 0, 26), { Font = Enum.Font.GothamBold })
		for _, a in p.affixes do
			label(right, a, UDim2.new(1, -8, 0, 20))
		end
		if tab == "salvage" then
			label(
				right,
				`Gives: {BlacksmithPanel.yieldText(p.salvage)}`,
				UDim2.new(1, -8, 0, 40),
				{ TextWrapped = true }
			)
			button(right, "Salvage", UDim2.new(1, -8, 0, touch), function()
				send("salvage", p.uid)
				picked = nil
			end)
		else
			if p.upgrade then
				local b = button(
					right,
					`Upgrade: {BlacksmithPanel.costText(p.upgrade)}`,
					UDim2.new(1, -8, 0, touch),
					function()
						send("upgrade", p.uid)
					end
				)
				dim(b, BlacksmithPanel.canPay(view, p.upgrade))
			else
				label(right, "At the highest level you can forge.", UDim2.new(1, -8, 0, touch))
			end
			if p.reroll then
				for i, a in p.affixes do
					local b = button(
						right,
						`Reroll {a}: {BlacksmithPanel.costText(p.reroll)}`,
						UDim2.new(1, -8, 0, touch),
						function()
							send("reroll", p.uid, i)
						end
					)
					dim(b, BlacksmithPanel.canPay(view, p.reroll))
				end
			end
		end
	end

	close = function()
		Ui.showPanel(panel, false)
		Nav.close(BlacksmithPanel.Panel)
	end
	local function open()
		render()
		Ui.showPanel(panel, true)
		Nav.open(BlacksmithPanel.Panel, {
			root = panel,
			first = function()
				return Nav.first(left) or Nav.first(tabBar) or closeButton
			end,
			onClose = function()
				Ui.showPanel(panel, false)
			end,
			trap = true, -- the selection stays in the panel; A selects, B closes
			hints = Controls.PanelHints,
		})
	end

	stateEvent.OnClientEvent:Connect(function(v: any)
		if type(v) ~= "table" then
			return
		end
		view = v
		if v.open and not panel.Visible then
			open()
		elseif panel.Visible then
			render()
		end
	end)
end

-- Mounts the panel once the hub HUD and the Blacksmith's remotes exist (guarded by the caller).
function BlacksmithPanel.start()
	local Players = game:GetService("Players")
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local booted = false
	local function tryBoot()
		if booted or not ReplicatedStorage:FindFirstChild("Blacksmith") or not playerGui:FindFirstChild("HubHud") then
			return
		end
		booted = true
		local ok, err = pcall(function()
			local gui = Instance.new("ScreenGui")
			gui.Name = "Blacksmith"
			gui.ResetOnSpawn = false
			gui.DisplayOrder = 5
			gui.Parent = playerGui
			BlacksmithPanel.mount(gui)
		end)
		if not ok then
			warn(`[EX] blacksmith panel failed: {err}`)
		end
	end
	ReplicatedStorage.ChildAdded:Connect(tryBoot)
	playerGui.ChildAdded:Connect(tryBoot)
	tryBoot()
end

return BlacksmithPanel
