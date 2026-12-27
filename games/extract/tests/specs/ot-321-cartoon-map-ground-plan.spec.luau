--!strict
-- OT-321: Wacky World Part 1, the Sprinkle Square ground plan (split from OT-145).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx: any)
	local ctx = _ExtractTestCtx
	local dir = ctx.MAPS_DIR .. "/cartoon"
	local manifest = ctx.loadModule(dir .. "/src/map/Manifest.luau")
	local test, check, eq = ctx.test, ctx.check, ctx.eq

	local function flatDist(a: any, b: any): number
		local dx, dz = a.X - b.X, a.Z - b.Z
		return math.sqrt(dx * dx + dz * dz)
	end

	test("OT-321: cartoon manifest validates as Wacky World, Sprinkle Square", function()
		local ok, errors = ctx.ManifestSchema.validate(
			manifest,
			ctx.ItemDb,
			ctx.LootTables,
			ctx.LightingPresets,
			ctx.killerIds,
			ctx.Sounds
		)
		check(ok, table.concat(errors, "; "))
		eq(manifest.id, "cartoon", "folder id")
		eq(manifest.name, "Wacky World", "display name")
		eq(manifest.lighting, "daylight", "lighting")
		eq(manifest.size.x, 400, "map width")
		eq(manifest.size.z, 400, "map depth")
		eq(#manifest.regions, 1, "one region")
		local region = manifest.regions[1]
		eq(region.id, "cartoon", "region id is the map id")
		eq(region.name, "Sprinkle Square", "region name")
		eq(region.genre, "cartoon", "region genre")
		eq(region.size[1], 400, "region width")
		eq(region.size[2], 400, "region depth")
		eq(#region.rifts, 2, "two rift points")
		local defaults = 0
		for _, rift in region.rifts do
			check(string.sub(rift.id, 1, 8) == "cartoon_", "rift id is prefixed cartoon_: " .. rift.id)
			if rift.default then
				defaults += 1
			end
		end
		eq(defaults, 1, "one default rift")
		eq(manifest.defaultLootTable, "cartoon_room", "default loot table is the cartoon room table")
		local LoadingTips = ctx.loadModule(ctx.SHARED .. "LoadingTips.luau")
		local card = assert(LoadingTips.mapCards.cartoon, "cartoon loading card")
		eq(card.name, manifest.name, "loading card name matches the manifest")
		eq(card.description, manifest.description, "loading card description matches the manifest")
	end)

	test("OT-321: cartoon has a complete place project", function()
		for _, path in
			{
				"default.project.json",
				"README.md",
				"src/map/Manifest.luau",
				"src/map/Build.luau",
				"src/client/Main.client.luau",
				"src/server/Main.server.luau",
			}
		do
			check(ctx.fs.isFile(dir .. "/" .. path), path)
		end
	end)

	test("OT-321: ground plan meets the contract, rifts and reserved plots", function()
		local build = ctx.loadModule(dir .. "/src/map/Build.luau", ctx.buildEnv)
		local root = ctx.roblox.Instance.new("Folder")
		build(root, manifest)
		local regions = root:FindFirstChild("Regions")
		check(regions ~= nil, "Regions folder")
		local regionFolder = regions and regions:FindFirstChild("cartoon")
		check(regionFolder ~= nil, "Regions/cartoon")
		if not regionFolder then
			return
		end
		for _, plot in { "SprinkleSquare", "CandyFactoryPlot", "ToyParadeRoute", "BigTopPlot", "MushroomParkPlot" } do
			check(regionFolder:FindFirstChild(plot, true) ~= nil, "reserved plot " .. plot)
		end
		local counts: { [string]: number } = {}
		local killers: { [string]: number } = {}
		local mobs: { [string]: number } = {}
		local lootTables: { [string]: number } = {}
		local rifts: { any } = {}
		local killerSpawns: { any } = {}
		for _, part in root:GetDescendants() do
			if not part:IsA("BasePart") then
				continue
			end
			check(part.Anchored, part.Name .. " is anchored")
			for _, tag in
				{ "EX_RaidSpawn", "EX_LootSpawn", "EX_Extract", "EX_KillerSpawn", "EX_MobSpawn", "EX_RiftPoint" }
			do
				if part:HasTag(tag) then
					counts[tag] = (counts[tag] or 0) + 1
				end
			end
			if part:HasTag("EX_KillerSpawn") then
				local killer = part:GetAttribute("Killer")
				killers[killer] = (killers[killer] or 0) + 1
				table.insert(killerSpawns, part)
			elseif part:HasTag("EX_MobSpawn") then
				local mob = part:GetAttribute("Mob")
				mobs[mob] = (mobs[mob] or 0) + 1
			elseif part:HasTag("EX_LootSpawn") then
				local lootTable = part:GetAttribute("LootTable")
				lootTables[lootTable] = (lootTables[lootTable] or 0) + 1
			elseif part:HasTag("EX_RiftPoint") then
				table.insert(rifts, part)
			end
		end
		check((counts.EX_RaidSpawn or 0) >= 1, "at least one raid spawn")
		check((counts.EX_LootSpawn or 0) >= 12, "at least twelve loot spots")
		check((counts.EX_Extract or 0) >= 2, "at least two extracts")
		eq(killers.windup_mayor, 1, "one Wind-Up Mayor spawn")
		eq(killers.jack_in_the_box, 1, "one Jack-in-the-Box spawn")
		check((mobs.jelly_heckler or 0) >= 1, "Jelly Heckler spawns")
		check((mobs.clockwork_chick or 0) >= 1, "Clockwork Chick spawns")
		check((lootTables.cartoon_room or 0) >= 1, "loot rolls cartoon_room")
		check((lootTables.cartoon_cache or 0) >= 1, "loot rolls cartoon_cache")
		eq(#rifts, 2, "two rift markers")
		local region = manifest.regions[1]
		local manifestRifts: { [string]: string } = {}
		for _, rift in region.rifts do
			manifestRifts[rift.id] = rift.name
		end
		for _, rift in rifts do
			local id = rift:GetAttribute("RiftId")
			check(manifestRifts[id] ~= nil, "rift marker matches the manifest: " .. tostring(id))
			eq(rift:GetAttribute("RiftName"), manifestRifts[id], "rift name matches the manifest")
			check(rift.Size.X >= 14 and rift.Size.X <= 24, "rift width 14-24")
			check(rift.Size.Z >= 14 and rift.Size.Z <= 24, "rift depth 14-24")
			for _, killer in killerSpawns do
				check(flatDist(rift.CFrame.Position, killer.CFrame.Position) >= 60, "rift 60 from killer spawns")
			end
		end
		if #rifts == 2 then
			check(flatDist(rifts[1].CFrame.Position, rifts[2].CFrame.Position) >= 60, "rifts 60 apart")
		end
	end)
end
