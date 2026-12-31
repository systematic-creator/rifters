--!strict
-- The persistent player profile (stash, coins, progression, current raid) and pure
-- helpers to change it. Every load runs sanitize(), so bad or tampered data can never
-- add value: unknown items are dropped and numbers are clamped.

-- Weapon rules for gear (v5). Required through script.Parent in Roblox and in the Lune
-- tests (which pass `script` and `require`); a tool that loads this file without them (the
-- economy simulator) can still use the count helpers.
local Config: any, ItemDb: any, Weapons: any, WeaponAffix: any = nil, nil, {}, nil
if script ~= nil then
	Config = require(script.Parent.Config)
	ItemDb = require(script.Parent.ItemDb)
	Weapons = require(script.Parent.Weapons)
	WeaponAffix = require(script.Parent.WeaponAffix)
end
-- v10 last drop rules (OT-212). Guarded: a loader that stubs only the modules above (older
-- tests, tools) gets an empty `lastDrop`, never an error.
local LastDrop: any = nil
if script ~= nil then
	local ok, mod = pcall(function()
		return require(script.Parent.LastDrop)
	end)
	LastDrop = if ok then mod else nil
end
-- OT-501 free Camp Kit rules (CampKit, OT-404). Guarded like LastDrop: a stub loader gets the
-- same file offline, or no kit at all (never an error).
local CampKit: any = nil
do
	local function usable(mod: any): boolean
		return type(mod) == "table" and type(mod.canClaim) == "function" and type(mod.Contents) == "table"
	end
	if script ~= nil then
		local ok, mod = pcall(function(): any
			return require(script.Parent.CampKit)
		end)
		CampKit = if ok and usable(mod) then mod else nil
	end
end
-- OT-510 weekly FP allowance (FactionWeeklyCap). Roblox requires it; a stub loader (tests
-- that supply only some modules) or a tool gets the same file loaded offline. Only a loader
-- with neither pays knockout FP uncapped.
local WeeklyCap: any = nil
do
	local function usable(mod: any): boolean
		return type(mod) == "table" and type(mod.pay) == "function"
	end
	if script ~= nil then
		local ok, mod = pcall(function(): any
			return require(script.Parent.FactionWeeklyCap)
		end)
		WeeklyCap = if ok and usable(mod) then mod else nil
	end
	if WeeklyCap == nil then
		local ok, mod = pcall(function(): any
			local luneRequire: any = require
			local path = "games/extract/shared/src/shared/FactionWeeklyCap.luau"
			return luneRequire("@lune/luau").load(luneRequire("@lune/fs").readFile(path), { debugName = path })()
		end)
		WeeklyCap = if ok and usable(mod) then mod else nil
	end
end

-- OT-482 skill curve (SkillLevels, D343). Loaded like FactionWeeklyCap: Roblox requires it,
-- an offline loader reads the same file. A loader with neither leaves skill XP as it is and
-- writes no curve version, so the record still converts on its next real load.
local SkillCurve: any = nil
do
	local function usable(mod: any): boolean
		return type(mod) == "table" and type(mod.migrateSkills) == "function" and type(mod.CurveVersion) == "number"
	end
	if script ~= nil then
		local ok, mod = pcall(function(): any
			return require(script.Parent.SkillLevels)
		end)
		SkillCurve = if ok and usable(mod) then mod else nil
	end
	if SkillCurve == nil then
		local ok, mod = pcall(function(): any
			local luneRequire: any = require
			local path = "games/extract/shared/src/shared/SkillLevels.luau"
			return luneRequire("@lune/luau").load(luneRequire("@lune/fs").readFile(path), { debugName = path })()
		end)
		SkillCurve = if ok and usable(mod) then mod else nil
	end
end

-- As with LevelCurve, old standalone loaders only supply the v5 dependencies.
local GearSlots = if script == nil or (type(script.Parent) == "table" and not script.Parent.GearSlots)
	then nil
	else require(script.Parent.GearSlots)

export type Piece = {
	uid: string,
	slot: string,
	base: string,
	rarity: string,
	itemLevel: number,
	seed: number,
	durability: number,
	affixes: { { id: string, value: number } },
}

