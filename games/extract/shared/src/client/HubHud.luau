--!strict
-- Hub UI: coins/level, last raid, stash + loadout, trader (sell), shop (buy), squad status,
-- and the faction panels (genre shop with tiers and CP, sell for CP, quests).
-- Phone-friendly: scaled for the screen and clear of the top bar (Device.applyScale),
-- 44 px tap targets, tabs at the top left (away from the move stick), tapping a booth
-- prompt again closes its panel, plus settings and the tutorial guide.
-- Controller: Y opens the menu (tabs, then Settings), L1/R1 switch tabs, B closes (Nav.luau),
-- X = prompts, B outside a panel = leave the squad (or skip the tutorial). No world action is
-- on the D-pad (OT-151).
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ItemDb = require(Shared:WaitForChild("ItemDb"))
local ItemIcons = require(Shared:WaitForChild("ItemIcons"))
local Config = require(Shared:WaitForChild("Config"))
local WeaponAffix = require(Shared:WaitForChild("WeaponAffix"))
local Weapons = require(Shared:WaitForChild("Weapons"))
local Net = require(Shared:WaitForChild("Net"))
local Strings = require(Shared:WaitForChild("Strings"))

local Controls = require(Shared:WaitForChild("Controls"))
local GridLayout = require(Shared:WaitForChild("GridLayout"))
local InputMode = require(Shared:WaitForChild("InputMode"))
local SafeArea = require(Shared:WaitForChild("SafeArea"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))

local ContractBoard = require(script.Parent.ContractBoard)
local DropSelectScreen = require(script.Parent.DropSelect)
local Device = require(script.Parent.Device)
local EvolutionPanel = require(script.Parent.EvolutionPanel)
local FactionPanel = require(script.Parent.FactionPanel)
local Guide = require(script.Parent.Guide)
local Hints = require(script.Parent.Hints)
local InventoryGrid = require(script.Parent.InventoryGrid)
local LevelCurve = require(Shared:WaitForChild("LevelCurve"))
local LevelBanner = require(script.Parent.LevelBanner)
local Nav = require(script.Parent.Nav)
local SettingsPanel = require(script.Parent.SettingsPanel)
local Ui = require(script.Parent.Ui)

local HubHud = {}
HubHud.ResearcherGuideEnabled = false -- No guide target until research ships.

