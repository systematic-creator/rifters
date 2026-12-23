-- Tests: OT-271 Dust Creek (Rust Lands) expansion (480 x 360 to 600 x 450) and outer-ring polish.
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

	print("ot-271 Dust Creek expansion")

	local SX, SZ, CX, CZ = 600, 450, 480, 360
	local src = MAPS_DIR .. "/dust_creek/src/map/"
	local manifest = loadModule(src .. "Manifest.luau")
	local function build()
		local scene = roblox.Instance.new("Folder")
		loadModule(src .. "Build.luau", buildEnv)(scene, manifest)
		return scene
	end
	local function tagged(scene, tag: string)
		local out = {}
		for _, m in scene:GetDescendants() do
			-- OT-144: Dust Creek's own markers only; Rust Junction lives under Regions/rust_junction.
			if m:IsA("BasePart") and m:HasTag(tag) and m:FindFirstAncestor("rust_junction") == nil then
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
	local function count(folder: Instance): number
		local n = 0
		for _, p in folder:GetDescendants() do
			n += if p:IsA("BasePart") then 1 else 0
		end
		return n
	end

	test("ot-271: the manifest, the region and the ground are 600 x 450, with the bluffs on the new edge", function()
		-- OT-144: the map footprint (manifest size) now also covers Rust Junction, east of Dust
		-- Creek; Dust Creek's own region, ground, ridges and bluffs stay 600 x 450.
		eq(manifest.size.x, 1480, "manifest x")
		eq(manifest.size.z, SZ, "manifest z")
		eq(#manifest.regions, 2, "still one region")
		eq(manifest.regions[1].id, "dust_creek", "region id unchanged")
		eq(`{manifest.regions[1].size[1]}x{manifest.regions[1].size[2]}`, "600x450", "region size")
		local scene = build()
		local flats = scene:FindFirstChild("Dust Flats")
		local ground = flats.Ground
		eq(ground.Size.X, SX, "ground x")
		eq(ground.Size.Z, SZ, "ground z")
		local ridges, rim, edge = 0, 0, 0
		for _, p in flats:GetChildren() do
			local at = p.CFrame.Position
			if p.Name == "Ridge Boundary" then
				ridges += 1
				check(
					math.abs(math.abs(at.X) - (SX / 2 - 2)) < 0.01 or math.abs(math.abs(at.Z) - (SZ / 2 - 2)) < 0.01,
					"ridge on the new edge"
				)
			elseif p.Name == "Rim Bluff" then
				rim += 1
				check(math.abs(math.abs(at.Z) - (SZ / 2 - 8)) < 0.01, "rim bluff along the new north and south edges")
			elseif p.Name == "Edge Bluff" then
				edge += 1
				check(math.abs(math.abs(at.X) - (SX / 2 - 9)) < 0.01, "edge bluff along the new east and west edges")
			end
		end
		eq(ridges, 4, "four ridge boundaries")
		eq(rim, 96, "the same 96 rim bluffs")
		eq(edge, 64, "the same 64 edge bluffs")
		scene:Destroy()
	end)

	test("ot-271: the town is unchanged and every contract marker keeps its place", function()
		local scene = build()
		for name, n in
			{
				["Western Dressing"] = 538,
				Saloon = 198,
				Bank = 155,
				["Mine Entrance"] = 159,
				Streets = 234,
				Extractions = 53,
			}
		do
			eq(count(scene:FindFirstChild(name)), n, name .. " unchanged")
		end
		local extracts = tagged(scene, "EX_Extract")
		eq(#extracts, 3, "three extracts")
		check(near(extracts, 196, 124, "ExtractName", "Mule Trail"), "Mule Trail")
		check(near(extracts, 197, -40, "ExtractName", "Rail Handcar"), "Rail Handcar")
		check(near(extracts, 16, -42, "ExtractName", "Stagecoach"), "Stagecoach")
		local rifts = tagged(scene, "EX_RiftPoint")
		eq(#rifts, 4, "four rift points")
		check(near(rifts, 146, -132, "RiftId", "rail_siding"), "Rail Siding")
		check(near(rifts, -36, -145, "RiftId", "south_track"), "South Track")
		check(near(rifts, -198, -116, "RiftId", "sheriff_yard"), "Sheriff Yard")
		check(near(rifts, -198, 112, "RiftId", "west_ridge"), "West Ridge")
		local loot = tagged(scene, "EX_LootSpawn")
		eq(#loot, 20, "twenty loot spots")
		for _, l in
			{
				{ -106.00, 62.20 },
				{ -110.00, -63.00 },
				{ -120.00, 39.60 },
				{ -139.00, 98.50 },
				{ -158.00, 87.00 },
				{ -48.00, 110.30 },
				{ -53.30, 14.50 },
				{ -55.80, 36.40 },
				{ -63.80, 35.55 },
				{ -78.20, 15.00 },
				{ -95.00, -48.00 },
				{ 115.60, 137.00 },
				{ 129.00, -22.30 },
				{ 134.90, 147.30 },
				{ 140.00, -34.00 },
				{ 142.00, -18.00 },
				{ 158.50, -17.30 },
				{ 32.00, -62.55 },
				{ 35.60, 45.00 },
				{ 54.00, 57.60 },
			}
		do
			check(near(loot, l[1], l[2]), `loot spot at {l[1]}, {l[2]}`)
		end
		eq(#tagged(scene, "EX_RaidSpawn"), 4, "four raid spawns")
		eq(#tagged(scene, "EX_KillerSpawn"), 2, "two killer spawns")
		eq(#tagged(scene, "EX_MobSpawn"), 9, "mob markers unchanged (the rebalance is OT-274)")
		eq(#tagged(scene, "EX_PatrolPoint"), 8, "patrol points unchanged")
		eq(#tagged(scene, "EX_Door"), 11, "doors unchanged")
		scene:Destroy()
	end)

	test("ot-271: the outer ring has three points of interest on walkable roads", function()
		local scene = build()
		local ring = assert(scene:FindFirstChild("Outer Ring"), "Outer Ring built")
		local roads = {}
		for _, strip in ring["Ring Trails"]:GetChildren() do
			if strip:GetAttribute("RingRoad") then
				roads[strip.Name] = strip
			end
		end
		local want = {
			["Pumpjack Claim"] = "Claim Spur",
			["Wagon Wreck Camp"] = "Wreck Trail",
			["Telegraph Relay"] = "Telegraph Trail",
		}
		local found = 0
		for _, m in ring:GetChildren() do
			local name = m:GetAttribute("PointOfInterest")
			if name then
				found += 1
				local c = m:GetAttribute("Centre")
				check(math.abs(c.X) > CX / 2 or math.abs(c.Z) > CZ / 2, name .. " is in the outer ring")
				check(math.abs(c.X) < SX / 2 - 15 and math.abs(c.Z) < SZ / 2 - 15, name .. " clears the edge")
				check(count(m) >= 12, name .. " has real detail")
				local road = assert(roads[want[name]], "a road to " .. name)
				local half = road.Size / 2
				local dx = math.max(0, math.abs(c.X - road.CFrame.Position.X) - half.X)
				local dz = math.max(0, math.abs(c.Z - road.CFrame.Position.Z) - half.Z)
				check(math.sqrt(dx * dx + dz * dz) <= 16, want[name] .. " reaches " .. name)
			end
		end
		eq(found, 3, "three points of interest")
		-- The roads join the old network: the Claim Road meets Main Street's east end and the
		-- Claim Spur; the trails meet the South Track and the Ore Road.
		local function spans(part, axis: string, from: number, to: number): boolean
			local at, half = part.CFrame.Position, part.Size / 2
			return at[axis] - half[axis] <= from and at[axis] + half[axis] >= to
		end
		check(spans(roads["Claim Road"], "X", 221, 262), "Claim Road runs from Main Street's end to the spur")
		check(spans(roads["Wreck Trail"], "Z", -188, -117), "Wreck Trail reaches the South Track")
		check(spans(roads["Telegraph Trail"], "Z", 118, 194), "Telegraph Trail leaves the Ore Road's end")
		-- Walk every road: nothing solid stands at waist or head height across its width.
		local blockers = {}
		for _, body in scene:GetDescendants() do
			if body:IsA("BasePart") and body.CanCollide and body.Name ~= "Ground" then
				table.insert(blockers, body)
			end
		end
		for name, road in roads do
			local at, half = road.CFrame.Position, road.Size / 2
			local long = if half.X > half.Z then "X" else "Z"
			local across = half[if long == "X" then "Z" else "X"] - 2
			local steps = math.ceil(half[long])
			for step = 0, steps do
				local t = -half[long] + 2 * half[long] * step / steps
				for _, off in { -across, 0, across } do
					local p = if long == "X"
						then roblox.Vector3.new(at.X + t, 0, at.Z + off)
						else roblox.Vector3.new(at.X + off, 0, at.Z + t)
					for _, body in blockers do
						local h = body.Size / 2
						for _, y in { 1.1, 3.7 } do
							local q = body.CFrame:PointToObjectSpace(roblox.Vector3.new(p.X, y, p.Z))
							check(
								not (math.abs(q.X) < h.X and math.abs(q.Y) < h.Y and math.abs(q.Z) < h.Z),
								`{name} blocked by {body.Name} at {p}`
							)
						end
					end
				end
			end
		end
		-- The ring is dressed, opaque and textured, with no lights, Neon or decals.
		check(count(ring["Ring Dressing"]) >= 150, "the band is dressed, not empty")
		check(count(ring["Telegraph Line"]) >= 30, "a telegraph line")
		for _, p in ring:GetDescendants() do
			if p:IsA("BasePart") then
				check(p.Material ~= roblox.Enum.Material.Neon, p.Name .. " is not Neon")
				check(p.Material ~= roblox.Enum.Material.Plastic, p.Name .. " uses a textured material")
				check(p.Material ~= roblox.Enum.Material.SmoothPlastic, p.Name .. " is not plain SmoothPlastic")
				eq(p.Transparency, 0, p.Name .. " is opaque")
				eq(#p:GetChildren(), 0, p.Name .. " carries no light or decal")
				local at = p.CFrame.Position
				check(math.abs(at.X) < SX / 2 and math.abs(at.Z) < SZ / 2, p.Name .. " inside the footprint")
			end
		end
		scene:Destroy()
	end)

	test("ot-271: the larger map stays within the map budget with no new lights, Neon or transparency", function()
		local RaidMapBudget = luau.load(fs.readFile(GAME .. "/tools/map_budget.luau"))("module")
		-- OT-144: Dust Creek's own region row (its parts plus shared parts), not the whole map,
		-- which now also holds Rust Junction.
		local map, builtManifest = RaidMapBudget.buildMap("dust_creek")
		local stats = RaidMapBudget.build("dust_creek")
		for _, row in RaidMapBudget.regions(map, builtManifest) do
			if row.id == "dust_creek" then
				stats = table.clone(stats)
				stats.parts, stats.lights = row.stats.parts, row.stats.lights
				stats.neon, stats.transparent = row.stats.neon, row.stats.transparent
			end
		end
		map:Destroy()
		eq(#RaidMapBudget.violations(stats), 0, "no budget violation")
		check(stats.parts <= 3300, "within the expansion allowance: " .. stats.parts)
		eq(stats.lights, 10, "no new lights")
		eq(stats.neon, 10, "no new Neon")
		eq(stats.transparent, 52, "no new transparent parts")
	end)
end
