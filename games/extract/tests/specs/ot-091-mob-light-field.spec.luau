-- Tests: OT-091, the mob light field (the Prospector Husk's lantern and the Glimmer's glow;
-- docs/mobs.md sections 3 and 11). Loaded by games/extract/tests/run.luau. Do not run this
-- file directly.
return function(_ExtractTestCtx)
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local MAPS_DIR = _ExtractTestCtx.MAPS_DIR
	local SHARED = _ExtractTestCtx.SHARED
	local Sounds = _ExtractTestCtx.Sounds
	local Weapons = _ExtractTestCtx.Weapons
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local luau = _ExtractTestCtx.luau
	local mapDirs = _ExtractTestCtx.mapDirs
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	print("ot-091 mob light field")

	local MobSchema = loadModule(SHARED .. "MobSchema.luau")
	local Budget = luau.load(fs.readFile(GAME .. "/tools/mob_budget.luau"), { debugName = "mob_budget" })("module")
	local husk = loadModule(SHARED .. "Mobs/prospector_husk.luau")
	local glimmer = loadModule(SHARED .. "Mobs/glimmer.luau")

	-- MobRuntime with a table for Shared: the stock rig path (as the OT-055 budget tests load it).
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

	local function validate(mob: any): (boolean, { string })
		return MobSchema.validate(mob, ItemDb, Sounds, Weapons, Config, MobSchema.BehaviorTypes)
	end

	local function withLight(base: any, light: any, lookChanges: { [string]: any }?): any
		local mob = table.clone(base)
		mob.look = table.clone(base.look)
		mob.look.light = light
		for k, v in lookChanges or {} do
			mob.look[k] = v
		end
		return mob
	end

	local function errorsMention(errs: { string }, text: string): boolean
		for _, e in errs do
			if string.find(e, text, 1, true) then
				return true
			end
		end
		return false
	end

	test("ot-091: config caps and the Husk and Glimmer data validate", function()
		eq(Config.Mobs.MaxLightRange, 16, "MaxLightRange")
		eq(Config.Mobs.MaxLightBrightness, 1.5, "MaxLightBrightness")
		eq(Config.Mobs.MaxLitMobs, 6, "MaxLitMobs")
		for _, mob in { husk, glimmer } do
			local ok, errs = validate(mob)
			check(ok, mob.id .. " validates: " .. table.concat(errs, "; "))
			check(type(mob.look.light) == "table", mob.id .. " has a light")
		end
		eq(MobSchema.lightHolder(husk.look), "lantern", "the Husk's light hangs on its lantern")
		eq(MobSchema.lightHolder(glimmer.look), "Core", "the Glimmer glows from its Core")
		check(glimmer.look.light.brightness <= 0.6 and glimmer.look.light.range <= 8, "the Glimmer glow is faint")
		-- no other mob has a light
		for _, file in fs.readDir(SHARED .. "Mobs/") do
			if string.sub(file, -5) == ".luau" then
				local mob = loadModule(SHARED .. "Mobs/" .. file)
				if mob.id ~= "prospector_husk" and mob.id ~= "glimmer" then
					eq(mob.look.light, nil, mob.id .. " has no light")
				end
			end
		end
	end)

	test("ot-091: the schema rejects every bad light", function()
		local warm = { 255, 186, 104 }
		local cases = {
			{ "too bright", withLight(husk, { color = warm, brightness = 1.6 }), "look.light.brightness" },
			{ "too far", withLight(husk, { color = warm, range = 17 }), "look.light.range" },
			{ "no colour", withLight(husk, { brightness = 1 }), "look.light.color" },
			{ "not RGB", withLight(husk, { color = { 255, 186 } }), "look.light.color" },
			{ "extra key", withLight(husk, { color = warm, shadows = true }), "unknown key" },
			{ "a SpotLight", withLight(husk, { color = warm, kind = "spot" }), "look.light.kind" },
			{ "not a table", withLight(husk, true), "look.light" },
			{
				"no part to hold it",
				withLight(husk, { color = warm }, { extras = { "pickaxe" } }),
				"no lantern or Core",
			},
			{ "a bright orb", withLight(glimmer, { color = warm, brightness = 0.8 }), "look.light.brightness" },
			{ "a wide orb", withLight(glimmer, { color = warm, range = 9 }), "look.light.range" },
		}
		for _, case in cases do
			local ok, errs = validate(case[2])
			check(not ok, case[1] .. " is rejected")
			check(errorsMention(errs, case[3]), `{case[1]}: error names {case[3]} ({table.concat(errs, "; ")})`)
		end
		local ok = validate(withLight(husk, { color = warm, brightness = 1.5, range = 16, kind = "point" }))
		check(ok, "the caps themselves are allowed")
	end)

	test("ot-091: buildRig adds one shadowless PointLight, off, and no part", function()
		local Runtime = loadMobRuntime()
		for _, case in { { husk, "lantern" }, { glimmer, "Core" } } do
			local data, holder = case[1], case[2]
			local model = Runtime.buildRig(data)
			local plain = table.clone(data)
			plain.look = table.clone(data.look)
			plain.look.light = nil
			local base = Runtime.buildRig(plain)
			local rig, baseRig = Budget.rigStats(model), Budget.rigStats(base)
			eq(rig.lights, 1, data.id .. " exactly one light")
			eq(rig.parts, baseRig.parts, data.id .. " the light adds no part")
			check(rig.parts <= Config.Mobs.MaxPartsPerMob, data.id .. " within 18 parts")
			local light = model:FindFirstChild("MobLight", true)
			check(light ~= nil and light:IsA("PointLight"), data.id .. " a PointLight, never a SpotLight")
			if light then
				eq(light.Parent.Name, holder, data.id .. " on its " .. holder)
				eq(light.Enabled, false, data.id .. " off until syncLights")
				eq(light.Shadows, false, data.id .. " no shadows")
				check(math.abs(light.Brightness - data.look.light.brightness) < 1e-6, data.id .. " brightness")
				check(math.abs(light.Range - data.look.light.range) < 1e-6, data.id .. " range")
			end
			eq(Budget.rigStats(base).lights, 0, data.id .. " no light without look.light")
			model:Destroy()
			base:Destroy()
		end
	end)

	test("ot-091: syncLights lights the 6 nearest live, awake mobs within 60 studs", function()
		local Runtime = loadMobRuntime()
		local V = roblox.Vector3
		local mobs = {}
		local function mob(uid: number, x: number): any
			local model = Runtime.buildRig(husk)
			model.PrimaryPart.Position = V.new(x, 0, 0)
			local m = { uid = uid, model = model, root = model.PrimaryPart, dormant = false, dead = false }
			m.isAlive = function()
				return not m.dead
			end
			table.insert(mobs, m)
			return m
		end
		local function lightOf(m: any): any
			return m.model:FindFirstChild("MobLight", true)
		end
		-- ten mobs 5..50 studs from the player, listed farthest first; one 61 studs away
		for i = 10, 1, -1 do
			mob(i, i * 5)
		end
		local far = mob(99, 61)
		local player = { V.new(0, 0, 0) }
		Runtime.syncLights(mobs, player)
		local lit = 0
		for _, m in mobs do
			if lightOf(m).Enabled then
				lit += 1
				check(m.uid <= 6, `mob {m.uid} lit: only the 6 nearest`)
			end
		end
		eq(lit, 6, "exactly 6 lit")
		eq(lightOf(far).Enabled, false, "61 studs away stays unlit")
		-- a dead and a dormant mob go dark; the next nearest take their place
		mobs[10].dead = true -- uid 1, the nearest
		mobs[9].dormant = true -- uid 2
		Runtime.syncLights(mobs, player)
		eq(lightOf(mobs[10]).Enabled, false, "a dead mob's light is off")
		eq(lightOf(mobs[9]).Enabled, false, "a dormant mob's light is off")
		check(lightOf(mobs[4]).Enabled and lightOf(mobs[3]).Enabled, "uids 7 and 8 now lit")
		check(not lightOf(mobs[2]).Enabled and not lightOf(mobs[1]).Enabled, "uids 9 and 10 still dark")
		-- ties go to the lowest uid
		local tieA, tieB = mob(200, 1), mob(201, 1)
		for _, m in mobs do
			m.dead = m ~= tieA and m ~= tieB and m.uid ~= 99
		end
		Runtime.syncLights(mobs, player)
		check(lightOf(tieA).Enabled and lightOf(tieB).Enabled, "both tied mobs lit while under the cap")
		-- no player in range: everything off
		Runtime.syncLights(mobs, { V.new(5000, 0, 0) })
		for _, m in mobs do
			eq(lightOf(m).Enabled, false, `mob {m.uid} off with no player near`)
		end
		-- the cap is a strict raid-wide limit, ties by uid
		local row = {}
		for i = 1, 8 do
			local m = mob(300 + i, 10)
			table.insert(row, m)
		end
		Runtime.syncLights(row, player)
		for i, m in row do
			eq(lightOf(m).Enabled, i <= 6, `tie row: uid {m.uid} lit only if among the 6 lowest`)
		end
		local src = fs.readFile(GAME .. "/shared/src/server/MobDirector.luau")
		check(
			string.find(src, "MobRuntime.syncLights(nil, positions)", 1, true) ~= nil,
			"the director calls syncLights once per tick"
		)
	end)

	test("ot-091: mob_budget passes every map and fails a map that could light 7", function()
		local Runtime = loadMobRuntime()
		local byId = {}
		for _, file in fs.readDir(SHARED .. "Mobs/") do
			if string.sub(file, -5) == ".luau" then
				local data = loadModule(SHARED .. "Mobs/" .. file)
				local model = Runtime.buildRig(data)
				local rig = Budget.rigStats(model)
				byId[data.id] = {
					id = data.id,
					parts = rig.parts,
					lights = rig.lights,
					unions = rig.unions,
					sounds = 0,
					soundSlots = {},
					packMax = if data.pack then data.pack.max else nil,
				}
				model:Destroy()
			end
		end
		eq(byId.prospector_husk.lights, 1, "the Husk counts one light")
		eq(byId.glimmer.lights, 1, "the Glimmer counts one light")
		local lit: { [string]: number } = {}
		for _, mapId in mapDirs do
			local manifest = loadModule(MAPS_DIR .. "/" .. mapId .. "/src/map/Manifest.luau")
			local worst = Budget.worstCase(mapId, manifest, byId, Config)
			if worst then
				local problems = Budget.checkMap(worst)
				check(#problems == 0, mapId .. ": " .. table.concat(problems, "; "))
				check(worst.totalLights <= Budget.MaxMobLights, mapId .. " lights at cap within 6")
				lit[mapId] = worst.totalLights
			end
		end
		eq(lit.forest_cabin, 6, "Forest Cabin (cap 8, Glimmers): 6 lit at most")
		eq(lit.dust_creek, 6, "Dust Creek (cap 14, Husks): 6 lit at most")
		eq(Budget.MaxLightsPerMob, 1, "one light per mob")
		eq(Budget.MaxMobLights, 6, "six mob lights raid-wide")
		-- a fixture that could light 7 at once fails
		local fixture = { mobs = { cap = 14, raidTotalCap = 30, spawns = { { mob = "prospector_husk" } } } }
		local loose = { Mobs = { PathBudgetPerSecond = 3, MaxLitMobs = 7 } }
		local worst = Budget.worstCase("fixture", fixture, byId, loose)
		local problems = Budget.checkMap(worst)
		local named = false
		for _, p in problems do
			named = named or string.find(p, "7 mob lights at cap", 1, true) ~= nil
		end
		check(named, "7 lit mobs fail the budget: " .. table.concat(problems, "; "))
	end)
end
