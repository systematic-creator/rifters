--!strict
-- Pure weapon rarity, level and prefix rules (OT-067; docs/weapon-scaling.md, D33).
-- No Roblox API and no clock of its own: rolling takes an `rng`. Stats are derived
-- from id + rarity + level + prefixes and are never stored. `config` is Config.WeaponAffix.
-- Profile, Melee and UI wiring live in OT-068 to OT-072.

local WeaponAffix = {}

export type Instance = {
	uid: string?,
	id: string,
	rarity: string,
	level: number,
	prefixes: { string },
	seed: number,
	durability: number,
	bound: boolean?,
}

export type PrefixDef = {
	id: string,
	name: string,
	group: string,
	themes: { string }, -- empty means "any" (no weight bias)
	line: string, -- inspect-popup line after the name
}

export type Stats = {
	damage: number, -- vs killers, after Hexed and MaxWeaponDamage
	mobDamage: number, -- same as damage unless Hexed (Hexed does not apply to mobs)
	stun: number,
	swingTime: number,
	range: number,
	maxDurability: number,
	noiseRadius: number,
	dot: { damage: number, seconds: number, floorsKillerAt: number }?,
	slow: { factor: number, seconds: number }?,
	lightRadius: number?,
	walkBonus: number?,
	sprintBonus: number?,
	walkCap: number?,
	sprintCap: number?,
	valueMult: number,
}

export type Display = {
	title: string,
	rarity: string,
	color: { number },
	level: number,
	short: string,
	lines: { string },
}

local RARITY_ORDER = { common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5 }
local RARITY_BY_ORDER = { "common", "uncommon", "rare", "epic", "legendary" }
local DEFAULT_NOISE = 30 -- Config.SwingNoiseRadius; not a WeaponAffix key
local MAX_RARITY_UPGRADES = 2 -- world and killer rolls are at most +2
local UID_PATTERN = "^[a-z0-9_][a-z0-9_]+$" -- 2+; length is checked separately (4-24)

local MAP_GENRE: { [string]: string } = {
	forest_cabin = "horror",
	slasher_town = "horror",
	dust_creek = "western",
}

-- Ids, groups and themes are exactly those in docs/weapon-scaling.md section 2.
local PREFIXES: { PrefixDef } = {
	{ id = "keen", name = "Keen", group = "swing", themes = {}, line = "15% faster swings" },
	{ id = "heavy", name = "Heavy", group = "stun", themes = {}, line = "40% more stun" },
	{ id = "sturdy", name = "Sturdy", group = "durability", themes = {}, line = "25% more durability" },
	{
		id = "searing",
		name = "Searing",
		group = "dot",
		themes = {},
		line = "8 fire damage over 3s (cannot finish a boss)",
	},
	{ id = "silent", name = "Silent", group = "noise", themes = {}, line = "quieter swings" },
	{ id = "luminous", name = "Luminous", group = "light", themes = {}, line = "10-stud grip light" },
	{ id = "swift", name = "Swift", group = "move", themes = {}, line = "+1.5 walk and sprint" },
	{ id = "hexed", name = "Hexed", group = "damage", themes = { "horror" }, line = "+12% damage to bosses" },
	{ id = "warding", name = "Warding", group = "control", themes = { "horror" }, line = "20% slow for 2s" },
	{ id = "notched", name = "Notched", group = "durability", themes = { "western" }, line = "15% more durability" },
	{ id = "assay", name = "Assay", group = "value", themes = { "western" }, line = "25% more sale value" },
	{
		id = "gilded",
		name = "Gilded",
		group = "value",
		themes = { "fantasy", "convergence" },
		line = "20% more sale value",
	},
}

local PREFIX_BY_ID: { [string]: PrefixDef } = {}
for _, def in PREFIXES do
	PREFIX_BY_ID[def.id] = def
end

WeaponAffix.Prefixes = PREFIXES
WeaponAffix.PrefixById = PREFIX_BY_ID
WeaponAffix.RarityOrder = RARITY_ORDER

local function rarityRank(rarity: string?): number
	return if rarity then (RARITY_ORDER[rarity] or 0) else 0
end

