-- Tests: OT-208 Slasher Town rift points (retrofit)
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

	local function ot208Tests()
		local manifest = loadModule(GAME .. "/places/maps/slasher_town/src/map/Manifest.luau")
		-- id, name, x, z (the listing's targets, nudged clear of patrol points; see the README)
		local want = {
			{ "elm_bus_stop", "Elm Street Bus Stop", 30, -180 },
			{ "cornfield_road", "Cornfield Road", -130, -30 },
			{ "carnival_lane", "Carnival Lane", 150, -85 },
		}

		test("OT-208 Slasher Town: three rifts in its region, Elm Street Bus Stop the default", function()
			local ok, errs = ManifestSchema.validate(manifest, ItemDb, LootTables, LightingPresets, killerIds, Sounds)
			check(ok, "manifest valid: " .. table.concat(errs, "; "))
			eq(#manifest.regions, 2, "two regions after the Forest Cabin join (OT-334)")
			local region = manifest.regions[1]
			eq(region.id, "slasher_town", "region id is the map id")
			eq(#region.rifts, 3, "three rifts")
			for i, w in want do
				eq(region.rifts[i].id, w[1], "rift order " .. i)
				eq(region.rifts[i].name, w[2], w[1] .. " name")
			end
			eq(ManifestSchema.resolveRift(manifest, "slasher_town", nil), "elm_bus_stop", "the default rift")
			eq(
				ManifestSchema.resolveRift(manifest, "slasher_town", { riftId = "carnival_lane" }),
				"carnival_lane",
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

		test("OT-208 Slasher Town: MapList mirrors the rift ids, names and default in order", function()
			local entry
			for _, e in MapList do
				if e.id == "slasher_town" then
					entry = e
				end
			end
			check(entry ~= nil, "Slasher Town is listed")
			local mirror = entry and entry.rifts and entry.rifts.slasher_town
			check(mirror ~= nil, "the rift mirror exists")
			if mirror then
				eq(#mirror, #manifest.regions[1].rifts, "same count")
				for i, r in manifest.regions[1].rifts do
					eq(mirror[i].id, r.id, "id " .. i)
					eq(mirror[i].name, r.name, "name " .. i)
					eq(mirror[i].default == true, r.default == true, "default flag " .. i)
				end
			end
		end)

		test("rift points: every MapList rift mirror opens on the manifest's default rift", function()
			-- Drop Select reads the mirror (the flagged rift, else the first by id), the map server
			-- reads the manifest (ManifestSchema.resolveRift): both must name the same rift.
			for _, entry in MapList do
				if type(entry.rifts) ~= "table" then
					continue
				end
				local m = loadModule(`{GAME}/places/maps/{entry.id}/src/map/Manifest.luau`)
				for regionId, list in entry.rifts do
					local flagged, first = nil, nil
					for _, r in list do
						if r.default == true then
							check(flagged == nil, `{entry.id}/{regionId}: one default at most`)
							flagged = r.id
						end
						if first == nil or r.id < first then
							first = r.id
						end
					end
					eq(
						flagged or first,
						ManifestSchema.resolveRift(m, regionId, nil),
						`{entry.id}/{regionId}: the mirror's default`
					)
				end
			end
		end)

		test("OT-208 Slasher Town: rift_check is clean; extracts, spawns and patrols are untouched", function()
			local RiftCheck = luau.load(fs.readFile(GAME .. "/tools/rift_check.luau"))("module")
			local MapBudget = luau.load(fs.readFile(GAME .. "/tools/map_budget.luau"))("module")
			local map, built = MapBudget.buildMap("slasher_town")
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
			eq(marks, 5, "one floor mark per rift (3 in town + 2 in Forest Cabin, OT-334)")
			-- the field exits and raid spawns stay exactly where they were
			local function at(name: string, x: number, z: number)
				local p = extracts[name]
				check(p ~= nil and p.X == x and p.Z == z, name .. " unchanged")
			end
			at("Town Limits", 190, 0)
			at("Cornfield Truck", -178, -164)
			at("Carnival Back Gate", 190, 120)
			table.sort(spawns)
			eq(
				table.concat(spawns, " "),
				"-140,-20 0,-178 150,-85 340,-130 355,-135",
				"the three town raid spawns stay, plus Forest Cabin's two (OT-334)"
			)
			check(patrols > 0, "patrol points are still there")
			map:Destroy()
		end)
	end
	ot208Tests()
end
