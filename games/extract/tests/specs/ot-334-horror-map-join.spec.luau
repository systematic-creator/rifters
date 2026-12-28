-- Tests: OT-334 horror map join, Forest Cabin joined to Slasher Town (Lantern's Rest Part 2).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx: any)
	local ctx = _ExtractTestCtx
	local GAME = ctx.GAME
	local MAPS = GAME .. "/places/maps"
	local test, check, eq = ctx.test, ctx.check, ctx.eq
	local roblox = ctx.roblox

	local function buildMap(id: string): (Instance, any)
		local manifest = ctx.loadModule(MAPS .. "/" .. id .. "/src/map/Manifest.luau")
		local build = ctx.loadModule(MAPS .. "/" .. id .. "/src/map/Build.luau", ctx.buildEnv)
		local root = roblox.Instance.new("Folder")
		build(root, manifest)
		return root, manifest
	end

	local function tagged(root: Instance, tag: string): { any }
		local out = {}
		for _, inst in root:GetDescendants() do
			if inst:IsA("BasePart") and inst:HasTag(tag) then
				table.insert(out, inst)
			end
		end
		return out
	end

	local joined, manifest = buildMap("slasher_town")

	test("OT-334: both regions are in the joined map", function()
		eq(#manifest.regions, 2, "two regions")
		eq(manifest.regions[1].id, "slasher_town", "region 1 is Slasher Town")
		eq(manifest.regions[2].id, "forest_cabin", "region 2 is Forest Cabin")
		eq(table.concat(manifest.regions[1].neighbors, ","), "forest_cabin", "town neighbours the forest")
		eq(table.concat(manifest.regions[2].neighbors, ","), "slasher_town", "forest neighbours the town")
		check(joined:FindFirstChild("World") ~= nil, "Slasher Town world")
		local regions = joined:FindFirstChild("Regions")
		check(regions ~= nil and regions:FindFirstChild("forest_cabin") ~= nil, "Regions/forest_cabin")
		eq(manifest.regions[1].raidSeconds, 720, "town timer stays 720 s")
		eq(manifest.regions[2].raidSeconds, 600, "forest timer stays 600 s")
	end)

	test("OT-334: joined budget stays within the caps", function()
		local Budget = ctx.luau.load(ctx.fs.readFile(GAME .. "/tools/map_budget.luau"))("module")
		local stats = Budget.build("slasher_town")
		check(stats.parts <= 4999, "parts " .. stats.parts .. " <= 4999")
		check(stats.transparent <= 48, "transparent " .. stats.transparent .. " <= 48")
		check(stats.lights <= 21, "lights " .. stats.lights .. " <= 21")
		check(stats.neon <= 29, "neon " .. stats.neon .. " <= 29")
		eq(#Budget.violations(stats), 0, "no budget violation")
	end)

	test("OT-334: every marker of both old builds stays, relative to its region", function()
		-- The old Slasher Town build is no longer on disk separately; the town region's own
		-- markers are the ones west of the shared edge at x = 250.
		local forestOld = buildMap("forest_cabin")
		local origin = manifest.regions[2].origin
		for _, tag in { "EX_LootSpawn", "EX_Extract", "EX_RiftPoint", "EX_KillerSpawn", "EX_MobSpawn" } do
			local townSide = {}
			local forestSide = {}
			for _, inst in tagged(joined, tag) do
				if inst.CFrame.Position.X < 250 then
					table.insert(townSide, inst)
				else
					table.insert(forestSide, inst)
				end
			end
			local oldForest = tagged(forestOld, tag)
			eq(#forestSide, #oldForest, tag .. " forest marker count")
			local used = {}
			for _, inst in oldForest do
				local op = inst.CFrame.Position
				local found = false
				for i, other in forestSide do
					if not used[i] then
						local np = other.CFrame.Position
						if
							math.abs((np.X - origin[1]) - op.X) < 0.05
							and math.abs((np.Z - origin[3]) - op.Z) < 0.05
						then
							used[i] = true
							found = true
							break
						end
					end
				end
				check(
					found,
					tag .. string.format(" forest marker at %.2f, %.2f stays relative to the region origin", op.X, op.Z)
				)
			end
			local want = { EX_LootSpawn = 38, EX_Extract = 3, EX_RiftPoint = 3, EX_KillerSpawn = 4, EX_MobSpawn = 14 }
			eq(#townSide, want[tag], tag .. " Slasher Town markers remain")
		end
		forestOld:Destroy()
	end)

	test("OT-334: forest pines have two boughs and no buried gate-post pickets remain", function()
		local forest = joined.Regions.forest_cabin
		local trunks, boughs = 0, 0
		for _, inst in forest:GetDescendants() do
			if inst:IsA("BasePart") then
				if inst.Name == "PineTrunk" then
					trunks += 1
				elseif inst.Name == "PineBough" then
					boughs += 1
				end
			end
		end
		eq(trunks, 220, "220 forest pines")
		eq(boughs, 440, "each forest pine has 2 PineBough parts")

		local posts = {}
		local pickets = {}
		for _, inst in joined:GetDescendants() do
			if inst:IsA("BasePart") then
				if inst.Name == "Gate Post" then
					table.insert(posts, inst)
				elseif inst.Name == "Picket" or inst.Name == "Picket Cap" then
					table.insert(pickets, inst)
				end
			end
		end
		eq(#posts, 16, "16 gate posts")
		local inside = 0
		for _, p in pickets do
			for _, g in posts do
				local lp = g.CFrame:PointToObjectSpace(p.CFrame.Position)
				if
					math.abs(lp.X) <= g.Size.X / 2
					and math.abs(lp.Y) <= g.Size.Y / 2
					and math.abs(lp.Z) <= g.Size.Z / 2
				then
					inside += 1
				end
			end
		end
		eq(inside, 0, "no Picket or Picket Cap centre lies inside a Gate Post")
	end)

	test("OT-334: the road crosses the shared boundary through an opening", function()
		local road = joined.World:FindFirstChild("Join Road")
		check(road ~= nil, "Join Road folder")
		local strips = 0
		if road then
			for _, inst in road:GetDescendants() do
				if inst:IsA("BasePart") and (inst.Name == "County Road" or inst.Name == "Forest Road") then
					strips += 1
				end
			end
		end
		check(strips >= 2, "road strips connect the regions")

		local east = {}
		for _, inst in joined.World:GetChildren() do
			if inst:IsA("BasePart") and inst.Name == "Boundary" and math.abs(inst.CFrame.Position.X - 250) < 0.1 then
				table.insert(east, inst)
			end
		end
		eq(#east, 2, "the east boundary is split into two pieces")
		local blocked = false
		for _, wall in east do
			local p = wall.CFrame.Position
			local half = wall.Size.Z / 2
			if p.Z - half < 0 and p.Z + half > 0 then
				blocked = true
			end
		end
		check(not blocked, "the boundary is open at the road crossing")
	end)

	test("OT-334: doorway widths are unchanged", function()
		local widths = {}
		for _, inst in tagged(joined, "EX_Door") do
			local w = math.max(inst.Size.X, inst.Size.Z)
			check(w >= 4, inst.Name .. " doorway at least 4 studs")
			table.insert(widths, string.format("%.2f", w))
		end
		table.sort(widths)
		check(#widths >= 11, "door leaves remain")
		for _, w in widths do
			eq(w, "5.80", "door leaf width stays 5.80")
		end
	end)

	joined:Destroy()
end
