-- Tests: OT-212 profile v10 lastDrop
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local ItemDb = _ExtractTestCtx.ItemDb
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local loadModule = _ExtractTestCtx.loadModule
	local stashDeps = _ExtractTestCtx.stashDeps
	local test = _ExtractTestCtx.test

	-- OT-212: profile v10 `lastDrop` (LastDrop rules, Stash migration, openingPick)
	local function ot212Tests()
		local LastDrop = loadModule(SHARED .. "LastDrop.luau")
		local deps212 = table.clone(stashDeps)
		deps212.LastDrop = LastDrop
		local Stash212 = loadModule(SHARED .. "Stash.luau", {
			script = {
				Parent = {
					Config = "Config",
					ItemDb = "ItemDb",
					Weapons = "Weapons",
					WeaponAffix = "WeaponAffix",
					LastDrop = "LastDrop",
				},
			},
			require = function(name: string): any
				return deps212[name] or error("Stash requires an unknown module " .. tostring(name))
			end,
		})
		local function v7Record(): any
			local p = Stash212.defaultProfile(Config)
			p.version = 7
			p.lastDrop = nil
			p.coins = 4321
			p.stash = { battery = 5, bandage = 3 }
			p.quests.lines = { sheriff = { step = 2, doneSteps = {}, claimed = false } }
			local g = Stash212.newGear(p, "ritual_dagger", 1)
			table.insert(p.gear, g)
			return p
		end

		test(
			"OT-212 Stash: a v7 record migrates to v10 with an empty lastDrop and keeps coins, stash, quests and gear",
			function()
				eq(Stash212.Version, 10, "version 10 (v8 and v9 are reserved)")
				local old = v7Record()
				local uid = old.gear[1].uid
				local p = Stash212.sanitize(old, ItemDb, Config)
				eq(p.version, 10, "migrated to v10")
				check(type(p.lastDrop) == "table" and next(p.lastDrop) == nil, "lastDrop is {}")
				eq(p.coins, 4321, "coins kept")
				eq(p.stash.battery, 5, "stash kept")
				eq(p.quests.lines.sheriff and p.quests.lines.sheriff.step, 2, "quests kept")
				check(Stash212.findGear(p.gear, uid) ~= nil, "gear kept")
				eq(Stash212.defaultProfile(Config).version, 10, "a new profile is v10")
				check(next(Stash212.defaultProfile(Config).lastDrop) == nil, "a new profile has an empty lastDrop")
			end
		)

		test("OT-212 Stash: base and progress blocks survive sanitize; a newer version is never lowered", function()
			local old = v7Record()
			old.base = { level = 3, rooms = { "workbench" } }
			old.progress = { skills = { scav = 2 } }
			old.version = 12
			local p = Stash212.sanitize(old, ItemDb, Config)
			eq(p.base and p.base.level, 3, "base kept")
			eq(p.progress and p.progress.skills.scav, 2, "progress kept")
			eq(p.version, 12, "a v12 record stays v12")
			local q = Stash212.sanitize({ base = "junk", progress = 5 }, ItemDb, Config)
			check(q.base == nil and q.progress == nil, "non-table base / progress are not invented")
			eq(q.version, 10, "a record without a version becomes v10")
		end)

		test("OT-212 LastDrop: hostile blocks are clamped; a valid entry round-trips through Stash", function()
			eq(next(LastDrop.clean(nil)), nil, "nil -> {}")
			eq(next(LastDrop.clean("dust_creek")), nil, "a string -> {}")
			local long = string.rep("a", 33)
			local block = LastDrop.clean({
				dust_creek = { region = "dust_creek", rift = "south_track", extra = "x" },
				slasher_town = { region = 5, rift = "elm_bus_stop" },
				forest_cabin = { region = "forest_cabin", rift = long },
				[long] = { region = "a", rift = "b" },
				Bad = { region = "a" },
				[3] = { region = "a" },
				no_rift = { region = "no_rift" },
				hostile = { region = "x", rift = { "y" } },
			})
			eq(block.dust_creek.rift, "south_track", "a valid entry is kept")
			eq(block.dust_creek.extra, nil, "extra keys dropped")
			check(block.slasher_town == nil and block.forest_cabin == nil, "wrong types and long ids dropped")
			check(block.Bad == nil and block[long] == nil and block.hostile == nil, "bad keys dropped")
			eq(block.no_rift.region, "no_rift", "a map without rifts keeps its region")
			local many = {}
			for i = 1, 20 do
				many[string.format("map_%02d", i)] = { region = "r", rift = "s" }
			end
			local clamped = LastDrop.clean(many)
			local n = 0
			for _ in clamped do
				n += 1
			end
			eq(n, 16, "20 maps clamp to 16")
			check(clamped.map_01 ~= nil and clamped.map_16 ~= nil and clamped.map_17 == nil, "kept stable by id")
			local rec = v7Record()
			rec.lastDrop = { dust_creek = { region = "dust_creek", rift = "south_track" } }
			local p = Stash212.sanitize(rec, ItemDb, Config)
			local again = Stash212.sanitize(p, ItemDb, Config)
			eq(again.lastDrop.dust_creek.region, "dust_creek", "region round-trips")
			eq(again.lastDrop.dust_creek.rift, "south_track", "rift round-trips")
			local hostile = v7Record()
			hostile.lastDrop = many
			local h = Stash212.sanitize(hostile, ItemDb, Config)
			n = 0
			for _ in h.lastDrop do
				n += 1
			end
			eq(n, 16, "sanitize clamps 20 maps to 16")
		end)

		test("OT-212 LastDrop: set validates ids and evicts stably past 16 maps; get copies", function()
			local block = LastDrop.empty()
			check(LastDrop.set(block, "dust_creek", "dust_creek", "south_track"), "set ok")
			check(not LastDrop.set(block, "Dust", "dust_creek", "south_track"), "a bad map id is refused")
			check(not LastDrop.set(block, "dust_creek", "dust_creek", "South Track"), "a bad rift id is refused")
			eq(block.dust_creek.rift, "south_track", "a refused set changes nothing")
			for i = 1, 16 do
				LastDrop.set(block, string.format("map_%02d", i), "r", "s")
			end
			local n = 0
			for _ in block do
				n += 1
			end
			eq(n, 16, "never more than 16")
			check(block.map_16 ~= nil, "the newest map is kept")
			check(block.dust_creek ~= nil, "eviction is by id (the last sorted id goes), not by age")
			local got = LastDrop.get(block, "map_16")
			check(got ~= nil and got.region == "r", "get returns the entry")
			if got then
				got.region = "changed"
			end
			eq(block.map_16.region, "r", "get returns a copy")
			eq(LastDrop.get(block, "nowhere"), nil, "an unknown map is nil")
		end)

		test("OT-212 LastDrop.openingPick: last when still valid, default otherwise (fail closed)", function()
			local regions = {
				{
					id = "dust_creek",
					unlock = { kind = "open" },
					rifts = { { id = "west_ridge" }, { id = "south_track", default = true } },
				},
				{ id = "mesa", unlock = { kind = "date", utc = "2027-01-15" }, rifts = { { id = "mesa_top" } } },
				{
					id = "quarry",
					unlock = { kind = "community", metric = "extracts", target = 100 },
					rifts = { { id = "pit" } },
				},
				{ id = "old_town", unlock = { kind = "open" }, rifts = { { id = "b_gate" }, { id = "a_gate" } } },
			}
			local today = "2026-12-07"
			local function pick(last: any, now: string?): string
				local r, rift, source = LastDrop.openingPick(last, regions, now or today)
				return `{r}/{rift}/{source}`
			end
			eq(pick({ region = "dust_creek", rift = "west_ridge" }), "dust_creek/west_ridge/last", "a still-valid pick")
			eq(pick({ region = "old_town", rift = "b_gate" }), "old_town/b_gate/last", "another open region")
			eq(pick(nil), "dust_creek/south_track/default", "empty: the default rift of the first region")
			eq(pick({ region = "mesa", rift = "mesa_top" }), "dust_creek/south_track/default", "a date-locked region")
			eq(pick({ region = "mesa", rift = "mesa_top" }, "2027-01-15"), "mesa/mesa_top/last", "open on its date")
			eq(pick({ region = "quarry", rift = "pit" }), "dust_creek/south_track/default", "a community lock")
			eq(pick({ region = "dust_creek", rift = "removed" }), "dust_creek/south_track/default", "a removed rift")
			eq(
				pick({ region = "dust_creek", rift = "mesa_top" }),
				"dust_creek/south_track/default",
				"another region's rift"
			)
			eq(pick({ region = "nowhere", rift = "x" }), "dust_creek/south_track/default", "an unknown region")
			eq(pick({ region = "Dust Creek", rift = "x" }), "dust_creek/south_track/default", "a typo")
			eq(pick({ region = "dust_creek" }), "dust_creek/south_track/default", "no rift where the region has rifts")
			local _, firstById = LastDrop.openingPick(nil, { regions[4] }, today)
			eq(firstById, "a_gate", "no default flag: the first rift by id")
			local bare, none, src = LastDrop.openingPick(
				{ region = "forest_cabin" },
				{ { id = "forest_cabin" } },
				today
			)
			eq(`{bare}/{none}/{src}`, "forest_cabin/nil/last", "a map without rifts")
		end)
	end
	ot212Tests()
end
