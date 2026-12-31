--!strict
-- Hub faction panel: shop (tier locks, CP prices), sell (genre items for coins + CP) and
-- the quest board (daily/weekly quests, progress, claim). Display only: every button sends
-- a request (FactionBuy / FactionSell / FactionClaim) that the server validates.
-- `f` is one entry of HubState.factions (Faction.view). Outsource listing: quest board UI
-- polish (internal board).
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ItemDb = require(Shared:WaitForChild("ItemDb"))
local ItemIcons = require(Shared:WaitForChild("ItemIcons"))
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))
local Config = require(Shared:WaitForChild("Config"))
local GridLayout = require(Shared:WaitForChild("GridLayout"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local WeaponAffix = require(Shared:WaitForChild("WeaponAffix"))
local Weapons = require(Shared:WaitForChild("Weapons"))
local Net = require(Shared:WaitForChild("Net"))
local FactionWeeklyCap = require(Shared:WaitForChild("FactionWeeklyCap"))

local ContractBoard = require(script.Parent.ContractBoard)
local Device = require(script.Parent.Device)
local Ui = require(script.Parent.Ui)

local Sounds = require(Shared:WaitForChild("Sounds"))
local FactionPanel = {}

-- OT-510/OT-511 (spec 07 section 3, D209, D344, D345): the weekly FP allowance. The server
-- view carries `fpLeft` (FP this faction can still pay this week; the Ashfall Union's two
-- records share one count) and `fpAllowance`. These helpers turn that into panel text; they
-- are pure, so the panel model is testable without a client.

local WEEKDAYS = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }

-- The next weekly reset after `now`: Monday 00:00 UTC.
function FactionPanel.weekReset(now: number): number
	return FactionWeeklyCap.weekStart(FactionWeeklyCap.weekOf(now) + 1)
end

-- "Weekly FP resets Monday 7:00 PM" in the player's local time. `localTime` turns a time into
-- an os.date("*t") table; it defaults to the device clock's time zone.
function FactionPanel.resetText(now: number, localTime: ((number) -> any)?): string
	local at = FactionPanel.weekReset(now)
	local t = if localTime then localTime(at) else os.date("*t", at) :: any
	local hour = t.hour % 12
	local clock = `{if hour == 0 then 12 else hour}:{string.format("%02d", t.min)} {if t.hour < 12 then "AM" else "PM"}`
	return `Weekly FP resets {WEEKDAYS[t.wday]} {clock}`
end

-- Whether a faction's FP is counted with another faction's (the Ashfall Union).
function FactionPanel.sharedAllowance(f: any): boolean
	return FactionWeeklyCap.Shared[f.id] ~= nil
end

-- The weekly allowance line, or nil when the server sent no allowance (an older server).
function FactionPanel.weeklyText(f: any): string?
	local left, allowance = f.fpLeft, f.fpAllowance
	if type(left) ~= "number" or type(allowance) ~= "number" then
		return nil
	end
	local shared = if FactionPanel.sharedAllowance(f) then " (shared by the Ashfall Union)" else ""
	if left <= 0 then
		return `Weekly FP limit reached{shared}: sales and claims pay Credits and items only`
	end
	return `{left} of {allowance} FP left this week{shared}`
end

-- The FP a sale or claim worth `fp` pays now, and the reduced-FP text when the weekly limit
-- cuts it (nil when it pays in full).
function FactionPanel.capPreview(f: any, fp: number): (number, string?)
	local left = f.fpLeft
	if type(left) ~= "number" or fp <= left then
		return fp, nil
	end
	local paid = math.max(0, left)
	return paid, `{paid} of {fp} FP (weekly limit)`
end

local cache: { [string]: Sound } = {}
local function play(name: string)
	local def = Sounds[name]
	if not def or not def.id then
		return
	end
	local cached = cache[name]
	if cached then
		cached:Play()
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. tostring(def.id)
	sound.Volume = def.volume
	sound.Parent = game:GetService("SoundService")
	cache[name] = sound
	sound:Play()
end

function FactionPanel.click()
	play("ui_click")
end

-- Each response consumes one request, including a rejection. Rate-limited
-- requests may get no reply, so discard stale expectations too.
type Request = {
	expires: number,
	price: number?,
	faction: string?,
	cp: number?,
	item: string?,
	quest: string?,
	expiring: boolean?,
	accepted: boolean?,
}
local pending: { Request } = {}
local function expect(request: Request)
	table.insert(pending, request)
end

function FactionPanel.buy(price: number?, faction: string?, cp: number?)
	expect({ expires = os.clock() + 10, price = price, faction = faction, cp = cp })
end

function FactionPanel.sell(item: string)
	expect({ expires = os.clock() + 10, item = item })
end

function FactionPanel.message(text: string)
	-- Claimed carry-over quests disappear from Faction.view.
	if text == "Quest complete. Rewards added." then
		for _, request in pending do
			if request.quest then
				request.accepted = true
				break
			end
		end
	end
end

local function claimed(state: any, faction: string?, key: string): boolean?
	for _, f in state.factions or {} do
		if f.id == faction then
			for _, q in f.quests do
				if q.key == key then
					return q.claimed == true
				end
			end
		end
	end
	return nil
end

local function confirmed(request: Request, before: any, after: any): string?
	if request.item then
		if after.coins > before.coins and (after.stash[request.item] or 0) < (before.stash[request.item] or 0) then
			return "shop_purchase"
		end
	elseif request.price and request.price > 0 then
		if before.coins - after.coins == request.price then
			return "shop_purchase"
		end
	elseif request.quest then
		local was = claimed(before, request.faction, request.quest)
		local now = claimed(after, request.faction, request.quest)
		if was == false and (now or (now == nil and request.expiring and request.accepted)) then
			return "quest_claimed"
		end
	elseif request.cp and request.cp > 0 then
		for _, f in after.factions do
			if f.id == request.faction then
				for _, old in before.factions do
					if old.id == f.id and old.cp - f.cp == request.cp then
						return "shop_purchase"
					end
				end
			end
		end
	end
	return nil
end

function FactionPanel.onState(before: any, after: any)
	local request = table.remove(pending, 1)
	while request and request.expires < os.clock() do
		request = table.remove(pending, 1)
	end
	if request and before then
		local sound = confirmed(request, before, after)
		if sound then
			play(sound)
		end
	end
end

local PAD = 10

-- A row of the panel: transparent (no box inside the panel, ui-style section 1), with a thin
-- divider along its bottom edge so rows still read as separate.
local function card(list: Instance, name: string, height: number, order: number): Frame
	local frame = Ui.make("Frame", {
		Name = name,
		Size = UDim2.new(1, -8, 0, height),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		LayoutOrder = order,
		Parent = list,
	})
	local line = Ui.divider(frame)
	line.AnchorPoint = Vector2.new(0, 1)
	line.Position = UDim2.fromScale(0, 1)
	line.Size = UDim2.new(1, 0, 0, 1)
	return frame
end

local function label(
	parent: Instance,
	text: string,
	y: number,
	height: number,
	rightInset: number,
	color: Color3,
	bold: boolean
): TextLabel
	return Ui.label(parent, text, UDim2.new(1, -PAD - rightInset, 0, height), {
		Position = UDim2.fromOffset(PAD, y),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = color,
		TextWrapped = true,
		Font = if bold then Enum.Font.GothamBold else Enum.Font.Gotham,
	})
end

local function bar(parent: Instance, y: number, progress: number)
	local track = Ui.make("Frame", {
		Name = "ProgressTrack",
		Position = UDim2.fromOffset(PAD, y),
		Size = UDim2.new(1, -2 * PAD, 0, 7),
		BackgroundColor3 = Ui.Colors.Line,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = parent,
	})
	Ui.corner(track, 4)
	local ratio = math.clamp(progress, 0, 1)
	if ratio > 0 then
		local fill = Ui.make("Frame", {
			Name = "ProgressFill",
			Size = UDim2.fromScale(ratio, 1),
			BackgroundColor3 = Ui.Colors.Accent,
			BorderSizePixel = 0,
			Parent = track,
		})
		Ui.corner(fill, 4)
	end
end

local function rightButton(parent: Instance, text: string, width: number, y: number, onClick: () -> ()): TextButton
	local button = Ui.button(parent, text, UDim2.fromOffset(width, 44), onClick)
	button.Position = UDim2.new(1, -width - PAD, 0, y)
	return button
end

local function rewardChips(rewards: any): { string }
	local chips = {}
	if rewards.coins and rewards.coins > 0 then
		table.insert(chips, `{rewards.coins} Credits`)
	end
	if rewards.cp and rewards.cp > 0 then
		table.insert(chips, `{rewards.cp} FP`)
	end
	local ids: { string } = {}
	for id in rewards.items or {} do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ids do
		local item = ItemDb.get(id)
		table.insert(chips, `{rewards.items[id]}× {if item then item.name else id}`)
	end
	return chips
end

-- Listen directly for the authoritative beam state so the hub's non-Store panel
-- plumbing and the server payload stay unchanged. Never equip optimistically.
local equippedBeam: string? = nil
local refreshBeamDetail: ((boolean) -> ())? = nil
Net.get("HubState").OnClientEvent:Connect(function(state: any)
	local nextBeam = if state.cosmetics then state.cosmetics.beam else nil
	if equippedBeam ~= nextBeam then
		equippedBeam = nextBeam
		local focused = GuiService.SelectedObject
		local hadActionFocus = focused ~= nil and focused.Name == "FactionOfferAction"
		-- HubState also rebuilds the hub list. Refresh the surviving detail,
		-- not the old action that the controller was just using.
		task.defer(function()
			if refreshBeamDetail then
				refreshBeamDetail(hadActionFocus)
			end
		end)
	end
end)
local selectedByFaction: { [string]: string } = {}

local function offerEffect(item: any): string
	if not item then
		return ""
	elseif item.use == "heal" then
		return `Restores {item.amount or 0} health.`
	elseif item.use == "battery" then
		return `Recharges {item.amount or 0} seconds of flashlight.`
	elseif item.use == "stamina" then
		return "Refills sprint stamina."
	end
	return item.description or ""
end

local function showShop(f: any, list: ScrollingFrame)
	local header = Ui.make("Frame", {
		Name = "FactionShopStanding",
		Size = UDim2.new(1, -8, 0, 30),
		LayoutOrder = 2,
		BackgroundTransparency = 1,
		Parent = list,
	})
	Ui.chip(header, f.tierName, UDim2.new(0.30, -4, 1, 0))
	Ui.chip(header, `{f.cp} FP`, UDim2.new(0.21, -4, 1, 0), {
		Position = UDim2.fromScale(0.30, 0),
		TextColor3 = Ui.Colors.Warn,
	})
	Ui.chip(
		header,
		if f.nextTierCp
			then if type(f.cpTotal) == "number"
				then `Next rank in {math.max(0, f.nextTierCp - f.cpTotal)} FP`
				else `Next rank at {f.nextTierCp} FP`
			else "Max rank",
		UDim2.fromScale(0.49, 1),
		{ Position = UDim2.fromScale(0.51, 0) }
	)

	local grid = Ui.make("Frame", {
		Name = "FactionOfferGrid",
		Size = UDim2.new(1, -8, 0, 0),
		LayoutOrder = 3,
		BackgroundTransparency = 1,
		Parent = list,
	})
	local gridLayout = Ui.make("UIGridLayout", {
		CellPadding = UDim2.fromOffset(UiTheme.SlotGap, UiTheme.SlotGap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = grid,
	})
	local function resizeGrid()
		local scale = Device.hudScale
		local width = if grid.AbsoluteSize.X > 0 then grid.AbsoluteSize.X / math.max(0.1, scale) else 268
		local geometry = GridLayout.offerGrid(width, #f.offers, scale, Device.isTouch(), UiTheme.SlotGap)
		gridLayout.FillDirectionMaxCells = geometry.columns
		gridLayout.CellSize = UDim2.fromOffset(geometry.w, geometry.h)
		grid.Size = UDim2.new(1, -8, 0, geometry.height)
	end
	grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(resizeGrid)
	resizeGrid()

	local offers: { [string]: any } = {}
	local buttons: { [string]: TextButton } = {}
	local detail = Ui.make("Frame", {
		Name = "FactionOfferDetail",
		Size = UDim2.new(1, -8, 0, 0),
		LayoutOrder = 4,
		BackgroundTransparency = 1,
		Visible = false,
		Parent = list,
	})
	local function showDetail(id: string?, navigate: boolean?, restoreFocus: boolean?)
		if not detail.Parent then
			return
		end
		Ui.clear(detail)
		local view = if id then offers[id] else nil
		detail.Visible = view ~= nil
		if not view then
			return
		end
		local o = view.offer
		local state = GridLayout.offerState(o, f.cp, equippedBeam)
		local detailTitle = if view.weapon then view.weapon.title else view.name
		label(detail, detailTitle, 3, 25, PAD, view.tint, true)
		local y = 32
		if view.weapon then
			Ui.chip(detail, `Level {o.level}`, UDim2.fromOffset(90, 26), { Position = UDim2.fromOffset(PAD, y) })
			Ui.chip(detail, "Bound", UDim2.fromOffset(82, 26), {
				Position = UDim2.fromOffset(PAD + 96, y),
				TextColor3 = Ui.Colors.Warn,
			})
			y += 30
			for _, line in view.weapon.lines do
				label(detail, line, y, 18, PAD, Ui.Colors.Text, false)
				y += 18
			end
		elseif view.cosmetic then
			local swatch = Ui.make("Frame", {
				Position = UDim2.fromOffset(PAD, y),
				Size = UDim2.fromOffset(36, 24),
				BackgroundColor3 = Ui.rgb(view.cosmetic.color),
				BorderSizePixel = 0,
				Parent = detail,
			})
			Ui.corner(swatch, 4)
			y += 30
		elseif view.effect ~= "" then
			label(detail, view.effect, y, 23, PAD, Ui.Colors.Dim, false)
			y += 25
		end
		if state.reason ~= "" then
			label(detail, state.reason, y, 20, PAD, Ui.Colors.Warn, true)
			y += 22
		end
		local touchHeight = math.max(44, math.ceil(44 / math.max(0.1, Device.hudScale)))
		local actionText = if state.action == "Buy" then `Buy · {view.cost}` else state.action
		local action = Ui.button(detail, actionText, UDim2.new(1, -2 * PAD, 0, touchHeight), function()
			if not state.enabled then
				return
			end
			if state.mode == "owned" then
				Net.get("CosmeticEquip"):FireServer(o.cosmeticId)
			elseif state.mode == "affordable" then
				FactionPanel.buy(o.price, f.id, o.cpPrice)
				Net.get("FactionBuy"):FireServer(f.id, o.id, 1)
			end
		end)
		action.Name = "FactionOfferAction"
		action.Position = UDim2.fromOffset(PAD, y)
		action.Selectable = state.enabled
		action.Active = state.enabled
		action.Interactable = state.enabled
		action.AutoButtonColor = state.enabled
		action.BackgroundColor3 = if state.enabled then Ui.Colors.Accent else Ui.Colors.Button
		action.TextColor3 = if state.enabled then Ui.Colors.Panel else Ui.Colors.Dim
		detail.Size = UDim2.new(1, -8, 0, y + touchHeight + 4)
		if restoreFocus and Device.mode == "gamepad" and id then
			GuiService.SelectedObject = if state.enabled then action else buttons[id]
		end
		if navigate then
			task.spawn(function()
				task.wait()
				if not detail.Parent or not action.Parent then
					return
				end
				list.CanvasPosition = Vector2.new(0, math.max(0, list.AbsoluteCanvasSize.Y - list.AbsoluteWindowSize.Y))
				if state.enabled and Device.mode == "gamepad" then
					GuiService.SelectedObject = action
				end
			end)
		end
	end

	for i, o in f.offers do
		local item = if o.itemId then ItemDb.get(o.itemId) else nil
		local cosmetic = if o.cosmeticId then Cosmetics.get(o.cosmeticId) else nil
		local weapon = if o.kind == "weapon" and item
			then WeaponAffix.display({
				id = o.itemId,
				rarity = o.rarity or item.rarity,
				level = o.level or 1,
				prefixes = o.prefixes or {},
			}, ItemDb, Config.WeaponAffix, Weapons)
			else nil
		local name = if cosmetic then cosmetic.name elseif item then item.name else o.id
		local tint = if weapon then Ui.rgb(weapon.color) else Ui.Colors.Text
		local cost = if o.price == nil then `{o.cpPrice} FP` else `{o.price}C`
		local state = GridLayout.offerState(o, f.cp, equippedBeam)
		offers[o.id] = {
			offer = o,
			name = name,
			tint = tint,
			cost = cost,
			weapon = weapon,
			cosmetic = cosmetic,
			effect = offerEffect(item),
		}
		buttons[o.id] = Ui.offerCard(grid, {
			id = o.id,
			order = i,
			name = name,
			tint = tint,
			cost = cost,
			costGlyph = if o.price == nil then "cp" else "coin",
			initials = ItemIcons.initials(name),
			image = if item then ItemIcons.imageFor(o.itemId) else nil,
			swatch = if cosmetic then Ui.rgb(cosmetic.color) else nil,
			weapon = weapon ~= nil,
			dimmed = state.mode == "locked",
			badge = if state.mode == "locked"
				then `Rank {o.tier}: {o.tierName}`
				elseif state.mode == "owned" or state.mode == "equipped" then "Owned"
				else nil,
		}, function()
			selectedByFaction[f.id] = o.id
			showDetail(o.id, true)
		end)
	end
	showDetail(selectedByFaction[f.id])
	refreshBeamDetail = function(restoreFocus: boolean)
		showDetail(selectedByFaction[f.id], false, restoreFocus)
	end
end

local function showSell(f: any, ctx: any, start: number)
	local list = ctx.list
	local sold = 0
	for _, id in f.sellItems do
		local count = ctx.stash[id] or 0
		local item = ItemDb.get(id)
		if item and count > 0 then
			sold += 1
			local cp = math.floor(item.value * f.cpPerCoin)
			local frame = card(list, "Sell_" .. id, 114, start + sold)
			label(frame, `{item.name} ×{count}`, 6, 23, PAD, Ui.rarityColor(ItemDb, item.rarity), true)
			local _, reducedOne = FactionPanel.capPreview(f, cp)
			local eachFp = reducedOne or `{cp} FP`
			label(frame, `Each: {item.value} Credits + {eachFp}`, 30, 18, PAD, Ui.Colors.Dim, false)
			local _, reduced = FactionPanel.capPreview(f, cp * count)
			local allFp = reduced or `{cp * count} FP`
			label(frame, `All: {item.value * count} Credits + {allFp}`, 49, 18, PAD, Ui.Colors.Warn, false)
			local one = Ui.button(frame, "Sell 1", UDim2.new(0.5, -14, 0, 44), function()
				FactionPanel.sell(id)
				Net.get("FactionSell"):FireServer(f.id, id, 1)
			end)
			one.Position = UDim2.fromOffset(PAD, 69)
			local all = Ui.button(frame, `Sell all ({count})`, UDim2.new(0.5, -14, 0, 44), function()
				FactionPanel.sell(id)
				Net.get("FactionSell"):FireServer(f.id, id, count)
			end)
			all.Position = UDim2.new(0.5, 4, 0, 69)
		end
	end
	if sold == 0 then
		local empty = card(list, "EmptyStash", 48, start + 1)
		label(empty, "No loot this vendor buys is in your stash yet.", 5, 38, PAD, Ui.Colors.Dim, false)
	end
end

local function questCard(list: Instance, f: any, q: any, order: number)
	local chips = rewardChips(q.rewards)
	local ready = not q.claimed and q.progress >= q.count
	if ready then
		-- OT-511: show the FP the claim pays now when the weekly limit cuts it
		local fp = q.rewards.cp or 0
		local _, reduced = FactionPanel.capPreview(f, fp)
		local index = table.find(chips, `{fp} FP`)
		if reduced and index then
			chips[index] = reduced
		end
	end
	local chipRows = math.ceil(#chips / 2)
	local bottom = 109 + 29 * chipRows
	local frame = card(list, "Quest_" .. q.key, bottom + (if ready then 49 else 6), order)
	local state = if q.claimed then "Claimed" elseif ready then "Ready to claim" else `{q.progress} / {q.count}`
	if q.expiring then
		state ..= "  •  Expires soon"
	end

	label(frame, q.name, 6, 25, PAD, Ui.Colors.Text, true)
	label(frame, q.text, 33, 43, PAD, Ui.Colors.Dim, false)
	label(frame, state, 78, 19, PAD, if ready or q.expiring then Ui.Colors.Warn else Ui.Colors.Dim, true)
	bar(frame, 99, if q.count > 0 then q.progress / q.count else 0)
	for i, value in chips do
		local chip = Ui.label(frame, value, UDim2.new(0.5, -14, 0, 25), {
			Position = UDim2.new(
				if i % 2 == 1 then 0 else 0.5,
				if i % 2 == 1 then PAD else 4,
				0,
				109 + math.floor((i - 1) / 2) * 29
			),
			BackgroundColor3 = Ui.Colors.Line,
			BackgroundTransparency = 0.2,
			TextColor3 = Ui.Colors.Warn,
			TextWrapped = true,
		})
		Ui.corner(chip, 5)
	end
	if ready then
		local claim = rightButton(frame, "Claim reward", 132, bottom, function()
			expect({ expires = os.clock() + 10, faction = f.id, quest = q.key, expiring = q.expiring })
			Net.get("FactionClaim"):FireServer(f.id, q.key)
		end)
		claim.BackgroundColor3 = Ui.Colors.Accent
		claim.TextColor3 = Ui.Colors.Panel
	end
end

local function showQuests(f: any, list: Instance, order: number)
	order = ContractBoard.link(list, f.id, order) -- OT-138: the contract board
	for _, section in { { "daily", "Daily contracts" }, { "weekly", "Weekly contracts" } } do
		order += 1
		local header = card(list, section[1] .. "Header", 32, order)
		label(header, section[2], 4, 24, PAD, Ui.Colors.Warn, true)
		local count = 0
		for _, q in f.quests do
			if q.rotation == section[1] then
				count += 1
				order += 1
				questCard(list, f, q, order)
			end
		end
		if count == 0 then
			order += 1
			local empty = card(list, section[1] .. "Empty", 43, order)
			label(
				empty,
				"No contracts posted here yet. Check back after the next reset.",
				4,
				35,
				PAD,
				Ui.Colors.Dim,
				false
			)
		end
	end
end

function FactionPanel.render(f: any, ctx: any)
	refreshBeamDetail = nil
	local list = ctx.list
	ctx.title.Text = f.name
	if f.status ~= "open" then
		ctx.subtitle.Text = `{f.npcName} · Opening soon`
		local intro = card(list, "FactionIntro", 66, 1)
		label(intro, f.description, 6, 54, PAD, Ui.Colors.Dim, false)
		return
	end
	ctx.subtitle.Text = `{f.npcName} · {f.tierName} (Tier {f.tier})`

	local tabs = card(list, "FactionTabs", 44, 1)
	tabs.BackgroundTransparency = 1
	for i, tab in { { "shop", "Shop" }, { "sell", "Sell" }, { "quests", "Quests" } } do
		local button = Ui.button(tabs, tab[2], UDim2.new(1 / 3, -4, 1, 0), function()
			ctx.setTab(tab[1])
		end)
		button.Position = UDim2.new((i - 1) / 3, 1, 0, 0)
		if ctx.tab == tab[1] then
			button.BackgroundColor3 = Ui.Colors.Accent
			button.TextColor3 = Ui.Colors.Panel
		end
	end

	if ctx.tab == "shop" then
		showShop(f, list)
		return
	end

	local weekly = FactionPanel.weeklyText(f)
	local standing = card(list, "FactionStanding", if weekly then 118 else 78, 2)
	label(standing, f.description, 4, 26, PAD, Ui.Colors.Dim, false)
	label(standing, `{f.cp} FP to spend`, 31, 18, PAD, Ui.Colors.Text, true)
	local next = f.nextTierCp
	local progress = if next and next > 0 then f.cpTotal / next else 1
	local detail = if next
		then `{f.cpTotal} / {next} lifetime FP to next rank`
		else `{f.cpTotal} lifetime FP · Max rank`
	label(standing, detail, 49, 17, PAD, Ui.Colors.Warn, false)
	bar(standing, 68, progress)
	if weekly then
		label(standing, weekly, 80, 18, PAD, if (f.fpLeft or 0) <= 0 then Ui.Colors.Warn else Ui.Colors.Text, false)
		label(standing, FactionPanel.resetText(os.time()), 98, 17, PAD, Ui.Colors.Dim, false)
	end

	if ctx.tab == "sell" then
		showSell(f, ctx, 2)
	else
		showQuests(f, list, 2)
	end
end

return FactionPanel
