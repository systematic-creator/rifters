-- Tests: maps
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local ItemDb = _ExtractTestCtx.ItemDb
	local LightingPresets = _ExtractTestCtx.LightingPresets
	local LootTables = _ExtractTestCtx.LootTables
	local MAPS_DIR = _ExtractTestCtx.MAPS_DIR
	local ManifestSchema = _ExtractTestCtx.ManifestSchema
	local MapList = _ExtractTestCtx.MapList
	local Markers = _ExtractTestCtx.Markers
	local PlaceIds = _ExtractTestCtx.PlaceIds
	local Sounds = _ExtractTestCtx.Sounds
	local archetypes = _ExtractTestCtx.archetypes
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local killerIds = _ExtractTestCtx.killerIds
	local loadModule = _ExtractTestCtx.loadModule
	local mapDirs = _ExtractTestCtx.mapDirs
	local registered = _ExtractTestCtx.registered
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	print("maps")

	test("PlaceIds has exactly the registered maps, with whole non-negative ids", function()
		local registeredIds = {}
		for _, m in MapList do
			registeredIds[m.id] = true
			-- OT-142 Part 3: a retired map id (legacyIds) keeps its place id for rollback.
			for _, legacy in (m.legacyIds or {}) :: { string } do
				registeredIds[legacy] = true
			end
			check(PlaceIds.maps[m.id] ~= nil, m.id .. " is missing from PlaceIds.maps")
		end
		for id, placeId in PlaceIds.maps do
			check(registeredIds[id], "PlaceIds.maps." .. id .. " is not in MapList")
			check(type(placeId) == "number" and placeId >= 0 and placeId % 1 == 0, id .. " place id")
		end
		check(PlaceIds.hub >= 0 and PlaceIds.hub % 1 == 0, "hub place id")
		local listed = {}
		for _, m in MapList do
			check(not listed[m.id], "duplicate MapList id " .. m.id)
			listed[m.id] = true
		end
	end)

	test("every registered map has a folder and a place id entry", function()
		for _, m in MapList do
			check(fs.isDir(MAPS_DIR .. "/" .. m.id), "missing folder for " .. m.id)
			check(type(PlaceIds.maps[m.id]) == "number", "PlaceIds.maps." .. m.id .. " missing")
		end
		check(type(PlaceIds.hub) == "number", "PlaceIds.hub missing")
	end)

	local builtCounts: { [string]: { [string]: number } } = {}
	local builtRoots: { [string]: any } = {}

	for _, mapId in mapDirs do
		local dir = MAPS_DIR .. "/" .. mapId
		if not fs.isFile(dir .. "/src/map/Manifest.luau") then
			test(mapId .. ": has src/map/Manifest.luau", function()
				error("missing manifest")
			end)
			continue
		end
		local manifest = loadModule(dir .. "/src/map/Manifest.luau")

		test(mapId .. ": manifest validates", function()
			local ok, errs = ManifestSchema.validate(manifest, ItemDb, LootTables, LightingPresets, killerIds, Sounds)
			check(ok, table.concat(errs, "; "))
			eq(manifest.id, mapId, "manifest id matches folder")
		end)

		test(mapId .. ": project file and layout", function()
			check(fs.isFile(dir .. "/default.project.json"), "default.project.json")
			check(fs.isFile(dir .. "/src/map/Build.luau"), "src/map/Build.luau")
			check(fs.isFile(dir .. "/README.md"), "README.md")
		end)

		local reg = registered[mapId]
		local legacyOf = nil
		if not reg then
			for _, m in MapList do
				if table.find((m.legacyIds or {}) :: { string }, mapId) then
					legacyOf = m
					break
				end
			end
		end
		if reg then
			test(mapId .. ": MapList entry matches manifest", function()
				eq(reg.name, manifest.name, "name")
				eq(reg.theme, manifest.theme, "theme")
				eq(reg.playerCap, manifest.playerCap, "playerCap")
			end)
		elseif legacyOf then
			-- OT-142 Part 3: the retired standalone map keeps this case. Its id resolves
			-- through legacyIds to the joined map; the display name is the joined map's.
			test(mapId .. ": MapList entry matches manifest", function()
				eq(legacyOf.id, "slasher_town", "legacy id resolves to the joined map")
				eq(legacyOf.theme, manifest.theme, "theme")
				eq(legacyOf.playerCap, manifest.playerCap, "playerCap")
				check(table.find(legacyOf.regions or {}, mapId) ~= nil, "retired id is a region of the joined map")
			end)
		else
			print(`  note {mapId} is not registered in MapList yet (the lead agent does this at merge)`)
		end

		test(mapId .. ": Build creates the required markers", function()
			local build = loadModule(dir .. "/src/map/Build.luau", buildEnv)
			local root = roblox.Instance.new("Folder")
			root.Name = "Map"
			build(root, manifest)
			local counts: { [string]: number } = {}
			local halfX = manifest.size.x / 2 + 16
			local halfZ = manifest.size.z / 2 + 16
			local tables = table.clone(LootTables)
			for name, t in manifest.lootTableOverrides or {} do
				tables[name] = t
			end
			local killerTypes = {}
			for _, k in manifest.killers or {} do
				if k.count > 0 then
					killerTypes[k.archetype] = true
				end
			end
			local parts = 0
			for _, inst in root:GetDescendants() do
				if inst:IsA("BasePart") then
					parts += 1
					local p = inst.CFrame.Position
					check(math.abs(p.X) <= halfX and math.abs(p.Z) <= halfZ, inst.Name .. " is outside the map size")
					check(p.Y > -50, inst.Name .. " is below the kill zone")
				end
				for _, tag in Markers.Tags do
					if inst:HasTag(tag) then
						counts[tag] = (counts[tag] or 0) + 1
						check(inst:IsA("BasePart"), tag .. " marker must be a BasePart")
						if tag == Markers.Tags.LootSpawn then
							local lt = inst:GetAttribute("LootTable") or "common_room"
							check(tables[lt], "unknown loot table " .. tostring(lt))
						elseif tag == Markers.Tags.Extract then
							check(type(inst:GetAttribute("ExtractName")) == "string", "extract needs ExtractName")
						elseif tag == Markers.Tags.KillerSpawn then
							local a = inst:GetAttribute("Killer")
							check(a == nil or archetypes[a] ~= nil, "KillerSpawn: unknown archetype " .. tostring(a))
							local r = inst:GetAttribute("TerritoryRadius")
							check(r == nil or (type(r) == "number" and r >= 20), "KillerSpawn: TerritoryRadius >= 20")
						end
					end
				end
			end
			for tag, min in Markers.MinCounts do
				check((counts[tag] or 0) >= min, `{tag}: {counts[tag] or 0} < {min}`)
			end
			if next(killerTypes) then
				check((counts[Markers.Tags.KillerSpawn] or 0) >= 1, "killers need an EX_KillerSpawn")
			end
			check(parts <= 5000, "too many parts (" .. parts .. ")")
			builtCounts[mapId] = counts
			builtRoots[mapId] = root
		end)
	end

	test("slasher_town: has the town, its landmarks and enough markers", function()
		local counts = builtCounts.slasher_town
		local root = builtRoots.slasher_town
		check(counts and root, "slasher_town was built")
		check((counts["EX_RaidSpawn"] or 0) >= 3, "3 raid spawns")
		check((counts["EX_LootSpawn"] or 0) >= 20, "20+ loot spots")
		check((counts["EX_Extract"] or 0) >= 3, "3 extracts")
		check((counts["EX_Door"] or 0) >= 8, "8+ doors")
		check((counts["EX_KillerSpawn"] or 0) >= 1, "a killer spawn")
		check((counts["EX_PatrolPoint"] or 0) >= 8, "patrol points")
		for _, name in { "Streets", "Houses", "StarliteDiner", "ToyShop", "Carnival", "Funhouse", "Cornfield" } do
			check(root:FindFirstChild(name, true) ~= nil, "missing " .. name)
		end
		local tablesUsed = {}
		for _, inst in root:GetDescendants() do
			if inst:HasTag("EX_LootSpawn") then
				tablesUsed[inst:GetAttribute("LootTable")] = true
			end
		end
		for _, t in { "weapons", "horror_room", "horror_cache", "toy_shop", "diner_kitchen", "carnival_prizes" } do
			check(tablesUsed[t], "no loot spot uses " .. t)
		end
	end)

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.builtRoots = builtRoots
end
