--!strict
-- Slow, RuneScape-style persistent skills (OT-291, Bible rev 39 D169 and rev 40 D170). Pure and
-- deterministic: skill ids, the XP curve, level from XP, and what each skill unlocks at its
-- milestone levels. The profile stores only XP per skill (Stash `skills`); levels and unlocks
-- are always derived here. Skills are earned by playing, never bought, and never touch faction
-- CP. OT-296 (rev 42 D174): gear unlocks use the rarity ladder, the award rules for skill XP
-- from play (applied on the server by SkillXp), and pure unlock-check helpers for the stations.
local SkillLevels = {}

-- In display order. `stealth` is D170's optional build path.
SkillLevels.Ids = table.freeze({ "combat", "salvaging", "foraging", "smithing", "alchemy", "stealth" })

-- Player-facing names (Rifters copy).
SkillLevels.Names = table.freeze({
	combat = "Combat",
	salvaging = "Salvaging",
	foraging = "Foraging",
	smithing = "Smithing",
	alchemy = "Alchemy",
	stealth = "Stealth",
})

SkillLevels.Cap = 100
SkillLevels.CurveVersion = 1

-- D343 rounds each step before accumulating lifetime XP.
local totals = { 0 }
for level = 1, SkillLevels.Cap - 1 do
	totals[level + 1] = totals[level] + math.floor(159.33 * 1.0475 ^ (level - 1))
end
SkillLevels.MaxXp = totals[SkillLevels.Cap]

-- The XP an hour of steady play is planned to give one skill (the follow-up award listings
-- tune to it); used to check the curve stays slow: the cap takes weeks, not days.
SkillLevels.PlannedXpPerHour = 1500

local valid: { [string]: boolean } = {}
for _, id in SkillLevels.Ids do
	valid[id] = true
end

function SkillLevels.isSkill(id: any): boolean
	return type(id) == "string" and valid[id] == true
end

-- Lifetime XP to reach `level` (clamped to 1..Cap).
function SkillLevels.total(level: number): number
	if level ~= level then
		return 0
	end
	return totals[math.clamp(math.floor(level), 1, SkillLevels.Cap)]
end

local function levelAt(curve: { number }, xp: number): number
	local low, high = 1, #curve
	while low < high do
		local mid = math.ceil((low + high) / 2)
		if curve[mid] <= xp then
			low = mid
		else
			high = mid - 1
		end
	end
	return low
end

-- The level for an amount of XP (1..Cap). Bad input is level 1.
function SkillLevels.level(xp: number): number
	if type(xp) ~= "number" or xp ~= xp or xp <= 0 then
		return 1
	end
	return levelAt(totals, xp)
end

local legacyTotals = { 0 }
for level = 1, 49 do
	legacyTotals[level + 1] = legacyTotals[level] + math.floor((level + 300 * 2 ^ (level / 7)) / 4)
end

-- Call on cleaned skills at load and persist both results together. Missing version
-- means the original cap-50 curve. Preserve unknown skills and future versions.
function SkillLevels.migrateSkills(skills: { [string]: number }, version: number?): ({ [string]: number }, number)
	if version and version >= SkillLevels.CurveVersion then
		return skills, version
	end

	local converted = table.clone(skills)
	for _, id in SkillLevels.Ids do
		local xp = skills[id]
		if xp then
			local level = levelAt(legacyTotals, xp)
			-- The old cap stored no progress toward 51.
			local progressXp = 0
			if level < #legacyTotals then
				local oldCost = legacyTotals[level + 1] - legacyTotals[level]
				local newCost = totals[level + 1] - totals[level]
				progressXp = math.floor((xp - legacyTotals[level]) * newCost / oldCost)
			end
			converted[id] = totals[level] + progressXp
		end
	end
	return converted, SkillLevels.CurveVersion
end

-- The fraction of the current level earned (1 at the cap).
function SkillLevels.progress(xp: number): number
	local level = SkillLevels.level(xp)
	if level >= SkillLevels.Cap then
		return 1
	end
	return math.max(0, xp - totals[level]) / (totals[level + 1] - totals[level])
end

