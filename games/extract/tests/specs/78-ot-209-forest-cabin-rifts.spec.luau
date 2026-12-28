-- Tests: OT-209 Forest Cabin rift points (retrofit)
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local LightingPresets = _ExtractTestCtx.LightingPresets
	local LootTables = _ExtractTestCtx.LootTables
	local ManifestSchema = _ExtractTestCtx.ManifestSchema
	local MapList = _ExtractTestCtx.MapList
	local Sounds = _ExtractTestCtx.Sounds
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local killerIds = _ExtractTestCtx.killerIds
	local loadModule = _ExtractTestCtx.loadModule
	local luau = _ExtractTestCtx.luau
	local test = _ExtractTestCtx.test

	local function ot209Tests()
		local manifest = loadModule(GAME .. "/places/maps/forest_cabin/src/map/Manifest.luau")
		-- id, name, x, z (the listing's targets; the north-west one nudged off the bog, see the README)
		local want = {
			{ "southwest_trail", "Southwest Trail", -120, -130 },
			{ "northwest_clearing", "North-West Clearing", -132, 100 },
		}

		test("OT-209 Forest Cabin: one open horror region with two rifts, Southwest Trail the default", function()
			local ok, errs = ManifestSchema.validate(manifest, ItemDb, LootTables, LightingPresets, killerIds, Sounds)
			check(ok, "manifest valid: " .. table.concat(errs, "; "))
			eq(#manifest.regions, 1, "one region")
			local region = manifest.regions[1]
			eq(region.id, "forest_cabin", "region id is the map id")
			eq(region.genre, "horror", "horror")
			eq(region.unlock.kind, "open", "open")
			eq(#region.neighbors, 0, "no neighbours")
			eq(`{region.size[1]}x{region.size[2]}`, "420x420", "size (OT-269 expansion)")
			eq(region.tier, 1, "tier 1 on the region (OT-191)")
			eq(manifest.tier, nil, "no map-level tier")
			eq(#region.rifts, 2, "two rifts")
			for i, w in want do
				eq(region.rifts[i].id, w[1], "rift order " .. i)
				eq(region.rifts[i].name, w[2], w[1] .. " name")
			end
			eq(ManifestSchema.resolveRift(manifest, "forest_cabin", nil), "southwest_trail", "the default rift")
			eq(
				ManifestSchema.resolveRift(manifest, "forest_cabin", { riftId = "northwest_clearing" }),
				"northwest_clearing",
				"a pick"
			)
			-- blurbs: short, and they name no killer and no loot table
			local banned = {}
			for _, k in killerIds do
				table.insert(banned, string.lower(k))
			end
			for _, k in manifest.killers do
				table.insert(banned, string.lower(k.archetype))
			end
			for name in LootTables do
				table.insert(banned, string.lower(name))
			end
			table.insert(banned, manifest.defaultLootTable)
			for _, r in region.rifts do
				check(type(r.blurb) == "string" and #r.blurb > 0 and #r.blurb <= 48, r.id .. " blurb 1 to 48 chars")
				local lower = string.lower(r.blurb or "")
				for _, word in banned do
					local spaced = string.gsub(word, "_", " ")
					check(
						not string.find(lower, word, 1, true) and not string.find(lower, spaced, 1, true),
						`{r.id} blurb names {word}`
					)
				end
			end
		end)

		test("OT-209 Forest Cabin: MapList mirrors the rift ids, names and default in order", function()
			local entry
			for _, e in MapList do
				if e.id == "slasher_town" then -- OT-142 Part 3: Forest Cabin is region 2 of Lantern's Rest
					entry = e
				end
			end
			check(entry ~= nil, "Lantern's Rest is listed")
			local mirror = entry and entry.rifts and entry.rifts.forest_cabin
			check(mirror ~= nil, "the rift mirror exists")
			if mirror then
				local joined = loadModule(GAME .. "/places/maps/slasher_town/src/map/Manifest.luau")
				local forestRifts
				for _, r in joined.regions do
					if r.id == "forest_cabin" then
						forestRifts = r.rifts
					end
				end
				eq(#mirror, #forestRifts, "same count")
				eq(#forestRifts, #manifest.regions[1].rifts, "both forest rifts kept")
				for i, r in forestRifts do
					eq(mirror[i].id, r.id, "id " .. i)
					eq(mirror[i].name, r.name, "name " .. i)
					eq(mirror[i].name, manifest.regions[1].rifts[i].name, "same rift name as the old map " .. i)
					eq(mirror[i].default == true, r.default == true, "default flag " .. i)
				end
			end
		end)

		test("OT-209 Forest Cabin: rift_check is clean, clear of the bog; extracts and spawns untouched", function()
			local RiftCheck = luau.load(fs.readFile(GAME .. "/tools/rift_check.luau"))("module")
			local MapBudget = luau.load(fs.readFile(GAME .. "/tools/map_budget.luau"))("module")
			local map, built = MapBudget.buildMap("forest_cabin")
			local result = RiftCheck.checkMap(map, built)
			eq(#result.findings, 0, "rift_check: " .. table.concat(result.findings, "; "))
			local seen = {}
			local extracts: { [string]: any } = {}
			local spawns, patrols, marks = {}, 0, 0
			for _, d in map:GetDescendants() do
				if not d:IsA("BasePart") then
					continue
				end
				if d:HasTag("EX_RiftPoint") then
					seen[d:GetAttribute("RiftId")] = d
				elseif d:HasTag("EX_Extract") then
					extracts[tostring(d:GetAttribute("ExtractName"))] = d.CFrame.Position
				elseif d:HasTag("EX_RaidSpawn") then
					local p = d.CFrame.Position
					table.insert(spawns, `{p.X},{p.Z}`)
				elseif d:HasTag("EX_PatrolPoint") then
					patrols += 1
				elseif d.Name == "Rift Floor Mark" then
					marks += 1
					check(d.Transparency == 0 and not d.CanCollide, "floor marks are opaque and walk-through")
				end
			end
			for _, w in want do
				local part = seen[w[1]]
				check(part ~= nil, w[1] .. " has a marker")
				if part then
					local p = part.CFrame.Position
					check(math.abs(p.X - w[3]) < 0.01 and math.abs(p.Z - w[4]) < 0.01, w[1] .. " at its spot")
					eq(part:GetAttribute("RiftName"), w[2], w[1] .. " RiftName")
					check(not part.CanCollide and part.Transparency == 1, w[1] .. " is an invisible zone")
					eq(`{part.Size.X}x{part.Size.Y}x{part.Size.Z}`, "16x10x16", w[1] .. " footprint")
				end
			end
			eq(marks, 2, "one floor mark per rift")
			-- the field exits and raid spawns stay exactly where they were
			local function at(name: string, x: number, z: number)
				local p = extracts[name]
				check(p ~= nil and p.X == x and p.Z == z, name .. " unchanged")
			end
			at("Logging Truck", 107, 125)
			at("Old Bridge", 150, -120)
			table.sort(spawns)
			eq(table.concat(spawns, " "), "-105,-135 -120,-130", "the two raid spawns stay")
			-- the north-west rift's footprint stays out of the bog (x -120 to -80, z 85 to 115)
			local nw = seen.northwest_clearing
			if nw then
				local p = nw.CFrame.Position
				check(p.X + nw.Size.X / 2 < -120, "the north-west rift is west of the bog")
			end
			check(patrols > 0, "patrol points are still there")
			map:Destroy()
		end)
	end
	ot209Tests()
end
