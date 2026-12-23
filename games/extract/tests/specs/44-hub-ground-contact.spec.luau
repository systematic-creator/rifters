-- Tests: hub ground contact
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local HubLayout = _ExtractTestCtx.HubLayout
	local HubShape = _ExtractTestCtx.HubShape
	local HubStageSchema = _ExtractTestCtx.HubStageSchema
	local SHARED = _ExtractTestCtx.SHARED
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local dist2 = _ExtractTestCtx.dist2
	local eq = _ExtractTestCtx.eq
	local factions = _ExtractTestCtx.factions
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local luau = _ExtractTestCtx.luau
	local process = _ExtractTestCtx.process
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	-- Hub ground contact (docs/hub-world.md "Ground contact"; tools/hub_clipping.luau)
	test("hub clipping: nothing sunk, floating or interpenetrating on any island, stage or evolved state", function()
		local r = process.exec("lune", { "run", GAME .. "/tools/hub_clipping.luau" })
		check(
			r.ok,
			"hub clipping found problems (run: lune run games/extract/tools/hub_clipping.luau --verbose):\n"
				.. r.stdout
				.. r.stderr
		)
		check(string.find(r.stdout, "hub clipping OK", 1, true) ~= nil, "tool reports OK:\n" .. r.stdout)
		-- plus one scene per new-layout region once its builders exist (OT-232, hub_clipping "v2")
		local v2 = tonumber(string.match(r.stdout, "in (%d+) wedge scenes") or "0") or 0
		check(
			string.find(r.stdout, `{72 + v2} scenes`, 1, true) ~= nil,
			`7 islands x 5 stages x 2 states + 2 main scenes + {v2} new-layout scenes:\n` .. r.stdout
		)
	end)

	test("hub clipping: the check itself catches a sunk, a floating and an interpenetrating part", function()
		local r = process.exec("lune", { "run", GAME .. "/tools/hub_clipping.luau", "--selftest" })
		check(not r.ok, "selftest plants faults, so the tool must exit non-zero")
		for _, kind in { "FAIL sunk", "FAIL floating", "FAIL overlap" } do
			check(string.find(r.stdout, kind, 1, true) ~= nil, `selftest reports "{kind}":\n{r.stdout}`)
		end
		check(string.find(r.stdout, "hub clipping OK", 1, true) == nil, "selftest never reports OK")
	end)

	-- pt62u: the owner's Xbox playtest still saw hub areas "clip into the ground" after PRs #118 and #127.
	test(
		"hub clipping (pt62u): sight lines, the horizon, scenery rocks, tilted corners and thin overlaps are checked",
		function()
			local clean = process.exec("lune", { "run", GAME .. "/tools/hub_clipping.luau" })
			check(clean.ok, "tool is clean:\n" .. clean.stdout .. clean.stderr)
			check(
				string.find(clean.stdout, "0 hidden, 0 horizon", 1, true) ~= nil,
				"no hidden sign and no half-sunk island or chunk:\n" .. clean.stdout
			)
			local r = process.exec("lune", { "run", GAME .. "/tools/hub_clipping.luau", "--selftest" })
			for _, needle in
				{
					"FAIL hidden",
					"FAIL horizon",
					"FAIL sunk [scenery]",
					"SelftestTilted: a corner of the tilted part",
					"(two different assemblies) overlap",
				}
			do
				check(string.find(r.stdout, needle, 1, true) ~= nil, `selftest reports "{needle}":\n{r.stdout}`)
			end
		end
	)

	test("hub scenery (pt62u): debris rocks rest on their core and no floating chunk crosses the horizon", function()
		check(
			HubLayout.Main.hills <= 2,
			"the hills stay low so the faction islands' plates are not hidden behind the grass"
		)
		for i, c in HubShape.debris(HubLayout) do
			check(
				not HubShape.crossesHorizon(c.y, c.core + 6, dist2(c, HubLayout.RingCentre)),
				`debris {i} (y {c.y}) is clear of the horizon band`
			)
			for j, r in c.rocks do
				local d = math.sqrt((r.x - c.x) ^ 2 + (r.y - c.y) ^ 2 + (r.z - c.z) ^ 2)
				check(math.abs(d - (c.core + r.size * 0.2)) < 1e-6, `debris {i} rock {j} rests on the core surface`)
			end
		end
		for i, c in HubShape.farChunks(HubLayout) do
			check(
				not HubShape.crossesHorizon(c.y, c.core * 1.6, dist2(c, HubLayout.RingCentre)),
				`far chunk {i} (y {c.y}) is clear of the horizon band`
			)
		end
	end)

	test("HubStageSchema.settle rests each ground group on y = 0 and leaves raised groups alone", function()
		local function group(bottom: number)
			return { parts = { { name = "A", cf = { x = 0, y = bottom + 1, z = 0 }, size = { 2, 2, 2 } } } }
		end
		local spec = { id = "t", groups = { group(0.31), group(0), group(0.005), group(2.4), group(-0.2) } }
		local settled = HubStageSchema.settle(spec)
		local bottoms = {}
		for _, g in settled.groups do
			table.insert(bottoms, g.parts[1].cf.y - 1)
		end
		check(math.abs(bottoms[1]) < 1e-9, "a floor 0.31 up is lowered onto the ground")
		check(math.abs(bottoms[2]) < 1e-9, "a floor on the ground stays")
		check(math.abs(bottoms[3] - 0.005) < 1e-9, "a sub-0.02 gap is left (below the settle floor)")
		check(math.abs(bottoms[4] - 2.4) < 1e-9, "a deliberately raised group (above maxSettle) stays")
		check(
			math.abs(bottoms[5] + 0.2) < 1e-9,
			"a group sunk below the ground is not lifted (the check reports it instead)"
		)
		eq(spec.groups[1].parts[1].cf.y, 1.31, "the input spec is not mutated")
		for _, factionId in { "horror", "fantasy", "scifi", "cartoon", "postapoc", "western", "cyberpunk" } do
			local real = loadModule(SHARED .. "HubStageSpecs/" .. factionId .. ".luau")
			for index, g in HubStageSchema.settle(real).groups do
				local lowest = math.huge
				for _, part in g.parts do
					lowest = math.min(lowest, part.cf.y - part.size[2] / 2)
				end
				check(
					lowest >= HubStageSchema.Ground.y - 0.01 and lowest < HubStageSchema.Ground.minSettle
						or lowest > HubStageSchema.Ground.maxSettle,
					`{factionId} group {index} settles onto the ground or is deliberately raised (lowest {lowest})`
				)
			end
		end
	end)

	test("hub island turf is flush with the terrain at every stage and stays on the flat plate", function()
		local hubBudget = luau.load(fs.readFile(GAME .. "/tools/hub_budget.luau"))("module")
		local mockWorld = roblox.Instance.new("Folder")
		local root = roblox.Instance.new("Folder")
		root.Name = "HubWorld"
		root.Parent = mockWorld
		local islands, setAttribute = hubBudget.islandGeometry(mockWorld, factions)
		for _, f in factions do
			local island = assert(islands:FindFirstChild(f.id), f.id)
			local layout = HubLayout.ByFaction[f.id]
			for stage = 1, 5 do
				setAttribute(island, "Stage", stage)
				local turf = assert(island:FindFirstChild("Turf", true), `{f.id} stage {stage} turf`)
				local top = turf.CFrame.Position.Y + turf.Size.X / 2 - layout.y
				check(
					top > 0 and top <= 0.05,
					`{f.id} stage {stage} turf top is {top} above the terrain (it buried the stage specs by up to 0.75)`
				)
				check(
					turf.Size.Y / 2 <= layout.flatRadius,
					`{f.id} stage {stage} turf radius {turf.Size.Y / 2} reaches past the flat plate`
				)
			end
		end
		mockWorld:Destroy()
	end)

	test("hub General Store shelves, crates and tools stand inside the store, not at the plaza origin", function()
		local FactionBooths = loadModule(GAME .. "/places/hub/src/server/FactionBooths.luau", buildEnv)
		local GeneralStore = loadModule(GAME .. "/places/hub/src/server/GeneralStore.luau", {
			Instance = roblox.Instance,
			Vector3 = roblox.Vector3,
			CFrame = roblox.CFrame,
			Color3 = roblox.Color3,
			Enum = roblox.Enum,
			UDim = roblox.UDim,
			UDim2 = roblox.UDim2,
			math = math,
			table = table,
			type = type,
			script = {
				Parent = {
					WaitForChild = function(_, _name: string)
						return FactionBooths
					end,
				},
			},
			require = function(_module: any)
				return FactionBooths
			end,
		})
		local root = roblox.Instance.new("Folder")
		GeneralStore.build(root)
		local store = HubLayout.Structures[10]
		local checked = 0
		for _, part in root:GetDescendants() do
			if part:IsA("BasePart") and (string.find(part.Name, "Shelf", 1, true) or part.Name == "Crate") then
				local p = part.CFrame.Position
				check(
					math.abs(p.X - store.x) <= store.hx and math.abs(p.Z - store.z) <= store.hz,
					`{part.Name} at ({p.X}, {p.Z}) is outside the store footprint`
				)
				checked += 1
			end
		end
		check(checked >= 6, `found the shelf parts (found {checked})`)
		root:Destroy()
	end)
end
