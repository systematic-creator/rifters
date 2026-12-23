-- Tests: OT-274 Dust Creek enemy distribution and spawn pacing after the OT-271 expansion.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local MAPS_DIR = GAME .. "/places/maps"
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	print("ot-274 Dust Creek spawn pacing")

	local SIZE_X, SIZE_Z, CORE_X, CORE_Z = 600, 450, 480, 360
	local SPACING = 40 -- every mob marker (a Coyote pair counts as one) is at least this far from the next
	-- The spots OT-274 moved, { x, z }: these must stand on clear ground.
	local MOVED = {
		{ 90, 172 }, -- Prospector Husk: the Telegraph Trail, short of the relay
		{ 255, 72 }, -- Prospector Husk: the Pumpjack Claim
		{ -80, -185 }, -- Coyote pair: the Wagon Wreck Camp
		{ 70, 184 }, -- Trapper patrol point: the Telegraph Trail
		{ 155, 5 }, -- Coyote pair: east of the depot, toward the Rail Handcar
	}
	local src = MAPS_DIR .. "/dust_creek/src/map/"
	local manifest = loadModule(src .. "Manifest.luau")
	local scene = roblox.Instance.new("Folder")
	loadModule(src .. "Build.luau", buildEnv)(scene, manifest)

	local function tagged(tag: string)
		local out = {}
		for _, m in scene:GetDescendants() do
			-- OT-144: Dust Creek's own markers only; Rust Junction lives under Regions/rust_junction.
			if m:IsA("BasePart") and m:HasTag(tag) and m:FindFirstAncestor("rust_junction") == nil then
				table.insert(out, m)
			end
		end
		return out
	end
	local function flat(a: any, b: any): number
		return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
	end
	local function toFootprint(part: BasePart, point: Vector3): number
		local p = part.CFrame:PointToObjectSpace(point)
		local x = math.max(0, math.abs(p.X) - part.Size.X / 2)
		local z = math.max(0, math.abs(p.Z) - part.Size.Z / 2)
		return math.sqrt(x * x + z * z)
	end
	local function inRing(p: Vector3): boolean
		return math.abs(p.X) > CORE_X / 2 or math.abs(p.Z) > CORE_Z / 2
	end

	local mobs, killers, patrols = tagged("EX_MobSpawn"), tagged("EX_KillerSpawn"), tagged("EX_PatrolPoint")
	local rifts, loot, extracts = tagged("EX_RiftPoint"), tagged("EX_LootSpawn"), tagged("EX_Extract")
	local killerAt = {}
	for _, k in killers do
		killerAt[k:GetAttribute("Killer")] = k
	end

	test("ot-274: counts, caps and respawn windows", function()
		local byMob = { prospector_husk = 0, dust_coyote = 0 }
		for _, m in mobs do
			local id = m:GetAttribute("Mob")
			byMob[id] += 1
			if id == "dust_coyote" then
				eq(m:GetAttribute("Radius"), 35, "Coyote leash radius")
				eq(m:GetAttribute("PackSize"), 2, "Coyote pair")
			else
				eq(m:GetAttribute("Radius"), 12, "Husk leash radius")
			end
		end
		eq(byMob.prospector_husk, 3, "three Husk posts")
		eq(byMob.dust_coyote, 6, "six Coyote pairs")
		eq(#killers, 2, "two killer spawns")
		eq(#patrols, 8, "eight patrol points")
		eq(manifest.mobs.cap, 10, "alive cap")
		eq(manifest.mobs.raidTotalCap, 26, "raid total cap")
		eq(manifest.mobs.respawnSeconds[1], 80, "respawn window low")
		eq(manifest.mobs.respawnSeconds[2], 130, "respawn window high")
	end)

	test("ot-274: markers sit inside the footprint, and the moved ones on clear ground", function()
		local all = table.clone(mobs)
		for _, list in { killers, patrols } do
			table.move(list, 1, #list, #all + 1, all)
		end
		for _, m in all do
			local at = m.CFrame.Position
			local margin = math.max(m.Size.X, m.Size.Z) / 2
			check(
				math.abs(at.X) + margin <= SIZE_X / 2 and math.abs(at.Z) + margin <= SIZE_Z / 2,
				`marker at {at.X}, {at.Z} is inside the footprint`
			)
		end
		local solids = {}
		for _, p in scene:GetDescendants() do
			if p:IsA("BasePart") and p.CanCollide and p.Transparency < 1 and p.Name ~= "Ground" then
				table.insert(solids, p)
			end
		end
		for _, spot in MOVED do
			local found
			for _, m in all do
				local at = m.CFrame.Position
				if math.abs(at.X - spot[1]) < 0.05 and math.abs(at.Z - spot[2]) < 0.05 then
					found = at
				end
			end
			check(found ~= nil, `a marker at {spot[1]}, {spot[2]}`)
			if found then
				-- Nothing solid stands within 3 studs at body height (world bounding boxes).
				for _, s in solids do
					local c, cf, h = s.CFrame.Position, s.CFrame, s.Size / 2
					local function extent(axis: string): number
						return math.abs(cf.RightVector[axis]) * h.X
							+ math.abs(cf.UpVector[axis]) * h.Y
							+ math.abs(cf.LookVector[axis]) * h.Z
					end
					local dx = math.max(math.abs(found.X - c.X) - extent("X"), 0)
					local dz = math.max(math.abs(found.Z - c.Z) - extent("Z"), 0)
					local ey = extent("Y")
					if c.Y + ey > 0.6 and c.Y - ey < 5 then
						check(math.sqrt(dx * dx + dz * dz) >= 3, `{s.Name} crowds the marker at {spot[1]}, {spot[2]}`)
					end
				end
			end
		end
	end)

	test("ot-274: rift points stay calm", function()
		eq(#rifts, 4, "four rift points")
		for _, r in rifts do
			local at, id = r.CFrame.Position, r:GetAttribute("RiftId")
			for _, m in mobs do
				check(flat(m.CFrame.Position, at) >= 40, "mob marker 40 studs from " .. id)
			end
			for _, m in patrols do
				check(flat(m.CFrame.Position, at) >= 40, "patrol point 40 studs from " .. id)
			end
			for _, m in killers do
				check(flat(m.CFrame.Position, at) >= 60, "killer spawn 60 studs from " .. id)
			end
		end
	end)

	test("ot-274: mobs cover the loot and the outer ring, spaced apart", function()
		eq(#loot, 20, "twenty loot spots")
		local covered = 0
		for _, l in loot do
			for _, m in mobs do
				if flat(l.CFrame.Position, m.CFrame.Position) <= 60 then
					covered += 1
					break
				end
			end
		end
		check(covered / #loot >= 0.7, `at least 70% of loot spots have a mob marker within 60 studs ({covered})`)
		check(covered >= 18, `coverage does not slip below this rebalance's 18 of 20 ({covered})`)

		local ring = 0
		for i, a in mobs do
			local at = a.CFrame.Position
			ring += if inRing(at) then 1 else 0
			for j = i + 1, #mobs do
				check(
					flat(at, mobs[j].CFrame.Position) >= SPACING,
					`mob markers {i} and {j} are at least {SPACING} studs apart`
				)
			end
		end
		check(ring >= 2, "mob markers reach the outer ring: " .. ring)

		local pois = 0
		for _, f in scene:GetDescendants() do
			local centre = f:GetAttribute("PointOfInterest") and f:GetAttribute("Centre")
			if typeof(centre) == "Vector3" then
				pois += 1
				local closest = math.huge
				for _, m in mobs do
					closest = math.min(closest, flat(m.CFrame.Position, centre))
				end
				check(closest <= 40, `{f.Name} has a mob marker within 40 studs ({closest})`)
			end
		end
		eq(pois, 3, "three outer-ring landmarks")
	end)

	test("ot-274: the Trapper reaches the ring and extracts feel pressure without being blocked", function()
		local trapper = killerAt.trapper
		local inRingTerritory = 0
		for _, p in patrols do
			local at = p.CFrame.Position
			if inRing(at) and flat(at, trapper.CFrame.Position) <= trapper:GetAttribute("TerritoryRadius") then
				inRingTerritory += 1
			end
		end
		check(inRingTerritory >= 1, "a Trapper patrol point in the outer ring")

		eq(#extracts, 3, "three extracts")
		for _, e in extracts do
			local name = e:GetAttribute("ExtractName")
			local threat = math.huge
			for _, m in mobs do
				local gap = toFootprint(e, m.CFrame.Position)
				check(gap > m:GetAttribute("Radius"), `a mob leash reaches into {name}`)
				threat = math.min(threat, gap)
			end
			-- A killer spawn or patrol point counts: the Shade walks past the Mule Trail.
			for _, list in { killers, patrols } do
				for _, k in list do
					threat = math.min(threat, toFootprint(e, k.CFrame.Position))
				end
			end
			check(threat <= 60, `{name} has a mob, killer or patrol point within 60 studs ({threat})`)
		end
	end)
end
