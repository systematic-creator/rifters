-- Tests: OT-055 mob mobile budgets
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local MAPS_DIR = _ExtractTestCtx.MAPS_DIR
	local SHARED = _ExtractTestCtx.SHARED
	local Weighted = _ExtractTestCtx.Weighted
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local luau = _ExtractTestCtx.luau
	local mapDirs = _ExtractTestCtx.mapDirs
	local roblox = _ExtractTestCtx.roblox
	local seeded = _ExtractTestCtx.seeded
	local test = _ExtractTestCtx.test

	-- Mob mobile budgets (OT-055, docs/mobs.md section 11) -----------------------------------
	-- The tool is loaded as a module so these tests exercise the same budget code the
	-- tool runs: `luau.load(src)("module")` returns Budget without printing anything.
	local Budget = luau.load(fs.readFile(GAME .. "/tools/mob_budget.luau"), { debugName = "mob_budget" })("module")

	local function loadMobRuntime()
		local env = table.clone(buildEnv)
		env.game = {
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
		env.require = function()
			return Config
		end
		return loadModule(GAME .. "/shared/src/server/MobRuntime.luau", env)
	end

	-- Per-mob rig measurements, keyed by mob id (the same numbers the tool prints).
	local function mobBudgetStats()
		local Runtime = loadMobRuntime()
		local byId: { [string]: any } = {}
		for _, file in fs.readDir(SHARED .. "Mobs/") do
			if string.sub(file, -5) ~= ".luau" then
				continue
			end
			local mob = loadModule(SHARED .. "Mobs/" .. file)
			local model = Runtime.buildRig(mob)
			local rig = Budget.rigStats(model)
			local sounds, slots = Budget.soundsForMob(mob)
			byId[mob.id] = {
				id = mob.id,
				parts = rig.parts,
				lights = rig.lights,
				unions = rig.unions,
				sounds = sounds,
				soundSlots = slots,
				packMax = if mob.pack then mob.pack.max else nil,
			}
			model:Destroy()
		end
		return byId
	end

	-- The fake director harness: a fake MobRuntime.spawn plus the pure dependencies,
	-- like the "mob director" test above. `taskImpl` is the `task` table the director
	-- sees (nil: the director's loop is disabled with the manual hook).
	local function directorHarness(data: any, taskImpl: any)
		local space = roblox.Instance.new("Folder")
		local made = {}
		local function spawn(o: any)
			local model = roblox.Instance.new("Model")
			local rp = roblox.Instance.new("Part")
			rp.Position, rp.Parent = o.position, model
			model.Parent = o.worldFolder
			model:SetAttribute("MobUid", #made + 1)
			local mob: { [string]: any } = {
				uid = #made + 1,
				model = model,
				root = rp,
				home = o.position,
				data = o.data,
				humanoid = { MoveTo = function() end },
				dormant = false,
				staggerUntil = -math.huge,
				dead = false,
			}
			mob.isAlive = function()
				return not mob.dead and model.Parent ~= nil
			end
			mob.despawn = function()
				model.Parent = nil
			end
			table.insert(made, mob)
			return mob
		end
		local pure = table.clone(buildEnv)
		pure.script = { Parent = { Weighted = "Weighted" } }
		pure.require = function()
			return Weighted
		end
		local deps = {
			Config = Config,
			Weighted = Weighted,
			MobRegistry = {
				get = function(id: any)
					return if id == data.id then data else nil
				end,
			},
			MobRules = loadModule(SHARED .. "MobRules.luau", pure),
			MobBrain = loadModule(SHARED .. "MobBrain.luau", buildEnv),
			MobRuntime = { spawn = spawn, stepEffects = function() end },
		}
		local env = table.clone(buildEnv)
		env.game = {
			GetService = function()
				local shared = {
					WaitForChild = function(_, k: string)
						return k
					end,
				}
				return {
					WaitForChild = function()
						return shared
					end,
				}
			end,
		}
		env.require = function(key: any)
			return deps[key]
		end
		env.RaycastParams = {
			new = function()
				return {}
			end,
		}
		env.script = { Parent = { MobRuntime = "MobRuntime" } }
		env.os = os
		if taskImpl ~= nil then
			env.task = taskImpl
		end
		local Director = loadModule(GAME .. "/shared/src/server/MobDirector.luau", env)
		return Director, space, made
	end

	test("mob budget: the tool's budgets match docs/mobs.md section 11", function()
		eq(Budget.MaxPartsPerMob, 18, "parts per mob")
		eq(Budget.MaxAlive, 14, "alive cap")
		eq(Budget.MaxAliveForestCabin, 8, "Forest Cabin alive cap")
		eq(Budget.MaxLightsPerMob, 1, "lights per mob")
		eq(Budget.MaxMobLights, 6, "mob lights at once")
		eq(Budget.MaxSoundsAtOnce, 12, "mob sounds at once")
		eq(Budget.PathBudgetPerSecond, 3, "path budget")
		eq(Budget.MaxSteeringRaysPerTickPerMob, 2, "steering rays per mob per tick")
		eq(Budget.MaxTickMs, 1, "server time per tick")
		eq(Config.Mobs.MaxPartsPerMob, Budget.MaxPartsPerMob, "Config matches the doc")
		eq(Config.Mobs.PathBudgetPerSecond, Budget.PathBudgetPerSecond, "Config path budget")
		eq(Config.Mobs.MaxAliveDefault, Budget.MaxAlive, "Config default alive cap")
	end)

	test("mob budget: every registered mob fits 18 parts, one light, no unions", function()
		local Runtime = loadMobRuntime()
		local maxLights, mobs = 0, 0
		for _, file in fs.readDir(SHARED .. "Mobs/") do
			if string.sub(file, -5) ~= ".luau" then
				continue
			end
			local mob = loadModule(SHARED .. "Mobs/" .. file)
			local model = Runtime.buildRig(mob)
			local rig = Budget.rigStats(model)
			local design = Budget.designParts(mob)
			check(
				rig.parts == design,
				`mob {mob.id}: rig has {rig.parts} parts but its look declares {design} (truncated by the cap)`
			)
			check(rig.parts <= Budget.MaxPartsPerMob, `mob {mob.id}: {rig.parts} parts exceeds {Budget.MaxPartsPerMob}`)
			check(
				rig.lights <= Budget.MaxLightsPerMob,
				`mob {mob.id}: {rig.lights} lights exceeds {Budget.MaxLightsPerMob}`
			)
			check(rig.unions == 0, `mob {mob.id}: {rig.unions} union(s) in the rig`)
			maxLights = math.max(maxLights, rig.lights)
			mobs += 1
			model:Destroy()
		end
		check(mobs >= 1, "expected at least one registered mob")
		-- OT-091: MobRuntime.syncLights lights at most Config.Mobs.MaxLitMobs mobs at once.
		local litAtCap = maxLights * math.min(Budget.MaxAlive, Config.Mobs.MaxLitMobs)
		check(
			litAtCap <= Budget.MaxMobLights,
			`{litAtCap} mob lights at the {Budget.MaxAlive} alive cap exceeds {Budget.MaxMobLights}`
		)
	end)

	test("mob budget: alive caps per map (14, 8 on Forest Cabin)", function()
		local byId = mobBudgetStats()
		local checked = 0
		for _, mapId in mapDirs do
			local manifest = loadModule(MAPS_DIR .. "/" .. mapId .. "/src/map/Manifest.luau")
			local worst = Budget.worstCase(mapId, manifest, byId, Config)
			if worst == nil then
				continue
			end
			checked += 1
			local problems = Budget.checkMap(worst)
			check(#problems == 0, table.concat(problems, "; "))
		end
		if checked == 0 then
			print("  note   no map has a mobs block yet (OT-051/052/053 add them)")
		end
	end)

	test("mob budget: no asset ids, http or unions in mob files or MobRuntime", function()
		local paths = { GAME .. "/shared/src/server/MobRuntime.luau" }
		for _, file in fs.readDir(SHARED .. "Mobs/") do
			if string.sub(file, -5) == ".luau" then
				table.insert(paths, SHARED .. "Mobs/" .. file)
			end
		end
		for _, path in paths do
			local src = string.lower(fs.readFile(path))
			for _, needle in { "rbxassetid", "http", "union" } do
				check(string.find(src, needle, 1, true) == nil, `{path}: contains {needle}`)
			end
		end
	end)

	test("mob budget: the director runs one loop; no per-mob thread or Heartbeat", function()
		local clock, visible = 0, false
		local character = roblox.Instance.new("Model")
		local v = roblox.Vector3
		local root = roblox.Instance.new("Part")
		root.Name, root.Parent = "HumanoidRootPart", character
		root.Position = v.zero
		local hum = roblox.Instance.new("Humanoid")
		hum.Health, hum.Parent = 100, character
		local players = table.create(4, { Character = character })
		local data = loadModule(SHARED .. "Mobs/training_dummy.luau")
		data.id, data.spawn.weight, data.spawn.perMarkerMax = "fixture", 1, 5
		data.spawn.respawn = { 20, 20 }
		data.pack = { min = 14, max = 14, tether = 12 }
		local spawns = 0
		local taskImpl = {
			spawn = function(_fn: () -> ())
				spawns += 1
			end,
			wait = function()
				return true
			end,
		}
		local Director, space = directorHarness(data, taskImpl)
		local marker = roblox.Instance.new("Part")
		marker.Position = v.new(66, 0, 0)
		local context = {
			manifest = {
				mobs = {
					cap = 14,
					raidTotalCap = 14,
					respawnSeconds = { 20, 20 },
					spawns = { { mob = "fixture", weight = 1 } },
				},
			},
			markers = { mobs = { marker } },
			alivePlayers = function()
				return players
			end,
			worldFolder = space,
			isActive = function()
				return true
			end,
		}
		local hooks = {
			now = function()
				return clock
			end,
			random = function()
				return 0.5
			end,
			visible = function()
				return visible
			end,
		}
		-- No manual hook: start() must spawn its loop, exactly once.
		local director = Director.start(context, hooks)
		eq(spawns, 1, "one loop for the whole director")
		director.step()
		eq(director.stats().alive, 14, "pack spawns together at cap")
		director.step()
		eq(director.stats().steps, 14, "one step per mob at cap")
		eq(spawns, 1, "no per-mob thread after spawning 14")
		director.stop()
		eq(#space:GetChildren(), 0, "active pack cleanup")
		for _, path in { GAME .. "/shared/src/server/MobDirector.luau", GAME .. "/shared/src/server/MobRuntime.luau" } do
			local src = fs.readFile(path)
			check(string.find(src, "Heartbeat", 1, true) == nil, path .. ": no Heartbeat")
			check(string.find(src, ":Connect(", 1, true) == nil, path .. ": no connections")
		end
		local directorSrc = fs.readFile(GAME .. "/shared/src/server/MobDirector.luau")
		local _, taskSpawns = string.gsub(directorSrc, "task%.spawn", "")
		eq(taskSpawns, 1, "the single 5 Hz loop is the only task.spawn in the director")
		local runtimeSrc = fs.readFile(GAME .. "/shared/src/server/MobRuntime.luau")
		local _, runtimeSpawns = string.gsub(runtimeSrc, "task%.spawn", "")
		eq(runtimeSpawns, 0, "no task.spawn in the runtime")
		space:Destroy()
		character:Destroy()
		marker:Destroy()
	end)

	test("mob budget: path budget is 3 a second (Config.Mobs)", function()
		eq(Config.Mobs.PathBudgetPerSecond, 3, "path budget")
		eq(Config.Mobs.PathNearRadius, 60, "paths only near the target")
		eq(Budget.PathBudgetPerSecond, Config.Mobs.PathBudgetPerSecond, "tool matches Config")
		-- No pathfinding exists yet: OT-049 adds it in MobSteering, under this budget.
		for _, path in { GAME .. "/shared/src/server/MobDirector.luau", GAME .. "/shared/src/server/MobRuntime.luau" } do
			local src = fs.readFile(path)
			check(string.find(src, "ComputeAsync", 1, true) == nil, path .. ": no pathfinding yet (OT-049)")
			check(
				string.find(src, "PathfindingService", 1, true) == nil,
				path .. ": no PathfindingService yet (OT-049)"
			)
		end
	end)

	test("mob budget: dormancy and despawn radii equal the Config.Mobs values", function()
		local c = Config.Mobs
		eq(c.DormantRadius, 120, "dormant radius")
		eq(c.DespawnRadius, 150, "despawn radius")
		eq(c.DespawnSeconds, 20, "despawn seconds")
		-- Behaviour at the boundary, driven by the director with Config-derived distances.
		local clock, visible = 0, false
		local character = roblox.Instance.new("Model")
		local v = roblox.Vector3
		local root = roblox.Instance.new("Part")
		root.Name, root.Parent = "HumanoidRootPart", character
		root.Position = v.zero
		local hum = roblox.Instance.new("Humanoid")
		hum.Health, hum.Parent = 100, character
		local players = { { Character = character } }
		local data = loadModule(SHARED .. "Mobs/training_dummy.luau")
		data.id, data.spawn.weight, data.spawn.perMarkerMax = "fixture", 1, 5
		data.spawn.respawn = { 20, 20 }
		local Director, space, made = directorHarness(data, nil)
		local marker = roblox.Instance.new("Part")
		marker.Position = v.new(66, 0, 0)
		local context = {
			manifest = {
				mobs = {
					cap = 2,
					raidTotalCap = 2,
					respawnSeconds = { 20, 20 },
					spawns = { { mob = "fixture", weight = 1 } },
				},
			},
			markers = { mobs = { marker } },
			alivePlayers = function()
				return players
			end,
			worldFolder = space,
			isActive = function()
				return true
			end,
		}
		local hooks = {
			manual = true,
			now = function()
				return clock
			end,
			random = function()
				return 0.5
			end,
			visible = function()
				return visible
			end,
		}
		local director = Director.start(context, hooks)
		director.step()
		eq(director.stats().alive, 1, "one mob spawns")
		root.Position = v.new(66 + c.DormantRadius + 1, 0, 0)
		director.step()
		eq(director.stats().steps, 0, "past the dormant radius the mob does no work")
		check(made[1].dormant, "dormant flag")
		-- One stud inside the radius: the exact boundary is Y-sensitive (the rig's root
		-- sits ~1.8 studs above the ground), and the brain test pins the exact 120/121
		-- boundary on the pure distance.
		root.Position = v.new(66 + c.DormantRadius - 1, 0, 0)
		director.step()
		eq(director.stats().steps, 1, "inside the dormant radius the mob steps again")
		root.Position = v.new(66 + c.DespawnRadius + 1, 0, 0)
		director.step()
		eq(director.stats().alive, 1, "despawn timer not reached")
		clock += c.DespawnSeconds
		director.step()
		eq(director.stats().alive, 0, "distant mob despawns after DespawnSeconds")
		director.stop()
		space:Destroy()
		character:Destroy()
		marker:Destroy()
	end)

	test("mob budget: the tool measures a sub-millisecond pure-decision tick", function()
		local mob = loadModule(SHARED .. "Mobs/training_dummy.luau")
		local Brain = loadModule(SHARED .. "MobBrain.luau", buildEnv)
		local ms = Budget.measureTickMs(Brain, mob, seeded(7), roblox.Vector3)
		check(
			type(ms) == "number" and ms >= 0 and ms < Budget.MaxTickMs,
			`pure-decision tick {string.format("%.3f", ms)} ms exceeds {Budget.MaxTickMs} ms`
		)
	end)

	test("Convergence remote accepts only start and tribute", function()
		local source = fs.readFile(SHARED .. "RemoteArgs.luau")
		local args = loadModule(SHARED .. "RemoteArgs.luau")
		eq(args.evolutionAction("start"), "start", "start is allowed")
		eq(args.evolutionAction("tribute"), "tribute", "tribute is allowed")
		for _, value in { "complete", {}, 1 } do
			eq(args.evolutionAction(value), nil, "unexpected action is rejected")
		end
		eq(args.evolutionAction(nil), nil, "nil action is rejected")
		eq(args.evolutionAction(string.rep("x", 65)), nil, "long action is rejected")
		check(string.find(source, "function RemoteArgs.evolutionAction", 1, true) ~= nil, "validator is named")
		local net = fs.readFile(SHARED .. "Net.luau")
		check(string.find(net, '"EvolutionAction"', 1, true) ~= nil, "EvolutionAction exists")
	end)

	test("Convergence hub contracts stay server-owned", function()
		local source = fs.readFile(GAME .. "/shared/src/server/HubEvolution.luau")
		check(string.find(source, 'Remotes.on("EvolutionAction"', 1, true) ~= nil, "action handler")
		check(string.find(source, "RemoteArgs.evolutionAction", 1, true) ~= nil, "action validation")
		check(string.find(source, "ClickablePrompt = true", 1, true) ~= nil, "touch prompt")
		check(string.find(source, "GamepadKeyCode = Enum.KeyCode.ButtonX", 1, true) ~= nil, "gamepad prompt")
		check(string.find(source, "Zones.contains", 1, true) ~= nil, "ring membership uses zone geometry")
		check(string.find(source, 'SetAttribute("Lit", lit[faction.id])', 1, true) ~= nil, "pillars publish Lit")
		check(string.find(source, 'SetAttribute("Evolved", true)', 1, true) ~= nil, "completion ratchets Evolved")
	end)

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.Budget = Budget
end