export type Unlock = {
	level: number,
	id: string,
	kind: string, -- "gear_tier", "recipe", "stealth"
	name: string, -- player-facing
	value: number?, -- gear_tier: the rarity rank (2 Uncommon .. 5 Legendary); stealth: its size
}

local function u(level: number, id: string, kind: string, name: string, value: number?): Unlock
	return table.freeze({ level = level, id = id, kind = kind, name = name, value = value })
end

-- D174 (rev 42): gear unlocks follow the rarity ladder: Common at 1, Uncommon at 15, Rare at
-- 35, Epic at 60 and Legendary at 85, each with a higher upgrade cap. Alchemy follows the same ladder.
export type Rung = { rarity: string, rank: number, name: string, level: number, upgradeCap: number }
local function rung(rarity: string, rank: number, name: string, level: number, upgradeCap: number): Rung
	return table.freeze({ rarity = rarity, rank = rank, name = name, level = level, upgradeCap = upgradeCap })
end
SkillLevels.RarityLadder = table.freeze({
	rung("common", 1, "Common", 1, 2),
	rung("uncommon", 2, "Uncommon", 15, 4),
	rung("rare", 3, "Rare", 35, 6),
	rung("epic", 4, "Epic", 60, 8),
	rung("legendary", 5, "Legendary", 85, 10),
})
-- The skills that climb the ladder: Combat wields, Smithing forges and upgrades, Alchemy brews.
SkillLevels.LadderSkills = table.freeze({ combat = true, smithing = true, alchemy = true })

-- What each skill unlocks, in level order. Gear rarities and recipes gate higher gear and
-- crafting (OT-288, OT-289); the Stealth unlocks are D170's quieter footsteps, faster silent
-- container searches and bonus rare-cache loot (values are fractions: 0.1 = 10%; the rare-cache
-- bonus stays inside the economy caps when OT-293 applies it).
SkillLevels.Unlocks = table.freeze({
	combat = table.freeze({
		u(15, "combat_gear_2", "gear_tier", "Wield Uncommon gear", 2),
		u(35, "combat_gear_3", "gear_tier", "Wield Rare gear", 3),
	}),
	salvaging = table.freeze({
		u(5, "salvage_components", "recipe", "Strip components from gear"),
		u(15, "salvage_rare", "recipe", "Salvage rare gear"),
		u(30, "salvage_epic", "recipe", "Salvage epic gear"),
		u(45, "salvage_legendary", "recipe", "Salvage legendary gear"),
	}),
	foraging = table.freeze({
		u(5, "forage_herbs", "recipe", "Gather Realm herbs"),
		u(20, "forage_rare_herbs", "recipe", "Gather rare herbs"),
		u(35, "forage_rift_bloom", "recipe", "Gather rift blooms"),
	}),
	smithing = table.freeze({
		u(15, "smith_gear_2", "gear_tier", "Forge Uncommon gear", 2),
		u(35, "smith_gear_3", "gear_tier", "Forge Rare gear", 3),
	}),
	alchemy = table.freeze({
		u(5, "alchemy_bandage", "recipe", "Mix field bandages"),
		u(20, "alchemy_tonic", "recipe", "Mix stamina tonics"),
		u(35, "alchemy_ward", "recipe", "Mix rift wards"),
	}),
	stealth = table.freeze({
		u(10, "stealth_quiet_steps_1", "stealth", "Quieter footsteps", 0.1),
		u(20, "stealth_silent_search_1", "stealth", "Faster silent container searches", 0.1),
		u(30, "stealth_quiet_steps_2", "stealth", "Even quieter footsteps", 0.2),
		u(40, "stealth_rare_cache", "stealth", "Bonus rare-cache loot", 0.05),
		u(50, "stealth_silent_search_2", "stealth", "Much faster silent container searches", 0.2),
	}),
})

-- The unlocks of a skill at an amount of XP, in level order ({} for an unknown skill).
function SkillLevels.unlocked(skill: string, xp: number): { Unlock }
	local list = SkillLevels.Unlocks[skill]
	local out: { Unlock } = {}
	if not list then
		return out
	end
	local level = SkillLevels.level(xp)
	for _, unlock in list do
		if unlock.level <= level then
			table.insert(out, unlock)
		end
	end
	return out
end

