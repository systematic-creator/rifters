--!strict
-- Pure rules for the Convergence quest. The server owns persistence and presence;
-- every function here receives its inputs so it is deterministic and Lune-testable.

local EvolutionLoot = require(script.Parent.EvolutionLoot)

local Evolution = {}

local DEFAULT_CONFIG = {
	MinRitualPlayers = 2,
	DevMinRitualPlayers = 1,
	DevGameId = 10781154263,
	RitualSeconds = 45,
	TributeCoins = 20000,
	TributeItems = 3,
	TributeRarity = "rare",
	HoldTheLine = 8,
	RewardCp = 150,
	UnlockRank = 4,
	UnlockFactions = 3,
}

local function cfg(config: any, key: string): any
	return if config and config[key] ~= nil then config[key] else DEFAULT_CONFIG[key]
end

local function evolutionOf(profile: any): any
	if type(profile.hub) ~= "table" or type(profile.hub.evolution) ~= "table" then
		profile.hub = {
			evolution = {
				state = "locked",
				chapters = { three_fronts = {}, hold_the_line = 0, tribute = false },
				startedAt = nil,
				doneAt = nil,
			},
		}
	end
	local e = profile.hub.evolution
	if type(e.chapters) ~= "table" then
		e.chapters = { three_fronts = {}, hold_the_line = 0, tribute = false }
	end
	if type(e.chapters.three_fronts) ~= "table" then
		e.chapters.three_fronts = {}
	end
	if type(e.chapters.hold_the_line) ~= "number" then
		e.chapters.hold_the_line = 0
	end
	return e
end

-- Chapter 1 saved required count (D349): a positive whole number, or nil when not saved yet.
local function savedRequired(e: any): number?
	local v = e.chapters.three_fronts_required
	if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge or v < 1 then
		return nil
	end
	return math.floor(v)
end

-- A map source is a registered map count, a map list, or a config carrying one.
local function countFrom(source: any): number?
	if type(source) == "number" then
		if source ~= source or source == math.huge or source == -math.huge or source < 1 then
			return nil
		end
		return math.floor(source)
	end
	if type(source) == "table" then
		if type(source.MapList) == "table" then
			return countFrom(source.MapList)
		end
		if #source > 0 then
			return #source
		end
	end
	return nil
end

-- Players already in chapter 1 get the current registered count saved on first sight.
-- A saved count is never overwritten, so maps added later cannot raise it.
local function ensureRequired(e: any, source: any): number?
	local saved = savedRequired(e)
	if saved then
		return saved
	end
	if e.state ~= "active" then
		return nil
	end
	local count = countFrom(source)
	if count then
		e.chapters.three_fronts_required = count
		return count
	end
	return nil
end

-- Each distinct map extracted from counts once, including maps added later.
local function frontsProgress(e: any): number
	local fronts = e.chapters.three_fronts
	local count = 0
	for id, done in fronts do
		if type(id) == "string" and done == true then
			count += 1
		end
	end
	return count
end

local function frontsDone(e: any, required: number?): boolean
	if e.state == "done" then
		return true
	end
	return required ~= nil and required > 0 and frontsProgress(e) >= required
end

function Evolution.default(): any
	return {
		state = "locked",
		chapters = { three_fronts = {}, hold_the_line = 0, tribute = false },
		startedAt = nil,
		doneAt = nil,
	}
end

local function amount(v: any): number
	if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge or v < 0 then
		return 0
	end
	return v
end

local function isHiddenFaction(faction: any): boolean
	return faction.hidden == true or faction.status == "hidden" or faction.id == "fusion"
end

local function tierOf(faction: any, cpTotal: number): number
	if type(faction) ~= "table" or type(faction.tiers) ~= "table" then
		return 1
	end
	local tier = 1
	for i, t in faction.tiers do
		if type(t) == "table" and type(t.cp) == "number" and cpTotal >= t.cp then
			tier = i
		end
	end
	return tier
end

local function lifetimeOf(profile: any, id: string): number
	if type(profile) ~= "table" or type(profile.factions) ~= "table" then
		return 0
	end
	local standing = profile.factions[id]
	return if type(standing) == "table" then amount(standing.cpTotal) else 0
end

local function isAshfallId(id: any): boolean
	return id == "western" or id == "postapoc"
end

-- D382/D211: how many visible factions this player's own lifetime FP puts at the unlock
-- rank. The Ashfall Union (western + postapoc) counts once on its combined lifetime FP;
-- hidden factions never count.
function Evolution.qualifyingCount(profile: any, factions: { any }, config: any): number
	if type(factions) ~= "table" then
		return 0
	end
	local rank = cfg(config, "UnlockRank")
	local count = 0
	local ashfallCounted = false
	local ashfallTotal = lifetimeOf(profile, "western") + lifetimeOf(profile, "postapoc")
	for _, faction in factions do
		if type(faction) ~= "table" or isHiddenFaction(faction) then
			continue
		end
		if isAshfallId(faction.id) then
			if ashfallCounted then
				continue
			end
			ashfallCounted = true
			if tierOf(faction, ashfallTotal) >= rank then
				count += 1
			end
		elseif tierOf(faction, lifetimeOf(profile, faction.id)) >= rank then
			count += 1
		end
	end
	return count
