--!strict
-- The server's enemy level roll for one raid (OT-192; docs/enemy_levels.md section 3). The
-- formula is shared/EnemyLevel.roll (OT-190); this module owns the per-raid state:
--   * partyAvg, taken once at deploy (RaidManager: the squad members loaded when the raid
--     begins), from their player levels;
--   * the region of each spawn: the region whose footprint holds the spawn point, else the
--     map's default region (a map without a regions block has one band);
--   * the spawn order, counted per region and kind, so the same raid inputs always give the
--     same levels (seed "<raidId>:<regionId>:<kind>").
-- It also writes the logs: one server log line and one `enemy_level` event per raid and
-- region, and `enemy_spawn_level` for every killer and every tenth mob. Server only: the
-- client reads nothing but the `ex_level` attribute KillerAI and MobRuntime set.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local EnemyLevel = require(Shared:WaitForChild("EnemyLevel"))
local LevelBands = require(Shared:WaitForChild("LevelBands"))
local ManifestSchema = require(Shared:WaitForChild("ManifestSchema"))

local EnemyLevelService = {}

export type Kind = EnemyLevel.Kind
export type Logger = (name: string, fields: { [string]: number | string }) -> ()
export type Roller = {
	raidId: string,
	regionId: string,
	regionIndex: number,
	band: LevelBands.Band,
	partyAvg: number?,
	nudge: number,
	raidRoll: { killer: number, mob: number },
	levelFor: (kind: Kind, spawnIndex: number) -> number,
}
export type Raid = {
	raidId: string,
	manifest: any,
	partyAvg: number?,
	rollers: { [string]: Roller },
	counts: { [string]: number }, -- "<regionId>:<kind>" -> spawns so far
	log: Logger?,
	escalation: number, -- OT-287: levels added to every spawn while the Rift escalates
}

local MobSampleEvery = 10 -- enemy_spawn_level: every killer, one mob in ten (the 1st, 11th, ...)
EnemyLevelService.MobSampleEvery = MobSampleEvery

local current: Raid? = nil

-- The mean player level of the squad at deploy, or nil for nobody (an empty server). Bad
-- entries are skipped; levels are whole numbers from 1.
function EnemyLevelService.partyAvgAtDeploy(levels: { any }): number?
	local sum, n = 0, 0
	for _, level in levels do
		if type(level) == "number" and level == level and level >= 1 and level < math.huge then
			sum += math.floor(level)
			n += 1
		end
	end
	return if n > 0 then sum / n else nil
end

local function regionsOf(manifest: any): { any }
	return ManifestSchema.regions(manifest)
end

-- The id of the region whose footprint (origin, size) holds the point (x, z); else the map's
-- default region. Footprints never overlap in a valid manifest; the first match wins.
function EnemyLevelService.regionAt(manifest: any, x: number, z: number): string
	for _, r in regionsOf(manifest) do
		local o, s = r.origin, r.size
		if type(o) == "table" and type(s) == "table" then
			if math.abs(x - o[1]) <= s[1] / 2 and math.abs(z - o[3]) <= s[2] / 2 then
				return r.id
			end
		end
	end
	return ManifestSchema.resolveRegion(manifest, nil)
end

local function regionOf(manifest: any, regionId: string): (any, number)
	local list = regionsOf(manifest)
	for i, r in list do
		if r.id == regionId then
			return r, i
		end
	end
	return list[1], 1
end

-- The level roller of one raid in one region. `levelFor(kind, spawnIndex)` is the level of the
-- spawnIndex-th enemy of that kind (1, 2, ... in spawn order) and is pure: the same raid id,
-- region and party average always give the same levels.
function EnemyLevelService.forRaid(raidId: string, regionId: string, manifest: any, partyAvg: number?): Roller
	local region, index = regionOf(manifest, regionId)
	local band = LevelBands.regionBand(region) or (LevelBands.bandFor(1) :: LevelBands.Band)
	local seed = `{raidId}:{region.id}`
	local _, killerInfo = EnemyLevel.roll(seed, band, partyAvg, "killer", 1)
	local _, mobInfo = EnemyLevel.roll(seed, band, partyAvg, "mob", 1)
	return {
		raidId = raidId,
		regionId = region.id,
		regionIndex = index,
		band = band,
		partyAvg = partyAvg,
		nudge = killerInfo.nudge,
		raidRoll = { killer = killerInfo.raidRoll, mob = mobInfo.raidRoll },
		levelFor = function(kind: Kind, spawnIndex: number): number
			return (EnemyLevel.roll(seed, band, partyAvg, kind, spawnIndex))
		end,
	}
end

