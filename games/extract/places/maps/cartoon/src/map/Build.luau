--!strict
-- Wacky World (cartoon). Region 1: Sprinkle Square (OT-321 Part 1, OT-329 Part 2, OT-335 Part 3).
-- A 400 x 400 ground plan: ground and boundary, the town square in the middle,
-- and the landmarks on their plots: the candy factory, the toy parade route,
-- the big top and the giant-mushroom park. Every interior doorway is at
-- least 4 studs wide and clear. Bright saturated colours, primitives only.
-- -Z is north.

local GRASS = Color3.fromRGB(105, 215, 95)
local PAVING = Color3.fromRGB(255, 205, 120)
local CANDY = Color3.fromRGB(255, 150, 205)
local PARADE = Color3.fromRGB(255, 110, 175)
local BIGTOP = Color3.fromRGB(255, 90, 85)
local MUSHROOM = Color3.fromRGB(165, 230, 145)
local BOUNDARY = Color3.fromRGB(105, 170, 255)
local WHITE = Color3.fromRGB(255, 246, 230)
local PURPLE = Color3.fromRGB(165, 120, 255)
local ORANGE = Color3.fromRGB(255, 150, 55)
local TEAL = Color3.fromRGB(70, 205, 195)
local YELLOW = Color3.fromRGB(255, 220, 80)
local RIFT = Color3.fromRGB(185, 130, 255)