end

function Evolution.unlockReady(profile: any, factions: { any }, config: any): boolean
	return Evolution.qualifyingCount(profile, factions, config) >= cfg(config, "UnlockFactions")
end

-- Visible factions this player has not yet put at the unlock rank (Ashfall listed once,
-- under the first of its ids present).
function Evolution.missingFactions(profile: any, factions: { any }, config: any): { string }
	local out = {}
	if type(factions) ~= "table" then
		return out
	end
	local rank = cfg(config, "UnlockRank")
	local ashfallCounted = false
	local ashfallTotal = lifetimeOf(profile, "western") + lifetimeOf(profile, "postapoc")
	for _, faction in factions do
		if type(faction) ~= "table" or isHiddenFaction(faction) or type(faction.id) ~= "string" then
			continue
		end
		if isAshfallId(faction.id) then
			if ashfallCounted then
				continue
			end
			ashfallCounted = true
			if tierOf(faction, ashfallTotal) < rank then
				table.insert(out, faction.id)
			end
		elseif tierOf(faction, lifetimeOf(profile, faction.id)) < rank then
			table.insert(out, faction.id)
		end
	end
	return out
end

function Evolution.minRitualPlayers(config: any, gameId: number): number
	if gameId == cfg(config, "DevGameId") then
		return cfg(config, "DevMinRitualPlayers")
	end
	return cfg(config, "MinRitualPlayers")
end

function Evolution.view(profile: any, mapList: { any }, config: any, factions: { any }?): any
	local e = evolutionOf(profile)
	local required = ensureRequired(e, mapList)
	if not required then
		required = ensureRequired(e, config)
	end
	local complete = frontsProgress(e)
	local total = required or countFrom(mapList) or countFrom(config) or 0
	local frontsCompleteNow = frontsDone(e, if required then required else total)
	local targetLine = cfg(config, "HoldTheLine")
	local haveRare = 0
	local itemDb = config and config.ItemDb
	if itemDb and itemDb.List then
		local threshold = itemDb.Rarities[cfg(config, "TributeRarity")].order
		for _, item in itemDb.List do
			if itemDb.Rarities[item.rarity].order >= threshold then
				haveRare += profile.stash[item.id] or 0
			end
		end
	end
	return {
		state = e.state,
		three_fronts = {
			progress = if total > 0 then math.min(complete, total) else complete,
			total = total,
			required = total,
			done = frontsCompleteNow,
		},
		hold_the_line = {
			progress = math.min(targetLine, e.chapters.hold_the_line),
			total = targetLine,
			done = e.chapters.hold_the_line >= targetLine,
		},
		tribute = {
			coinsNeeded = cfg(config, "TributeCoins"),
			coinsHave = profile.coins,
			itemsNeeded = cfg(config, "TributeItems"),
			itemsHave = haveRare,
			done = e.chapters.tribute == true,
		},
		ritualOpen = e.state == "active"
			and frontsCompleteNow
			and e.chapters.hold_the_line >= targetLine
			and e.chapters.tribute == true,
		ready = if factions then Evolution.unlockReady(profile, factions, config) else nil,
		qualifying = if factions then Evolution.qualifyingCount(profile, factions, config) else nil,
		qualifyingNeeded = if factions then cfg(config, "UnlockFactions") else nil,
		missingFactions = if factions then Evolution.missingFactions(profile, factions, config) else nil,
	}
end

-- `mapSource` is optional for older callers: a registered map count, a map list, or a
-- config carrying one. When it is given, the registered count is saved as chapter 1 starts.
function Evolution.start(profile: any, ready: boolean, now: number?, mapSource: any?): (boolean, string?)
	local e = evolutionOf(profile)
	if e.state ~= "locked" then
		return false, "The Convergence has already begun."
	end
	if not ready then
		return false, "The Beacon is not ready yet."
	end
	e.state = "active"
	e.startedAt = now or os.time()
	local count = countFrom(mapSource)
	if count then
		e.chapters.three_fronts_required = count
	end
	return true, nil
end

function Evolution.recordRaid(profile: any, info: any, config: any)
	local e = evolutionOf(profile)
	if e.state ~= "active" or type(info) ~= "table" or info.result ~= "extracted" then
		return
	end
	ensureRequired(e, config)
	if type(info.mapId) == "string" then
		e.chapters.three_fronts[info.mapId] = true
	end
	e.chapters.hold_the_line =
		math.min(cfg(config, "HoldTheLine"), e.chapters.hold_the_line + math.max(0, math.floor(info.driveOffs or 0)))
end

local function rarityOrder(itemDb: any, rarity: string): number
	local info = itemDb.Rarities[rarity]
	return if info then info.order else 1
