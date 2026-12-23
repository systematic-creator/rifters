-- Tests: OT-210 Dust Creek rift points (retrofit)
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

	local function ot210Tests()
		local manifest = loadModule(GAME .. "/places/maps/dust_creek/src/map/Manifest.luau")
		local want = {
			{ "west_ridge", "West Ridge", -198, 112 },
			{ "sheriff_yard", "Sheriff Yard", -198, -116 },
			{ "south_track", "South Track", -36, -145 },
			{ "rail_siding", "Rail Siding", 146, -132 },
		}

		test("OT-210 Dust Creek: one open western region with four rifts, South Track the default", function()
			local ok, errs = ManifestSchema.validate(manifest, ItemDb, LootTables, LightingPresets, killerIds, Sounds)
			check(ok, "manifest valid: " .. table.concat(errs, "; "))
			-- OT-144: Rust Junction joined as the second region; Dust Creek stays the first (default).
			eq(#manifest.regions, 2, "one region")
			local region = manifest.regions[1]
			eq(region.id, "dust_creek", "region id is the map id")
			eq(region.genre, "western", "western")
			eq(region.unlock.kind, "open", "open")
			eq(table.concat(region.neighbors, ","), "rust_junction", "no neighbours")
			eq(`{region.size[1]}x{region.size[2]}`, "600x450", "size (OT-271 expansion)")
			eq(#region.rifts, 4, "four rifts")
			for i, w in want do
				eq(region.rifts[i].id, w[1], "rift order " .. i)
				eq(region.rifts[i].name, w[2], w[1] .. " name")
			end
			eq(ManifestSchema.resolveRift(manifest, "dust_creek", nil), "south_track", "the default rift")
			eq(ManifestSchema.resolveRift(manifest, "dust_creek", { riftId = "rail_siding" }), "rail_siding", "a pick")
		end)

		test("OT-210 Dust Creek: MapList mirrors the manifest's rift ids, names and default in order", function()
			local entry
			for _, e in MapList do
				if e.id == "dust_creek" then
					entry = e
				end
			end
			check(entry ~= nil, "Dust Creek is listed")
			local mirror = entry and entry.rifts and entry.rifts.dust_creek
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

		test("OT-210 Dust Creek: rift_check is clean and each marker sits on its trail entry", function()
			local RiftCheck = luau.load(fs.readFile(GAME .. "/tools/rift_check.luau"))("module")
			local MapBudget = luau.load(fs.readFile(GAME .. "/tools/map_budget.luau"))("module")
			local map, built = MapBudget.buildMap("dust_creek")
			local result = RiftCheck.checkMap(map, built)
			eq(#result.findings, 0, "rift_check: " .. table.concat(result.findings, "; "))
			local seen = {}
			for _, d in map:GetDescendants() do
				if d:IsA("BasePart") and d:HasTag("EX_RiftPoint") then
					seen[d:GetAttribute("RiftId")] = d
				end
			end
			for _, w in want do
				local part = seen[w[1]]
				check(part ~= nil, w[1] .. " has a marker")
				if part then
					local p = part.CFrame.Position
					check(math.abs(p.X - w[3]) < 0.01 and math.abs(p.Z - w[4]) < 0.01, w[1] .. " at its trail entry")
					eq(part:GetAttribute("RiftName"), w[2], w[1] .. " RiftName")
					check(not part.CanCollide and part.Transparency == 1, w[1] .. " is an invisible zone")
					check(part.Size.X >= 14 and part.Size.X <= 24 and part.Size.Z >= 14, w[1] .. " footprint 14 to 24")
				end
			end
			local extracts, spawns = 0, 0
			for _, d in map:GetDescendants() do
				-- OT-144: Rust Junction's own field exit is not one of Dust Creek's.
				if d:FindFirstAncestor("rust_junction") then
					continue
				end
				if d:IsA("BasePart") and d:HasTag("EX_Extract") then
					extracts += 1
				elseif d:IsA("BasePart") and d:HasTag("EX_RaidSpawn") then
					spawns += 1
				end
			end
			eq(extracts, 3, "the three field exits stay")
			eq(spawns, 4, "the four raid spawns stay")
			map:Destroy()
		end)
	end
	ot210Tests()
end