function HubHud.start()
	local player = Players.LocalPlayer
	Device.start()
	Nav.start()
	local screen =
		Ui.make("ScreenGui", { Name = "HubHud", ResetOnSpawn = false, Parent = player:WaitForChild("PlayerGui") })
	require(script.Parent.PlayerSteps).start()
	-- One listener covers dynamic buttons, offer cards and faction tabs.
	screen.DescendantAdded:Connect(function(child: Instance)
		if child:IsA("GuiButton") then
			child.Activated:Connect(FactionPanel.click)
		end
	end)
	local _root, gui = Device.applyScale(screen) -- gui = inside the TV-safe margin

	-- Coins and level: a slim pill row at the top centre (raids and last raid are in the
	-- Stash header).
	local chipH = UiTheme.Components.ChipHeight
	local top = Ui.make("Frame", {
		Name = "TopPills",
		Size = UDim2.fromOffset(196, chipH),
		Position = UDim2.new(0.5, 0, 0, 8),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	local topLabel = Ui.chip(top, "...", UDim2.fromOffset(112, chipH), { TextColor3 = Ui.Colors.Warn }, "coin")
	local levelLabel = Ui.chip(top, "LV --", UDim2.fromOffset(78, chipH), {
		Position = UDim2.fromOffset(118, 0),
		TextColor3 = Ui.Colors.Info,
	}, "level")

	local updateBanner = LevelBanner.start(gui, 8 + chipH + 4 + UiTheme.Touch)
	local track = Ui.make("Frame", {
		Name = "LevelProgress",
		Size = UDim2.fromOffset(54, 3),
		Position = UDim2.fromOffset(130, chipH - 4),
		BackgroundColor3 = Ui.Colors.Surface,
		BorderSizePixel = 0,
		Parent = top,
	})
	local fill = Ui.make("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Ui.Colors.Info,
		BorderSizePixel = 0,
		Parent = track,
	})

	-- One status line under the pills: the squad status, replaced for 4 s by a toast, with
	-- the leave button as an inline icon at its end (ui-style sections 3 and 6).
	local status = Ui.make("Frame", {
		Name = "StatusLine",
		Size = UDim2.fromOffset(460, UiTheme.Touch),
		Position = UDim2.new(0.5, 0, 0, 8 + chipH + 4),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	local statusLabel = Ui.label(status, "", UDim2.new(1, -(UiTheme.Touch + 6), 0, 24), {
		Name = "Status",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		TextColor3 = Ui.Colors.Accent,
		TextStrokeTransparency = 0.4,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local leaveBtn = Ui.button(status, "", UDim2.fromOffset(UiTheme.Touch, UiTheme.Touch), function()
		Net.get("LeaveSquad"):FireServer()
	end)
	leaveBtn.Name = "LeaveSquad"
	leaveBtn.AnchorPoint = Vector2.new(1, 0)
	leaveBtn.Position = UDim2.fromScale(1, 0)
	leaveBtn.BackgroundTransparency = 0.4
	if not Ui.icon(leaveBtn, "leave", UiTheme.Components.StatusIcon, Ui.Colors.Danger) then
		leaveBtn.Text = "Leave"
		Ui.constrain(leaveBtn, UiTheme.Type.Caption)
	end
	leaveBtn.Visible = false
	local squadText, toastText = "", ""
	local inSquad, panelOpen = false, false
	local function updateStatus()
		if toastText ~= "" then
			statusLabel.Text = toastText
			statusLabel.TextColor3 = Ui.Colors.Text
		else
			statusLabel.Text = squadText
			statusLabel.TextColor3 = Ui.Colors.Accent
		end
		-- a panel opening hides the leave button (ui-style section 6, rule 6)
		leaveBtn.Visible = inSquad and not panelOpen
	end
	-- The Convergence objective (OT-044): one slim pinned line under the status line.
	local evolutionObjective = Ui.button(gui, "", UDim2.fromOffset(280, UiTheme.Touch), function() end)
	evolutionObjective.Name = "EvolutionObjective"
	evolutionObjective.Position = UDim2.new(0.5, 0, 0, 8 + chipH + 4 + UiTheme.Touch + 4)
	evolutionObjective.AnchorPoint = Vector2.new(0.5, 0)
	evolutionObjective.BackgroundTransparency = 0.6
	evolutionObjective.TextColor3 = Ui.Colors.Accent
	Ui.constrain(evolutionObjective, UiTheme.Type.Caption)

	-- The panel sits in the free band between the move-stick zone and the jump button on
	-- touch (InputMode.panelRect), at the right edge on keyboard and gamepad.
	local panel = Ui.panel(gui, UDim2.fromOffset(400, 300), UDim2.new(1, -8, 0.5, 0), Vector2.new(1, 0.5))
	panel.Visible = false
	local panelWidth, panelInner = 400, 384
	Ui.make("UISizeConstraint", { MaxSize = Vector2.new(420, 440), Parent = panel })
	local function placePanel()
		local w, h = Device.screen()
		local s = math.max(0.1, Device.hudScale)
		if Device.mode == "touch" then
			-- the free band between the move stick and the jump button (no overscan on phones)
			local rect =
				InputMode.panelRect({}, w, h, Device.mode, Device.settings.buttonScale, Device.settings.leftHanded)
			panelWidth = math.clamp(rect.w / s, 300, 420)
			local height = math.min(h / s - 16, 440)
			panel.Size = UDim2.fromOffset(panelWidth, height)
			panel.AnchorPoint = Vector2.new(0, 0.5)
			panel.Position = UDim2.new(0, rect.x / s + (rect.w / s - panelWidth) / 2, 0.5, 0)
		else
			-- Keyboard and controller: docked right inside the title-safe area (5 % on a TV),
			-- clear of the gear button above and the controller hints below, never larger
			-- than the space left (the store used to run off the right edge of the TV).
			local hints = Device.mode == "gamepad" and Device.settings.showHints
			local rect = SafeArea.dockRight(
				Device.safeArea(),
				400 * s,
				440 * s,
				420 * s,
				440 * s,
				SafeArea.TopReserve * s,
				if hints then SafeArea.HintReserve * s else 0
			)
			local r = Device.toSafeFrame(rect)
			panelWidth = r.w
			panel.Size = UDim2.fromOffset(r.w, r.h)
			panel.AnchorPoint = Vector2.new(0, 0)
			panel.Position = UDim2.fromOffset(r.x, r.y)
		end
		panelInner = panelWidth - 16
	end
	placePanel()
	Device.onChange(placePanel)
	local title =
		Ui.label(panel, "", UDim2.new(1, -50, 0, 26), { Font = Enum.Font.GothamBold, Scale = UiTheme.Type.Title })
	title.TextXAlignment = Enum.TextXAlignment.Left
	local syncTabs: () -> ()
	local function showPanel(visible: boolean)
		panel.Visible = visible
		panelOpen = visible
		Guide.setSuppressed(visible) -- the tutorial card steps aside while a panel is open
		updateStatus()
		syncTabs()
	end
	local closePanel: () -> ()
	local closeBtn = Ui.button(panel, "", UDim2.fromOffset(UiTheme.Touch, UiTheme.Touch), function()
		closePanel()
	end)
	closeBtn.Name = "Close"
	closeBtn.Position = UDim2.new(1, -UiTheme.Touch, 0, -8)
	closeBtn.BackgroundTransparency = 1
	if not Ui.icon(closeBtn, "close", UiTheme.Components.StatusIcon) then
		closeBtn.Text = "X"
	end
	local subtitle = Ui.label(panel, "", UDim2.new(1, 0, 0, 18), {
		Position = UDim2.fromOffset(0, 26),
		TextColor3 = Ui.Colors.Dim,
		Scale = UiTheme.Type.Caption,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	-- text screens (shop, factions): a scrolling list
	local list = Ui.list(panel, UDim2.new(1, 0, 1, -50))
	list.Position = UDim2.fromOffset(0, 48)
	-- grid screens (stash, trader): loadout strip, stash grid and a detail bar
	local inv = Ui.make("Frame", {
		Size = UDim2.new(1, 0, 1, -48),
		Position = UDim2.fromOffset(0, 48),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = panel,
	})
	local loadoutLabel = Ui.label(inv, "Loadout", UDim2.new(1, 0, 0, 16), {
		Scale = UiTheme.Type.Caption,
		TextColor3 = Ui.Colors.Dim,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local loadoutHolder = Ui.make("Frame", {
		Position = UDim2.fromOffset(0, 18),
		Size = UDim2.new(1, 0, 0, 140),
		BackgroundTransparency = 1,
		Parent = inv,
	})
	local stashLabel = Ui.label(inv, "Stash", UDim2.new(1, 0, 0, 16), {
		Scale = UiTheme.Type.Caption,
		TextColor3 = Ui.Colors.Dim,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local stashHolder = Ui.make("Frame", { BackgroundTransparency = 1, Parent = inv })
	local detail = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 56),
		BackgroundColor3 = Ui.Colors.Surface,
		BackgroundTransparency = 0.4,
		Parent = inv,
	})
	Ui.corner(detail, UiTheme.Radius.Slot)
	local detailName = Ui.label(detail, "", UDim2.new(1, -150, 0, 22), {
		Position = UDim2.fromOffset(8, 4),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local detailInfo = Ui.label(detail, "", UDim2.new(1, -150, 0, 20), {
		Position = UDim2.fromOffset(8, 28),
		TextColor3 = Ui.Colors.Dim,
		Scale = UiTheme.Type.Caption,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local detailA = Ui.button(detail, "", UDim2.fromOffset(68, UiTheme.Touch), function() end)
	detailA.AnchorPoint = Vector2.new(1, 0.5)
	detailA.Position = UDim2.new(1, -78, 0.5, 0)
	local detailB = Ui.button(detail, "", UDim2.fromOffset(68, UiTheme.Touch), function() end)
	detailB.AnchorPoint = Vector2.new(1, 0.5)
	detailB.Position = UDim2.new(1, -6, 0.5, 0)
	local detailActions: { a: (() -> ())?, b: (() -> ())? } = {}
	detailA.Activated:Connect(function()
		if detailActions.a then
			detailActions.a()
		end
	end)
	detailB.Activated:Connect(function()
		if detailActions.b then
			detailActions.b()
		end
	end)

	-- Tabs: a row at the top left (the bottom left is where the move stick starts)
	local tabs = Ui.make("Frame", {
		Size = UDim2.fromOffset(
			5 * UiTheme.Components.Tab + 5 * 6 + 96, -- five icon tabs and Character
			UiTheme.Components.Tab + UiTheme.Components.TabCaption
		),
		Position = UDim2.fromOffset(8, 8),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	Ui.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = tabs,
	})

	local selectedStoreOffer: string? = nil
	local state: any = nil
	local current = "stash"
	local currentFaction: string? = nil
	local factionTab = "shop" -- "shop" | "sell" | "quests"

	local function row(text: string, color: Color3?): Frame
		local r = Ui.make("Frame", { Size = UDim2.new(1, -8, 0, 30), BackgroundTransparency = 1, Parent = list })
		Ui.label(r, text, UDim2.fromScale(0.55, 1), {
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = color or Ui.Colors.Text,
		})
		return r
	end

	local function factionView(id: string?): any
		for _, f in state.factions or {} do
			if f.id == id then
				return f
			end
		end
		return nil
	end

	local render: () -> ()

	-- Stash and trader grids ------------------------------------------------------------
	local selectedId: string? = nil
	local function packedOf(id: string): number
		return if state and state.loadout then state.loadout[id] or 0 else 0
	end
	local function stashOf(id: string): number
		return if state and state.stash then state.stash[id] or 0 else 0
	end
	local function setPacked(id: string, n: number)
		Net.get("SetLoadout"):FireServer(id, math.clamp(n, 0, stashOf(id)))
	end
	local stashGrid: InventoryGrid.Grid
	local loadoutGrid: InventoryGrid.Grid
	local function selectItem(id: string)
		selectedId = id
		render()
	end
	loadoutGrid = InventoryGrid.new(loadoutHolder, {
		name = "LoadoutGrid",
		minCells = 8,
		onSelect = selectItem,
		onDrop = function(id: string, at: Vector2)
			if stashGrid.contains(at) then
				setPacked(id, packedOf(id) - 1)
			end
		end,
	})
	stashGrid = InventoryGrid.new(stashHolder, {
		name = "StashGrid",
		split = false,
		onSelect = selectItem,
		onDrop = function(id: string, at: Vector2)
			if current == "stash" and loadoutGrid.contains(at) then
				setPacked(id, packedOf(id) + 1)
			end
		end,
	})
	-- Reserve the detail bar and labels first. Let the loadout scroll before
	-- taking the last visible stash row. Both grids include 3 px padding per edge.
	local function gridHeights(height: number, pitch: number, rows: number, showLoadout: boolean)
		if showLoadout and height < 92 + 2 * pitch then
			local sharedHeight = math.max(0, math.floor((height - 74) / pitch)) * pitch
			return sharedHeight, sharedHeight, true
		end
		local available = height - 56 - 18 - (if showLoadout then 18 else 0)
		local count = math.max(0, math.floor(available / pitch))
		local strip = if showLoadout then math.min(rows, math.max(0, count - 1)) else 0
		return strip * pitch, (count - strip) * pitch, false
	end

	local function layoutInv(showLoadout: boolean)
		local slot = InventoryGrid.slotSize()
		local cols = GridLayout.columns(panelWidth - 2 * UiTheme.Components.PanelPadding - 16, slot, UiTheme.SlotGap)
		local rows = if state and state.capacity then GridLayout.rows(state.capacity.slots, cols) else 2
		local height = math.round(inv.AbsoluteSize.Y / Device.hudScale)
		local loadoutHeight, stashHeight, compact = gridHeights(height, slot + UiTheme.SlotGap, rows, showLoadout)
		loadoutLabel.Visible = showLoadout
		loadoutHolder.Visible = showLoadout
		local width = if compact then 0.5 else 1
		local x = if compact then 0.5 else 0
		loadoutLabel.Size = UDim2.new(width, 0, 0, 16)
		loadoutHolder.Size = UDim2.new(width, 0, 0, loadoutHeight)
		local y = if showLoadout and not compact then 18 + loadoutHeight else 0
		stashLabel.Size = UDim2.new(width, 0, 0, 16)
		stashLabel.Position = UDim2.new(x, 0, 0, y)
		stashHolder.Position = UDim2.new(x, 0, 0, y + 18)
		stashHolder.Size = UDim2.new(width, 0, 0, stashHeight)
	end
	inv:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		layoutInv(current == "stash")
	end)

	local function inspectHint(mode: string): string
		if mode == "gamepad" then
			return Device.glyph("ButtonA") .. " Inspect"
		end
		return if mode == "touch" then "Tap to inspect" else "Click to inspect"
	end

	local function lastRaidLabel(result: any): string
		if result == "extracted" then
			return "Extracted"
		elseif result == "died" then
			return "Died"
		elseif result == "mia" then
			return "Missing in action"
		elseif result == "disconnected" then
			return "Disconnected"
		elseif result == "recovered" then
			return "Recovered"
		elseif result == "server_closed" then
			return "Server closed"
		end
		return "Unknown"
	end

	local function renderDetail()
		local id = selectedId
		local item = if id then ItemDb.get(id) else nil
		if not id or not item or stashOf(id) <= 0 then
			selectedId = nil
			detailName.Text = inspectHint(Device.mode)
			detailName.Size = UDim2.new(1, -16, 0, 22)
			detailInfo.Size = UDim2.new(1, -16, 0, 20)
			detailName.TextColor3 = Ui.Colors.Text
			detailInfo.Text = if current == "stash"
				then (if Device.mode == "gamepad" then "Pack / Unpack" else "Drag to move")
				else ""
			detailA.Visible, detailB.Visible = false, false
			detailActions.a, detailActions.b = nil, nil
			return
		end
		detailName.Size = UDim2.new(1, -150, 0, 22)
		detailInfo.Size = UDim2.new(1, -150, 0, 20)
		detailName.Text = `{item.name} x{stashOf(id)}`
		detailName.TextColor3 = Ui.rarityColor(ItemDb, item.rarity)
		detailA.Visible, detailB.Visible = true, true
		if current == "stash" then
			detailInfo.Text = `{item.rarity} · {item.value}C · {item.weight} kg · packed {packedOf(id)}`
			detailA.Text, detailB.Text = "Unpack", "Pack"
			detailActions.a = function()
				setPacked(id, packedOf(id) - 1)
			end
			detailActions.b = function()
				setPacked(id, packedOf(id) + 1)
			end
		else
			detailInfo.Text = `{item.rarity} · {item.value}C each`
			detailA.Text, detailB.Text = "Sell 1", "Sell all"
			detailActions.a = function()
				FactionPanel.sell(id)
				Net.get("Sell"):FireServer(id, 1)
			end
			detailActions.b = function()
				FactionPanel.sell(id)
				Net.get("Sell"):FireServer(id, stashOf(id))
			end
		end
	end

	local function renderFaction(f: any)
		FactionPanel.render(f, {
			list = list,
			title = title,
			subtitle = subtitle,
			row = row,
			stash = state.stash,
			tab = factionTab,
			setTab = function(tab: string)
				factionTab = tab
				render()
			end,
		})
	end

	render = function()
		if not state then
			return
		end
		Ui.clear(list)
		list.Visible, inv.Visible = true, false
		if current == "faction" then
			local f = factionView(currentFaction)
			if f then
				renderFaction(f)
			end
			return
		elseif current == "factions" then
			title.Text = "Factions"
			subtitle.Text = "Visit a booth in the hub, or open one here"
			-- rows separated by thin dividers, no box per row
			for i, f in state.factions or {} do
				if i > 1 then
					Ui.divider(list)
				end
				local r = row(
					if f.status == "open" then `{f.name} · {f.tierName}` else `{f.name} · soon`,
					if f.status == "open" then nil else Ui.Colors.Dim
				)
				local openBtn = Ui.button(r, "Open", UDim2.new(0.4, -2, 1, 0), function()
					current = "faction"
					currentFaction = f.id
					factionTab = "shop"
					render()
				end)
				openBtn.Position = UDim2.fromScale(0.58, 0)
				openBtn.BackgroundTransparency = 0.4
			end
			return
		end
		if current == "stash" or current == "trader" then
			list.Visible, inv.Visible = false, true
			layoutInv(current == "stash")
			if current == "stash" then
				title.Text = "Stash and loadout"
				local last = if state.lastRaid then ` · last: {lastRaidLabel(state.lastRaid.result)}` else ""
				subtitle.Text = string.format(
					"Loadout %.1f/%d kg · %d/%d slots · raids %d%s",
					state.loadoutWeight,
					state.capacity.maxWeight,
					state.loadoutSlots,
					state.capacity.slots,
					state.stats.raids,
					last
				)
				loadoutGrid.set(state.loadout, { selected = selectedId })
				stashGrid.set(state.stash, { selected = selectedId, marks = state.loadout })
			else
				title.Text = "Trader"
				subtitle.Text = "Sell loot from your stash for Credits"
				stashGrid.set(state.stash, { selected = selectedId })
			end
			renderDetail()
			return
		elseif current == "shop" then
			title.Text = "Store"
			subtitle.Text = "Credits are earned in raids only"
			local gap = UiTheme.SlotGap
			local models: { [string]: any } = {}
			local storeDetail = Ui.make("Frame", {
				Name = "StoreOfferDetail",
				Size = UDim2.new(1, -8, 0, 0),
				LayoutOrder = 7,
				BackgroundTransparency = 1,
				Visible = false,
			})
			local function showStoreDetail(id: string?, navigate: boolean?)
				if not storeDetail.Parent then
					return
				end
				Ui.clear(storeDetail)
				local model = if id then models[id] else nil
				storeDetail.Visible = model ~= nil
				if not model then
					return
				end
				local o = model.offer
				local choice = GridLayout.offerState(o, state.coins)
				Ui.label(
					storeDetail,
					if model.weapon then model.weapon.title else model.name,
					UDim2.new(1, -16, 0, 26),
					{
						Position = UDim2.fromOffset(8, 2),
						Scale = UiTheme.Type.Title,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextColor3 = model.tint,
					}
				)
				local y = 30
				if model.weapon then
					Ui.chip(storeDetail, `Level {model.weapon.level}`, UDim2.fromOffset(88, 24), {
						Position = UDim2.fromOffset(8, y),
					})
					y += 27
				end
				local lines = if model.weapon then model.weapon.lines else { model.description }
				for _, line in lines do
					Ui.label(storeDetail, line, UDim2.new(1, -16, 0, if model.weapon then 18 else 28), {
						Position = UDim2.fromOffset(8, y),
						TextXAlignment = Enum.TextXAlignment.Left,
						TextWrapped = true,
						TextColor3 = Ui.Colors.Dim,
					})
					y += if model.weapon then 18 else 30
				end
				if choice.reason ~= "" then
					Ui.label(storeDetail, choice.reason, UDim2.new(1, -16, 0, 20), {
						Position = UDim2.fromOffset(8, y),
						TextXAlignment = Enum.TextXAlignment.Left,
						TextColor3 = Ui.Colors.Warn,
						Scale = UiTheme.Type.Caption,
					})
					y += 22
				end
				local touchHeight = math.max(44, math.ceil(44 / math.max(0.1, Device.hudScale)))
				local action = Ui.button(
					storeDetail,
					if o.maxed then choice.action else `Buy · {o.price}C`,
					UDim2.new(1, -16, 0, touchHeight),
					function()
						if choice.enabled and GridLayout.offerState(o, state.coins).enabled then
							FactionPanel.buy(o.price, nil, nil)
							Net.get("Buy"):FireServer(o.id, 1)
						end
					end
				)
				action.Name = "StoreOfferAction"
				action.Position = UDim2.fromOffset(8, y)
				action.Selectable = choice.enabled
				action.Active = choice.enabled
				action.Interactable = choice.enabled
				action.AutoButtonColor = choice.enabled
				action.BackgroundColor3 = if choice.enabled then Ui.Colors.Accent else Ui.Colors.Button
				action.TextColor3 = if choice.enabled then Ui.Colors.Panel else Ui.Colors.Dim
				storeDetail.Size = UDim2.new(1, -8, 0, y + touchHeight + 4)
				if navigate then
					task.spawn(function()
						task.wait()
						if not action.Parent or not storeDetail.Parent then
							return
						end
						list.CanvasPosition =
							Vector2.new(0, math.max(0, list.AbsoluteCanvasSize.Y - list.AbsoluteWindowSize.Y))
						if choice.enabled and Device.mode == "gamepad" then
							GuiService.SelectedObject = action
						end
					end)
				end
			end

			for sectionIndex, section in { { "supplies", "Supplies" }, { "gear", "Gear" }, { "bags", "Bags" } } do
				local group = {}
				for _, o in state.offers do
					if o.section == section[1] then
						table.insert(group, o)
					end
				end
				if #group == 0 then
					continue
				end
				Ui.label(list, section[2], UDim2.new(1, -8, 0, 24), {
					TextXAlignment = Enum.TextXAlignment.Left,
					Scale = UiTheme.Type.Title,
					LayoutOrder = 2 * sectionIndex - 1,
				})
				local grid = Ui.make("Frame", {
					Name = "StoreOfferGrid_" .. section[1],
					Size = UDim2.new(1, -8, 0, 0),
					LayoutOrder = 2 * sectionIndex,
					BackgroundTransparency = 1,
					Parent = list,
				})
				local gridLayout = Ui.make("UIGridLayout", {
					CellPadding = UDim2.fromOffset(gap, gap),
					SortOrder = Enum.SortOrder.LayoutOrder,
					Parent = grid,
				})
				local function resizeGrid()
					local scale = math.max(0.1, Device.hudScale)
					local width = if grid.AbsoluteSize.X > 0 then grid.AbsoluteSize.X / scale else panelInner - 16
					local geometry = GridLayout.offerGrid(width, #group, scale, Device.isTouch(), gap)
					gridLayout.FillDirectionMaxCells = geometry.columns
					gridLayout.CellSize = UDim2.fromOffset(geometry.w, geometry.h)
					grid.Size = UDim2.new(1, -8, 0, geometry.height)
				end
				grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(resizeGrid)
				resizeGrid()
				for i, o in group do
					local item = if o.itemId then ItemDb.get(o.itemId) else nil
					local weapon = if item and item.category == "weapon"
						then WeaponAffix.display(
							{ id = o.itemId, rarity = item.rarity, level = 1, prefixes = {} },
							ItemDb,
							Config.WeaponAffix,
							Weapons
						)
						else nil
					local name = if o.kind == "backpack"
						then `Backpack L{state.backpackLevel}`
						elseif item then item.name
						else o.id
					local tint = if weapon then Ui.rgb(weapon.color) else Ui.Colors.Text
					local description = if o.kind == "backpack"
						then "Adds backpack space and carry weight."
						elseif item and item.use == "heal" then `Restores {item.amount or 0} health.`
						elseif item and item.use == "battery" then `Recharges {item.amount or 0} seconds of flashlight.`
						else "A basic raid supply."
					models[o.id] = { offer = o, name = name, tint = tint, weapon = weapon, description = description }
					Ui.offerCard(grid, {
						id = o.id,
						order = i,
						name = name,
						tint = tint,
						initials = ItemIcons.initials(name),
						image = if item then ItemIcons.imageFor(o.itemId) else nil,
						glyph = if o.kind == "backpack" then "pack" else nil,
						cost = if o.maxed then "MAX" else tostring(o.price),
						costGlyph = if o.maxed then nil else "coin",
						weapon = weapon ~= nil,
						dimmed = o.maxed == true,
					}, function()
						selectedStoreOffer = o.id
						showStoreDetail(o.id, true)
					end)
				end
			end
			storeDetail.Parent = list
			showStoreDetail(selectedStoreOffer)
		end
	end

	-- keep the controller on the same row when the list is rebuilt (HubState updates)
	local renderBody = render
	local lastView = ""
	render = function()
		local view = `{current}:{currentFaction}:{factionTab}`
		if view ~= lastView then
			-- a different screen (tab, faction, shop section): the controller starts at its
			-- first element, not at the row number it had in the screen before
			lastView = view
			renderBody()
			Nav.refocus("hub_panel")
			return
		end
		Nav.rebuild(if inv.Visible then inv else list, renderBody)
	end

	local closeEvolution: (() -> ())? = nil -- set once the Convergence panel is mounted
	local function open(name: string)
		if closeEvolution then
			closeEvolution() -- both panels dock at the right: never two on top of each other
		end
		current = name
		showPanel(true)
		render()
		Nav.open("hub_panel", {
			root = panel,
			first = function()
				return Nav.first(if inv.Visible then inv else list)
			end,
			onClose = function()
				showPanel(false)
			end,
			trap = true, -- the selection stays inside the panel; LB / RB change tab, B closes
			hints = Controls.PanelHints,
		})
	end
	closePanel = function()
		showPanel(false)
		Nav.close("hub_panel")
	end

	local tabNames = { "stash", "trader", "shop", "factions" }
	local tabButtons: { TextButton } = {}
	local function addTab(name: string, text: string, extra: (() -> ())?)
		table.insert(
			tabButtons,
			Ui.tab(tabs, text, function()
				open(name)
				if extra then
					extra()
				end
			end, "tab_" .. name)
		)
	end
	addTab("stash", "Stash", function()
		if Guide.step() == "stash" then
			Net.get("TutorialAction"):FireServer("open_stash")
		end
	end)
	addTab("trader", "Trader")
	addTab("shop", "Store")
	addTab("factions", "Factions")
	syncTabs = function()
		for i, b in tabButtons do
			Ui.setTabSelected(b, panelOpen and tabNames[i] == current)
		end
	end
	local characterSheet = require(script.Parent.CharacterSheet).mount(gui, player)
	local character = Ui.button(tabs, "Character", UDim2.fromOffset(96, UiTheme.Touch), function()
		closePanel()
		Nav.close("hub_menu")
		characterSheet.open()
	end)
	character.LayoutOrder = 9
	local settingsApi = SettingsPanel.mount(gui, true)
	-- OT-151: Settings is the last button of the menu's tab row (Y), not a D-pad bind. It is
	-- not one of tabNames (LB / RB never land on it); it closes the menu and opens the panel.
	local settingsTab = Ui.tab(tabs, Strings.get("settings.title"), function()
		closePanel()
		Nav.close("hub_menu")
		settingsApi.toggle()
	end, "settings")
	local settingsHolder = settingsTab.Parent :: Frame
	local caption = settingsHolder:FindFirstChild("Caption")
	if caption and caption:IsA("TextLabel") then
		caption.TextWrapped = false
		-- Last tab has room to extend right without overlapping Factions.
		caption.AnchorPoint = Vector2.zero
		caption.Position = UDim2.fromOffset(-4, UiTheme.Components.Tab)
		caption.Size = UDim2.fromOffset(88, 22)
		caption.TextXAlignment = Enum.TextXAlignment.Left
	end
	settingsHolder.LayoutOrder = 10 -- after the four panel tabs
	Hints.mount(gui, Controls.HubHints)
	Guide.start(gui, true)
	local evolutionPanel = EvolutionPanel.mount(gui)
	closeEvolution = evolutionPanel.close
	ContractBoard.mount(gui, panel, closePanel) -- OT-138: the contract board (OpenPanel "contracts")
	require(script.Parent.SalvagePanel).mount(gui, panel, closePanel) -- OT-178: the salvage bench (OpenPanel "salvage")
	DropSelectScreen.mount(gui, panel, closePanel) -- OT-206: the Drop Select screen (SquadState select phase)
	evolutionObjective.Activated:Connect(function()
		if panel.Visible then
			closePanel()
		end
		evolutionPanel.open(state and state.evolution)
	end)

	-- Controller ------------------------------------------------------------
	local PRIORITY = Enum.ContextActionPriority.High.Value
	local PASS, SINK = Enum.ContextActionResult.Pass, Enum.ContextActionResult.Sink
	local function keys(id: string): { Enum.KeyCode }
		local out = {}
		for _, name in Controls.bindKeys(id) do
			table.insert(out, (Enum.KeyCode :: any)[name])
		end
		return out
	end
	local function updateSquadLabel(s: any)
		if s and s.phase == "select" then
			-- the Drop Select screen (OT-206) shows the pick; the status line keeps the timer
			squadText = `Choosing a drop on {s.mapName} · {s.secondsLeft}s`
		elseif s then
			local hint = if Device.mode == "gamepad" and Device.settings.showHints
				then ` · {Device.glyph("ButtonB")}: leave`
				else ""
			squadText = `Squad for {s.mapName}: {s.count}/{s.cap} · deploying in {s.secondsLeft}s{hint}`
		else
			squadText = ""
		end
		updateStatus()
	end
	local lastSquad: any = nil
	Device.onChange(function()
		updateSquadLabel(lastSquad)
		if inv.Visible then
			renderDetail()
		end
	end)

	-- Y: the menu (tabs). Inside a panel Y does nothing (B closes, L1/R1 switch tabs).
	ContextActionService:BindActionAtPriority("EX_HubMenu", function(_name: string, inputState: Enum.UserInputState)
		if Nav.blocking() then
			return PASS
		end
		if inputState == Enum.UserInputState.Begin then
			-- the tab row: A opens a tab, B closes the menu (LB / RB only work inside a panel)
			Nav.open("hub_menu", {
				root = tabs,
				first = tabButtons[1],
				trap = true,
				hints = Controls.ModalHints,
			})
		end
		return SINK
	end, false, PRIORITY, table.unpack(keys("menu")))

	-- L1 / R1: switch tab while a panel is open
	ContextActionService:BindActionAtPriority(
		"EX_HubTab",
		function(_name: string, inputState: Enum.UserInputState, input: InputObject)
			if inputState ~= Enum.UserInputState.Begin or not panel.Visible or Device.mode ~= "gamepad" then
				return PASS
			end
			local at = table.find(tabNames, if current == "faction" then "factions" else current) or 1
			local step = if input.KeyCode == Enum.KeyCode.ButtonL1 then -1 else 1
			open(tabNames[(at - 1 + step) % #tabNames + 1])
			return SINK
		end,
		false,
		PRIORITY,
		table.unpack(keys("tabs"))
	)

	-- B with no panel open: skip the tutorial (asks first), else leave the squad
	ContextActionService:BindActionAtPriority("EX_HubBack", function(_name: string, inputState: Enum.UserInputState)
		if inputState ~= Enum.UserInputState.Begin or Nav.active() or Device.mode ~= "gamepad" then
			return PASS
		end
		if Guide.requestSkip() then
			return SINK
		end
		if inSquad then
			Net.get("LeaveSquad"):FireServer()
			return SINK
		end
		return PASS
	end, false, Enum.ContextActionPriority.Medium.Value, Enum.KeyCode.ButtonB)

	Net.get("HubState").OnClientEvent:Connect(function(s: any)
		FactionPanel.onState(state, s)
		state = s
		characterSheet.update(s)
		topLabel.Text = tostring(s.coins)
		levelLabel.Text = `LV {s.level}`
		fill.Size = UDim2.fromScale(LevelCurve.progress(s.xp), 1)
		updateBanner(s.level)
		if s.evolution then
			evolutionObjective.Text = Strings.get(
				if s.evolution.state == "done" then "hub.evolution.objective_done" else "hub.evolution.objective"
			)
			evolutionPanel.update(s.evolution)
		end
		render()
	end)

	Net.get("OpenPanel").OnClientEvent:Connect(function(name: any)
		-- a second tap on the same prompt closes the panel
		local showing = if current == "faction" then "faction:" .. tostring(currentFaction) else current
		if panel.Visible and name == showing then
			closePanel()
			return
		end
		if name == "convergence" then
			if panel.Visible then
				closePanel()
			end
			evolutionPanel.open(state and state.evolution)
		elseif name == "stash" or name == "trader" or name == "shop" or name == "factions" then
			open(name)
		elseif type(name) == "string" and string.sub(name, 1, 8) == "faction:" then
			currentFaction = string.sub(name, 9)
			factionTab = "shop"
			open("faction")
		end
	end)

	Net.get("SquadState").OnClientEvent:Connect(function(s: any)
		lastSquad = s
		inSquad = s ~= nil
		updateSquadLabel(s)
		DropSelectScreen.update(s) -- opens on the select phase, closes otherwise
	end)

	local function showMessage(text: string)
		toastText = text
		updateStatus()
		task.delay(4, function()
			if toastText == text then
				toastText = ""
				updateStatus()
			end
		end)
	end
	Net.get("Message").OnClientEvent:Connect(FactionPanel.message)
	Net.get("Message").OnClientEvent:Connect(showMessage)

	if Config.Hub.LayoutV2 then
		game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt, who)
			if who == player and prompt.Name == "ResearcherTalk" then
				showMessage("Researcher: Come back soon.")
			end
		end)
	end
end

return HubHud
