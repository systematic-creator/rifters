-- Tests: OT-266, time-stage gameplay starter pack (Shared/TimeStageRules.luau; the MobDirector,
-- Containers and RaidManager hooks). Loaded by games/extract/tests/run.luau. Do not run this
-- file directly.
return function(_ExtractTestCtx)
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local LightingPresets = _ExtractTestCtx.LightingPresets
	local LootTables = _ExtractTestCtx.LootTables
	local SHARED = _ExtractTestCtx.SHARED
	local Sounds = _ExtractTestCtx.Sounds
	local Weapons = _ExtractTestCtx.Weapons
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	local function ot266Tests()
		local DayCycle = loadModule(SHARED .. "DayCycle.luau", {
			script = { Parent = { LightingPresets = "LightingPresets" } },
			require = function(name: string): any
				return if name == "LightingPresets" then LightingPresets else error("unexpected require " .. name)
			end,
		})
		local R = loadModule(SHARED .. "TimeStageRules.luau", {
			script = { Parent = { DayCycle = "DayCycle" } },
			require = function(name: string): any
				return if name == "DayCycle" then DayCycle else error("unexpected require " .. name)
			end,
		})
		local ContainerTypes = loadModule(SHARED .. "ContainerTypes.luau")
		local MobSchema = loadModule(SHARED .. "MobSchema.luau")
		local mobs: { any } = {}
		for _, file in fs.readDir(SHARED .. "Mobs") do
			if string.sub(file, -6) == ".luau" and file ~= "init.luau" then
				table.insert(mobs, loadModule(SHARED .. "Mobs/" .. file))
			end
		end
		table.sort(mobs, function(a, b)
			return a.id < b.id
		end)

		test("OT-266 stage resolution: the four names, unknown or missing, and the horror cycle", function()
			for _, stage in { "dawn", "day", "dusk", "night" } do
				eq(R.stageOf(stage, "western", 12), stage, "picked stage " .. stage)
				eq(R.stageOf(stage, nil, nil), stage, "no genre " .. stage)
			end
			eq(R.stageOf(nil, "western", 12), nil, "missing")
			eq(R.stageOf("noon", "western", 12), nil, "unknown")
			eq(R.stageOf(42, nil, nil), nil, "not a string")
			-- horror has a cycle: the phase at the clock wins over the starting pick
			eq(R.stageOf("night", "horror", 12), "day", "horror noon is day")
			eq(R.stageOf("day", "horror", 0.5), "night", "horror midnight is night")
			eq(R.stageOf("day", "horror", 18.5), "dusk", "horror dusk")
			eq(R.stageOf("day", "horror", 5.5), "dawn", "horror dawn")
		end)

		test("OT-266 day is the identity; dusk and night stay inside the caps", function()
			for _, stage in { "day", "dawn" } do
				local m = R.mobMods(stage)
				eq(m.aggro, 1, stage .. " aggro")
				eq(m.ambushTrigger, 1, stage .. " trigger")
				eq(m.ambushRearm, 1, stage .. " rearm")
				for _, mob in mobs do
					check(R.mobData(mob, stage) == mob, `{stage}: {mob.id} unchanged`)
				end
			end
			check(R.mobData(mobs[1], nil) == mobs[1], "no stage: unchanged")
			check(R.mobData(mobs[1], "noon") == mobs[1], "unknown stage: unchanged")
			for stage, m in R.Mobs do
				for key, range in R.Caps do
					local v = (m :: any)[key]
					check(v >= range[1] and v <= range[2], `{stage}.{key} = {v} outside the caps`)
				end
			end
			check(R.Mobs.night.aggro > 1 and R.Mobs.dusk.aggro > 1, "dusk and night notice further")
			check(R.Mobs.night.ambushRearm > 1, "ambushers wait longer at night")
		end)

		test("OT-266 shifted mobs stay valid: aggro capped by the leash, nothing else changes", function()
			for _, stage in { "dusk", "night" } do
				for _, mob in mobs do
					local out = R.mobData(mob, stage)
					local ok, errs = MobSchema.validate(out, ItemDb, Sounds, Weapons, Config, MobSchema.BehaviorTypes)
					check(ok, `{stage} {mob.id}: ` .. table.concat(errs, "; "))
					check(out.senses.aggro >= mob.senses.aggro, "never less aware")
					check(
						out.senses.aggro <= math.max(mob.senses.aggro, mob.senses.leash),
						`{mob.id}: aggro past the leash`
					)
					check(out.senses.aggro <= mob.senses.aggro * R.Caps.aggro[2] + 1e-9, "aggro cap")
					-- the same look (parts per mob), stats (speed), attacks (damage) and loot
					check(out.look == mob.look and out.stats == mob.stats, "look and stats untouched")
					check(out.attacks == mob.attacks and out.loot == mob.loot, "attacks and loot untouched")
					check(mob.senses ~= out.senses, "the registry data is not mutated")
					if mob.behavior.type == "ambusher" then
						local p, q = mob.behavior.params, out.behavior.params
						check(q.triggerRange <= p.triggerRange and q.rearmSeconds >= p.rearmSeconds, mob.id)
						check(q.retreatDistance == p.retreatDistance, "retreat unchanged")
					else
						check(out.behavior == mob.behavior, `{mob.id}: behavior untouched`)
					end
				end
			end
		end)

		test("OT-266 bosses never change with the stage; alive caps unchanged", function()
			for _, stage in R.Stages do
				eq(R.Bosses[stage], 1, "boss factor at " .. stage)
			end
			local killerAi = fs.readFile(GAME .. "/shared/src/server/KillerAI.luau")
			check(not string.find(killerAi, "TimeStageRules", 1, true), "KillerAI untouched")
			eq(Config.Mobs.MaxAlive, 20, "MaxAlive unchanged")
			eq(Config.Mobs.MaxAliveDefault, 14, "MaxAliveDefault unchanged")
		end)

		test("OT-266 bonus cache: only in its window, seeded chance, existing type and table", function()
			local c = R.Cache
			check(ContainerTypes.Types[c.containerType] ~= nil, "an existing container type")
			check(LootTables[c.lootTable] ~= nil, "an existing loot table")
			check(table.find(ContainerTypes.Types[c.containerType].genres, "all") ~= nil, "fits every map")
			for _, stage in { "dawn", "day" } do
				check(not R.inWindow(stage), stage .. " is outside the window")
			end
			check(R.inWindow("dusk") and R.inWindow("night") and not R.inWindow(nil), "window")
			local placed, nightPlaced = 0, 0
			local N = 2000
			for seed = 1, N do
				-- a fixed-time map whose raid starts in the day never gets one
				check(R.planCache(seed, "day", "western", ContainerTypes.Types, LootTables) == nil, "day: none")
				check(R.planCache(seed, "dawn", "western", ContainerTypes.Types, LootTables) == nil, "dawn: none")
				local p = R.planCache(seed, "night", "western", ContainerTypes.Types, LootTables)
				if p then
					nightPlaced += 1
					check(p.spotUnit >= 0 and p.spotUnit < 1, "spot pick in [0, 1)")
					eq(p.containerType, c.containerType, "type")
					eq(p.lootTable, c.lootTable, "table")
				end
				-- horror cycles through dusk and night, so any start is eligible
				if R.planCache(seed, "day", "horror", ContainerTypes.Types, LootTables) then
					placed += 1
				end
				local again = R.planCache(seed, "night", "western", ContainerTypes.Types, LootTables)
				check((again == nil) == (p == nil), "deterministic")
			end
			local rate = nightPlaced / N
			check(math.abs(rate - c.chance) < 0.04, string.format("chance %.3f vs %.2f", rate, c.chance))
			check(math.abs(placed / N - c.chance) < 0.04, "horror chance")
			check(R.planCache(1, "night", "western", {}, LootTables) == nil, "a missing type never places")
		end)

		test("OT-266 hooks: mobs shift at spawn, the cache locks outside its window", function()
			local director = fs.readFile(GAME .. "/shared/src/server/MobDirector.luau")
			check(
				string.find(director, "spawnData = timeRules.mobData(data, ctx.timeStage())", 1, true) ~= nil,
				"spawn"
			)
			check(string.find(director, "data = spawnData,", 1, true) ~= nil, "runtime gets the shifted data")
			check(string.find(director, "brain = MobBrain.new(spawnData, rng),", 1, true) ~= nil, "brain too")
			local containers = fs.readFile(GAME .. "/shared/src/server/Containers.luau")
			local lockAt = string.find(containers, "if not rules or not rules.inWindow(stage) then", 1, true)
			local rollAt = string.find(containers, "LootSpawner.spawnRoll(", 1, true)
			check(lockAt ~= nil and rollAt ~= nil and lockAt < rollAt, "the lock comes before any loot")
			check(string.find(containers, 'SetAttribute("BonusCache", true)', 1, true) ~= nil, "tagged")
			local raid = fs.readFile(GAME .. "/shared/src/server/RaidManager.luau")
			check(string.find(raid, "timeStage = currentStage", 1, true) ~= nil, "stage handed over")
			check(string.find(raid, "bonusCache = bonusCache", 1, true) ~= nil, "cache plan handed over")
		end)
	end
	ot266Tests()
end
