--!strict
-- Forest Cabin as a standalone region builder for Lantern's Rest (horror Realm).
-- Ported from the forest_cabin place build with coordinates relative to `origin`, the
-- region module pattern of dust_creek/src/map/regions/rust_junction.luau: the whole
-- 420 x 420 region (cabin, shed, campsite, bog, shelters, interiors and markers) is
-- built under Regions/forest_cabin and can be moved by changing `origin`. It is not
-- joined into Slasher Town yet. Rift point ids are prefixed with the region id.
-- Primitives only; this builder creates no sound instances.
-- Only uses Instance, Vector3, CFrame, Color3, Enum and math so tests can run it in Lune.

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

local function marker(parent: Instance, tag: string, cf: CFrame, size: Vector3, attrs: { [string]: any }?): Part
	local p = Instance.new("Part")
	p.Name = tag
	p.Size = size
	p.CFrame = cf
	p.Anchored = true
	p.CanCollide = false
	-- OT-334: hidden point markers are built opaque; MapLoader hides them at load.
	local hiddenPoint = tag == "EX_RaidSpawn"
		or tag == "EX_LootSpawn"
		or tag == "EX_KillerSpawn"
		or tag == "EX_MobSpawn"
		or tag == "EX_PatrolPoint"
	p.Transparency = if hiddenPoint then 0 else 1
	p:AddTag(tag)
	if attrs then
		for k, v in attrs do
			p:SetAttribute(k, v)
		end
	end
	p.Parent = parent
	return p
end

local WOOD = Color3.fromRGB(92, 64, 44)
local DARK_WOOD = Color3.fromRGB(60, 42, 30)
local BARK = Color3.fromRGB(70, 52, 38)
local PINE = Color3.fromRGB(30, 58, 36)
local GROUND = Color3.fromRGB(46, 58, 38)

-- All visible dressing is made from stock parts, never from imported assets.
local PINE_TINTS = { Color3.fromRGB(38, 65, 45), Color3.fromRGB(51, 80, 54), Color3.fromRGB(60, 89, 62) }
local LEAF_TINTS = { Color3.fromRGB(61, 89, 51), Color3.fromRGB(71, 95, 58), Color3.fromRGB(88, 108, 67) }
local ROCK_TINTS = { Color3.fromRGB(78, 87, 84), Color3.fromRGB(91, 97, 90), Color3.fromRGB(66, 76, 77) }
local TREE_SCALE = { 0.72, 1, 1.22 }
local PATH_WIDTH = 8
-- OT-269: the original 320 x 320 forest; everything outside it is the outer ring.
local CORE_HALF = 160
-- Outer-ring points of interest: centre and half extents (x, z) kept clear of trees.
local OUTER_POIS = {
	{ name = "Standing Stones", x = 0, z = 188, hx = 15, hz = 15 },
	{ name = "Charcoal Kilns", x = -186, z = -30, hx = 16, hz = 16 },
	{ name = "Sawmill Ruin", x = -40, z = -188, hx = 17, hz = 13 },
}
local MOSS = Color3.fromRGB(74, 92, 52)
local SOOT = Color3.fromRGB(58, 52, 48)
local DARK_IRON = Color3.fromRGB(46, 46, 50)

type Segment = { a: Vector3, b: Vector3 }
type Protected = { cf: CFrame, half: Vector3 }
type DressingOptions = {
	free: (number, number, number) -> boolean,
	rand: () -> number,
}

local function prop(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?,
	collides: boolean?,
	shadows: boolean?
): Part
	local part = block(parent, name, size, cf, color, material)
	part.Shape = shape or Enum.PartType.Block
	part.CanCollide = collides == true
	part.CanQuery = collides == true
	part.CanTouch = false
	part.CastShadow = shadows == true
	return part
end

local function pine(parent: Instance, x: number, z: number, scale: number, yaw: number, tint: Color3)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
	local h = 8.8 * scale
	prop(
		parent,
		"PineTrunk",
		Vector3.new(h, 1.25 * scale, 1.25 * scale),
		base * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
		BARK,
		Enum.Material.Wood,
		Enum.PartType.Cylinder,
		true,
		h > 6
	)
	-- OT-334: two stacked bough tiers, matching the Slasher Town outer-ring pines.
	for i = 0, 1 do
		local w = (11 - i * 2.7) * scale
		local leaf = tint:Lerp(PINE_TINTS[3], i * 0.17)
		local layer = base * CFrame.new(0, (8.5 + i * 3.6) * scale, 0) * CFrame.Angles(0, i * 1.1, 0)
		prop(
			parent,
			"PineBough",
			Vector3.new(w, (7.7 - i * 0.8) * scale, w * 0.8),
			layer,
			leaf,
			Enum.Material.LeafyGrass,
			Enum.PartType.Wedge
		)
	end
end

local function birch(parent: Instance, x: number, z: number, scale: number, yaw: number, tint: Color3)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
	local h = 13 * scale
	local bark = Color3.fromRGB(169, 160, 130)
	prop(
		parent,
		"BirchTrunk",
		Vector3.new(h, scale, scale),
		base * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
		bark,
		Enum.Material.Wood,
		Enum.PartType.Cylinder,
		true,
		h > 6
	)
	prop(
		parent,
		"BirchFork",
		Vector3.new(5 * scale, 0.6 * scale, 0.6 * scale),
		base * CFrame.new(1.2 * scale, 10.8 * scale, 0) * CFrame.Angles(0, 0, 0.96),
		bark,
		Enum.Material.Wood,
		Enum.PartType.Cylinder
	)
	for i = -1, 1 do
		prop(
			parent,
			"BirchCrown",
			Vector3.new(6.3, 5.7, 5.8) * scale,
			base * CFrame.new(i * 2.5 * scale, (13.3 - math.abs(i)) * scale, 0),
			tint,
			Enum.Material.LeafyGrass,
			Enum.PartType.Ball
		)
	end
end

