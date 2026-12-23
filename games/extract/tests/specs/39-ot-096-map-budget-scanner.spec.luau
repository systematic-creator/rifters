-- Tests: OT-096 map budget scanner
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local luau = _ExtractTestCtx.luau
	local process = _ExtractTestCtx.process
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	-- OT-096: build the actual map folders and independently exercise the same scanner.
	test("map budget: every raid map stays within the static mobile budget", function()
		local RaidMapBudget = luau.load(fs.readFile(GAME .. "/tools/map_budget.luau"))("module")
		local names = RaidMapBudget.discover()
		check(#names >= 3, "all three production maps discovered")
		for _, known in { "dust_creek", "forest_cabin", "slasher_town" } do
			check(table.find(names, known) ~= nil, "measure " .. known)
		end
		local rows, ok = RaidMapBudget.report()
		check(ok, rows)
		for _, name in names do
			check(string.find(rows, "| " .. name .. " |", 1, true) ~= nil, name .. " reported")
		end
	end)

	test("map budget: an over-budget fixture trips every hard and soft check", function()
		local RaidMapBudget = luau.load(fs.readFile(GAME .. "/tools/map_budget.luau"))("module")
		local limits = RaidMapBudget.limits
		local root = roblox.Instance.new("Folder")
		local function part(className: string): any
			local p = roblox.Instance.new(className)
			p.Size = roblox.Vector3.new(2, 2, 2)
			p.Anchored = true
			p.Parent = root
			return p
		end
		for i = 1, limits.parts + 1 do
			local p = part("Part")
			if i <= limits.transparent + 1 then
				p.Transparency = 0.5
			end
			if i <= limits.neon + 1 then
				p.Material = roblox.Enum.Material.Neon
			end
		end
		local loose = part("Part")
		loose.Anchored = false
		local low = part("Part")
		low.Size = roblox.Vector3.new(2, 4, 2)
		low.CFrame = roblox.CFrame.new(0, -49, 0) -- center is fine; the extent reaches -51
		local long = part("Part")
		long.Size = roblox.Vector3.new(2, 2, 40)
		long.CFrame = roblox.CFrame.new(50, 0, 0) * roblox.CFrame.Angles(0, math.pi / 2, 0)
		for i = 1, limits.lights + 1 do
			local light = roblox.Instance.new(({ "PointLight", "SpotLight", "SurfaceLight" })[(i - 1) % 3 + 1])
			light.Parent = low
		end
		roblox.Instance.new("ParticleEmitter").Parent = low
		part("UnionOperation")
		part("MeshPart")
		local mapIconCatalog = loadModule(SHARED .. "UiIcons.luau")
		local image = assert(mapIconCatalog.imageFor("tab_stash"), "existing recorded icon")
		local decal = roblox.Instance.new("Decal")
		decal.Texture = image
		decal.Parent = low
		local value = roblox.Instance.new("StringValue")
		value.Value = image
		value.Parent = root

		local s = RaidMapBudget.measure(root, { x = 100, z = 100 })
		root:Destroy()
		eq(s.lights, s.pointLights + s.spotLights + s.surfaceLights, "lights by class")
		check(s.pointLights > 0 and s.spotLights > 0 and s.surfaceLights > 0, "all light classes counted")
		eq(s.emitters, 1, "one emitter, report-only")
		eq(s.meshes, 1, "one MeshPart, report-only")
		eq(s.unions, 1, "one union")
		eq(s.outside, 1, "rotated extent crosses the documented apron")
		eq(s.minY, -51, "lowest surface, not center")
		check(s.assets >= 2, "recognizes asset references on a decal and general string property")
		local failures = table.concat(RaidMapBudget.violations(s), "\n")
		for _, category in
			{
				"parts ",
				"lights ",
				"transparent ",
				"neon ",
				"unanchored ",
				"unions ",
				"asset references ",
				"lowest Y ",
				"outside map bounds ",
			}
		do
			check(string.find(failures, category, 1, true) ~= nil, category .. " violation was reported")
		end
	end)

	test("map budget: a new map directory is picked up and a failing report returns false", function()
		local RaidMapBudget = luau.load(fs.readFile(GAME .. "/tools/map_budget.luau"))("module")
		local temp = process.env.TMPDIR or process.env.TEMP or "."
		local root = temp .. "/extract-budget-" .. os.time() .. "-" .. math.floor(os.clock() * 1e6)
		fs.writeDir(root)
		local ok, err = pcall(function()
			fs.writeFile(root .. "/README.md", "not a map")
			local dirsBefore = RaidMapBudget.discover(root)
			eq(#dirsBefore, 0, "files are not map folders")
			local dir = root .. "/new_raid/src/map"
			fs.writeDir(dir)
			fs.writeFile(dir .. "/Manifest.luau", "--!strict\nreturn { id = 'new_raid', size = { x = 100, z = 100 } }")
			fs.writeFile(
				dir .. "/Build.luau",
				[[--!strict
	return function(parent)
		local p = Instance.new("Part")
		p.Anchored = false
		p.Parent = parent
	end
	]]
			)
			local dirsAfter = RaidMapBudget.discover(root)
			eq(#dirsAfter, 1, "new directory discovered")
			eq(dirsAfter[1], "new_raid", "no hard-coded map list")
			local report, fixturePasses = RaidMapBudget.report(root)
			check(
				not fixturePasses and string.find(report, "unanchored 1 > 0", 1, true) ~= nil,
				"bad map fails the same check used by the CLI"
			)
		end)
		fs.removeDir(root)
		check(ok, tostring(err))
	end)
end
