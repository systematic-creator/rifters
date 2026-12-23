-- Tests: OT-200 rift points
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local ItemDb = _ExtractTestCtx.ItemDb
	local LightingPresets = _ExtractTestCtx.LightingPresets
	local LootTables = _ExtractTestCtx.LootTables
	local MAPS_DIR = _ExtractTestCtx.MAPS_DIR
	local ManifestSchema = _ExtractTestCtx.ManifestSchema
	local MapList = _ExtractTestCtx.MapList
	local Markers = _ExtractTestCtx.Markers
	local SHARED = _ExtractTestCtx.SHARED
	local Sounds = _ExtractTestCtx.Sounds
	local check = _ExtractTestCtx.check
	local cloneTable = _ExtractTestCtx.cloneTable
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local killerIds = _ExtractTestCtx.killerIds
	local loadModule = _ExtractTestCtx.loadModule
	local mapDirs = _ExtractTestCtx.mapDirs
	local test = _ExtractTestCtx.test

	-- OT-200: rift points (docs/rift_points.md): RiftRules, regions[i].rifts, resolveRift, MapList mirror
	local function ot200Tests()
		local RiftRules = loadModule(SHARED .. "RiftRules.luau", {
			script = { Parent = { Config = "Config" } },
			require = function(name: string): any
				return if name == "Config" then Config else error("RiftRules requires " .. tostring(name))
			end,
		})
		local function riftFixture(): any
			local m = cloneTable(loadModule(MAPS_DIR .. "/dust_creek/src/map/Manifest.luau"))
			m.regions = {
				{
					id = m.id,
					name = "Dust Creek",
					genre = "western",
					origin = { 0, 0, 0 },
					size = { 480, 360 },
					neighbors = {},
					unlock = { kind = "open" },
					rifts = {
						{ id = "west_ridge", name = "West Ridge", blurb = "Quiet ridge above the water tower." },
						{
							id = "south_track",
							name = "South Track",
							blurb = "Open ground near the rail line.",
							default = true,
						},
						{ id = "rail_siding", name = "Rail Siding" },
						{ id = "sheriff_yard", name = "Sheriff Yard", blurb = "Cover behind the yard fence." },
					},
				},
			}
			return m
		end
		local function riftErrs(m: any): (boolean, string)
			local ok, errs = ManifestSchema.validate(m, ItemDb, LootTables, LightingPresets, killerIds, Sounds)
			return ok, table.concat(errs, "; ")
		end

		test("rift points: a valid regions[i].rifts block validates, each bad case is rejected", function()
			local ok, msg = riftErrs(riftFixture())
			check(ok, "valid block: " .. msg)
			local cases: { { any } } = {
				{
					"one rift",
					function(m)
						m.regions[1].rifts = { m.regions[1].rifts[1] }
					end,
				},
				{
					"nine rifts",
					function(m)
						local list = {}
						for i = 1, 9 do
							table.insert(list, { id = "r" .. i, name = "Rift " .. i })
						end
						m.regions[1].rifts = list
					end,
				},
				{
					"not a list",
					function(m)
						m.regions[1].rifts = "west_ridge"
					end,
				},
				{
					"a hole",
					function(m)
						m.regions[1].rifts[6] = { id = "far", name = "Far" }
					end,
				},
				{
					"uppercase id",
					function(m)
						m.regions[1].rifts[1].id = "West_Ridge"
					end,
				},
				{
					"empty id",
					function(m)
						m.regions[1].rifts[1].id = ""
					end,
				},
				{
					"long id",
					function(m)
						m.regions[1].rifts[1].id = string.rep("a", 33)
					end,
				},
				{
					"number id",
					function(m)
						m.regions[1].rifts[1].id = 7
					end,
				},
				{
					"duplicate id",
					function(m)
						m.regions[1].rifts[2].id = "west_ridge"
					end,
				},
				{
					"empty name",
					function(m)
						m.regions[1].rifts[1].name = ""
					end,
				},
				{
					"long name",
					function(m)
						m.regions[1].rifts[1].name = string.rep("N", 33)
					end,
				},
				{
					"long blurb",
					function(m)
						m.regions[1].rifts[1].blurb = string.rep("b", 49)
					end,
				},
				{
					"two defaults",
					function(m)
						m.regions[1].rifts[1].default = true
					end,
				},
				{
					"default not boolean",
					function(m)
						m.regions[1].rifts[3].default = "yes"
					end,
				},
				{
					"unknown key",
					function(m)
						m.regions[1].rifts[1].position = { 0, 0, 0 }
					end,
				},
				{
					"alcohol name",
					function(m)
						m.regions[1].rifts[1].name = "Whiskey Row"
					end,
				},
				{
					"alcohol blurb",
					function(m)
						m.regions[1].rifts[2].blurb = "Behind the old Beer hall."
					end,
				},
				{
					"rifts without regions",
					function(m)
						m.rifts = m.regions[1].rifts
						m.regions = nil
					end,
				},
			}
			for _, case in cases do
				local m = riftFixture()
				case[2](m)
				local bad = riftErrs(m)
				check(not bad, "rejects " .. case[1])
			end
			-- ids are unique across the map, not just the region
			local m = riftFixture()
			local second = cloneTable(m.regions[1])
			second.id = "creek_mine"
			second.name = "Creek Mine"
			second.origin = { 0, 0, 0 }
			second.size = { 64, 64 }
			second.rifts = { { id = "west_ridge", name = "Mine Gate" }, { id = "mine_shaft", name = "Mine Shaft" } }
			table.insert(m.regions, second)
			local okDup, dupMsg = riftErrs(m)
			check(not okDup and string.find(dupMsg, "already used on this map", 1, true) ~= nil, "map-wide id clash")
			second.rifts[1].id = "mine_gate"
			local okTwo, twoMsg = riftErrs(m)
			check(okTwo, "two regions with their own rifts: " .. twoMsg)
			-- words that only contain an alcohol word are fine (whole words only)
			local w = riftFixture()
			w.regions[1].rifts[1].name = "Crowbar Ginger Pubescent"
			check((riftErrs(w)), "whole-word alcohol check")
		end)

		test("rift points: resolveRift falls back to the region default on every malformed input", function()
			local m = riftFixture()
			local id = m.id
			eq(ManifestSchema.resolveRift(m, id, { riftId = "rail_siding" }), "rail_siding", "a rift of the region")
			for label, td in
				{
					missing = {},
					nilData = false,
					number = { riftId = 3 },
					table = { riftId = { "west_ridge" } },
					long = { riftId = string.rep("w", 200) },
					unknown = { riftId = "nowhere" },
					empty = { riftId = "" },
				} :: { [string]: any }
			do
				eq(ManifestSchema.resolveRift(m, id, if td == false then nil else td), "south_track", label)
			end
			eq(ManifestSchema.resolveRift(m, id, "west_ridge"), "south_track", "a string, not a table")
			eq(ManifestSchema.resolveRift(m, id, nil), "south_track", "nil")
			-- without a default the first by id (not the first listed)
			m.regions[1].rifts[2].default = nil
			eq(ManifestSchema.resolveRift(m, id, nil), "rail_siding", "first by id")
			eq(RiftRules.defaultRift(m.regions[1]), "rail_siding", "RiftRules.defaultRift agrees")
			m.regions[1].rifts[4].default = true
			eq(RiftRules.defaultRift(m.regions[1]), "sheriff_yard", "the marked default wins")
			-- another region's rift is not accepted
			local other = cloneTable(m.regions[1])
			other.id = "creek_mine"
			other.rifts =
				{ { id = "mine_gate", name = "Mine Gate", default = true }, { id = "mine_shaft", name = "Mine Shaft" } }
			table.insert(m.regions, other)
			eq(ManifestSchema.resolveRift(m, id, { riftId = "mine_gate" }), "sheriff_yard", "another region's rift")
			eq(ManifestSchema.resolveRift(m, "creek_mine", { riftId = "mine_shaft" }), "mine_shaft", "own region")
			eq(
				ManifestSchema.resolveRift(m, "creek_mine", { riftId = "west_ridge" }),
				"mine_gate",
				"first region's rift"
			)
			eq(ManifestSchema.resolveRift(m, "nowhere", { riftId = "west_ridge" }), "", "unknown region")
			-- teleport data with a metatable cannot fake the id
			local trap = setmetatable({}, {
				__index = function()
					return "west_ridge"
				end,
			})
			eq(ManifestSchema.resolveRift(m, id, trap), "sheriff_yard", "raw read only")
			check(RiftRules.defaultRift({}) == nil and RiftRules.defaultRift(nil) == nil, "no rifts, no default")
		end)

		test("rift points: maps without rifts are unchanged", function()
			for _, mapId in mapDirs do
				local path = MAPS_DIR .. "/" .. mapId .. "/src/map/Manifest.luau"
				if fs.isFile(path) then
					local manifest = loadModule(path)
					local ok, msg = riftErrs(manifest)
					check(ok, mapId .. " still validates: " .. msg)
					local region = ManifestSchema.resolveRegion(manifest, nil)
					-- a retrofitted map (OT-208 to OT-210) has rifts and is covered by its own spec
					local hasRifts = false
					for _, r in manifest.regions or {} do
						hasRifts = hasRifts or r.rifts ~= nil
					end
					eq(
						ManifestSchema.resolveRift(manifest, region, { riftId = "anything" }) == "",
						not hasRifts,
						mapId .. ': no rifts gives ""'
					)
					eq(
						ManifestSchema.resolveRegion(manifest, { regionId = region, riftId = "x" }),
						region,
						mapId .. " region"
					)
				end
			end
		end)

		test("rift points: MapList rifts mirror the manifest when both have them", function()
			local function mirrorProblems(entry: any, manifest: any): { string }
				local out = {}
				if type(entry.rifts) ~= "table" then
					return out
				end
				local byRegion = {}
				for _, r in ManifestSchema.regions(manifest) do
					byRegion[r.id] = r
				end
				for regionId, list in entry.rifts do
					local r = byRegion[regionId]
					if not r or type(r.rifts) ~= "table" then
						table.insert(out, `{regionId}: no rifts in the manifest`)
						continue
					end
					if #list ~= #r.rifts then
						table.insert(out, `{regionId}: {#list} rifts, manifest has {#r.rifts}`)
					end
					for i, info in list do
						local want = r.rifts[i]
						if not want or want.id ~= info.id or want.name ~= info.name then
							table.insert(out, `{regionId}[{i}]: {tostring(info.id)} does not match`)
						end
					end
				end
				for regionId, r in byRegion do
					if type(r.rifts) == "table" and entry.rifts[regionId] == nil then
						table.insert(out, `{regionId}: manifest rifts missing from MapList`)
					end
				end
				return out
			end
			for _, entry in MapList do
				local path = MAPS_DIR .. "/" .. entry.id .. "/src/map/Manifest.luau"
				if fs.isFile(path) then
					local problems = mirrorProblems(entry, loadModule(path))
					check(#problems == 0, entry.id .. ": " .. table.concat(problems, "; "))
				end
			end
			local fixture = riftFixture()
			local good = {
				id = fixture.id,
				rifts = {
					[fixture.id] = {
						{ id = "west_ridge", name = "West Ridge" },
						{ id = "south_track", name = "South Track" },
						{ id = "rail_siding", name = "Rail Siding" },
						{ id = "sheriff_yard", name = "Sheriff Yard" },
					},
				},
			}
			eq(#mirrorProblems(good, fixture), 0, "a matching mirror")
			local renamed = cloneTable(good)
			renamed.rifts[fixture.id][2].name = "South Tracks"
			eq(#mirrorProblems(renamed, fixture), 1, "a renamed rift")
			local short = cloneTable(good)
			table.remove(short.rifts[fixture.id])
			check(#mirrorProblems(short, fixture) >= 1, "a missing rift")
			local unknown = cloneTable(good)
			unknown.rifts.nowhere = {}
			check(#mirrorProblems(unknown, fixture) >= 1, "an unknown region")
		end)

		test("RiftRules: settle, home lock, closing, final call and locked region", function()
			local raid = 900
			local function st(input: any): string
				return (RiftRules.state(input))
			end
			eq(st({ elapsed = 0, raidSeconds = raid }), "sealed", "settling at start")
			local s, left = RiftRules.state({ elapsed = 20, raidSeconds = raid })
			eq(s, "sealed", "still settling")
			eq(left, Config.RiftSettleSeconds - 20, "seconds to open")
			eq(st({ elapsed = Config.RiftSettleSeconds, raidSeconds = raid }), "open", "open after the settle")
			eq(st({ elapsed = 30, raidSeconds = raid, field = true }), "sealed", "field exits settle too")
			eq(
				st({ elapsed = 61, raidSeconds = raid, field = true, isHome = true }),
				"open",
				"field exits: no home lock"
			)
			eq(st({ elapsed = 100, raidSeconds = raid, isHome = true }), "sealed", "home lock")
			local _, homeLeft = RiftRules.state({ elapsed = 100, raidSeconds = raid, isHome = true })
			eq(homeLeft, Config.RiftHomeLockSeconds - 100, "home lock seconds left")
			eq(st({ elapsed = Config.RiftHomeLockSeconds, raidSeconds = raid, isHome = true }), "open", "home opens")
			eq(st({ elapsed = 100, raidSeconds = raid }), "open", "other rifts open during the home lock")
			-- closing
			local closed = RiftRules.closeAfterExit(300)
			eq(closed, 300 + Config.RiftClosingSeconds, "closeAfterExit")
			eq(st({ elapsed = 305, raidSeconds = raid, closedUntil = closed }), "closing", "closing")
			check(
				not RiftRules.canStart({ elapsed = 305, raidSeconds = raid, closedUntil = closed }),
				"no new countdown"
			)
			eq(st({ elapsed = closed, raidSeconds = raid, closedUntil = closed }), "open", "closing ends")
			eq(
				st({ elapsed = 305, raidSeconds = raid, closedUntil = closed, field = true }),
				"open",
				"field exits never close"
			)
			-- final call: a short raid lifts both locks in its last 120 s
			local short = 200
			eq(st({ elapsed = 10, raidSeconds = short }), "sealed", "settling in a short raid")
			eq(
				st({ elapsed = short - Config.RiftFinalCallSeconds, raidSeconds = short }),
				"open",
				"final call lifts the settle"
			)
			eq(st({ elapsed = 90, raidSeconds = short, isHome = true }), "open", "final call lifts the home lock")
			local _, cap = RiftRules.state({ elapsed = 70, raidSeconds = short, isHome = true })
			eq(cap, short - Config.RiftFinalCallSeconds - 70, "seconds left stop at the final call")
			eq(st({ elapsed = 890, raidSeconds = raid, closedUntil = 895 }), "closing", "the final call keeps closing")
			-- a locked region stays sealed, even in the final call
			eq(st({ elapsed = 400, raidSeconds = raid, regionOpen = false }), "sealed", "locked region")
			local lockedState, lockedLeft = RiftRules.state({ elapsed = 890, raidSeconds = raid, regionOpen = false })
			eq(lockedState, "sealed", "locked region in the final call")
			check(lockedLeft == nil, "a locked region has no countdown")
			check(RiftRules.canStart({ elapsed = 400, raidSeconds = raid }), "canStart when open")
			check(not RiftRules.canStart({ elapsed = 10, raidSeconds = raid }), "not while settling")
		end)

		test("RiftRules: slots are distinct, on the ring and capped; hush and pickable", function()
			local center = { x = 10, y = 5, z = -20 }
			for n = 1, 8 do
				local slots = RiftRules.slots(center, n)
				eq(#slots, n, `{n} slots`)
				local radius = if n > 4 then 5 else 4
				for i, p in slots do
					local d = math.sqrt((p.x - center.x) ^ 2 + (p.z - center.z) ^ 2)
					check(math.abs(d - radius) < 1e-6, `{n}: slot {i} on the ring`)
					eq(p.y, center.y, "same height")
					for j = i + 1, n do
						local q = slots[j]
						check(math.abs(p.x - q.x) + math.abs(p.z - q.z) > 1, `{n}: slots {i} and {j} distinct`)
					end
				end
			end
			local first = RiftRules.slots(center, 3)[1]
			check(
				math.abs(first.x - (center.x + 4)) < 1e-6 and math.abs(first.z - center.z) < 1e-6,
				"slot 1 at angle 0"
			)
			eq(#RiftRules.slots(center, 20), 8, "at most 8 slots")
			eq(#RiftRules.slots(center, 0), 1, "at least 1 slot")
			eq(#RiftRules.slots(center, 0 / 0), 1, "NaN count")
			-- hush
			local H = Config.RiftHushSeconds
			check(RiftRules.hushActive({ landedAt = 100, now = 100 }), "hush at landing")
			check(RiftRules.hushActive({ landedAt = 100, now = 100 + H - 0.1, outside = 14 }), "hush near the end")
			check(not RiftRules.hushActive({ landedAt = 100, now = 100 + H }), "hush ends")
			check(not RiftRules.hushActive({ landedAt = 100, now = 101, attacked = true }), "attacking ends it")
			check(not RiftRules.hushActive({ landedAt = 100, now = 101, outside = 15 }), "leaving by 15 studs ends it")
			check(not RiftRules.hushActive({ landedAt = 100, now = 99 }), "no hush before landing")
			-- pickable (shared server)
			local drops = { { x = 0, y = 0, z = 0 }, { x = 300, y = 0, z = 0 } }
			check(RiftRules.pickable(drops, { x = 150, y = 40, z = 0 }), "150 studs from both")
			check(not RiftRules.pickable(drops, { x = 60, y = 0, z = 60 }), "85 studs from a drop")
			check(RiftRules.pickable(drops, { x = 100, y = 0, z = 0 }), "exactly 100 studs")
			check(RiftRules.pickable({}, { x = 0, y = 0, z = 0 }), "no other squads")
		end)

		test("rift points: Config, Markers and the region key", function()
			for key, v in
				{
					DropSelectSeconds = 20,
					RiftSettleSeconds = 60,
					RiftHomeLockSeconds = 150,
					RiftClosingSeconds = 15,
					RiftHushSeconds = 12,
					RiftNoiseRadius = 45,
					RiftFinalCallSeconds = 120,
					RiftMinSeparation = 60,
				} :: { [string]: number }
			do
				eq(Config[key], v, "Config." .. key)
			end
			eq(Markers.Tags.RiftPoint, "EX_RiftPoint", "tag")
			check(Markers.MinCounts.EX_RiftPoint == nil, "EX_RiftPoint stays optional until the retrofits")
			eq(Markers.RiftAttributes.RiftId, "RiftId", "RiftId")
			eq(Markers.RiftAttributes.RiftName, "RiftName", "RiftName")
			eq(Markers.RiftAttributes.ExtractSeconds, "ExtractSeconds", "ExtractSeconds")
			local src = fs.readFile(SHARED .. "RiftRules.luau")
			for _, banned in { "os.time", "os.clock", "tick()", "math.random", "Random.new", "game:", "workspace" } do
				check(not string.find(src, banned, 1, true), "RiftRules is pure: no " .. banned)
			end
		end)
	end
	ot200Tests()
end
