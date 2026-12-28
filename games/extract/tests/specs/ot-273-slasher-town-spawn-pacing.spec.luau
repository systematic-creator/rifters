-- Tests: OT-273 Slasher Town enemy distribution and spawn pacing after the OT-270 expansion.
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

	print("ot-273 Slasher Town spawn pacing")

	local SIZE, CORE = 500, 400
	local SPACING = 40 -- every mob marker (a Gremlin pack counts as one) is at least this far from the next
	-- The spots OT-273 moved, { x, z }: these must stand on clear ground.
	local MOVED = {
		{ 120, -15 }, -- Gremlins: the hardware store front
		{ 215, -50 }, -- Gremlins: Last Stop Gas
		{ -130, -150 }, -- Hollowed: the cornfield, short of the Cornfield Truck
		{ -70, 205 }, -- Hollowed: the Old Drive-In
		{ -110, -205 }, -- Hollowed: the Water Tower
		{ -40, 205 }, -- patrol point: the Old Drive-In approach
	}
	local src = MAPS_DIR .. "/slasher_town/src/map/"
	local manifest = loadModule(src .. "Manifest.luau")
	local scene = roblox.Instance.new("Folder")
	loadModule(src .. "Build.luau", buildEnv)(scene, manifest)

	local function tagged(tag: string)
		local out = {}
		for _, m in scene:GetDescendants() do
			if m:IsA("BasePart") and m:HasTag(tag) then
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
		return math.max(math.abs(p.X), math.abs(p.Z)) > CORE / 2
	end

	-- OT-334: Forest Cabin joins east of the town (its region starts at x = 250); this spec
	-- covers the Slasher Town region only, so keep the markers west of the shared edge.
	local function inTown(list)
		local out = {}
		for _, m in list do
			if m.CFrame.Position.X < 250 then
				table.insert(out, m)
			end
		end
		return out
	end
	local mobs, killers, patrols =
		inTown(tagged("EX_MobSpawn")), inTown(tagged("EX_KillerSpawn")), inTown(tagged("EX_PatrolPoint"))
	local rifts, loot, extracts =
		inTown(tagged("EX_RiftPoint")), inTown(tagged("EX_LootSpawn")), inTown(tagged("EX_Extract"))
	local killerAt = {}
	for _, k in killers do
		killerAt[k:GetAttribute("Killer")] = k
	end

	test("ot-273: counts, caps and respawn windows", function()
		local byMob = { gremlin = 0, hollowed = 0 }
		for _, m in mobs do
			local id = m:GetAttribute("Mob")
			byMob[id] += 1
			if id == "gremlin" then
				eq(m:GetAttribute("Radius"), 25, "Gremlin leash radius")
				eq(m:GetAttribute("PackSize"), 3, "Gremlin pack size")
			else
				eq(m:GetAttribute("Radius"), 35, "Hollowed leash radius")
			end
		end
		eq(byMob.gremlin, 7, "seven Gremlin packs")
		eq(byMob.hollowed, 7, "seven Hollowed markers")
		eq(#killers, 4, "four killer spawns")
		eq(#patrols, 28, "twenty-eight patrol points")
		eq(manifest.mobs.cap, 14, "alive cap (the mobile budget's maximum)")
		eq(manifest.mobs.raidTotalCap, 36, "raid total cap")
		eq(manifest.mobs.respawnSeconds[1], 70, "respawn window low")
		eq(manifest.mobs.respawnSeconds[2], 120, "respawn window high")
	end)

	test("ot-273: markers sit inside the footprint, and the moved ones on clear ground", function()
		local all = table.clone(mobs)
		for _, list in { killers, patrols } do
			table.move(list, 1, #list, #all + 1, all)
		end
		for _, m in all do
			local at = m.CFrame.Position
			local margin = math.max(m.Size.X, m.Size.Z) / 2
			check(
				math.abs(at.X) + margin <= SIZE / 2 and math.abs(at.Z) + margin <= SIZE / 2,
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

	test("ot-273: rift points stay calm", function()
		eq(#rifts, 3, "three rift points")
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

	test("ot-273: mobs cover the loot and the outer ring, spaced apart and clear of the lairs", function()
		eq(#loot, 38, "thirty-eight loot spots")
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
		check(covered >= 33, `coverage does not slip below this rebalance's 33 of 38 ({covered})`)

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
			if a:GetAttribute("Mob") == "gremlin" then
				-- The carnival packs stay outside the Clown's 60-stud core.
				check(flat(at, killerAt.carnival_clown.CFrame.Position) >= 60, "Gremlins clear of the Clown's core")
			else
				-- The Hollowed avoid every killer lair.
				for name, k in killerAt do
					check(flat(at, k.CFrame.Position) >= 40, `Hollowed clear of the {name} lair`)
				end
			end
		end
		check(ring >= 3, "mob markers reach the outer ring: " .. ring)

		local pois = 0
		for _, f in scene:GetDescendants() do
			local centre = f:GetAttribute("PointOfInterest") and f:GetAttribute("Centre")
			-- OT-334: only the Slasher Town region's points of interest.
			if typeof(centre) == "Vector3" and not string.find(f:GetFullName(), "forest_cabin", 1, true) then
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

	test("ot-273: the Slasher reaches the Drive-In and extracts feel pressure without being blocked", function()
		local slasher = killerAt.masked_slasher
		local inRingTerritory = 0
		for _, p in patrols do
			local at = p.CFrame.Position
			if inRing(at) and flat(at, slasher.CFrame.Position) <= slasher:GetAttribute("TerritoryRadius") then
				inRingTerritory += 1
			end
		end
		check(inRingTerritory >= 1, "a Slasher patrol point in the outer ring")

		eq(#extracts, 3, "three extracts")
		for _, e in extracts do
			local name = e:GetAttribute("ExtractName")
			local threat = math.huge
			for _, m in mobs do
				local gap = toFootprint(e, m.CFrame.Position)
				check(gap > m:GetAttribute("Radius"), `a mob leash reaches into {name}`)
				threat = math.min(threat, gap)
			end
			for _, k in killers do
				threat = math.min(threat, toFootprint(e, k.CFrame.Position))
			end
			check(threat <= 60, `{name} has a threat within 60 studs ({threat})`)
		end
	end)
end