-- The next unlock of a skill above its current level, or nil when all are unlocked.
function SkillLevels.nextUnlock(skill: string, xp: number): Unlock?
	local list = SkillLevels.Unlocks[skill]
	if not list then
		return nil
	end
	local level = SkillLevels.level(xp)
	for _, unlock in list do
		if unlock.level > level then
			return unlock
		end
	end
	return nil
end

-- Levels of every skill from a profile's `skills` block ({ [skill] = xp }); a missing skill is 1.
function SkillLevels.levels(skills: any): { [string]: number }
	local out: { [string]: number } = {}
	for _, id in SkillLevels.Ids do
		local xp = if type(skills) == "table" then skills[id] else nil
		out[id] = SkillLevels.level(if type(xp) == "number" then xp else 0)
	end
	return out
end

-- The highest ladder rung a skill reaches at an amount of XP (Common at level 1). For
-- Combat it is what a Rifter can wield, for Smithing what they can forge, for Alchemy the
-- tier of heals, wards and Resource tonics they can brew. Non-ladder skills give Common.
function SkillLevels.rungAt(skill: string, xp: number): Rung
	local level = if SkillLevels.LadderSkills[skill] then SkillLevels.level(xp) else 1
	local best = SkillLevels.RarityLadder[1]
	for _, r in SkillLevels.RarityLadder do
		if r.level <= level then
			best = r
		end
	end
	return best
end

-- Whether a ladder skill's XP allows a rarity ("common" .. "legendary"); unknown is false.
function SkillLevels.allows(skill: string, xp: number, rarity: any): boolean
	for _, r in SkillLevels.RarityLadder do
		if r.rarity == rarity then
			return SkillLevels.rungAt(skill, xp).rank >= r.rank
		end
	end
	return false
end

-- Smithing: the highest upgrade level a Rifter can put on gear.
function SkillLevels.upgradeCap(smithingXp: number): number
	return SkillLevels.rungAt("smithing", smithingXp).upgradeCap
end

-- Alchemy: the rarity rank (1..5) of the heals, wards and Resource tonics a Rifter can brew.
function SkillLevels.alchemyTier(alchemyXp: number): number
	return SkillLevels.rungAt("alchemy", alchemyXp).rank
end

-- Salvaging: the extra share of components from salvaging, +0.4 % a level above 1, up to +20 % (never past MaxSalvageBonus, inside the economy caps).
SkillLevels.MaxSalvageBonus = 0.2
function SkillLevels.salvageBonus(salvagingXp: number): number
	return math.min(SkillLevels.MaxSalvageBonus, (SkillLevels.level(salvagingXp) - 1) * 0.004)
end

-- Skill XP from play (OT-296). Sizes keep a steady hour near PlannedXpPerHour in one skill:
-- about a search every 30 s (12 XP) or a mob kill a minute (15 XP), so the cap takes weeks.
SkillLevels.Awards = table.freeze({
	search = 12, -- a finished container search: Salvaging, or Foraging for food and plants
	kill = 15, -- a credited mob kill: Combat
})
-- No single award is ever bigger than this.
SkillLevels.MaxAward = 200

-- Container types searched with Foraging (food and plants); every other container is
-- Salvaging. Ids never change; a new natural container type joins this list.
SkillLevels.ForageContainers = table.freeze({ fridge = true })
function SkillLevels.searchSkill(containerType: any): string
	return if type(containerType) == "string" and SkillLevels.ForageContainers[containerType]
		then "foraging"
		else "salvaging"
end

-- Adds an award to a skill's XP: the amount is clamped to 0..MaxAward (bad input is 0) and the
-- total never passes MaxXp. Returns the new XP, the XP actually added, and the levels before
-- and after.
function SkillLevels.addXp(xp: any, amount: any): (number, number, number, number)
	local current = if type(xp) == "number" and xp == xp and xp > 0 then math.min(xp, SkillLevels.MaxXp) else 0
	local add = if type(amount) == "number" and amount == amount
		then math.clamp(math.floor(amount), 0, SkillLevels.MaxAward)
		else 0
	local after = math.min(SkillLevels.MaxXp, current + add)
	return after, after - current, SkillLevels.level(current), SkillLevels.level(after)
end

return table.freeze(SkillLevels)
