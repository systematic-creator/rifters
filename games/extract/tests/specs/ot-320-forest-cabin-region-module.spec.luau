--!strict
-- OT-320: Forest Cabin as a standalone region builder module under Slasher Town
-- (Lantern's Rest Part 1). The region is not joined into the live map yet, so this
-- spec loads the module directly, as the OT-144 spec does for Rust Junction, and
-- compares it against the untouched forest_cabin place build.
return function(_ExtractTestCtx: any)
	local ctx = _ExtractTestCtx
	local GAME = ctx.GAME
	local test, check, eq = ctx.test, ctx.check, ctx.eq

	local TAGS = {
		"EX_LootSpawn",
		"EX_Extract",
		"EX_RiftPoint",
		"EX_KillerSpawn",
		"EX_MobSpawn",
		"EX_RaidSpawn",
		"EX_PatrolPoint",
		"EX_Hazard",
		"EX_QuestZone",
		"EX_QuestItem",
	}

	local function statsIn(root: Instance): { [string]: number }
		local stats: { [string]: number } = { parts = 0, lights = 0, transparent = 0, neon = 0 }
		for _, inst in root:GetDescendants() do
			if inst:IsA("BasePart") then
				stats.parts += 1
				stats.transparent += if inst.Transparency > 0 then 1 else 0
				stats.neon += if inst.Material == ctx.roblox.Enum.Material.Neon then 1 else 0
			elseif inst:IsA("Light") then
				stats.lights += 1
			end
			for _, tag in TAGS do
				if inst:HasTag(tag) then
					stats[tag] = (stats[tag] or 0) + 1
				end
			end
		end
		return stats
	end

	-- Sorted (x, z) positions of every marker with `tag`, relative to `origin`.
	local function markerSpots(root: Instance, tag: string, origin: any): { { number } }
		local spots: { { number } } = {}
		for _, inst in root:GetDescendants() do
			if inst:IsA("BasePart") and inst:HasTag(tag) then
				local p = inst.CFrame.Position
				table.insert(spots, { p.X - origin.X, p.Z - origin.Z })
			end
		end
		table.sort(spots, function(a: { number }, b: { number }): boolean
			if a[1] ~= b[1] then
				return a[1] < b[1]
			end
			return a[2] < b[2]
		end)
		return spots
	end

	local function findNamed(root: Instance, name: string): Instance?
		for _, inst in root:GetDescendants() do
			if inst.Name == name then
				return inst
			end
		end
		return nil
	end

	local function buildOld(): Instance
		local manifest = ctx.loadModule(GAME .. "/places/maps/forest_cabin/src/map/Manifest.luau")
		local build = ctx.loadModule(GAME .. "/places/maps/forest_cabin/src/map/Build.luau", ctx.buildEnv)
		local root = ctx.roblox.Instance.new("Folder")
		build(root, manifest)
		return root
	end

	local function buildRegion(origin: any): (Instance, Instance)
		local build =
			ctx.loadModule(GAME .. "/places/maps/slasher_town/src/map/regions/forest_cabin.luau", ctx.buildEnv)
		local root = ctx.roblox.Instance.new("Folder")
		build(root, origin, nil)
		local regions = root:FindFirstChild("Regions")
		check(regions ~= nil, "Regions folder")
		local region = regions and regions:FindFirstChild("forest_cabin")
		check(region ~= nil, "Regions/forest_cabin")
		return root, region :: Instance
	end

	test("OT-320 Forest Cabin region builds at a non-zero origin and matches the old build", function()
		local origin = ctx.roblox.Vector3.new(1000, 0, -777)
		local zero = ctx.roblox.Vector3.new(0, 0, 0)
		local oldRoot = buildOld()
		local _, region = buildRegion(origin)
		check(findNamed(region, "World") ~= nil, "World folder in the region")
		check(findNamed(region, "Markers") ~= nil, "Markers folder in the region")
		for _, name in { "Cabin", "Shed", "Open Area Shelters", "Outer Land" } do
			check(findNamed(region, name) ~= nil, name .. " in the region")
		end

		local oldStats, newStats = statsIn(oldRoot), statsIn(region)
		eq(
			newStats.parts,
			oldStats.parts - 220,
			"part count is the old Forest Cabin build minus 220 top pine boughs (OT-334)"
		)
		eq(newStats.lights, oldStats.lights, "light count matches")
		eq(
			newStats.transparent,
			oldStats.transparent - 40,
			"transparent count is the old build minus its 40 hidden point markers, now opaque (OT-334)"
		)
		eq(newStats.neon, oldStats.neon, "Neon count matches")
		for _, tag in TAGS do
			eq(newStats[tag] or 0, oldStats[tag] or 0, tag .. " count matches the old build")
		end
		check((newStats.EX_LootSpawn or 0) >= 1, "loot spots present")
		eq(newStats.EX_Extract or 0, 2, "two extracts")
		eq(newStats.EX_RiftPoint or 0, 2, "two rift points")
		eq(newStats.EX_KillerSpawn or 0, 2, "two killer spawns")
		eq(newStats.EX_MobSpawn or 0, 10, "ten mob spawns")

		-- Every marker keeps its old position relative to the region origin
		-- (within float tolerance for the shift to a far-away origin).
		for _, tag in TAGS do
			local newSpots = markerSpots(region, tag, origin)
			local oldSpots = markerSpots(oldRoot, tag, zero)
			eq(#newSpots, #oldSpots, tag .. " spot count")
			for i, spot in newSpots do
				check(
					math.abs(spot[1] - oldSpots[i][1]) < 0.01 and math.abs(spot[2] - oldSpots[i][2]) < 0.01,
					tag .. " positions relative to the origin match the old build"
				)
			end
		end

		-- Rift ids are prefixed with the region id; names and spots are unchanged.
		local rifts: { [string]: any } = {}
		for _, inst in region:GetDescendants() do
			if inst:IsA("BasePart") and inst:HasTag("EX_RiftPoint") then
				rifts[inst:GetAttribute("RiftId")] = inst
			end
		end
		local sw = rifts.forest_cabin_southwest_trail
		local nw = rifts.forest_cabin_northwest_clearing
		check(
			sw ~= nil and nw ~= nil,
			"prefixed rift ids forest_cabin_southwest_trail / forest_cabin_northwest_clearing"
		)
		if sw and nw then
			eq(sw:GetAttribute("RiftName"), "Southwest Trail", "southwest rift name")
			eq(nw:GetAttribute("RiftName"), "North-West Clearing", "northwest rift name")
			local p = sw.CFrame.Position
			check(p.X - origin.X == -120 and p.Z - origin.Z == -130, "southwest rift at its old relative spot")
			local q = nw.CFrame.Position
			check(q.X - origin.X == -132 and q.Z - origin.Z == 100, "northwest rift at its old relative spot")
		end
	end)

	test("OT-320 Forest Cabin region stays inside its 420 x 420 footprint, doors at least 4 wide", function()
		local origin = ctx.roblox.Vector3.new(-2500, 0, 640)
		local _, region = buildRegion(origin)
		for _, inst in region:GetDescendants() do
			if inst:IsA("BasePart") then
				local p = inst.CFrame.Position
				check(
					math.abs(p.X - origin.X) <= 210 + 1 and math.abs(p.Z - origin.Z) <= 210 + 1,
					`{inst.Name} at ({p.X}, {p.Z}) is outside the 420 x 420 footprint around the origin`
				)
			end
		end
		-- The cabin and shed south walls are two segments with a lintel over the gap.
		for _, roomName in { "Cabin", "Shed" } do
			local roomFolder = findNamed(region, roomName)
			check(roomFolder ~= nil, roomName .. " folder")
			if roomFolder then
				local s1 = roomFolder:FindFirstChild("WallS1") :: any
				local s2 = roomFolder:FindFirstChild("WallS2") :: any
				check(s1 ~= nil and s2 ~= nil, roomName .. " south wall segments")
				if s1 and s2 then
					local gap = (s2.CFrame.Position.X - s2.Size.X / 2) - (s1.CFrame.Position.X + s1.Size.X / 2)
					check(gap >= 4, `{roomName} doorway is {gap} studs wide, at least 4`)
				end
			end
		end
	end)

	test("OT-320 Forest Cabin region moves as one piece to a different origin", function()
		local origin1 = ctx.roblox.Vector3.new(1000, 0, -777)
		local origin2 = ctx.roblox.Vector3.new(-400, 0, 900)
		local _, region1 = buildRegion(origin1)
		local _, region2 = buildRegion(origin2)
		local at1: { [string]: any } = {}
		for _, inst in region1:GetDescendants() do
			if inst:IsA("BasePart") and inst:HasTag("EX_RiftPoint") then
				at1[inst:GetAttribute("RiftId")] = inst.CFrame.Position
			end
		end
		local seen = 0
		for _, inst in region2:GetDescendants() do
			if inst:IsA("BasePart") and inst:HasTag("EX_RiftPoint") then
				seen += 1
				local first = at1[inst:GetAttribute("RiftId")]
				local p = inst.CFrame.Position
				check(first ~= nil, "rift present in both builds")
				if first then
					eq(p.X - first.X, origin2.X - origin1.X, "rift moves with the origin (x)")
					eq(p.Z - first.Z, origin2.Z - origin1.Z, "rift moves with the origin (z)")
				end
			end
		end
		eq(seen, 2, "both rifts in the second build")
	end)
end
