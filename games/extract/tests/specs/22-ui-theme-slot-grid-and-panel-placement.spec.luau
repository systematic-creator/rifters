-- Tests: ui theme, slot grid and panel placement
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local Faction = _ExtractTestCtx.Faction
	local GAME = _ExtractTestCtx.GAME
	local InputMode = _ExtractTestCtx.InputMode
	local ItemDb = _ExtractTestCtx.ItemDb
	local MapList = _ExtractTestCtx.MapList
	local SHARED = _ExtractTestCtx.SHARED
	local Stash = _ExtractTestCtx.Stash
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local seeded = _ExtractTestCtx.seeded
	local test = _ExtractTestCtx.test

	print("ui theme, slot grid and panel placement")

	local UiTheme = loadModule(SHARED .. "UiTheme.luau")
	local GridLayout = loadModule(SHARED .. "GridLayout.luau")
	local ItemIcons = loadModule(SHARED .. "ItemIcons.luau")

	test("ui theme: readable text colours, sane type scale, tap targets", function()
		local surface = UiTheme.Palette.Surface
		for _, name in { "Text", "TextDim", "Go", "Info", "Warn", "Danger" } do
			check(UiTheme.contrast(UiTheme.Palette[name], surface) >= 4.5, `{name} on Surface has contrast >= 4.5`)
		end
		for name, range in UiTheme.Type do
			check(range[1] >= 9 and range[2] >= range[1], `type {name} has min <= max and a readable min`)
			check(range[2] <= 40, `type {name} max is not oversized`)
		end
		check(UiTheme.Touch >= 44, "tap targets are at least 44")
		eq(UiTheme.slotSize(812, 375, false), 64, "phone slot")
		eq(UiTheme.slotSize(1280, 720, false), 72, "desktop slot")
		eq(UiTheme.slotSize(1920, 1080, true), 88, "TV slot")
		local mixed = UiTheme.tint({ 0, 0, 0 }, { 200, 100, 50 }, 0.5)
		eq(mixed[1], 100, "tint halves red")
	end)

	test("grid layout: columns, stacks, rarity order, empty slots", function()
		eq(GridLayout.columns(300, 64, 6), 4, "300 px fits 4 slots of 64")
		eq(GridLayout.columns(10, 64, 6), 1, "at least one column")
		eq(GridLayout.rows(9, 4), 3, "9 slots in 4 columns is 3 rows")
		local cells = GridLayout.cells({ scrap_metal = 25, gold_bar = 1 }, ItemDb, 8, 4)
		eq(#cells % 4, 0, "padded to a full row")
		check(#cells >= 8, "padded up to minCells")
		local ids = {}
		for _, c in cells do
			if c.id then
				table.insert(ids, c.id)
			end
		end
		eq(ids[1], "gold_bar", "rarest first")
		local scrap = 0
		for _, c in cells do
			if c.id == "scrap_metal" then
				scrap += c.count
				check(c.count <= ItemDb.get("scrap_metal").stack, "a cell never holds more than a stack")
			end
		end
		eq(scrap, 25, "no scrap lost in the split")
		local junk = GridLayout.cells({ nope = 3, scrap_metal = 0, gold_bar = -1 }, ItemDb, 0)
		eq(#junk, 0, "unknown ids and counts below 1 are skipped")
		local input = { scrap_metal = 3 }
		GridLayout.cells(input, ItemDb, 8)
		eq(input.scrap_metal, 3, "input is not mutated")
		local whole = GridLayout.cells({ scrap_metal = 25 }, ItemDb, 0, nil, false)
		eq(#whole, 1, "split=false keeps one cell with the whole count")
		local r = GridLayout.cellRect(6, 4, 64, 6)
		eq(r.x, 70, "cell 6 is in column 2")
		eq(r.y, 70, "cell 6 is in row 1")
	end)

	test("item icons: ids are valid, initials never empty", function()
		for id, asset in ItemIcons.icons do
			check(ItemDb.get(id) ~= nil, `icon for unknown item {id}`)
			check(
				type(asset) == "number" and asset > 0 and asset % 1 == 0,
				`icon id for {id} is a whole positive number`
			)
		end
		eq(
			ItemIcons.imageFor("scrap_metal"),
			ItemIcons.icons.scrap_metal and `rbxassetid://{ItemIcons.icons.scrap_metal}` or nil,
			"imageFor"
		)
		eq(ItemIcons.initials("Gold Watch"), "GW", "two words")
		eq(ItemIcons.initials("Cloth"), "CL", "one word")
		eq(ItemIcons.initials("123"), "?", "no letters")
	end)

	test("panel rect: the backpack never sits under the touch buttons, jump or move stick", function()
		local names = { "EX_Swing", "EX_Sprint", "EX_Flashlight", "EX_Interact", "EX_Drop", "EX_Bag" }
		for _, size in { { 1024, 437 }, { 812, 339 }, { 1280, 684 }, { 932, 430 }, { 2400, 1080 } } do
			for _, left in { false, true } do
				local w, h = size[1], size[2]
				local rect = InputMode.panelRect(names, w, h, "touch", 1, left)
				check(rect.w >= 160, `{w}x{h}: panel is at least 160 wide`)
				check(rect.x >= 0 and rect.x + rect.w <= w, `{w}x{h}: panel is on screen`)
				check(rect.y >= 0 and rect.y + rect.h <= h, `{w}x{h}: panel fits the height`)
				check(not InputMode.overlaps(rect, InputMode.jumpRect(w, h)), `{w}x{h}: clear of the jump button`)
				for name, b in InputMode.layout(names, w, h, 0, 1, left) do
					check(not InputMode.overlaps(rect, InputMode.rectOf(b)), `{w}x{h}: clear of {name}`)
				end
				if not left then
					check(
						not InputMode.overlaps(rect, InputMode.thumbZone(w, h)),
						`{w}x{h}: clear of the move-stick zone`
					)
				end
			end
		end
		local kb = InputMode.panelRect(names, 1280, 720, "keyboard", 1, false)
		check(kb.x + kb.w <= 1280 and kb.w <= 316, "keyboard panel is narrow and at the right edge")
	end)

	test("client UI source: raw text is constrained (no unbounded TextScaled)", function()
		local ui = fs.readFile(GAME .. "/shared/src/client/Ui.luau")
		check(string.find(ui, "UITextSizeConstraint", 1, true), "Ui adds UITextSizeConstraint to its labels")
		for _, file in { "RaidHud", "HubHud", "Guide", "InventoryGrid" } do
			local src = fs.readFile(`{GAME}/shared/src/client/{file}.luau`)
			check(not string.find(src, "TextScaled = true", 1, true), `{file} does not use raw TextScaled`)
		end
		local raid = fs.readFile(GAME .. "/shared/src/client/RaidHud.luau")
		check(string.find(raid, "InputMode.panelRect", 1, true), "the raid backpack is placed with panelRect")
		check(string.find(raid, "InventoryGrid.new", 1, true), "the raid backpack is a grid")
	end)

	-- Hub stages (OT-038) ------------------------------------------------------------------
	local HubStages = loadModule(SHARED .. "HubStages.luau", {
		script = { Parent = { Faction = "Faction" } },
		require = function(name: string)
			return if name == "Faction" then Faction else error("unexpected require " .. tostring(name))
		end,
		type = type,
		math = math,
		table = table,
	})

	local HubStageSchema = loadModule(SHARED .. "HubStageSchema.luau")
	local FrontierStages = loadModule(SHARED .. "HubStageSpecs/frontier.luau")

	local function cloneTable(value: any): any
		if type(value) ~= "table" then
			return value
		end
		local copy = {}
		for key, child in value do
			copy[key] = cloneTable(child)
		end
		return copy
	end

	test("HubStageSchema accepts the frontier spec and enforces its contract", function()
		local valid, errors = HubStageSchema.validate(FrontierStages)
		check(valid, "frontier spec is valid: " .. table.concat(errors, "; "))
		local outside = cloneTable(FrontierStages)
		outside.groups[1].parts[1].cf.x = 46
		local outsideOk = HubStageSchema.validate(outside)
		check(not outsideOk, "a part outside the island radius is rejected")
		local overBudget = cloneTable(FrontierStages)
		for _ = 1, 22 do
			table.insert(overBudget.groups[1].parts, cloneTable(overBudget.groups[1].parts[1]))
		end
		local budgetOk = HubStageSchema.validate(overBudget)
		check(not budgetOk, "an over-budget stage is rejected")
		local asset = cloneTable(FrontierStages)
		asset.groups[1].parts[1].assetId = 123
		local assetOk = HubStageSchema.validate(asset)
		check(not assetOk, "asset ids are rejected")
		local removal = cloneTable(FrontierStages)
		removal.groups[2].remove = { "does_not_exist" }
		local removalOk = HubStageSchema.validate(removal)
		check(not removalOk, "unknown removals are rejected")
		local missing = cloneTable(FrontierStages)
		missing.groups[5].stage = 4
		local missingOk = HubStageSchema.validate(missing)
		check(not missingOk, "missing stages are rejected")
	end)

	test("OT-039 hub island and visual contracts are wired", function()
		local server = fs.readFile(GAME .. "/places/hub/src/server/HubIslands.luau")
		check(string.find(server, "HubStageSchema.validate", 1, true) ~= nil, "server validates stage specs")
		check(string.find(server, "Dismantle", 1, true) ~= nil, "removed groups are marked for dismantling")
		check(string.find(server, "ModelStreamingMode", 1, true) ~= nil, "beacon pillar is persistent")
		local client = fs.readFile(GAME .. "/places/hub/src/client/HubVisuals.luau")
		check(
			string.find(client, "ChildAdded", 1, true) ~= nil or string.find(client, "DescendantAdded", 1, true) ~= nil,
			"new content is watched"
		)
		check(string.find(client, "MAX_ANIMATING = 60", 1, true) ~= nil, "growth is capped")
		check(
			string.find(client, "distance <= 150", 1, true) ~= nil
				and string.find(client, "distance <= 300", 1, true) ~= nil,
			"LOD bands exist"
		)
		check(string.find(client, "task.wait(1)", 1, true) ~= nil, "LOD is checked once per second")
		check(string.find(client, ":Destroy()", 1, true) == nil, "client visuals never destroy server instances")
	end)

	test("HubStages uses the highest present contribution and preserves tie order", function()
		local faction = {
			id = "horror",
			status = "open",
			tiers = {
				{ cp = 0 },
				{ cp = 100 },
				{ cp = 300 },
				{ cp = 800 },
				{ cp = 2000 },
			},
		}
		local stages = HubStages.compute(faction and { faction } or {}, {
			{ userId = 1, name = "First", factions = { horror = { cpTotal = 300 } } },
			{ userId = 2, name = "Second", factions = { horror = { cpTotal = 800 } } },
		}, 0)
		eq(stages[1].stage, 4, "highest player sets stage")
		eq(stages[1].topUserId, 2, "highest player is named")
		local tied = HubStages.compute({ faction }, {
			{ userId = 3, name = "Earlier", factions = { horror = { cpTotal = 800 } } },
			{ userId = 4, name = "Later", factions = { horror = { cpTotal = 800 } } },
		}, 0)
		eq(tied[1].topUserId, 3, "ties keep earlier player")
	end)

	test("HubStages keeps stubs closed and follows each faction's own thresholds", function()
		local custom = { id = "custom", status = "open", tiers = { { cp = 0 }, { cp = 10 }, { cp = 20 } } }
		local stub = { id = "stub", status = "stub", tiers = { { cp = 0 }, { cp = 1 }, { cp = 2 } } }
		local stages = HubStages.compute({ custom, stub }, {
			{ userId = 5, name = "Builder", factions = { custom = { cpTotal = 20 }, stub = { cpTotal = 99 } } },
		}, 0)
		eq(stages[1].stage, 3, "custom thresholds apply")
		check(stages[2].stage == 1 and not stages[2].open, "stub stays closed at stage one")
		local empty = HubStages.compute({ custom }, {}, 0)
		eq(empty[1].stage, 1, "empty server starts at stage one")
	end)

	test("HubStages settles growth immediately and shrink only after the grace period", function()
		local state = HubStages.settle(nil, 4, 0, 15)
		eq(state.stage, 4, "initial stage")
		state = HubStages.settle(state, 1, 1, 15)
		eq(state.stage, 4, "shrink waits")
		state = HubStages.settle(state, 1, 15, 15)
		eq(state.stage, 4, "delay is not early")
		state = HubStages.settle(state, 1, 16, 15)
		eq(state.stage, 1, "shrink applies after delay")
		state = HubStages.settle(state, 4, 17, 15)
		eq(state.stage, 4, "growth is immediate")
		state = HubStages.settle(state, 1, 18, 15)
		state = HubStages.settle(state, 4, 20, 15)
		eq(state.stage, 4, "recovery cancels pending shrink")
	end)

	test("HubStages evolution readiness requires open factions but ignores stubs", function()
		local stages = {}
		for i = 1, 5 do
			table.insert(stages, { id = "f" .. i, open = true, stage = 4, topCp = 800, topName = "" })
		end
		table.insert(stages, { id = "stub", open = false, stage = 1, topCp = 0, topName = "" })
		local ready, missing = HubStages.evolutionReady(stages, { EvolutionStage = 4, MinOpenFactions = 5 })
		check(ready, "five open factions are enough")
		check(table.find(missing, "stub") ~= nil, "stub remains in missing list")
		stages[1].stage = 3
		ready = HubStages.evolutionReady(stages, { EvolutionStage = 4, MinOpenFactions = 5 })
		check(not ready, "open faction below threshold blocks readiness")
	end)

	-- Convergence rules (OT-043) ------------------------------------------------------------
	local EvolutionLoot = loadModule(SHARED .. "EvolutionLoot.luau")
	local Evolution = loadModule(SHARED .. "Evolution.luau", {
		script = { Parent = { EvolutionLoot = "EvolutionLoot" } },
		require = function(name: string)
			return if name == "EvolutionLoot" then EvolutionLoot else error("unexpected require " .. tostring(name))
		end,
		type = type,
		math = math,
		table = table,
		string = string,
	})
	local EvolutionConfig = table.clone(Config)
	EvolutionConfig.ItemDb = ItemDb
	EvolutionConfig.MapList = MapList
	EvolutionConfig.HoldTheLine = 8
	EvolutionConfig.TributeCoins = 20000
	EvolutionConfig.TributeItems = 3
	EvolutionConfig.TributeRarity = "rare"
	EvolutionConfig.RewardCp = 150
	EvolutionConfig.RitualSeconds = 45
	EvolutionConfig.StashItemCap = Config.StashItemCap

	test("Evolution v3 profiles migrate to a valid locked v4 state", function()
		local p = Stash.sanitize({
			version = 3,
			coins = 50,
			stash = { gold_watch = 1 },
			hub = {
				evolution = {
					state = "active",
					chapters = {
						three_fronts = { slasher_town = true, unknown = true },
						hold_the_line = 99,
						tribute = "yes",
					},
				},
			},
		}, ItemDb, EvolutionConfig)
		eq(p.version, Stash.Version, "profile version (v4 hub kept in v5)")
		eq(p.hub.evolution.state, "active", "state kept")
		check(p.hub.evolution.chapters.three_fronts.slasher_town, "known map kept")
		eq(p.hub.evolution.chapters.three_fronts.unknown, nil, "unknown map removed")
		eq(p.hub.evolution.chapters.hold_the_line, 8, "line capped")
		eq(p.hub.evolution.chapters.tribute, false, "tribute requires true")
		local roundTrip = Stash.sanitize(p, ItemDb, EvolutionConfig)
		eq(roundTrip.hub.evolution.chapters.three_fronts.slasher_town, true, "round trip")
	end)

	test("Evolution records only extracted raids and caps both chapters", function()
		local p = Stash.defaultProfile(EvolutionConfig)
		check(Evolution.start(p, true, 10), "starts when ready")
		Evolution.recordRaid(p, { result = "died", mapId = "slasher_town", driveOffs = 99 }, EvolutionConfig)
		check(not p.hub.evolution.chapters.three_fronts.slasher_town, "death ignored")
		Evolution.recordRaid(p, { result = "extracted", mapId = "slasher_town", driveOffs = 99 }, EvolutionConfig)
		eq(p.hub.evolution.chapters.hold_the_line, 8, "drive-offs capped")
		check(p.hub.evolution.chapters.three_fronts.slasher_town, "front recorded")
		local view = Evolution.view(p, MapList, EvolutionConfig)
		eq(view.three_fronts.total, #MapList, "map-driven total")
		eq(view.hold_the_line.progress, 8, "view line progress")
	end)

	test("Evolution tribute takes the cheapest qualifying items and cannot repeat", function()
		local p = Stash.defaultProfile(EvolutionConfig)
		Evolution.start(p, true, 10)
		p.coins = EvolutionConfig.TributeCoins
		p.stash = { gold_watch = 1, data_drive = 1, gemstone = 1, strange_idol = 1 }
		check(Evolution.tribute(p, ItemDb, EvolutionConfig), "tribute succeeds")
		eq(p.stash.gold_watch, nil, "cheapest rare taken")
		eq(p.stash.data_drive, nil, "second cheapest rare taken")
		eq(p.stash.gemstone, nil, "third cheapest epic taken")
		eq(p.stash.strange_idol, 1, "expensive item remains")
		eq(p.coins, 0, "coins paid")
		check(not Evolution.tribute(p, ItemDb, EvolutionConfig), "tribute cannot repeat")
	end)

	test("Evolution completion grants one legendary, two epic and CP once", function()
		local p = Stash.defaultProfile(EvolutionConfig)
		Evolution.start(p, true, 10)
		for _, map in MapList do
			p.hub.evolution.chapters.three_fronts[map.id] = true
		end
		p.hub.evolution.chapters.hold_the_line = 8
		p.hub.evolution.chapters.tribute = true
		local open = { { id = "horror", status = "open" }, { id = "stub", status = "stub" } }
		local ok, granted = Evolution.complete(p, ItemDb, seeded(42), EvolutionConfig, open, 99)
		check(ok, "completion succeeds")
		eq(#granted, 3, "three rewards")
		local legendary, epic = 0, 0
		for _, id in granted do
			if ItemDb.get(id).rarity == "legendary" then
				legendary += 1
			else
				epic += 1
			end
		end
		eq(legendary, 1, "one legendary")
		eq(epic, 2, "two epic")
		eq(p.factions.horror.cpTotal, 150, "open faction CP")
		eq(p.factions.stub, nil, "stub gets none")
		check(not Evolution.complete(p, ItemDb, seeded(42), EvolutionConfig, open, 100), "no double reward")
	end)

	test("Evolution loot pools validate and ritual charges, holds, drains and surges", function()
		local valid, err = EvolutionLoot.validate(ItemDb)
		check(valid, err or "loot invalid")
		local state, surges, complete =
			Evolution.ritualStep({ progress = 0, brokenFor = 0 }, 45, 2, true, EvolutionConfig)
		eq(#surges, 3, "three surge thresholds")
		check(complete and state.progress == 1, "ritual completes")
		local held = Evolution.ritualStep({ progress = 0.5, brokenFor = 2 }, 4, 1, false, EvolutionConfig)
		eq(held.progress, 0.5, "broken ritual holds for ten seconds")
		local drained = Evolution.ritualStep({ progress = 0.5, brokenFor = 10 }, 1, 1, false, EvolutionConfig)
		check(drained.progress < 0.5, "broken ritual drains")
		eq(
			Evolution.minRitualPlayers({ DevGameId = 7, DevMinRitualPlayers = 1, MinRitualPlayers = 2 }, 7),
			1,
			"dev ritual size"
		)
		check(
			Evolution.minRitualPlayers({ DevGameId = 7, DevMinRitualPlayers = 1, MinRitualPlayers = 2 }, 8) == 2,
			"live ritual size"
		)
	end)

	-- Weapon affix rules (OT-067; docs/weapon-scaling.md, D33). Pure module + Config only.

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.Evolution = Evolution
	_ExtractTestCtx.EvolutionConfig = EvolutionConfig
	_ExtractTestCtx.HubStageSchema = HubStageSchema
	_ExtractTestCtx.UiTheme = UiTheme
	_ExtractTestCtx.cloneTable = cloneTable
end
