--!strict
-- Toon Brigade rim, from the right-hand approved island concept. Pure
-- island-local geometry: no Roblox objects, asset IDs, lights or emitters.
type Piece = {
	name: string,
	at: { number },
	size: { number },
	color: { number },
	shape: string?,
	material: string?,
	angles: { number }?,
}

type Assembly = {
	name: string,
	zone: string,
	at: { number },
	foot: { number }?,
	parts: { Piece },
}

local SOIL = { 125, 77, 47 }
local SOIL_DARK = { 92, 52, 42 }
local GRASS = { 110, 183, 56 }
local LIME = { 126, 199, 57 }
local VINE = { 76, 156, 59 }
local CREAM = { 253, 231, 181 }
local WHITE = { 255, 246, 220 }
local RED = { 227, 66, 82 }
local ROSE = { 211, 106, 170 }
local PINK = { 238, 142, 191 }
local LAVENDER = { 154, 115, 218 }
local PLUM = { 107, 76, 176 }
local GOLD = { 250, 188, 77 }
local BLUE = { 77, 189, 232 }
local AQUA = { 65, 203, 165 }

local function part(
	name: string,
	x: number,
	y: number,
	z: number,
	w: number,
	h: number,
	d: number,
	color: { number },
	shape: string?,
	material: string?,
	angles: { number }?
): Piece
	return {
		name = name,
		at = { x, y, z },
		size = { w, h, d },
		color = color,
		shape = shape,
		material = material,
		angles = angles,
	}
end

local function mushroom(id: string, x: number, z: number, k: number): Assembly
	local p = {
		part("Stem", 0, 2.25 * k, 0, 4.5 * k, 1.75 * k, 1.75 * k, CREAM, "Cylinder", "Wood", { 0, 0, 90 }),
		part("CapCollar", 0, 4.12 * k, 0, 3.45 * k, 0.7 * k, 3.45 * k, { 244, 172, 140 }, "Ball", "Fabric"),
		part("Cap", 0, 4.9 * k, 0, 6.3 * k, 2.65 * k, 5.9 * k, RED, "Ball", "Fabric"),
	}
	for i, mark in
		{
			{ 1.65, 5.81, -0.9, 0.86 },
			{ -0.64, 6.17, -0.58, 0.7 },
			{ 1.09, 5.69, -2.14, 0.66 },
			{ -1.7, 5.55, -1.89, 0.63 },
		}
	do
		table.insert(
			p,
			part(
				"Spot" .. i,
				mark[1] * k,
				mark[2] * k,
				mark[3] * k,
				mark[4] * k,
				0.36 * k,
				mark[4] * k,
				WHITE,
				"Ball",
				"Fabric"
			)
		)
	end
	return { name = id, zone = "Rim", at = { x, 0, z }, foot = { 0.73 * k, 0.73 * k }, parts = p }
end

local function flower(id: string, x: number, z: number, color: { number }, k: number): Assembly
	return {
		name = id,
		zone = "Rim",
		at = { x, 0, z },
		foot = { 0.22, 0.22 },
		parts = {
			part("Stem", 0, 1.18 * k, 0, 0.35, 2.36 * k, 0.39, VINE, nil, "Fabric"),
			part("Leaf", -0.42, 0.85 * k, 0, 1.14, 0.35, 0.63, LIME, "Ball", "Fabric", { 0, 0, -27 }),
			part("PetalA", 0, 2.9 * k, 0, 0.98 * k, 1.02 * k, 0.58, color, "Ball", "Fabric"),
			part("PetalB", -0.67 * k, 2.46 * k, 0, 0.98 * k, 0.96 * k, 0.64, color, "Ball", "Fabric"),
			part("PetalC", 0.67 * k, 2.46 * k, 0, 0.98 * k, 0.96 * k, 0.64, color, "Ball", "Fabric"),
			part("Center", 0, 2.47 * k, -0.29, 0.8 * k, 0.74 * k, 0.66, GOLD, "Ball", "Fabric"),
		},
	}
end

local function seam(id: string, x: number, y: number, z: number, yaw: number, offset: number): Assembly
	return {
		name = id,
		zone = "Underside",
		at = { x, y, z },
		parts = {
			part("UpperStratum", 0, 0, 0, 6.1, 4.2, 5.4, SOIL, nil, "Ground", { 0, yaw, 0 }),
			part("LowerStratum", offset * 0.74, -3.3, 0.1, 4.7, 3.6, 4.7, SOIL_DARK, nil, "Rock", { 0, yaw + 9, 0 }),
			part(
				"VineShoulder",
				offset * 2.1,
				-2.4,
				-1.55,
				0.56,
				4.8,
				0.59,
				VINE,
				nil,
				"Fabric",
				{ 8, 0, -8 * offset }
			),
			part("VineKnee", offset * 2.32, -5.7, -1.73, 0.45, 2.6, 0.48, LIME, nil, "Fabric", { 0, 0, 16 * offset }),
			part("VineTip", offset * 2.16, -8.03, -1.73, 0.36, 2.55, 0.39, VINE, nil, "Fabric", { 0, 0, -12 * offset }),
		},
	}
end

local function rimTile(id: string, x: number, z: number, yaw: number): Assembly
	return {
		name = id,
		zone = "Rim",
		at = { x, 0, z },
		foot = { 1.35, 0.96 },
		parts = {
			part("TurfBlock", 0, 0.24, 0, 2.75, 0.48, 1.97, GRASS, nil, "Grass", { 0, yaw, 0 }),
			part("GreenLip", 0.21, 0.57, 0.39, 1.3, 0.19, 0.78, LIME, nil, "Grass", { 0, yaw + 10, 0 }),
		},
	}
