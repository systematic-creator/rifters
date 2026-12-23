--!strict
-- Mob mobile budget report (OT-055). Run from the repo root:
--   lune run games/extract/tools/mob_budget.luau
-- For every map with a `mobs` block, builds its worst case against Lune's Instance API
-- (every registry mob once, packs at full size) and prints: parts per mob, total mob
-- parts at the alive cap, alive cap, raid total cap, lights, sounds per mob, path
-- budget, steering rays per tick. Exits non-zero if a budget in docs/mobs.md
-- section 11 is exceeded. If no map has a `mobs` block yet, it reports that and
-- exits zero; the per-mob measurements and the server-time benchmark still run.
--
-- The tests load this file as a module: `luau.load(src)("module")` returns `Budget`
-- without printing anything.

local Budget = {}

-- Budgets from docs/mobs.md section 11. Keep this table and the doc in sync; the
-- tests in games/extract/tests/run.luau pin the same numbers.
Budget.MaxPartsPerMob = 18
Budget.MaxAlive = 14
Budget.MaxAliveForestCabin = 8
Budget.MaxLightsPerMob = 1
Budget.MaxMobLights = 6
Budget.MaxSoundsAtOnce = 12
Budget.PathBudgetPerSecond = 3
Budget.MaxSteeringRaysPerTickPerMob = 2
Budget.MaxTickMs = 1
Budget.BenchmarkTicks = 200
Budget.BenchmarkMobs = 14
Budget.BenchmarkPlayers = 4

export type RigStats = { parts: number, lights: number, unions: number }
export type MobStats = {
	id: string,
	parts: number,
	lights: number,
	unions: number,
	sounds: number,
	soundSlots: { string },
	packMax: number?,
}
export type MapWorstCase = {
	map: string,
	cap: number,
	raidTotalCap: number,
	pool: { string },
	missing: { string },
	heaviestMob: string,
	partsPerMob: number,
	totalParts: number,
	lightsPerMob: number,
	totalLights: number,
	soundsPerMob: number,
	largestPack: number,
	pathBudget: number,
	steeringRaysPerTick: number,
}

-- Count the real rig: BaseParts, lights and unions in the model buildRig returns.
function Budget.rigStats(model: any): RigStats
	local parts, lights, unions = 0, 0, 0
	for _, inst in model:GetDescendants() do
		if inst:IsA("BasePart") then
			parts += 1
		elseif inst:IsA("PointLight") or inst:IsA("SpotLight") or inst:IsA("SurfaceLight") then
			lights += 1
		elseif inst:IsA("UnionOperation") then
			unions += 1
		end
	end
	return { parts = parts, lights = lights, unions = unions }
end

-- The parts buildRig assembles from a mob's look data, before its 18-part cap:
-- 1 root + shape parts (biped/crawler/quadruped 6, orb 2) + 2 eyes + 1 per extra.
-- Used to catch a mob whose design is silently truncated by the cap.
function Budget.designParts(mob: any): number
	local shape = if mob.look.shape == "orb" then 2 else 6
	local eyes = if mob.look.eyes then 2 else 0
	local extras = if mob.look.extras then #mob.look.extras else 0
	return 1 + shape + eyes + extras
end

function Budget.soundsForMob(mob: any): (number, { string })
	local slots: { string } = {}
	if type(mob.sounds) == "table" then
		for slot in mob.sounds do
			table.insert(slots, slot)
		end
	end
	table.sort(slots)
	return #slots, slots
end

