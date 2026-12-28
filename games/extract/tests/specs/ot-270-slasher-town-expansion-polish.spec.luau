-- Tests: OT-270 Slasher Town expansion (400 to 500 studs) and outer-ring polish.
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

	print("ot-270 Slasher Town expansion")

	local SIZE, CORE = 500, 400
	local src = MAPS_DIR .. "/slasher_town/src/map/"
	local manifest = loadModule(src .. "Manifest.luau")
	local function build()
		local scene = roblox.Instance.new("Folder")
		loadModule(src .. "Build.luau", buildEnv)(scene, manifest)
		return scene
	end
	local function tagged(scene, tag: string)
		local out = {}
		for _, m in scene:GetDescendants() do
			if m:IsA("BasePart") and m:HasTag(tag) then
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

	test("ot-270: the manifest and the region footprint are 500 x 500", function()
		-- OT-334: the map size covers Slasher Town and Forest Cabin side by side (x -250 to 670).
		eq(manifest.size.x, 1340, "manifest x")
		eq(manifest.size.z, SIZE, "manifest z")
		eq(#manifest.regions, 2, "two regions after the Forest Cabin join")
		eq(manifest.regions[1].id, "slasher_town", "region id unchanged")
		eq(`{manifest.regions[1].size[1]}x{manifest.regions[1].size[2]}`, "500x500", "region size")
		local scene = build()
		eq(scene.World.Ground.Size.X, SIZE, "ground x")
		eq(scene.World.Ground.Size.Z, SIZE, "ground z")
		local walls = 0
		for _, part in scene.World:GetChildren() do
			if part.Name == "Boundary" then
				walls += 1
				local p = part.CFrame.Position
				check(
					math.abs(math.abs(p.X) - SIZE / 2) < 0.01 or math.abs(math.abs(p.Z) - SIZE / 2) < 0.01,
					"wall on the new edge"
				)
				check(math.abs(part.Transparency - 0.6) < 1e-3, "the boundary keeps its look")
			end
		end
		eq(walls, 5, "four boundary walls, the east one split by the road opening (OT-334)")
		scene:Destroy()
	end)

	test("ot-270: the town core is unchanged and every contract marker keeps its place", function()
		local scene = build()
		-- The core keeps its original part counts (it is built at the old 400 size).
		eq(count(scene.World.Cornfield), 176, "cornfield rows unchanged")
		eq(
			count(scene.World["Town Dressing"]),
			1269,
			"town dressing unchanged apart from 32 buried gate-post picket parts (OT-334)"
		)
		eq(count(scene.World.Houses), 368, "houses unchanged")
		eq(count(scene.World.Carnival), 80, "carnival unchanged")
		local extracts = tagged(scene, "EX_Extract")
		eq(#extracts, 5, "five extracts (3 in town + 2 in Forest Cabin)")
		check(near(extracts, 190, 0, "ExtractName", "Town Limits"), "Town Limits")
		check(near(extracts, -178, -164, "ExtractName", "Cornfield Truck"), "Cornfield Truck")
		check(near(extracts, 190, 120, "ExtractName", "Carnival Back Gate"), "Carnival Back Gate")
		local rifts = tagged(scene, "EX_RiftPoint")
		eq(#rifts, 5, "five rift points (3 in town + 2 in Forest Cabin)")
		check(near(rifts, 30, -180, "RiftId", "elm_bus_stop"), "Elm Bus Stop")
		check(near(rifts, -130, -30, "RiftId", "cornfield_road"), "Cornfield Road")
		check(near(rifts, 150, -85, "RiftId", "carnival_lane"), "Carnival Lane")
		local loot = tagged(scene, "EX_LootSpawn")
		eq(#loot, 51, "fifty-one loot spots (38 in town + 13 in Forest Cabin)")
		for _, l in
			{
				{ -102.50, 39.20 },
				{ -104.00, -38.00 },
				{ -116.00, 38.00 },
				{ -117.50, -39.20 },
				{ -144.00, -60.00 },
				{ -144.00, 42.00 },
				{ -178.00, -166.00 },
				{ -40.00, 89.00 },
				{ -41.20, 102.50 },
				{ -52.50, 39.20 },
				{ -52.55, -120.25 },
				{ -52.80, -104.82 },
				{ -55.50, -44.00 },
				{ -64.50, -35.00 },
				{ -66.00, 38.00 },
				{ -72.00, -31.25 },
				{ -87.75, 120.20 },
				{ -90.10, 124.90 },
				{ 111.20, -33.30 },
				{ 112.00, -44.00 },
				{ 114.00, 38.00 },
				{ 125.00, 96.00 },
				{ 127.50, 40.55 },
				{ 131.50, -47.80 },
				{ 140.00, 64.00 },
				{ 155.00, 91.00 },
				{ 165.00, 174.00 },
				{ 177.00, 156.00 },
				{ 180.00, 131.00 },
				{ 40.00, 101.00 },
				{ 40.00, 146.00 },
				{ 41.20, 87.50 },
				{ 42.55, 132.50 },
				{ 52.50, -39.20 },
				{ 63.80, 52.25 },
				{ 66.00, -38.00 },
				{ 68.00, 45.00 },
				{ 77.50, 52.25 },
			}
		do
			check(near(loot, l[1], l[2]), `loot spot at {l[1]}, {l[2]}`)
		end
		eq(#tagged(scene, "EX_RaidSpawn"), 5, "five raid spawns (3 in town + 2 in Forest Cabin)")
		eq(#tagged(scene, "EX_KillerSpawn"), 6, "six killer spawns (4 in town + 2 in Forest Cabin)")
		eq(#tagged(scene, "EX_MobSpawn"), 24, "mob markers unchanged (the rebalance is OT-273), plus Forest Cabin's 10")
		eq(#tagged(scene, "EX_PatrolPoint"), 41, "patrol points unchanged (28 in town + 13 in Forest Cabin)")
		check(#tagged(scene, "EX_Door") >= 8, "doors kept")
		scene:Destroy()
	end)

	test("ot-270: the outer ring has three points of interest on walkable lanes", function()
		local scene = build()
		local ring = assert(scene.World:FindFirstChild("Outer Ring"), "Outer Ring built")
		local lanes = {}
		for _, strip in ring.Lanes:GetChildren() do
			if strip:GetAttribute("LaneStart") then
				lanes[strip.Name] = lanes[strip.Name] or {}
				table.insert(lanes[strip.Name], strip)
			end
		end
		local want = {
			["Last Stop Gas"] = "County Road",
			["Old Drive-In"] = "Drive-In Lane",
			["Water Tower"] = "Water Tower Lane",
		}
		local found = 0
		for _, f in ring:GetChildren() do
			local name = f:GetAttribute("PointOfInterest")
			if name then
				found += 1
				local lane = assert(want[name], "an expected point of interest: " .. tostring(name))
				local c = f:GetAttribute("Centre")
				check(math.max(math.abs(c.X), math.abs(c.Z)) > CORE / 2, name .. " is in the outer ring")
				check(math.max(math.abs(c.X), math.abs(c.Z)) < SIZE / 2 - 15, name .. " clears the boundary")
				check(count(f) >= 12, name .. " has real detail")
				local closest = math.huge
				for _, s in assert(lanes[lane], lane .. " exists") do
					-- Distance from the centre to the lane's edge (beside it or at its end).
					local a, b = s:GetAttribute("LaneStart"), s:GetAttribute("LaneEnd")
					local d = b - a
					local k = math.clamp(((c.X - a.X) * d.X + (c.Z - a.Z) * d.Z) / (d.X * d.X + d.Z * d.Z), 0, 1)
					closest = math.min(
						closest,
						math.sqrt((c.X - a.X - k * d.X) ^ 2 + (c.Z - a.Z - k * d.Z) ^ 2)
							- s:GetAttribute("LaneWidth") / 2
					)
				end
				check(closest <= 25, `{lane} reaches {name} ({closest})`)
			end
		end
		eq(found, 3, "three points of interest")
		-- Each lane leaves from the existing street grid: Main Street's east end, and Elm
		-- Street's north and south ends.
		local starts =
			{ ["County Road"] = { 200, 0 }, ["Drive-In Lane"] = { 0, 150 }, ["Water Tower Lane"] = { 0, -190 } }
		for name, at in starts do
			local first = false
			for _, s in lanes[name] do
				local a = s:GetAttribute("LaneStart")
				first = first or (math.abs(a.X - at[1]) < 0.01 and math.abs(a.Z - at[2]) < 0.01)
			end
			check(first, name .. " leaves from the street grid")
		end
		-- Walk every lane: nothing solid stands at waist or head height across its width.
		local blockers = {}
		for _, body in scene.World:GetDescendants() do
			if body:IsA("BasePart") and body.CanCollide and body.Name ~= "Ground" then
				table.insert(blockers, body)
			end
		end
		for name, strips in lanes do
			for _, s in strips do
				local a, b, width = s:GetAttribute("LaneStart"), s:GetAttribute("LaneEnd"), s:GetAttribute("LaneWidth")
				local delta = b - a
				local normal = roblox.Vector3.new(-delta.Z, 0, delta.X).Unit
				local steps = math.ceil(delta.Magnitude / 2)
				for step = 0, steps do
					for _, offset in { -(width / 2 - 2), 0, width / 2 - 2 } do
						local p = a:Lerp(b, step / steps) + normal * offset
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
		end
		-- The ring is dressed, opaque and textured, with no lights, Neon or decals.
		check(count(ring["Ring Dressing"]) >= 150, "the band is dressed, not empty")
		for _, p in ring:GetDescendants() do
			if p:IsA("BasePart") then
				check(p.Material ~= roblox.Enum.Material.Neon, p.Name .. " is not Neon")
				check(p.Material ~= roblox.Enum.Material.Plastic, p.Name .. " uses a textured material")
				check(p.Material ~= roblox.Enum.Material.SmoothPlastic, p.Name .. " is not plain SmoothPlastic")
				eq(p.Transparency, 0, p.Name .. " is opaque")
				eq(#p:GetChildren(), 0, p.Name .. " carries no light or decal")
				local at = p.CFrame.Position
				check(math.abs(at.X) < SIZE / 2 and math.abs(at.Z) < SIZE / 2, p.Name .. " inside the footprint")
			end
		end
		scene:Destroy()
	end)

	test("ot-270: the larger map stays within the map budget with no new lights, Neon or transparency", function()
		local RaidMapBudget = luau.load(fs.readFile(GAME .. "/tools/map_budget.luau"))("module")
		local stats = RaidMapBudget.build("slasher_town")
		eq(#RaidMapBudget.violations(stats), 0, "no budget violation")
		check(stats.parts <= 4999, "under the 4,999 part cap with Forest Cabin joined: " .. stats.parts)
		-- OT-334: Forest Cabin adds its campfire light and 2 Neon parts; hidden point markers are opaque.
		eq(stats.lights, 19, "no new lights beyond the Forest Cabin campfire")
		eq(stats.neon, 29, "no new Neon beyond Forest Cabin's 2")
		eq(stats.transparent, 48, "joined map transparent parts after the hidden markers are built opaque")
	end)
end
