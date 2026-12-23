--!strict
-- Sundered Realm (high fantasy). Region 1: Ashgrove Keep (OT-148), a fallen high citadel.
-- Region 2: Whisperwood (OT-172), ancient ward-woods east of the keep.
-- Every region builds under Regions/<regionId> at its manifest origin, with coordinates
-- relative to that origin (docs/maps_genres.md section 2.1). The region builder lives in
-- this file for now: the offline tools and tests load Build.luau on its own (no require).
--
-- Axes: -Z is north (the Crown Gate and the keep spire), +Z is south (the approach and the
-- default rift). The curtain wall is a 300-stud square; the outer ash grove rings it.

type Gap = { lo: number, hi: number, top: number }
type Door = { side: string, at: number, w: number, h: number }
type Spot = { x: number, z: number, y: number?, t: string? }

local STONE = Color3.fromRGB(116, 118, 132)
local DARK_STONE = Color3.fromRGB(78, 80, 96)
local PALE_STONE = Color3.fromRGB(176, 172, 160)
local TRIM = Color3.fromRGB(189, 170, 119)
local ROOF = Color3.fromRGB(54, 60, 84)
local WOOD = Color3.fromRGB(92, 66, 46)
local IRON = Color3.fromRGB(58, 60, 66)
local GRASS = Color3.fromRGB(72, 88, 70)
local PATH = Color3.fromRGB(122, 118, 106)
local ROYAL = Color3.fromRGB(38, 58, 140)
local CRIMSON = Color3.fromRGB(128, 32, 40)
local WARD = Color3.fromRGB(88, 232, 208)
local EMBER = Color3.fromRGB(255, 150, 70)
local ASH_BARK = Color3.fromRGB(150, 146, 140)
local ASH_LEAF = Color3.fromRGB(150, 166, 140)
local CLOTH = Color3.fromRGB(150, 138, 112)