-- Worst case for one map: every alive slot holds the heaviest mob in the map's
-- spawn pool, and the largest pack spawns at full size. Returns nil when the
-- manifest has no mobs block.
function Budget.worstCase(mapId: string, manifest: any, mobsById: { [string]: MobStats }, config: any): MapWorstCase?
	local block = manifest.mobs
	if block == nil then
		return nil
	end
	local pool: { string } = {}
	local missing: { string } = {}
	local heaviest = ""
	local partsPerMob, lightsPerMob, soundsPerMob, largestPack = 0, 0, 0, 1
	for _, row in block.spawns do
		local stats = mobsById[row.mob]
		if stats then
			table.insert(pool, row.mob)
			if stats.parts > partsPerMob then
				partsPerMob = stats.parts
				heaviest = row.mob
			end
			lightsPerMob = math.max(lightsPerMob, stats.lights)
			soundsPerMob = math.max(soundsPerMob, stats.sounds)
			-- A pack spawn counts its whole size against the alive cap.
			if stats.packMax and stats.packMax > largestPack then
				largestPack = stats.packMax
			end
		else
			table.insert(missing, row.mob)
		end
	end
	local cap = block.cap
	return {
		map = mapId,
		cap = cap,
		raidTotalCap = block.raidTotalCap,
		pool = pool,
		missing = missing,
		heaviestMob = heaviest,
		partsPerMob = partsPerMob,
		totalParts = cap * partsPerMob,
		lightsPerMob = lightsPerMob,
		-- OT-091: MobRuntime.syncLights lights at most Config.Mobs.MaxLitMobs mobs at once, so a
		-- map with lit mobs reports min(cap, MaxLitMobs) lights at the alive cap.
		totalLights = math.min(cap, config.Mobs.MaxLitMobs or cap) * lightsPerMob,
		soundsPerMob = soundsPerMob,
		largestPack = largestPack,
		pathBudget = config.Mobs.PathBudgetPerSecond,
		steeringRaysPerTick = cap * Budget.MaxSteeringRaysPerTickPerMob,
	}
end

-- Check one worst case against the section 11 budgets. Returns the problems found.
function Budget.checkMap(worst: MapWorstCase): { string }
	local problems: { string } = {}
	local function fail(cond: boolean, msg: string)
		if not cond then
			table.insert(problems, msg)
		end
	end
	for _, id in worst.missing do
		table.insert(problems, `{worst.map}: spawn pool references unknown mob {id}`)
	end
	local maxAlive = if worst.map == "forest_cabin" then Budget.MaxAliveForestCabin else Budget.MaxAlive
	fail(worst.cap <= maxAlive, `{worst.map}: alive cap {worst.cap} exceeds {maxAlive}`)
	fail(
		worst.partsPerMob <= Budget.MaxPartsPerMob,
		`{worst.map}: {worst.partsPerMob} parts per mob ({worst.heaviestMob}) exceeds {Budget.MaxPartsPerMob}`
	)
	fail(
		worst.lightsPerMob <= Budget.MaxLightsPerMob,
		`{worst.map}: {worst.lightsPerMob} lights per mob exceeds {Budget.MaxLightsPerMob}`
	)
	fail(
		worst.totalLights <= Budget.MaxMobLights,
		`{worst.map}: {worst.totalLights} mob lights at cap exceeds {Budget.MaxMobLights}`
	)
	fail(
		worst.soundsPerMob <= Budget.MaxSoundsAtOnce,
		`{worst.map}: {worst.soundsPerMob} sounds per mob exceeds {Budget.MaxSoundsAtOnce}`
	)
	fail(
		worst.pathBudget <= Budget.PathBudgetPerSecond,
		`{worst.map}: path budget {worst.pathBudget}/s exceeds {Budget.PathBudgetPerSecond}/s`
	)
	return problems
end