local function rarityAt(rank: number): string
	local i = math.clamp(math.floor(rank), 1, #RARITY_BY_ORDER)
	return RARITY_BY_ORDER[i]
end

local function clampLevel(level: number, config: any): number
	local lo = config.MinLevel or 1
	local hi = config.MaxLevel or 50
	return math.clamp(math.floor(level + 0.0000001), lo, hi)
end

local function hasPrefix(prefixes: { string }?, id: string): boolean
	if type(prefixes) ~= "table" then
		return false
	end
	for _, p in prefixes do
		if p == id then
			return true
		end
	end
	return false
end

local function itemOf(itemDb: any, id: string): any
	if type(itemDb) ~= "table" then
		return nil
	end
	if type(itemDb.get) == "function" then
		return itemDb.get(id)
	end
	if type(itemDb.ById) == "table" then
		return itemDb.ById[id]
	end
	return nil
end

local function isWeaponId(weapons: any, itemDb: any, id: any): boolean
	if type(id) ~= "string" then
		return false
	end
	if type(weapons) == "table" and type(weapons[id]) == "table" then
		return true
	end
	local item = itemOf(itemDb, id)
	return type(item) == "table" and item.category == "weapon"
end

local function rollUnit(rng: () -> number): number
	local r = rng()
	if type(r) ~= "number" or r < 0 then
		return 0
	elseif r >= 1 then
		return 0.999999999
	end
	return r
end

local function rollInt(rng: () -> number, lo: number, hi: number): number
	if hi <= lo then
		return lo
	end
	return lo + math.floor(rollUnit(rng) * (hi - lo + 1))
end

local function catalogRarity(itemDb: any, id: string): string
	local item = itemOf(itemDb, id)
	local r = if item then item.rarity else nil
	return if type(r) == "string" and RARITY_ORDER[r] then r else "common"
end

local function sourceKind(source: any): string
	if type(source) ~= "string" then
		return "world"
	end
	local s = string.lower(source)
	if s == "container" or s == "loot" or s == "world_loot" then
		return "world"
	elseif s == "final_death" or s == "killer_loot" or s == "drive_off" then
		return "killer"
	elseif s == "faction_shop" or s == "hub_shop" then
		return "shop"
	elseif s == "starter" then
		return "tutorial"
	end
	return s
end

local function genreFor(mapId: any, kind: string): string?
	if kind == "convergence" then
		return "convergence"
	end
	if type(mapId) == "string" and MAP_GENRE[mapId] then
		return MAP_GENRE[mapId]
	end
	return nil
end

local function resolveLootLevel(mapId: any, lootLevel: any, config: any): number
	if
		type(lootLevel) == "number"
		and lootLevel == lootLevel
		and lootLevel >= (config.MinLevel or 1)
		and lootLevel <= (config.MaxLevel or 50)
	then
		return math.floor(lootLevel)
	end
	if type(mapId) == "string" and type(config.DefaultLootLevel) == "table" then
		local d = config.DefaultLootLevel[mapId]
		if type(d) == "number" and d == d then
			return math.clamp(math.floor(d), config.MinLevel or 1, config.MaxLevel or 50)
		end
	end
	return config.MinLevel or 1
end

function WeaponAffix.rarityMult(rarity: string, config: any): number
	local row = config.RarityMult
	local m = if type(row) == "table" then row[rarity] else nil
	return if type(m) == "number" then m else 1
end

function WeaponAffix.levelMult(level: number, config: any): number
	local lv = level
	if type(lv) ~= "number" or lv ~= lv then
		lv = config.MinLevel or 1
	end
	return 1 + (config.LevelBonusPerLevel or 0.02) * (lv - 1)
end

function WeaponAffix.combinedMult(rarity: string, level: number, config: any): number
	return WeaponAffix.rarityMult(rarity, config) * WeaponAffix.levelMult(level, config)
end

function WeaponAffix.shopLevel(tier: number, config: any): number
	local t = math.clamp(math.floor(tier + 0.0000001), 1, 5)
	local row = config.ShopLevelByTier
	local lv = if type(row) == "table" then row[t] else nil
	return if type(lv) == "number" then lv else 1
end

function WeaponAffix.shopPrice(offerPrice: number, tier: number, config: any): number
	return math.round(offerPrice * WeaponAffix.levelMult(WeaponAffix.shopLevel(tier, config), config))
end

function WeaponAffix.stats(instance: any, weapons: any, config: any): Stats
	local id = if type(instance) == "table" then instance.id else nil
	local catalog = if type(weapons) == "table" and type(id) == "string" then weapons[id] else nil
	local rarity = if type(instance) == "table" and type(instance.rarity) == "string" then instance.rarity else "common"
	local level = if type(instance) == "table" and type(instance.level) == "number" then instance.level else 1
	local prefixes = if type(instance) == "table" then instance.prefixes else nil
	local mult = WeaponAffix.combinedMult(rarity, level, config)

	local baseDamage = if type(catalog) == "table" and type(catalog.damage) == "number" then catalog.damage else 0
	local baseStun = if type(catalog) == "table" and type(catalog.stun) == "number" then catalog.stun else 0
	local baseSwing = if type(catalog) == "table" and type(catalog.swingTime) == "number" then catalog.swingTime else 1
	local baseRange = if type(catalog) == "table" and type(catalog.range) == "number" then catalog.range else 0
	local baseDur = if type(catalog) == "table" and type(catalog.durability) == "number" then catalog.durability else 1

	-- Searing is a separate DoT and is never folded into `damage`, so it cannot empty a bar.
	local killerDamage = baseDamage * mult
	local mobDamage = killerDamage
	if hasPrefix(prefixes, "hexed") then
		killerDamage *= (config.HexedKillerDamageMult or 1.12)
	end
	local cap = config.MaxWeaponDamage or 110
	killerDamage = math.min(math.round(killerDamage), cap)
	mobDamage = math.min(math.round(mobDamage), cap)

	local stun = baseStun
	if hasPrefix(prefixes, "heavy") then
		stun = math.round(stun * (config.HeavyStunMult or 1.40))
	end

	local swingTime = baseSwing
	if hasPrefix(prefixes, "keen") then
		swingTime *= (config.KeenSwingMult or 0.85)
	end
	swingTime = math.max(swingTime, config.MinSwingTime or 0.55)

	local maxDurability = baseDur * mult
	if hasPrefix(prefixes, "sturdy") then
		maxDurability *= (config.SturdyDurabilityMult or 1.25)
	elseif hasPrefix(prefixes, "notched") then
		maxDurability *= (config.NotchedDurabilityMult or 1.15)
	end
	maxDurability = math.max(1, math.round(maxDurability))
	-- One instance's total damage must stay under MaxInstanceTotalDamage + 1 (899: < 900).
	local totalCap = config.MaxInstanceTotalDamage or 899
	if killerDamage > 0 then
		local allowed = math.floor(totalCap / killerDamage)
		if allowed < 1 then
			allowed = 1
		end
		if maxDurability > allowed then
			maxDurability = allowed
		end
	end

	local valueMult = 1
	if hasPrefix(prefixes, "assay") then
		valueMult *= (config.AssayValueMult or 1.25)
	elseif hasPrefix(prefixes, "gilded") then
		valueMult *= (config.GildedValueMult or 1.20)
	end

	local noiseRadius = DEFAULT_NOISE
	if hasPrefix(prefixes, "silent") then
		noiseRadius = config.SilentNoise or 12
	end

	local dot = nil
	if hasPrefix(prefixes, "searing") then
		-- floorsKillerAt = 1: the DoT is pressure and anti-regen, not a hidden knockout.
		dot = {
			damage = config.SearingDamage or 8,
			seconds = config.SearingSeconds or 3,
			floorsKillerAt = 1,
		}
	end
	local slow = nil
	if hasPrefix(prefixes, "warding") then
		slow = { factor = config.WardingSlowFactor or 0.80, seconds = config.WardingSeconds or 2 }
	end

	local lightRadius: number? = nil
	if hasPrefix(prefixes, "luminous") then
		lightRadius = config.LuminousRadius or 10
	end

	local walkBonus: number?, sprintBonus: number?, walkCap: number?, sprintCap: number? = nil, nil, nil, nil
	if hasPrefix(prefixes, "swift") then
		walkBonus = config.SwiftWalk or 1.5
		sprintBonus = config.SwiftSprint or 1.5
		walkCap = config.SwiftWalkCap or 14
		sprintCap = config.SwiftSprintCap or 22
	end

	return {
		damage = killerDamage,
		mobDamage = mobDamage,
		stun = stun,
		swingTime = swingTime,
		range = baseRange,
		maxDurability = maxDurability,
		noiseRadius = noiseRadius,
		dot = dot,
		slow = slow,
		lightRadius = lightRadius,
		walkBonus = walkBonus,
		sprintBonus = sprintBonus,
		walkCap = walkCap,
		sprintCap = sprintCap,
		valueMult = valueMult,
	}
end

function WeaponAffix.instanceValue(instance: any, itemDb: any, config: any): number
	local id = if type(instance) == "table" then instance.id else nil
	local item = if type(id) == "string" then itemOf(itemDb, id) else nil
	local value = if type(item) == "table" and type(item.value) == "number" then item.value else 0
	local rarity = if type(instance) == "table" and type(instance.rarity) == "string" then instance.rarity else "common"
	local level = if type(instance) == "table" and type(instance.level) == "number" then instance.level else 1
	local prefixes = if type(instance) == "table" then instance.prefixes else nil
	local prefixValueMult = 1
	if hasPrefix(prefixes, "assay") then
		prefixValueMult *= (config.AssayValueMult or 1.25)
	elseif hasPrefix(prefixes, "gilded") then
		prefixValueMult *= (config.GildedValueMult or 1.20)
	end
	return math.round(value * WeaponAffix.combinedMult(rarity, level, config) * prefixValueMult)
end

function WeaponAffix.prefixCount(rarity: string, rng: () -> number, config: any): number
	local chance = if type(config.PrefixChance) == "table" then config.PrefixChance[rarity] else nil
	if type(chance) ~= "number" or chance <= 0 then
		return 0
	end
	-- Integers >= 1 are guaranteed counts (epic = 1, legendary = 2). Fractions are a chance of 1.
	if chance >= 1 then
		return math.floor(chance)
	end
	return if rollUnit(rng) < chance then 1 else 0
end

function WeaponAffix.rollPrefixes(count: number, genre: string?, rng: () -> number, _config: any): { string }
	local want = math.max(0, math.floor(count))
	if want <= 0 then
		return {}
	end
	local usedGroups: { [string]: boolean } = {}
	local picked: { string } = {}
	for _ = 1, want do
		local pool = {}
		local total = 0
		for _, def in PREFIXES do
			if not usedGroups[def.group] then
				local weight = 1
				if genre and #def.themes > 0 then
					for _, theme in def.themes do
						if theme == genre then
							weight = 2
							break
						end
					end
				end
				table.insert(pool, { id = def.id, group = def.group, weight = weight })
				total += weight
			end
		end
		if total <= 0 or #pool == 0 then
			break
		end
		local r = rollUnit(rng) * total
		local acc = 0
		local choice = pool[#pool]
		for _, entry in pool do
			acc += entry.weight
			if r < acc then
				choice = entry
				break
			end
		end
		table.insert(picked, choice.id)
		usedGroups[choice.group] = true
	end
	return picked
end

function WeaponAffix.rollRarity(catalog: string, source: string, rng: () -> number, config: any): string
	local floorRank = rarityRank(catalog)
	if floorRank <= 0 then
		floorRank = 1
	end
	local kind = sourceKind(source)
	local plus = 0
	if kind == "world" then
		local r = rollUnit(rng)
		local stay = config.WorldUpgradeStay or 0.80
		local plus1 = config.WorldUpgradePlus1 or 0.18
		if r < stay then
			plus = 0
		elseif r < stay + plus1 then
			plus = 1
		else
			plus = 2
		end
	elseif kind == "killer" then
		local r = rollUnit(rng)
		local stay = config.KillerUpgradeStay or 0.50
		local plus1 = config.KillerUpgradePlus1 or 0.35
		if r < stay then
			plus = 0
		elseif r < stay + plus1 then
			plus = 1
		else
			plus = 2
		end
	elseif kind == "convergence" then
		-- Already legendary stays; epic has a chance to upgrade; anything else stays.
		if floorRank == RARITY_ORDER.epic and rollUnit(rng) < (config.ConvergenceEpicUpgrade or 0.50) then
			plus = 1
		end
	elseif kind == "mob" or kind == "shop" or kind == "tutorial" then
		plus = 0
	end
	local rank = math.min(floorRank + plus, #RARITY_BY_ORDER)
	if kind == "mob" then
		-- D30: mobs do not drop epic or legendary, but never below the catalog floor.
		rank = math.clamp(rank, floorRank, math.max(floorRank, RARITY_ORDER.uncommon))
	end
	return rarityAt(rank)
end

function WeaponAffix.rollLevel(source: string, lootLevel: number, config: any, rng: () -> number): number
	local kind = sourceKind(source)
	local base = lootLevel
	if type(base) ~= "number" or base ~= base then
		base = 1
	end
	local lo, hi = base, base
	if kind == "world" then
		lo, hi = base, base + (config.WorldLevelExtra or 8)
	elseif kind == "mob" then
		lo, hi = base, base + (config.MobLevelExtra or 3)
	elseif kind == "killer" then
		lo, hi = base + (config.KillerLevelPad or 10), base + (config.KillerLevelExtra or 20)
	elseif kind == "convergence" then
		lo, hi = config.ConvergenceLevelMin or 40, config.ConvergenceLevelMax or 50
	elseif kind == "shop" or kind == "tutorial" then
		lo, hi = 1, 1
	end
	local minL, maxL = config.MinLevel or 1, config.MaxLevel or 50
	lo = math.clamp(math.floor(lo), minL, maxL)
	hi = math.clamp(math.floor(hi), minL, maxL)
	return rollInt(rng, lo, hi)
end

function WeaponAffix.rollWeapon(
	catalogId: string,
	source: string,
	mapId: string?,
	lootLevel: number?,
	rng: any,
	config: any,
	itemDb: any,
	weapons: any
): Instance
	local seed = 0
	local roll: () -> number
	if type(rng) == "number" then
		seed = rng
		local state = math.floor(rng) % 2147483647
		roll = function()
			state = (state * 48271) % 2147483647
			return state / 2147483647
		end
	else
		roll = rng
	end
	local rarity = WeaponAffix.rollRarity(catalogRarity(itemDb, catalogId), source, roll, config)
	local kind = sourceKind(source)
	local level = WeaponAffix.rollLevel(source, resolveLootLevel(mapId, lootLevel, config), config, roll)
	if kind == "shop" or kind == "tutorial" then
		-- Shop / tutorial weapons stay at catalog rarity, no prefixes. Level for shop is
		-- chosen by shopLevel (the caller); rollWeapon leaves tutorial at 1 and shop at the
		-- rolled band of "1" from rollLevel.
		rarity = catalogRarity(itemDb, catalogId)
	end
	local prefixes: { string } = {}
	if kind ~= "shop" and kind ~= "tutorial" then
		local n = WeaponAffix.prefixCount(rarity, roll, config)
		prefixes = WeaponAffix.rollPrefixes(n, genreFor(mapId, kind), roll, config)
	end
	local inst: Instance = {
		id = catalogId,
		rarity = rarity,
		level = level,
		prefixes = prefixes,
		seed = seed,
		durability = 1,
	}
	local st = WeaponAffix.stats(inst, weapons, config)
	inst.durability = st.maxDurability
	return inst
end

function WeaponAffix.migrateCounts(
	counts: any,
	itemDb: any,
	weapons: any,
	nextUid: any
): { instances: { Instance }, leftoverCounts: { [string]: number } }
	local leftover: { [string]: number } = {}
	local instances: { Instance } = {}
	if type(counts) ~= "table" then
		return { instances = instances, leftoverCounts = leftover }
	end
	local ids = {}
	for id, n in counts do
		if isWeaponId(weapons, itemDb, id) then
			table.insert(ids, id)
		elseif type(id) == "string" and type(n) == "number" and n > 0 then
			leftover[id] = n
		end
	end
	table.sort(ids)
	local uidFn: (() -> string)? = if type(nextUid) == "function" then nextUid else nil
	local uidN = if type(nextUid) == "number" then nextUid else 1
	local function issue(): string
		if uidFn then
			return uidFn()
		end
		local uid = `g_{string.format("%04d", uidN)}`
		uidN += 1
		return uid
	end
	for _, id in ids do
		local n = counts[id]
		if type(n) == "number" then
			n = math.floor(n)
		else
			n = 0
		end
		local rarity = catalogRarity(itemDb, id)
		local catalog = if type(weapons) == "table" then weapons[id] else nil
		local dur = if type(catalog) == "table" and type(catalog.durability) == "number" then catalog.durability else 1
		for _ = 1, n do
			table.insert(instances, {
				uid = issue(),
				id = id,
				rarity = rarity,
				level = 1,
				prefixes = {},
				seed = 0,
				durability = dur,
			})
		end
	end
	return { instances = instances, leftoverCounts = leftover }
end

-- Greatest prefix count this rarity can roll (PrefixChance: fractions are a chance of 1).
local function maxPrefixCount(rarity: string, config: any): number
	local chance = if type(config.PrefixChance) == "table" then config.PrefixChance[rarity] else nil
	if type(chance) ~= "number" or chance <= 0 then
		return 0
	end
	if chance >= 1 then
		return math.floor(chance)
	end
	return 1
end

-- A deterministic CP offer is authored, not rolled. Validate without normalizing
-- invalid input; the same spec is used to preview and mint the weapon.
function WeaponAffix.checkOffer(
	offer: any,
	item: any,
	config: any
): ({ rarity: string, level: number, prefixes: { string } }?, string?)
	local rarity = offer.rarity
	if rarity == nil then
		rarity = item.rarity
	end
	if type(rarity) ~= "string" or rarityRank(rarity) == 0 or rarityRank(rarity) < rarityRank(item.rarity) then
		return nil, "rarity: must be a known rarity at or above the catalog rarity"
	end
	local level = offer.level
	if level == nil then
		level = WeaponAffix.shopLevel(offer.tier, config)
	end
	if type(level) ~= "number" or not (level >= 1 and level <= 50 and level % 1 == 0) then
		return nil, "level: whole number 1-50"
	end
	local prefixes: { string } = {}
	local raw = offer.prefixes
	if raw ~= nil then
		local limit = maxPrefixCount(rarity, config)
		if type(raw) ~= "table" or #raw > limit then
			return nil, "prefixes: list within the rarity's cap"
		end
		local groups: { [string]: boolean } = {}
		for index, id in raw do
			if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > #raw then
				return nil, "prefixes: dense list"
			end
			local def = if type(id) == "string" then PREFIX_BY_ID[id] else nil
			if not def or groups[def.group] then
				return nil, "prefixes: known, distinct conflict groups"
			end
			groups[def.group] = true
			prefixes[index] = id
		end
		if #prefixes ~= #raw then
			return nil, "prefixes: dense list"
		end
		for i = 1, #raw do
			if prefixes[i] == nil then
				return nil, "prefixes: dense list"
			end
		end
	end
	return { rarity = rarity, level = level, prefixes = prefixes }, nil
end

local function cleanPrefixes(raw: any, maxCount: number): { string }
	if type(raw) ~= "table" or maxCount <= 0 then
		return {}
	end
	local out: { string } = {}
	local used: { [string]: boolean } = {}
	for _, id in raw do
		if type(id) == "string" and PREFIX_BY_ID[id] and not used[PREFIX_BY_ID[id].group] and #out < maxCount then
			table.insert(out, id)
			used[PREFIX_BY_ID[id].group] = true
		end
	end
	return out
end

function WeaponAffix.sanitizeInstance(raw: any, itemDb: any, weapons: any, config: any): Instance?
	if type(raw) ~= "table" or type(raw.id) ~= "string" or not isWeaponId(weapons, itemDb, raw.id) then
		return nil
	end
	if raw.uid ~= nil then
		if type(raw.uid) ~= "string" then
			return nil
		end
		local uid = raw.uid
		if #uid < 4 or #uid > 24 or string.match(uid, UID_PATTERN) == nil then
			return nil
		end
	end
	local catalog = catalogRarity(itemDb, raw.id)
	local stored = if type(raw.rarity) == "string" and RARITY_ORDER[raw.rarity] then raw.rarity else catalog
	local floorRank = rarityRank(catalog)
	local storedRank = rarityRank(stored)
	-- Keep a legitimate roll-up (at most +2, never below catalog) and clamp a spoofed
	-- legendary Crowbar down. Never raise a stored rarity.
	local bound = raw.bound == true
	-- The +2 cap is for random drops; an authored bound offer can set a fixed higher rarity.
	local maxRank = if bound then #RARITY_BY_ORDER else math.min(#RARITY_BY_ORDER, floorRank + MAX_RARITY_UPGRADES)
	local rank = math.clamp(storedRank, floorRank, maxRank)
	local rarity = rarityAt(rank)
	local level: number
	if type(raw.level) == "number" and raw.level == raw.level then
		level = clampLevel(raw.level, config)
		-- never raise: a stored 0 or negative becomes MinLevel (a valid floor, not an upgrade)
	else
		level = config.MinLevel or 1
	end
	local prefixes = cleanPrefixes(raw.prefixes, maxPrefixCount(rarity, config))
	local seed = if type(raw.seed) == "number" and raw.seed == raw.seed then raw.seed else 0
	local inst: Instance = {
		uid = if type(raw.uid) == "string" then raw.uid else nil,
		id = raw.id,
		rarity = rarity,
		level = level,
		prefixes = prefixes,
		seed = seed,
		durability = 1,
		bound = if bound then true else nil,
	}
	local st = WeaponAffix.stats(inst, weapons, config)
	local dur: number
	if type(raw.durability) == "number" and raw.durability == raw.durability then
		dur = math.floor(raw.durability)
	else
		-- missing / non-numeric: weakest valid remaining hit, never a free repair to max
		dur = 1
	end
	if dur <= 0 then
		dur = 0 -- broken: kept for repair at the Hub Blacksmith (OT-443, D46), never raised
	end
	if dur > st.maxDurability then
		dur = st.maxDurability
	end
	inst.durability = dur
	return inst
end

local function lastWord(name: string): string
	local w = string.match(name, "(%S+)$")
	return w or name
end

function WeaponAffix.display(instance: any, itemDb: any, config: any, weaponsArg: any?): Display
	local id = if type(instance) == "table" then instance.id else ""
	local item = if type(id) == "string" then itemOf(itemDb, id) else nil
	local catalogName = if type(item) == "table" and type(item.name) == "string" then item.name else (id or "Weapon")
	local rarity = if type(instance) == "table" and type(instance.rarity) == "string" then instance.rarity else "common"
	local level = if type(instance) == "table" and type(instance.level) == "number" then instance.level else 1
	local prefixes = if type(instance) == "table" and type(instance.prefixes) == "table" then instance.prefixes else {}
	local names = {}
	for _, pid in prefixes do
		local def = PREFIX_BY_ID[pid]
		if def then
			table.insert(names, def.name)
		end
	end
	local title = catalogName
	if #names > 0 then
		title = table.concat(names, " ") .. " " .. catalogName
	end
	local shortBase = if #names > 0 then table.concat(names, " ") .. " " .. lastWord(catalogName) else catalogName
	local short = `{shortBase} L{level}`
	local color = { 200, 200, 200 }
	if type(itemDb) == "table" and type(itemDb.Rarities) == "table" and type(itemDb.Rarities[rarity]) == "table" then
		local c = itemDb.Rarities[rarity].color
		if type(c) == "table" then
			color = c
		end
	end
	-- Optional 4th argument is the Weapons catalog (the listed signature is
	-- display(instance, itemDb, config); tests and OT-072 may also pass weapons).
	local weapons = if type(weaponsArg) == "table"
		then weaponsArg
		elseif type(config) == "table" and type(config.Weapons) == "table" then config.Weapons
		elseif type(itemDb) == "table" and type(itemDb.Weapons) == "table" then itemDb.Weapons
		else nil
	local lines: { string } = {}
	if weapons then
		local st = WeaponAffix.stats(instance, weapons, config)
		local remaining = if type(instance) == "table" and type(instance.durability) == "number"
			then instance.durability
			else st.maxDurability
		table.insert(lines, `Damage {st.damage}`)
		table.insert(lines, `Stun {st.stun}`)
		table.insert(lines, string.format("Swing %.2fs", st.swingTime))
		table.insert(lines, `Durability {remaining}/{st.maxDurability}`)
	end
	for _, pid in prefixes do
		local def = PREFIX_BY_ID[pid]
		if def then
			table.insert(lines, `{def.name}: {def.line}`)
		end
	end
	local value = WeaponAffix.instanceValue(instance, itemDb, config)
	table.insert(lines, `Value {value}C`)
	return {
		title = title,
		rarity = rarity,
		color = color,
		level = level,
		short = short,
		lines = lines,
	}
end

return WeaponAffix