end

-- The fragment tips outward from the grass footing. Rotate both offsets and
-- shapes around the same joint so the tower, trim and roof stay connected.
local leaning = math.rad(-13)
local function castle(
	name: string,
	x: number,
	y: number,
	z: number,
	w: number,
	h: number,
	d: number,
	color: { number },
	shape: string?,
	yaw: number?
)
	return part(
		name,
		x,
		y * math.cos(leaning) - z * math.sin(leaning) + 0.64,
		y * math.sin(leaning) + z * math.cos(leaning),
		w,
		h,
		d,
		color,
		shape,
		"Brick",
		{ -13, yaw or 0, 0 }
	)
end
local fort = {
	part("GrassyFooting", 0, 0.24, 0, 8.15, 0.48, 4.1, GRASS, nil, "Grass"),
	castle("Plinth", 0, 0.45, 0, 8.2, 1, 4.2, SOIL_DARK),
	castle("CurtainLeft", -2.65, 3.05, 0.08, 2.9, 4.35, 2.35, LAVENDER),
	castle("CurtainRight", 2.7, 3.05, 0.08, 2.9, 4.35, 2.35, PLUM),
	castle("GateLintel", 0, 4.35, 0.05, 2.52, 1.8, 2.42, PINK),
	castle("GateRecess", 0, 2.05, -0.83, 2.47, 2.68, 0.37, { 82, 49, 106 }),
	castle("GoldWalk", 0, 5.33, 0.15, 8.4, 0.52, 2.54, GOLD),
	castle("Tower", 0.62, 7.23, 0.25, 3.42, 3.3, 2.78, ROSE),
	castle("TowerWindow", 0.62, 7.44, 1.65, 0.82, 1.26, 0.13, PLUM),
	castle("Cornice", 0.62, 8.96, 0.25, 4.58, 0.42, 3.86, LAVENDER),
}
for i, x in { -3.6, -2.35, 2.6, 3.8 } do
	table.insert(fort, castle("Merlon" .. i, x, 5.9, 0.89, 0.73, 0.74, 0.76, GOLD))
end
-- Four inward-sloping wedges form a faceted cap rather than a flat gable.
for i = 1, 4 do
	local yaw = (i - 1) * 90
	local a = math.rad(yaw)
	table.insert(
		fort,
		castle(
			"RoofWedge" .. i,
			0.62 - 1.04 * math.sin(a),
			10.43,
			0.25 - 1.04 * math.cos(a),
			2.57,
			2.55,
			2.3,
			RED,
			"Wedge",
			yaw
		)
	)
end
table.insert(fort, castle("RoofFinial", 0.62, 11.81, 0.25, 0.51, 0.59, 0.51, GOLD, "Ball"))

local function driftingBlock(i: number, x: number, y: number, z: number, hue: { number }): Assembly
	return {
		name = "RainbowBlock" .. i,
		zone = "Debris",
		at = { x, y, z },
		parts = {
			part("ToyBlock", 0, 0, 0, 2.3, 2.3, 2.3, hue, nil, "Wood", { 15 + 3 * i, 11 * i, -14 }),
		},
	}
end
local arc = {}
for i, hue in { ROSE, GOLD, LIME, AQUA, BLUE, LAVENDER, PINK } do
	local a = math.rad((i - 1) * 30)
	table.insert(
		arc,
		part(
			"ArcTile" .. i,
			2.7 * math.cos(a),
			2.7 * math.sin(a),
			0,
			1.55,
			0.88,
			0.95,
			hue,
			nil,
			"Wood",
			{ 0, 0, math.deg(a) + 90 }
		)
	)
end

local spec: { Assembly } = {
	mushroom("MushroomA", 43.7, -13.5, 1.18),
	mushroom("MushroomB", 12.5, -43.8, 0.91),
	flower("FlowerA", 40.8, -20.0, PINK, 1),
	flower("FlowerB", 46.6, -4.5, BLUE, 0.85),
	flower("FlowerC", -12.2, -44, LAVENDER, 1.02),
	rimTile("GrassEdgeA", 45.6, -7, 12),
	rimTile("GrassEdgeB", 8.3, -45.5, -16),
	rimTile("GrassEdgeC", -18.7, -42, 13),
	{ name = "CastleChunk", zone = "Rim", at = { -26, 0, -37 }, foot = { 3.8, 2.0 }, parts = fort },
	seam("BrokenClodA", 45.5, -5.5, -12.4, 17, 1),
	seam("BrokenClodB", 35.1, -15.1, -19.7, -23, 1),
	seam("BrokenClodC", 10.7, -7.3, -45, 19, -1),
	seam("BrokenClodD", -25, -11.4, -36.9, -14, -1),
	driftingBlock(1, 60.6, -4, -3, PINK),
	driftingBlock(2, 64.1, -10.7, -9.2, BLUE),
	driftingBlock(3, -10.8, 8.5, -60.4, LIME),
	driftingBlock(4, -37.3, -11.1, -52.6, GOLD),
	{ name = "RainbowArc", zone = "Debris", at = { -21, 11.2, -55 }, parts = arc },
	{
		name = "LoosePetalA",
		zone = "Debris",
		at = { 58.4, 3.9, -25.1 },
		parts = { part("Petal", 0, 0, 0, 2.4, 1.33, 0.73, ROSE, "Ball", "Fabric", { 16, 20, -24 }) },
	},
	{
		name = "LoosePetalB",
		zone = "Debris",
		at = { -48.6, 2.1, -32.6 },
		parts = { part("Petal", 0, 0, 0, 1.97, 1.2, 0.61, AQUA, "Ball", "Fabric", { -13, -22, 37 }) },
	},
}

return spec