return function(root: Folder, manifest: any)
	local regions = Instance.new("Folder")
	regions.Name = "Regions"
	regions.Parent = root
	local region = Instance.new("Folder")
	region.Name = manifest.regions[1].id
	region.Parent = regions
	local markers = Instance.new("Folder")
	markers.Name = "Markers"
	markers.Parent = region

	local function at(x: number, y: number, z: number): CFrame
		return CFrame.new(Vector3.new(x, y, z))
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

	local function decal(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3): Part
		local p = block(parent, name, size, cf, color, Enum.Material.SmoothPlastic)
		p.CanCollide = false
		return p
	end

	local function ball(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3): Part
		local p = block(parent, name, size, cf, color, Enum.Material.SmoothPlastic)
		p.Shape = Enum.PartType.Ball
		return p
	end

	-- A cylinder part's length runs along its local X axis.
	local function cylY(parent: Instance, name: string, diam: number, len: number, cf: CFrame, color: Color3): Part
		local p = block(
			parent,
			name,
			Vector3.new(len, diam, diam),
			cf * CFrame.Angles(0, 0, math.rad(90)),
			color,
			Enum.Material.SmoothPlastic
		)
		p.Shape = Enum.PartType.Cylinder
		return p
	end

	local function cylZ(parent: Instance, name: string, diam: number, len: number, cf: CFrame, color: Color3): Part
		local p = block(
			parent,
			name,
			Vector3.new(len, diam, diam),
			cf * CFrame.Angles(0, math.rad(90), 0),
			color,
			Enum.Material.SmoothPlastic
		)
		p.Shape = Enum.PartType.Cylinder
		return p
	end

	-- A wall along X at fixed z, from y 0.3 up by `height`, with a clear doorway
	-- `doorWidth` wide and 5 studs tall. The lintel carries the doorway width.
	local function doorWallX(
		parent: Instance,
		centreX: number,
		z: number,
		length: number,
		height: number,
		doorCentreX: number,
		doorWidth: number,
		color: Color3,
		lintelName: string
	)
		local base, top, doorTop = 0.3, 0.3 + height, 5.3
		local leftEnd = doorCentreX - doorWidth / 2
		local rightStart = doorCentreX + doorWidth / 2
		local wallStart = centreX - length / 2
		local wallEnd = centreX + length / 2
		block(
			parent,
			"Wall",
			Vector3.new(leftEnd - wallStart, height, 1.2),
			at((wallStart + leftEnd) / 2, base + height / 2, z),
			color,
			Enum.Material.SmoothPlastic
		)
		block(
			parent,
			"Wall",
			Vector3.new(wallEnd - rightStart, height, 1.2),
			at((rightStart + wallEnd) / 2, base + height / 2, z),
			color,
			Enum.Material.SmoothPlastic
		)
		block(
			parent,
			lintelName,
			Vector3.new(doorWidth, top - doorTop, 1.2),
			at(doorCentreX, (doorTop + top) / 2, z),
			color,
			Enum.Material.SmoothPlastic
		)
	end

	-- A wall along Z at fixed x, with the same clear doorway as doorWallX.
	local function doorWallZ(
		parent: Instance,
		x: number,
		centreZ: number,
		length: number,
		height: number,
		doorCentreZ: number,
		doorWidth: number,
		color: Color3,
		lintelName: string
	)
		local base, top, doorTop = 0.3, 0.3 + height, 5.3
		local leftEnd = doorCentreZ - doorWidth / 2
		local rightStart = doorCentreZ + doorWidth / 2
		local wallStart = centreZ - length / 2
		local wallEnd = centreZ + length / 2
		block(
			parent,
			"Wall",
			Vector3.new(1.2, height, leftEnd - wallStart),
			at(x, base + height / 2, (wallStart + leftEnd) / 2),
			color,
			Enum.Material.SmoothPlastic
		)
		block(
			parent,
			"Wall",
			Vector3.new(1.2, height, wallEnd - rightStart),
			at(x, base + height / 2, (rightStart + wallEnd) / 2),
			color,
			Enum.Material.SmoothPlastic
		)
		block(
			parent,
			lintelName,
			Vector3.new(1.2, top - doorTop, doorWidth),
			at(x, (doorTop + top) / 2, doorCentreZ),
			color,
			Enum.Material.SmoothPlastic
		)
	end

	local function wallX(parent: Instance, centreX: number, z: number, length: number, height: number, color: Color3)
		block(
			parent,
			"Wall",
			Vector3.new(length, height, 1.2),
			at(centreX, 0.3 + height / 2, z),
			color,
			Enum.Material.SmoothPlastic
		)
	end

	local function wallZ(parent: Instance, x: number, centreZ: number, length: number, height: number, color: Color3)
		block(
			parent,
			"Wall",
			Vector3.new(1.2, height, length),
			at(x, 0.3 + height / 2, centreZ),
			color,
			Enum.Material.SmoothPlastic
		)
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

	local function plotPosts(parent: Instance, cx: number, cz: number, hw: number, hd: number, color: Color3)
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				block(
					parent,
					"PlotPost",
					Vector3.new(2, 7, 2),
					at(cx + sx * hw, 3.5, cz + sz * hd),
					color,
					Enum.Material.SmoothPlastic
				)
			end
		end
	end

	-- ground and boundary -------------------------------------------------------
	local grounds = Instance.new("Folder")
	grounds.Name = "Grounds"
	grounds.Parent = region
	block(grounds, "Ground", Vector3.new(400, 2, 400), at(0, -1, 0), GRASS, Enum.Material.Grass)
	block(grounds, "Boundary", Vector3.new(400, 8, 2), at(0, 4, -199), BOUNDARY, Enum.Material.SmoothPlastic)
	block(grounds, "Boundary", Vector3.new(400, 8, 2), at(0, 4, 199), BOUNDARY, Enum.Material.SmoothPlastic)
	block(grounds, "Boundary", Vector3.new(2, 8, 400), at(-199, 4, 0), BOUNDARY, Enum.Material.SmoothPlastic)
	block(grounds, "Boundary", Vector3.new(2, 8, 400), at(199, 4, 0), BOUNDARY, Enum.Material.SmoothPlastic)
	decal(grounds, "NorthPath", Vector3.new(14, 0.2, 150), at(0, 0.11, -120), PAVING)
	decal(grounds, "SouthPath", Vector3.new(14, 0.2, 150), at(0, 0.11, 120), PAVING)
	decal(grounds, "WestPath", Vector3.new(150, 0.2, 14), at(-120, 0.11, 0), PAVING)
	decal(grounds, "EastPath", Vector3.new(150, 0.2, 14), at(120, 0.11, 0), PAVING)
	-- flat sprinkles on the grass (decoration, no collision)
	local sprinkleColors = { CANDY, YELLOW, TEAL, ORANGE, PURPLE }
	for i = 1, 20 do
		local x = -180 + (i * 37) % 360
		local z = -175 + (i * 53) % 350
		local s = decal(grounds, "Sprinkle", Vector3.new(4, 0.3, 1.2), at(x, 0.16, z), sprinkleColors[(i % 5) + 1])
		s.CanCollide = false
	end

	-- Sprinkle Square: the town square in the middle ---------------------------
	local square = Instance.new("Folder")
	square.Name = "SprinkleSquare"
	square.Parent = region
	decal(square, "Plaza", Vector3.new(96, 0.2, 96), at(0, 0.12, 0), PAVING)
	block(square, "FountainBase", Vector3.new(18, 1, 18), at(0, 0.5, 0), TEAL, Enum.Material.SmoothPlastic)
	block(square, "FountainPillar", Vector3.new(3, 5, 3), at(0, 3, 0), PURPLE, Enum.Material.SmoothPlastic)
	local fountainTop =
		block(square, "FountainTop", Vector3.new(5, 5, 5), at(0, 7.5, 0), CANDY, Enum.Material.SmoothPlastic)
	fountainTop.Shape = Enum.PartType.Ball
	fountainTop.CanCollide = false
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			block(square, "Bench", Vector3.new(9, 1, 2), at(sx * 24, 0.6, sz * 24), ORANGE, Enum.Material.Wood)
			block(
				square,
				"LampPost",
				Vector3.new(1, 6, 1),
				at(sx * 42, 3, sz * 42),
				PURPLE,
				Enum.Material.SmoothPlastic
			)
			block(
				square,
				"LampTop",
				Vector3.new(2.4, 1.2, 2.4),
				at(sx * 42, 6.6, sz * 42),
				YELLOW,
				Enum.Material.SmoothPlastic
			)
		end
	end

	-- town-square detail: stalls, bunting, a clock tower and a square sign.
	-- Stalls sit at the plaza corners, clear of the fountain, the benches at
	-- (+-24, +-24), the lamp posts at (+-42, +-42) and the Mayor spawn at (0, -20).
	for _, stall in { { 32, 32 }, { -32, 32 }, { 32, -32 }, { -32, -32 } } do
		local cx, cz = stall[1], stall[2]
		for _, dx in { -3.5, 3.5 } do
			block(square, "StallPost", Vector3.new(1, 4.2, 1), at(cx + dx, 2.4, cz), ORANGE, Enum.Material.Wood)
		end
		block(square, "StallCounter", Vector3.new(8, 1.2, 3), at(cx, 0.9, cz), WHITE, Enum.Material.SmoothPlastic)
		block(square, "StallRoof", Vector3.new(9, 0.5, 5), at(cx, 4.75, cz), CANDY, Enum.Material.SmoothPlastic)
		ball(square, "StallJar", Vector3.new(1.4, 1.4, 1.4), at(cx - 2, 2.2, cz), TEAL)
		ball(square, "StallJar", Vector3.new(1.4, 1.4, 1.4), at(cx + 2, 2.2, cz), PURPLE)
		for _, dx in { -2.5, 0, 2.5 } do
			block(
				square,
				"BuntingFlag",
				Vector3.new(1.2, 1.4, 0.3),
				at(cx + dx, 3.8, cz + 2.3),
				YELLOW,
				Enum.Material.SmoothPlastic
			)
		end
	end
	block(square, "ClockTower", Vector3.new(4, 10, 4), at(0, 5.3, -38), PURPLE, Enum.Material.SmoothPlastic)
	block(square, "ClockTowerRoof", Vector3.new(5.5, 1, 5.5), at(0, 10.8, -38), BIGTOP, Enum.Material.SmoothPlastic)
	cylZ(square, "ClockFace", 3.4, 0.6, at(0, 8, -35.7), YELLOW)
	ball(square, "ClockTowerTop", Vector3.new(2, 2, 2), at(0, 12.3, -38), CANDY)
	for _, px in { 16, 24 } do
		block(square, "SquareSignPost", Vector3.new(1, 5, 1), at(px, 2.8, -44), ORANGE, Enum.Material.Wood)
	end
	block(square, "SquareSign", Vector3.new(12, 3, 0.8), at(20, 6.8, -44), WHITE, Enum.Material.SmoothPlastic)

	-- landmark: candy factory (north-west) -------------------------------------
	local candyFactory = Instance.new("Folder")
	candyFactory.Name = "CandyFactoryPlot"
	candyFactory.Parent = region
	decal(candyFactory, "CandyFactoryPad", Vector3.new(84, 0.3, 62), at(-115, 0.16, -115), CANDY)
	plotPosts(candyFactory, -115, -115, 40, 29, CANDY)
	block(candyFactory, "CandyFactorySignPost", Vector3.new(1.5, 8, 1.5), at(-115, 4, -80), ORANGE, Enum.Material.Wood)
	block(
		candyFactory,
		"CandyFactorySign",
		Vector3.new(22, 5, 1),
		at(-115, 8.5, -80),
		WHITE,
		Enum.Material.SmoothPlastic
	)

	-- The factory building: 56 x 38, walls 9 tall, on the pad at (-115, -115).
	-- South and north walls each carry a 6-stud doorway; the interior holds
	-- three candy machines with pipes, two vats and storage along the walls.
	decal(candyFactory, "CandyFactoryFloor", Vector3.new(54, 0.25, 36), at(-115, 0.2, -115), YELLOW)
	doorWallX(candyFactory, -115, -96, 56, 9, -115, 6, WHITE, "CandyFactoryDoorLintel")
	doorWallX(candyFactory, -115, -134, 56, 9, -115, 6, WHITE, "CandyFactoryDoorLintel")
	wallZ(candyFactory, -143, -115, 36.8, 9, WHITE)
	wallZ(candyFactory, -87, -115, 36.8, 9, WHITE)
	block(
		candyFactory,
		"CandyFactoryRoof",
		Vector3.new(58, 1, 40),
		at(-115, 9.8, -115),
		CANDY,
		Enum.Material.SmoothPlastic
	)
	for _, mx in { -130, -115, -100 } do
		block(candyFactory, "CandyMachine", Vector3.new(8, 5, 6), at(mx, 2.8, -125), TEAL, Enum.Material.SmoothPlastic)
		cylY(candyFactory, "CandyMachineTank", 4, 3, at(mx, 6.8, -125), PURPLE)
		ball(candyFactory, "CandyMachineDial", Vector3.new(1.6, 1.6, 1.6), at(mx, 3.5, -121.2), YELLOW)
		cylY(candyFactory, "CandyPipe", 1.2, 4, at(mx + 3, 7.3, -127), ORANGE)
	end
	cylY(candyFactory, "CandyVat", 7, 3, at(-128, 1.8, -108), CANDY)
	block(candyFactory, "CandyVatStirrer", Vector3.new(0.6, 4, 0.6), at(-128, 5.3, -108), ORANGE, Enum.Material.Wood)
	block(candyFactory, "CandyVatPaddle", Vector3.new(3, 0.5, 0.8), at(-128, 7.55, -108), ORANGE, Enum.Material.Wood)
	cylY(candyFactory, "CandyVat", 7, 3, at(-102, 1.8, -108), PURPLE)
	for _, bp in { { -108, -105 }, { -104, -103 }, { -106, -100 } } do
		ball(candyFactory, "CandyBall", Vector3.new(2, 2, 2), at(bp[1], 1.3, bp[2]), YELLOW)
	end
	block(candyFactory, "CandyCrate", Vector3.new(3, 3, 3), at(-138, 1.8, -100), ORANGE, Enum.Material.Wood)
	block(candyFactory, "CandyCrate", Vector3.new(3, 3, 3), at(-138, 1.8, -104), ORANGE, Enum.Material.Wood)
	block(candyFactory, "CandyCrate", Vector3.new(3, 3, 3), at(-138, 4.8, -100), TEAL, Enum.Material.SmoothPlastic)
	for _, pz in { -111, -119 } do
		block(candyFactory, "CandyShelfPost", Vector3.new(1, 2.7, 1), at(-92, 1.65, pz), ORANGE, Enum.Material.Wood)
	end
	block(candyFactory, "CandyShelf", Vector3.new(2, 0.4, 10), at(-92, 3.2, -115), WHITE, Enum.Material.SmoothPlastic)
	ball(candyFactory, "CandyJar", Vector3.new(1.2, 1.2, 1.2), at(-92, 4, -112), CANDY)
	ball(candyFactory, "CandyJar", Vector3.new(1.2, 1.2, 1.2), at(-92, 4, -118), TEAL)
	for _, chimney in { { -130, -125 }, { -100, -105 } } do
		block(
			candyFactory,
			"CandyFactoryChimney",
			Vector3.new(3, 4, 3),
			at(chimney[1], 12.3, chimney[2]),
			PURPLE,
			Enum.Material.SmoothPlastic
		)
		block(
			candyFactory,
			"CandyFactoryChimneyCap",
			Vector3.new(4, 0.6, 4),
			at(chimney[1], 14.6, chimney[2]),
			YELLOW,
			Enum.Material.SmoothPlastic
		)
	end
	block(
		candyFactory,
		"CandyFactoryDoorSign",
		Vector3.new(18, 4, 0.8),
		at(-115, 7.5, -94.9),
		TEAL,
		Enum.Material.SmoothPlastic
	)
	for _, px in { -119, -111 } do
		block(candyFactory, "CandyAwningPost", Vector3.new(0.6, 5, 0.6), at(px, 2.8, -92), ORANGE, Enum.Material.Wood)
	end
	block(candyFactory, "CandyAwning", Vector3.new(10, 0.4, 4), at(-115, 5.5, -93), CANDY, Enum.Material.SmoothPlastic)
	cylY(candyFactory, "CandyPipe", 1.2, 9, at(-90, 4.8, -93), TEAL)
	cylY(candyFactory, "CandyPipe", 1.2, 9, at(-140, 4.8, -93), PURPLE)

	-- landmark: toy parade route (east-west strip south of the square) ---------
	local parade = Instance.new("Folder")
	parade.Name = "ToyParadeRoute"
	parade.Parent = region
	decal(parade, "ParadeRouteStrip", Vector3.new(360, 0.25, 16), at(0, 0.13, 68), PARADE)
	for _, ax in { -80, 80 } do
		block(parade, "ParadeArchPost", Vector3.new(2, 9, 2), at(ax, 4.5, 60), TEAL, Enum.Material.SmoothPlastic)
		block(parade, "ParadeArchPost", Vector3.new(2, 9, 2), at(ax, 4.5, 76), TEAL, Enum.Material.SmoothPlastic)
		block(parade, "ParadeArchBeam", Vector3.new(2, 2, 18), at(ax, 9.5, 68), YELLOW, Enum.Material.SmoothPlastic)
	end
	for _, fx in { -40, 40 } do
		block(parade, "ParadeFloatBase", Vector3.new(12, 1, 8), at(fx, 0.5, 68), WHITE, Enum.Material.SmoothPlastic)
	end

	-- Parade dressing: two dressed floats on the Part 1 bases, bunting under
	-- both arches and toy props along both edges. The middle of the strip
	-- (z 63 to 73, away from the floats) stays open to walk along.
	for _, fx in { -40, 40 } do
		block(
			parade,
			"ParadeFloatPanel",
			Vector3.new(10, 3, 0.8),
			at(fx, 2.5, 71.5),
			PURPLE,
			Enum.Material.SmoothPlastic
		)
		block(
			parade,
			"ParadeGift",
			Vector3.new(2.5, 2.5, 2.5),
			at(fx - 3, 2.25, 67),
			CANDY,
			Enum.Material.SmoothPlastic
		)
		block(parade, "ParadeGift", Vector3.new(2.5, 2.5, 2.5), at(fx + 3, 2.25, 67), TEAL, Enum.Material.SmoothPlastic)
		cylZ(parade, "ParadeDrum", 3, 2, at(fx, 2.5, 68), YELLOW)
		block(parade, "ParadeFlagPole", Vector3.new(0.5, 5, 0.5), at(fx + 4, 3.5, 71), ORANGE, Enum.Material.Wood)
		block(
			parade,
			"ParadeFlag",
			Vector3.new(2.5, 1.5, 0.3),
			at(fx + 5.25, 5.5, 71),
			BIGTOP,
			Enum.Material.SmoothPlastic
		)
	end
	for _, ax in { -80, 80 } do
		for _, fz in { 63, 68, 73 } do
			block(
				parade,
				"ParadeBunting",
				Vector3.new(0.3, 1.4, 1.2),
				at(ax, 7.8, fz),
				CANDY,
				Enum.Material.SmoothPlastic
			)
		end
	end
	for _, prop in { { -120, 61.5 }, { -60, 61.5 }, { 0, 61.5 }, { 60, 61.5 }, { 120, 61.5 } } do
		block(
			parade,
			"ToyBlock",
			Vector3.new(2.2, 2.2, 2.2),
			at(prop[1], 1.4, prop[2]),
			TEAL,
			Enum.Material.SmoothPlastic
		)
		ball(parade, "ToyBall", Vector3.new(1.6, 1.6, 1.6), at(prop[1], 3.3, prop[2]), YELLOW)
	end
	for _, prop in { { -100, 74.5 }, { -20, 74.5 }, { 20, 74.5 }, { 100, 74.5 } } do
		block(
			parade,
			"ToyBlock",
			Vector3.new(2.2, 2.2, 2.2),
			at(prop[1], 1.4, prop[2]),
			PURPLE,
			Enum.Material.SmoothPlastic
		)
		ball(parade, "ToyBall", Vector3.new(1.6, 1.6, 1.6), at(prop[1], 3.3, prop[2]), CANDY)
	end

	-- landmark: big top (south-east) --------------------------------------------
	local bigTop = Instance.new("Folder")
	bigTop.Name = "BigTopPlot"
	bigTop.Parent = region
	decal(bigTop, "BigTopPad", Vector3.new(84, 0.3, 84), at(115, 0.16, 115), BIGTOP)
	plotPosts(bigTop, 115, 115, 40, 40, BIGTOP)
	block(bigTop, "BigTopPole", Vector3.new(2, 13, 2), at(115, 6.5, 115), WHITE, Enum.Material.SmoothPlastic)
	block(bigTop, "BigTopPoleTop", Vector3.new(4, 2, 4), at(115, 14, 115), YELLOW, Enum.Material.SmoothPlastic)

	-- The big top tent: 56 x 56 centred on the Part 1 pole at (115, 115), so
	-- the Jack-in-the-Box spawn (85, 85), both patrol points and the loot spot
	-- at (150, 90) stay just outside its walls. An 8-stud doorway faces south
	-- and another faces west; inside are a ring and stepped seating.
	wallX(bigTop, 115, 87, 56, 8, BIGTOP)
	wallZ(bigTop, 143, 115, 54.8, 8, WHITE)
	doorWallX(bigTop, 115, 143, 56, 8, 115, 8, BIGTOP, "BigTopDoorLintel")
	doorWallZ(bigTop, 87, 115, 54.8, 8, 115, 8, WHITE, "BigTopDoorLintel")
	block(bigTop, "BigTopRoof", Vector3.new(58, 1, 58), at(115, 8.8, 115), BIGTOP, Enum.Material.SmoothPlastic)
	block(bigTop, "BigTopRoof", Vector3.new(42, 1, 42), at(115, 9.8, 115), WHITE, Enum.Material.SmoothPlastic)
	block(bigTop, "BigTopRoof", Vector3.new(26, 1, 26), at(115, 10.8, 115), BIGTOP, Enum.Material.SmoothPlastic)
	block(bigTop, "BigTopRing", Vector3.new(18, 1.2, 2), at(115, 0.9, 106), YELLOW, Enum.Material.SmoothPlastic)
	block(bigTop, "BigTopRing", Vector3.new(18, 1.2, 2), at(115, 0.9, 124), YELLOW, Enum.Material.SmoothPlastic)
	block(bigTop, "BigTopRing", Vector3.new(2, 1.2, 16), at(106, 0.9, 115), YELLOW, Enum.Material.SmoothPlastic)
	block(bigTop, "BigTopRing", Vector3.new(2, 1.2, 16), at(124, 0.9, 115), YELLOW, Enum.Material.SmoothPlastic)
	ball(bigTop, "BigTopBall", Vector3.new(1.4, 1.4, 1.4), at(115, 1, 111), TEAL)
	ball(bigTop, "BigTopBall", Vector3.new(1.4, 1.4, 1.4), at(112, 1, 117), CANDY)
	ball(bigTop, "BigTopBall", Vector3.new(1.4, 1.4, 1.4), at(118, 1, 113), PURPLE)
	block(bigTop, "BigTopSeat", Vector3.new(32, 1, 4), at(115, 0.8, 93), TEAL, Enum.Material.SmoothPlastic)
	block(bigTop, "BigTopSeat", Vector3.new(32, 2, 4), at(115, 1.3, 97.5), PURPLE, Enum.Material.SmoothPlastic)
	block(bigTop, "BigTopSeat", Vector3.new(32, 3, 4), at(115, 1.8, 101.5), TEAL, Enum.Material.SmoothPlastic)
	block(bigTop, "BigTopSeat", Vector3.new(4, 1, 32), at(137, 0.8, 115), TEAL, Enum.Material.SmoothPlastic)
	block(bigTop, "BigTopSeat", Vector3.new(4, 2, 32), at(132.5, 1.3, 115), PURPLE, Enum.Material.SmoothPlastic)
	block(bigTop, "BigTopSeat", Vector3.new(4, 3, 32), at(128, 1.8, 115), TEAL, Enum.Material.SmoothPlastic)
	cylZ(bigTop, "BigTopDrum", 3, 2, at(100, 1.8, 135), YELLOW)
	block(bigTop, "BigTopSign", Vector3.new(16, 3, 0.8), at(115, 7, 144.1), YELLOW, Enum.Material.SmoothPlastic)

	-- landmark: giant-mushroom park (north-east) --------------------------------
	local mushroomPark = Instance.new("Folder")
	mushroomPark.Name = "MushroomParkPlot"
	mushroomPark.Parent = region
	decal(mushroomPark, "MushroomParkPad", Vector3.new(84, 0.3, 62), at(115, 0.16, -115), MUSHROOM)
	plotPosts(mushroomPark, 115, -115, 40, 29, TEAL)
	for _, m in { { 90, -100 }, { 135, -95 }, { 95, -135 } } do
		block(mushroomPark, "MushroomStem", Vector3.new(4, 8, 4), at(m[1], 4, m[2]), WHITE, Enum.Material.SmoothPlastic)
		local cap = block(
			mushroomPark,
			"MushroomCap",
			Vector3.new(13, 5, 13),
			at(m[1], 10, m[2]),
			BIGTOP,
			Enum.Material.SmoothPlastic
		)
		cap.Shape = Enum.PartType.Ball
		cap.CanCollide = false
	end

	-- More giant mushrooms, crossing paths, a tiny-mushroom ring and seating.
	decal(mushroomPark, "MushroomPath", Vector3.new(70, 0.25, 8), at(115, 0.14, -115), PAVING)
	decal(mushroomPark, "MushroomPath", Vector3.new(8, 0.25, 50), at(115, 0.14, -115), PAVING)
	for _, shroom in
		{
			{ x = 118, z = -88, color = CANDY },
			{ x = 152, z = -135, color = TEAL },
			{ x = 78, z = -120, color = PURPLE },
			{ x = 112, z = -122, color = ORANGE },
		}
	do
		cylY(mushroomPark, "MushroomStem", 4, 8, at(shroom.x, 4.3, shroom.z), WHITE)
		local cap = ball(mushroomPark, "MushroomCap", Vector3.new(13, 5, 13), at(shroom.x, 10, shroom.z), shroom.color)
		cap.CanCollide = false
		local spotA =
			ball(mushroomPark, "MushroomSpot", Vector3.new(1.6, 1.6, 1.6), at(shroom.x - 2.5, 12, shroom.z + 1), WHITE)
		spotA.CanCollide = false
		local spotB =
			ball(mushroomPark, "MushroomSpot", Vector3.new(1.6, 1.6, 1.6), at(shroom.x + 2.5, 12, shroom.z - 1), WHITE)
		spotB.CanCollide = false
	end
	for _, tiny in
		{ { 124, -115 }, { 119.5, -107.2 }, { 110.5, -107.2 }, { 106, -115 }, { 110.5, -122.8 }, { 119.5, -122.8 } }
	do
		cylY(mushroomPark, "TinyMushroomStem", 1.2, 2, at(tiny[1], 1.3, tiny[2]), WHITE)
		local cap = ball(mushroomPark, "TinyMushroomCap", Vector3.new(3, 1.8, 3), at(tiny[1], 2.8, tiny[2]), BIGTOP)
		cap.CanCollide = false
	end
	for _, legX in { 98, 102 } do
		block(
			mushroomPark,
			"MushroomTableLeg",
			Vector3.new(0.5, 2.3, 0.5),
			at(legX, 1.45, -90),
			ORANGE,
			Enum.Material.Wood
		)
	end
	block(mushroomPark, "MushroomTable", Vector3.new(6, 0.5, 3), at(100, 2.85, -90), TEAL, Enum.Material.SmoothPlastic)
	block(mushroomPark, "MushroomBench", Vector3.new(5, 1, 1.2), at(100, 0.8, -93.5), ORANGE, Enum.Material.Wood)
	block(mushroomPark, "MushroomBench", Vector3.new(5, 1, 1.2), at(100, 0.8, -86.5), ORANGE, Enum.Material.Wood)
	cylY(mushroomPark, "ToadstoolSeat", 2.5, 1.2, at(130, 0.9, -105), CANDY)
	cylY(mushroomPark, "ToadstoolSeat", 2.5, 1.2, at(135, 0.9, -102), PURPLE)

	-- markers -------------------------------------------------------------------
	-- New point markers (Part 3) are built opaque: MapLoader hides every point
	-- marker at load, so they never show in a raid, and keeping them opaque in
	-- the build keeps the transparent-part budget for the rift and exit zones.
	local function pointMarker(tag: string, cf: CFrame, size: Vector3, attrs: { [string]: any }?): Part
		local p = marker(tag, cf, size, attrs)
		p.Transparency = 0
		return p
	end

	for _, s in { { -140, 140 }, { -160, 140 }, { -140, 160 }, { -160, 160 } } do
		marker("EX_RaidSpawn", at(s[1], 1.5, s[2]), Vector3.new(2, 1, 2))
	end
	-- Raid spawns spread beyond the south-west rift: the west lane, the square,
	-- the mushroom park and the south-east grass.
	for _, s in { { -160, -60 }, { 20, 40 }, { 140, -140 }, { 160, 140 } } do
		pointMarker("EX_RaidSpawn", at(s[1], 1.5, s[2]), Vector3.new(2, 1, 2))
	end
	for _, rift in
		{
			{ id = "cartoon_sprinkle_gate", name = "Sprinkle Gate", x = -150, z = 150 },
			{ id = "cartoon_mushroom_gate", name = "Mushroom Gate", x = 150, z = -150 },
		}
	do
		local zone = marker(
			"EX_RiftPoint",
			at(rift.x, 5, rift.z),
			Vector3.new(18, 10, 18),
			{ RiftId = rift.id, RiftName = rift.name }
		)
		zone.Transparency = 0.85
		zone.Color = RIFT
	end
	for _, ex in
		{
			{ name = "Parade Arch Exit", x = 182, z = 62 },
			{ name = "Candy Lane Exit", x = -182, z = -120 },
			{ name = "Sprinkle South Exit", x = 0, z = 182 },
		}
	do
		local zone = marker("EX_Extract", at(ex.x, 3, ex.z), Vector3.new(16, 6, 16), { ExtractName = ex.name })
		zone.Color = TEAL
		zone.Transparency = 0.75
	end
	for _, s in
		{
			{ x = -150, z = -170, t = "cartoon_room" },
			{ x = -60, z = -160, t = "cartoon_room" },
			{ x = 20, z = -170, t = "cartoon_room" },
			{ x = 100, z = -170, t = "cartoon_room" },
			{ x = -170, z = -40, t = "cartoon_room" },
			{ x = -170, z = 40, t = "cartoon_room" },
			{ x = -60, z = -60, t = "cartoon_cache" },
			{ x = 60, z = -60, t = "cartoon_room" },
			{ x = 170, z = -40, t = "cartoon_room" },
			{ x = 170, z = 60, t = "cartoon_room" },
			{ x = -60, z = 100, t = "cartoon_room" },
			{ x = 60, z = 100, t = "cartoon_cache" },
			{ x = -120, z = 170, t = "cartoon_room" },
			{ x = -20, z = 170, t = "cartoon_room" },
			{ x = 60, z = 170, t = "cartoon_room" },
			{ x = 150, z = 90, t = "cartoon_cache" },
		}
	do
		marker("EX_LootSpawn", at(s.x, 1.5, s.z), Vector3.new(2, 1, 2), { LootTable = s.t })
	end
	-- Part 3 loot density: 24 more spots so every landmark area pays off,
	-- including the candy factory and big top interiors. All roll the cartoon
	-- tables; the deeper interior and landmark spots roll the cache table.
	for _, s in
		{
			-- Sprinkle Square plaza
			{ x = 14, z = 14, t = "cartoon_room" },
			{ x = -14, z = 14, t = "cartoon_room" },
			{ x = 14, z = -20, t = "cartoon_cache" },
			{ x = -20, z = -14, t = "cartoon_room" },
			-- candy factory interior
			{ x = -135, z = -118, t = "cartoon_room" },
			{ x = -115, z = -102, t = "cartoon_cache" },
			{ x = -100, z = -132, t = "cartoon_room" },
			{ x = -138, z = -132, t = "cartoon_room" },
			-- toy parade route, along the open middle of the strip
			{ x = -120, z = 68, t = "cartoon_room" },
			{ x = -60, z = 68, t = "cartoon_room" },
			{ x = 0, z = 68, t = "cartoon_cache" },
			{ x = 60, z = 68, t = "cartoon_room" },
			{ x = 120, z = 68, t = "cartoon_room" },
			-- big top interior
			{ x = 110, z = 110, t = "cartoon_room" },
			{ x = 120, z = 120, t = "cartoon_room" },
			{ x = 108, z = 122, t = "cartoon_room" },
			{ x = 95, z = 110, t = "cartoon_cache" },
			-- giant-mushroom park
			{ x = 85, z = -90, t = "cartoon_room" },
			{ x = 145, z = -90, t = "cartoon_room" },
			{ x = 85, z = -140, t = "cartoon_room" },
			{ x = 140, z = -135, t = "cartoon_cache" },
			{ x = 115, z = -100, t = "cartoon_room" },
			-- far corners
			{ x = -170, z = -170, t = "cartoon_room" },
			{ x = 170, z = 170, t = "cartoon_room" },
		}
	do
		pointMarker("EX_LootSpawn", at(s.x, 1.5, s.z), Vector3.new(2, 1, 2), { LootTable = s.t })
	end
	marker("EX_KillerSpawn", at(0, 3, -20), Vector3.new(4, 1, 4), { Killer = "windup_mayor", TerritoryRadius = 180 })
	marker("EX_KillerSpawn", at(85, 3, 85), Vector3.new(4, 1, 4), { Killer = "jack_in_the_box", TerritoryRadius = 55 })
	for _, p in { { -40, -75 }, { 40, -75 }, { -40, -30 }, { 40, -30 }, { 0, -115 }, { 85, 125 }, { 145, 85 } } do
		marker("EX_PatrolPoint", at(p[1], 3, p[2]), Vector3.new(2, 1, 2))
	end
	-- Patrol points spread into the interiors, the parade strip and the park.
	for _, p in { { -115, -115 }, { 110, 120 }, { 115, -115 }, { -100, 68 }, { 0, 36 } } do
		pointMarker("EX_PatrolPoint", at(p[1], 3, p[2]), Vector3.new(2, 1, 2))
	end
	for _, m in
		{
			{ mob = "jelly_heckler", x = -70, z = -150 },
			{ mob = "jelly_heckler", x = -170, z = -100 },
			{ mob = "jelly_heckler", x = 60, z = -140 },
			{ mob = "jelly_heckler", x = -90, z = 140 },
			{ mob = "clockwork_chick", x = 170, z = 100 },
			{ mob = "clockwork_chick", x = -140, z = -20 },
			{ mob = "clockwork_chick", x = 20, z = 140 },
			{ mob = "clockwork_chick", x = 90, z = -170 },
			{ mob = "jelly_heckler", x = -130, z = -150 },
			{ mob = "clockwork_chick", x = -90, z = -40 },
			{ mob = "jelly_heckler", x = 90, z = -40 },
			{ mob = "clockwork_chick", x = -150, z = 60 },
			{ mob = "jelly_heckler", x = 150, z = -60 },
		}
	do
		marker("EX_MobSpawn", at(m.x, 3, m.z), Vector3.new(2, 1, 2), { Mob = m.mob })
	end
	-- Mob spawns spread into the interiors, the parade strip, the square and
	-- the mushroom park, so no area is empty and none is bunched.
	for _, m in
		{
			{ mob = "jelly_heckler", x = -122, z = -118 },
			{ mob = "clockwork_chick", x = 115, z = 122 },
			{ mob = "jelly_heckler", x = 100, z = -140 },
			{ mob = "clockwork_chick", x = -20, z = 68 },
			{ mob = "jelly_heckler", x = 36, z = -10 },
			{ mob = "clockwork_chick", x = -40, z = 150 },
		}
	do
		pointMarker("EX_MobSpawn", at(m.x, 3, m.z), Vector3.new(2, 1, 2), { Mob = m.mob })
	end
end
