-- Tests: OT-192 the server's enemy level roll (EnemyLevelService), its logs and ex_level
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local MapList = _ExtractTestCtx.MapList
	local SHARED = _ExtractTestCtx.SHARED
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	local function ot192Tests()
		local printed: { string } = {}
		local function tree(): (any, any, any, any)
			local mods: { [string]: any } = { Config = Config, MapList = MapList }
			local env = table.clone(buildEnv)
			env.script = {
				Parent = {
					Config = "Config",
					LevelBands = "LevelBands",
					ManifestSchema = "ManifestSchema",
					MapList = "MapList",
					EnemyLevel = "EnemyLevel",
				},
			}
			env.require = function(name: string): any
				return mods[name] or error("unexpected require " .. tostring(name))
			end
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
			env.print = function(line: string)
				table.insert(printed, line)
			end
			mods.LevelBands = loadModule(SHARED .. "LevelBands.luau", env)
			mods.ManifestSchema = loadModule(SHARED .. "ManifestSchema.luau", env)
			mods.EnemyLevel = loadModule(SHARED .. "EnemyLevel.luau", env)
			local service = loadModule(GAME .. "/shared/src/server/EnemyLevelService.luau", env)
			return service, mods.EnemyLevel, mods.LevelBands, mods.ManifestSchema
		end
		local Service, EnemyLevel, LevelBands = tree()
		local Events = loadModule(SHARED .. "AnalyticsEvents.luau")

		-- a two-region fixture: a tier-1 west region and a tier-2 east neighbour
		local fixture = {
			id = "slasher_town",
			name = "Fixture",
			size = { x = 1024, z = 512 },
			regions = {
				{
					id = "west",
					name = "West",
					origin = { -256, 0, 0 },
					size = { 512, 512 },
					unlock = { kind = "open" },
					neighbors = { "east" },
					tier = 1,
				},
				{
					id = "east",
					name = "East",
					origin = { 256, 0, 0 },
					size = { 512, 512 },
					unlock = { kind = "open" },
					neighbors = { "west" },
					tier = 2,
				},
			},
		}

		test("OT-192 the same raid inputs give the same levels, and they match EnemyLevel.roll", function()
			for _, avg in { 1, 4.5, 30 } :: { number } do
				local a = Service.forRaid("raid-abc", "west", fixture, avg)
				local b = Service.forRaid("raid-abc", "west", fixture, avg)
				for _, kind in { "killer", "mob" } do
					for i = 1, 30 do
						local lv = a.levelFor(kind, i)
						eq(lv, b.levelFor(kind, i), `{kind} {i} reproducible`)
						eq(
							lv,
							(EnemyLevel.roll("raid-abc:west", a.band, avg, kind, i)),
							`{kind} {i} is the OT-190 roll`
						)
					end
				end
				eq(a.raidRoll.killer, b.raidRoll.killer, "the killer raid roll repeats")
				eq(a.raidRoll.mob, b.raidRoll.mob, "the mob raid roll repeats")
			end
			-- other raids feel different (some raid id gives another sequence)
			local first = Service.forRaid("raid-0", "west", fixture, 4.5)
			local differs = false
			for n = 1, 20 do
				local other = Service.forRaid(`raid-{n}`, "west", fixture, 4.5)
				for i = 1, 6 do
					differs = differs or other.levelFor("mob", i) ~= first.levelFor("mob", i)
				end
			end
			check(differs, "different raids roll different levels")
			-- a running raid hands out levels in spawn order, reproducibly
			local function run(): { number }
				local raid = Service.start("raid-xyz", fixture, 6)
				local out = {}
				for i = 1, 8 do
					table.insert(out, Service.levelAt(raid, if i % 3 == 0 then "killer" else "mob", "gremlin", -100, i))
				end
				Service.stop()
				return out
			end
			eq(table.concat(run(), ","), table.concat(run(), ","), "a replay of the same raid gives the same levels")
		end)

		test("OT-192 levels stay inside the band for any party average", function()
			for tier = 1, 6 do
				local band = LevelBands.bandFor(tier)
				local map = table.clone(fixture)
				map.regions = { table.clone(fixture.regions[1]) }
				map.regions[1].tier = tier
				for _, avg in { 1, 2, 4.5, 8, 15, 30, 50, 0 / 0 } :: { number } do
					for r = 1, 25 do
						local roller = Service.forRaid(`raid-{tier}-{r}`, "west", map, avg)
						eq(roller.band.min, band.min, `tier {tier} band`)
						for i = 1, 12 do
							for _, kind in { "killer", "mob" } do
								local lv = roller.levelFor(kind, i)
								check(lv >= band.min and lv <= band.max, `tier {tier} avg {avg}: {lv} in band`)
								check(lv % 1 == 0, "whole levels")
							end
						end
					end
				end
			end
			check(Service.forRaid("r", "west", fixture, nil).nudge == 0, "no squad: no nudge")
		end)

		test("OT-192 party average at deploy: a solo level-1 player gets nudge -1", function()
			eq(Service.partyAvgAtDeploy({ 1 }), 1, "solo level 1")
			eq(Service.partyAvgAtDeploy({ 3, 4, 8 }), 5, "the mean of the squad")
			eq(Service.partyAvgAtDeploy({}), nil, "nobody loaded")
			eq(Service.partyAvgAtDeploy({ 2, "x", 0 / 0, -1, 4 } :: { any }), 3, "bad entries are skipped")
			eq(Service.forRaid("r1", "west", fixture, Service.partyAvgAtDeploy({ 1 })).nudge, -1, "solo level 1: -1")
			eq(Service.forRaid("r1", "west", fixture, 4).nudge, 0, "a mid-band squad: 0")
			eq(Service.forRaid("r1", "west", fixture, 8).nudge, 1, "a squad at the top: +1")
			eq(Service.forRaid("r1", "west", fixture, 50).nudge, 1, "never more than +1")
			-- a level-50 friend cannot push a starter region past its band
			local roller = Service.forRaid("r2", "west", fixture, Service.partyAvgAtDeploy({ 1, 50 }))
			for i = 1, 40 do
				check(roller.levelFor("killer", i) <= 8, "starter killers stay at 8 or below")
			end
		end)

		test("OT-192 a spawn takes the band of the region it is in", function()
			eq(Service.regionAt(fixture, -300, 10), "west", "west footprint")
			eq(Service.regionAt(fixture, 300, -10), "east", "east footprint")
			eq(Service.regionAt(fixture, 5000, 0), "west", "outside every footprint: the default region")
			local raid = Service.start("raid-cross", fixture, 4)
			for i = 1, 20 do
				local west = Service.levelAt(raid, "mob", "gremlin", -300, i)
				local east = Service.levelAt(raid, "mob", "gremlin", 300, i)
				check(west >= 1 and west <= 8, `west mob {i}: {west} in 1 to 8`)
				check(east >= 7 and east <= 16, `east mob {i}: {east} in 7 to 16`)
			end
			-- spawn order is counted per region, so the east roll is the east region's own roll
			eq(raid.counts["east:mob"], 20, "20 east mobs")
			eq(
				Service.levelAt(raid, "killer", "trapper", 300, 0),
				Service.forRaid("raid-cross", "east", fixture, 4).levelFor("killer", 1),
				"the first east killer is draw 1 of the east roll"
			)
			Service.stop()
			-- a map without a regions block uses its one band
			local single = { id = "dust_creek", name = "Dust Creek", size = { x = 512, z = 512 } }
			eq(Service.regionAt(single, 10, 10), "dust_creek", "the map's own region")
			local lv = Service.forRaid("r", "dust_creek", single, 4).levelFor("mob", 1)
			check(lv >= 1 and lv <= 8, "the default tier-1 band")
		end)

		test("OT-192 analytics: enemy_level carries every section-3 field; spawns logged, mobs 1 in 10", function()
			table.clear(printed)
			local logs: { { any } } = {}
			local raid = Service.start("raid-log", fixture, 1, function(name, fields)
				table.insert(logs, { name, fields })
			end)
			eq(#logs, 1, "one enemy_level for the entry region at start")
			eq(logs[1][1], "enemy_level", "the raid event")
			local f = logs[1][2]
			-- docs/enemy_levels.md section 3: raidId, mapId, regionId, band, partyAvg, nudge,
			-- raidRollKiller, raidRollMob (as indices and numbers; never free text)
			for _, key in
				{
					"raid",
					"map",
					"region",
					"bandMin",
					"bandMax",
					"partyAvg10",
					"nudge",
					"raidRollKiller",
					"raidRollMob",
				}
			do
				check(f[key] ~= nil, "enemy_level has " .. key)
			end
			eq(f.raid, EnemyLevel.hash("raid-log"), "the raid id's seed hash")
			eq(f.map, "slasher_town", "map")
			eq(f.region, 1, "the entry region's place")
			eq(f.bandMin, 1, "band min")
			eq(f.bandMax, 8, "band max")
			eq(f.partyAvg10, 10, "party average x 10")
			eq(f.nudge, -1, "solo level 1 nudge")
			check(Events.validate("enemy_level", f) ~= nil, "the catalogue accepts it")
			check(#printed == 1 and string.find(printed[1], "raid raid-log", 1, true) ~= nil, "a server log line")
			for i = 1, 25 do
				Service.levelAt(raid, "mob", "gremlin", -300, i)
			end
			Service.levelAt(raid, "killer", "masked_slasher", -300, 0)
			Service.levelAt(raid, "killer", "trapper", 300, 0) -- crossing east: a second enemy_level
			local spawnLogs, raidLogs, mobs = 0, 0, 0
			for _, entry in logs do
				local name, fields = entry[1], entry[2]
				check(Events.validate(name, fields) ~= nil, name .. " is valid")
				if name == "enemy_spawn_level" then
					spawnLogs += 1
					if fields.kind == "mob" then
						mobs += 1
					end
				else
					raidLogs += 1
				end
			end
			eq(mobs, 3, "25 mobs: the 1st, 11th and 21st are logged")
			eq(spawnLogs, 5, "and both killers")
			eq(raidLogs, 2, "one enemy_level per region reached")
			eq(logs[#logs - 1][2].region, 2, "the east region's place")
			eq(logs[#logs - 1][2].bandMin, 7, "the east band")
			Service.stop()
			eq(Service.levelForSpawn("mob", "gremlin", { X = 0, Z = 0 }), nil, "no raid: no level")
		end)

		test("OT-192 wiring: server-only roll, ex_level on killers and mobs, partyAvg at deploy", function()
			local server = GAME .. "/shared/src/server/"
			local raid = fs.readFile(server .. "RaidManager.luau")
			check(string.find(raid, "Stash.level(profile.xp)", 1, true) ~= nil, "player levels from the profile")
			check(string.find(raid, "EnemyLevelService.partyAvgAtDeploy(levels)", 1, true) ~= nil, "partyAvg")
			check(string.find(raid, "EnemyLevelService.start(", 1, true) ~= nil, "the service starts")
			local startAt = string.find(raid, "EnemyLevelService.start(", 1, true) or 0
			local raidAt = string.find(raid, 'phase = "raid"', 1, true) or 0
			check(startAt > 0 and startAt < raidAt, "it starts as the raid begins (at deploy)")
			check(string.find(raid, "killer.rollLevel()", 1, true) ~= nil, "pre-placed killers are levelled")
			for _, file in { "KillerAI.luau", "MobRuntime.luau" } do
				local src = fs.readFile(server .. file)
				check(string.find(src, 'SetAttribute("ex_level"', 1, true) ~= nil, file .. " sets ex_level")
				check(string.find(src, "levelForSpawn(", 1, true) ~= nil, file .. " asks the service")
			end
			local svc = fs.readFile(server .. "EnemyLevelService.luau")
			for _, word in { "Remotes", "Net.", "RemoteEvent", "OnServerEvent" } do
				check(string.find(svc, word, 1, true) == nil, "the service takes nothing from a client: " .. word)
			end
			-- no client code computes a level
			local clientDir = GAME .. "/shared/src/client/"
			for _, name in fs.readDir(clientDir) do
				if string.sub(name, -5) == ".luau" then
					local src = fs.readFile(clientDir .. name)
					check(string.find(src, "EnemyLevel", 1, true) == nil, name .. " does not roll levels")
				end
			end
		end)
	end
	ot192Tests()
end
