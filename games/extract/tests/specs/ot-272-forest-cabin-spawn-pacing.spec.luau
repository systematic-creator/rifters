-- Tests: OT-272 Forest Cabin enemy distribution and spawn pacing after the OT-269 expansion.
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

	print("ot-272 Forest Cabin spawn pacing")

	local SIZE, CORE = 420, 320
	local SPACING = 25 -- no packs on this map: every mob marker is at least this far from the next
	local src = MAPS_DIR .. "/forest_cabin/src/map/"
	local manifest = loadModule(src .. "Manifest.luau")
	local scene = roblox.Instance.new("Folder")
	loadModule(src .. "Build.luau", buildEnv)(scene, manifest)

	local function tagged(tag: string)
		local out = {}
		for _, m in scene.Markers:GetChildren() do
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

	local mobs, killers, patrols = tagged("EX_MobSpawn"), tagged("EX_KillerSpawn"), tagged("EX_PatrolPoint")
	local rifts, loot, extracts = tagged("EX_RiftPoint"), tagged("EX_LootSpawn"), tagged("EX_Extract")

	test("ot-272: counts, caps and respawn windows", function()
		local byMob = { thornling = 0, glimmer = 0 }
		for _, m in mobs do
			local id = m:GetAttribute("Mob")
			byMob[id] += 1
			eq(m:GetAttribute("Radius"), if id == "thornling" then 20 else 30, id .. " leash radius")
		end
		eq(byMob.thornling, 6, "six Thornling markers")
		eq(byMob.glimmer, 4, "four Glimmer markers")
		eq(#killers, 2, "two killer spawns")
		eq(#patrols, 13, "thirteen patrol points")
		eq(manifest.mobs.cap, 8, "alive cap")
		eq(manifest.mobs.raidTotalCap, 20, "raid total cap")
		eq(manifest.mobs.respawnSeconds[1], 80, "respawn window low")
		eq(manifest.mobs.respawnSeconds[2], 130, "respawn window high")
	end)

	test("ot-272: every spawn and patrol marker is inside the footprint and on clear ground", function()
		local solids = {}
		for _, p in scene:GetDescendants() do
			if
				p:IsA("BasePart")
				and p.CanCollide
				and p.Transparency < 1
				and p.Name ~= "Ground"
				and p.Parent ~= scene.Markers
			then
				table.insert(solids, p)
			end
		end
		local markers = table.clone(mobs)
		for _, list in { killers, patrols } do
			table.move(list, 1, #list, #markers + 1, markers)
		end
		for _, m in markers do
			local at = m.CFrame.Position
			local margin = math.max(m.Size.X, m.Size.Z) / 2
			check(
				math.abs(at.X) + margin <= SIZE / 2 and math.abs(at.Z) + margin <= SIZE / 2,
				`marker at {at.X}, {at.Z} is inside the footprint`
			)
			-- Nothing solid stands within 3 studs at body height (world bounding boxes).
			for _, s in solids do
				local c, cf, h = s.CFrame.Position, s.CFrame, s.Size / 2
				local function extent(axis: string): number
					return math.abs(cf.RightVector[axis]) * h.X
						+ math.abs(cf.UpVector[axis]) * h.Y
						+ math.abs(cf.LookVector[axis]) * h.Z
				end
				local dx = math.max(math.abs(at.X - c.X) - extent("X"), 0)
				local dz = math.max(math.abs(at.Z - c.Z) - extent("Z"), 0)
				local ey = extent("Y")
				if c.Y + ey > 0.6 and c.Y - ey < 5 then
					check(math.sqrt(dx * dx + dz * dz) >= 3, `{s.Name} crowds the marker at {at.X}, {at.Z}`)
				end
			end
		end
	end)

	test("ot-272: rift points stay calm", function()
		eq(#rifts, 2, "two rift points")
		for _, r in rifts do
			local at = r.CFrame.Position
			for _, m in mobs do
				check(flat(m.CFrame.Position, at) >= 40, "mob marker 40 studs from " .. r:GetAttribute("RiftId"))
			end
			for _, m in patrols do
				check(flat(m.CFrame.Position, at) >= 40, "patrol point 40 studs from " .. r:GetAttribute("RiftId"))
			end
			for _, m in killers do
				check(flat(m.CFrame.Position, at) >= 60, "killer spawn 60 studs from " .. r:GetAttribute("RiftId"))
			end
		end
	end)

	test("ot-272: mobs cover the loot, the outer ring and its landmarks, without clusters", function()
		eq(#loot, 13, "thirteen loot spots")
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
		eq(covered, #loot, "every loot spot has a mob marker within 60 studs")

		local ring = 0
		for i, a in mobs do
			if inRing(a.CFrame.Position) then
				ring += 1
			end
			for j = i + 1, #mobs do
				check(
					flat(a.CFrame.Position, mobs[j].CFrame.Position) >= SPACING,
					`mob markers {i} and {j} are at least {SPACING} studs apart`
				)
			end
		end
		check(ring >= 3, "mob markers reach the outer ring: " .. ring)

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

	test("ot-272: patrols spread into the ring and extracts feel pressure without being blocked", function()
		local boss, bride
		for _, k in killers do
			if k:GetAttribute("Killer") == "thornmother" then
				boss = k
			elseif k:GetAttribute("Killer") == "phantom_bride" then
				bride = k
			end
		end
		assert(boss and bride, "both killers placed")
		local origin, radius = boss.CFrame.Position, boss:GetAttribute("TerritoryRadius")
		local own, ringPoints = 0, 0
		for _, p in patrols do
			local at = p.CFrame.Position
			if flat(at, bride.CFrame.Position) > bride:GetAttribute("TerritoryRadius") then
				check((at - origin).Magnitude <= radius, "Thornmother point inside her territory")
				own += 1
				ringPoints += if inRing(at) then 1 else 0
			end
		end
		eq(own, 8, "the Thornmother keeps eight points")
		check(ringPoints >= 2, "the Thornmother patrols the outer ring: " .. ringPoints)

		eq(#extracts, 2, "two extracts")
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