-- The enemy_level event of a roller (AnalyticsEvents: only small numbers leave the server; the
-- raid id goes as its 32-bit seed hash, matching the server log line).
function EnemyLevelService.raidFields(roller: Roller, mapId: string): { [string]: number | string }
	local avg = roller.partyAvg
	return {
		raid = EnemyLevel.hash(roller.raidId),
		map = mapId,
		region = math.clamp(roller.regionIndex, 1, 8),
		bandMin = roller.band.min,
		bandMax = roller.band.max,
		partyAvg10 = if avg then math.clamp(EnemyLevel.round(avg * 10), 0, 990) else 0,
		nudge = roller.nudge,
		raidRollKiller = roller.raidRoll.killer,
		raidRollMob = roller.raidRoll.mob,
	}
end

-- Starts the raid's level state (RaidManager, when the raid begins). `log` receives the
-- analytics events (RaidManager sends them through Analytics.log).
function EnemyLevelService.start(raidId: string, manifest: any, partyAvg: number?, log: Logger?): Raid
	local raid: Raid = {
		raidId = raidId,
		manifest = manifest,
		partyAvg = partyAvg,
		rollers = {},
		counts = {},
		log = log,
		escalation = 0,
	}
	current = raid
	-- the entry region is logged now; a neighbour is logged the first time an enemy spawns there
	EnemyLevelService.roller(raid, ManifestSchema.resolveRegion(manifest, nil))
	return raid
end

function EnemyLevelService.stop()
	current = nil
end

-- OT-287 (Rift Escalation): the levels added to every enemy that spawns from now on
-- (RiftEscalation.levelBonus of the raid's tier; RaidManager sets it as each tier starts). The
-- level's scale is the enemy's health and damage (EnemyLevel); speed, windup and recovery never
-- change. Enemies already in the raid keep their level. Whole levels from 0; no-op without a raid.
function EnemyLevelService.setEscalation(levels: number)
	local raid = current
	if raid and type(levels) == "number" and levels == levels then
		raid.escalation = math.clamp(math.floor(levels), 0, 100)
	end
end

function EnemyLevelService.current(): Raid?
	return current
end

-- The raid's roller for a region (made, logged and printed once).
function EnemyLevelService.roller(raid: Raid, regionId: string): Roller
	local found = raid.rollers[regionId]
	if found then
		return found
	end
	local roller = EnemyLevelService.forRaid(raid.raidId, regionId, raid.manifest, raid.partyAvg)
	raid.rollers[roller.regionId] = roller
	raid.rollers[regionId] = roller
	local avg = if roller.partyAvg then string.format("%.2f", roller.partyAvg) else "none"
	print(
		`[EnemyLevel] raid {raid.raidId} map {raid.manifest.id} region {roller.regionId}`
			.. ` band {roller.band.min}-{roller.band.max} partyAvg {avg} nudge {roller.nudge}`
			.. ` raidRoll killer {roller.raidRoll.killer} mob {roller.raidRoll.mob}`
	)
	if raid.log then
		raid.log("enemy_level", EnemyLevelService.raidFields(roller, raid.manifest.id))
	end
	return roller
end

-- The level of the next enemy of `kind` (id `enemyId`) spawning at (x, z), in spawn order.
-- Logs enemy_spawn_level for every killer and one mob in MobSampleEvery.
function EnemyLevelService.levelAt(raid: Raid, kind: Kind, enemyId: string, x: number, z: number): number
	local roller = EnemyLevelService.roller(raid, EnemyLevelService.regionAt(raid.manifest, x, z))
	local key = `{roller.regionId}:{kind}`
	local index = (raid.counts[key] or 0) + 1
	raid.counts[key] = index
	-- the region's roll, plus the Rift Escalation levels (OT-287) past the band's max if need be
	local level = roller.levelFor(kind, index) + (raid.escalation or 0)
	if raid.log and (kind == "killer" or (index - 1) % MobSampleEvery == 0) then
		raid.log("enemy_spawn_level", {
			raid = EnemyLevel.hash(raid.raidId),
			map = raid.manifest.id,
			kind = kind,
			enemy = enemyId,
			level = level,
		})
	end
	return level
end

-- For KillerAI and MobRuntime: the level of a spawn in the running raid, or nil when no raid
-- has begun (a killer placed before deploy is levelled when the raid begins).
function EnemyLevelService.levelForSpawn(kind: Kind, enemyId: string, position: Vector3): number?
	local raid = current
	if not raid then
		return nil
	end
	return EnemyLevelService.levelAt(raid, kind, enemyId, position.X, position.Z)
end

return EnemyLevelService