export type Counts = { [string]: number }
-- One weapon instance (docs/weapon-scaling.md section 3). Stats are derived, never stored.
export type Gear = {
	uid: string,
	id: string,
	rarity: string,
	level: number,
	prefixes: { string },
	seed: number,
	durability: number,
	bound: boolean?,
	-- OT-501: a free Camp Kit weapon (worth 0, never sold, salvaged, delivered or vaulted)
	camp: boolean?,
}
-- `items` is what the raider carries as of the last checkpoint (the loadout at deploy).
-- `gear` holds the weapon instances in the raid. Until the raid backpack itself holds
-- instances (OT-069 / OT-070), `items` also keeps one count per carried weapon (a mirror
-- of `gear` by catalog id) so the count-based RaidManager and Melee keep working.
export type Raid = {
	id: string,
	mapId: string,
	items: Counts,
	gear: { Gear },
	-- true while `items` mirrors `gear` by weapon counts (every raid until the raid backpack
	-- holds instances): extract, checkpoint and recover then match gear to those counts
	mirror: boolean,
	startedAt: number,
	checkpointAt: number,
	-- Killer knockout rewards earned so far (OT-059). Written next to the checkpoint, so they
	-- survive a crash; banked once by extract (RaidManager) or recover, forfeited by death.
	pendingCoins: number?,
	pendingCp: number?,
	pendingFaction: string?,
	-- OT-501: the free Camp Kit units this raid started with, by catalog id. Of what is
	-- carried, up to this many of each id are kit units; they return to `campStash`.
	camp: Counts?,
}
export type LastRaid = { mapId: string, result: string, value: number, at: number }
export type Profile = {
	version: number,
	coins: number,
	xp: number,
	backpackLevel: number,
	stash: Counts,
	loadout: Counts,
	raid: Raid?,
	lastRaid: LastRaid?,
	stats: { raids: number, extracts: number, deaths: number },
	-- per faction: cp (spendable), cpTotal (lifetime, sets the tier), quests (progress)
	factions: { [string]: any },
	-- anti-cheat flag counters (log only, no bans in v1)
	flags: Counts,
	-- v3: onboarding state and player settings (see Tutorial.luau, Settings.luau)
	tutorial: any?,
	settings: any?,
	hub: { evolution: any },
	-- v5: weapon instances in the stash, the uids packed for the next raid, and the
	-- counter that issues uids (never reused, so a stale client cannot hit a new item)
	gear: { Gear },
	loadoutGear: { string },
	gearSerial: number,
	-- OT-297. Rolled pieces stay owned across raids. Slots only reference them.
	ownedGear: { Piece },
	equipped: { [string]: string },
	cosmetics: { owned: { [string]: boolean }, beam: string? },
	-- v7: contracts (Quests.luau, docs/quests.md section 8): active, lines, hidden, caps
	quests: any,
	-- v10: the last drop per map, { [mapId] = { region, rift } } (LastDrop.luau, OT-212)
	lastDrop: { [string]: { region: string, rift: string? } },
	-- v8 (base, OT-183) and v9 (progress, stats and skills) are reserved; a record that
	-- already carries them keeps them as they are until their listings sanitize them.
	base: any?,
	progress: any?,
	-- skill XP, { [skillId] = xp } (SkillLevels.luau, OT-291); levels and unlocks are derived.
	-- Optional in the format: a record without it loads with {} (no version bump).
	skills: { [string]: number },
	-- OT-482: the skill curve `skills` is stored on (SkillLevels.CurveVersion). A record
	-- without it is on the original cap-50 curve and is converted once on load, keeping each
	-- skill's level and progress; a newer value is kept and never lowered.
	skillCurve: number?,
	-- OT-510: the weekly FP counter (spec 07 section 3), { week, counted = { [key] = FP } }.
	-- Optional: a record without it loads with none (no version bump). Written in the same
	-- record as the FP it counts.
	fpWeek: { week: number, counted: { [string]: number } }?,
	-- OT-501 (spec 06 section 4.2): a free Camp Kit claimed for the next raid (claimed at the
	-- stash with no weapon packed; it becomes the kit's items when the raid starts), and the
	-- kit items brought back, kept apart from `stash`: worth 0, never sold, salvaged,
	-- delivered or vaulted. Both optional: a record without them loads with none (no bump).
	campKit: boolean?,
	campStash: Counts?,
}

local Stash = {}
-- Profile format version. v1 -> v2 (2026-12-04): factions, flags, raid.checkpointAt.
-- v2 -> v3 (2026-12-04): tutorial (Tutorial.sanitize) and settings (Settings.sanitize),
-- filled in by ProfileStore after sanitize() so this module stays dependency-free.
-- v3 -> v4 (2026-12-04): hub.evolution for the Convergence quest.
-- v4 -> v5 (2026-12-05): weapons become instances (gear, loadoutGear, raid.gear, gearSerial;
-- docs/weapon-scaling.md section 3). Weapon counts are converted one-for-one into plain
-- catalog-rarity level-1 instances; a v3 record jumps straight to v5.
-- v5 -> v6 (2026-12-05): owned/equipped beam colors and optional bound gear.
-- v6 -> v7 (2026-12-07): the contracts block `quests` (OT-137); a v6 record gets it empty.
-- v7 -> v10 (2026-12-07): `lastDrop` (OT-212, docs/rift_points.md section 7.1); a record
-- without it gets {}. v8 (the `base` block, OT-183) and v9 (stats and skills) are reserved
-- numbers: this skips them, keeps a `base` or `progress` table that is already present, and
-- never lowers the version of a record at 10 or above.
-- sanitize() migrates older records (missing fields get defaults); it never drops a known field.
Stash.Version = 10
Stash.MaxGear = 400 -- weapon instances kept in the stash (a sanity bound, not a game limit)
Stash.FlagKinds = { "speed", "noclip", "remote_flood", "pickup_range", "interaction" }

-- v7 contracts block (docs/quests.md section 8). Kept here, not in Quests.luau, so this
-- module stays dependency-free; the shapes match Quests.emptyBlock.
local QUEST_KEY = "^[a-z0-9_]+@[dwl]%d+$"
local QUEST_ID = "^[a-z][a-z0-9_]*$"
local QUEST_STATES = { active = true, ready = true, claimed = true }
Stash.QuestLimits = table.freeze({ open = 3, claimed = 12, lines = 20, hidden = 10, steps = 9 })

function Stash.emptyQuests(): any
	return {
		active = {},
		lines = {},
		hidden = {},
		caps = { day = 0, dayPaid = 0, dayCoins = 0, dayCp = 0, dayFreelance = 0, week = 0, weekPaid = 0, weekGear = 0 },
	}
end

function Stash.defaultProfile(config: any): Profile
	return {
		version = Stash.Version,
		coins = config.StartingCoins,
		xp = 0,
		backpackLevel = 1,
		stash = { battery = 2, bandage = 2 },
		loadout = {},
		raid = nil,
		lastRaid = nil,
		stats = { raids = 0, extracts = 0, deaths = 0 },
		factions = {},
		flags = {},
		gear = {},
		loadoutGear = {},
		gearSerial = 0,
		ownedGear = {},
		equipped = {},
		cosmetics = { owned = {}, beam = nil },
		quests = Stash.emptyQuests(),
		lastDrop = {},
		skills = {},
		skillCurve = if SkillCurve then SkillCurve.CurveVersion else nil, -- new profiles start on it
		hub = {
			evolution = {
				state = "locked",
				chapters = { three_fronts = {}, hold_the_line = 0, tribute = false },
				startedAt = nil,
				doneAt = nil,
			},
		},
	}
end

local function int(v: any, min: number, max: number, default: number): number
	if type(v) ~= "number" or v ~= v then
		return default
	end
	return math.clamp(math.floor(v), min, max)
end

-- OT-482: the skill curve a record is on. Missing or malformed is the original cap-50 curve
-- (0); a whole number at or above 1 is kept as it is.
function Stash.skillCurveOf(raw: any): number
	if type(raw) ~= "number" or raw ~= raw or raw < 1 or raw ~= math.floor(raw) or raw >= 2 ^ 31 then
		return 0
	end
	return raw
end

-- Cleaned skills and the curve they are now on. A record already on this curve or a newer
-- one is returned as it is (never converted twice, never lowered). Without SkillLevels (a
-- stub loader) nothing changes and the curve stays unset, so the next real load converts.
function Stash.convertSkills(skills: { [string]: number }, rawCurve: any): ({ [string]: number }, number?)
	local curve = Stash.skillCurveOf(rawCurve)
	if SkillCurve == nil then
		return skills, if curve > 0 then curve else nil
	end
	if curve >= SkillCurve.CurveVersion then
		return skills, curve
	end
	local converted, version = SkillCurve.migrateSkills(skills, nil)
	return converted, version
end

-- The skills block (OT-291): { [skillId] = xp }. Kept dependency-free: any well-formed id is
-- kept (a skill added by a newer build is not lost), xp is a whole number in 0..MaxSkillXp,
-- and anything else is dropped. A record without the block gets {}.
local SKILL_ID = "^[a-z][a-z0-9_]*$"
Stash.MaxSkills = 32
Stash.MaxSkillXp = 1e9

function Stash.cleanSkills(raw: any): { [string]: number }
	local out: { [string]: number } = {}
	if type(raw) ~= "table" then
		return out
	end
	local n = 0
	for id, xp in raw do
		if
			type(id) == "string"
			and #id <= 32
			and string.match(id, SKILL_ID)
			and type(xp) == "number"
			and xp == xp
			and n < Stash.MaxSkills
		then
			out[id] = int(xp, 0, Stash.MaxSkillXp, 0)
			n += 1
		end
	end
	return out
end

local function cleanCounts(raw: any, itemDb: any, cap: number): Counts
	local out: Counts = {}
	if type(raw) ~= "table" then
		return out
	end
	for id, n in raw do
		-- canonical() follows ItemDb.Aliases so renamed items keep their owners' counts.
		local real = if type(id) == "string" then itemDb.canonical(id) else nil
		if real then
			local c = int(n, 0, cap, 0)
			if c > 0 then
				out[real] = math.min(cap, (out[real] or 0) + c)
			end
		end
	end
	return out
end

local MAX_FACTIONS = 32

-- OT-510: the weekly FP counter. Keys are faction ids or the shared "ashfall" key; counts are
-- whole FP from 0 to the allowance (600). Anything else is dropped; a hostile or missing
-- counter is nil, which reads as nothing counted this week.
function Stash.cleanFpWeek(raw: any): { week: number, counted: { [string]: number } }?
	if type(raw) ~= "table" or type(raw.week) ~= "number" or raw.week ~= raw.week then
		return nil
	end
	if raw.week ~= math.floor(raw.week) or math.abs(raw.week) > 1e7 then
		return nil
	end
	local counted: { [string]: number } = {}
	if type(raw.counted) == "table" then
		local n = 0
		for key, v in raw.counted do
			if n < MAX_FACTIONS and type(key) == "string" and #key <= 32 and string.match(key, "^[a-z][a-z0-9_]*$") then
				local fp = int(v, 0, 600, 0)
				if fp > 0 then
					counted[key] = fp
					n += 1
				end
			end
		end
	end
	return { week = raw.week, counted = counted }
end
local MAX_QUESTS = 64

-- Faction standing: { [factionId] = { cp, cpTotal, quests = { [questKey] = { progress, claimed } } } }.
-- Kept generic (no faction data needed). Unknown faction ids are kept, so a faction file
-- that is renamed or not loaded never wipes anyone's standing. v1 records have none.
function Stash.cleanFactions(raw: any): { [string]: any }
	local out: { [string]: any } = {}
	if type(raw) ~= "table" then
		return out
	end
	local nf = 0
	for fid, f in raw do
		if
			nf < MAX_FACTIONS
			and type(fid) == "string"
			and string.match(fid, "^[a-z][a-z0-9_]*$")
			and #fid <= 32
			and type(f) == "table"
		then
			nf += 1
			local total = int(f.cpTotal, 0, 1e9, 0)
			local entry = { cp = math.min(int(f.cp, 0, 1e9, 0), total), cpTotal = total, quests = {} }
			if type(f.quests) == "table" then
				local nq = 0
				for qk, q in f.quests do
					if nq < MAX_QUESTS and type(qk) == "string" and #qk <= 64 and type(q) == "table" then
						nq += 1
						entry.quests[qk] = { progress = int(q.progress, 0, 1e9, 0), claimed = q.claimed == true }
					end
				end
			end
			out[fid] = entry
		end
	end
	return out
end

local function cleanEvolution(raw: any, config: any): any
	local out: {
		state: string,
		chapters: any,
		startedAt: number?,
		doneAt: number?,
	} = {
		state = "locked",
		chapters = { three_fronts = {}, hold_the_line = 0, tribute = false },
		startedAt = nil,
		doneAt = nil,
	}
	if type(raw) ~= "table" then
		return out
	end
	if raw.state == "active" or raw.state == "done" then
		out.state = raw.state
	end
	if type(raw.startedAt) == "number" and raw.startedAt == raw.startedAt then
		out.startedAt = math.clamp(math.floor(raw.startedAt), 0, 1e12)
	end
	if type(raw.doneAt) == "number" and raw.doneAt == raw.doneAt then
		out.doneAt = math.clamp(math.floor(raw.doneAt), 0, 1e12)
	end
	local chapters = raw.chapters
	if type(chapters) ~= "table" then
		return out
	end
	-- With a map list, only registered maps keep progress. ProfileStore loads with the
	-- base Config (no MapList), so without one every well-formed map id is kept: a map
	-- registered after the save was written must not lose its progress on load.
	local hasMapList = type(config.MapList) == "table"
	local allowed: { [string]: boolean } = {}
	if hasMapList then
		for _, map in config.MapList do
			if type(map) == "table" and type(map.id) == "string" then
				allowed[map.id] = true
			end
		end
	end
	if type(chapters.three_fronts) == "table" then
		for id, value in chapters.three_fronts do
			if type(id) == "string" and value == true then
				local keep = if hasMapList
					then allowed[id] == true
					else #id <= 32 and string.match(id, "^[a-z][a-z0-9_]*$") ~= nil
				if keep then
					out.chapters.three_fronts[id] = true
				end
			end
		end
	end
	-- The saved chapter 1 required count (D349) is optional: older saves have none, and
	-- a rejoining player's count must not rise when new maps are registered.
	local required = chapters.three_fronts_required
	if
		type(required) == "number"
		and required == required
		and required ~= math.huge
		and required ~= -math.huge
		and required >= 1
	then
		out.chapters.three_fronts_required = math.floor(required)
	end
	out.chapters.hold_the_line = int(chapters.hold_the_line, 0, 8, 0)
	out.chapters.tribute = chapters.tribute == true
	return out
end

-- Weapon gear (v5, docs/weapon-scaling.md section 3) -------------------------------------
-- Stackable items stay counts; each weapon is one instance in a gear list. The client never
-- sends rarity, level, prefixes, seed or durability: only a uid, which must be owned.

local function affixConfig(config: any?): any
	return (config and config.WeaponAffix) or Config.WeaponAffix
end

function Stash.isWeapon(id: any): boolean
	return type(id) == "string" and Weapons[id] ~= nil
end

-- A well-formed gear uid: "g_" then a-z, 0-9 or _, 4-24 characters in all. No catalog id
-- starts with "g_", so a remote argument is a uid exactly when it starts with "g_".
function Stash.isUid(v: any): boolean
	return type(v) == "string" and #v >= 4 and #v <= 24 and string.match(v, "^g_[a-z0-9_]+$") ~= nil
end

-- Meant as a uid (starts with "g_"); if it is not also isUid it is malformed (bad_args).
function Stash.looksLikeUid(v: any): boolean
	return type(v) == "string" and string.sub(v, 1, 2) == "g_"
end

local DIGITS = "0123456789abcdefghijklmnopqrstuvwxyz"

local function base36(n: number): string
	local out = ""
	repeat
		local d = n % 36
		out = string.sub(DIGITS, d + 1, d + 1) .. out
		n = n // 36
	until n == 0
	return out
end

-- The serial number inside a uid this module issued ("g_" .. base36), or 0.
local function uidSerial(uid: string): number
	local body = string.match(uid, "^g_([0-9a-z]+)$")
	if not body or #body > 8 then
		return 0
	end
	return tonumber(body, 36) or 0
end

-- A fresh uid, unique in the profile: gearSerial only goes up, so a uid is never reused
-- (a stale client request can never hit a newer item).
function Stash.newUid(p: Profile): string
	p.gearSerial += 1
	local body = base36(p.gearSerial)
	if #body < 4 then
		body = string.rep("0", 4 - #body) .. body
	end
	return "g_" .. body
end

-- A plain instance: catalog rarity, `level`, no prefixes, full durability, a fresh uid.
-- Used by the migration, shop buys and weapons that still arrive as counts.
function Stash.newGear(p: Profile, id: string, level: number?, seed: number?, config: any?): Gear
	local item = ItemDb.get(id)
	local inst: Gear = {
		uid = Stash.newUid(p),
		id = id,
		rarity = if item then item.rarity else "common",
		level = level or 1,
		prefixes = {},
		seed = seed or 0,
		durability = 1,
	}
	inst.durability = WeaponAffix.stats(inst, Weapons, affixConfig(config)).maxDurability
	return inst
end

local function cloneGear(g: Gear): Gear
	local c = table.clone(g)
	c.prefixes = table.clone(g.prefixes)
	return c
end

function Stash.cloneGearList(list: { Gear }): { Gear }
	local out = {}
	for i, g in list do
		out[i] = cloneGear(g)
	end
	return out
end

-- The instance with this uid in a list, and its index.
function Stash.findGear(list: { Gear }, uid: string): (Gear?, number?)
	for i, g in list do
		if g.uid == uid then
			return g, i
		end
	end
	return nil, nil
end

-- How many instances of each catalog id a list holds.
function Stash.gearCounts(list: { Gear }): Counts
	local out: Counts = {}
	for _, g in list do
		out[g.id] = (out[g.id] or 0) + 1
	end
	return out
end

-- Counts with the weapon ids taken out (they live in gear).
function Stash.withoutWeapons(c: Counts): Counts
	local out: Counts = {}
	for id, n in c do
		if not Stash.isWeapon(id) then
			out[id] = n
		end
	end
	return out
end

local function sortedWeaponIds(c: Counts): { string }
	local ids = {}
	for id, n in c do
		if Stash.isWeapon(id) and type(n) == "number" and n >= 1 then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return ids
end

-- `n` plain instances of a weapon id exactly as OT-067 migrates counts: catalog rarity,
-- level 1, no prefixes, full catalog durability, seed 0, fresh uids.
local function migrated(p: Profile, id: string, n: number): { Gear }
	local made = WeaponAffix.migrateCounts({ [id] = n }, ItemDb, Weapons, function(): string
		return Stash.newUid(p)
	end)
	return made.instances :: any
end

local function addGear(p: Profile, list: { Gear })
	for _, g in list do
		if #p.gear < Stash.MaxGear then
			table.insert(p.gear, g)
		end
	end
end

-- The instances matching the weapon counts in `carried`: taken from `pool` (in pool order),
-- then minted as plain level-1 instances for any extra, such as a weapon picked up as a
-- count before OT-069 stamps instances. Pool instances that are not carried are left out
-- (dropped or broken in the raid). Weapon ids sorted, so the result is stable.
function Stash.settleGear(p: Profile, pool: { Gear }, carried: Counts): { Gear }
	local byId: { [string]: { Gear } } = {}
	for _, g in pool do
		local l = byId[g.id]
		if not l then
			l = {}
			byId[g.id] = l
		end
		table.insert(l, g)
	end
	local out: { Gear } = {}
	for _, id in sortedWeaponIds(carried) do
		local have = byId[id] or {}
		local n = math.min(math.floor(carried[id]), Stash.MaxGear)
		for i = 1, math.min(n, #have) do
			table.insert(out, have[i])
		end
		if n > #have then
			for _, g in migrated(p, id, n - #have) do
				table.insert(out, g)
			end
		end
	end
	return out
end

-- Converts weapon counts left in the stash and the loadout into gear, one for one (the
-- migration, and any weapon still granted as a count, e.g. a quest reward). Stash weapon
-- counts become plain instances; a loadout weapon count packs that many of them. Returns
-- how many instances were created. Idempotent: afterwards no weapon count is left.
function Stash.normalizeGear(p: Profile, _config: any?): number
	local made = 0
	for _, id in sortedWeaponIds(p.stash) do
		local n = math.min(math.floor(p.stash[id]), Stash.MaxGear - #p.gear)
		p.stash[id] = nil
		if n > 0 then
			for _, g in migrated(p, id, n) do
				table.insert(p.gear, g)
				made += 1
			end
		end
	end
	for _, id in sortedWeaponIds(p.loadout) do
		local want = math.floor(p.loadout[id])
		p.loadout[id] = nil
		local packed: { [string]: boolean } = {}
		local have = 0
		for _, uid in p.loadoutGear do
			packed[uid] = true
			local g = Stash.findGear(p.gear, uid)
			if g and g.id == id then
				have += 1
			end
		end
		for _, g in p.gear do
			if have >= want then
				break
			end
			if g.id == id and not packed[g.uid] then
				table.insert(p.loadoutGear, g.uid)
				have += 1
			end
		end
	end
	return made
end

-- Removes one instance from the stash (and from the packed list). Returns it, or nil if
-- the player does not own that uid.
function Stash.takeGear(p: Profile, uid: string): Gear?
	local g, i = Stash.findGear(p.gear, uid)
	if not g or not i then
		return nil
	end
	table.remove(p.gear, i)
	local j = table.find(p.loadoutGear, uid)
	if j then
		table.remove(p.loadoutGear, j)
	end
	return g
end

-- The `count` instances of a catalog id to give up first (a sale by catalog id, or a
-- deliver claim): unpacked before packed, then lowest value, then lowest uid.
function Stash.cheapestGear(
	p: Profile,
	id: string,
	count: number,
	itemDb: any?,
	config: any?,
	sellableOnly: boolean?
): { Gear }
	local cfg = affixConfig(config)
	local db = itemDb or ItemDb
	local list = {}
	for _, g in p.gear do
		if g.id == id and (not sellableOnly or (not g.bound and g.camp ~= true)) then
			table.insert(list, g)
		end
	end
	local value: { [string]: number } = {}
	for _, g in list do
		value[g.uid] = WeaponAffix.instanceValue(g, db, cfg)
	end
	table.sort(list, function(a: Gear, b: Gear): boolean
		local pa = table.find(p.loadoutGear, a.uid) ~= nil
		local pb = table.find(p.loadoutGear, b.uid) ~= nil
		if pa ~= pb then
			return not pa
		end
		if value[a.uid] ~= value[b.uid] then
			return value[a.uid] < value[b.uid]
		end
		return a.uid < b.uid
	end)
	local out = {}
	for i = 1, math.min(count, #list) do
		out[i] = list[i]
	end
	return out
end

-- What the trader (and a faction vendor) pays for an instance.
function Stash.gearValue(g: Gear, itemDb: any?, config: any?): number
	if g.camp == true then
		return 0 -- OT-501: Camp Kit items are worth 0
	end
	return WeaponAffix.instanceValue(g, itemDb or ItemDb, affixConfig(config))
end

-- The coin price of one shop weapon at an offer's tier (the level-1 offer price times the
-- shop level's multiplier).
function Stash.shopPrice(offerPrice: number, tier: number?, config: any?): number
	return WeaponAffix.shopPrice(offerPrice, tier or 1, affixConfig(config))
end

-- A shop weapon: catalog rarity, the offer tier's shop level, no prefixes, full durability.
-- Returns the new instance and its coin price (WeaponAffix.shopPrice of the offer price).
function Stash.shopGear(p: Profile, id: string, offerPrice: number, tier: number?, config: any?): (Gear, number)
	local cfg = affixConfig(config)
	local t = tier or 1
	-- the seed is only an audit field (stats are never re-derived from it): a fresh,
	-- deterministic number per instance
	local seed = (p.gearSerial + 1) * 2654435761 % 2147483647
	local g = Stash.newGear(p, id, WeaponAffix.shopLevel(t, cfg), seed, config)
	return g, WeaponAffix.shopPrice(offerPrice, t, cfg)
end

-- Used by both the hub preview and the CP purchase, never by random drops.
function Stash.exclusiveSpec(offer: any, itemDb: any?, config: any?): any
	local db = itemDb or ItemDb
	local item = db.get(offer.itemId)
	if not item or not Stash.isWeapon(offer.itemId) then
		return nil
	end
	return (WeaponAffix.checkOffer(offer, item, affixConfig(config)))
end

function Stash.exclusiveGear(p: Profile, id: string, spec: any, config: any?): Gear
	local seed = (p.gearSerial + 1) * 2654435761 % 2147483647
	local g: Gear = {
		uid = Stash.newUid(p),
		id = id,
		rarity = spec.rarity,
		level = spec.level,
		prefixes = table.clone(spec.prefixes),
		seed = seed,
		durability = 1,
		bound = true,
	}
	g.durability = WeaponAffix.stats(g, Weapons, affixConfig(config)).maxDurability
	return g
end

-- Resolve the cosmetic catalog only if the save has ownership data. The offline
-- economy loader uses the count-only helpers without Roblox dependencies.
-- Sorted string keys of a table that match a pattern, at most maxLen characters each.
local function keysMatching(raw: any, pattern: string, maxLen: number): { string }
	local keys: { string } = {}
	if type(raw) ~= "table" then
		return keys
	end
	for k in raw do
		if type(k) == "string" and #k <= maxLen and string.match(k, pattern) then
			table.insert(keys, k)
		end
	end
	table.sort(keys)
	return keys
end

-- Progress is a count, or a small table of named counts (phase 2 objectives).
local function cleanProgress(raw: any): any
	if type(raw) == "table" then
		local out: { [string]: number } = {}
		for i, k in keysMatching(raw, QUEST_ID, 24) do
			if i > 4 then
				break
			end
			out[k] = int(raw[k], 0, 1e6, 0)
		end
		return out
	end
	return int(raw, 0, 1e6, 0)
end

-- Clamp every field, drop unknown keys and malformed ids; at most 3 open (active or ready)
-- contracts, 12 claimed markers, 20 lines and 10 hidden quests (sorted keys, so the same
-- record always keeps the same entries).
function Stash.cleanQuests(raw: any): any
	local out = Stash.emptyQuests()
	if type(raw) ~= "table" then
		return out
	end
	local limits = Stash.QuestLimits
	local open, claimed = 0, 0
	local active = if type(raw.active) == "table" then raw.active else {}
	for _, key in keysMatching(active, QUEST_KEY, 64) do
		local e = active[key]
		if type(e) == "table" then
			local state = if QUEST_STATES[e.state] then e.state else "active"
			local isClaimed = state == "claimed"
			if (isClaimed and claimed < limits.claimed) or (not isClaimed and open < limits.open) then
				if isClaimed then
					claimed += 1
				else
					open += 1
				end
				out.active[key] = {
					acceptedAt = int(e.acceptedAt, 0, 1e12, 0),
					progress = cleanProgress(e.progress),
					state = state,
					shared = e.shared == true and state == "active",
				}
			end
		end
	end
	local lines = if type(raw.lines) == "table" then raw.lines else {}
	for i, id in keysMatching(lines, QUEST_ID, 32) do
		local l = lines[id]
		if i > limits.lines then
			break
		end
		if type(l) == "table" then
			local done: { number } = {}
			if type(l.doneSteps) == "table" then
				for _, n in l.doneSteps do
					local step = int(n, 0, limits.steps, 0)
					if step >= 1 and not table.find(done, step) and #done < limits.steps then
						table.insert(done, step)
					end
				end
				table.sort(done)
			end
			out.lines[id] = { step = int(l.step, 0, limits.steps, 0), doneSteps = done, claimed = l.claimed == true }
		end
	end
	local hidden = if type(raw.hidden) == "table" then raw.hidden else {}
	for i, id in keysMatching(hidden, QUEST_ID, 32) do
		if i > limits.hidden then
			break
		end
		local h = hidden[id]
		if type(h) == "table" then
			out.hidden[id] = { step = int(h.step, 0, limits.steps, 0), found = h.found == true }
		end
	end
	local caps = raw.caps
	if type(caps) == "table" then
		out.caps = {
			day = int(caps.day, 0, 1e7, 0),
			dayPaid = int(caps.dayPaid, 0, 100, 0),
			dayCoins = int(caps.dayCoins, 0, 1e6, 0),
			dayCp = int(caps.dayCp, 0, 1e6, 0),
			dayFreelance = int(caps.dayFreelance, 0, 100, 0),
			week = int(caps.week, 0, 1e6, 0),
			weekPaid = int(caps.weekPaid, 0, 1000, 0),
			weekGear = int(caps.weekGear, 0, 100, 0),
		}
	end
	return out
end

local function cleanCosmetics(raw: any): { owned: { [string]: boolean }, beam: string? }
	local out: { owned: { [string]: boolean }, beam: string? } = { owned = {}, beam = nil }
	if type(raw) ~= "table" or type(raw.owned) ~= "table" or next(raw.owned) == nil or script == nil then
		return out
	end
	local Cosmetics = require(script.Parent.Cosmetics)
	for _, cosmetic in Cosmetics.List do
		if raw.owned[cosmetic.id] == true then
			out.owned[cosmetic.id] = true
		end
	end
	if type(raw.beam) == "string" and out.owned[raw.beam] then
		out.beam = raw.beam
	end
	return out
end

local function cleanGearList(raw: any, p: Profile, itemDb: any, config: any, seen: { [string]: boolean }): { Gear }
	local out: { Gear } = {}
	if type(raw) ~= "table" then
		return out
	end
	for i = 1, math.min(#raw, Stash.MaxGear) do
		local inst = WeaponAffix.sanitizeInstance(raw[i], itemDb, Weapons, affixConfig(config))
		if inst then
			local uid = inst.uid
			-- a duplicate uid is dropped (it can only come from a bad write; never add value)
			if uid == nil or not Stash.isUid(uid) then
				uid = nil
			end
			if uid == nil or not seen[uid] then
				if uid then
					p.gearSerial = math.max(p.gearSerial, uidSerial(uid))
				end
				table.insert(out, {
					uid = uid or "",
					id = inst.id,
					rarity = inst.rarity,
					level = inst.level,
					prefixes = inst.prefixes,
					seed = inst.seed,
					durability = inst.durability,
					bound = inst.bound,
					camp = if type(raw[i]) == "table" and raw[i].camp == true then true else nil,
				})
				if uid then
					seen[uid] = true
				end
			end
		end
	end
	return out
end

local function integer(v: any): boolean
	return type(v) == "number" and math.abs(v) < 2 ^ 53 and v == math.floor(v)
end

-- Keep only the OT-288 fields and the persisted identity and remaining durability.
-- Never reroll from the seed. Reject sparse affixes before copying to a dense array.
local function cleanPiece(g: any): Piece?
	if
		not GearSlots
		or type(g) ~= "table"
		or not Stash.isUid(g.uid)
		or not integer(g.seed)
		or not integer(g.durability)
		or g.durability <= 0
		or not GearSlots.valid(g)
	then
		return nil
	end
	local affixes: { { id: string, value: number } } = {}
	for i, r in g.affixes do
		if not integer(i) or i < 1 or i > #g.affixes or not integer(r.value) then
			return nil
		end
		affixes[i] = { id = r.id, value = r.value }
	end
	for i = 1, #g.affixes do
		if not affixes[i] then
			return nil
		end
	end
	return {
		uid = g.uid,
		slot = g.slot,
		base = g.base,
		rarity = g.rarity,
		itemLevel = g.itemLevel,
		seed = g.seed,
		durability = g.durability,
		affixes = affixes,
	}
end

local function cleanOwned(p: Profile, raw: any, seen: { [string]: boolean })
	if type(raw.ownedGear) ~= "table" then
		return
	end
	for i = 1, math.min(#raw.ownedGear, Stash.MaxGear) do
		local g = cleanPiece(raw.ownedGear[i])
		if g and not seen[g.uid] then
			seen[g.uid] = true
			p.gearSerial = math.max(p.gearSerial, uidSerial(g.uid))
			table.insert(p.ownedGear, g)
			if type(raw.equipped) == "table" and raw.equipped[g.slot] == g.uid then
				p.equipped[g.slot] = g.uid
			end
		end
	end
end

local function issueMissingUids(p: Profile, list: { Gear }, seen: { [string]: boolean })
	for _, g in list do
		if g.uid == "" then
			g.uid = Stash.newUid(p)
			seen[g.uid] = true
		end
	end
end

-- OT-441: a stored record written by a newer build (its version is above Stash.Version).
-- ProfileStore refuses such a record instead of sanitizing it, so fields this build does not
-- know are never dropped and written back.
function Stash.isNewerRecord(raw: any): boolean
	return type(raw) == "table" and type(raw.version) == "number" and raw.version > Stash.Version
end

-- OT-441: limits for the free-form `base` and `progress` blocks (base_plots.md: under 8 KB).
Stash.BlockMaxBytes = 8 * 1024
Stash.BlockMaxDepth = 16

local function isFiniteNumber(v: any): boolean
	return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

-- JSON-encoded length of a string, counting the escapes JSONEncode would add.
local function jsonStringBytes(str: string): number
	local extra = 0
	for i = 1, #str do
		local b = string.byte(str, i)
		if b == 34 or b == 92 then
			extra += 1 -- \" and \\
		elseif b < 32 then
			extra += 5 -- \u00XX
		end
	end
	return #str + extra + 2
end

-- Deep copy of a JSON-safe table (string or whole-number keys, never both in one table;
-- nested tables, strings, finite numbers and booleans; no cycles; at most BlockMaxDepth deep),
-- or nil plus a reason. `budget` is the JSON size left; the copy fails once it is spent.
local function copyJsonSafe(v: any, depth: number, onPath: { [any]: boolean }, budget: { n: number }): (any, string?)
	local t = type(v)
	if t == "string" then
		budget.n -= jsonStringBytes(v)
		return v, if budget.n < 0 then "too big" else nil
	elseif t == "boolean" then
		budget.n -= 5
		return v, if budget.n < 0 then "too big" else nil
	elseif t == "number" then
		if not isFiniteNumber(v) then
			return nil, "not a finite number"
		end
		budget.n -= #tostring(v)
		return v, if budget.n < 0 then "too big" else nil
	elseif t ~= "table" then
		return nil, "unsupported value"
	end
	if depth > Stash.BlockMaxDepth then
		return nil, "too deep"
	end
	if onPath[v] then
		return nil, "cycle"
	end
	onPath[v] = true
	local out = {}
	local hasString, hasNumber = false, false
	budget.n -= 2 -- {} or []
	for k, child in v do
		if type(k) == "string" then
			hasString = true
			budget.n -= jsonStringBytes(k) + 2 -- "key": and a comma
		elseif type(k) == "number" and isFiniteNumber(k) and k == math.floor(k) then
			hasNumber = true
			budget.n -= 1 -- a comma
		else
			onPath[v] = nil
			return nil, "bad key"
		end
		if hasString and hasNumber then
			onPath[v] = nil
			return nil, "mixed keys"
		end
		local copy, err = copyJsonSafe(child, depth + 1, onPath, budget)
		if err then
			onPath[v] = nil
			return nil, err
		end
		out[k] = copy
	end
	onPath[v] = nil
	return out, nil
end

-- A copy of a reserved profile block (`base`, `progress`) when it is a JSON-safe table within
-- Stash.BlockMaxBytes, else nil (dropped like a missing block). Unknown keys inside a valid
-- block are kept: their own listings own what the block holds. Never raises.
function Stash.cleanBlock(v: any, maxBytes: number?): any
	if type(v) ~= "table" then
		return nil
	end
	local ok, copy, err = pcall(copyJsonSafe, v, 1, {}, { n = maxBytes or Stash.BlockMaxBytes })
	if not ok or err ~= nil then
		return nil
	end
	return copy
end

function Stash.sanitize(raw: any, itemDb: any, config: any): Profile
	local p = Stash.defaultProfile(config)
	if type(raw) ~= "table" then
		return p
	end
	p.coins = int(raw.coins, 0, 1e12, config.StartingCoins)
	p.xp = int(raw.xp, 0, 1e12, 0)
	p.backpackLevel = int(raw.backpackLevel, 1, config.Backpack.MaxLevel, 1)
	if raw.stash ~= nil then
		p.stash = cleanCounts(raw.stash, itemDb, config.StashItemCap)
	end
	p.loadout = cleanCounts(raw.loadout, itemDb, config.StashItemCap)
	if type(raw.raid) == "table" and type(raw.raid.mapId) == "string" then
		local raid: Raid = {
			id = tostring(raw.raid.id),
			mapId = raw.raid.mapId,
			items = cleanCounts(raw.raid.items, itemDb, config.StashItemCap),
			gear = {},
			mirror = raw.raid.mirror ~= false,
			startedAt = int(raw.raid.startedAt, 0, 1e12, 0),
			checkpointAt = int(raw.raid.checkpointAt, 0, 1e12, 0),
		}
		local camp = cleanCounts(raw.raid.camp, itemDb, config.StashItemCap)
		raid.camp = if next(camp) ~= nil then camp else nil
		-- pending knockout rewards (OT-059): clamped to the per-raid caps, faction id checked
		local ko = config.Knockout
		local pc = int(raw.raid.pendingCoins, 0, if ko then ko.CoinCapPerPlayer else 1e6, 0)
		local pcp = int(raw.raid.pendingCp, 0, if ko then ko.CpCapPerPlayer else 1e6, 0)
		local pf = raw.raid.pendingFaction
		local validFaction = type(pf) == "string" and #pf <= 32 and string.match(pf, "^[a-z][a-z0-9_]*$") ~= nil
		if pc > 0 then
			raid.pendingCoins = pc
		end
		if pcp > 0 and validFaction then
			raid.pendingCp = pcp
		end
		if (pc > 0 or pcp > 0) and validFaction then
			raid.pendingFaction = pf
		end
		p.raid = raid
	end
	if type(raw.lastRaid) == "table" then
		p.lastRaid = {
			mapId = tostring(raw.lastRaid.mapId),
			result = tostring(raw.lastRaid.result),
			value = int(raw.lastRaid.value, 0, 1e12, 0),
			at = int(raw.lastRaid.at, 0, 1e12, 0),
		}
	end
	if type(raw.stats) == "table" then
		p.stats = {
			raids = int(raw.stats.raids, 0, 1e9, 0),
			extracts = int(raw.stats.extracts, 0, 1e9, 0),
			deaths = int(raw.stats.deaths, 0, 1e9, 0),
		}
	end
	if type(raw.flags) == "table" then
		for _, kind in Stash.FlagKinds do
			local n = int(raw.flags[kind], 0, 1e9, 0)
			if n > 0 then
				p.flags[kind] = n
			end
		end
	end
	p.factions = Stash.cleanFactions(raw.factions)
	p.cosmetics = cleanCosmetics(raw.cosmetics)
	p.quests = Stash.cleanQuests(raw.quests) -- v7; a v6 record has none and gets it empty
	p.lastDrop = if LastDrop then LastDrop.clean(raw.lastDrop) else {} -- v10; missing or hostile: {}
	-- reserved v8 / v9 blocks: kept whole when JSON-safe and under the size cap (their
	-- listings own their fields), else dropped like a missing block (OT-441)
	local base = Stash.cleanBlock(raw.base)
	if base ~= nil then
		p.base = base
	end
	local progress = Stash.cleanBlock(raw.progress)
	if progress ~= nil then
		p.progress = progress
	end
	p.skills = Stash.cleanSkills(raw.skills) -- OT-291; an older record has none and gets {}
	-- OT-482: convert cleaned skills once to the D343 curve and record the curve with them
	p.skills, p.skillCurve = Stash.convertSkills(p.skills, raw.skillCurve)
	-- OT-501: the claimed kit and the kit items brought back (optional, nil when absent)
	p.campKit = if raw.campKit == true then true else nil
	local campStash = Stash.withoutWeapons(cleanCounts(raw.campStash, itemDb, config.StashItemCap))
	p.campStash = if next(campStash) ~= nil then campStash else nil
	p.fpWeek = Stash.cleanFpWeek(raw.fpWeek) -- OT-510; optional, nil when absent or hostile
	-- a record from a newer build keeps its version (never lowered)
	p.version = math.max(Stash.Version, int(raw.version, 0, 1e6, 0))
	p.hub = { evolution = cleanEvolution(type(raw.hub) == "table" and raw.hub.evolution, config) }

	-- v5 gear. Sanitize may clamp or drop an instance; it never raises rarity, level or
	-- durability and never adds a prefix (WeaponAffix.sanitizeInstance).
	p.gearSerial = int(raw.gearSerial, 0, 1e12, 0)
	local seen: { [string]: boolean } = {}
	p.gear = cleanGearList(raw.gear, p, itemDb, config, seen)
	local raid = p.raid
	if raid then
		raid.gear = cleanGearList(type(raw.raid) == "table" and raw.raid.gear, p, itemDb, config, seen)
	end
	-- Reserve rolled uids before legacy migration issues any new ones.
	cleanOwned(p, raw, seen)
	if raid then
		issueMissingUids(p, raid.gear, seen)
		if raid.mirror then
			-- a v4 raid: its weapon counts get instances (the counts stay as the mirror)
			raid.gear = Stash.settleGear(p, raid.gear, raid.items)
		end
	end
	issueMissingUids(p, p.gear, seen)
	-- packed uids must exist (in the stash, or in the raid they went out with)
	if type(raw.loadoutGear) == "table" then
		for i = 1, math.min(#raw.loadoutGear, Stash.MaxGear) do
			local uid = raw.loadoutGear[i]
			if
				Stash.isUid(uid)
				and not table.find(p.loadoutGear, uid)
				and (Stash.findGear(p.gear, uid) or (raid and Stash.findGear(raid.gear, uid)))
			then
				table.insert(p.loadoutGear, uid)
			end
		end
	end
	-- weapon counts (v3/v4 records, or a later leftover) become instances one for one
	Stash.normalizeGear(p, config)
	return p
end

function Stash.has(stash: Counts, items: Counts): boolean
	for id, n in items do
		if (stash[id] or 0) < n then
			return false
		end
	end
	return true
end

function Stash.add(stash: Counts, items: Counts, cap: number)
	for id, n in items do
		if n > 0 then
			stash[id] = math.min(cap, (stash[id] or 0) + n)
		end
	end
end

function Stash.remove(stash: Counts, items: Counts): boolean
	if not Stash.has(stash, items) then
		return false
	end
	for id, n in items do
		local left: number = (stash[id] or 0) - n
		if left > 0 then
			stash[id] = left
		else
			stash[id] = nil
		end
	end
	return true
end

function Stash.capacity(backpackLevel: number, config: any): { slots: number, maxWeight: number }
	local b = config.Backpack
	local lvl = math.clamp(backpackLevel, 1, b.MaxLevel) - 1
	return { slots = b.BaseSlots + lvl * b.SlotsPerLevel, maxWeight = b.BaseWeight + lvl * b.WeightPerLevel }
end

-- Older standalone loaders supply a fixed table of pre-D38 dependencies.
-- Roblox always requires LevelCurve, so a missing module fails visibly.
local LevelCurve = if script == nil or (type(script.Parent) == "table" and not script.Parent.LevelCurve)
	then nil
	else require(script.Parent.LevelCurve)

function Stash.level(xp: number): number
	if LevelCurve then
		return LevelCurve.level(xp)
	end
	return math.floor(math.sqrt(math.max(0, xp) / 100)) + 1
end

-- Resolve the saved references for CharacterSheetModel and GearSlots.
function Stash.equippedGear(p: Profile): { [string]: Piece }
	local out: { [string]: Piece } = {}
	for _, g in p.ownedGear do
		if p.equipped[g.slot] == g.uid then
			out[g.slot] = g
		end
	end
	return out
end

function Stash.equip(p: Profile, slot: string, uid: string): boolean
	if
		not GearSlots
		or not GearSlots.isSlot(slot)
		or not Stash.isUid(uid)
		or Stash.findGear(p.gear, uid)
		or (p.raid and Stash.findGear(p.raid.gear, uid))
	then
		return false
	end
	for _, current in p.equipped do
		if current == uid then
			return false
		end
	end
	local found: Piece? = nil
	for _, g in p.ownedGear do
		if g.uid == uid then
			if found or g.slot ~= slot then
				return false
			end
			found = cleanPiece(g)
			if not found then
				return false
			end
		end
	end
	if not found or not GearSlots.canEquip(found, Stash.level(p.xp)) then
		return false
	end
	p.equipped[slot] = uid
	return true
end

function Stash.unequip(p: Profile, slot: string): boolean
	if not GearSlots or not GearSlots.isSlot(slot) or not p.equipped[slot] then
		return false
	end
	p.equipped[slot] = nil
	return true
end

-- Moves the chosen loadout out of the stash into a new raid: the counts, and the packed
-- gear instances (loadoutGear) into raid.gear. While the raid backpack is count-based, the
-- raid's items also count each packed weapon (the mirror). Returns false (and leaves the
-- profile untouched) if the stash does not hold the loadout.
-- OT-501 (spec 06 section 4.2, D89, D107): the free Camp Kit. A player claims one at the stash
-- whenever nothing packed is a weapon; it becomes the kit's items when the next raid starts.
-- Kit items are worth 0, are never sold, salvaged, delivered or vaulted, and the ones brought
-- back go to `campStash`, apart from the stash a trader, a bench or a quest reads.
Stash.CampKitContents = if CampKit then CampKit.Contents else table.freeze({})

local function packedHasNoWeapon(p: Profile): boolean
	return CampKit ~= nil and CampKit.canClaim({ loadout = p.loadout, loadoutGear = p.loadoutGear })
end

-- Whether a Camp Kit can be claimed now: no raid under way, none claimed already, and no
-- weapon packed. Returns the reason when it cannot ("in_raid", "claimed", "has_weapon").
function Stash.canClaimCampKit(p: Profile): (boolean, string?)
	if p.raid then
		return false, "in_raid"
	elseif p.campKit then
		return false, "claimed"
	elseif not packedHasNoWeapon(p) then
		return false, "has_weapon"
	end
	return true, nil
end

function Stash.claimCampKit(p: Profile): (boolean, string?)
	local ok, why = Stash.canClaimCampKit(p)
	if ok then
		p.campKit = true
	end
	return ok, why
end

function Stash.isCampGear(g: any): boolean
	return type(g) == "table" and g.camp == true
end

-- Camp Kit units may sit in the stash, never in the vault (D107). `id` is a gear uid or a
-- catalog id: a kit weapon (its uid) is refused; stash counts hold no kit units (they are
-- in `campStash`), so a catalog id is allowed when the stash has it.
function Stash.mayVault(p: Profile, id: string): boolean
	if Stash.isUid(id) then
		local g = Stash.findGear(p.gear, id)
		return g ~= nil and not Stash.isCampGear(g)
	end
	return (p.stash[id] or 0) > 0
end

-- Splits carried counts into the normal ones and the kit units among them (up to `camp`).
function Stash.splitCamp(counts: Counts, camp: Counts?): (Counts, Counts)
	local normal: Counts = table.clone(counts)
	local kit: Counts = {}
	if camp then
		for id, n in camp do
			local have = normal[id] or 0
			local k = math.min(have, n)
			if k > 0 then
				kit[id] = k
				local left = have - k
				normal[id] = if left > 0 then left else nil :: any
			end
		end
	end
	return normal, kit
end

local function withoutCampGear(list: { Gear }): { Gear }
	local out = {}
	for _, g in list do
		if g.camp ~= true then
			table.insert(out, g)
		end
	end
	return out
end

local function bankCamp(p: Profile, kit: Counts, cap: number)
	local n = Stash.withoutWeapons(kit)
	if next(n) ~= nil then
		local into = p.campStash or {}
		Stash.add(into, n, cap)
		p.campStash = into
	end
end

function Stash.beginRaid(p: Profile, mapId: string, raidId: string, now: number): boolean
	Stash.normalizeGear(p)
	if not Stash.has(p.stash, p.loadout) then
		return false
	end
	for _, uid in p.loadoutGear do
		if not Stash.findGear(p.gear, uid) then
			return false
		end
	end
	Stash.remove(p.stash, p.loadout)
	local gear: { Gear } = {}
	for _, uid in p.loadoutGear do
		local g, i = Stash.findGear(p.gear, uid)
		if g and i then
			table.remove(p.gear, i)
			table.insert(gear, g)
		end
	end
	local items: Counts = table.clone(p.loadout)
	-- OT-501: a claimed Camp Kit joins the raid (only while nothing packed is a weapon)
	local camp: Counts? = nil
	if p.campKit then
		p.campKit = nil
		if packedHasNoWeapon(p) then
			local kit: Counts = {}
			camp = kit
			for id, n in Stash.CampKitContents do
				if Stash.isWeapon(id) then
					for _ = 1, n do
						local g = Stash.newGear(p, id)
						g.camp = true
						table.insert(gear, g)
					end
				else
					items[id] = (items[id] or 0) + n
				end
				kit[id] = n
			end
		end
	end
	Stash.add(items, Stash.gearCounts(gear), math.huge)
	p.raid = {
		id = raidId,
		mapId = mapId,
		items = items,
		gear = gear,
		mirror = true,
		startedAt = now,
		checkpointAt = now,
		camp = camp,
	}
	p.stats.raids += 1
	return true
end

-- After a raid ends, packed uids must point at gear in the stash (a weapon lost in the
-- raid is unpacked).
local function prunePacked(p: Profile)
	local kept = {}
	for _, uid in p.loadoutGear do
		if Stash.findGear(p.gear, uid) and not table.find(kept, uid) then
			table.insert(kept, uid)
		end
	end
	p.loadoutGear = kept
end

-- The raid's gear that is still carried: matched to the weapon counts while mirrored.
local function carriedGear(p: Profile, raid: Raid, carried: Counts): { Gear }
	if raid.mirror then
		return Stash.settleGear(p, raid.gear, carried)
	end
	return raid.gear
end

-- Undo beginRaid when a teleport fails: counts and gear go back (the packed uids with them).
function Stash.cancelRaid(p: Profile, cap: number)
	local raid = p.raid
	if raid then
		-- OT-501: the kit's items are not the player's; the claim goes back instead
		local back = Stash.splitCamp(if raid.mirror then Stash.withoutWeapons(raid.items) else raid.items, raid.camp)
		Stash.add(p.stash, back, cap)
		addGear(p, withoutCampGear(raid.gear))
		if raid.camp then
			p.campKit = true
		end
		p.raid = nil
		p.stats.raids = math.max(0, p.stats.raids - 1)
		Stash.normalizeGear(p)
	end
end

-- Extraction: everything carried goes to the stash; XP equals the carried value.
-- `gear` is the list of instances carried out, once the raid backpack tracks instances
-- (OT-069 / OT-070); without it the raid's gear is matched to the weapon counts in
-- `carried` (pre-instance raids), so a weapon broken or dropped in the raid stays lost.
function Stash.extract(
	p: Profile,
	carried: Counts,
	value: number,
	mapId: string,
	now: number,
	cap: number,
	gear: { Gear }?
)
	local raid = p.raid
	local out: { Gear }
	if gear then
		out = Stash.cloneGearList(gear)
	elseif raid then
		out = carriedGear(p, raid, carried)
	else
		out = Stash.settleGear(p, {}, carried)
	end
	-- OT-501: kit units carried out go to the camp stash, never the stash
	local normal, kit = Stash.splitCamp(Stash.withoutWeapons(carried), raid and raid.camp)
	Stash.add(p.stash, normal, cap)
	bankCamp(p, kit, cap)
	addGear(p, out)
	prunePacked(p)
	p.xp += value
	p.stats.extracts += 1
	p.raid = nil
	p.lastRaid = { mapId = mapId, result = "extracted", value = value, at = now }
end

-- Mid-raid checkpoint (map server): record what the raider carries right now. Saved with
-- the profile, so a crash or shutdown can return it (see Stash.recover). `gear` as in
-- extract; without it the raid's gear is matched to the weapon counts (a weapon picked up
-- as a count gets its instance here, so a recover returns the same uid).
function Stash.checkpoint(p: Profile, carried: Counts, now: number, gear: { Gear }?)
	local raid = p.raid
	if raid then
		raid.gear = if gear then Stash.cloneGearList(gear) else carriedGear(p, raid, carried)
		raid.items = table.clone(carried)
		raid.checkpointAt = now
	end
end

-- Banks knockout rewards (OT-059): coins to the profile, CP to the named faction's standing
-- (spendable and lifetime, the same as Faction.addCp). CP without a valid faction id is
-- dropped. Pure; callers clear the raid's pending fields (extract) or the raid itself (recover).
-- OT-510: the CP pays through the weekly FP allowance (knockdown FP counts toward the cap);
-- the coins are paid in full. Returns the CP actually paid.
function Stash.bankPending(p: Profile, coins: number?, cp: number?, factionId: string?, now: number?): number
	local c = int(coins, 0, 1e9, 0)
	local points = int(cp, 0, 1e9, 0)
	if c > 0 then
		p.coins += c
	end
	if
		points > 0
		and type(factionId) == "string"
		and #factionId <= 32
		and string.match(factionId, "^[a-z][a-z0-9_]*$")
	then
		if WeeklyCap then
			local pay, counts = WeeklyCap.pay(p.fpWeek, factionId, points, now or os.time())
			p.fpWeek = counts
			points = pay.paid
		end
		if points > 0 then
			local s = p.factions[factionId]
			if not s then
				s = { cp = 0, cpTotal = 0, quests = {} }
				p.factions[factionId] = s
			end
			s.cp += points
			s.cpTotal += points
		end
		return points
	end
	return 0
end

-- An unfinished raid that did not end in death (server crash, shutdown, failed teleport):
-- the checkpointed items and gear (the loadout if no checkpoint happened yet) go back to
-- the stash, and the checkpointed pending knockout coins/CP are banked with them.
-- Idempotent: it clears the raid, and the stash and raid live in the same record, so the
-- same raid can never be returned (or banked) twice (D18). No XP and no extract stat.
-- Returns the number of items returned (each gear instance counts as one).
function Stash.recover(p: Profile, now: number, cap: number, reason: string?): number
	local raid = p.raid
	if not raid then
		return 0
	end
	local gear = carriedGear(p, raid, raid.items)
	local all = if raid.mirror then Stash.withoutWeapons(raid.items) else raid.items
	local counts, kit = Stash.splitCamp(all, raid.camp) -- OT-501: kit units to the camp stash
	local n = #gear
	for _, c in all do
		n += c
	end
	Stash.add(p.stash, counts, cap)
	bankCamp(p, kit, cap)
	addGear(p, gear)
	-- D18: the checkpointed knockout rewards are banked here, once (the raid is cleared below)
	Stash.bankPending(p, raid.pendingCoins, raid.pendingCp, raid.pendingFaction, now)
	p.raid = nil
	prunePacked(p)
	p.lastRaid = { mapId = raid.mapId, result = reason or "recovered", value = 0, at = now }
	Stash.normalizeGear(p)
	return n
end

-- Death, timeout or disconnect: carried items are lost.
function Stash.lose(p: Profile, mapId: string, result: string, now: number)
	p.raid = nil
	prunePacked(p)
	p.stats.deaths += 1
	p.lastRaid = { mapId = mapId, result = result, value = 0, at = now }
end

return Stash