-- The building kit of one region: its folder, its Markers folder and helpers that place
-- everything relative to the region origin.
local function newKit(regions: Instance, regionId: string, origin: Vector3)
	local region = Instance.new("Folder")
	region.Name = regionId
	region.Parent = regions
	local markers = Instance.new("Folder")
	markers.Name = "Markers"
	markers.Parent = region

	local function at(x: number, y: number, z: number): CFrame
		return CFrame.new(origin + Vector3.new(x, y, z))
	end

	local function block(
		parent: Instance,
		name: string,
		size: Vector3,
		cf: CFrame,
		color: Color3,
		material: Enum.Material
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = material
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = parent
		return p
	end

	-- a flat decal on the ground (paving, roads, rugs): no collision, so it never fights the floor
	local function decal(
		parent: Instance,
		name: string,
		size: Vector3,
		cf: CFrame,
		color: Color3,
		material: Enum.Material
	)
		local p = block(parent, name, size, cf, color, material)
		p.CanCollide = false
		return p
	end

	local function wedge(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3): WedgePart
		local w = Instance.new("WedgePart")
		w.Name = name
		w.Size = size
		w.CFrame = cf
		w.Color = color
		w.Material = Enum.Material.Slate
		w.Anchored = true
		w.Parent = parent
		return w
	end

	local function light(part: BasePart, color: Color3, range: number, brightness: number)
		local l = Instance.new("PointLight")
		l.Color = color
		l.Range = range
		l.Brightness = brightness
		l.Shadows = false
		l.Parent = part
	end

	local function marker(tag: string, cf: CFrame, size: Vector3, attrs: { [string]: any }?): Part
		local p = Instance.new("Part")
		p.Name = tag
		p.Size = size
		p.CFrame = cf
		p.Anchored = true
		p.CanCollide = false
		p.Transparency = 1
		p:AddTag(tag)
		if attrs then
			for k, v in attrs do
				p:SetAttribute(k, v)
			end
		end
		p.Parent = markers
		return p
	end

	-- A straight wall from a to b along one axis ("x": runs along X at z = fixed), standing on
	-- the ground, with openings (gaps) cut from the floor to each gap's top. A gap lower than
	-- the wall gets a lintel above it.
	local function wallLine(
		parent: Instance,
		name: string,
		axis: string,
		fixed: number,
		a: number,
		b: number,
		h: number,
		t: number,
		gaps: { Gap },
		color: Color3,
		material: Enum.Material
	)
		table.sort(gaps, function(g1: Gap, g2: Gap): boolean
			return g1.lo < g2.lo
		end)
		local function piece(lo: number, hi: number, y0: number, y1: number)
			if hi - lo < 0.05 or y1 - y0 < 0.05 then
				return
			end
			local mid, len = (lo + hi) / 2, hi - lo
			if axis == "x" then
				block(parent, name, Vector3.new(len, y1 - y0, t), at(mid, (y0 + y1) / 2, fixed), color, material)
			else
				block(parent, name, Vector3.new(t, y1 - y0, len), at(fixed, (y0 + y1) / 2, mid), color, material)
			end
		end
		local cursor = a
		for _, g in gaps do
			piece(cursor, g.lo, 0, h)
			if g.top < h then
				piece(g.lo, g.hi, g.top, h)
			end
			cursor = g.hi
		end
		piece(cursor, b, 0, h)
	end

	-- A walled building on a footprint (cx, cz, w along X, d along Z). Walls sit inside the
	-- footprint; doors are { side = "n" | "s" | "e" | "w", at = offset along the wall from its
	-- centre, w = width, h = height }. The interior floor's top is at y = 0.4.
	local function hall(
		name: string,
		cx: number,
		cz: number,
		w: number,
		d: number,
		h: number,
		t: number,
		doors: { Door },
		color: Color3
	): Folder
		local f = Instance.new("Folder")
		f.Name = name
		f.Parent = region
		local function gapsFor(side: string, centre: number): { Gap }
			local gaps: { Gap } = {}
			for _, door in doors do
				if door.side == side then
					table.insert(
						gaps,
						{ lo = centre + door.at - door.w / 2, hi = centre + door.at + door.w / 2, top = door.h }
					)
				end
			end
			return gaps
		end
		local x0, x1, z0, z1 = cx - w / 2, cx + w / 2, cz - d / 2, cz + d / 2
		wallLine(f, "Wall", "x", z0 + t / 2, x0, x1, h, t, gapsFor("n", cx), color, Enum.Material.Slate)
		wallLine(f, "Wall", "x", z1 - t / 2, x0, x1, h, t, gapsFor("s", cx), color, Enum.Material.Slate)
		wallLine(f, "Wall", "z", x0 + t / 2, z0 + t, z1 - t, h, t, gapsFor("w", cz), color, Enum.Material.Slate)
		wallLine(f, "Wall", "z", x1 - t / 2, z0 + t, z1 - t, h, t, gapsFor("e", cz), color, Enum.Material.Slate)
		block(f, "Floor", Vector3.new(w - 2 * t, 0.4, d - 2 * t), at(cx, 0.2, cz), DARK_STONE, Enum.Material.Slate)
		block(f, "Roof", Vector3.new(w + 2, 1, d + 2), at(cx, h + 0.5, cz), ROOF, Enum.Material.Slate)
		block(f, "Plinth", Vector3.new(w + 1, 1.2, d + 1), at(cx, h - 0.6, cz), TRIM, Enum.Material.Sandstone).CanCollide =
			false
		return f
	end

	-- A gable roof on top of a hall's roof slab (ridge along X when alongX, else along Z).
	local function gable(
		parent: Instance,
		cx: number,
		cz: number,
		w: number,
		d: number,
		top: number,
		rise: number,
		alongX: boolean
	)
		if alongX then
			local half = (d + 2) / 2
			wedge(parent, "Gable", Vector3.new(w + 2, rise, half), at(cx, top + rise / 2, cz - half / 2), ROOF)
			wedge(
				parent,
				"Gable",
				Vector3.new(w + 2, rise, half),
				at(cx, top + rise / 2, cz + half / 2) * CFrame.Angles(0, math.pi, 0),
				ROOF
			)
			block(
				parent,
				"Ridge",
				Vector3.new(w + 2.4, 0.8, 1),
				at(cx, top + rise + 0.2, cz),
				TRIM,
				Enum.Material.Sandstone
			)
		else
			local half = (w + 2) / 2
			wedge(
				parent,
				"Gable",
				Vector3.new(d + 2, rise, half),
				at(cx - half / 2, top + rise / 2, cz) * CFrame.Angles(0, math.pi / 2, 0),
				ROOF
			)
			wedge(
				parent,
				"Gable",
				Vector3.new(d + 2, rise, half),
				at(cx + half / 2, top + rise / 2, cz) * CFrame.Angles(0, -math.pi / 2, 0),
				ROOF
			)
			block(
				parent,
				"Ridge",
				Vector3.new(1, 0.8, d + 2.4),
				at(cx, top + rise + 0.2, cz),
				TRIM,
				Enum.Material.Sandstone
			)
		end
	end

	-- A heraldic banner hanging flat against a face: normal is the face's outward axis.
	local function banner(
		parent: Instance,
		x: number,
		y: number,
		z: number,
		normal: string,
		color: Color3,
		length: number
	)
		local size = if normal == "x" then Vector3.new(0.3, length, 4.5) else Vector3.new(4.5, length, 0.3)
		block(parent, "Banner", size, at(x, y, z), color, Enum.Material.Fabric)
		local crest = if normal == "x" then Vector3.new(0.4, 1.6, 1.6) else Vector3.new(1.6, 1.6, 0.4)
		block(parent, "Crest", crest, at(x, y + length / 4, z), TRIM, Enum.Material.Metal)
	end

	-- A stepped spire: a stack of shrinking blocks from base, capped in gold.
	local function spire(
		parent: Instance,
		x: number,
		z: number,
		base: number,
		width: number,
		steps: number,
		stepH: number
	)
		local y = base
		for i = 1, steps do
			local s = width * (1 - (i - 1) / steps)
			block(parent, "Spire", Vector3.new(s, stepH, s), at(x, y + stepH / 2, z), ROOF, Enum.Material.Slate)
			y += stepH
		end
		block(parent, "Finial", Vector3.new(1.2, 6, 1.2), at(x, y + 3, z), TRIM, Enum.Material.Metal)
	end

	local function brazier(parent: Instance, x: number, z: number)
		block(parent, "BrazierFoot", Vector3.new(2, 3, 2), at(x, 1.5, z), DARK_STONE, Enum.Material.Slate)
		block(parent, "BrazierBowl", Vector3.new(3.4, 1, 3.4), at(x, 3.5, z), IRON, Enum.Material.Metal)
		local ember =
			block(parent, "Embers", Vector3.new(2.4, 0.5, 2.4), at(x, 4.25, z), EMBER, Enum.Material.SmoothPlastic)
		ember.CanCollide = false
		light(ember, EMBER, 22, 1.4)
	end

	return {
		region = region,
		markers = markers,
		at = at,
		block = block,
		decal = decal,
		wedge = wedge,
		light = light,
		marker = marker,
		wallLine = wallLine,
		hall = hall,
		gable = gable,
		banner = banner,
		spire = spire,
		brazier = brazier,
	}
end

local function buildAshgroveKeep(regions: Instance, regionId: string, origin: Vector3)
	local kit = newKit(regions, regionId, origin)
	local region = kit.region
	local at, block, decal, wedge, light, marker = kit.at, kit.block, kit.decal, kit.wedge, kit.light, kit.marker
	local wallLine, hall, gable, banner, spire, brazier =
		kit.wallLine, kit.hall, kit.gable, kit.banner, kit.spire, kit.brazier

	-- ground -----------------------------------------------------------------------------
	local ground = Instance.new("Folder")
	ground.Name = "Grounds"
	ground.Parent = region
	block(ground, "Ground", Vector3.new(440, 2, 440), at(0, -1, 0), GRASS, Enum.Material.Grass)
	decal(ground, "Courtyard", Vector3.new(124, 0.2, 96), at(0, 0.1, 30), PATH, Enum.Material.Cobblestone)
	decal(ground, "KingsRoad", Vector3.new(14, 0.2, 138), at(0, 0.1, 147), PATH, Enum.Material.Cobblestone)
	decal(ground, "HallApproach", Vector3.new(14, 0.2, 31), at(0, 0.1, -33.5), PATH, Enum.Material.Cobblestone)
	decal(ground, "CrownRoad", Vector3.new(12, 0.2, 80), at(0, 0.1, -175), PATH, Enum.Material.Cobblestone)
	decal(ground, "WestLane", Vector3.new(88, 0.2, 10), at(-106, 0.1, -80), PATH, Enum.Material.Cobblestone)
	decal(ground, "EastLane", Vector3.new(88, 0.2, 10), at(106, 0.1, 35), PATH, Enum.Material.Cobblestone)
	decal(ground, "WhisperwoodTrail", Vector3.new(60, 0.2, 10), at(180, 0.1, 35), PATH, Enum.Material.Ground)

	-- curtain wall ------------------------------------------------------------------------
	-- A 300-stud square ring, 4 studs thick and 20 high, shattered in places: breaches, broken
	-- tops with rubble at their feet, gatehouses north and south. Merlons crown the intact runs.
	local walls = Instance.new("Folder")
	walls.Name = "CurtainWall"
	walls.Parent = region
	local HALF, WALL_H, WALL_T = 150, 20, 4
	local seed = 148
	local function rand(): number
		seed = (seed * 48271) % 2147483647
		return seed / 2147483647
	end
	-- (axis, fixed, gaps as along-axis ranges): gates are 48 wide (the gatehouse towers fill
	-- 14 a side, leaving a 20-stud passage), breaches are 20 to 30 wide
	local sides: { { axis: string, fixed: number, gaps: { { number } } } } = {
		{ axis = "x", fixed = -HALF, gaps = { { -100, -78 }, { -24, 24 } } }, -- north
		{ axis = "x", fixed = HALF, gaps = { { -24, 24 }, { 78, 100 } } }, -- south
		{ axis = "z", fixed = -HALF, gaps = { { -92, -68 }, { 98, 122 } } }, -- west
		{ axis = "z", fixed = HALF, gaps = { { -122, -100 }, { 20, 50 } } }, -- east
	}
	for _, side in sides do
		-- solid runs between the corner towers (+-141) and the gaps
		local runs: { { number } } = {}
		local cursor = -141
		for _, g in side.gaps do
			table.insert(runs, { cursor, g[1] })
			cursor = g[2]
		end
		table.insert(runs, { cursor, 141 })
		for _, run in runs do
			local len = run[2] - run[1]
			local chunks = math.max(1, math.ceil(len / 20))
			local step = len / chunks
			for c = 1, chunks do
				local lo, hi = run[1] + (c - 1) * step, run[1] + c * step
				local broken = rand() < 0.22
				local h = if broken then 12 + math.floor(rand() * 4) else WALL_H
				wallLine(walls, "CurtainWall", side.axis, side.fixed, lo, hi, h, WALL_T, {}, STONE, Enum.Material.Slate)
				local mid = (lo + hi) / 2
				if broken then
					-- rubble at the inner foot of a broken run
					local inward = if side.fixed > 0 then -1 else 1
					local off = side.fixed + inward * 5.5
					local s = 2.5 + rand() * 2
					local cf = if side.axis == "x" then at(mid, s / 2, off) else at(off, s / 2, mid)
					block(
						walls,
						"Rubble",
						Vector3.new(s * 1.4, s, s),
						cf * CFrame.Angles(0, rand() * 3, 0),
						STONE,
						Enum.Material.Rock
					)
				else
					local n = math.floor((hi - lo) / 6)
					for m = 1, n do
						local u = lo + (m - 0.5) * (hi - lo) / n
						local cf = if side.axis == "x"
							then at(u, WALL_H + 1.5, side.fixed)
							else at(side.fixed, WALL_H + 1.5, u)
						local size = if side.axis == "x"
							then Vector3.new(2.6, 3, WALL_T)
							else Vector3.new(WALL_T, 3, 2.6)
						block(walls, "Merlon", size, cf, STONE, Enum.Material.Slate)
					end
					-- an outer buttress and two arrow slits on every intact run
					local out = if side.fixed > 0 then 1 else -1
					local face = side.fixed + out * WALL_T / 2
					if side.axis == "x" then
						block(
							walls,
							"Buttress",
							Vector3.new(3, 14, 2.5),
							at(mid, 7, face + out * 1.25),
							DARK_STONE,
							Enum.Material.Slate
						)
					else
						block(
							walls,
							"Buttress",
							Vector3.new(2.5, 14, 3),
							at(face + out * 1.25, 7, mid),
							DARK_STONE,
							Enum.Material.Slate
						)
					end
					for _, du in { -6, 6 } do
						local slit = if side.axis == "x"
							then block(
								walls,
								"ArrowSlit",
								Vector3.new(0.8, 3.4, 0.2),
								at(mid + du, 13, face + out * 0.1),
								IRON,
								Enum.Material.Slate
							)
							else block(
								walls,
								"ArrowSlit",
								Vector3.new(0.2, 3.4, 0.8),
								at(face + out * 0.1, 13, mid + du),
								IRON,
								Enum.Material.Slate
							)
						slit.CanCollide = false
					end
				end
			end
		end
		-- breaches: tumbled stone off to the sides of each opening (gates excepted)
		for _, g in side.gaps do
			if g[2] - g[1] < 40 then
				for _, u in { g[1] + 2.5, g[2] - 2.5 } do
					local outward = if side.fixed > 0 then 1 else -1
					local off = side.fixed + outward * 5
					local cf = if side.axis == "x" then at(u, 1.6, off) else at(off, 1.6, u)
					block(
						walls,
						"Rubble",
						Vector3.new(4, 3.2, 3.4),
						cf * CFrame.Angles(0, rand() * 3, 0),
						STONE,
						Enum.Material.Rock
					)
				end
			end
		end
	end
	-- corner towers with stepped spires
	for _, cx in { -HALF, HALF } do
		for _, cz in { -HALF, HALF } do
			block(walls, "CornerTower", Vector3.new(18, 44, 18), at(cx, 22, cz), STONE, Enum.Material.Slate)
			block(walls, "TowerCornice", Vector3.new(21, 2, 21), at(cx, 45, cz), TRIM, Enum.Material.Sandstone)
			spire(walls, cx, cz, 46, 14, 4, 8)
			-- heraldry on the two outward faces, arrow slits on all four
			local sx, sz = if cx > 0 then 1 else -1, if cz > 0 then 1 else -1
			banner(walls, cx + sx * 9.15, 30, cz, "x", if cz < 0 then ROYAL else CRIMSON, 14)
			banner(walls, cx, 30, cz + sz * 9.15, "z", if cx < 0 then ROYAL else CRIMSON, 14)
			for _, y in { 14, 36 } do
				for _, f in { -1, 1 } do
					block(
						walls,
						"ArrowSlit",
						Vector3.new(0.2, 3.4, 0.8),
						at(cx + f * 9.1, y, cz + 4),
						IRON,
						Enum.Material.Slate
					).CanCollide =
						false
					block(
						walls,
						"ArrowSlit",
						Vector3.new(0.8, 3.4, 0.2),
						at(cx - 4, y, cz + f * 9.1),
						IRON,
						Enum.Material.Slate
					).CanCollide =
						false
				end
			end
		end
	end

	-- gatehouses: the King's Gate (south) and the Crown Gate (north) --------------------------
	local gates = Instance.new("Folder")
	gates.Name = "Gatehouses"
	gates.Parent = region
	for _, gz in { HALF, -HALF } do
		local out = if gz > 0 then 1 else -1
		for _, gx in { -17, 17 } do
			block(gates, "GateTower", Vector3.new(14, 32, 16), at(gx, 16, gz), STONE, Enum.Material.Slate)
			block(gates, "GateCornice", Vector3.new(16, 2, 18), at(gx, 33, gz), TRIM, Enum.Material.Sandstone)
			spire(gates, gx, gz, 34, 10, 3, 6)
			banner(gates, gx, 20, gz + out * 8.15, "z", if gx < 0 then ROYAL else CRIMSON, 14)
		end
		block(gates, "GateArch", Vector3.new(20, 10, 16), at(0, 27, gz), STONE, Enum.Material.Slate)
		block(gates, "Portcullis", Vector3.new(20, 3, 1), at(0, 20.5, gz - out * 6), IRON, Enum.Material.DiamondPlate)
		local ward = block(
			gates,
			"GateWard",
			Vector3.new(3, 3, 0.6),
			at(0, 27, gz + out * 8.3) * CFrame.Angles(0, 0, math.rad(45)),
			WARD,
			Enum.Material.Neon
		)
		ward.CanCollide = false
		local torch = block(
			gates,
			"GateLantern",
			Vector3.new(1.2, 1.6, 1.2),
			at(0, 22.8, gz + out * 8.6),
			EMBER,
			Enum.Material.Glass
		)
		torch.CanCollide = false
		light(torch, EMBER, 20, 1.2)
	end
	-- guard posts inside the King's Gate (a dry camp cot, no drink)
	local guard = hall("GuardPost", -40, 134, 14, 12, 10, 1.5, { { side = "e", at = 0, w = 5, h = 8 } }, DARK_STONE)
	block(guard, "CampCot", Vector3.new(3, 1.2, 6.5), at(-43.5, 1, 133.5), WOOD, Enum.Material.Wood)
	block(guard, "Bedroll", Vector3.new(2.6, 0.4, 6), at(-43.5, 1.8, 133.5), CLOTH, Enum.Material.Fabric)
	local store = hall("GateStore", 40, 134, 14, 12, 10, 1.5, { { side = "w", at = 0, w = 5, h = 8 } }, DARK_STONE)
	block(store, "Sacks", Vector3.new(3, 2, 3), at(44, 1.4, 132), CLOTH, Enum.Material.Fabric)

	-- the great hall --------------------------------------------------------------------
	local HX, HZ, HW, HD, HH = 0, -70, 64, 40, 22
	local great = hall("GreatHall", HX, HZ, HW, HD, HH, 2, {
		{ side = "s", at = 0, w = 10, h = 14 },
		{ side = "e", at = 0, w = 6, h = 10 },
		{ side = "w", at = 0, w = 6, h = 10 },
	}, STONE)
	gable(great, HX, HZ, HW, HD, HH + 1, 9, true)
	for _, px in { -14, 14 } do
		for _, pz in { -80, -70, -60 } do
			block(
				great,
				"Pillar",
				Vector3.new(2.6, HH - 0.4, 2.6),
				at(px, 0.4 + (HH - 0.4) / 2, pz),
				PALE_STONE,
				Enum.Material.Marble
			)
		end
		for _, tz in { -79, -61 } do
			local tx = px * 22 / 14
			block(great, "LongTable", Vector3.new(4, 3, 10), at(tx, 1.9, tz), WOOD, Enum.Material.Wood)
			block(great, "Bench", Vector3.new(1.4, 1.6, 10), at(tx - 3.4, 1.2, tz), WOOD, Enum.Material.Wood)
			block(great, "Bench", Vector3.new(1.4, 1.6, 10), at(tx + 3.4, 1.2, tz), WOOD, Enum.Material.Wood)
		end
	end
	block(great, "Dais", Vector3.new(24, 1.2, 8), at(0, 1, -84), PALE_STONE, Enum.Material.Marble)
	block(great, "Throne", Vector3.new(5, 3, 4), at(0, 3.1, -85.5), PALE_STONE, Enum.Material.Marble)
	block(great, "ThroneBack", Vector3.new(5, 9, 1), at(0, 6.1, -87.5), TRIM, Enum.Material.Sandstone)
	for _, bx in { -10, 10 } do
		banner(great, bx, 12, -87.85, "z", ROYAL, 12)
	end
	for _, bx in { -20, 20 } do
		banner(great, bx, 13, -49.85, "z", CRIMSON, 14)
	end
	for _, sx in { -29.5, 29.5 } do
		local sconce = block(great, "Sconce", Vector3.new(1, 1.4, 1.4), at(sx, 9, -74), EMBER, Enum.Material.Glass)
		sconce.CanCollide = false
		light(sconce, EMBER, 24, 1.1)
	end
	-- the keep: hollow ward room on the ground, the citadel's tallest spire above
	local keep = hall("Keep", 0, -118, 26, 26, 16, 2, { { side = "s", at = 0, w = 6, h = 10 } }, STONE)
	block(keep, "KeepTower", Vector3.new(24, 44, 24), at(0, 17 + 22, -118), STONE, Enum.Material.Slate)
	block(keep, "KeepCornice", Vector3.new(28, 2, 28), at(0, 62, -118), TRIM, Enum.Material.Sandstone)
	spire(keep, 0, -118, 63, 18, 4, 10)
	for _, face in
		{
			{ x = 0, z = -105.85, n = "z" },
			{ x = 0, z = -130.15, n = "z" },
			{ x = 12.15, z = -118, n = "x" },
			{ x = -12.15, z = -118, n = "x" },
		}
	do
		local size = if face.n == "x" then Vector3.new(0.4, 7, 2.4) else Vector3.new(2.4, 7, 0.4)
		local rune = block(keep, "KeepRune", size, at(face.x, 48, face.z), WARD, Enum.Material.Neon)
		rune.CanCollide = false
	end
	block(keep, "WardPedestal", Vector3.new(3, 3.6, 3), at(0, 2.2, -120), PALE_STONE, Enum.Material.Marble)
	local wardStone = block(keep, "WardStone", Vector3.new(1.6, 1.6, 1.6), at(0, 4.8, -120), WARD, Enum.Material.Neon)
	wardStone.CanCollide = false
	light(wardStone, WARD, 18, 0.9)

	-- the rune-warded chapel, with its west colonnade -----------------------------------------
	local CX, CZ, CW, CD, CH = 95, -55, 36, 56, 20
	local chapel = hall("Chapel", CX, CZ, CW, CD, CH, 2, {
		{ side = "s", at = 0, w = 8, h = 12 },
		{ side = "w", at = 0, w = 6, h = 10 },
	}, PALE_STONE)
	gable(chapel, CX, CZ, CW, CD, CH + 1, 10, false)
	block(chapel, "BellSpire", Vector3.new(8, 14, 8), at(CX, CH + 8, -76), PALE_STONE, Enum.Material.Marble)
	spire(chapel, CX, -76, CH + 15, 8, 3, 6)
	for _, pz in { -70, -64, -58, -52, -46, -40 } do
		for _, px in { 86, 104 } do
			block(chapel, "Pew", Vector3.new(7, 1.6, 1.5), at(px, 1.2, pz), WOOD, Enum.Material.Wood)
		end
	end
	block(chapel, "Altar", Vector3.new(10, 3.5, 4), at(CX, 2.15, -77), PALE_STONE, Enum.Material.Marble)
	for i, rz in { -1, 1 } do
		local rune = block(
			chapel,
			"WardSigil",
			Vector3.new(0.6, 6, 0.4),
			at(CX + rz * 2.2, 11, -80.8) * CFrame.Angles(0, 0, math.rad(if i == 1 then 30 else -30)),
			WARD,
			Enum.Material.Neon
		)
		rune.CanCollide = false
	end
	for _, px in { 84, 106 } do
		block(chapel, "RunePylon", Vector3.new(1.6, 6, 1.6), at(px, 3.4, -78), PALE_STONE, Enum.Material.Marble)
		local cap = block(chapel, "PylonRune", Vector3.new(1, 1, 1), at(px, 6.9, -78), WARD, Enum.Material.Neon)
		cap.CanCollide = false
	end
	local altarGlow =
		block(chapel, "AltarCandles", Vector3.new(6, 0.6, 1), at(CX, 4.2, -77), EMBER, Enum.Material.SmoothPlastic)
	altarGlow.CanCollide = false
	light(altarGlow, WARD, 26, 1)
	for _, wz in { -70, -55, -40 } do
		for _, wx in { 76.85, 113.15 } do
			block(chapel, "Lancet", Vector3.new(0.3, 9, 3), at(wx, 11, wz), ROYAL, Enum.Material.Glass)
		end
	end
	for _, pz in { -80, -68, -42, -30 } do
		block(chapel, "Colonnade", Vector3.new(2.5, 16, 2.5), at(72, 8, pz), PALE_STONE, Enum.Material.Marble)
	end
	block(chapel, "ColonnadeBeam", Vector3.new(2.5, 1.5, 53), at(72, 16.75, -55), TRIM, Enum.Material.Sandstone)
	for _, bx in { 86.5, 103.5 } do
		banner(chapel, bx, 12, -26.85, "z", ROYAL, 10)
	end

	-- the armoury ------------------------------------------------------------------------
	local AX, AZ = -95, -55
	local armoury = hall("Armoury", AX, AZ, 40, 32, 16, 2, {
		{ side = "e", at = 0, w = 8, h = 11 },
		{ side = "s", at = 0, w = 6, h = 10 },
	}, STONE)
	for _, rx in { -108, -98, -88 } do
		block(armoury, "WeaponRack", Vector3.new(8, 6, 0.6), at(rx, 4, -68.7), WOOD, Enum.Material.Wood)
		for k = -1, 1 do
			block(armoury, "Sword", Vector3.new(0.4, 5, 0.2), at(rx + k * 2.4, 4, -68.3), IRON, Enum.Material.Metal)
		end
	end
	for _, sz in { -62, -50 } do
		local shield =
			block(armoury, "Shield", Vector3.new(0.4, 3.6, 3.6), at(-112.8, 7, sz), CRIMSON, Enum.Material.Metal)
		shield.Shape = Enum.PartType.Cylinder
		block(armoury, "ShieldBoss", Vector3.new(0.4, 1, 1), at(-112.4, 7, sz), TRIM, Enum.Material.Metal)
	end
	block(armoury, "ArmingTable", Vector3.new(10, 3, 4), at(-98, 1.9, -52), WOOD, Enum.Material.Wood)
	block(armoury, "Whetstone", Vector3.new(2, 2.4, 2), at(-84, 1.6, -44), PALE_STONE, Enum.Material.Rock)
	local forge =
		block(armoury, "ArmouryLamp", Vector3.new(1, 1.4, 1.4), at(-112.5, 9, -44), EMBER, Enum.Material.Glass)
	forge.CanCollide = false
	light(forge, EMBER, 22, 1)
	banner(armoury, -74.85, 11, -46, "x", CRIMSON, 8)

	-- the barracks (dry cots only) ------------------------------------------------------------
	local BX, BZ = -95, 60
	local barracks = hall("Barracks", BX, BZ, 44, 28, 14, 1.5, {
		{ side = "e", at = 0, w = 6, h = 10 },
		{ side = "n", at = 0, w = 6, h = 10 },
	}, STONE)
	gable(barracks, BX, BZ, 44, 28, 15, 7, true)
	for _, bx in { -110, -102, -94, -86 } do
		block(barracks, "Cot", Vector3.new(3, 1.2, 6.5), at(bx, 1, 67.5), WOOD, Enum.Material.Wood)
		block(barracks, "Bedroll", Vector3.new(2.6, 0.4, 6), at(bx, 1.8, 67.5), CLOTH, Enum.Material.Fabric)
	end
	block(barracks, "ColdHearth", Vector3.new(2.5, 4, 6), at(-114.25, 2.4, 56), DARK_STONE, Enum.Material.Slate)
	local barracksLamp = block(barracks, "Lantern", Vector3.new(1, 1.4, 1), at(-75, 8, 52), EMBER, Enum.Material.Glass)
	barracksLamp.CanCollide = false
	light(barracksLamp, EMBER, 20, 0.9)

	-- the crypt stairs (mood only: a sealed iron gate at the foot, no remains) -------------------
	local crypt = hall("Crypt", 95, 70, 26, 30, 14, 1.5, { { side = "w", at = 0, w = 6, h = 13 } }, DARK_STONE)
	-- a podium floor 3 studs up, with a stairwell cut down to the sealed gate in the east
	block(crypt, "Podium", Vector3.new(12.5, 2.6, 27), at(89.75, 1.7, 70), DARK_STONE, Enum.Material.Slate)
	block(crypt, "Podium", Vector3.new(10.5, 2.6, 7.5), at(101.25, 1.7, 60.25), DARK_STONE, Enum.Material.Slate)
	block(crypt, "Podium", Vector3.new(10.5, 2.6, 7.5), at(101.25, 1.7, 79.75), DARK_STONE, Enum.Material.Slate)
	for i = 1, 3 do
		local top = 3 - i * 0.75
		block(
			crypt,
			"CryptStair",
			Vector3.new(1.5, top - 0.4, 12),
			at(96 + (i - 0.5) * 1.5, (top + 0.4) / 2, 70),
			STONE,
			Enum.Material.Slate
		)
	end
	block(crypt, "SealedGate", Vector3.new(0.6, 7, 5), at(106.2, 3.5, 70), IRON, Enum.Material.DiamondPlate)
	for i = 1, 4 do
		local top = (5 - i) * 0.75
		block(
			crypt,
			"EntryStair",
			Vector3.new(1.5, top, 6),
			at(82 - (i - 0.5) * 1.5, top / 2, 70),
			STONE,
			Enum.Material.Slate
		)
	end
	local cryptLamp =
		block(crypt, "CryptRune", Vector3.new(0.4, 1.4, 1.4), at(106.3, 8.5, 70), WARD, Enum.Material.Neon)
	cryptLamp.CanCollide = false
	light(cryptLamp, WARD, 16, 0.8)
	block(crypt, "Obelisk", Vector3.new(3, 10, 3), at(95, 20, 70), PALE_STONE, Enum.Material.Marble)

	-- the bannered courtyard ------------------------------------------------------------------
	local court = Instance.new("Folder")
	court.Name = "Courtyard"
	court.Parent = region
	block(court, "StatuePlinth", Vector3.new(12, 3, 12), at(0, 1.5, 30), PALE_STONE, Enum.Material.Marble)
	block(court, "StatueLegs", Vector3.new(4, 8, 2.5), at(0, 7, 30), PALE_STONE, Enum.Material.Marble)
	block(court, "StatueBody", Vector3.new(5.5, 7, 3), at(0, 14.5, 30), PALE_STONE, Enum.Material.Marble)
	block(court, "StatuePauldrons", Vector3.new(8, 1.6, 3.4), at(0, 18.8, 30), PALE_STONE, Enum.Material.Marble)
	block(court, "StatueHelm", Vector3.new(2.6, 3, 2.6), at(0, 21.1, 30), PALE_STONE, Enum.Material.Marble)
	block(court, "StatueBlade", Vector3.new(0.8, 12, 0.4), at(0, 9, 27.8), PALE_STONE, Enum.Material.Marble)
	for _, pos in { { -50, -5 }, { 50, -5 }, { -50, 25 }, { 50, 25 }, { -50, 55 }, { 50, 55 }, { -25, 72 }, { 25, 72 } } do
		local x, z = pos[1], pos[2]
		block(court, "BannerPole", Vector3.new(0.6, 18, 0.6), at(x, 9, z), IRON, Enum.Material.Metal)
		block(court, "BannerBar", Vector3.new(4.4, 0.4, 0.4), at(x, 17, z + 0.5), TRIM, Enum.Material.Metal)
		block(
			court,
			"PoleBanner",
			Vector3.new(4, 9, 0.2),
			at(x, 12.3, z + 0.8),
			if x < 0 then ROYAL else CRIMSON,
			Enum.Material.Fabric
		).CanCollide =
			false
	end
	for _, pos in { { -20, 10 }, { 20, 10 }, { -20, 50 }, { 20, 50 } } do
		brazier(court, pos[1], pos[2])
	end
	-- a supply wagon (empty sacks and crates, no drink) and fallen banners
	block(court, "Wagon", Vector3.new(5, 2.4, 9), at(-42, 2.2, 2), WOOD, Enum.Material.Wood)
	for _, wz in { -1.5, 5.5 } do
		for _, wx in { -44.8, -39.2 } do
			local wheel = block(court, "Wheel", Vector3.new(0.6, 3, 3), at(wx, 1.5, wz), WOOD, Enum.Material.Wood)
			wheel.Shape = Enum.PartType.Cylinder
		end
	end
	block(court, "Crate", Vector3.new(3, 3, 3), at(36, 1.5, 61), WOOD, Enum.Material.WoodPlanks)
	block(court, "Crate", Vector3.new(2.4, 2.4, 2.4), at(-26, 1.2, 94), WOOD, Enum.Material.WoodPlanks)
	block(court, "FallenBanner", Vector3.new(4, 0.3, 9), at(-33, 0.15, 92), ROYAL, Enum.Material.Fabric).CanCollide =
		false
	block(court, "Crate", Vector3.new(3, 3, 3), at(38, 1.5, -26), WOOD, Enum.Material.WoodPlanks)
	-- a toppled standard beside the west braziers, and an offering chest at the statue's feet
	block(court, "ToppledStandard", Vector3.new(0.6, 0.6, 14), at(-36, 0.3, 64), IRON, Enum.Material.Metal)
	block(court, "FallenStandardCloth", Vector3.new(4, 0.3, 6), at(-38.4, 0.15, 66), ROYAL, Enum.Material.Fabric).CanCollide =
		false
	block(court, "OfferingStep", Vector3.new(6, 0.8, 3), at(25, 0.4, 30), PALE_STONE, Enum.Material.Marble)
	-- inner corners: a fallen tower's debris (NW), a collapsed scaffold (NE), a supply corner (SE)
	for i, pos in { { -124, -130 }, { -132, -120 }, { -118, -122 } } do
		block(
			court,
			"FallenStone",
			Vector3.new(6 - i, 4 - i * 0.5, 5),
			at(pos[1], (4 - i * 0.5) / 2, pos[2]),
			STONE,
			Enum.Material.Rock
		)
	end
	block(court, "ScaffoldPost", Vector3.new(1, 14, 1), at(124, 7, -124), WOOD, Enum.Material.Wood)
	block(court, "ScaffoldPost", Vector3.new(1, 14, 1), at(132, 7, -132), WOOD, Enum.Material.Wood)
	block(court, "ScaffoldBoard", Vector3.new(12, 0.6, 3), at(124, 0.3, -132), WOOD, Enum.Material.Wood)
	block(court, "Crate", Vector3.new(3, 3, 3), at(105, 1.5, 100), WOOD, Enum.Material.WoodPlanks)
	block(court, "Crate", Vector3.new(3, 3, 3), at(100, 1.5, 105), WOOD, Enum.Material.WoodPlanks)

	-- the outer ash grove ---------------------------------------------------------------------
	local grove = Instance.new("Folder")
	grove.Name = "AshGrove"
	grove.Parent = region
	-- places kept free of trees and boulders: rifts, extracts, spawns, camps, the trail and roads
	local keepOut: { { number } } = {
		{ 0, 195, 30 },
		{ -192, -40, 22 },
		{ 192, -60, 22 },
		{ 0, -185, 22 },
		{ -190, 110, 20 },
		{ 190, 100, 20 },
		{ -132, 188, 28 },
		{ -148, -192, 24 },
		{ 175, -155, 18 },
		{ 195, 35, 22 },
		{ 0, -200, 16 },
	}
	local function clear(x: number, z: number, r: number): boolean
		if math.abs(x) < 168 + r and math.abs(z) < 168 + r then
			return false -- the wall, its towers and the walk round it
		end
		if math.abs(x) > 212 - r or math.abs(z) > 212 - r then
			return false
		end
		if math.abs(x) < 10 + r and z > 0 then
			return false -- the King's Road
		end
		if z > 25 - r and z < 45 + r and x > 0 then
			return false -- the Whisperwood trail
		end
		for _, k in keepOut do
			local dx, dz = x - k[1], z - k[2]
			if dx * dx + dz * dz < (k[3] + r) * (k[3] + r) then
				return false
			end
		end
		return true
	end
	-- waystones up the King's Road, each with a ward rune facing the road
	for _, pos in { { -12, 120 }, { 12, 120 }, { -12, 168 }, { 12, 168 } } do
		local side = if pos[1] < 0 then 1 else -1
		block(grove, "Waystone", Vector3.new(1.6, 6, 1.6), at(pos[1], 3, pos[2]), PALE_STONE, Enum.Material.Rock)
		local rune = block(
			grove,
			"WaystoneRune",
			Vector3.new(0.2, 1.6, 0.8),
			at(pos[1] + side * 0.9, 4, pos[2]),
			WARD,
			Enum.Material.SmoothPlastic
		)
		rune.CanCollide = false
	end
	local trees, tries = 0, 0
	while trees < 72 and tries < 3000 do
		tries += 1
		local x, z = (rand() * 2 - 1) * 210, (rand() * 2 - 1) * 210
		if clear(x, z, 6) then
			trees += 1
			local h = 12 + rand() * 8
			block(grove, "AshTrunk", Vector3.new(2, h, 2), at(x, h / 2, z), ASH_BARK, Enum.Material.Wood)
			local crown =
				block(grove, "AshCrown", Vector3.new(11, 11, 11), at(x, h + 3, z), ASH_LEAF, Enum.Material.LeafyGrass)
			crown.Shape = Enum.PartType.Ball
			crown.CanCollide = false
			local top =
				block(grove, "AshCrown", Vector3.new(7, 7, 7), at(x, h + 8.5, z), ASH_LEAF, Enum.Material.LeafyGrass)
			top.Shape = Enum.PartType.Ball
			top.CanCollide = false
			table.insert(keepOut, { x, z, 7 })
		end
	end
	local stones, stoneTries = 0, 0
	while stones < 18 and stoneTries < 1000 do
		stoneTries += 1
		local x, z = (rand() * 2 - 1) * 210, (rand() * 2 - 1) * 210
		if clear(x, z, 3) then
			stones += 1
			local s = 2 + rand() * 3
			block(
				grove,
				"Boulder",
				Vector3.new(s * 1.3, s, s),
				at(x, s / 2, z) * CFrame.Angles(0, rand() * 3, 0),
				STONE,
				Enum.Material.Rock
			)
			table.insert(keepOut, { x, z, 4 })
		end
	end
	-- the besiegers' old camp (south-west): tents, a cold fire ring, a standard
	local camp = Instance.new("Folder")
	camp.Name = "SiegeCamp"
	camp.Parent = grove
	for _, pos in { { -140, 196 }, { -124, 178 }, { -150, 180 } } do
		local x, z = pos[1], pos[2]
		wedge(camp, "Tent", Vector3.new(6, 5, 3.5), at(x, 2.5, z - 1.75), CLOTH)
		wedge(camp, "Tent", Vector3.new(6, 5, 3.5), at(x, 2.5, z + 1.75) * CFrame.Angles(0, math.pi, 0), CLOTH)
	end
	for k = 0, 5 do
		local a = k * math.pi / 3
		block(
			camp,
			"FireRing",
			Vector3.new(1.2, 0.8, 1.2),
			at(-132 + math.cos(a) * 2.4, 0.4, 188 + math.sin(a) * 2.4),
			DARK_STONE,
			Enum.Material.Rock
		)
	end
	block(camp, "Standard", Vector3.new(0.5, 14, 0.5), at(-116, 7, 190), WOOD, Enum.Material.Wood)
	block(camp, "StandardCloth", Vector3.new(3.5, 7, 0.2), at(-114, 10.5, 190), CRIMSON, Enum.Material.Fabric).CanCollide =
		false
	block(camp, "Crate", Vector3.new(3, 3, 3), at(-120, 1.5, 202), WOOD, Enum.Material.WoodPlanks)
	local campLamp =
		block(camp, "CampLantern", Vector3.new(1, 1.4, 1), at(-116, 12.5, 190.6), EMBER, Enum.Material.Glass)
	campLamp.CanCollide = false
	light(campLamp, EMBER, 22, 1)
	-- the standing-stone shrine (north-west)
	local shrine = Instance.new("Folder")
	shrine.Name = "Shrine"
	shrine.Parent = grove
	for k = 0, 4 do
		local a = k * 2 * math.pi / 5
		local x, z = -148 + math.cos(a) * 12, -192 + math.sin(a) * 12
		block(
			shrine,
			"StandingStone",
			Vector3.new(1.6, 9, 2.6),
			at(x, 4.5, z) * CFrame.Angles(0, -a, 0),
			PALE_STONE,
			Enum.Material.Rock
		)
		if k % 2 == 0 then
			local rune = block(
				shrine,
				"StoneRune",
				Vector3.new(0.3, 2.4, 0.8),
				at(x - math.cos(a) * 0.95, 5.5, z - math.sin(a) * 0.95) * CFrame.Angles(0, -a, 0),
				WARD,
				Enum.Material.Neon
			)
			rune.CanCollide = false
		end
	end
	local altar = block(shrine, "AltarStone", Vector3.new(5, 2, 3), at(-148, 1, -192), PALE_STONE, Enum.Material.Rock)
	light(altar, WARD, 18, 0.7)
	-- a ruined watch post (north-east)
	block(grove, "WatchStump", Vector3.new(10, 12, 10), at(178, 6, -158), STONE, Enum.Material.Slate)
	block(
		grove,
		"WatchRubble",
		Vector3.new(4, 2.4, 3),
		at(170, 1.2, -150) * CFrame.Angles(0, 0.6, 0),
		STONE,
		Enum.Material.Rock
	)
	-- the sealed gate toward Whisperwood (OT-167 / OT-172 open it), at the end of the trail
	local trail = Instance.new("Folder")
	trail.Name = "WhisperwoodGate"
	trail.Parent = grove
	for _, gz in { 27, 43 } do
		block(trail, "GatePost", Vector3.new(4, 16, 4), at(212, 8, gz), STONE, Enum.Material.Slate)
		block(trail, "PostCap", Vector3.new(5, 1, 5), at(212, 16.5, gz), TRIM, Enum.Material.Sandstone)
	end
	block(trail, "GateLintel", Vector3.new(4, 3, 20), at(212, 18.5, 35), STONE, Enum.Material.Slate)
	block(trail, "SealedDoors", Vector3.new(1, 13, 12), at(212, 6.5, 35), IRON, Enum.Material.DiamondPlate)
	local seal = block(
		trail,
		"WardSeal",
		Vector3.new(0.4, 3, 3),
		at(211.3, 8, 35) * CFrame.Angles(math.rad(45), 0, 0),
		WARD,
		Enum.Material.Neon
	)
	seal.CanCollide = false
	light(seal, WARD, 16, 0.8)

	-- detail pass: buttresses, lancets, rose windows, chandeliers, carpets, flagstones ------------
	local detail = Instance.new("Folder")
	detail.Name = "Detail"
	detail.Parent = region
	local function plate(name: string, size: Vector3, cf: CFrame, color: Color3)
		block(detail, name, size, cf, color, Enum.Material.SmoothPlastic).CanCollide = false
	end
	-- great hall: buttresses on the north and side walls, lancets, a rose window, chandeliers
	for _, bx in { -24, -8, 8, 24 } do
		block(detail, "Buttress", Vector3.new(3, 16, 2.5), at(bx, 8, -91.25), DARK_STONE, Enum.Material.Slate)
	end
	for _, sx in { -1, 1 } do
		for _, bz in { -82, -58 } do
			block(detail, "Buttress", Vector3.new(2.5, 16, 3), at(sx * 33.25, 8, bz), DARK_STONE, Enum.Material.Slate)
		end
		for _, wz in { -76, -64 } do
			plate("Lancet", Vector3.new(0.2, 8, 2), at(sx * 32.1, 12, wz), ROYAL)
		end
	end
	plate("RoseWindow", Vector3.new(5, 5, 0.2), at(0, 18, -49.9) * CFrame.Angles(0, 0, math.rad(45)), ROYAL)
	plate("RoseHeart", Vector3.new(2, 2, 0.2), at(0, 18, -49.7) * CFrame.Angles(0, 0, math.rad(45)), TRIM)
	for _, cz in { -78, -62 } do
		block(detail, "Chain", Vector3.new(0.3, 5.5, 0.3), at(0, 19.25, cz), IRON, Enum.Material.Metal).CanCollide =
			false
		local ring = block(
			detail,
			"Chandelier",
			Vector3.new(0.6, 6, 6),
			at(0, 16.2, cz) * CFrame.Angles(0, 0, math.rad(90)),
			IRON,
			Enum.Material.Metal
		)
		ring.Shape = Enum.PartType.Cylinder
		ring.CanCollide = false
	end
	block(detail, "HallCarpet", Vector3.new(6, 0.1, 30), at(0, 0.45, -67), CRIMSON, Enum.Material.Fabric).CanCollide =
		false
	-- keep: arrow slits up the tower and a balcony over the ward room door
	for _, y in { 26, 36 } do
		plate("ArrowSlit", Vector3.new(0.8, 3.4, 0.2), at(-6, y, -105.9), IRON)
		plate("ArrowSlit", Vector3.new(0.8, 3.4, 0.2), at(6, y, -105.9), IRON)
		plate("ArrowSlit", Vector3.new(0.2, 3.4, 0.8), at(12.1, y, -112), IRON)
		plate("ArrowSlit", Vector3.new(0.2, 3.4, 0.8), at(-12.1, y, -112), IRON)
	end
	block(detail, "Balcony", Vector3.new(10, 1, 3), at(0, 40, -104.5), STONE, Enum.Material.Slate)
	block(detail, "BalconyRail", Vector3.new(10, 1.5, 0.4), at(0, 41.25, -103.2), TRIM, Enum.Material.Sandstone)
	-- chapel: buttresses between the lancets, a rose window over the door, the aisle runner
	for _, bx in { 75.75, 114.25 } do
		for _, bz in { -77.5, -62.5, -47.5, -32.5 } do
			block(detail, "Buttress", Vector3.new(2.5, 14, 3), at(bx, 7, bz), PALE_STONE, Enum.Material.Marble)
		end
	end
	plate("RoseWindow", Vector3.new(5, 5, 0.2), at(95, 16, -26.9) * CFrame.Angles(0, 0, math.rad(45)), ROYAL)
	plate("RoseHeart", Vector3.new(2, 2, 0.2), at(95, 16, -26.7) * CFrame.Angles(0, 0, math.rad(45)), TRIM)
	block(detail, "AisleRunner", Vector3.new(6, 0.1, 44), at(95, 0.45, -55), ROYAL, Enum.Material.Fabric).CanCollide =
		false
	-- courtyard: stone planters at the paving corners and worn flagstones
	for _, pos in { { -56, -12 }, { 56, -12 }, { -56, 72 }, { 56, 72 } } do
		block(detail, "Planter", Vector3.new(6, 1.6, 6), at(pos[1], 0.8, pos[2]), PALE_STONE, Enum.Material.Marble)
		block(
			detail,
			"PlanterLeaves",
			Vector3.new(5, 1, 5),
			at(pos[1], 2.1, pos[2]),
			ASH_LEAF,
			Enum.Material.LeafyGrass
		)
	end
	for _ = 1, 28 do
		local x, z = -58 + rand() * 116, -14 + rand() * 88
		local w = 2 + rand() * 3
		block(
			detail,
			"Flagstone",
			Vector3.new(w, 0.04, w * (0.6 + rand() * 0.6)),
			at(x, 0.22, z) * CFrame.Angles(0, rand() * 3, 0),
			DARK_STONE,
			Enum.Material.Slate
		).CanCollide =
			false
	end

	-- markers ---------------------------------------------------------------------------
	-- raid spawns around the default rift (unused once the rifts are live, kept for the contract)
	for _, pos in { { -24, 198 }, { -12, 205 }, { 12, 205 }, { 24, 198 } } do
		marker("EX_RaidSpawn", at(pos[1], 3, pos[2]), Vector3.new(4, 1, 4))
	end
	-- rift points: 18 x 10 x 18 zones on open grass (rift_points.md section 3)
	for _, rift in
		{
			{ id = "ashgrove_kings_road", name = "King's Road", x = 0, z = 190 },
			{ id = "ashgrove_shrine_hollow", name = "Shrine Hollow", x = -192, z = -40 },
			{ id = "ashgrove_watchfall", name = "Watchfall Ridge", x = 192, z = -60 },
		}
	do
		local zone = marker(
			"EX_RiftPoint",
			at(rift.x, 5, rift.z),
			Vector3.new(18, 10, 18),
			{ RiftId = rift.id, RiftName = rift.name }
		)
		zone.Transparency = 0.85
		zone.Color = WARD
	end
	-- field exits
	for _, ex in
		{
			{ name = "Crown Gate", x = 0, z = -185, w = 20, d = 12 },
			{ name = "Sally Port", x = -190, z = 110, w = 12, d = 18 },
			{ name = "Wardstone Trail", x = 190, z = 100, w = 12, d = 18 },
		}
	do
		local zone = marker("EX_Extract", at(ex.x, 3, ex.z), Vector3.new(ex.w, 6, ex.d), { ExtractName = ex.name })
		zone.Color = WARD
		zone.Transparency = 0.75
	end
	-- where a squad walking in from Whisperwood enters this region
	marker("EX_RegionEntry", at(200, 3, 35), Vector3.new(4, 1, 4), { Region = regionId })

	-- loot: 43 spots (y defaults to 1.9, the top of an interior floor plus a stud and a half)
	local loot: { Spot } = {
		-- great hall and dais
		{ x = -27, z = -53.5, t = "fantasy_room" },
		{ x = 27, z = -53.5, t = "fantasy_room" },
		{ x = -27, z = -86.5, t = "fantasy_cache" },
		{ x = 27, z = -86.5, t = "fantasy_cache" },
		{ x = 9, z = -84, y = 3.1, t = "fantasy_reliquary" },
		-- keep ward room
		{ x = -8, z = -127, t = "fantasy_reliquary" },
		{ x = 8, z = -127, t = "fantasy_reliquary" },
		{ x = -8, z = -110, t = "fantasy_cache" },
		-- chapel
		{ x = 81.5, z = -80, t = "fantasy_cache" },
		{ x = 108.5, z = -80, t = "fantasy_reliquary" },
		{ x = 108.5, z = -30.5, t = "fantasy_room" },
		{ x = 81.5, z = -30.5, t = "fantasy_room" },
		-- armoury
		{ x = -111, z = -66, t = "fantasy_cache" },
		{ x = -80, z = -66, t = "fantasy_room" },
		{ x = -111, z = -42.5, t = "fantasy_room" },
		{ x = -88, z = -42.5, t = "fantasy_cache" },
		-- barracks
		{ x = -113, z = 49.5, t = "fantasy_room" },
		{ x = -77, z = 70.5, t = "fantasy_room" },
		{ x = -113, z = 70.5, t = "fantasy_room" },
		{ x = -84, z = 49.5, t = "fantasy_cache" },
		-- crypt: two on the podium, one at the foot of the stairs by the sealed gate
		{ x = 86, z = 59.5, y = 4.5, t = "fantasy_reliquary" },
		{ x = 86, z = 80.5, y = 4.5, t = "fantasy_cache" },
		{ x = 104.5, z = 70, t = "fantasy_reliquary" },
		-- courtyard
		{ x = -42, z = 9, y = 1.5, t = "fantasy_room" },
		{ x = 40, z = 61, y = 1.5, t = "fantasy_room" },
		{ x = -26, z = 98, y = 1.5, t = "fantasy_room" },
		{ x = 42, z = -26, y = 1.5, t = "fantasy_cache" },
		{ x = -33, z = 60, y = 1.5, t = "fantasy_room" },
		{ x = 25, z = 26.5, y = 1.5, t = "fantasy_cache" },
		-- the King's Gate guard post and store
		{ x = -38.5, z = 137, t = "fantasy_room" },
		{ x = -38.5, z = 131, t = "fantasy_room" },
		{ x = 44, z = 136.5, t = "fantasy_cache" },
		-- inner corners
		{ x = -126, z = -138, y = 1.5, t = "fantasy_cache" },
		{ x = 100, z = 100, y = 1.5, t = "fantasy_room" },
		{ x = 130, z = -128, y = 1.5, t = "fantasy_room" },
		-- siege camp
		{ x = -132, z = 196, y = 1.5, t = "fantasy_room" },
		{ x = -120, z = 197.5, y = 1.5, t = "fantasy_cache" },
		{ x = -156, z = 184, y = 1.5, t = "fantasy_room" },
		-- shrine
		{ x = -148, z = -187.5, y = 1.5, t = "fantasy_cache" },
		{ x = -148, z = -196.5, y = 1.5, t = "fantasy_reliquary" },
		-- the Whisperwood gate and the watch post
		{ x = 204, z = 46, y = 1.5, t = "fantasy_room" },
		{ x = 178, z = -147, y = 1.5, t = "fantasy_cache" },
		{ x = 168, z = -160, y = 1.5, t = "fantasy_room" },
	}
	for _, s in loot do
		marker("EX_LootSpawn", at(s.x, s.y or 1.9, s.z), Vector3.new(2, 1, 2), { LootTable = s.t })
	end

	-- killers (stand-ins until the fantasy archetypes land; see README): the Hollow Knight
	-- holds the bannered court, the Runebound Sorcerer the chapel-side colonnade
	marker("EX_KillerSpawn", at(-10, 3, 10), Vector3.new(4, 1, 4), { Killer = "masked_slasher", TerritoryRadius = 100 })
	marker("EX_KillerSpawn", at(55, 3, -50), Vector3.new(4, 1, 4), { Killer = "phantom_bride", TerritoryRadius = 70 })
	for _, pos in
		{
			{ -45, 35 },
			{ 30, 20 },
			{ 0, -38 },
			{ -75, 20 },
			{ -60, -25 },
			{ -60, 95 },
			{ -75, 82 },
			{ 55, -110 },
			{ 60, 0 },
			{ 100, -5 },
		}
	do
		marker("EX_PatrolPoint", at(pos[1], 3, pos[2]), Vector3.new(2, 1, 2))
	end
	-- mobs: Spectral Sentinels (glimmer stand-in) in halls, alcoves and the grove; Animated
	-- Guardians (hollowed stand-in) in the open courts and gate bays
	local mobSpots: { { x: number, z: number, mob: string } } = {
		{ x = -8, z = -66, mob = "glimmer" },
		{ x = 95, z = -60, mob = "glimmer" },
		{ x = -35, z = -125, mob = "glimmer" },
		{ x = 70, z = 100, mob = "glimmer" },
		{ x = -190, z = 30, mob = "glimmer" },
		{ x = 130, z = -190, mob = "glimmer" },
		{ x = -100, z = 175, mob = "glimmer" },
		{ x = 120, z = -120, mob = "glimmer" },
		{ x = -100, z = 60, mob = "glimmer" },
		{ x = -135, z = 100, mob = "hollowed" },
		{ x = -70, z = -15, mob = "hollowed" },
		{ x = -80, z = 115, mob = "hollowed" },
		{ x = -60, z = 100, mob = "hollowed" },
		{ x = 120, z = 175, mob = "hollowed" },
		{ x = 180, z = 40, mob = "hollowed" },
		{ x = -60, z = -190, mob = "hollowed" },
		{ x = 55, z = 45, mob = "hollowed" },
	}
	for _, m in mobSpots do
		marker("EX_MobSpawn", at(m.x, 3, m.z), Vector3.new(2, 1, 2), { Mob = m.mob })
	end
end

-- Region 2: Whisperwood (OT-172), ancient ward-woods east of Ashgrove Keep. Mythic scale:
-- the Heartwood (a colossal elder tree), a ring of rune-cut standing stones, a forgotten
-- watchtower, a woodward's lodge, a wayshrine, a fallen giant across the brook and a mossy
-- hollow. Serious and old: no fairy rings, no cute props, no drink, no remains.
local MOSS = Color3.fromRGB(78, 104, 74)
local DEEP_BARK = Color3.fromRGB(70, 58, 50)
local ELDER_LEAF = Color3.fromRGB(70, 104, 86)
local FERN = Color3.fromRGB(64, 98, 66)
local BROOK = Color3.fromRGB(58, 84, 104)

local function buildWhisperwood(regions: Instance, regionId: string, origin: Vector3)
	local kit = newKit(regions, regionId, origin)
	local region = kit.region
	local at, block, decal, wedge, light, marker = kit.at, kit.block, kit.decal, kit.wedge, kit.light, kit.marker
	local hall, gable, brazier = kit.hall, kit.gable, kit.brazier
	local seed = 172
	local function rand(): number
		seed = (seed * 48271) % 2147483647
		return seed / 2147483647
	end
	-- a flat path between two points (a non-colliding decal)
	local function path(name: string, x1: number, z1: number, x2: number, z2: number, w: number)
		local dx, dz = x2 - x1, z2 - z1
		local len = math.sqrt(dx * dx + dz * dz)
		local cf = at((x1 + x2) / 2, 0.1, (z1 + z2) / 2) * CFrame.Angles(0, math.atan2(dx, dz), 0)
		decal(region, name, Vector3.new(w, 0.2, len), cf, PATH, Enum.Material.Ground)
	end
	-- a glowing rune on a standing stone's face (the stone's local -Z face when yaw is applied)
	local function rune(parent: Instance, cf: CFrame)
		local r = block(parent, "WardRune", Vector3.new(0.8, 2.4, 0.3), cf, WARD, Enum.Material.Neon)
		r.CanCollide = false
	end

	-- ground, paths and the brook --------------------------------------------------------
	block(region, "Ground", Vector3.new(440, 2, 440), at(0, -1, 0), MOSS, Enum.Material.Grass)
	local trails: { { number } } = {
		{ -220, 35, -60, 35 },
		{ -60, 35, 0, 12 },
		{ 0, -12, -100, -96 },
		{ 12, -6, 100, -52 },
		{ 8, 10, 120, 212 },
	}
	for _, t in trails do
		path("Trail", t[1], t[2], t[3], t[4], 9)
	end
	for _, seg in { { 40, -217, 46, -110 }, { 46, -110, 34, 0 }, { 34, 0, 44, 110 }, { 44, 110, 36, 217 } } do
		local dx, dz = seg[3] - seg[1], seg[4] - seg[2]
		local len = math.sqrt(dx * dx + dz * dz)
		local cf = at((seg[1] + seg[3]) / 2, 0.12, (seg[2] + seg[4]) / 2) * CFrame.Angles(0, math.atan2(dx, dz), 0)
		decal(region, "Brook", Vector3.new(8, 0.2, len + 2), cf, BROOK, Enum.Material.Glass)
	end
	-- the old ward bridge where the south trail crosses the brook
	block(
		region,
		"WardBridge",
		Vector3.new(10, 0.8, 16),
		at(40, 0.4, 67.7) * CFrame.Angles(0, 0.506, 0),
		STONE,
		Enum.Material.Cobblestone
	)

	-- the Heartwood ----------------------------------------------------------------------
	local heart = Instance.new("Folder")
	heart.Name = "Heartwood"
	heart.Parent = region
	block(heart, "ElderTrunk", Vector3.new(14, 72, 14), at(0, 36, 0), DEEP_BARK, Enum.Material.Wood)
	-- root flares against the four faces (wedges, tall side on the trunk)
	wedge(heart, "Root", Vector3.new(5, 9, 11), at(0, 4.5, 12.5) * CFrame.Angles(0, math.pi, 0), DEEP_BARK)
	wedge(heart, "Root", Vector3.new(5, 9, 11), at(0, 4.5, -12.5), DEEP_BARK)
	wedge(heart, "Root", Vector3.new(5, 9, 11), at(12.5, 4.5, 0) * CFrame.Angles(0, -math.pi / 2, 0), DEEP_BARK)
	wedge(heart, "Root", Vector3.new(5, 9, 11), at(-12.5, 4.5, 0) * CFrame.Angles(0, math.pi / 2, 0), DEEP_BARK)
	for _, limb in { { 1, 0.5 }, { -1, -0.3 } } do
		local l = block(
			heart,
			"ElderLimb",
			Vector3.new(4, 4, 30),
			at(limb[1] * 12, 56, limb[2] * 10) * CFrame.Angles(math.rad(-20), math.rad(limb[1] * 70), 0),
			DEEP_BARK,
			Enum.Material.Wood
		)
		l.CanCollide = false
	end
	for _, c in { { 0, 82, 0, 58 }, { 20, 72, 12, 36 }, { -20, 70, -10, 36 }, { 6, 70, -22, 32 } } do
		local crown = block(
			heart,
			"ElderCrown",
			Vector3.new(c[4], c[4], c[4]),
			at(c[1], c[2], c[3]),
			ELDER_LEAF,
			Enum.Material.LeafyGrass
		)
		crown.Shape = Enum.PartType.Ball
		crown.CanCollide = false
	end
	-- a low ward ring of stones around the roots, with one glowing keystone
	for k = 0, 7 do
		local a = k * math.pi / 4 + math.pi / 8
		block(
			heart,
			"RingStone",
			Vector3.new(2.2, 0.8, 3.4),
			at(math.cos(a) * 22, 0.4, math.sin(a) * 22) * CFrame.Angles(0, -a, 0),
			PALE_STONE,
			Enum.Material.Rock
		)
	end
	block(heart, "Keystone", Vector3.new(2, 3, 2), at(0, 1.5, 22), PALE_STONE, Enum.Material.Rock)
	rune(heart, at(0, 2, 20.85))

	-- the ward ring (standing stones) ------------------------------------------------------
	local ring = Instance.new("Folder")
	ring.Name = "WardRing"
	ring.Parent = region
	local RX, RZ = 100, -70
	for k = 0, 8 do
		local a = k * 2 * math.pi / 9
		local x, z = RX + math.cos(a) * 22, RZ + math.sin(a) * 22
		local h = 10 + (k % 3) * 2
		-- the stone's thin axis is radial; its inner face looks at the ring's centre
		local yaw = math.pi / 2 - a
		block(
			ring,
			"StandingStone",
			Vector3.new(3, h, 1.6),
			at(x, h / 2, z) * CFrame.Angles(0, yaw, 0),
			PALE_STONE,
			Enum.Material.Rock
		)
		if k % 2 == 0 then
			rune(ring, at(x - math.cos(a) * 0.95, h * 0.6, z - math.sin(a) * 0.95) * CFrame.Angles(0, yaw, 0))
		end
	end
	local altar = block(ring, "RingAltar", Vector3.new(6, 2.5, 4), at(RX, 1.25, RZ), PALE_STONE, Enum.Material.Marble)
	light(altar, WARD, 24, 0.9)

	-- the forgotten watchtower -------------------------------------------------------------
	local TX, TZ = -100, -110
	local tower = hall("Watchtower", TX, TZ, 18, 18, 30, 2, { { side = "s", at = 0, w = 6, h = 10 } }, STONE)
	-- a broken upper floor across the north half, a crumbled crown, a faded ward rune
	block(tower, "UpperFloor", Vector3.new(14, 1, 7), at(TX, 15, TZ - 3.5), WOOD, Enum.Material.WoodPlanks)
	for i, mx in { -7.5, -2.5, 2.5, 7.5 } do
		if i ~= 3 then
			block(tower, "Merlon", Vector3.new(3, 3, 2), at(TX + mx, 32.5, TZ + 9), STONE, Enum.Material.Slate)
		end
		block(tower, "Merlon", Vector3.new(3, 3, 2), at(TX + mx, 32.5, TZ - 9), STONE, Enum.Material.Slate)
	end
	rune(tower, at(TX, 22, TZ + 9.15))
	brazier(region, TX + 10, TZ + 14)
	block(
		tower,
		"TowerRubble",
		Vector3.new(4, 3, 3.4),
		at(TX - 13, 1.5, TZ + 6) * CFrame.Angles(0, 0.5, 0),
		STONE,
		Enum.Material.Rock
	)

	-- the woodward's lodge (a dry lodge: tools and a bedroll) ----------------------------------
	local LX, LZ = -110, 90
	local lodge = hall("Lodge", LX, LZ, 22, 14, 10, 1.5, { { side = "e", at = 0, w = 6, h = 8 } }, DEEP_BARK)
	gable(lodge, LX, LZ, 22, 14, 11, 6, true)
	block(lodge, "Bedroll", Vector3.new(2.6, 0.4, 6), at(-118, 0.6, 88), CLOTH, Enum.Material.Fabric)
	block(lodge, "ToolRack", Vector3.new(8, 5, 0.6), at(-110, 3, 95.2), WOOD, Enum.Material.Wood)
	block(lodge, "ColdHearth", Vector3.new(2.5, 4, 5), at(-118.25, 2.4, 92.5), DARK_STONE, Enum.Material.Slate)
	local lamp = block(lodge, "Lantern", Vector3.new(1, 1.4, 1), at(-101, 7, 86), EMBER, Enum.Material.Glass)
	lamp.CanCollide = false
	light(lamp, EMBER, 18, 0.9)

	-- the wayshrine --------------------------------------------------------------------
	local shrine = Instance.new("Folder")
	shrine.Name = "Wayshrine"
	shrine.Parent = region
	for _, dx in { -5, 5 } do
		for _, dz in { -5, 5 } do
			block(
				shrine,
				"ShrinePillar",
				Vector3.new(2, 10, 2),
				at(150 + dx, 5, 150 + dz),
				PALE_STONE,
				Enum.Material.Marble
			)
		end
	end
	block(shrine, "ShrineRoof", Vector3.new(14, 1, 14), at(150, 10.5, 150), ROOF, Enum.Material.Slate)
	block(shrine, "ShrineCap", Vector3.new(8, 2, 8), at(150, 12, 150), ROOF, Enum.Material.Slate)
	block(shrine, "WardStone", Vector3.new(2, 3, 2), at(150, 1.5, 150), PALE_STONE, Enum.Material.Rock)
	local glow = block(shrine, "WardStoneRune", Vector3.new(1, 1, 1), at(150, 3.5, 150), WARD, Enum.Material.Neon)
	glow.CanCollide = false
	light(glow, WARD, 16, 0.7)

	-- the fallen giant across the east woods ---------------------------------------------------
	block(
		region,
		"FallenGiant",
		Vector3.new(9, 9, 64),
		at(150, 4.5, 40) * CFrame.Angles(0, 0.4, 0),
		DEEP_BARK,
		Enum.Material.Wood
	)

	-- the mossy hollow --------------------------------------------------------------------
	for k = 0, 6 do
		local a = k * 2 * math.pi / 7
		local s = 4 + (k % 3)
		block(
			region,
			"HollowStone",
			Vector3.new(s * 1.3, s, s),
			at(-150 + math.cos(a) * 16, s / 2, -170 + math.sin(a) * 16) * CFrame.Angles(0, a, 0),
			MOSS,
			Enum.Material.Rock
		)
	end

	-- the rune avenue along the west trail -------------------------------------------------
	for i, x in { -180, -140, -100, -60 } do
		for _, side in { -1, 1 } do
			local z = 35 + side * 8
			block(region, "AvenueStone", Vector3.new(1.6, 5, 1.6), at(x, 2.5, z), PALE_STONE, Enum.Material.Rock)
			if i % 2 == 1 and side > 0 then
				rune(region, at(x, 3, z - side * 0.95))
			end
		end
	end

	-- sealed gates: west toward Ashgrove Keep, south toward Emberfall (OT-167 opens them) ----------
	for _, g in
		{
			{ x = -212, z = 35, alongZ = true, face = 1 },
			{ x = 120, z = 212, alongZ = false, face = -1 },
		}
	do
		local gate = Instance.new("Folder")
		gate.Name = "SealedGate"
		gate.Parent = region
		for _, off in { -8, 8 } do
			local px, pz = if g.alongZ then g.x else g.x + off, if g.alongZ then g.z + off else g.z
			block(gate, "GatePost", Vector3.new(4, 16, 4), at(px, 8, pz), STONE, Enum.Material.Slate)
			block(gate, "PostCap", Vector3.new(5, 1, 5), at(px, 16.5, pz), TRIM, Enum.Material.Sandstone)
		end
		local lintel = if g.alongZ then Vector3.new(4, 3, 20) else Vector3.new(20, 3, 4)
		block(gate, "GateLintel", lintel, at(g.x, 18.5, g.z), STONE, Enum.Material.Slate)
		local doors = if g.alongZ then Vector3.new(1, 13, 12) else Vector3.new(12, 13, 1)
		block(gate, "SealedDoors", doors, at(g.x, 6.5, g.z), IRON, Enum.Material.DiamondPlate)
		local sealCf = if g.alongZ
			then at(g.x + g.face * 0.7, 8, g.z) * CFrame.Angles(math.rad(45), 0, 0)
			else at(g.x, 8, g.z + g.face * 0.7) * CFrame.Angles(0, 0, math.rad(45))
		local sealSize = if g.alongZ then Vector3.new(0.4, 3, 3) else Vector3.new(3, 3, 0.4)
		local seal = block(gate, "WardSeal", sealSize, sealCf, WARD, Enum.Material.Neon)
		seal.CanCollide = false
		if g.alongZ then
			light(seal, WARD, 16, 0.8)
		end
	end

	-- marker spots (placed below); the woods keep clear of them
	local loot: { Spot } = {
		-- the Heartwood's roots
		{ x = 10, z = 10, t = "fantasy_reliquary" },
		{ x = -10, z = -10, t = "fantasy_cache" },
		-- the ward ring altar
		{ x = 93, z = -70, t = "fantasy_reliquary" },
		{ x = 107, z = -70, t = "fantasy_cache" },
		-- the watchtower
		{ x = -105, z = -115, y = 1.9, t = "fantasy_cache" },
		{ x = -95, z = -115, y = 1.9, t = "fantasy_reliquary" },
		{ x = -105, z = -106, y = 1.9, t = "fantasy_room" },
		-- the lodge
		{ x = -112, z = 86, y = 1.9, t = "fantasy_room" },
		{ x = -110, z = 93, y = 1.9, t = "fantasy_room" },
		{ x = -103, z = 94, y = 1.9, t = "fantasy_cache" },
		-- the wayshrine
		{ x = 146, z = 150, t = "fantasy_cache" },
		{ x = 154, z = 150, t = "fantasy_room" },
		-- the fallen giant's ends
		{ x = 130, z = 4, t = "fantasy_room" },
		{ x = 170, z = 76, t = "fantasy_room" },
		-- the hollow
		{ x = -150, z = -170, t = "fantasy_cache" },
		{ x = -143, z = -165, t = "fantasy_room" },
		-- the rune avenue
		{ x = -120, z = 47, t = "fantasy_room" },
		{ x = -80, z = 23, t = "fantasy_room" },
		-- the ward bridge, the gates and the glade
		{ x = 50, z = 72, t = "fantasy_room" },
		{ x = -200, z = 48, t = "fantasy_room" },
		{ x = 133, z = 200, t = "fantasy_room" },
		{ x = 55, z = -182, t = "fantasy_room" },
		-- deep-wood finds
		{ x = -60, z = -170, t = "fantasy_room" },
		{ x = 180, z = -165, t = "fantasy_cache" },
		{ x = -185, z = -120, t = "fantasy_cache" },
	}
	local mobSpots: { { x: number, z: number, mob: string } } = {
		{ x = 60, z = -80, mob = "glimmer" },
		{ x = 130, z = -50, mob = "glimmer" },
		{ x = 22, z = 24, mob = "glimmer" },
		{ x = -60, z = 62, mob = "glimmer" },
		{ x = 170, z = -170, mob = "glimmer" },
		{ x = -80, z = -132, mob = "hollowed" },
		{ x = 135, z = 132, mob = "hollowed" },
		{ x = -88, z = 108, mob = "hollowed" },
		{ x = 115, z = 25, mob = "hollowed" },
		{ x = 25, z = 140, mob = "hollowed" },
		{ x = -150, z = 0, mob = "hollowed" },
	}
	local patrol: { { number } } = { { 60, -60 }, { -90, -80 }, { -60, 40 }, { 20, 40 }, { -20, -120 } }

	-- the woods: elder trees, younger trees, ferns and mossy boulders -----------------------------
	local woods = Instance.new("Folder")
	woods.Name = "Woods"
	woods.Parent = region
	local keepOut: { { number } } = {
		{ 0, 0, 34 },
		{ RX, RZ, 32 },
		{ TX, TZ, 20 },
		{ LX, LZ, 18 },
		{ 150, 150, 14 },
		{ 150, 40, 36 },
		{ -150, -170, 24 },
		{ -165, 100, 22 },
		{ 170, -120, 22 },
		{ -20, 180, 22 },
		{ 30, -195, 18 },
		{ 195, 40, 18 },
		{ -212, 35, 16 },
		{ 120, 212, 16 },
		{ -30, -30, 6 },
	}
	for _, t in trails do
		local dx, dz = t[3] - t[1], t[4] - t[2]
		local n = math.ceil(math.sqrt(dx * dx + dz * dz) / 12)
		for i = 0, n do
			table.insert(keepOut, { t[1] + dx * i / n, t[2] + dz * i / n, 8 })
		end
	end
	for _, s in loot do
		table.insert(keepOut, { s.x, s.z, 4 })
	end
	for _, m in mobSpots do
		table.insert(keepOut, { m.x, m.z, 4 })
	end
	for _, pt in patrol do
		table.insert(keepOut, { pt[1], pt[2], 4 })
	end
	local function clear(x: number, z: number, r: number): boolean
		if math.abs(x) > 212 - r or math.abs(z) > 212 - r then
			return false
		end
		for _, k in keepOut do
			local dx, dz = x - k[1], z - k[2]
			if dx * dx + dz * dz < (k[3] + r) * (k[3] + r) then
				return false
			end
		end
		return true
	end
	local function place(count: number, r: number, make: (x: number, z: number) -> ())
		local n, tries = 0, 0
		while n < count and tries < 3000 do
			tries += 1
			local x, z = (rand() * 2 - 1) * 210, (rand() * 2 - 1) * 210
			if clear(x, z, r) then
				n += 1
				make(x, z)
				table.insert(keepOut, { x, z, r })
			end
		end
	end
	-- elder trees: broad trunks, tall, with wide crowns
	place(18, 13, function(x: number, z: number)
		local w = 5 + rand() * 3
		local h = 40 + rand() * 20
		block(woods, "ElderTree", Vector3.new(w, h, w), at(x, h / 2, z), DEEP_BARK, Enum.Material.Wood)
		local c = 24 + rand() * 10
		local crown = block(
			woods,
			"ElderCrown",
			Vector3.new(c, c * 0.8, c),
			at(x, h + c * 0.25, z),
			ELDER_LEAF,
			Enum.Material.LeafyGrass
		)
		crown.Shape = Enum.PartType.Ball
		crown.CanCollide = false
	end)
	-- younger ward-trees
	place(46, 6, function(x: number, z: number)
		local h = 20 + rand() * 10
		block(woods, "WardTree", Vector3.new(2.4, h, 2.4), at(x, h / 2, z), DEEP_BARK, Enum.Material.Wood)
		local c = 12 + rand() * 5
		local crown =
			block(woods, "WardCrown", Vector3.new(c, c, c), at(x, h + 2, z), ELDER_LEAF, Enum.Material.LeafyGrass)
		crown.Shape = Enum.PartType.Ball
		crown.CanCollide = false
	end)
	-- mossy boulders
	place(22, 3, function(x: number, z: number)
		local s = 2.5 + rand() * 3
		block(
			woods,
			"MossStone",
			Vector3.new(s * 1.4, s, s),
			at(x, s / 2, z) * CFrame.Angles(0, rand() * 3, 0),
			MOSS,
			Enum.Material.Rock
		)
	end)
	-- fern beds (no collision)
	place(60, 2, function(x: number, z: number)
		local s = 3 + rand() * 3
		local fern = block(
			woods,
			"Ferns",
			Vector3.new(s, 1.2, s * 0.8),
			at(x, 0.6, z) * CFrame.Angles(0, rand() * 3, 0),
			FERN,
			Enum.Material.LeafyGrass
		)
		fern.CanCollide = false
	end)

	-- markers ---------------------------------------------------------------------------
	for _, rift in
		{
			{ id = "whisperwood_rune_avenue", name = "Rune Avenue", x = -165, z = 100 },
			{ id = "whisperwood_brookfall", name = "Brookfall", x = 170, z = -120 },
			{ id = "whisperwood_fernhollow", name = "Fernhollow", x = -20, z = 180 },
		}
	do
		local zone = marker(
			"EX_RiftPoint",
			at(rift.x, 5, rift.z),
			Vector3.new(18, 10, 18),
			{ RiftId = rift.id, RiftName = rift.name }
		)
		zone.Transparency = 0.85
		zone.Color = WARD
	end
	for _, ex in
		{
			{ name = "Northern Glade", x = 30, z = -195, w = 20, d = 12 },
			{ name = "Hunter's Trail", x = 195, z = 40, w = 12, d = 18 },
		}
	do
		local zone = marker("EX_Extract", at(ex.x, 3, ex.z), Vector3.new(ex.w, 6, ex.d), { ExtractName = ex.name })
		zone.Color = WARD
		zone.Transparency = 0.75
	end
	-- where a squad walking in from Ashgrove Keep enters this region
	marker("EX_RegionEntry", at(-200, 3, 35), Vector3.new(4, 1, 4), { Region = regionId })

	for _, s in loot do
		marker("EX_LootSpawn", at(s.x, s.y or 1.5, s.z), Vector3.new(2, 1, 2), { LootTable = s.t })
	end

	-- a fallen knight of the ward walks the woods (the Hollow Knight stand-in, see README)
	marker(
		"EX_KillerSpawn",
		at(-30, 3, -30),
		Vector3.new(4, 1, 4),
		{ Killer = "masked_slasher", TerritoryRadius = 120 }
	)
	for _, pos in patrol do
		marker("EX_PatrolPoint", at(pos[1], 3, pos[2]), Vector3.new(2, 1, 2))
	end
	for _, m in mobSpots do
		marker("EX_MobSpawn", at(m.x, 3, m.z), Vector3.new(2, 1, 2), { Mob = m.mob })
	end
end

return function(root: Folder, manifest: any)
	local regions = Instance.new("Folder")
	regions.Name = "Regions"
	regions.Parent = root
	local builders: { [string]: (Instance, string, Vector3) -> () } = {
		sundered_realm = buildAshgroveKeep,
		whisperwood = buildWhisperwood,
	}
	for _, region in manifest.regions do
		local build = builders[region.id]
		if build then
			local o = region.origin
			build(regions, region.id, Vector3.new(o[1], o[2], o[3]))
		end
	end
end
