--!strict
-- Hub salvage bench panel (OT-178; docs/loot_layers.md section 3, docs/ui-style.md). Opened by
-- the bench in the plaza (OpenPanel "salvage", HubSalvageBench on the server). It lists what in
-- your stash can be salvaged; pick an item and a count, see exactly what it gives, then
-- confirm. Display only: Confirm sends one BaseAction ({ action = "salvage", id, count }) and
-- the server decides; the list follows HubState.
-- Controller: the panel traps the selection (Nav), A selects, B closes. It docks inside the
-- TV-safe area like the other hub panels; every text is at least the ui-style floor (12; 18 on
-- a TV through Ui.MinText) and every button is at least the 44 px touch target.
-- The pure parts (rows, yieldText, request, clampCount, rect) are tested offline.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Controls = require(Shared:WaitForChild("Controls"))
local SafeArea = require(Shared:WaitForChild("SafeArea"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))

local SalvagePanel = {}

SalvagePanel.Panel = "salvage" -- the OpenPanel name
SalvagePanel.MinText = 12 -- ui-style.md section 2: primary text is at least 12
SalvagePanel.Width = 420
SalvagePanel.Height = 460
SalvagePanel.DetailHeight = 150 -- the pick: name, count stepper, what it gives, Confirm

export type Row = {
	id: string, -- catalog id (a weapon id salvages your cheapest unbound copies)
	name: string,
	have: number, -- how many you can put on the bench (unbound copies for gear)
	per: number, -- breaks down this many at a time
	gives: { [string]: number }, -- per `per` items
}

-- "3 Scrap Metal, 1 Rubber": a yield `times` over, components in name order.
function SalvagePanel.yieldText(gives: { [string]: number }, times: number, itemDb: any): string
	local parts: { { name: string, n: number } } = {}
	for id, n in gives do
		local def = itemDb.get(id)
		table.insert(parts, { name = if def then def.name else id, n = n * times })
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

-- The items a HubState can salvage, by name: stash counts for plain items, unbound instances
-- for gear. Anything that cannot be salvaged (components, bound, crafted, faction stock) or
-- that you have fewer of than it breaks down in is left out.
function SalvagePanel.rows(state: any, salvage: any, itemDb: any): { Row }
	local out: { Row } = {}
	if type(state) ~= "table" or type(state.stash) ~= "table" then
		return out
	end
	local gearCount: { [string]: number } = {}
	local isGear: { [string]: boolean } = {}
	for _, g in (if type(state.gear) == "table" then state.gear else {}) :: { any } do
		if type(g) == "table" and type(g.id) == "string" then
			isGear[g.id] = true
			if g.bound ~= true and salvage.canSalvage(g) then
				gearCount[g.id] = (gearCount[g.id] or 0) + 1
			end
		end
	end
	for id, n in state.stash :: { [string]: any } do
		local gives, per = salvage.yield(id)
		local have = if isGear[id] then gearCount[id] or 0 elseif type(n) == "number" then n else 0
		if gives and (isGear[id] or salvage.canSalvage(id)) and have >= per then
			local def = itemDb.get(id)
			table.insert(out, { id = id, name = if def then def.name else id, have = have, per = per, gives = gives })
		end
	end
	table.sort(out, function(a, b)
		return if a.name == b.name then a.id < b.id else a.name < b.name
	end)
	return out
end

-- A count you can salvage: a whole multiple of `per`, from `per` to the most you have.
function SalvagePanel.clampCount(row: Row, count: number): number
	local most = row.have - row.have % row.per
	local n = math.clamp(math.floor(count / row.per) * row.per, row.per, math.max(row.per, most))
	return n
end

-- The one BaseAction a confirm sends.
function SalvagePanel.request(row: Row, count: number): { action: string, id: string, count: number }
	return { action = "salvage", id = row.id, count = SalvagePanel.clampCount(row, count) }
end