-- Pure-decision cost of one director tick: the nearest-player distance loop and
-- one MobBrain.step per mob, for BenchmarkMobs mobs and BenchmarkPlayers players.
-- This is a lower bound on server time: it excludes Instance work, raycasts,
-- Humanoid:MoveTo and replication, which Lune cannot measure. Returns ms/tick.
function Budget.measureTickMs(Brain: any, mob: any, rng: () -> number, Vector3: any, ticks: number?): number
	local totalTicks = ticks or Budget.BenchmarkTicks
	local v = Vector3
	local players = {}
	for i = 1, Budget.BenchmarkPlayers do
		table.insert(players, v.new(20 * i, 0, 10 * i))
	end
	local brains: { any } = {}
	local positions: { any } = {}
	for i = 1, Budget.BenchmarkMobs do
		table.insert(brains, Brain.new(mob, rng))
		table.insert(positions, v.new(-15 + 3 * i, 0, -10 + 2 * i))
	end
	local home = v.zero
	-- Warm up once so first-call allocation does not dominate the measurement.
	for i = 1, Budget.BenchmarkMobs do
		Brain.step(brains[i], {
			now = 0,
			pos = positions[i],
			home = home,
			nearestPlayerDistance = 30,
			wanderRadius = 25,
			visible = {},
			config = { DormantRadius = 120 },
		})
	end
	local started = os.clock()
	for tick = 1, totalTicks do
		local now = tick * 0.2
		for i = 1, Budget.BenchmarkMobs do
			local nearest = math.huge
			for _, other in players do
				nearest = math.min(nearest, (positions[i] - other).Magnitude)
			end
			Brain.step(brains[i], {
				now = now,
				pos = positions[i],
				home = home,
				nearestPlayerDistance = nearest,
				wanderRadius = 25,
				visible = {
					-- In range and lit off: the brain chases and attacks, the dearest path.
					{ id = 1, pos = positions[i] + v.new(10, 0, 0), dist = 10, lit = false },
				},
				config = { DormantRadius = 120 },
			})
		end
	end
	return (os.clock() - started) * 1000 / totalTicks
end

-- OT-194 (docs/enemy_levels.md section 4.2): a mob's levelled data (MobRules.levelled with
-- EnemyLevel.mobScale) at every level from 1 to maxLevel stays inside the caps: health at most
-- 1.6x its base and 144, every hit at most 15 (a base already above it is kept), windups never
-- move and stay at least 0.4, cooldowns at least 1.2 (or their own lower base), speeds and the
-- leash never move, and level 5 is the very same data. Returns the problems and, per mob, the
-- largest health and hit seen.
Budget.LevelMax = 65
function Budget.levelCheck(mob: any, MobRules: any, EnemyLevel: any, maxLevel: number?): ({ string }, number, number)
	local problems: { string } = {}
	local caps = MobRules.LevelCaps
	local function fail(cond: boolean, msg: string)
		if not cond then
			table.insert(problems, `mob {mob.id}: {msg}`)
		end
	end
	fail(rawequal(MobRules.levelled(mob, EnemyLevel.mobScale(5)), mob), "level 5 is not the same data")
	local maxHealth, maxHit = 0, 0
	for level = 1, maxLevel or Budget.LevelMax do
		local lm = MobRules.levelled(mob, EnemyLevel.mobScale(level))
		local h = lm.stats.health
		maxHealth = math.max(maxHealth, h)
		fail(h <= math.max(mob.stats.health * caps.HealthMul, 1), `L{level}: health {h} over 1.6x its base`)
		fail(h <= caps.HealthMax, `L{level}: health {h} over {caps.HealthMax}`)
		for field, v in mob.stats do
			if field ~= "health" then
				fail(lm.stats[field] == v, `L{level}: stats.{field} moved`)
			end
		end
		fail(lm.senses.leash == mob.senses.leash, `L{level}: leash moved`)
		for i, a in mob.attacks do
			local b = lm.attacks[i]
			if type(a.damage) == "number" then
				maxHit = math.max(maxHit, b.damage)
				fail(b.damage <= math.max(caps.Hit, a.damage), `L{level}: {a.id} hits {b.damage}`)
			end
			fail(b.windup == a.windup, `L{level}: {a.id} windup moved`)
			if type(a.windup) == "number" then
				fail(b.windup >= math.min(caps.MinWindup, a.windup), `L{level}: {a.id} windup under the floor`)
			end
			if type(a.cooldown) == "number" then
				fail(
					b.cooldown >= math.min(caps.MinCooldown, a.cooldown) - 1e-9,
					`L{level}: {a.id} cooldown {b.cooldown} under the floor`
				)
			end
		end
	end
	return problems, maxHealth, maxHit
end

if (...) == "module" then
	return Budget
end

-- Script mode -----------------------------------------------------------------------------
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local GAME = "games/extract"
local SHARED = GAME .. "/shared/src/shared/"
local MAPS_DIR = GAME .. "/places/maps"