end

function Evolution.tribute(profile: any, itemDb: any, config: any): (boolean, string?)
	local e = evolutionOf(profile)
	if e.state ~= "active" then
		return false, "The Convergence is not active."
	end
	ensureRequired(e, config)
	if e.chapters.tribute then
		return false, "Tribute has already been paid."
	end
	local coins = cfg(config, "TributeCoins")
	if profile.coins < coins then
		return false, "Not enough Credits."
	end
	local need = cfg(config, "TributeItems")
	local minimum = rarityOrder(itemDb, cfg(config, "TributeRarity"))
	local candidates = {}
	for _, item in itemDb.List do
		if rarityOrder(itemDb, item.rarity) >= minimum and (profile.stash[item.id] or 0) > 0 then
			table.insert(candidates, item)
		end
	end
	table.sort(candidates, function(a: any, b: any): boolean
		if a.value == b.value then
			return a.id < b.id
		end
		return a.value < b.value
	end)
	local take = {}
	for _, item in candidates do
		if need <= 0 then
			break
		end
		local count = math.min(need, profile.stash[item.id] or 0)
		if count > 0 then
			take[item.id] = count
			need -= count
		end
	end
	if need > 0 then
		return false, "Not enough rare or better items."
	end
	profile.coins -= coins
	for id, count in take do
		local left = (profile.stash[id] or 0) - count
		profile.stash[id] = if left > 0 then left else nil
	end
	e.chapters.tribute = true
	return true, nil
end

local function frontsComplete(e: any, config: any): boolean
	if type(e.chapters.three_fronts) ~= "table" then
		return false
	end
	local required = ensureRequired(e, config)
	if required then
		return frontsDone(e, required)
	end
	-- No saved count and no map source: keep the original three-map fallback.
	return frontsProgress(e) >= 3
end

function Evolution.complete(
	profile: any,
	itemDb: any,
	rng: () -> number,
	config: any,
	factions: { any },
	now: number
): (boolean, { string }?, string?)
	local e = evolutionOf(profile)
	if e.state ~= "active" or e.chapters.tribute ~= true then
		return false, nil, "The chapters are not complete."
	end
	if not frontsComplete(e, config) or e.chapters.hold_the_line < cfg(config, "HoldTheLine") then
		return false, nil, "The chapters are not complete."
	end
	local ok, err = EvolutionLoot.validate(itemDb)
	if not ok then
		return false, nil, err
	end
	local granted = {}
	local function pick(rarity: string): string
		local pool: any = EvolutionLoot[rarity]
		local entries: { any } = pool.entries
		local total = 0
		for _, entry in entries do
			total += entry.weight
		end
		local roll = rng() * total
		for _, entry in entries do
			roll -= entry.weight
			if roll < 0 then
				return entry.item
			end
		end
		return entries[#entries].item
	end
	local legendary = pick("legendary")
	table.insert(granted, legendary)
	for _ = 1, 2 do
		table.insert(granted, pick("epic"))
	end
	for _, id in granted do
		profile.stash[id] = math.min(cfg(config, "StashItemCap") or 9999, (profile.stash[id] or 0) + 1)
	end
	-- Ashfall Union shares one reward across two saved ledgers. Pay the first open one.
	local ashfallPaid = false
	for _, faction in factions do
		if faction.status == "open" then
			if faction.id == "western" or faction.id == "postapoc" then
				if ashfallPaid then
					continue
				end
				ashfallPaid = true
			end
			local standing = profile.factions[faction.id]
			if not standing then
				standing = { cp = 0, cpTotal = 0, quests = {} }
				profile.factions[faction.id] = standing
			end
			standing.cp += cfg(config, "RewardCp")
			standing.cpTotal += cfg(config, "RewardCp")
		end
	end
	e.state = "done"
	e.doneAt = now
	return true, granted, nil
end

function Evolution.ritualStep(
	state: any,
	dt: number,
	present: number,
	ready: boolean,
	config: any
): (any, { number }, boolean)
	local before = math.clamp(state.progress or 0, 0, 1)
	local brokenFor = math.max(0, state.brokenFor or 0)
	local minPlayers = Evolution.minRitualPlayers(config, if config then config.GameId or 0 else 0)
	local nextProgress = before
	if ready and present >= minPlayers then
		brokenFor = 0
		nextProgress += math.max(0, dt) / cfg(config, "RitualSeconds")
	else
		local nextBroken = brokenFor + math.max(0, dt)
		if nextBroken > 10 then
			nextProgress -= (nextBroken - math.max(10, brokenFor)) * 0.1
		end
		brokenFor = nextBroken
	end
	nextProgress = math.clamp(nextProgress, 0, 1)
	local surges = {}
	for _, threshold in { 0.33, 0.66, 1 } do
		if before < threshold and nextProgress >= threshold then
			table.insert(surges, threshold)
		end
	end
	return { progress = nextProgress, brokenFor = brokenFor }, surges, nextProgress >= 1
end

return Evolution