-- Where the panel docks (screen pixels below the top bar): at the right of the title-safe area,
-- clear of the gear button and the controller hints, like the other hub panels.
function SalvagePanel.rect(w: number, h: number, scale: number, margin: number, hints: boolean): SafeArea.Rect
	local s = math.max(0.1, scale)
	return SafeArea.dockRight(
		SafeArea.area(w, h, margin),
		SalvagePanel.Width * s,
		SalvagePanel.Height * s,
		SalvagePanel.Width * s,
		SalvagePanel.Height * s,
		SafeArea.TopReserve * s,
		if hints then SafeArea.HintReserve * s else 0
	)
end

-- Runtime ----------------------------------------------------------------------------------

-- Hub HUD hook: mounts the panel in the hub's safe frame. hubPanel / closeHubPanel: the hub's
-- own docked panel, so only one panel is ever open (ui-style section 1).
function SalvagePanel.mount(gui: Instance, hubPanel: GuiObject?, closeHubPanel: (() -> ())?)
	local Ui = require(script.Parent:WaitForChild("Ui"))
	local Device = require(script.Parent:WaitForChild("Device"))
	local Nav = require(script.Parent:WaitForChild("Nav"))
	local Net = require(Shared:WaitForChild("Net"))
	local ItemDb = require(Shared:WaitForChild("ItemDb"))
	local Salvage = require(Shared:WaitForChild("Salvage"))

	local touch = UiTheme.Touch
	local function minText(t: any) -- labels and buttons alike get the text floor
		Ui.minText(t, SalvagePanel.MinText)
	end
	local state: any = nil
	local picked: string? = nil
	local count = 1

	local panel = Ui.panel(gui, UDim2.fromOffset(SalvagePanel.Width, SalvagePanel.Height), UDim2.new(), nil)
	panel.Name = "SalvagePanel"
	panel.Visible = false

	local title = Ui.label(panel, "Salvage bench", UDim2.new(1, -touch - 8, 0, 28), {
		Name = "Title",
		Font = Enum.Font.GothamBold,
		Scale = UiTheme.Type.Title,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	minText(title)
	local close: () -> ()
	local closeButton = Ui.button(panel, "X", UDim2.fromOffset(touch, touch), function()
		close()
	end)
	closeButton.Name = "Close"
	closeButton.Position = UDim2.new(1, -touch, 0, -8)
	minText(closeButton)

	local top = 36
	local list = Ui.list(panel, UDim2.new(1, 0, 1, -top - SalvagePanel.DetailHeight - 8))
	list.Name = "List"
	list.Position = UDim2.fromOffset(0, top)

	local detail = Ui.make("Frame", {
		Name = "Pick",
		Size = UDim2.new(1, 0, 0, SalvagePanel.DetailHeight),
		Position = UDim2.new(0, 0, 1, -SalvagePanel.DetailHeight),
		BackgroundTransparency = 1,
		Parent = panel,
	})
	local pickName = Ui.label(detail, "", UDim2.new(1, 0, 0, 24), {
		Name = "PickName",
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	minText(pickName)
	local render: () -> ()
	local function rowOf(id: string?): Row?
		for _, r in SalvagePanel.rows(state, Salvage, ItemDb) do
			if r.id == id then
				return r
			end
		end
		return nil
	end
	local function step(dir: number)
		local row = rowOf(picked)
		if row then
			count = SalvagePanel.clampCount(row, count + dir * row.per)
			render()
		end
	end
	local minus = Ui.button(detail, "-", UDim2.fromOffset(touch, touch), function()
		step(-1)
	end)
	minus.Name = "Less"
	minus.Position = UDim2.fromOffset(0, 28)
	minText(minus)
	local countLabel = Ui.label(detail, "", UDim2.fromOffset(72, touch), { Name = "Count" })
	countLabel.Position = UDim2.fromOffset(touch + 4, 28)
	minText(countLabel)
	local plus = Ui.button(detail, "+", UDim2.fromOffset(touch, touch), function()
		step(1)
	end)
	plus.Name = "More"
	plus.Position = UDim2.fromOffset(touch + 80, 28)
	minText(plus)
	local gives = Ui.label(detail, "", UDim2.new(1, 0, 0, 36), {
		Name = "Gives",
		Position = UDim2.fromOffset(0, 28 + touch + 4),
		TextColor3 = Ui.Colors.Dim,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	minText(gives)
	local confirm = Ui.button(detail, "Salvage", UDim2.new(1, 0, 0, touch), function()
		local row = rowOf(picked)
		if row then
			Net.get("BaseAction"):FireServer(SalvagePanel.request(row, count))
		end
	end)
	confirm.Name = "Confirm"
	confirm.Position = UDim2.new(0, 0, 1, -touch)
	-- the one primary action (ui-style section 3): Go fill, Ink text
	confirm.BackgroundColor3 = Ui.Colors.Accent
	confirm.TextColor3 = Ui.Colors.Panel
	minText(confirm)

	render = function()
		local rows = SalvagePanel.rows(state, Salvage, ItemDb)
		local row = rowOf(picked)
		if not row then
			picked = if rows[1] then rows[1].id else nil
			row = rows[1]
			count = if row then row.per else 1
		end
		Nav.rebuild(list, function()
			Ui.clear(list)
			if #rows == 0 then
				local empty = Ui.label(list, "Nothing in your stash can be salvaged.", UDim2.new(1, -8, 0, 36), {
					Name = "Empty",
					TextColor3 = Ui.Colors.Dim,
					TextWrapped = true,
					TextXAlignment = Enum.TextXAlignment.Left,
				})
				minText(empty)
			end
			for order, r in rows do
				local b = Ui.button(list, `{r.name}  x{r.have}`, UDim2.new(1, -8, 0, touch), function()
					if picked ~= r.id then
						picked = r.id
						count = r.per
						render()
					end
				end)
				b.Name = "Item_" .. r.id
				b.LayoutOrder = order
				b.TextXAlignment = Enum.TextXAlignment.Left
				if r.id == picked then
					b.BackgroundColor3 = Ui.Colors.Accent
					b.TextColor3 = Ui.Colors.Panel
				end
				minText(b)
			end
		end)
		detail.Visible = row ~= nil
		if row then
			count = SalvagePanel.clampCount(row, count)
			pickName.Text = row.name
			countLabel.Text = `{count} of {row.have}`
			gives.Text = "Gives: " .. SalvagePanel.yieldText(row.gives, count // row.per, ItemDb)
		end
	end

	local function place()
		local w, h = Device.screen()
		local hints = Device.mode == "gamepad" and Device.settings.showHints
		local r = Device.toSafeFrame(SalvagePanel.rect(w, h, Device.hudScale, Device.margin(), hints))
		panel.Position = UDim2.fromOffset(r.x, r.y)
		panel.Size = UDim2.fromOffset(r.w, r.h)
	end
	place()
	Device.onChange(place)

	close = function()
		Ui.showPanel(panel, false)
		Nav.close(SalvagePanel.Panel)
	end
	local function open()
		if closeHubPanel and hubPanel and hubPanel.Visible then
			closeHubPanel()
		end
		render()
		Ui.showPanel(panel, true)
		Nav.open(SalvagePanel.Panel, {
			root = panel,
			first = function()
				return Nav.first(list) or confirm
			end,
			onClose = function()
				Ui.showPanel(panel, false)
			end,
			trap = true, -- the selection stays in the panel; A selects, B closes
			hints = Controls.PanelHints,
		})
	end

	if hubPanel then
		-- a hub tab opened over the bench: the bench steps aside
		hubPanel:GetPropertyChangedSignal("Visible"):Connect(function()
			if hubPanel.Visible and panel.Visible then
				close()
			end
		end)
	end
	Net.get("OpenPanel").OnClientEvent:Connect(function(name: any)
		if name == SalvagePanel.Panel then
			if panel.Visible then
				close() -- a second use of the bench closes it
			else
				open()
			end
		elseif panel.Visible then
			close()
		end
	end)
	Net.get("HubState").OnClientEvent:Connect(function(s: any)
		state = s
		if panel.Visible then
			render()
		end
	end)
end

return SalvagePanel
