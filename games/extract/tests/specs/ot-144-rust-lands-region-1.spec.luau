--!strict
-- OT-144: Rust Junction, the Rust Lands post-apocalyptic region beside Dust Creek.
return function(_ExtractTestCtx: any)
	local ctx = _ExtractTestCtx
	local GAME = ctx.GAME
	local dir = GAME .. "/places/maps/dust_creek"
	local manifest = ctx.loadModule(dir .. "/src/map/Manifest.luau")
	local test, check, eq = ctx.test, ctx.check, ctx.eq

	local function regionById(id: string): any
		for _, r in manifest.regions do
			if r.id == id then
				return r
			end
		end
		return nil
	end

	local function countsIn(folder: Instance): { [string]: number }
		local counts: { [string]: number } = {}
		for _, part in folder:GetDescendants() do
			if part:IsA("BasePart") then
				for _, tag in
					{
						"EX_LootSpawn",
						"EX_RiftPoint",
						"EX_Extract",
						"EX_KillerSpawn",
						"EX_MobSpawn",
						"EX_PatrolPoint",
						"EX_RegionEntry",
					}
				do
					if part:HasTag(tag) then
						counts[tag] = (counts[tag] or 0) + 1
					end
				end
			end
		end
		return counts
	end

	test("OT-144 Rust Junction manifest entry, neighbours, rifts and validation", function()
		local rust = regionById("rust_junction")
		local dust = regionById("dust_creek")
		check(rust ~= nil and dust ~= nil, "both regions declared")
		eq(manifest.regions[1].id, "dust_creek", "Dust Creek stays the default region")
		eq(rust.name, "Rust Junction", "display name")
		eq(rust.genre, "postapoc", "genre")
		eq(rust.tier, 1, "tier")
		eq(rust.levelBand[1], 1, "band low")
		eq(rust.levelBand[2], 8, "band high")
		eq(rust.unlock.kind, "open", "open")
		check(table.find(dust.neighbors, "rust_junction") ~= nil, "Dust Creek lists Rust Junction")
		check(table.find(rust.neighbors, "dust_creek") ~= nil, "Rust Junction lists Dust Creek")
		check(#rust.rifts >= 2, "at least two rifts")
		local defaults = 0
		for _, rift in rust.rifts do
			check(string.sub(rift.id, 1, 14) == "rust_junction_", "rift id prefixed: " .. rift.id)
			if rift.default then
				defaults += 1
			end
		end
		check(defaults <= 1, "at most one default rift")
		-- Dust Creek's own rifts stay exactly as they were.
		eq(#dust.rifts, 4, "Dust Creek still has four rifts")
		eq(dust.rifts[3].id, "south_track", "South Track stays the Dust Creek default")
		eq(dust.rifts[3].default, true, "default flag unchanged")
		local ok, errors = ctx.ManifestSchema.validate(
			manifest,
			ctx.ItemDb,
			ctx.LootTables,
			ctx.LightingPresets,
			ctx.killerIds,
			ctx.Sounds
		)
		check(ok, table.concat(errors, "; "))
		eq(
			ctx.ManifestSchema.resolveRegion(manifest, { regionId = "rust_junction" }),
			"rust_junction",
			"resolves open region"
		)
		eq(ctx.ManifestSchema.resolveRift(manifest, "rust_junction", nil), "rust_junction_interchange", "default rift")
	end)

	test("OT-144 MapList mirrors the region and its rifts", function()
		local entry: any = nil
		for _, e in ctx.MapList do
			if e.id == "dust_creek" then
				entry = e
			end
		end
		check(entry ~= nil, "Rust Lands is listed")
		eq(entry.regions[1], "dust_creek", "default region first")
		check(table.find(entry.regions, "rust_junction") ~= nil, "MapList lists rust_junction")
		local rust = regionById("rust_junction")
		local mirror = entry.rifts and entry.rifts.rust_junction
		check(mirror ~= nil, "rift mirror exists")
		if mirror and rust then
			eq(#mirror, #rust.rifts, "same rift count")
			for i, r in rust.rifts do
				eq(mirror[i].id, r.id, "id " .. i)
				eq(mirror[i].name, r.name, "name " .. i)
				eq(mirror[i].default == true, r.default == true, "default flag " .. i)
			end
		end
	end)

	test("OT-144 region builder builds at a non-zero origin with only relative coordinates", function()
		local build = ctx.loadModule(dir .. "/src/map/regions/rust_junction.luau", ctx.buildEnv)
		local origin = ctx.roblox.Vector3.new(1000, 0, -777)
		local root = ctx.roblox.Instance.new("Folder")
		build(root, origin, nil)
		local regions = root:FindFirstChild("Regions")
		check(regions ~= nil, "Regions folder")
		local folder = regions and regions:FindFirstChild("rust_junction")
		check(folder ~= nil, "Regions/rust_junction")
		if not folder then
			return
		end
		local rust = regionById("rust_junction")
		local hx, hz = rust.size[1] / 2, rust.size[2] / 2
		local riftAt: { [string]: any } = {}
		for _, part in folder:GetDescendants() do
			if part:IsA("BasePart") then
				local p = part.CFrame.Position
				check(
					math.abs(p.X - origin.X) <= hx + 1 and math.abs(p.Z - origin.Z) <= hz + 1,
					`{part.Name} at ({p.X}, {p.Z}) is outside the region at its origin`
				)
				if part:HasTag("EX_RiftPoint") then
					riftAt[part:GetAttribute("RiftId")] = p
				end
			end
		end
		local counts = countsIn(folder)
		check((counts.EX_LootSpawn or 0) >= 36, `loot spots: {counts.EX_LootSpawn or 0}`)
		eq(counts.EX_RiftPoint or 0, #rust.rifts, "one rift marker per manifest rift")
		check((counts.EX_Extract or 0) >= 1, "at least one field exit")
		eq(counts.EX_KillerSpawn or 0, 1, "one boss spawn (Warden stand-in)")
		check((counts.EX_MobSpawn or 0) >= 4, "mob spawns")
		-- Building again at a different origin moves every rift by the same delta.
		local origin2 = ctx.roblox.Vector3.new(-400, 0, 900)
		local root2 = ctx.roblox.Instance.new("Folder")
		build(root2, origin2, nil)
		local folder2 = root2:FindFirstChild("Regions"):FindFirstChild("rust_junction")
		for _, part in folder2:GetDescendants() do
			if part:IsA("BasePart") and part:HasTag("EX_RiftPoint") then
				local first = riftAt[part:GetAttribute("RiftId")]
				local p = part.CFrame.Position
				check(first ~= nil, "rift present in both builds")
				eq(p.X - first.X, origin2.X - origin.X, "rift moves with the origin (x)")
				eq(p.Z - first.Z, origin2.Z - origin.Z, "rift moves with the origin (z)")
			end
		end
	end)

	test("OT-144 full Dust Creek build carries the region and passes rift and budget checks", function()
		local MapBudget = ctx.luau.load(ctx.fs.readFile(GAME .. "/tools/map_budget.luau"))("module")
		local RiftCheck = ctx.luau.load(ctx.fs.readFile(GAME .. "/tools/rift_check.luau"))("module")
		local map, builtManifest = MapBudget.buildMap("dust_creek")
		local result = RiftCheck.checkMap(map, builtManifest)
		eq(#result.findings, 0, "rift_check: " .. table.concat(result.findings, "; "))
		local regions = map:FindFirstChild("Regions")
		check(regions ~= nil, "Regions folder in the full build")
		local folder = regions and regions:FindFirstChild("rust_junction")
		check(folder ~= nil, "Regions/rust_junction in the full build")
		if folder then
			local counts = countsIn(folder)
			check((counts.EX_LootSpawn or 0) >= 36, `region loot spots: {counts.EX_LootSpawn or 0}`)
			eq(counts.EX_RiftPoint or 0, 3, "three region rifts")
			check((counts.EX_Extract or 0) >= 1, "region field exit")
			local rust = regionById("rust_junction")
			local seen: { [string]: boolean } = {}
			for _, part in folder:GetDescendants() do
				if part:IsA("BasePart") and part:HasTag("EX_RiftPoint") then
					seen[part:GetAttribute("RiftId")] = true
					local p = part.CFrame.Position
					check(
						math.abs(p.X - rust.origin[1]) <= rust.size[1] / 2
							and math.abs(p.Z - rust.origin[3]) <= rust.size[2] / 2,
						"rift inside its region footprint"
					)
					check(part.Size.X >= 14 and part.Size.X <= 24, "rift footprint 14 to 24 studs")
				end
			end
			for _, rift in rust.rifts do
				check(seen[rift.id] == true, "marker for " .. rift.id)
			end
		end
		-- Dust Creek's four rift markers keep their places.
		local dustRifts: { [string]: any } = {}
		for _, part in map:GetDescendants() do
			if part:IsA("BasePart") and part:HasTag("EX_RiftPoint") then
				dustRifts[part:GetAttribute("RiftId")] = part.CFrame.Position
			end
		end
		local south = dustRifts.south_track
		check(
			south ~= nil and math.abs(south.X + 36) < 0.01 and math.abs(south.Z + 145) < 0.01,
			"South Track unchanged"
		)
		for _, row in MapBudget.regions(map, builtManifest) do
			eq(#row.issues, 0, `budget {row.id}: ` .. table.concat(row.issues, "; "))
		end
		map:Destroy()
	end)
end