local function trailNetwork(root: Instance): { Segment }
	local folder = Instance.new("Folder")
	folder.Name = "Trails"
	folder.Parent = root
	local routes = {
		{
			name = "Cabin",
			points = {
				{ -120, -130 },
				{ -108, -118 },
				{ -86, -98 },
				{ -65, -72 },
				{ -47, -53 },
				{ -18, -41 },
				{ -3, -22 },
				{ 0, -5 },
				{ 0, -1 },
			},
		},
		{ name = "SpawnSpur", points = { { -105, -135 }, { -102, -126 }, { -108, -118 } } },
		{ name = "LoggingRoad", points = { { 0, -5 }, { 17, -8 }, { 36, -13 }, { 56, -4 }, { 79, 9 }, { 107, 24 } } },
		{
			name = "OldBridge",
			points = { { 56, -4 }, { 71, -26 }, { 82, -57 }, { 89, -86 }, { 102, -105 }, { 118, -117 }, { 145, -120 } },
		},
		-- OT-269: spurs into the outer ring, appended so the original strips keep their heights.
		{ name = "StoneCircle", points = { { 96, 108 }, { 70, 128 }, { 40, 150 }, { 16, 168 }, { 4, 178 } } },
		{ name = "Kilns", points = { { -65, -72 }, { -98, -62 }, { -130, -48 }, { -158, -38 }, { -172, -33 } } },
		{ name = "Sawmill", points = { { -86, -98 }, { -78, -124 }, { -62, -150 }, { -48, -170 }, { -42, -178 } } },
	}
	local segments: { Segment } = {}
	local shades = { Color3.fromRGB(79, 73, 59), Color3.fromRGB(78, 72, 58), Color3.fromRGB(80, 74, 59) }
	for _, route in routes do
		for i = 2, #route.points do
			local first, last = route.points[i - 1], route.points[i]
			-- Offset neighboring strips vertically by a hair to avoid flicker at elbows.
			local y = 0.055 + (#segments + 1) * 0.0007
			local a, b = Vector3.new(first[1], y, first[2]), Vector3.new(last[1], y, last[2])
			table.insert(segments, { a = a, b = b })
			local width = PATH_WIDTH
			local jointOverlap = if i == #route.points and route.name == "Cabin" then 0 else width / 2
			local strip = prop(
				folder,
				route.name .. "Trail",
				Vector3.new(width, 0.065, (b - a).Magnitude + jointOverlap),
				CFrame.lookAt((a + b) / 2, b),
				shades[(i - 2) % #shades + 1],
				Enum.Material.Ground
			)
			strip:SetAttribute("TrailStart", a)
			strip:SetAttribute("TrailEnd", b)
		end
	end
	return segments
end

local function pointDistanceSquared(x: number, z: number, segment: Segment): number
	local dx, dz = segment.b.X - segment.a.X, segment.b.Z - segment.a.Z
	local t = math.clamp(((x - segment.a.X) * dx + (z - segment.a.Z) * dz) / (dx * dx + dz * dz), 0, 1)
	return (x - segment.a.X - t * dx) ^ 2 + (z - segment.a.Z - t * dz) ^ 2
end

local function forestOptions(markers: Folder, halfX: number, halfZ: number, trails: { Segment }): DressingOptions
	local protected: { Protected } = {}
	for _, inst in markers:GetChildren() do
		if inst:IsA("BasePart") then
			table.insert(protected, { cf = inst.CFrame, half = inst.Size / 2 })
		end
	end
	local seed = 6147
	local function rand(): number
		seed = (seed * 48271) % 2147483647
		return seed / 2147483647
	end

	local function free(x: number, z: number, radius: number): boolean
		if math.abs(x) + radius >= halfX - 1 or math.abs(z) + radius >= halfZ - 1 then
			return false
		end
		-- Keep the full logging road and approaches, cabin, shed, campsite and bog clear.
		for _, r in
			{
				{ 107, 0, 12, halfZ },
				{ 0, 10, 18, 15 },
				{ -28, -24, 9, 8 },
				{ 29, -34, 11, 11 },
				{ -100, 100, 21, 16 },
				{ 150, -120, 6, 16 },
				{ OUTER_POIS[1].x, OUTER_POIS[1].z, OUTER_POIS[1].hx, OUTER_POIS[1].hz },
				{ OUTER_POIS[2].x, OUTER_POIS[2].z, OUTER_POIS[2].hx, OUTER_POIS[2].hz },
				{ OUTER_POIS[3].x, OUTER_POIS[3].z, OUTER_POIS[3].hx, OUTER_POIS[3].hz },
			}
		do
			if math.abs(x - r[1]) < r[3] + radius and math.abs(z - r[2]) < r[4] + radius then
				return false
			end
		end
		for _, zone in protected do
			local p = zone.cf:PointToObjectSpace(Vector3.new(x, zone.cf.Position.Y, z))
			local dx = math.max(0, math.abs(p.X) - zone.half.X)
			local dz = math.max(0, math.abs(p.Z) - zone.half.Z)
			if dx * dx + dz * dz < (radius + 4) ^ 2 then
				return false
			end
		end
		for _, segment in trails do
			if pointDistanceSquared(x, z, segment) < (PATH_WIDTH / 2 + radius + 2) ^ 2 then
				return false
			end
		end
		return true
	end
	return { free = free, rand = rand }
end

local function landmarks(parent: Folder, options: DressingOptions)
	-- A firewood stack by the shed, with individual logs that read from the path.
	if options.free(-47, -17, 5) then
		for row = 0, 2 do
			for column = 0, 3 - row do
				prop(
					parent,
					"WoodpileLog",
					Vector3.new(5, 0.74, 0.74),
					CFrame.new(-47, 0.45 + row * 0.65, -18.6 + column * 1.0 + row * 0.45) * CFrame.Angles(0, 0.14, 0),
					WOOD,
					Enum.Material.Wood,
					Enum.PartType.Cylinder,
					true
				)
			end
		end
	end
	if options.free(-57, -33, 4.2) then
		local origin = CFrame.new(-57, 0, -33) * CFrame.Angles(0, -0.3, 0)
		for _, side in { -1, 1 } do
			prop(
				parent,
				"OuthouseWall",
				Vector3.new(0.25, 5.9, 3.8),
				origin * CFrame.new(side * 1.8, 2.95, 0),
				WOOD,
				Enum.Material.WoodPlanks,
				nil,
				true
			)
		end
		prop(
			parent,
			"OuthouseBack",
			Vector3.new(3.6, 5.9, 0.25),
			origin * CFrame.new(0, 2.95, 1.8),
			WOOD,
			Enum.Material.WoodPlanks,
			nil,
			true
		)
		prop(
			parent,
			"OuthouseDoor",
			Vector3.new(3.5, 5.5, 0.22),
			origin * CFrame.new(0, 2.75, -1.78),
			DARK_WOOD,
			Enum.Material.WoodPlanks,
			nil,
			true
		)
		prop(
			parent,
			"OuthouseRoof",
			Vector3.new(4.7, 0.3, 4.7),
			origin * CFrame.new(0, 5.9, 0) * CFrame.Angles(0.11, 0, 0),
			DARK_WOOD,
			Enum.Material.WoodPlanks,
			nil,
			true
		)
	end
	if options.free(141, -87, 7) then
		-- An old rowboat hauled onto the grass, outside the extract landing.
		local boat = CFrame.new(141, 0.7, -87) * CFrame.Angles(0, 0.68, 0.13)
		prop(parent, "RowboatKeel", Vector3.new(2.8, 0.35, 9.8), boat, DARK_WOOD, Enum.Material.WoodPlanks)
		for _, side in { -1, 1 } do
			prop(
				parent,
				"RowboatRail",
				Vector3.new(0.34, 1.05, 7.6),
				boat * CFrame.new(side * 1.45, 0.4, 0) * CFrame.Angles(0, 0, -side * 0.25),
				WOOD,
				Enum.Material.WoodPlanks
			)
			for _, tip in { -1, 1 } do
				prop(
					parent,
					"RowboatEnd",
					Vector3.new(0.3, 0.9, 2.6),
					boat * CFrame.new(side * 0.77, 0.4, tip * 4.5) * CFrame.Angles(0, -side * tip * 0.63, 0),
					WOOD,
					Enum.Material.WoodPlanks
				)
			end
		end
		for _, z in { -2.5, 1.4 } do
			prop(
				parent,
				"RowboatSeat",
				Vector3.new(3, 0.2, 0.62),
				boat * CFrame.new(0, 0.68, z),
				DARK_WOOD,
				Enum.Material.WoodPlanks
			)
		end
	end
end

-- Low undergrowth for one grid cell: a boulder, a stump with a fallen log, or a bush with fronds.
-- `mossy` (outer ring only) adds a moss cap to boulders; the original pass never sets it.
local function undergrowth(
	foliage: Folder,
	x: number,
	z: number,
	yaw: number,
	variant: number,
	tone: number,
	mossy: boolean
)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
	if variant < 0.12 then
		prop(
			foliage,
			"Boulder",
			Vector3.new(5.8, 2.8, 3.7),
			base * CFrame.new(0, 0.95, 0),
			ROCK_TINTS[tone],
			Enum.Material.Slate,
			Enum.PartType.Ball,
			true
		)
		prop(
			foliage,
			"RockFragment",
			Vector3.new(2.2, 1, 1.6),
			base * CFrame.new(2.7, 0.34, 0.6),
			ROCK_TINTS[tone],
			Enum.Material.Rock,
			Enum.PartType.Ball,
			true
		)
		if mossy then
			prop(
				foliage,
				"MossCap",
				Vector3.new(3.6, 0.5, 2.4),
				base * CFrame.new(0, 2.2, 0),
				MOSS,
				Enum.Material.LeafyGrass,
				Enum.PartType.Ball
			)
		end
	elseif variant < 0.23 then
		local stump = base * CFrame.new(-2.1, 0.48, 0) * CFrame.Angles(0, 0, math.pi / 2)
		prop(foliage, "Stump", Vector3.new(0.96, 2, 2), stump, BARK, Enum.Material.Wood, Enum.PartType.Cylinder)
		prop(
			foliage,
			"StumpCut",
			Vector3.new(0.08, 1.7, 1.7),
			stump * CFrame.new(0.5, 0, 0),
			Color3.fromRGB(151, 108, 70),
			Enum.Material.Wood,
			Enum.PartType.Cylinder
		)
		prop(
			foliage,
			"FallenLog",
			Vector3.new(5.4, 1.1, 1.1),
			base * CFrame.new(0.3, 0.48, 1.6),
			WOOD,
			Enum.Material.Wood,
			Enum.PartType.Cylinder,
			true
		)
	else
		prop(
			foliage,
			"Bush",
			Vector3.new(3.2, 1.7, 2.8),
			base * CFrame.new(0, 0.59, 0),
			LEAF_TINTS[tone],
			Enum.Material.LeafyGrass,
			Enum.PartType.Ball
		)
		-- Two fronds on each side form a low layered silhouette without collision.
		for i = 1, 4 do
			local leaf = base * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 0.39, 1.38)
			prop(
				foliage,
				"FernFrond",
				Vector3.new(0.8, 0.38, 2.25),
				leaf * CFrame.Angles(-0.24, 0, 0),
				LEAF_TINTS[(tone + i) % #LEAF_TINTS + 1],
				Enum.Material.LeafyGrass,
				Enum.PartType.Ball
			)
		end
	end
end

-- OT-269: a dead, bare pine (deadfall in waiting) for the outer ring's wilder edge.
local function snag(parent: Instance, x: number, z: number, scale: number, yaw: number)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
	local h = 10 * scale
	local grey = Color3.fromRGB(104, 98, 90)
	prop(
		parent,
		"SnagTrunk",
		Vector3.new(h, 1.1 * scale, 1.1 * scale),
		base * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.pi / 2 + 0.06),
		grey,
		Enum.Material.Wood,
		Enum.PartType.Cylinder,
		true,
		h > 6
	)
	prop(
		parent,
		"SnagBranch",
		Vector3.new(4 * scale, 0.45 * scale, 0.45 * scale),
		base * CFrame.new(1.3 * scale, h * 0.72, 0) * CFrame.Angles(0, 0, 0.7),
		grey,
		Enum.Material.Wood,
		Enum.PartType.Cylinder
	)
end

-- OT-269: the outer ring's points of interest, trail signs and lantern posts. Everything is
-- stock primitives with no lights, Neon or transparency. Returns the trail-furniture spots so
-- the forest pass keeps trees off them.
local function outerLand(world: Folder, options: DressingOptions): { { number } }
	local group = Instance.new("Folder")
	group.Name = "Outer Land"
	group.Parent = world
	local function poi(index: number): (Folder, CFrame)
		local spec = OUTER_POIS[index]
		local f = Instance.new("Folder")
		f.Name = spec.name
		f:SetAttribute("PointOfInterest", spec.name)
		f:SetAttribute("Centre", Vector3.new(spec.x, 0, spec.z))
		f.Parent = group
		return f, CFrame.new(spec.x, 0, spec.z)
	end

	-- Standing Stones (north): a broken ring of mossy stones around a cairn, open to the south
	-- where the trail arrives.
	local stones, at = poi(1)
	for k = 0, 7 do
		local a = math.pi / 8 + k * math.pi / 4
		if math.sin(a) > -0.9 then
			local h = 5.4 + (k * 3 % 5) * 0.8
			local tint = ROCK_TINTS[k % #ROCK_TINTS + 1]
			local spot = at
				* CFrame.new(math.cos(a) * 9, 0, math.sin(a) * 9)
				* CFrame.Angles(0, -a, 0)
				* CFrame.Angles(0, 0, (k % 3 - 1) * 0.07)
			prop(
				stones,
				"Standing Stone",
				Vector3.new(2.4, h, 1.6),
				spot * CFrame.new(0, h / 2 - 0.3, 0),
				tint,
				Enum.Material.Slate,
				nil,
				true,
				true
			)
			prop(
				stones,
				"Stone Moss",
				Vector3.new(2.5, 0.35, 1.7),
				spot * CFrame.new(0, h - 0.25, 0),
				MOSS,
				Enum.Material.LeafyGrass
			)
		end
	end
	prop(
		stones,
		"Fallen Stone",
		Vector3.new(6, 1.6, 2.4),
		at * CFrame.new(13.5, 0.7, 3) * CFrame.Angles(0, 0.4, 0.05),
		ROCK_TINTS[2],
		Enum.Material.Slate,
		nil,
		true
	)
	for i, c in { { 3.2, 0.8 }, { 2.4, 2.3 }, { 1.5, 3.5 } } do
		prop(
			stones,
			"Cairn Stone",
			Vector3.new(c[1], c[1] * 0.6, c[1]),
			at * CFrame.new(0, c[2], 0) * CFrame.Angles(0, i * 0.9, 0),
			ROCK_TINTS[i],
			Enum.Material.Rock,
			nil,
			i == 1
		)
	end

	-- Charcoal Kilns (west): two soot-dark domed kilns facing the trail, with a log stack
	-- between them, a charcoal heap and a leaning rake.
	local kilns, kat = poi(2)
	for _, dz in { -8, 10 } do
		local k = kat * CFrame.new(-4, 0, dz)
		prop(
			kilns,
			"Kiln Body",
			Vector3.new(6, 9, 9),
			k * CFrame.new(0, 3, 0) * CFrame.Angles(0, 0, math.pi / 2),
			SOOT,
			Enum.Material.Brick,
			Enum.PartType.Cylinder,
			true,
			true
		)
		prop(
			kilns,
			"Kiln Dome",
			Vector3.new(9, 9, 9),
			k * CFrame.new(0, 6, 0),
			SOOT,
			Enum.Material.Brick,
			Enum.PartType.Ball,
			true,
			true
		)
		prop(
			kilns,
			"Kiln Band",
			Vector3.new(0.5, 9.3, 9.3),
			k * CFrame.new(0, 5.8, 0) * CFrame.Angles(0, 0, math.pi / 2),
			DARK_IRON,
			Enum.Material.Metal,
			Enum.PartType.Cylinder
		)
		prop(
			kilns,
			"Kiln Mouth",
			Vector3.new(0.4, 3.2, 2.6),
			k * CFrame.new(4.45, 1.6, 0),
			Color3.fromRGB(24, 22, 22),
			Enum.Material.Slate
		)
		prop(
			kilns,
			"Kiln Chimney",
			Vector3.new(3, 0.9, 0.9),
			k * CFrame.new(0, 11, 0) * CFrame.Angles(0, 0, math.pi / 2),
			SOOT,
			Enum.Material.Brick,
			Enum.PartType.Cylinder
		)
	end
	for row = 0, 2 do
		for column = 0, 2 - row do
			prop(
				kilns,
				"Kiln Log",
				Vector3.new(5, 0.8, 0.8),
				kat * CFrame.new(-4, 0.45 + row * 0.7, -1.2 + column * 0.95 + row * 0.47),
				WOOD,
				Enum.Material.Wood,
				Enum.PartType.Cylinder,
				true
			)
		end
	end
	prop(
		kilns,
		"Charcoal Heap",
		Vector3.new(3.4, 3.4, 3.4),
		kat * CFrame.new(5, 0.4, -12),
		Color3.fromRGB(30, 30, 32),
		Enum.Material.Slate,
		Enum.PartType.Ball
	)
	prop(
		kilns,
		"Rake Handle",
		Vector3.new(0.25, 5.5, 0.25),
		kat * CFrame.new(5, 2.6, 12) * CFrame.Angles(0, 0, 0.35),
		WOOD,
		Enum.Material.Wood
	)
	prop(kilns, "Rake Head", Vector3.new(0.3, 0.3, 2), kat * CFrame.new(5.95, 0.2, 12), DARK_IRON, Enum.Material.Metal)

	-- Sawmill Ruin (south): a cobbled floor with a half-fallen roof, a rusted blade in its saw
	-- table, a log carriage, a plank stack and a sawdust heap.
	local mill, mat = poi(3)
	local floorTop = 1
	prop(
		mill,
		"Mill Floor",
		Vector3.new(24, floorTop, 14),
		mat * CFrame.new(0, floorTop / 2, 0),
		Color3.fromRGB(96, 94, 88),
		Enum.Material.Cobblestone,
		nil,
		true
	)
	for _, p in { { -11, -6, 9 }, { -11, 6, 9 }, { 11, -6, 4.5 }, { 11, 6, 4.5 } } do
		prop(
			mill,
			"Mill Post",
			Vector3.new(1, p[3], 1),
			mat * CFrame.new(p[1], floorTop + p[3] / 2, p[2]),
			DARK_WOOD,
			Enum.Material.WoodPlanks,
			nil,
			true,
			true
		)
	end
	prop(
		mill,
		"Mill Roof",
		Vector3.new(13, 0.5, 15),
		mat * CFrame.new(-5.5, floorTop + 9.1, 0) * CFrame.Angles(0, 0, -0.1),
		PINE_TINTS[1]:Lerp(DARK_WOOD, 0.6),
		Enum.Material.WoodPlanks,
		nil,
		false,
		true
	)
	prop(
		mill,
		"Fallen Roof",
		Vector3.new(9, 0.5, 13),
		mat * CFrame.new(6.5, floorTop + 1.6, 0.5) * CFrame.Angles(0.04, 0.1, 0.32),
		DARK_WOOD,
		Enum.Material.WoodPlanks
	)
	prop(
		mill,
		"Saw Table",
		Vector3.new(2, 2, 10),
		mat * CFrame.new(2, floorTop + 1, -1),
		WOOD,
		Enum.Material.WoodPlanks,
		nil,
		true
	)
	prop(
		mill,
		"Saw Blade",
		Vector3.new(0.2, 6, 6),
		mat * CFrame.new(2, floorTop + 2.6, -1),
		Color3.fromRGB(122, 98, 84),
		Enum.Material.CorrodedMetal,
		Enum.PartType.Cylinder
	)
	for _, dx in { -1.3, 1.3 } do
		prop(
			mill,
			"Carriage Log",
			Vector3.new(10, 2, 2),
			mat * CFrame.new(-5 + dx, floorTop + 1, -1) * CFrame.Angles(0, math.pi / 2, 0),
			BARK,
			Enum.Material.Wood,
			Enum.PartType.Cylinder,
			true
		)
	end
	for i = 0, 3 do
		prop(
			mill,
			"Plank Stack",
			Vector3.new(8, 0.3, 1.2),
			mat * CFrame.new(-4, floorTop + 0.15 + i * 0.32, 5) * CFrame.Angles(0, (i % 2) * 0.05, 0),
			WOOD,
			Enum.Material.WoodPlanks,
			nil,
			i == 0
		)
	end
	prop(
		mill,
		"Sawdust Heap",
		Vector3.new(3, 3, 3),
		mat * CFrame.new(8, floorTop - 0.4, 4.5),
		Color3.fromRGB(176, 150, 112),
		Enum.Material.Sand,
		Enum.PartType.Ball
	)

	-- Trail furniture: a fingerpost where each spur leaves the old network, and a lantern post
	-- beside every later stretch. Lanterns are dark iron and amber plastic: no light, no Neon.
	local spots: { { number } } = {}
	local spurs = {
		{ { 96, 108 }, { 70, 128 }, { 40, 150 }, { 16, 168 }, { 4, 178 } },
		{ { -65, -72 }, { -98, -62 }, { -130, -48 }, { -158, -38 }, { -172, -33 } },
		{ { -86, -98 }, { -78, -124 }, { -62, -150 }, { -48, -170 }, { -42, -178 } },
	}
	local furniture = Instance.new("Folder")
	furniture.Name = "Trail Furniture"
	furniture.Parent = group
	for _, points in spurs do
		for i = 2, #points - 1 do
			local a = Vector3.new(points[i - 1][1], 0, points[i - 1][2])
			local b = Vector3.new(points[i][1], 0, points[i][2])
			local dir = (b - a).Unit
			local side = Vector3.new(-dir.Z, 0, dir.X) * (if i % 2 == 0 then 8 else -8)
			local along = if i == 2 then a + dir * 10 else (a + b) / 2
			local p = along + side
			if not options.free(p.X, p.Z, 1.2) then
				-- Another trail is close on that side: use the other verge.
				side = -side
				p = along + side
			end
			if options.free(p.X, p.Z, 1.2) then
				table.insert(spots, { p.X, p.Z, 1.2 })
				-- `base` faces the trail, so the lantern hangs out over its edge.
				local base = CFrame.lookAt(p, p - side)
				prop(
					furniture,
					"Lantern Post",
					Vector3.new(0.5, 7, 0.5),
					base * CFrame.new(0, 3.5, 0),
					DARK_WOOD,
					Enum.Material.WoodPlanks,
					nil,
					true
				)
				if i == 2 then
					-- The fingerpost: a board with a pointed end aimed down the spur.
					local sign = CFrame.lookAt(p, p + dir)
					prop(
						furniture,
						"Sign Board",
						Vector3.new(0.2, 0.9, 3.4),
						sign * CFrame.new(0, 5.6, -1.5),
						WOOD,
						Enum.Material.WoodPlanks
					)
					prop(
						furniture,
						"Sign Point",
						Vector3.new(0.2, 0.9, 0.9),
						sign * CFrame.new(0, 5.6, -3.65) * CFrame.Angles(0, math.pi, 0),
						WOOD,
						Enum.Material.WoodPlanks,
						Enum.PartType.Wedge
					)
				end
				prop(
					furniture,
					"Lantern Arm",
					Vector3.new(0.25, 0.25, 1.4),
					base * CFrame.new(0, 6.6, -0.7),
					DARK_IRON,
					Enum.Material.Metal
				)
				prop(
					furniture,
					"Lantern Cap",
					Vector3.new(0.9, 0.25, 0.9),
					base * CFrame.new(0, 6.25, -1.35),
					DARK_IRON,
					Enum.Material.Metal
				)
				prop(
					furniture,
					"Lantern Glass",
					Vector3.new(0.6, 0.8, 0.6),
					base * CFrame.new(0, 5.75, -1.35),
					Color3.fromRGB(214, 160, 82),
					Enum.Material.SmoothPlastic
				)
			end
		end
	end
	return spots
end

local function buildForest(world: Folder, markers: Folder, halfX: number, halfZ: number)
	local trails = trailNetwork(world)
	local options = forestOptions(markers, halfX, halfZ, trails)
	local rand = options.rand
	local foliage = Instance.new("Folder")
	foliage.Name = "ForestDressing"
	foliage.Parent = world
	local accents = Instance.new("Folder")
	accents.Name = "ForestLandmarks"
	accents.Parent = world
	landmarks(accents, options)
	local keepClear = { { -47, -17, 5 }, { -57, -33, 4.2 }, { 141, -87, 7 } }
	for _, spot in outerLand(world, options) do
		table.insert(keepClear, spot)
	end

	local function free(x: number, z: number, radius: number): boolean
		-- Leave a little air around the hand-placed scene props as well as the trails.
		for _, spot in keepClear do
			if (x - spot[1]) ^ 2 + (z - spot[2]) ^ 2 < (radius + spot[3] + 1) ^ 2 then
				return false
			end
		end
		return options.free(x, z, radius)
	end

	for gx = -146, 146, 15 do
		for gz = -146, 146, 15 do
			local x, z = gx + (rand() - 0.5) * 8, gz + (rand() - 0.5) * 8
			local scale = TREE_SCALE[math.floor(rand() * #TREE_SCALE) + 1]
			local tint = math.floor(rand() * #PINE_TINTS) + 1
			local yaw, variant = rand() * 2 * math.pi, rand()
			-- The cabin clearing reads as open space, not another wall of trees.
			if (math.abs(x) >= 40 or math.abs(z) >= 42 or variant > 0.84) and free(x, z, 8.8 * scale) then
				if variant < 0.22 then
					birch(foliage, x, z, scale, yaw, LEAF_TINTS[tint])
				else
					pine(foliage, x, z, scale, yaw, PINE_TINTS[tint])
				end
			end
		end
	end

	for gx = -139, 143, 18 do
		for gz = -139, 143, 18 do
			local x, z = gx + (rand() - 0.5) * 7, gz + (rand() - 0.5) * 7
			local yaw, variant = rand() * 2 * math.pi, rand()
			local tone = math.floor(rand() * #LEAF_TINTS) + 1
			if free(x, z, 5.1) and variant < 0.91 then
				undergrowth(foliage, x, z, yaw, variant, tone, false)
			end
		end
	end

	-- OT-269: the outer ring (outside the original 320 x 320). Runs after the original passes, so
	-- their random sequence and layout are unchanged. Sparser than the core so the larger map
	-- stays inside the part budget, with taller pines, dead snags and mossy boulders at the edge.
	local RING_SCALE = { 0.72, 1, 1.22, 1.4 }
	for gx = -204, 204, 19 do
		for gz = -204, 204, 19 do
			local x, z = gx + (rand() - 0.5) * 8, gz + (rand() - 0.5) * 8
			local scale = RING_SCALE[math.floor(rand() * #RING_SCALE) + 1]
			local tint = math.floor(rand() * #PINE_TINTS) + 1
			local yaw, variant = rand() * 2 * math.pi, rand()
			local outside = math.max(math.abs(x), math.abs(z)) >= CORE_HALF
			if outside and variant < 0.8 and free(x, z, 8.8 * scale) then
				if variant < 0.12 then
					birch(foliage, x, z, scale, yaw, LEAF_TINTS[tint])
				elseif variant < 0.24 then
					snag(foliage, x, z, scale, yaw)
				else
					pine(foliage, x, z, scale, yaw, PINE_TINTS[tint])
				end
			end
		end
	end
	for gx = -201, 201, 28 do
		for gz = -201, 201, 28 do
			local x, z = gx + (rand() - 0.5) * 9, gz + (rand() - 0.5) * 9
			local yaw, variant = rand() * 2 * math.pi, rand()
			local tone = math.floor(rand() * #LEAF_TINTS) + 1
			local outside = math.max(math.abs(x), math.abs(z)) >= CORE_HALF
			if outside and variant < 0.9 and free(x, z, 5.1) then
				-- Weighted toward boulders and deadfall at the wild edge.
				undergrowth(foliage, x, z, yaw, variant * 0.5, tone, true)
			end
		end
	end

	-- The cabin's only warm window uses Neon geometry, not a second light.
	prop(
		accents,
		"WarmCabinWindow",
		Vector3.new(0.12, 2.6, 2.1),
		CFrame.new(15.56, 6.7, 18.8),
		Color3.fromRGB(225, 153, 82),
		Enum.Material.Neon
	)
end

-- A box room with a door gap on the -Z wall.
local function room(parent: Instance, name: string, cx: number, cz: number, w: number, d: number, h: number)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	local t = 1
	block(f, "Floor", Vector3.new(w, 0.6, d), CFrame.new(cx, 0.3, cz), DARK_WOOD, Enum.Material.WoodPlanks)
	block(
		f,
		"Roof",
		Vector3.new(w + 2, 0.8, d + 2),
		CFrame.new(cx, h + 0.4, cz),
		if name == "Shed" then PINE_TINTS[1] else DARK_WOOD,
		Enum.Material.WoodPlanks
	)
	block(f, "WallN", Vector3.new(w, h, t), CFrame.new(cx, h / 2, cz + d / 2), WOOD, Enum.Material.Wood)
	block(f, "WallE", Vector3.new(t, h, d), CFrame.new(cx + w / 2, h / 2, cz), WOOD, Enum.Material.Wood)
	block(f, "WallW", Vector3.new(t, h, d), CFrame.new(cx - w / 2, h / 2, cz), WOOD, Enum.Material.Wood)
	local door = 6
	local side = (w - door) / 2
	block(
		f,
		"WallS1",
		Vector3.new(side, h, t),
		CFrame.new(cx - door / 2 - side / 2, h / 2, cz - d / 2),
		WOOD,
		Enum.Material.Wood
	)
	block(
		f,
		"WallS2",
		Vector3.new(side, h, t),
		CFrame.new(cx + door / 2 + side / 2, h / 2, cz - d / 2),
		WOOD,
		Enum.Material.Wood
	)
	block(
		f,
		"Lintel",
		Vector3.new(door, h - 8, t),
		CFrame.new(cx, 8 + (h - 8) / 2, cz - d / 2),
		WOOD,
		Enum.Material.Wood
	)
	return f
end

local LINEN = Color3.fromRGB(173, 156, 124)
local MOSS_CLOTH = Color3.fromRGB(108, 121, 91)
local CLAY = Color3.fromRGB(155, 109, 72)
local IRON = Color3.fromRGB(81, 83, 77)
local PINE_WOOD = Color3.fromRGB(126, 99, 65)

local function furnishing(
	parent: Instance,
	name: string,
	size: Vector3,
	at: Vector3,
	color: Color3,
	mat: Enum.Material,
	solid: boolean?
): Part
	return prop(parent, name, size, CFrame.new(at), color, mat, nil, solid)
end

local function plank(parent: Instance, name: string, x: number, y: number, z: number, w: number, h: number, d: number)
	furnishing(parent, name, Vector3.new(w, h, d), Vector3.new(x, y, z), PINE_WOOD, Enum.Material.Wood, true)
end

local function trestle(parent: Instance, name: string, x: number, z: number, width: number, depth: number)
	plank(parent, name .. "Top", x, 3.05, z, width, 0.3, depth)
	for _, dx in { -1, 1 } do
		plank(parent, name .. "Trestle", x + dx * (width / 2 - 0.46), 1.75, z, 0.38, 2.3, depth * 0.72)
	end
end

local function tin(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	z: number,
	radius: number,
	height: number,
	color: Color3
)
	prop(
		parent,
		name,
		Vector3.new(height, radius * 2, radius * 2),
		CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.pi / 2),
		color,
		Enum.Material.Metal,
		Enum.PartType.Cylinder
	)
end

local function cabinInterior(cabin: Folder)
	local f = Instance.new("Folder")
	f.Name = "Interior Details"
	f.Parent = cabin
	-- Lay the runner short of both the exterior threshold and the cross aisle.
	furnishing(
		f,
		"EntryRunner",
		Vector3.new(3.8, 0.055, 5.1),
		Vector3.new(0, 0.635, 3.65),
		MOSS_CLOTH,
		Enum.Material.Fabric
	)
	for _, z in { 1.45, 5.84 } do
		furnishing(
			f,
			"WovenStripe",
			Vector3.new(3.5, 0.02, 0.13),
			Vector3.new(0, 0.665, z),
			LINEN,
			Enum.Material.Fabric
		)
	end
	plank(f, "BunkFrame", -10.7, 1.11, 16.5, 4.75, 1.02, 6.05)
	plank(f, "BunkHeadboard", -10.7, 1.9, 19.5, 4.9, 2.6, 0.35)
	furnishing(f, "Mattress", Vector3.new(4.5, 0.52, 5.75), Vector3.new(-10.7, 1.88, 16.4), LINEN, Enum.Material.Fabric)
	furnishing(
		f,
		"FoldedQuilt",
		Vector3.new(4.52, 0.16, 3.72),
		Vector3.new(-10.7, 2.21, 15.63),
		MOSS_CLOTH,
		Enum.Material.Fabric
	)
	furnishing(
		f,
		"QuiltBand",
		Vector3.new(4.53, 0.03, 0.26),
		Vector3.new(-10.7, 2.3, 15.1),
		LINEN,
		Enum.Material.Fabric
	)
	for _, x in { -11.72, -9.68 } do
		furnishing(f, "Pillow", Vector3.new(1.5, 0.29, 0.96), Vector3.new(x, 2.285, 18.65), LINEN, Enum.Material.Fabric)
	end
	plank(f, "WardrobeBody", -13.3, 3.38, 9.7, 1.8, 5.56, 3.05)
	plank(f, "WardrobeTop", -13.3, 6.22, 9.7, 1.94, 0.16, 3.17)
	for _, z in { 9.29, 10.11 } do
		furnishing(
			f,
			"WardrobePull",
			Vector3.new(0.16, 0.42, 0.15),
			Vector3.new(-12.32, 3.45, z),
			IRON,
			Enum.Material.Metal
		)
	end

	-- Dining runs along the west wall rather than jutting into the entry aisle.
	trestle(f, "CabinTable", -12.65, 6.55, 3.05, 3.05)
	for _, z in { 4.05, 9.05 } do
		plank(f, "ChairSeat", -11.35, 1.74, z, 1.63, 0.34, 1.48)
		for _, x in { -11.93, -10.77 } do
			plank(f, "ChairSide", x, 1.085, z, 0.22, 0.97, 1.14)
		end
		local rear = if z < 6.55 then -0.62 else 0.62
		plank(f, "ChairBack", -11.35, 2.46, z + rear, 1.54, 1.42, 0.18)
	end
	furnishing(
		f,
		"TableCloth",
		Vector3.new(0.84, 0.05, 1.65),
		Vector3.new(-13.29, 3.225, 6.67),
		MOSS_CLOTH,
		Enum.Material.Fabric
	)
	tin(f, "EnamelCup", -13.29, 3.4, 6.92, 0.21, 0.3, LINEN)

	-- A short, floor-supported slat screen backs the bunk nook. The open end faces
	-- the cross aisle, so the bed is still approachable without a narrow doorway.
	for _, x in { -14.27, -10.46 } do
		plank(f, "BunkScreenPost", x, 2.48, 12.63, 0.3, 3.76, 0.32)
	end
	for _, y in { 1.2, 4.19 } do
		plank(f, "BunkScreenRail", -12.365, y, 12.63, 3.55, 0.17, 0.2)
	end
	for _, x in { -13.79, -13.08, -12.37, -11.66, -10.95 } do
		plank(f, "BunkScreenSlat", x, 2.695, 12.63, 0.43, 2.83, 0.15)
	end
	furnishing(
		f,
		"TrailSketchFrame",
		Vector3.new(0.16, 1.65, 2.15),
		Vector3.new(-14.39, 5.7, 12.3),
		DARK_WOOD,
		Enum.Material.Wood
	)
	furnishing(
		f,
		"TrailSketchPaper",
		Vector3.new(0.03, 1.31, 1.78),
		Vector3.new(-14.3, 5.7, 12.3),
		LINEN,
		Enum.Material.Fabric
	)
	furnishing(
		f,
		"TrailSketchLine",
		Vector3.new(0.028, 0.075, 0.85),
		Vector3.new(-14.27, 5.77, 12.3),
		MOSS_CLOTH,
		Enum.Material.Fabric
	)

	-- Pantry racks run along the east wall, behind the cabinet's search face.
	trestle(f, "PantryCounter", 13.35, 2.05, 2.25, 3.9)
	tin(f, "WaterPail", 13.67, 3.65, 0.88, 0.45, 0.9, IRON)
	furnishing(
		f,
		"CuttingBoard",
		Vector3.new(0.84, 0.09, 1.10),
		Vector3.new(12.89, 3.245, 2.62),
		LINEN,
		Enum.Material.Wood
	)
	for _, z in { 9.1, 16.3 } do
		plank(f, "PantryRackEnd", 13.6, 3.27, z, 1.52, 5.34, 0.28)
	end
	for _, y in { 1.02, 2.75, 4.55, 5.87 } do
		plank(f, "PantryRackShelf", 13.6, y, 12.7, 1.5, 0.22, 7.3)
	end
	for i, z in { 10.2, 11, 12.16, 14.2, 15.15 } do
		tin(f, "PantryTin", 13.5, 3.175, z, 0.23, 0.63, if i % 2 == 0 then CLAY else IRON)
	end
	furnishing(f, "FlourBox", Vector3.new(0.91, 1.04, 1.28), Vector3.new(13.55, 1.65, 14.95), CLAY, Enum.Material.Wood)
	furnishing(
		f,
		"WrappedPantryStock",
		Vector3.new(1.05, 0.71, 1.1),
		Vector3.new(13.57, 5.015, 11.6),
		LINEN,
		Enum.Material.Fabric
	)

	-- The existing cellar hatch is flush enough to cross. Its hardware is decorative.
	furnishing(
		f,
		"CellarHatch",
		Vector3.new(4, 0.3, 4),
		Vector3.new(8, 0.75, 16),
		DARK_WOOD,
		Enum.Material.WoodPlanks,
		true
	)
	for _, x in { 6.66, 9.34 } do
		furnishing(
			f,
			"HatchStrap",
			Vector3.new(0.23, 0.055, 3.73),
			Vector3.new(x, 0.9275, 16),
			IRON,
			Enum.Material.Metal
		)
	end
	furnishing(f, "HatchPull", Vector3.new(0.83, 0.11, 0.16), Vector3.new(8, 0.955, 14.43), IRON, Enum.Material.Metal)
end

local function shedInterior(shed: Folder)
	local f = Instance.new("Folder")
	f.Name = "Interior Details"
	f.Parent = shed
	-- The original raised toolbox keeps its support and inward-facing search.
	-- Run the top to the east wall and mount the peg strip alongside it.
	trestle(f, "ShedWorkbench", -23.95, -20.4, 4.9, 2.05)
	plank(f, "ShedBenchBackboard", -21.62, 4.16, -20.4, 0.24, 1.9, 2.05)
	plank(f, "ShedBenchShelf", -21.99, 4.22, -20.42, 0.5, 0.18, 1.84)
	tin(f, "FastenerTin", -22.0, 4.5, -20.63, 0.2, 0.38, IRON)
	furnishing(
		f,
		"BenchPartsTray",
		Vector3.new(0.66, 0.19, 0.75),
		Vector3.new(-25.58, 3.295, -20.67),
		IRON,
		Enum.Material.Metal
	)
	plank(f, "ShedStoolSeat", -32.8, 1.9, -26.1, 1.51, 0.27, 1.41)
	for _, x in { -33.34, -32.26 } do
		plank(f, "ShedStoolSide", x, 1.183, -26.1, 0.21, 1.166, 1.06)
	end
	plank(f, "ToolPegRail", -21.58, 4.82, -24.35, 0.15, 0.52, 3.53)
	for _, z in { -23.12, -24.35, -25.58 } do
		furnishing(
			f,
			"ToolHook",
			Vector3.new(0.28, 0.16, 0.16),
			Vector3.new(-21.77, 4.83, z),
			IRON,
			Enum.Material.Metal
		)
		furnishing(
			f,
			"HangingHandle",
			Vector3.new(0.2, 1.05, 0.22),
			Vector3.new(-21.86, 4.23, z),
			PINE_WOOD,
			Enum.Material.Wood
		)
	end
	furnishing(
		f,
		"ToolRackCloth",
		Vector3.new(0.19, 0.81, 0.65),
		Vector3.new(-21.77, 4.3, -26.33),
		MOSS_CLOTH,
		Enum.Material.Fabric
	)
	furnishing(
		f,
		"BootTray",
		Vector3.new(1.85, 0.085, 2.12),
		Vector3.new(-31.25, 0.645, -28.1),
		IRON,
		Enum.Material.Metal
	)
end

-- OT-117 Forest Cabin pass. Existing trail and vegetation generation run first,
-- so shelter siting cannot quietly change old landmarks or dense forest layout.
local function shelters(world: Folder, markers: Folder)
	local group = Instance.new("Folder")
	group.Name = "Open Area Shelters"
	group.Parent = world

	local function site(name: string): Folder
		local f = Instance.new("Folder")
		f.Name = name
		f.Parent = group
		return f
	end

	local function piece(
		parent: Folder,
		origin: CFrame,
		name: string,
		size: Vector3,
		at: CFrame,
		color: Color3,
		material: Enum.Material,
		solid: boolean?
	): Part
		return prop(parent, name, size, origin * at, color, material, nil, solid)
	end

	local function post(f: Folder, origin: CFrame, x: number, z: number, bottom: number, top: number, width: number)
		piece(
			f,
			origin,
			"Roof Post",
			Vector3.new(width, top - bottom, width),
			CFrame.new(x, (top + bottom) / 2, z),
			WOOD,
			Enum.Material.WoodPlanks,
			true
		)
	end

	local function brace(f: Folder, origin: CFrame, a: Vector3, b: Vector3)
		piece(
			f,
			origin,
			"Timber Brace",
			Vector3.new(0.26, 0.26, (b - a).Magnitude),
			CFrame.lookAt((a + b) / 2, b),
			DARK_WOOD,
			Enum.Material.WoodPlanks
		)
	end

	local function floor(f: Folder, origin: CFrame, width: number, depth: number, top: number)
		piece(
			f,
			origin,
			"Shelter Floor",
			Vector3.new(width, top, depth),
			CFrame.new(0, top / 2, 0),
			WOOD,
			Enum.Material.WoodPlanks,
			true
		)
	end

	local function move(oldX: number, oldZ: number, newX: number, newY: number, newZ: number)
		-- Move a single authored slot, retaining its tag, original table, size and identity.
		for _, spot in markers:GetChildren() do
			if spot:IsA("BasePart") and spot:HasTag("EX_LootSpawn") then
				local at = spot.CFrame.Position
				if math.abs(at.X - oldX) < 0.02 and math.abs(at.Z - oldZ) < 0.02 then
					spot.CFrame = CFrame.new(newX, newY, newZ)
					return
				end
			end
		end
		error(`Missing original shelter loot spot at {oldX}, {oldZ}`)
	end

	-- Canvas lean-to at the clearing edge, leaving the tent flap and fire circle alone.
	local camp = site("Camp Canvas Lean-to")
	local campAt = CFrame.new(42, 0, -33)
	local canvas = Color3.fromRGB(116, 124, 89)
	floor(camp, campAt, 9.65, 7.1, 0.24)
	for _, x in { -4.52, 4.52 } do
		post(camp, campAt, x, -3.08, 0.24, 7.76, 0.39)
		post(camp, campAt, x, 3.08, 0.24, 6.90, 0.39)
		brace(camp, campAt, Vector3.new(x, 6.1, -3.08), Vector3.new(x, 7.56, -1.35))
	end
	local tarpAt = CFrame.new(0, 7.41, 0) * CFrame.Angles(math.rad(8), 0, 0)
	piece(
		camp,
		campAt,
		"Shelter Roof Canvas",
		Vector3.new(10.8, 0.22, 8.25),
		tarpAt,
		canvas,
		Enum.Material.Fabric,
		true
	)
	for _, x in { -4.73, -1.57, 1.57, 4.73 } do
		piece(
			camp,
			campAt,
			"Canvas Seam",
			Vector3.new(0.12, 0.055, 8.15),
			tarpAt * CFrame.new(x, 0.128, 0),
			Color3.fromRGB(155, 149, 108),
			Enum.Material.Fabric
		)
	end
	piece(
		camp,
		campAt,
		"Canvas Windbreak",
		Vector3.new(9.24, 3.6, 0.17),
		CFrame.new(0, 2.23, 3.18),
		canvas,
		Enum.Material.Fabric
	)
	piece(
		camp,
		campAt,
		"Canvas Rear Rail",
		Vector3.new(9.18, 0.26, 0.25),
		CFrame.new(0, 4.04, 3.13),
		DARK_WOOD,
		Enum.Material.WoodPlanks
	)
	move(26, -34, 40.05, 1.51, -31.8)
	move(32, -31, 43.95, 1.51, -31.8)

	-- A low hunter's blind, with a real slit and a wide, unobstructed entrance.
	local blind = site("Western Hunter Blind")
	local blindAt = CFrame.new(-140, 0, 20)
	floor(blind, blindAt, 7.7, 7.36, 0.28)
	for _, x in { -3.56, 3.56 } do
		for _, z in { -3.31, 3.31 } do
			post(blind, blindAt, x, z, 0.28, if z < 0 then 6.82 else 6.67, 0.4)
		end
		piece(
			blind,
			blindAt,
			"Blind Half Wall",
			Vector3.new(0.29, 3.15, 5.88),
			CFrame.new(x, 1.855, 0.5),
			Color3.fromRGB(89, 86, 67),
			Enum.Material.WoodPlanks,
			true
		)
		piece(
			blind,
			blindAt,
			"Blind Viewing Rail",
			Vector3.new(0.36, 0.17, 5.96),
			CFrame.new(x, 3.5, 0.5),
			DARK_WOOD,
			Enum.Material.WoodPlanks
		)
	end
	piece(
		blind,
		blindAt,
		"Blind Rear Boarding",
		Vector3.new(7.18, 3.25, 0.28),
		CFrame.new(0, 1.905, 3.30),
		WOOD,
		Enum.Material.WoodPlanks,
		true
	)
	piece(
		blind,
		blindAt,
		"Blind Top Screen",
		Vector3.new(7.18, 1.68, 0.28),
		CFrame.new(0, 5.84, 3.30),
		WOOD,
		Enum.Material.WoodPlanks
	)
	piece(
		blind,
		blindAt,
		"Shelter Roof Blind",
		Vector3.new(8.29, 0.36, 8.0),
		CFrame.new(0, 6.83, 0) * CFrame.Angles(math.rad(2), 0, 0),
		BARK,
		Enum.Material.WoodPlanks,
		true
	)
	move(-140, 20, -140, 1.51, 21.2)

	-- Ground-level ranger overlook with a shallow step and a visible ridge.
	local ranger = site("Northern Ranger Lookout")
	local rangerAt = CFrame.new(67, 0, 88)
	floor(ranger, rangerAt, 8.1, 7.84, 0.47)
	piece(
		ranger,
		rangerAt,
		"Lookout Step",
		Vector3.new(3.8, 0.25, 0.65),
		CFrame.new(0, 0.125, -4.06),
		WOOD,
		Enum.Material.WoodPlanks,
		true
	)
	for _, x in { -3.84, 3.84 } do
		for _, z in { -3.58, 3.58 } do
			post(ranger, rangerAt, x, z, 0.47, 7.49, 0.39)
		end
		piece(
			ranger,
			rangerAt,
			"Lookout Side Rail",
			Vector3.new(0.20, 0.29, 6.5),
			CFrame.new(x, 2.82, 0.56),
			WOOD,
			Enum.Material.WoodPlanks,
			true
		)
		brace(ranger, rangerAt, Vector3.new(x, 6.0, 3.58), Vector3.new(x, 7.51, 2.0))
	end
	for _, side in { -1, 1 } do
		piece(
			ranger,
			rangerAt,
			"Shelter Roof Lookout",
			Vector3.new(8.96, 0.30, 4.58),
			CFrame.new(0, 7.93, side * 2.13) * CFrame.Angles(side * math.rad(13), 0, 0),
			Color3.fromRGB(72, 91, 87),
			Enum.Material.Slate,
			true
		)
	end
	piece(
		ranger,
		rangerAt,
		"Lookout Ridge",
		Vector3.new(9.05, 0.20, 0.35),
		CFrame.new(0, 8.51, 0),
		BARK,
		Enum.Material.WoodPlanks
	)
	piece(
		ranger,
		rangerAt,
		"Ranger Square",
		Vector3.new(0.70, 0.58, 0.07),
		CFrame.new(3.84, 5.51, -3.80),
		Color3.fromRGB(173, 113, 68),
		Enum.Material.Fabric
	)
	move(70, 80, 67, 1.55, 89.4)

	-- Small open-faced woodshed beside, not on, the old south patrol waypoint.
	local shed = site("South Trail Woodshed")
	local shedAt = CFrame.new(52, 0, -100)
	floor(shed, shedAt, 8.1, 8.08, 0.29)
	for _, x in { -3.79, 3.79 } do
		for _, z in { -3.65, 3.65 } do
			post(shed, shedAt, x, z, 0.29, if z < 0 then 7.25 else 6.54, 0.48)
		end
		piece(
			shed,
			shedAt,
			"Woodshed Side Boards",
			Vector3.new(0.29, 4.8, 4.98),
			CFrame.new(x, 2.69, 1.12),
			WOOD,
			Enum.Material.WoodPlanks,
			true
		)
	end
	piece(
		shed,
		shedAt,
		"Woodshed Rear Wall",
		Vector3.new(7.58, 5.6, 0.29),
		CFrame.new(0, 3.09, 3.70),
		BARK,
		Enum.Material.WoodPlanks,
		true
	)
	piece(
		shed,
		shedAt,
		"Shelter Roof Woodshed",
		Vector3.new(9.1, 0.34, 8.85),
		CFrame.new(0, 6.94, 0) * CFrame.Angles(math.rad(6), 0, 0),
		DARK_WOOD,
		Enum.Material.WoodPlanks,
		true
	)
	for i = 1, 3 do
		piece(
			shed,
			shedAt,
			"Cordwood End",
			Vector3.new(1.54, 0.44, 0.41),
			CFrame.new(-2.65, 0.52 + 0.39 * (i - 1), 2.35 - 0.22 * (i - 1)),
			if i % 2 == 0 then BARK else WOOD,
			Enum.Material.Wood
		)
	end
	move(60, -100, 52, 1.55, -98.6)
end

-- OT-272 mob marker spots { x, z }. Counts stay 6 Thornlings and 4 Glimmers.
local THORNLING_SPOTS = {
	{ -42, -28 }, -- the shed and workbench (unchanged)
	{ -45, 60 }, -- the west camp (unchanged)
	{ -90, 140 }, -- north of the bog, by the rare cache
	{ 55, -62 }, -- the Old Bridge road, by the woodpile cache
	{ -170, -8 }, -- the Charcoal Kilns trail
	{ -40, -168 }, -- the Sawmill Ruin
}
local GLIMMER_SPOTS = {
	{ 35, 25 }, -- the cabin clearing (unchanged)
	{ 5, 172 }, -- the Standing Stones
	{ 0, -55 }, -- the south path into the clearing (unchanged)
	{ 120, 80 }, -- the Logging Truck approach
}

local function build(parent: Instance, origin: Vector3, _ctx: any, joinOrigin: Vector3?)
	local regions: Instance = parent
	if parent.Name ~= "Regions" then
		local found = parent:FindFirstChild("Regions")
		if found then
			regions = found
		else
			local folder = Instance.new("Folder")
			folder.Name = "Regions"
			folder.Parent = parent
			regions = folder
		end
	end
	local root = Instance.new("Folder")
	root.Name = "forest_cabin"
	root.Parent = regions
	local sx, sz = 420, 420
	local world = Instance.new("Folder")
	world.Name = "World"
	world.Parent = root
	local markers = Instance.new("Folder")
	markers.Name = "Markers"
	markers.Parent = root

	-- Ground and boundary
	block(world, "Ground", Vector3.new(sx, 4, sz), CFrame.new(0, -2, 0), GROUND, Enum.Material.Grass)
	-- OT-334: once joined, the west wall would sit exactly inside Slasher Town's east
	-- wall on the shared edge, so the joined build leaves it out and Slasher Town's east
	-- wall, opened at the road, is the only wall there. Built on its own (no joinOrigin),
	-- the region keeps all four walls.
	local walls = { { 0, sz / 2, sx, 2 }, { 0, -sz / 2, sx, 2 }, { sx / 2, 0, 2, sz } }
	if joinOrigin == nil then
		table.insert(walls, { -sx / 2, 0, 2, sz })
	end
	for _, w in walls do
		local wall =
			block(world, "Boundary", Vector3.new(w[3], 40, w[4]), CFrame.new(w[1], 20, w[2]), PINE, Enum.Material.Grass)
		wall.Transparency = 0.4
	end

	-- Logging road on the east side
	block(
		world,
		"Road",
		Vector3.new(22, 0.3, sz - 10),
		CFrame.new(107, 0.15, 0),
		Color3.fromRGB(80, 70, 58),
		Enum.Material.Ground
	)

	-- Cabin, shed and a campsite in the clearing
	local cabin = room(world, "Cabin", 0, 10, 30, 22, 12)
	local shed = room(world, "Shed", -28, -24, 14, 12, 10)
	cabinInterior(cabin)
	shedInterior(shed)
	local fire = block(
		world,
		"Campfire",
		Vector3.new(3, 1, 3),
		CFrame.new(24, 0.5, -30),
		Color3.fromRGB(255, 120, 40),
		Enum.Material.Neon
	)
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 140, 60)
	glow.Range = 18
	glow.Brightness = 2
	glow.Parent = fire
	block(
		world,
		"Tent",
		Vector3.new(8, 5, 8),
		CFrame.new(32, 2.5, -38),
		Color3.fromRGB(70, 90, 60),
		Enum.Material.Fabric
	)

	-- Bog in the north-west (hazard)
	block(
		world,
		"BogWater",
		Vector3.new(40, 0.4, 30),
		CFrame.new(-100, 0.1, 100),
		Color3.fromRGB(40, 50, 30),
		Enum.Material.Mud
	)
	marker(markers, "EX_Hazard", CFrame.new(-100, 2, 100), Vector3.new(40, 4, 30), { Damage = 6, HazardName = "Bog" })

	-- Player spawns: south-west edge of the forest
	marker(markers, "EX_RaidSpawn", CFrame.new(-120, 3, -130), Vector3.new(4, 1, 4))
	marker(markers, "EX_RaidSpawn", CFrame.new(-105, 3, -135), Vector3.new(4, 1, 4))

	-- OT-209: rift points (docs/rift_points.md section 10), each both a drop and an exit. A
	-- 16 x 10 x 16 zone (invisible, no collision) over a thin opaque floor mark, so only the
	-- zones count as transparent parts. Placed before the forest pass so trees keep clear.
	local riftSpots: { { id: string, name: string, x: number, z: number } } = {
		{ id = "forest_cabin_southwest_trail", name = "Southwest Trail", x = -120, z = -130 },
		{ id = "forest_cabin_northwest_clearing", name = "North-West Clearing", x = -132, z = 100 },
	}
	for _, r in riftSpots do
		marker(
			markers,
			"EX_RiftPoint",
			CFrame.new(r.x, 5, r.z),
			Vector3.new(16, 10, 16),
			{ RiftId = r.id, RiftName = r.name }
		)
		local mark = Instance.new("Part")
		mark.Name = "Rift Floor Mark"
		mark.Anchored, mark.CanCollide, mark.CanQuery, mark.CanTouch, mark.CastShadow = true, false, false, false, false
		mark.Material = Enum.Material.SmoothPlastic
		mark.Color = Color3.fromRGB(150, 235, 225)
		mark.Size = Vector3.new(10, 0.1, 10)
		mark.CFrame = CFrame.new(r.x, 0.05, r.z)
		mark.Parent = world
	end

	-- Mob markers: Thornlings wait at the tree line and around the shed; Glimmers drift through
	-- the open clearing and cabin yard. All are well away from the south-west raid spawns.
	-- OT-272 spreads them over the 420 x 420 map: the shed and cabin yard keep a Thornling
	-- and a Glimmer, the bog cache, the Old Bridge road and the three outer-ring landmarks get
	-- one each, and the Glimmers pressure the Logging Truck and the east woods.
	for _, p in THORNLING_SPOTS do
		marker(markers, "EX_MobSpawn", CFrame.new(p[1], 2, p[2]), Vector3.new(2, 1, 2), {
			Mob = "thornling",
			Radius = 20,
		})
	end
	for _, p in GLIMMER_SPOTS do
		marker(markers, "EX_MobSpawn", CFrame.new(p[1], 2, p[2]), Vector3.new(2, 1, 2), {
			Mob = "glimmer",
			Radius = 30,
		})
	end

	-- Loot
	-- { x, z, table, y? }: y defaults to 1.5; pickups land 0.6 above it (and extra rolls 1.6
	-- studs apart along world X), so no marker may sit inside the table, shelf or tent.
	local loot: { { any } } = {
		{ -7.4, 7, "common_room", 3.3 }, -- on the trestle table
		{ -12, 1.5, "common_room" },
		{ 12.75, 6, "storage" }, -- pantry cabinet
		{ 8, 19.15, "cabin_cellar" }, -- safe beside the existing hatch,
		{ -24.1, -20.4, "storage", 3.34 }, -- toolbox on the workbench,
		{ -32, -20, "storage" },
		{ 26, -34, "common_room" },
		{ 32, -31, "valuables" }, -- at the tent flap (the tent is solid)
		{ -60, 40, "common_room" },
		{ 70, 80, "common_room" },
		{ -100, 110, "rare_cache" },
		{ 60, -100, "common_room" },
		{ -140, 20, "valuables" },
	}
	for _, l in loot do
		marker(markers, "EX_LootSpawn", CFrame.new(l[1], l[4] or 1.5, l[2]), Vector3.new(2, 1, 2), { LootTable = l[3] })
	end

	-- Extraction points: the road's north end, and the far east bridge (shorter wait)
	block(
		world,
		"Truck",
		Vector3.new(8, 6, 14),
		CFrame.new(107, 3, 140),
		Color3.fromRGB(60, 40, 35),
		Enum.Material.Metal
	)
	marker(markers, "EX_Extract", CFrame.new(107, 3, 125), Vector3.new(18, 6, 12), { ExtractName = "Logging Truck" })
	block(world, "Bridge", Vector3.new(10, 1, 30), CFrame.new(150, 1, -120), WOOD, Enum.Material.WoodPlanks)
	marker(
		markers,
		"EX_Extract",
		CFrame.new(150, 3, -120),
		Vector3.new(10, 6, 20),
		{ ExtractName = "Old Bridge", ExtractSeconds = 12 }
	)

	-- Killer spawn deep in the woods (territory covers the map), and patrol points. OT-272 moves
	-- two of her eight points into the outer ring (the Standing Stones and the east woods); the
	-- rest stay. Every point is still inside her 200-stud territory.
	marker(
		markers,
		"EX_KillerSpawn",
		CFrame.new(60, 3, 60),
		Vector3.new(4, 1, 4),
		{ Killer = "thornmother", TerritoryRadius = 200 } -- OT-227: the region boss (D116)
	)
	for _, p in
		{ { 0, -10 }, { -30, -40 }, { 30, -30 }, { -60, 40 }, { 70, 80 }, { 168, 20 }, { 0, 165 }, { 60, -100 } }
	do
		marker(markers, "EX_PatrolPoint", CFrame.new(p[1], 2, p[2]), Vector3.new(2, 1, 2))
	end

	-- The Bride starts on the logging road, west of the Old Bridge approach.
	-- Her patrol points sit beyond the Slasher's existing radius, so the
	-- shared point list does not change which waypoints either killer uses.
	marker(
		markers,
		"EX_KillerSpawn",
		CFrame.new(103, 3, -107),
		Vector3.new(4, 1, 4),
		{ Killer = "phantom_bride", TerritoryRadius = 43 }
	)
	for _, p in { { 99, -137 }, { 105, -140 }, { 98, -143 }, { 106, -146 }, { 102, -149 } } do
		marker(markers, "EX_PatrolPoint", CFrame.new(p[1], 2, p[2]), Vector3.new(2, 1, 2))
	end
	buildForest(world, markers, sx / 2, sz / 2)
	shelters(world, markers)

	-- OT-140 capture markers (server only): Attachments on the ground part, placed last so the
	-- forest pass above is unchanged and no part is added. The campsite and the logging road, and
	-- the quest item on the logging road by the cabin turn-off.
	local ground = world:FindFirstChild("Ground") :: any
	local function questMarker(tag: string, x: number, y: number, z: number, attrs: { [string]: any }?)
		local a = Instance.new("Attachment")
		a.Name = tag
		a.Position = ground.CFrame:PointToObjectSpace(Vector3.new(x, y, z))
		a:AddTag(tag)
		if attrs then
			for k, v in attrs do
				a:SetAttribute(k, v)
			end
		end
		a.Parent = ground
	end
	questMarker("EX_QuestZone", 12, 1, -30, { ZoneId = "campsite", Radius = 10 })
	questMarker("EX_QuestZone", 107, 1, -60, { ZoneId = "logging_road", Radius = 10 })
	questMarker("EX_QuestItem", 100, 1.5, 10)

	-- Everything above is placed at the region's local (0, 0, 0), exactly as in the
	-- forest_cabin place, so its internal layout is unchanged. Move it to `origin`:
	-- part positions shift, while rotations, sizes and Ground attachments follow.
	if origin ~= Vector3.new(0, 0, 0) then
		for _, inst in root:GetDescendants() do
			if inst:IsA("BasePart") then
				local part = inst :: BasePart
				part.CFrame = part.CFrame + origin
			end
		end
	end
end

return build
