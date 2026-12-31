--!strict
-- The hub place: stash, trader (sell), shop (buy), loadout prep, and the map gateways
-- (walk in, or the Join squad prompt) that send squads to map places in reserved servers. Everything is validated against the
-- saved profile; the client only sends requests.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TeleportService = game:GetService("TeleportService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))
-- Drop Select (OT-205) loads on first use: only a squad whose countdown ended needs it.
local DropSelect: any = nil
local function loadDropSelect(): any
	if DropSelect == nil then
		DropSelect = require(Shared:WaitForChild("DropSelect"))
	end
	return DropSelect
end
-- Region unlocks (OT-267, D167) load on first use too, guarded: an offline hub spec with a fixed
-- module map still boots, and without the module no region is questline-gated (today's rule).
local RegionUnlocks: any = nil
local function loadRegionUnlocks(): any
	if RegionUnlocks == nil then
		local ok, mod = pcall(function()
			return require(Shared:WaitForChild("RegionUnlocks"))
		end)
		RegionUnlocks = if ok and type(mod) == "table" then mod else false
	end
	return if RegionUnlocks then RegionUnlocks else nil
end
-- Salvage (OT-178) loads on first use too: only a player at the salvage bench needs it.
local Salvage: any = nil
local function loadSalvage(): any
	if Salvage == nil then
		Salvage = require(Shared:WaitForChild("Salvage"))
	end
	return Salvage
end
-- DropSelect.Select (the hub keeps these between the countdown and the launch)
type DropSel = {
	mapId: string,
	info: any,
	members: { Player },
	leader: Player?,
	regionId: string,
	riftId: string?,
	endsAt: number,
	confirmed: boolean,
	lastRiftId: string?,
}
local Faction = require(Shared:WaitForChild("Faction"))
local FactionRegistry = require(Shared:WaitForChild("FactionRegistry"))
local Inventory = require(Shared:WaitForChild("Inventory"))
local ItemDb = require(Shared:WaitForChild("ItemDb"))
local MapList = require(Shared:WaitForChild("MapList"))
local PlaceIds = require(Shared:WaitForChild("PlaceIds"))
local RemoteArgs = require(Shared:WaitForChild("RemoteArgs"))
local Shop = require(Shared:WaitForChild("Shop"))
local Stash = require(Shared:WaitForChild("Stash"))

local AntiCheat = require(script.Parent.AntiCheat)
local Analytics = require(script.Parent.Analytics)
local Atmosphere = require(script.Parent.Atmosphere)
local Onboarding = require(script.Parent.Onboarding)
local ProfileStore = require(script.Parent.ProfileStore)
local Remotes = require(script.Parent.Remotes)
local Teleport = require(script.Parent.Teleport)
local function refreshStages()
	local place = ServerScriptService:FindFirstChild("Place")
	local mod = place and place:FindFirstChild("HubStageService")
	if mod and mod:IsA("ModuleScript") then
		(require(mod) :: any).refresh()
	end
end

local HubServer = {}
-- Set by HubEvolution.start (OT-044): the Convergence view in the HubState payload.
HubServer.evolutionView = nil :: ((profile: any) -> any)?
-- Set by HubServer.start: resend one player's HubState (HubEvolution uses it after a change).
HubServer.refresh = nil :: ((player: Player) -> ())?

-- OT-097: HubEvolution's Convergence events, logged here so every analytics call stays in the
-- files the analytics wiring test reads. Only these two names; any other is ignored.
function HubServer.logConvergence(player: Player, name: string, fields: any)
	if name == "convergence_chapter" then
		Analytics.log(player, "convergence_chapter", fields)
	elseif name == "convergence_ritual" then
		Analytics.log(player, "convergence_ritual", fields)
	end
end

export type World = {
	deployBoards: { [string]: BasePart }, -- mapId -> the gateway part that carries the Join squad prompt
	deployTriggers: { [string]: BasePart }?, -- mapId -> the walk-in queue zone (touching it joins)
	deployIndicators: { [string]: BillboardGui }?, -- mapId -> the squad billboard above the gateway
	trader: BasePart,
	shop: BasePart,
	stash: BasePart,
	factionBooths: { [string]: BasePart }?, -- factionId -> the NPC part that gets the prompt
}

type Squad = { mapId: string, regionId: string, members: { Player }, launchAt: number }

-- Walking into a gateway: a touch rejoins at most this often per player, and only counts when the
-- character's root is inside the queue zone (plus this slack), so a stray limb or a teleport far
-- away does not queue anyone.
HubServer.GateTouchCooldown = 1.5
HubServer.GateSlack = 2

-- True when `point` (world) is inside the box `cf` x `size`, grown by `slack` on every side.
function HubServer.insideZone(cf: CFrame, size: Vector3, point: Vector3, slack: number): boolean
	local p = cf:PointToObjectSpace(point)
	return math.abs(p.X) <= size.X / 2 + slack
		and math.abs(p.Y) <= size.Y / 2 + slack
		and math.abs(p.Z) <= size.Z / 2 + slack
end

-- The status line under a gateway's billboard pips. `choosing` (OT-205) counts this map's
-- squads in Drop Select; it shows while no new squad is gathering.
function HubServer.gatewayStatus(count: number, cap: number, secondsLeft: number?, choosing: number?): string
	if count <= 0 then
		if choosing and choosing > 0 then
			return if choosing == 1 then "1 squad choosing a drop" else `{choosing} squads choosing a drop`
		end
		return "Walk in to join"
	elseif count >= cap then
		return `{count}/{cap} in squad, full`
	elseif secondsLeft and secondsLeft > 0 then
		return `{count}/{cap} in squad, launching in {secondsLeft}s`
	end
	return `{count}/{cap} in squad, launching`
end

local function mapInfo(mapId: string): any
	for _, m in MapList do
		if m.id == mapId then
			return m
		end
	end
	return nil
end

-- Squad queues (OT-141): one queue per map and region. The default region is the map id, and
-- its key is the plain map id, so a queue key from before regions still names the same queue.
function HubServer.queueKey(mapId: string, regionId: string?): string
	if regionId == nil or regionId == mapId then
		return mapId
	end
	return `{mapId}:{regionId}`
end

-- The map and region of a queue key (a plain map id is that map's default region).
function HubServer.parseQueueKey(key: string): (string, string)
	local mapId, regionId = string.match(key, "^([^:]+):([^:]+)$")
	if mapId and regionId then
		return mapId, regionId
	end
	return key, key
end

-- The region a squad may queue for: one of the map's MapList regions (default: the map id).
-- Anything else (unknown, hostile, another map's region) gives nil.
function HubServer.regionFor(info: any, regionId: any): string?
	if type(info) ~= "table" then
		return nil
	end
	if regionId == nil then
		return info.id
	end
	if type(regionId) ~= "string" or #regionId > 32 then
		return nil
	end
	local regions = if type(info.regions) == "table" then info.regions else { info.id }
	return if table.find(regions, regionId) then regionId else nil
end

local function offerPrice(offer: any, profile: any): number
	if offer.kind == "backpack" then
		return offer.price + (offer.priceStep or 0) * (profile.backpackLevel - 1)
	end
	return offer.price
end

-- The packed gear instances (loadoutGear uids that are still in the stash), in order.
local function packedGear(profile: any): { any }
	local out = {}
	for _, uid in profile.loadoutGear do
		local g = Stash.findGear(profile.gear, uid)
		if g then
			table.insert(out, g)
		end
	end
	return out
end

-- Keep the saved loadout within what the stash holds and what the backpack fits: counts
-- first, then packed gear (each instance one slot at its catalog weight) in packing order.
local function clampLoadout(profile: any)
	Stash.normalizeGear(profile, Config)
	local capacity = Stash.capacity(profile.backpackLevel, Config)
	local wanted: { [string]: number } = {}
	for id, n in profile.loadout do
		local have = profile.stash[id] or 0
		if have > 0 then
			wanted[id] = math.min(n, have)
		end
	end
	local inv = Inventory.fromCounts(wanted, capacity, ItemDb)
	profile.loadout = inv.items
	local kept: { string } = {}
	local packed: { any } = {}
	for _, g in packedGear(profile) do
		table.insert(packed, g)
		if Inventory.fitsWithGear(inv, packed, ItemDb) then
			table.insert(kept, g.uid)
		else
			table.remove(packed)
		end
	end
	profile.loadoutGear = kept
end

-- What the client sees per catalog id: counts plus gear instances (until the grid shows
-- instances, OT-072), so a weapon still reads as "fire_axe x2".
local function mergedCounts(counts: { [string]: number }, gear: { any }): { [string]: number }
	local out = table.clone(counts)
	for id, n in Stash.gearCounts(gear) do
		out[id] = (out[id] or 0) + n
	end
	return out
end

-- The gear list for the client: identity, rolled fields and the trader price. Stats are
-- derived on demand (never sent as stored fields the client could echo back).
local function gearView(profile: any): { any }
	local out = {}
	for _, g in profile.gear do
		table.insert(out, {
			uid = g.uid,
			id = g.id,
			rarity = g.rarity,
			level = g.level,
			prefixes = g.prefixes,
			durability = g.durability,
			value = if g.bound then 0 else Stash.gearValue(g, ItemDb, Config),
			bound = g.bound == true,
			packed = table.find(profile.loadoutGear, g.uid) ~= nil,
		})
	end
	return out
end

local function prompt(part: BasePart, action: string, object: string): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.ObjectText = object
	p.MaxActivationDistance = 12
	p.RequiresLineOfSight = false
	p.GamepadKeyCode = Enum.KeyCode.ButtonX -- Controls.PromptGamepadKey
	-- Touch: the prompt itself is the button (tap to open, tap again to close).
	p.ClickablePrompt = true
	p.HoldDuration = 0
	p.Parent = part
	return p
end

-- The salvage bench (OT-178; docs/loot_layers.md section 3): breaks `count` of a stash item,
-- or gear (one instance by uid, or the cheapest unbound instances of a weapon id), into the
-- fixed components of `salvage` (shared/Salvage). Everything is checked before anything
-- changes: the item can be salvaged (no component, bound, crafted or faction-exclusive
-- stock), the player owns that many, and a keepsake that breaks down in pairs is salvaged
-- in pairs. Returns whether it happened and the message to show; the caller saves once.
-- OT-501 (spec 06 section 4.2, D89, D107): the free Camp Kit is claimed at the stash whenever
-- nothing packed is a weapon. The kit (crowbar, 2 bandages, 1 battery, 1 Zip Soda) joins the
-- next raid; what comes back stays in the camp stash, worth 0 and never sold, salvaged,
-- delivered or vaulted. Deploying from the stash with no weapon packed claims it.
HubServer.CampKitNoSale = "Camp Kit items cannot be sold."
HubServer.CampKitNoSalvage = "Camp Kit items cannot be salvaged."
function HubServer.claimCampKit(profile: any): (boolean, string?)
	Stash.normalizeGear(profile, Config)
	return Stash.claimCampKit(profile)
end

function HubServer.salvage(profile: any, id: string, count: number, salvage: any): (boolean, string)
	Stash.normalizeGear(profile, Config)
	local gained: { [string]: number } = {}
	local function add(gives: { [string]: number }, times: number)
		for component, n in gives do
			gained[component] = (gained[component] or 0) + n * times
		end
	end
	if Stash.isUid(id) or Stash.isWeapon(id) then
		local list: { any }
		if Stash.isUid(id) then
			local g = Stash.findGear(profile.gear, id)
			if not g then
				return false, "You do not have that."
			elseif g.bound then
				return false, "Bound to you."
			elseif Stash.isCampGear(g) then
				return false, HubServer.CampKitNoSalvage
			end
			list = { g }
		else
			list = Stash.cheapestGear(profile, id, count, ItemDb, Config, true)
			if #list < count then
				return false, "You do not have that many."
			end
		end
		for _, g in list do
			local gives, per = salvage.yield(g.id)
			if not gives or per ~= 1 or not salvage.canSalvage(g) then
				return false, "That cannot be salvaged."
			end
			add(gives, 1) -- the instance's affixes give nothing extra
		end
		for _, g in list do
			Stash.takeGear(profile, g.uid)
		end
	else
		local gives, per = salvage.yield(id)
		if not gives or not salvage.canSalvage(id) then
			return false, "That cannot be salvaged."
		elseif count % per ~= 0 then
			return false, `That breaks down {per} at a time.`
		elseif (profile.stash[id] or 0) < count then
			return false, "You do not have that many."
		end
		Stash.remove(profile.stash, { [id] = count })
		add(gives, count // per)
	end
	Stash.add(profile.stash, gained, Config.StashItemCap)
	clampLoadout(profile)
	local ids: { string } = {}
	for component in gained do
		table.insert(ids, component)
	end
	table.sort(ids)
	local parts: { string } = {}
	for _, component in ids do
		local def = ItemDb.get(component)
		table.insert(parts, `{gained[component]} {if def then def.name else component}`)
	end
	return true, "Salvaged into " .. table.concat(parts, ", ") .. "."
end

function HubServer.start(world: World)
	Remotes.init()
	Atmosphere.apply("hub_void", { "town_day" })

	local squads: { [string]: Squad } = {}
	local memberOf: { [Player]: string } = {}
	-- OT-205: squads whose gather countdown ended, choosing a drop (out of the queue table)
	local selects: { DropSel } = {}
	local selectOf: { [Player]: DropSel } = {}
	local function todayUtc(): string
		return os.date("!%Y-%m-%d") :: string
	end
	-- OT-267: a Drop Select leader's unlock state for a map, from their server-loaded profile
	-- (the client only asks). Read on every pick and at launch, so it follows a new leader and a
	-- questline finished mid-select. No profile: every gated region stays locked.
	local function unlockOfFor(info: any): (leader: any) -> ({ [string]: boolean }?, { [string]: string }?)
		return function(leader: any)
			local mod = loadRegionUnlocks()
			if mod == nil or type(info) ~= "table" then
				return nil, nil
			end
			local profile = ProfileStore.get(leader)
			local quests = if type(profile) == "table" then profile.quests else nil
			return mod.stateFor(info, quests), mod.lockedBy(info, quests)
		end
	end

	-- OT-197: each player's own status word on the gateway band row ("In range", amber
	-- "Under-levelled", grey "Outgrown"). A BillboardGui in that player's PlayerGui, the same
	-- size and place as the shared indicator, so the word sits beside the indicator's band text.
	-- Guidance only: nothing blocks entry.
	-- LevelDisplay and Regions load on first use, not at the top, so the offline hub specs (fixed
	-- module maps) still boot HubServer; a failed load only skips the words.
	local levelMods: { LevelDisplay: any, Regions: any }? = nil
	local function paintLevels(player: Player, level: number)
		local playerGui = player:FindFirstChildOfClass("PlayerGui")
		if not playerGui or not world.deployIndicators then
			return
		end
		if levelMods == nil then
			local okLd, ld = pcall(require, Shared:WaitForChild("LevelDisplay"))
			local okRegions, regions = pcall(require, Shared:WaitForChild("Regions"))
			levelMods = if okLd and okRegions then { LevelDisplay = ld, Regions = regions } else nil
			if levelMods == nil then
				return
			end
		end
		local LevelDisplay = (levelMods :: any).LevelDisplay
		local Regions = (levelMods :: any).Regions
		for mapId, indicator in (world.deployIndicators :: any) :: { [string]: BillboardGui } do
			local bandLabel = indicator:FindFirstChild("Band")
			local band = Regions.bandOf(mapId)
			local lintel = indicator.Parent
			if band and bandLabel and bandLabel:IsA("TextLabel") and lintel and lintel:IsA("BasePart") then
				local name = "GatewayLevel_" .. mapId
				local gui = playerGui:FindFirstChild(name)
				if not gui then
					local g = Instance.new("BillboardGui")
					g.Name = name
					g.ResetOnSpawn = false
					g.Adornee = lintel
					g.Size = indicator.Size
					g.StudsOffsetWorldSpace = indicator.StudsOffsetWorldSpace
					g.AlwaysOnTop = indicator.AlwaysOnTop
					g.LightInfluence = 0
					g.MaxDistance = indicator.MaxDistance
					local split = bandLabel.Size.X.Scale
					local word = Instance.new("TextLabel")
					word.Name = "Status"
					word.Size = UDim2.fromScale(1 - split, bandLabel.Size.Y.Scale)
					word.Position = UDim2.fromScale(split, bandLabel.Position.Y.Scale)
					word.BackgroundTransparency = 1
					word.TextScaled = true
					word.Font = Enum.Font.GothamBold
					word.TextStrokeTransparency = 0.2
					word.TextXAlignment = Enum.TextXAlignment.Left
					word.Parent = g
					g.Parent = playerGui
					gui = g
				end
				local word = (gui :: Instance):FindFirstChild("Status")
				if word and word:IsA("TextLabel") then
					local _, text, color = LevelDisplay.status(level, band)
					word.Text = text or ""
					if color then
						word.TextColor3 = Color3.fromRGB(color[1], color[2], color[3])
					end
				end
			end
		end
	end

	local function sendState(player: Player)
		local profile = ProfileStore.get(player)
		if not profile then
			return
		end
		local offers = {}
		for _, o in Shop do
			local maxed = o.kind == "backpack" and profile.backpackLevel >= Config.Backpack.MaxLevel
			table.insert(offers, {
				id = o.id,
				section = o.section,
				kind = o.kind,
				itemId = o.itemId,
				price = offerPrice(o, profile),
				maxed = maxed,
			})
		end
		local maps = {}
		for _, m in MapList do
			table.insert(maps, {
				id = m.id,
				name = m.name,
				theme = m.theme,
				playerCap = m.playerCap,
				available = Teleport.available(PlaceIds.maps[m.id]),
			})
		end
		clampLoadout(profile) -- also turns any weapon granted as a count into gear
		local capacity = Stash.capacity(profile.backpackLevel, Config)
		local loadoutInv = Inventory.fromCounts(profile.loadout, capacity, ItemDb)
		local packed = packedGear(profile)
		local loadoutSlots, loadoutWeight = Inventory.usage(loadoutInv, packed, ItemDb)
		local now = os.time()
		local factions = {}
		for _, f in FactionRegistry.all() do
			table.insert(factions, Faction.view(profile, f, now, ItemDb, MapList, Stash))
		end
		pcall(paintLevels, player, Stash.level(profile.xp)) -- cosmetic: never blocks HubState
		-- OT-489: the rolled pieces and what is equipped, for the one hub inventory (read-only)
		local ownedGear, equipped = Inventory.ownedGearPayload(profile)
		Remotes.fire("HubState", player, {
			coins = profile.coins,
			xp = profile.xp,
			level = Stash.level(profile.xp),
			backpackLevel = profile.backpackLevel,
			capacity = capacity,
			loadoutWeight = loadoutWeight,
			loadoutSlots = loadoutSlots,
			stash = mergedCounts(profile.stash, profile.gear),
			loadout = mergedCounts(profile.loadout, packed),
			gear = gearView(profile),
			ownedGear = ownedGear,
			equipped = equipped,
			loadoutGear = profile.loadoutGear,
			campStash = profile.campStash or {}, -- OT-501: kit items brought back (stash only)
			lastRaid = profile.lastRaid,
			stats = profile.stats,
			offers = offers,
			maps = maps,
			factions = factions,
			cosmetics = profile.cosmetics,
			evolution = if HubServer.evolutionView then HubServer.evolutionView(profile) else nil,
		})
	end
	HubServer.refresh = sendState

	local function message(player: Player, text: string)
		Remotes.fire("Message", player, text)
	end

	local function leaveSquad(player: Player)
		local sel = selectOf[player]
		if sel then
			-- OT-205: leaving Drop Select; the leader passes on, the timer keeps running
			selectOf[player] = nil
			Analytics.log(player, "deploy_cancelled", { map = sel.mapId, reason = "left_select" })
			loadDropSelect()
			if DropSelect.leave(sel, player) == 0 then
				local i = table.find(selects, sel)
				if i then
					table.remove(selects, i)
				end
			end
			Remotes.fire("SquadState", player, nil)
		end
		local key = memberOf[player]
		if not key then
			return
		end
		memberOf[player] = nil
		local squad = squads[key]
		local mapId = HubServer.parseQueueKey(key)
		Analytics.log(player, "deploy_cancelled", { map = mapId, reason = "left_squad" })
		if squad then
			local idx = table.find(squad.members, player)
			if idx then
				table.remove(squad.members, idx)
			end
			if #squad.members == 0 then
				squads[key] = nil
			end
		end
		Remotes.fire("SquadState", player, nil)
	end

	-- Onboarding: the guide beam targets for each tutorial step.
	local boardList: { BasePart } = {}
	for _, board in world.deployBoards do
		table.insert(boardList, board)
	end
	local function firstBoard(): BasePart?
		for _, m in MapList do
			local board = world.deployBoards[m.id]
			if board and Teleport.available(PlaceIds.maps[m.id]) then
				return board
			end
		end
		return boardList[1]
	end
	Onboarding.start({
		place = "hub",
		boards = boardList,
		onStashChanged = sendState,
		targets = function(step: string): Instance?
			if step == "stash" then
				return world.stash
			elseif step == "vesper" then
				local booths = world.factionBooths
				return booths and booths[Onboarding.KitFaction] or world.shop
			elseif step == "deploy_board" or step == "deploy" then
				return firstBoard()
			end
			return nil
		end,
	})

	ProfileStore.onLoaded(function(player: Player, profile: any)
		local recovered = -1
		if profile.raid then
			-- A raid that never finished on the map server (crash, or a teleport that
			-- failed after the deploy save): deaths and disconnects always clear the raid,
			-- so this one was not the player's fault. Its last checkpoint (the loadout if
			-- none) goes back to the stash. Idempotent: same record, raid cleared.
			recovered = Stash.recover(profile, os.time(), Config.StashItemCap, "recovered")
			ProfileStore.save(player)
		end
		Faction.prune(profile, FactionRegistry.all(), os.time(), ItemDb, MapList)
		clampLoadout(profile)
		sendState(player)
		local lr = profile.lastRaid
		if recovered >= 0 then
			message(player, `Your last raid was interrupted. {recovered} carried items are back in your stash.`)
		elseif lr and os.time() - lr.at < 120 then
			if lr.result == "extracted" then
				message(player, `Extracted! +{lr.value} Credits of loot in your stash.`)
			elseif lr.result == "server_closed" or lr.result == "recovered" then
				message(player, "The raid server closed. What you carried is back in your stash.")
			else
				message(player, "Your last raid was lost. Everything you carried is gone.")
			end
		end
	end)
	ProfileStore.beforeRelease(function(player: Player)
		leaveSquad(player)
	end)
	ProfileStore.start()

	-- Requests from clients validate their arguments first with RemoteArgs
	-- (docs/anticheat.md): a malformed call is dropped and counted as "bad_args".
	local function badArgs(player: Player, remote: string)
		AntiCheat.flag(player, "bad_args", remote)
	end

	-- Trader: sell from the stash ---------------------------------------------
	Remotes.on("Sell", 0.2, function(player: Player, rawItemId: any, rawCount: any)
		local itemId, count = RemoteArgs.id(rawItemId), RemoteArgs.count(rawCount, Config.StashItemCap)
		if not itemId or not count then
			return badArgs(player, "Sell")
		end
		if Stash.looksLikeUid(itemId) and not Stash.isUid(itemId) then
			return badArgs(player, "Sell")
		end
		local profile = ProfileStore.get(player)
		if not profile then
			return
		end
		Stash.normalizeGear(profile, Config)
		if Stash.isUid(itemId) or Stash.isWeapon(itemId) then
			-- a uid sells that instance (`count` ignored); a weapon catalog id sells the
			-- cheapest unpacked instances. A uid the player does not own is a silent no-op.
			local sold: { any }
			if Stash.isUid(itemId) then
				local g = Stash.findGear(profile.gear, itemId)
				if g and g.bound then
					message(player, "Bound to you.")
					return
				elseif g and Stash.isCampGear(g) then
					message(player, HubServer.CampKitNoSale)
					return
				end
				sold = if g then { g } else {}
			else
				sold = Stash.cheapestGear(profile, itemId, count, ItemDb, Config, true)
				if #sold < count then
					sold = {}
				end
			end
			if #sold == 0 then
				sendState(player)
				return
			end
			local coins = 0
			for _, g in sold do
				coins += Stash.gearValue(g, ItemDb, Config)
				Stash.takeGear(profile, g.uid)
			end
			profile.coins += coins
			Analytics.log(player, "trader_sell", Analytics.sale(nil, #sold, coins, profile.coins))
			clampLoadout(profile)
			sendState(player)
			return
		end
		local item = ItemDb.get(itemId)
		if not item or (profile.stash[itemId] or 0) < count then
			return
		end
		Stash.remove(profile.stash, { [itemId] = count })
		profile.coins += item.value * count
		Analytics.log(player, "trader_sell", Analytics.sale(nil, count, item.value * count, profile.coins))
		clampLoadout(profile)
		sendState(player)
	end)

	-- Shared BaseAction validation and rate limit for salvage and Personal Realms.
	Remotes.on("BaseAction", 0.2, function(player: Player, raw: any, ...: any)
		local request = if RemoteArgs.none(...) then RemoteArgs.baseAction(raw, Config.StashItemCap) else nil
		if not request or (Stash.looksLikeUid(request.id) and not Stash.isUid(request.id)) then
			return badArgs(player, "BaseAction")
		end
		local profile = ProfileStore.get(player)
		if not profile then
			return
		end
		if request.action ~= "salvage" then
			local service = require(script.Parent.BaseService)
			local text = service.handle(player, profile, request)
			message(player, text)
			sendState(player)
			return
		end
		local ok, text = HubServer.salvage(profile, request.id, request.count, loadSalvage())
		if ok then
			ProfileStore.save(player)
		end
		message(player, text)
		sendState(player)
	end)

	-- General Store: buy with coins --------------------------------------------
	Remotes.on("Buy", 0.2, function(player: Player, rawOfferId: any, rawCount: any)
		local offerId, count = RemoteArgs.id(rawOfferId), RemoteArgs.count(rawCount, 20)
		if not offerId or not count then
			return badArgs(player, "Buy")
		end
		local profile = ProfileStore.get(player)
		if not profile then
			return
		end
		local offer = nil
		for _, o in Shop do
			if o.id == offerId then
				offer = o
			end
		end
		if not offer then
			return
		end
		if offer.kind == "backpack" then
			if profile.backpackLevel >= Config.Backpack.MaxLevel then
				return
			end
			local price = offerPrice(offer, profile)
			if profile.coins < price then
				message(player, "Not enough Credits.")
				return
			end
			profile.coins -= price
			profile.backpackLevel += 1
			Analytics.log(player, "shop_buy", Analytics.purchase("backpack", 1, price, profile.coins))
		elseif Stash.isWeapon(offer.itemId) then
			-- a new instance each (catalog rarity, shop level of the offer tier, full durability)
			local price = Stash.shopPrice(offer.price, offer.tier, Config) * count
			if profile.coins < price then
				message(player, "Not enough Credits.")
				return
			end
			if #profile.gear + count > Stash.MaxGear then
				message(player, "Your stash has no room for more weapons.")
				return
			end
			profile.coins -= price
			for _ = 1, count do
				table.insert(profile.gear, (Stash.shopGear(profile, offer.itemId, offer.price, offer.tier, Config)))
			end
			Analytics.log(player, "shop_buy", Analytics.purchase("supplies", count, price, profile.coins))
		else
			local price = offer.price * count
			if not ItemDb.get(offer.itemId) or profile.coins < price then
				message(player, "Not enough Credits.")
				return
			end
			profile.coins -= price
			Stash.add(profile.stash, { [offer.itemId] = count }, Config.StashItemCap)
			Analytics.log(player, "shop_buy", Analytics.purchase("supplies", count, price, profile.coins))
		end
		sendState(player)
	end)

	-- Factions: genre vendors with CP tiers and quests (docs/factions.md) -----
	-- factionId is already validated by RemoteArgs.id; an unknown faction is not flagged.
	local function factionArgs(player: Player, factionId: string): (any, any)
		local profile = ProfileStore.get(player)
		local faction = FactionRegistry.get(factionId)
		if not profile or not faction then
			return nil, nil
		end
		return profile, faction
	end

	Remotes.on("FactionBuy", 0.25, function(player: Player, rawFactionId: any, rawOfferId: any, rawCount: any)
		local factionId, offerId, count =
			RemoteArgs.id(rawFactionId), RemoteArgs.id(rawOfferId), RemoteArgs.count(rawCount, 20)
		if not factionId or not offerId or not count then
			return badArgs(player, "FactionBuy")
		end
		local profile, faction = factionArgs(player, factionId)
		if not profile then
			return
		end
		local ok, err, cp = Faction.buy(profile, faction, offerId, count, ItemDb, Config.StashItemCap, Stash)
		if not ok then
			if not err then
				return
			end
			message(player, err)
		else
			if cp then
				local fields = {
					vendor = faction.id,
					product = "faction_item",
					quantity = cp.count,
					coins = 0,
					balance = profile.coins,
					cpSpent = cp.spent,
					cpBalance = cp.balance,
				}
				Analytics.log(player, "shop_buy", fields)
			else
				Analytics.log(player, "shop_buy", Analytics.factionPurchase(faction, offerId, count, profile.coins))
			end
			refreshStages()
		end
		sendState(player)
	end)

	Remotes.on("CosmeticEquip", 0.25, function(player: Player, rawCosmeticId: any, ...: any)
		local cosmeticId = if rawCosmeticId == "" then "" else RemoteArgs.id(rawCosmeticId)
		if not cosmeticId or select("#", ...) ~= 0 then
			return
		end
		local profile = ProfileStore.get(player)
		if profile and Faction.equipCosmetic(profile, cosmeticId, Cosmetics) then
			-- OT-097: only an equip that happened; "" (back to the default beam) is "default"
			Analytics.log(player, "cosmetic_equip", { cosmetic = if cosmeticId == "" then "default" else cosmeticId })
			sendState(player)
		end
	end)

	Remotes.on("FactionSell", 0.2, function(player: Player, rawFactionId: any, rawItemId: any, rawCount: any)
		local factionId, itemId, count =
			RemoteArgs.id(rawFactionId), RemoteArgs.id(rawItemId), RemoteArgs.count(rawCount, Config.StashItemCap)
		if not factionId or not itemId or not count or (Stash.looksLikeUid(itemId) and not Stash.isUid(itemId)) then
			return badArgs(player, "FactionSell")
		end
		local profile, faction = factionArgs(player, factionId)
		if not profile then
			return
		end
		Stash.normalizeGear(profile, Config)
		if Stash.isUid(itemId) then
			local g = Stash.findGear(profile.gear, itemId)
			if g and g.bound then
				message(player, "Bound to you.")
				return
			end
		end
		local coins, cp = Faction.sell(profile, faction, itemId, count, ItemDb, Stash)
		if coins > 0 then
			Analytics.log(player, "faction_sell", Analytics.sale(factionId, count, coins, profile.coins))
			message(player, `+{coins} Credits, +{cp} FP with {faction.name}`)
			clampLoadout(profile)
			refreshStages()
		end
		sendState(player)
	end)

	Remotes.on("FactionClaim", 0.5, function(player: Player, rawFactionId: any, rawQuestKey: any)
		local factionId, questKey = RemoteArgs.id(rawFactionId), RemoteArgs.questKey(rawQuestKey)
		if not factionId or not questKey then
			return badArgs(player, "FactionClaim")
		end
		local profile, faction = factionArgs(player, factionId)
		if not profile then
			return
		end
		local ok, err = Faction.claim(profile, faction, questKey, os.time(), ItemDb, MapList, Config.StashItemCap)
		if ok then
			message(player, "Quest complete. Rewards added.")
			Analytics.log(player, "quest_claim", Analytics.quest(factionId, questKey))
			clampLoadout(profile)
			ProfileStore.save(player)
			refreshStages()
		else
			message(player, err or "Cannot claim that.")
		end
		sendState(player)
	end)

	-- Loadout: choose what to bring (moved out of the stash at deploy) ---------
	Remotes.on("SetLoadout", 0.1, function(player: Player, rawItemId: any, rawCount: any)
		local itemId, count = RemoteArgs.id(rawItemId), RemoteArgs.integer(rawCount, 0, 999)
		if not itemId or not count then
			return badArgs(player, "SetLoadout")
		end
		local isUid = Stash.isUid(itemId)
		if (Stash.looksLikeUid(itemId) and not isUid) or (isUid and count > 1) then
			return badArgs(player, "SetLoadout") -- a uid packs (1) or unpacks (0) one instance
		end
		local profile = ProfileStore.get(player)
		if not profile then
			return
		end
		if (not isUid and not ItemDb.get(itemId)) or memberOf[player] then
			if memberOf[player] then
				message(player, "Leave the squad to change your loadout.")
			end
			return
		end
		Stash.normalizeGear(profile, Config)
		if isUid or Stash.isWeapon(itemId) then
			-- Gear: a uid packs or unpacks that instance (not owned: silent no-op); a weapon
			-- catalog id sets how many of that weapon are packed (best value first).
			local list = table.clone(profile.loadoutGear)
			if isUid then
				local g = Stash.findGear(profile.gear, itemId)
				if not g then
					sendState(player)
					return
				end
				local i = table.find(list, itemId)
				if count == 1 and not i then
					table.insert(list, itemId)
				elseif count == 0 and i then
					table.remove(list, i)
				end
			else
				local packedOfId, unpacked = {}, {}
				for _, g in profile.gear do
					if g.id == itemId then
						table.insert(if table.find(list, g.uid) then packedOfId else unpacked, g)
					end
				end
				if count > #packedOfId + #unpacked then
					return
				end
				table.sort(unpacked, function(a: any, b: any): boolean
					local va, vb = Stash.gearValue(a, ItemDb, Config), Stash.gearValue(b, ItemDb, Config)
					if va ~= vb then
						return va > vb
					end
					return a.uid < b.uid
				end)
				for i = #packedOfId, count + 1, -1 do
					table.remove(list, table.find(list, packedOfId[i].uid) :: number)
				end
				for i = 1, count - #packedOfId do
					table.insert(list, unpacked[i].uid)
				end
			end
			local capacity = Stash.capacity(profile.backpackLevel, Config)
			local inv = Inventory.fromCounts(profile.loadout, capacity, ItemDb)
			local gear = {}
			for _, uid in list do
				local g = Stash.findGear(profile.gear, uid)
				if g then
					table.insert(gear, g)
				end
			end
			if not Inventory.fitsWithGear(inv, gear, ItemDb) then
				message(player, "That does not fit in your backpack.")
				return
			end
			profile.loadoutGear = list
			sendState(player)
			return
		end
		if count > (profile.stash[itemId] or 0) then
			return
		end
		local wanted = table.clone(profile.loadout)
		wanted[itemId] = if count > 0 then count else nil
		local capacity = Stash.capacity(profile.backpackLevel, Config)
		local inv = Inventory.fromCounts(wanted, capacity, ItemDb)
		if (inv.items[itemId] or 0) ~= count or not Inventory.fitsWithGear(inv, packedGear(profile), ItemDb) then
			message(player, "That does not fit in your backpack.")
			return
		end
		profile.loadout = inv.items
		sendState(player)
	end)

	Remotes.on("LeaveSquad", 0.2, function(player: Player, ...: any)
		if not RemoteArgs.none(...) then
			return badArgs(player, "LeaveSquad")
		end
		leaveSquad(player)
	end)

	-- OT-205: Drop Select picks. A choice has to travel client to server, so this is a request;
	-- one flat table, checked for shape first, then for meaning by DropSelect.pick (leader only,
	-- an open region of the squad's map, a rift of that region). Meaning failures are ignored.
	Remotes.on("DropPick", 0.2, function(player: Player, raw: any, ...: any)
		local request = RemoteArgs.shallowTable(raw, { kind = "string", id = "string" })
		loadDropSelect()
		local kind = if request and RemoteArgs.none(...) then RemoteArgs.enum(request.kind, DropSelect.Kinds) else nil
		local id = if request and request.id ~= nil then RemoteArgs.id(request.id, 32) else nil
		if not kind or (request and request.id ~= nil and not id) or (kind ~= "confirm" and not id) then
			return badArgs(player, "DropPick")
		end
		local sel = selectOf[player]
		if sel and DropSelect.pick(sel, player, kind, id, todayUtc()) then
			local info = mapInfo(sel.mapId)
			local cap = math.min(Config.SquadMax, info and info.playerCap or Config.SquadMax)
			for _, member in sel.members do
				Remotes.fire("SquadState", member, DropSelect.state(sel, os.clock(), cap))
			end
		end
	end)

	-- Gateways and squads -----------------------------------------------------
	local function launch(squad: Squad, riftId: string?)
		squads[HubServer.queueKey(squad.mapId, squad.regionId)] = nil
		local ready: { Player } = {}
		for _, player in squad.members do
			memberOf[player] = nil
			Remotes.fire("SquadState", player, nil)
			local profile = ProfileStore.get(player)
			if player.Parent and profile then
				clampLoadout(profile)
				HubServer.claimCampKit(profile) -- OT-501: no weapon packed, a free Camp Kit
				if Stash.beginRaid(profile, squad.mapId, HttpService:GenerateGUID(false), os.time()) then
					Onboarding.onDeploy(profile) -- saved with the raid record below
					if ProfileStore.save(player) then
						table.insert(ready, player)
						Analytics.log(player, "tutorial_step", Analytics.tutorial(profile, "deployed"))
					else
						-- The raid record is not saved: do not send them (their loadout would
						-- vanish from the stash only in memory). Put it back and let them retry.
						Stash.cancelRaid(profile, Config.StashItemCap)
						Analytics.log(player, "deploy_cancelled", { map = squad.mapId, reason = "save_failed" })
						sendState(player)
						message(player, "Could not save your deployment. Try again in a moment.")
					end
				else
					message(player, "Your loadout changed; deploy again.")
					Analytics.log(player, "deploy_cancelled", { map = squad.mapId, reason = "loadout_changed" })
				end
			end
		end
		if #ready == 0 then
			return
		end
		local ok, err = Teleport.toMap(squad.mapId, ready, squad.regionId, riftId)
		if not ok then
			for _, player in ready do
				local profile = ProfileStore.get(player)
				if profile then
					Stash.cancelRaid(profile, Config.StashItemCap)
					ProfileStore.save(player)
					sendState(player)
				end
				message(player, err or "Teleport failed.")
				Analytics.log(player, "deploy_cancelled", { map = squad.mapId, reason = "teleport_failed" })
			end
		end
	end

	TeleportService.TeleportInitFailed:Connect(function(player: Player, _result, errorMessage)
		local profile = ProfileStore.get(player)
		if profile and profile.raid and player.Parent then
			Analytics.log(player, "deploy_cancelled", { map = profile.raid.mapId, reason = "teleport_failed" })
			Stash.cancelRaid(profile, Config.StashItemCap)
			ProfileStore.save(player)
			sendState(player)
			message(player, "Teleport failed: " .. tostring(errorMessage))
		end
	end)

	local indicators: { [string]: BillboardGui } = world.deployIndicators or {}
	-- Repaint one gateway's billboard from the squad table (the same numbers SquadState sends).
	local function paintGateway(mapId: string)
		local gui = indicators[mapId]
		if not gui then
			return
		end
		local info = mapInfo(mapId)
		local cap = math.min(Config.SquadMax, if info then info.playerCap else Config.SquadMax)
		local squad = squads[HubServer.queueKey(mapId)] -- the gateway shows the default region's squad
		local count = if squad then #squad.members else 0
		local left = if squad then math.max(0, math.ceil(squad.launchAt - os.clock())) else nil
		local choosing = 0
		for _, sel in selects do
			if sel.mapId == mapId then
				choosing += 1
			end
		end
		local status = gui:FindFirstChild("Status", true)
		if status and status:IsA("TextLabel") then
			status.Text = HubServer.gatewayStatus(count, cap, left, choosing)
		end
		local pips = gui:FindFirstChild("Pips", true)
		if pips then
			for _, pip in pips:GetChildren() do
				if pip:IsA("Frame") then
					local index = tonumber(string.match(pip.Name, "^Pip(%d+)$")) or 0
					pip.Visible = index <= cap
					pip.BackgroundTransparency = if index <= count then 0 else 0.7
				end
			end
		end
	end
	local function paintAll()
		for _, m in MapList do
			paintGateway(m.id)
		end
	end

	-- Join a map's squad: the prompt (toggle = true, a second press leaves) and walking into the
	-- gateway (toggle = false, already being in that squad does nothing) share this path.
	-- `regionId` defaults to the map id (the gateways queue the default region until OT-147).
	local function joinSquad(player: Player, mapId: string, toggle: boolean, regionId: string?)
		local info = mapInfo(mapId)
		local profile = ProfileStore.get(player)
		local region = HubServer.regionFor(info, regionId)
		if not profile or not info or not region then
			return
		end
		local key = HubServer.queueKey(mapId, region)
		if memberOf[player] == key then
			if toggle then
				leaveSquad(player)
				paintGateway(mapId)
			end
			return
		end
		if not Teleport.available(PlaceIds.maps[mapId]) then
			message(player, `{info.name} is not published yet.`)
			return
		end
		local previous = memberOf[player]
		leaveSquad(player)
		if previous then
			paintGateway((HubServer.parseQueueKey(previous)))
		end
		local squad = squads[key]
		local cap = math.min(Config.SquadMax, info.playerCap)
		if not squad then
			squad = { mapId = mapId, regionId = region, members = {}, launchAt = os.clock() + Config.DeployCountdown }
			squads[key] = squad
		end
		local s = squad :: Squad
		if #s.members >= cap then
			message(player, "That squad is full.")
			return
		end
		table.insert(s.members, player)
		memberOf[player] = key
		paintGateway(mapId)
	end

	for mapId, board in world.deployBoards do
		local info = mapInfo(mapId)
		local p = prompt(board, "Join squad", if info then info.name else mapId)
		p.Triggered:Connect(function(player)
			if not AntiCheat.cooldown(player, "deploy", Config.AntiCheat.PromptCooldown) then
				return
			end
			joinSquad(player, mapId, true)
		end)
	end
	-- Walk-through queue: the server sees the touch and checks the character really stands in the zone.
	local triggers: { [string]: BasePart } = world.deployTriggers or {}
	for mapId, zone in triggers do
		zone.Touched:Connect(function(hit: BasePart)
			local character = hit.Parent
			local player = if character then Players:GetPlayerFromCharacter(character) else nil
			if not player or not character or memberOf[player] == HubServer.queueKey(mapId) then
				return
			end
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			local root = character:FindFirstChild("HumanoidRootPart")
			if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
				return
			end
			if not HubServer.insideZone(zone.CFrame, zone.Size, root.Position, HubServer.GateSlack) then
				return
			end
			if not AntiCheat.cooldown(player, "gate", HubServer.GateTouchCooldown) then
				return
			end
			joinSquad(player, mapId, false)
		end)
	end
	paintAll()

	prompt(world.trader, "Sell loot", "Trader").Triggered:Connect(function(player)
		Remotes.fire("OpenPanel", player, "trader")
	end)
	prompt(world.shop, "Shop", "Supplies").Triggered:Connect(function(player)
		Remotes.fire("OpenPanel", player, "shop")
	end)
	prompt(world.stash, "Open stash", "Stash and loadout").Triggered:Connect(function(player)
		Remotes.fire("OpenPanel", player, "stash")
		Onboarding.event(player, "open_stash")
	end)
	local booths: { [string]: BasePart } = world.factionBooths or {}
	for factionId, part in booths do
		local faction = FactionRegistry.get(factionId)
		if faction then
			prompt(part, if faction.status == "open" then "Talk" else "Opening soon", faction.npc.name).Triggered:Connect(
				function(player)
					if AntiCheat.cooldown(player, "booth", Config.AntiCheat.PromptCooldown) then
						sendState(player)
						Remotes.fire("OpenPanel", player, "faction:" .. factionId)
						if factionId == Onboarding.KitFaction then
							Onboarding.event(player, "talk_vesper")
						end
					end
				end
			)
		end
	end
	AntiCheat.start()

	task.spawn(function()
		while true do
			task.wait(1)
			for _, squad in squads do
				local mapId = squad.mapId
				local info = mapInfo(mapId)
				local left = math.max(0, math.ceil(squad.launchAt - os.clock()))
				for _, player in squad.members do
					Remotes.fire("SquadState", player, {
						mapId = mapId,
						mapName = info and info.name or mapId,
						count = #squad.members,
						cap = math.min(Config.SquadMax, info and info.playerCap or Config.SquadMax),
						secondsLeft = left,
					})
				end
				if left <= 0 then
					-- OT-205 amendment: open on the leader's last drop for this map (saved profile
					-- v10 lastDrop, server-side only) when it is still valid; DropSelect.new asks
					-- LastDrop.openingPick and falls back to the standard default.
					local leader = squad.members[1]
					local leaderProfile = if leader then ProfileStore.get(leader) else nil
					local lastBlock = if type(leaderProfile) == "table" then leaderProfile.lastDrop else nil
					-- OT-205: out of the queue (the gateway is free at once) and into Drop Select
					squads[HubServer.queueKey(squad.mapId, squad.regionId)] = nil
					loadDropSelect()
					local sel: DropSel = DropSelect.new(
						info or { id = mapId },
						squad.members,
						os.clock(),
						Config.DropSelectSeconds,
						if type(lastBlock) == "table" then lastBlock[mapId] else nil,
						todayUtc(),
						unlockOfFor(info or { id = mapId })
					)
					table.insert(selects, sel)
					for _, player in squad.members do
						memberOf[player] = nil
						selectOf[player] = sel
					end
				end
			end
			for i = #selects, 1, -1 do
				local sel = selects[i]
				local info = mapInfo(sel.mapId)
				local cap = math.min(Config.SquadMax, info and info.playerCap or Config.SquadMax)
				loadDropSelect()
				if DropSelect.due(sel, os.clock()) then
					table.remove(selects, i)
					local regionId, riftId, replaced = DropSelect.final(sel, todayUtc())
					for _, player in sel.members do
						selectOf[player] = nil
						if replaced then
							message(player, "Your pick is no longer open: dropping at the default.")
						end
					end
					task.spawn(
						launch,
						{ mapId = sel.mapId, regionId = regionId, members = sel.members, launchAt = 0 },
						riftId
					)
				else
					for _, player in sel.members do
						Remotes.fire("SquadState", player, DropSelect.state(sel, os.clock(), cap))
					end
				end
			end
			paintAll()
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		leaveSquad(player) -- OT-205: hands Drop Select leadership on
		memberOf[player] = nil
	end)

	-- OT-185: Homestead Isle plots (assign on join, release 5 s after leave). Guarded: a failure
	-- never stops the hub.
	task.spawn(function()
		local ok, err = pcall(function()
			require(script.Parent.PlotService).start()
			require(script.Parent.BaseService).start(ProfileStore)
		end)
		if not ok then
			warn(`[Hub] plots failed: {err}`)
		end
	end)
end

return HubServer
