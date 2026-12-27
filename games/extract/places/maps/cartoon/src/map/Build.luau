--!strict
-- Wacky World (cartoon). Region 1: Sprinkle Square (OT-321, Part 1).
-- A 400 x 400 ground plan: ground and boundary, the town square in the middle,
-- and marked plots reserved for the candy factory, the toy parade route, the
-- big top and the giant-mushroom park. Part 2 builds the landmarks on the
-- plots, so Part 1 only lays pads, corner posts, route strips and signs.
-- Bright saturated colours, primitives only. -Z is north.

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

	-- reserved plot: candy factory (north-west) --------------------------------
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

	-- reserved plot: toy parade route (east-west strip south of the square) -----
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

	-- reserved plot: big top (south-east) ---------------------------------------
	local bigTop = Instance.new("Folder")
	bigTop.Name = "BigTopPlot"
	bigTop.Parent = region
	decal(bigTop, "BigTopPad", Vector3.new(84, 0.3, 84), at(115, 0.16, 115), BIGTOP)
	plotPosts(bigTop, 115, 115, 40, 40, BIGTOP)
	block(bigTop, "BigTopPole", Vector3.new(2, 13, 2), at(115, 6.5, 115), WHITE, Enum.Material.SmoothPlastic)
	block(bigTop, "BigTopPoleTop", Vector3.new(4, 2, 4), at(115, 14, 115), YELLOW, Enum.Material.SmoothPlastic)

	-- reserved plot: giant-mushroom park (north-east) ---------------------------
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

	-- markers -------------------------------------------------------------------
	for _, s in { { -140, 140 }, { -160, 140 }, { -140, 160 }, { -160, 160 } } do
		marker("EX_RaidSpawn", at(s[1], 1.5, s[2]), Vector3.new(2, 1, 2))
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
	marker("EX_KillerSpawn", at(0, 3, -20), Vector3.new(4, 1, 4), { Killer = "windup_mayor", TerritoryRadius = 180 })
	marker("EX_KillerSpawn", at(85, 3, 85), Vector3.new(4, 1, 4), { Killer = "jack_in_the_box", TerritoryRadius = 55 })
	for _, p in { { -40, -75 }, { 40, -75 }, { -40, -30 }, { 40, -30 }, { 0, -115 }, { 85, 125 }, { 145, 85 } } do
		marker("EX_PatrolPoint", at(p[1], 3, p[2]), Vector3.new(2, 1, 2))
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
end
