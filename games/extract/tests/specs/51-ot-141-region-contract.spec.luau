-- Tests: OT-141 region contract
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local LightingPresets = _ExtractTestCtx.LightingPresets
	local LootTables = _ExtractTestCtx.LootTables
	local ManifestSchema = _ExtractTestCtx.ManifestSchema
	local MapList = _ExtractTestCtx.MapList
	local Markers = _ExtractTestCtx.Markers
	local SHARED = _ExtractTestCtx.SHARED
	local Sounds = _ExtractTestCtx.Sounds
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local killerIds = _ExtractTestCtx.killerIds
	local loadModule = _ExtractTestCtx.loadModule
	local luau = _ExtractTestCtx.luau
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	-- OT-141: the region contract (docs/maps_genres.md section 2.1) ------------------------------
	local function ot141Manifest(id: string): any
		return loadModule(GAME .. "/places/maps/" .. id .. "/src/map/Manifest.luau")
	end

	local function ot141Fixture(): any
		local m = table.clone(ot141Manifest("slasher_town"))
		m.size = { x = 800, z = 400 }
		m.regions = {
			{
				id = "slasher_town",
				name = "Slasher Town",
				genre = "horror",
				origin = { -200, 0, 0 },
				size = { 400, 400 },
				neighbors = { "forest_cabin" },
				entry = "EX_RegionEntry:slasher_town",
				raidSeconds = 720,
				budget = { parts = 4000, lights = 20 },
				unlock = { kind = "open" },
			},
			{
				id = "forest_cabin",
				name = "Forest Cabin",
				genre = "horror",
				origin = { 200, 0, 0 },
				size = { 400, 400 },
				neighbors = { "slasher_town" },
				raidSeconds = 600,
				unlock = { kind = "open" },
				killers = { { archetype = "masked_slasher", count = 1 } },
			},
			{
				id = "hollow_asylum",
				name = "Hollow Asylum",
				genre = "horror",
				origin = { 200, 0, 100 },
				size = { 200, 200 },
				unlock = { kind = "date", utc = "2027-01-15" },
			},
		}
		return m
	end

	test("OT-141 regions: the manifest regions block validates and every broken region is named", function()
		local function validate(m: any): (boolean, { string })
			return ManifestSchema.validate(m, ItemDb, LootTables, LightingPresets, killerIds, Sounds)
		end
		local ok, errs = validate(ot141Manifest("slasher_town"))
		check(ok, "slasher_town with one region: " .. table.concat(errs, "; "))
		eq(
			#ot141Manifest("slasher_town").regions,
			2,
			"Slasher Town joined with Forest Cabin is a two-region map (OT-334)"
		)
		ok, errs = validate(ot141Fixture())
		check(ok, "a three-region fixture validates: " .. table.concat(errs, "; "))
		local cases: { any } = {
			{
				"regions[1].id",
				function(m)
					m.regions[1].id = "other"
				end,
			},
			{
				"duplicate",
				function(m)
					m.regions[3].id = "forest_cabin"
				end,
			},
			{
				".genre",
				function(m)
					m.regions[2].genre = "adventure"
				end,
			},
			{
				".origin",
				function(m)
					m.regions[2].origin = { 1, 2 }
				end,
			},
			{
				".origin",
				function(m)
					m.regions[2].origin = { 0, 0 / 0, 0 }
				end,
			},
			{
				".size",
				function(m)
					m.regions[2].size = { 32, 400 }
				end,
			},
			{
				"footprint",
				function(m)
					m.regions[2].origin = { 300, 0, 0 }
				end,
			},
			{
				"neighbors",
				function(m)
					m.regions[2].neighbors = { "nowhere" }
				end,
			},
			{
				"neighbors",
				function(m)
					m.regions[2].neighbors = { "forest_cabin" }
				end,
			},
			{
				"must list",
				function(m)
					m.regions[2].neighbors = { "slasher_town", "hollow_asylum" }
				end,
			},
			{
				"neighbors",
				function(m)
					m.regions[1].neighbors = { "forest_cabin", "forest_cabin" }
				end,
			},
			{
				".entry",
				function(m)
					m.regions[1].entry = "EX_RegionEntry:forest_cabin"
				end,
			},
			{
				".raidSeconds",
				function(m)
					m.regions[2].raidSeconds = 30
				end,
			},
			{
				".budget",
				function(m)
					m.regions[1].budget = { parts = 1.5 }
				end,
			},
			{
				".budget",
				function(m)
					m.regions[1].budget = { meshes = 1 }
				end,
			},
			{
				".unlock",
				function(m)
					m.regions[2].unlock = nil
				end,
			},
			{
				".unlock",
				function(m)
					m.regions[3].unlock = { kind = "date", utc = "2027-13-01" }
				end,
			},
			{
				".unlock",
				function(m)
					m.regions[3].unlock = { kind = "community", metric = "robux", target = 5 }
				end,
			},
			{
				".unlock",
				function(m)
					m.regions[3].unlock = { kind = "community", metric = "extractions", target = 0 }
				end,
			},
			{
				".unlock",
				function(m)
					m.regions[1].unlock = { kind = "open", target = 5 }
				end,
			},
			{
				"unknown key",
				function(m)
					m.regions[2].spawnHere = true
				end,
			},
			{
				"killers",
				function(m)
					m.regions[2].killers = { { archetype = "nobody", count = 1 } }
				end,
			},
			{
				"mobs",
				function(m)
					m.regions[2].mobs = { cap = 0 }
				end,
			},
			{
				"regions:",
				function(m)
					m.regions = {}
				end,
			},
			{
				"regions:",
				function(m)
					m.regions = "slasher_town"
				end,
			},
			{
				"holes",
				function(m)
					m.regions[5] = m.regions[3]
				end,
			},
			{
				"regions:",
				function(m)
					for i = 4, 9 do
						m.regions[i] = { id = "r" .. i }
					end
				end,
			},
			{
				".id",
				function(m)
					m.regions[3].id = string.rep("a", 33)
				end,
			},
		}
		for i, case in cases do
			local m = ot141Fixture()
			for k, r in m.regions do
				m.regions[k] = table.clone(r)
			end
			case[2](m)
			local good, problems = validate(m)
			check(not good, `case {i} ({case[1]}) is rejected`)
			check(
				string.find(table.concat(problems, "\n"), case[1], 1, true) ~= nil,
				`case {i} names {case[1]}: {table.concat(problems, "; ")}`
			)
		end
		-- the five map genres are the genre-tag genres
		local GenreTags = loadModule(SHARED .. "GenreTags.luau")
		eq(
			table.concat(ManifestSchema.Genres, ","),
			table.concat(GenreTags.Genres, ","),
			"same five genres as GenreTags"
		)
		check(Markers.Tags.RegionEntry == "EX_RegionEntry", "EX_RegionEntry marker")
		check(Markers.MinCounts.EX_RegionEntry == nil, "EX_RegionEntry stays optional (one-region maps have none)")
	end)

	test(
		"OT-141 regions: the default region is the map id and a hostile or locked regionId falls back to it",
		function()
			local fixture = ot141Fixture()
			-- OT-144: Dust Creek now has a neighbour region, so Forest Cabin stands for a one-region map.
			local plain = ot141Manifest("forest_cabin")
			eq(ManifestSchema.regions(plain)[1].id, "forest_cabin", "a map without regions is one region, the map id")
			eq(#ManifestSchema.regions(plain), 1, "one region")
			local dust = ot141Manifest("dust_creek")
			eq(ManifestSchema.regions(dust)[1].id, "dust_creek", "Dust Creek stays the default region")
			eq(#ManifestSchema.regions(dust), 2, "Dust Creek plus Rust Junction")
			eq(ManifestSchema.resolveRegion(dust, nil), "dust_creek", "Dust Creek: no teleport data")
			eq(
				ManifestSchema.resolveRegion(dust, { regionId = "rust_junction" }),
				"rust_junction",
				"the open neighbour"
			)
			eq(ManifestSchema.resolveRegion(plain, nil), "forest_cabin", "no teleport data")
			-- old TeleportData (before regions) still resolves
			eq(
				ManifestSchema.resolveRegion(fixture, { source = "hub", mapId = "slasher_town" }),
				"slasher_town",
				"old data"
			)
			eq(ManifestSchema.resolveRegion(fixture, { regionId = "forest_cabin" }), "forest_cabin", "an open region")
			eq(ManifestSchema.resolveRegion(fixture, { regionId = "hollow_asylum" }), "slasher_town", "a locked region")
			for _, hostile in
				{
					"forest_cabin",
					42,
					true,
					{ regionId = 7 },
					{ regionId = { "forest_cabin" } },
					{ regionId = "dust_creek" },
					{ regionId = "../forest_cabin" },
					{ regionId = string.rep("f", 5000) },
					{ regionId = "" },
				}
			do
				eq(ManifestSchema.resolveRegion(fixture, hostile), "slasher_town", "hostile: " .. tostring(hostile))
			end
			eq(
				ManifestSchema.resolveRegion(plain, { regionId = "slasher_town" }),
				"forest_cabin",
				"another map's region"
			)
			-- the raid server and the teleport use it; nothing else reads TeleportData
			local raid = fs.readFile(GAME .. "/shared/src/server/RaidManager.luau")
			check(string.find(raid, "ManifestSchema.resolveRegion(", 1, true) ~= nil, "RaidManager resolves the region")
			local teleport = fs.readFile(GAME .. "/shared/src/server/Teleport.luau")
			check(
				string.find(teleport, "regionId = regionId or mapId", 1, true) ~= nil,
				"TeleportData carries regionId, defaulting to the map id"
			)
		end
	)

	test("OT-141 hub: squads are keyed by map and region, and an old queue key still names its queue", function()
		local stub = setmetatable({}, {
			__index = function()
				return function()
					return "stub"
				end
			end,
		})
		local hub = loadModule(GAME .. "/shared/src/server/HubServer.luau", {
			game = {
				GetService = function()
					local instance = {}
					function instance.WaitForChild(_, _name)
						return instance
					end
					return instance
				end,
			},
			script = { Parent = stub },
			require = function()
				return {}
			end,
		})
		eq(hub.queueKey("slasher_town"), "slasher_town", "the default region's key is the map id")
		eq(hub.queueKey("slasher_town", "slasher_town"), "slasher_town", "explicit default region")
		eq(hub.queueKey("slasher_town", "forest_cabin"), "slasher_town:forest_cabin", "another region")
		local mapId, regionId = hub.parseQueueKey("slasher_town")
		eq(mapId .. "/" .. regionId, "slasher_town/slasher_town", "an old key is the default region")
		mapId, regionId = hub.parseQueueKey(hub.queueKey("slasher_town", "forest_cabin"))
		eq(mapId .. "/" .. regionId, "slasher_town/forest_cabin", "round trip")
		local info = { id = "slasher_town", regions = { "slasher_town", "forest_cabin" } }
		eq(hub.regionFor(info, nil), "slasher_town", "default region")
		eq(hub.regionFor(info, "forest_cabin"), "forest_cabin", "a listed region")
		for _, hostile in { "dust_creek", 5, {}, string.rep("x", 40), "" } do
			eq(hub.regionFor(info, hostile), nil, "rejects " .. tostring(hostile))
		end
		eq(hub.regionFor({ id = "dust_creek" }, nil), "dust_creek", "an entry without regions")
		eq(hub.regionFor(nil, nil), nil, "unknown map")
	end)

	test("OT-141 MapList: genre and region summary match the manifests; every id stays registered", function()
		local ids = {}
		for _, m in MapList do
			ids[m.id] = true
			check(table.find(ManifestSchema.Genres, m.genre) ~= nil, m.id .. ": genre is one of the five")
			local manifest = ot141Manifest(m.id)
			local want = {}
			for _, r in ManifestSchema.regions(manifest) do
				table.insert(want, r.id)
				-- OT-144: Rust Junction is the post-apocalyptic region of the western Rust Lands map
				-- (D120); every other region keeps its map's genre.
				if r.genre and r.id ~= "rust_junction" then
					eq(r.genre, m.genre, `{m.id}: region {r.id} genre matches MapList`)
				elseif r.id == "rust_junction" then
					eq(r.genre, "postapoc", "rust_junction is the post-apocalyptic region")
				end
			end
			eq(table.concat(m.regions, ","), table.concat(want, ","), m.id .. ": regions summary")
			eq(m.regions[1], m.id, m.id .. ": the first region is the map id")
		end
		for _, id in { "slasher_town", "dust_creek" } do
			check(ids[id], id .. " stays registered")
		end
		-- OT-142 Part 3: standalone Forest Cabin left MapList; its id is a legacy id of Lantern's Rest.
		check(not ids.forest_cabin, "standalone forest_cabin is no longer a live map")
		local legacyForest = false
		for _, m in MapList do
			if m.id == "slasher_town" and table.find(m.legacyIds or {}, "forest_cabin") then
				legacyForest = true
			end
		end
		check(legacyForest, "forest_cabin is a legacy id of slasher_town")
		eq((MapList :: any)[2].genre, "western", "Dust Creek is the western map")
		for _, m in MapList do
			for _, legacy in (m.legacyIds or {}) :: { string } do
				check(not ids[legacy], legacy .. ": a legacy id is not a live map id")
			end
		end
	end)

	test("OT-141 map budget: per-region and streamed-window caps, shared parts count everywhere", function()
		local RaidMapBudget = luau.load(fs.readFile(GAME .. "/tools/map_budget.luau"))("module")
		for _, id in { "dust_creek", "forest_cabin", "slasher_town" } do
			local map, manifest = RaidMapBudget.buildMap(id)
			local rows = RaidMapBudget.regions(map, manifest)
			map:Destroy()
			-- OT-144: the Rust Lands map (dust_creek) now has two regions, Dust Creek and Rust Junction.
			eq(#rows, if id == "dust_creek" or id == "slasher_town" then 2 else 1, id .. ": one region")
			for _, row in rows do
				eq(#row.issues, 0, id .. "/" .. row.id .. ": within the region and window caps")
			end
		end
		local rows, ok = RaidMapBudget.report()
		check(ok, rows)
		check(string.find(rows, "| slasher_town | slasher_town |", 1, true) ~= nil, "region row reported")
		-- region caps never exceed the map caps; the window is 1.5x
		for _, key in { "parts", "lights", "transparent", "neon" } do
			check(
				RaidMapBudget.regionLimits[key] <= RaidMapBudget.limits[key],
				key .. ": region cap within the map cap"
			)
			eq(RaidMapBudget.windowLimits[key], math.floor(RaidMapBudget.limits[key] * 1.5), key .. ": window cap")
		end
		-- a three-region fixture: a, b (neighbours) and c, plus shared parts outside the folders
		local root = roblox.Instance.new("Folder")
		local regions = roblox.Instance.new("Folder")
		regions.Name = "Regions"
		regions.Parent = root
		local function fill(parent: any, n: number, lights: number)
			for i = 1, n do
				local p = roblox.Instance.new("Part")
				p.Anchored = true
				p.Size = roblox.Vector3.new(1, 1, 1)
				p.Parent = parent
				if i <= lights then
					roblox.Instance.new("PointLight").Parent = p
				end
			end
		end
		for id, n in { a = 3000, b = 4500, c = 10 } do
			local f = roblox.Instance.new("Folder")
			f.Name = id
			f.Parent = regions
			fill(f, n, if id == "c" then 0 else 12)
		end
		fill(root, 100, 0)
		local manifest = {
			id = "a",
			size = { x = 400, z = 400 },
			regions = {
				{ id = "a", neighbors = { "b" } },
				{ id = "b", neighbors = { "a" } },
				{ id = "c", neighbors = {}, budget = { parts = 50, lights = 99 } },
			},
		}
		local out = RaidMapBudget.regions(root, manifest)
		root:Destroy()
		local byId = {}
		for _, r in out do
			byId[r.id] = r
		end
		eq(byId.a.stats.parts, 3100, "a: own parts plus shared")
		eq(byId.b.stats.parts, 4600, "b: own parts plus shared, under the region cap")
		eq(byId.a.window.parts, 7600, "a's window adds its neighbour b")
		eq(byId.a.window.lights, 24, "window lights")
		eq(table.concat(byId.a.issues, ";"), "window parts 7600 > 7498", "a: the window breach is named")
		eq(table.concat(byId.b.issues, ";"), "window parts 7600 > 7498", "b: the same window")
		eq(byId.c.window.parts, 110, "c has no neighbours")
		local cIssues = table.concat(byId.c.issues, ";")
		check(
			string.find(cIssues, "budget.lights 99 > region cap 21", 1, true) ~= nil,
			"a budget cannot raise a cap: " .. cIssues
		)
		check(
			string.find(cIssues, "region parts 110 > 50", 1, true) ~= nil,
			"a lowered budget is enforced: " .. cIssues
		)
	end)
end
