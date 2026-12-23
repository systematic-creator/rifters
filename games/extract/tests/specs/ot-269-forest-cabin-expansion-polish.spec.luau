-- Tests: OT-269 Forest Cabin expansion (320 to 420 studs) and outer-ring polish.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local MAPS_DIR = GAME .. "/places/maps"
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local luau = _ExtractTestCtx.luau
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	print("ot-269 Forest Cabin expansion")

	local SIZE, CORE = 420, 320
	local src = MAPS_DIR .. "/forest_cabin/src/map/"
	local manifest = loadModule(src .. "Manifest.luau")
	local function build()
		local scene = roblox.Instance.new("Folder")
		loadModule(src .. "Build.luau", buildEnv)(scene, manifest)
		return scene
	end
	local function tagged(scene, tag: string)
		local out = {}
		for _, m in scene.Markers:GetChildren() do
			if m:HasTag(tag) then
				table.insert(out, m)
			end
		end
		return out
	end
	local function near(list, x: number, z: number, attr: string?, value: any?): boolean
		for _, m in list do
			local p = m.CFrame.Position
			if math.abs(p.X - x) < 0.05 and math.abs(p.Z - z) < 0.05 then
				return attr == nil or m:GetAttribute(attr) == value
			end
		end
		return false
	end

	test("ot-269: the manifest and the region footprint are 420 x 420", function()
		eq(manifest.size.x, SIZE, "manifest x")
		eq(manifest.size.z, SIZE, "manifest z")
		eq(#manifest.regions, 1, "still one region")
		eq(manifest.regions[1].id, "forest_cabin", "region id unchanged")
		eq(`{manifest.regions[1].size[1]}x{manifest.regions[1].size[2]}`, "420x420", "region size")
		local scene = build()
		local ground = scene.World.Ground
		eq(ground.Size.X, SIZE, "ground x")
		eq(ground.Size.Z, SIZE, "ground z")
		local walls = 0
		for _, part in scene.World:GetChildren() do
			if part.Name == "Boundary" then
				walls += 1
				local p = part.CFrame.Position
				check(
					math.abs(math.abs(p.X) - SIZE / 2) < 0.01 or math.abs(math.abs(p.Z) - SIZE / 2) < 0.01,
					"wall on the new edge"
				)
			end
		end
		eq(walls, 4, "four boundary walls")
		for _, part in scene:GetDescendants() do
			if part:IsA("BasePart") and part.Name ~= "Boundary" and part.Name ~= "Ground" then
				local p = part.CFrame.Position
				check(math.abs(p.X) < SIZE / 2 and math.abs(p.Z) < SIZE / 2, part.Name .. " inside the footprint")
			end
		end
		scene:Destroy()
	end)

	test("ot-269: every existing extract, rift point and loot spot keeps its place", function()
		local scene = build()
		local extracts = tagged(scene, "EX_Extract")
		eq(#extracts, 2, "two extracts")
		check(near(extracts, 107, 125, "ExtractName", "Logging Truck"), "Logging Truck")
		check(near(extracts, 150, -120, "ExtractName", "Old Bridge"), "Old Bridge")
		local rifts = tagged(scene, "EX_RiftPoint")
		eq(#rifts, 2, "two rift points")
		check(near(rifts, -120, -130, "RiftId", "southwest_trail"), "Southwest Trail")
		check(near(rifts, -132, 100, "RiftId", "northwest_clearing"), "North-West Clearing")
		local loot = tagged(scene, "EX_LootSpawn")
		eq(#loot, 13, "thirteen loot spots")
		for _, l in
			{
				{ -7.4, 7 },
				{ -12, 1.5 },
				{ 12.75, 6 },
				{ 8, 19.15 },
				{ -24.1, -20.4 },
				{ -32, -20 },
				{ 40.05, -31.8 },
				{ 43.95, -31.8 },
				{ -60, 40 },
				{ 67, 89.4 },
				{ -100, 110 },
				{ 52, -98.6 },
				{ -140, 21.2 },
			}
		do
			check(near(loot, l[1], l[2]), `loot spot at {l[1]}, {l[2]}`)
		end
		eq(#tagged(scene, "EX_RaidSpawn"), 2, "two raid spawns")
		eq(#tagged(scene, "EX_KillerSpawn"), 2, "two killer spawns")
		eq(#tagged(scene, "EX_MobSpawn"), 10, "mob markers unchanged (the rebalance is OT-272)")
		eq(#tagged(scene, "EX_PatrolPoint"), 13, "patrol points unchanged")
		scene:Destroy()
	end)

	test("ot-269: the outer ring has three points of interest joined to the trails", function()
		local scene = build()
		local outer = assert(scene.World:FindFirstChild("Outer Land"), "Outer Land built")
		local trails = {}
		for _, strip in scene.World.Trails:GetChildren() do
			trails[strip.Name] = trails[strip.Name] or {}
			table.insert(trails[strip.Name], strip)
		end
		local want = {
			["Standing Stones"] = "StoneCircleTrail",
			["Charcoal Kilns"] = "KilnsTrail",
			["Sawmill Ruin"] = "SawmillTrail",
		}
		local found = 0
		for _, f in outer:GetChildren() do
			local name = f:GetAttribute("PointOfInterest")
			if name then
				found += 1
				local trail = assert(want[name], "an expected point of interest: " .. tostring(name))
				local c = f:GetAttribute("Centre")
				check(math.max(math.abs(c.X), math.abs(c.Z)) > CORE / 2, name .. " is in the outer ring")
				check(math.max(math.abs(c.X), math.abs(c.Z)) < SIZE / 2 - 15, name .. " clears the boundary")
				check(#f:GetChildren() >= 12, name .. " has real detail")
				local strips = assert(trails[trail], trail .. " exists")
				local closest = math.huge
				for _, s in strips do
					local e = s:GetAttribute("TrailEnd")
					closest =
						math.min(closest, (roblox.Vector3.new(e.X, 0, e.Z) - roblox.Vector3.new(c.X, 0, c.Z)).Magnitude)
				end
				check(closest <= 16, `{trail} reaches {name} ({closest})`)
			end
		end
		eq(found, 3, "three points of interest")
		-- Each spur starts on a point of the original network.
		local starts = { StoneCircleTrail = { 96, 108 }, KilnsTrail = { -65, -72 }, SawmillTrail = { -86, -98 } }
		for name, at in starts do
			local first = false
			for _, s in trails[name] do
				local a = s:GetAttribute("TrailStart")
				first = first or (math.abs(a.X - at[1]) < 0.01 and math.abs(a.Z - at[2]) < 0.01)
			end
			check(first, name .. " leaves from the existing network")
		end
		local furniture = assert(outer:FindFirstChild("Trail Furniture"), "trail furniture")
		local signs, lanterns = 0, 0
		for _, p in furniture:GetChildren() do
			signs += if p.Name == "Sign Board" then 1 else 0
			lanterns += if p.Name == "Lantern Glass" then 1 else 0
		end
		eq(signs, 3, "a fingerpost on each spur")
		check(lanterns >= 6, "lantern posts along the spurs")
		for _, p in outer:GetDescendants() do
			if p:IsA("BasePart") then
				check(p.Material ~= roblox.Enum.Material.Neon, p.Name .. " is not Neon")
				eq(p.Transparency, 0, p.Name .. " is opaque")
				check(p.Material ~= roblox.Enum.Material.Plastic, p.Name .. " uses a textured material")
				eq(#p:GetChildren(), 0, p.Name .. " carries no light or decal")
			end
		end
		local ring = 0
		for _, p in scene.World.ForestDressing:GetChildren() do
			local at = p.CFrame.Position
			if math.max(math.abs(at.X), math.abs(at.Z)) > CORE / 2 then
				ring += 1
			end
		end
		check(ring >= 200, "the outer ring is dressed, not empty: " .. ring)
		scene:Destroy()
	end)

	test("ot-269: the larger map stays within the map budget", function()
		local RaidMapBudget = luau.load(fs.readFile(GAME .. "/tools/map_budget.luau"))("module")
		local stats = RaidMapBudget.build("forest_cabin")
		eq(#RaidMapBudget.violations(stats), 0, "no budget violation")
		check(stats.parts <= 2500, "parts within the expansion allowance: " .. stats.parts)
		eq(stats.lights, 1, "the campfire is still the only light")
		eq(stats.neon, 2, "no new Neon")
		eq(stats.transparent, 49, "no new transparent parts")
		-- OT-101's whole-scene cap (spec 42) holds with headroom.
		local scene = build()
		local count = 0
		for _, p in scene:GetDescendants() do
			count += if p:IsA("BasePart") then 1 else 0
		end
		check(count <= 2527, "within OT-101's static map cap: " .. count)
		scene:Destroy()
	end)
end
