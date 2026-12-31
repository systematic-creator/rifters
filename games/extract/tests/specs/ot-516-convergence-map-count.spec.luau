--!strict
-- Tests: OT-516 Convergence chapter 1 saved map count (D349, D258, spec 07 section 7.2)
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local Config = _ExtractTestCtx.Config
	local Evolution = _ExtractTestCtx.Evolution
	local EvolutionConfig = _ExtractTestCtx.EvolutionConfig
	local ItemDb = _ExtractTestCtx.ItemDb
	local MapList = _ExtractTestCtx.MapList
	local Stash = _ExtractTestCtx.Stash
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local seeded = _ExtractTestCtx.seeded
	local test = _ExtractTestCtx.test

	print("ot-516 convergence chapter 1 saved map count")

	local function configWith(maps: { any }): any
		local config = table.clone(EvolutionConfig)
		config.MapList = maps
		return config
	end

	local function extract(profile: any, mapId: string, config: any)
		Evolution.recordRaid(profile, { result = "extracted", mapId = mapId, driveOffs = 0 }, config)
	end

	test("OT-516 the registered map count is saved when chapter 1 starts", function()
		local p = Stash.defaultProfile(EvolutionConfig)
		check(Evolution.start(p, true, 10, MapList), "chapter 1 starts")
		eq(p.hub.evolution.chapters.three_fronts_required, #MapList, "start count saved")
		local grown = table.clone(MapList)
		table.insert(grown, { id = "later_map" })
		local view = Evolution.view(p, grown, configWith(grown))
		eq(view.three_fronts.total, #MapList, "a later map does not raise the saved total")
		eq(view.three_fronts.required, #MapList, "the view shows the saved required count")
		eq(p.hub.evolution.chapters.three_fronts_required, #MapList, "the saved count is not overwritten")
	end)

	test("OT-516 a map added later counts toward the saved count", function()
		local startMaps = { { id = "map_a" }, { id = "map_b" }, { id = "map_c" } }
		local grownMaps = { { id = "map_a" }, { id = "map_b" }, { id = "map_c" }, { id = "map_d" } }
		local config = configWith(startMaps)
		local p = Stash.defaultProfile(EvolutionConfig)
		check(Evolution.start(p, true, 10, startMaps), "chapter 1 starts")
		eq(p.hub.evolution.chapters.three_fronts_required, 3, "three maps required at the start")
		extract(p, "map_a", config)
		extract(p, "map_b", config)
		local before = Evolution.view(p, grownMaps, configWith(grownMaps))
		eq(before.three_fronts.progress, 2, "two distinct maps before the new map")
		eq(before.three_fronts.done, false, "not done at two of three")
		extract(p, "map_d", configWith(grownMaps))
		local after = Evolution.view(p, grownMaps, configWith(grownMaps))
		eq(after.three_fronts.progress, 3, "the later map counts as the third distinct map")
		eq(after.three_fronts.total, 3, "the total stays at the saved count")
		eq(after.three_fronts.done, true, "done without extracting from every registered map")
	end)

	test("OT-516 extracting from the same map twice counts once", function()
		local config = configWith(MapList)
		local p = Stash.defaultProfile(EvolutionConfig)
		check(Evolution.start(p, true, 10, MapList), "chapter 1 starts")
		extract(p, MapList[1].id, config)
		extract(p, MapList[1].id, config)
		Evolution.recordRaid(p, { result = "died", mapId = MapList[2].id, driveOffs = 0 }, config)
		local view = Evolution.view(p, MapList, config)
		eq(view.three_fronts.progress, 1, "a duplicate extraction counts once and a death counts never")
		eq(view.three_fronts.done, false, "not done from one distinct map")
	end)

	test("OT-516 a completed chapter 1 stays complete when a map is added", function()
		local grown = table.clone(MapList)
		table.insert(grown, { id = "later_map" })
		local p = Stash.defaultProfile(EvolutionConfig)
		check(Evolution.start(p, true, 10, MapList), "chapter 1 starts")
		for _, map in MapList do
			extract(p, map.id, configWith(MapList))
		end
		eq(Evolution.view(p, MapList, configWith(MapList)).three_fronts.done, true, "chapter 1 complete")
		local after = Evolution.view(p, grown, configWith(grown))
		eq(after.three_fronts.done, true, "still complete after a map is added")
		eq(after.three_fronts.total, #MapList, "the saved total does not grow")
		p.hub.evolution.chapters.hold_the_line = 8
		p.hub.evolution.chapters.tribute = true
		local factions = { { id = "horror", status = "open" } }
		local ok = Evolution.complete(p, ItemDb, seeded(7), configWith(grown), factions, 100)
		check(ok, "completion still succeeds with the grown map list")
		eq(p.hub.evolution.state, "done", "the Convergence is done")
		eq(Evolution.view(p, grown, configWith(grown)).three_fronts.done, true, "a done player stays done")
	end)

	test("OT-516 a player already in chapter 1 gets the current count saved", function()
		local p = Stash.defaultProfile(EvolutionConfig)
		p.hub.evolution.state = "active"
		p.hub.evolution.startedAt = 10
		eq(p.hub.evolution.chapters.three_fronts_required, nil, "no saved count before this ships")
		local view = Evolution.view(p, MapList, EvolutionConfig)
		eq(p.hub.evolution.chapters.three_fronts_required, #MapList, "the current count is saved")
		eq(view.three_fronts.total, #MapList, "the view uses the saved current count")
		local grown = table.clone(MapList)
		table.insert(grown, { id = "later_map" })
		eq(
			Evolution.view(p, grown, configWith(grown)).three_fronts.total,
			#MapList,
			"the migrated count is not raised later"
		)
	end)

	test("OT-516 a legacy player who had finished chapter 1 keeps it when a map is added", function()
		local p = Stash.defaultProfile(EvolutionConfig)
		p.hub.evolution.state = "active"
		p.hub.evolution.startedAt = 10
		for _, map in MapList do
			p.hub.evolution.chapters.three_fronts[map.id] = true
		end
		eq(Evolution.view(p, MapList, EvolutionConfig).three_fronts.done, true, "complete at migration")
		local grown = table.clone(MapList)
		table.insert(grown, { id = "later_map" })
		eq(
			Evolution.view(p, grown, configWith(grown)).three_fronts.done,
			true,
			"the completed chapter is never taken away"
		)
	end)

	-- Reloads go through Stash.sanitize with the base Config, as ProfileStore loads
	-- (ProfileStore passes Config, which carries no MapList).
	test("OT-516 the saved count survives a reload", function()
		local p = Stash.defaultProfile(EvolutionConfig)
		check(Evolution.start(p, true, 10, MapList), "chapter 1 starts")
		extract(p, MapList[1].id, configWith(MapList))
		local reloaded = Stash.sanitize(p, ItemDb, Config)
		eq(reloaded.hub.evolution.chapters.three_fronts_required, #MapList, "the saved count is kept on load")
		eq(reloaded.hub.evolution.chapters.three_fronts[MapList[1].id], true, "progress is kept on load")
		local grown = table.clone(MapList)
		table.insert(grown, { id = "later_map" })
		eq(
			Evolution.view(reloaded, grown, configWith(grown)).three_fronts.total,
			#MapList,
			"a later map does not raise the reloaded total"
		)
	end)

	test("OT-516 progress on a newly registered map survives a reload", function()
		local grown = table.clone(MapList)
		table.insert(grown, { id = "later_map" })
		local p = Stash.defaultProfile(EvolutionConfig)
		check(Evolution.start(p, true, 10, MapList), "chapter 1 starts")
		extract(p, "later_map", configWith(grown))
		eq(p.hub.evolution.chapters.three_fronts.later_map, true, "the new map is recorded")
		local reloaded = Stash.sanitize(p, ItemDb, Config)
		eq(reloaded.hub.evolution.chapters.three_fronts.later_map, true, "the new map is kept on load")
		eq(reloaded.hub.evolution.chapters.three_fronts_required, #MapList, "the saved count is kept on load")
		eq(
			Evolution.view(reloaded, grown, configWith(grown)).three_fronts.progress,
			1,
			"the new map still counts after the reload"
		)
	end)

	test("OT-516 an older save without a saved count still loads", function()
		local reloaded = Stash.sanitize({
			version = 4,
			coins = 50,
			hub = {
				evolution = {
					state = "active",
					startedAt = 10,
					chapters = {
						three_fronts = { slasher_town = true, forest_cabin = true, dust_creek = true },
						hold_the_line = 3,
						tribute = false,
					},
				},
			},
		}, ItemDb, Config)
		eq(reloaded.hub.evolution.state, "active", "the older save keeps its state")
		eq(reloaded.hub.evolution.chapters.three_fronts_required, nil, "the older save has no saved count")
		eq(reloaded.hub.evolution.chapters.three_fronts.slasher_town, true, "the older progress is kept")
		eq(reloaded.hub.evolution.chapters.three_fronts.forest_cabin, true, "the legacy map progress is kept")
		eq(reloaded.hub.evolution.chapters.hold_the_line, 3, "the older chapter progress is kept")
		eq(
			Evolution.view(reloaded, MapList, EvolutionConfig).three_fronts.done,
			true,
			"the older save keeps its finished chapter 1"
		)
		local hostile = Stash.sanitize({
			hub = {
				evolution = {
					state = "active",
					chapters = { three_fronts = {}, three_fronts_required = 0, hold_the_line = 0, tribute = false },
				},
			},
		}, ItemDb, Config)
		eq(hostile.hub.evolution.chapters.three_fronts_required, nil, "a saved count below one is dropped")
	end)
end