local function loadModule(path: string, env: { [string]: any }?): any
	local src = fs.readFile(path)
	return luau.load(src, { debugName = path, environment = env })()
end

local Config = loadModule(SHARED .. "Config.luau")
local ItemDb = loadModule(SHARED .. "ItemDb.luau")
local Sounds = loadModule(SHARED .. "Sounds.luau")
local Weapons = loadModule(SHARED .. "Weapons.luau")
local MobSchema = loadModule(SHARED .. "MobSchema.luau")

-- Globals a server module may use under Lune (same set as the tests' buildEnv).
local buildEnv = {
	Instance = roblox.Instance,
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	CFrame = roblox.CFrame,
	Color3 = roblox.Color3,
	BrickColor = roblox.BrickColor,
	UDim = roblox.UDim,
	UDim2 = roblox.UDim2,
	NumberRange = roblox.NumberRange,
	NumberSequence = roblox.NumberSequence,
	ColorSequence = roblox.ColorSequence,
	Enum = roblox.Enum,
	math = math,
	table = table,
	string = string,
	ipairs = ipairs,
	pairs = pairs,
	next = next,
	type = type,
	typeof = typeof,
	tostring = tostring,
	tonumber = tonumber,
	select = select,
	error = error,
	assert = assert,
	print = print,
	warn = print,
	os = os,
	pcall = pcall,
}

-- MobRuntime needs a game tree only to find Config; require returns it directly.
local runtimeEnv = table.clone(buildEnv)
runtimeEnv.game = {
	GetService = function()
		return {
			WaitForChild = function()
				return {
					WaitForChild = function(_, key)
						return key
					end,
				}
			end,
		}
	end,
}
runtimeEnv.require = function()
	return Config
end
local MobRuntime = loadModule(GAME .. "/shared/src/server/MobRuntime.luau", runtimeEnv)
local MobBrain = loadModule(SHARED .. "MobBrain.luau", buildEnv)
-- MobRules and EnemyLevel reach their siblings through script.Parent; hand them over directly.
local levelEnv = table.clone(buildEnv)
levelEnv.require = function(m: any): any
	return m
end
levelEnv.script = { Parent = { Config = Config, Weighted = loadModule(SHARED .. "Weighted.luau", buildEnv) } }
local MobRules = loadModule(SHARED .. "MobRules.luau", levelEnv)
local EnemyLevel = loadModule(SHARED .. "EnemyLevel.luau", levelEnv)
local levelRows: { string } = {}

local problems: { string } = {}
local function fail(msg: string)
	table.insert(problems, msg)
	print("  OVER BUDGET  " .. msg)
end

-- Every registry mob once: validate, then build its real rig and count it.
print("mobs")
local mobsById: { [string]: MobStats } = {}
local mobFiles = fs.readDir(SHARED .. "Mobs")
table.sort(mobFiles)
local validMobs = 0
for _, file in mobFiles do
	if string.sub(file, -5) ~= ".luau" then
		continue
	end
	local mob = loadModule(SHARED .. "Mobs/" .. file)
	local label = if type(mob) == "table" then (mob.id or file) else file
	local valid, errs = MobSchema.validate(mob, ItemDb, Sounds, Weapons, Config, MobSchema.BehaviorTypes)
	if not valid then
		print(`  skip {label}: {table.concat(errs, "; ")}`)
		continue
	end
	validMobs += 1
	local model = MobRuntime.buildRig(mob)
	local rig = Budget.rigStats(model)
	local design = Budget.designParts(mob)
	local sounds, slots = Budget.soundsForMob(mob)
	print(
		`  {mob.id}: {rig.parts} parts (design {design}), {rig.lights} lights, {rig.unions} unions, `
			.. `{sounds} sounds ({table.concat(slots, ", ")})`
	)
	if rig.parts ~= design then
		fail(`mob {mob.id}: rig has {rig.parts} parts but its look declares {design} (truncated by the cap)`)
	end
	if rig.parts > Budget.MaxPartsPerMob then
		fail(`mob {mob.id}: {rig.parts} parts exceeds {Budget.MaxPartsPerMob}`)
	end
	if rig.lights > Budget.MaxLightsPerMob then
		fail(`mob {mob.id}: {rig.lights} lights exceeds {Budget.MaxLightsPerMob} per mob`)
	end
	if rig.unions > 0 then
		fail(`mob {mob.id}: {rig.unions} union(s) in the rig`)
	end
	model:Destroy()
	local levelProblems, maxHealth, maxHit = Budget.levelCheck(mob, MobRules, EnemyLevel)
	for _, problem in levelProblems do
		fail(problem)
	end
	local baseHit = 0
	for _, a in mob.attacks do
		if type(a.damage) == "number" then
			baseHit = math.max(baseHit, a.damage)
		end
	end
	table.insert(
		levelRows,
		`  {mob.id}: health {mob.stats.health} -> at most {maxHealth}, hit {baseHit} -> at most `
			.. `{string.format("%.2f", maxHit)}`
	)
	mobsById[mob.id] = {
		id = mob.id,
		parts = rig.parts,
		lights = rig.lights,
		unions = rig.unions,
		sounds = sounds,
		soundSlots = slots,
		packMax = if mob.pack then mob.pack.max else nil,
	}
end
if validMobs == 0 then
	print("  no registered mobs")
end

-- OT-194: levelled data at levels 1 to 65 (docs/enemy_levels.md section 4.2).
print(`levels (1 to {Budget.LevelMax}; caps: health 1.6x and 144, hit 15, windup 0.4, cooldown 1.2)`)
for _, row in levelRows do
	print(row)
end

-- Every map with a mobs block, worst case: packs at full size, heaviest mob alive.
print("maps")
local mapNames = fs.readDir(MAPS_DIR)
table.sort(mapNames)
local budgetedMaps = 0
for _, mapId in mapNames do
	local manifestPath = `{MAPS_DIR}/{mapId}/src/map/Manifest.luau`
	local ok, manifest = pcall(loadModule, manifestPath)
	if not ok then
		continue
	end
	local worst = Budget.worstCase(mapId, manifest, mobsById, Config)
	if worst == nil then
		print(`  {mapId}: no mobs block`)
		continue
	end
	budgetedMaps += 1
	print(
		`  {worst.map}: cap {worst.cap}, raid total {worst.raidTotalCap}, `
			.. `heaviest {worst.heaviestMob} ({worst.partsPerMob} parts), `
			.. `{worst.totalParts} mob parts at cap, {worst.totalLights} lights at cap, `
			.. `{worst.soundsPerMob} sounds per mob, largest pack {worst.largestPack}, `
			.. `path budget {worst.pathBudget}/s, {worst.steeringRaysPerTick} steering rays/tick`
	)
	for _, problem in Budget.checkMap(worst) do
		fail(problem)
	end
end
if budgetedMaps == 0 then
	print("  no map has a mobs block yet (OT-051/052/053 add them); nothing to budget per map")
end

-- Server time: pure decisions only (see measureTickMs). A lower bound on the real tick.
print("server time")
local dummy = mobsById["training_dummy"]
local benchMob = if dummy then loadModule(SHARED .. "Mobs/training_dummy.luau") else nil
local tickMs = -1
if benchMob then
	local state = 12345
	local function rng()
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
	tickMs = Budget.measureTickMs(MobBrain, benchMob, rng, roblox.Vector3)
	print(
		`  director tick (pure decisions, {Budget.BenchmarkMobs} mobs, {Budget.BenchmarkPlayers} players): `
			.. `{string.format("%.3f", tickMs)} ms/tick (target at most {Budget.MaxTickMs} ms; `
			.. `excludes Instance work, raycasts, Humanoid:MoveTo and replication)`
	)
	if tickMs > Budget.MaxTickMs then
		fail(`director tick {string.format("%.3f", tickMs)} ms exceeds {Budget.MaxTickMs} ms`)
	end
else
	print("  no mob to benchmark with")
end

print("")
if #problems > 0 then
	print(`{#problems} budget(s) exceeded (docs/mobs.md section 11)`)
	process.exit(1)
end
print("within budget (docs/mobs.md section 11)")
process.exit(0)
