--!strict
-- OT-172: Whisperwood, the Sundered Realm's second region (east of Ashgrove Keep).
return function(_ExtractTestCtx: any)
	local ctx = _ExtractTestCtx
	local dir = ctx.MAPS_DIR .. "/sundered_realm"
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

	test("OT-172 Whisperwood is region 2, a neighbour of Ashgrove Keep both ways", function()
		local keep, wood = regionById("sundered_realm"), regionById("whisperwood")
		check(keep ~= nil and wood ~= nil, "both regions declared")
		eq(manifest.regions[1].id, "sundered_realm", "Ashgrove Keep stays region 1")
		eq(wood.genre, "fantasy", "genre")
		check(table.find(keep.neighbors, "whisperwood") ~= nil, "Keep -> Whisperwood")
		check(table.find(wood.neighbors, "sundered_realm") ~= nil, "Whisperwood -> Keep")
		eq(#wood.rifts, 3, "three rifts")
		local defaults = 0
		for _, rift in wood.rifts do
			if rift.default then
				defaults += 1
			end
		end
		eq(defaults, 1, "one default rift")
		local ok, errors = ctx.ManifestSchema.validate(
			manifest,
			ctx.ItemDb,
			ctx.LootTables,
			ctx.LightingPresets,
			ctx.killerIds,
			ctx.Sounds
		)
		check(ok, table.concat(errors, "; "))
	end)

	test("OT-172 Whisperwood builds inside its own footprint with loot, mobs, a roamer and a way in", function()
		local wood = regionById("whisperwood")
		local build = ctx.loadModule(dir .. "/src/map/Build.luau", ctx.buildEnv)
		local root = ctx.roblox.Instance.new("Folder")
		build(root, manifest)
		local regions = root:FindFirstChild("Regions")
		check(regions ~= nil, "Regions folder")
		local folder = regions and regions:FindFirstChild("whisperwood")
		check(folder ~= nil, "Regions/whisperwood")
		if not folder then
			return
		end
		local ox, oz = wood.origin[1], wood.origin[3]
		local hx, hz = wood.size[1] / 2, wood.size[2] / 2
		local counts = { EX_LootSpawn = 0, EX_MobSpawn = 0, EX_KillerSpawn = 0, EX_Extract = 0, EX_RegionEntry = 0 }
		for _, part in folder:GetDescendants() do
			if not part:IsA("BasePart") then
				continue
			end
			local p = part.CFrame.Position
			check(
				math.abs(p.X - ox) <= hx and math.abs(p.Z - oz) <= hz,
				`{part.Name} at ({p.X}, {p.Z}) is outside Whisperwood`
			)
			for tag in counts do
				if part:HasTag(tag) then
					counts[tag] += 1
					if tag == "EX_RegionEntry" then
						eq(part:GetAttribute("Region"), "whisperwood", "entry names its region")
					elseif tag == "EX_KillerSpawn" then
						local r = part:GetAttribute("TerritoryRadius")
						check(type(r) == "number" and r >= 100, "the Whisperwood killer roams")
					end
				end
			end
		end
		check(counts.EX_LootSpawn >= 20, `loot spots: {counts.EX_LootSpawn}`)
		check(counts.EX_MobSpawn >= 8, `mob spots: {counts.EX_MobSpawn}`)
		eq(counts.EX_KillerSpawn, 1, "one killer home")
		eq(counts.EX_Extract, 2, "two extracts")
		eq(counts.EX_RegionEntry, 1, "one region entry")
	end)
end
