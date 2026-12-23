--!strict
-- Lantern Wake: the old cemetery's edge, pulled out of the ground with its
-- roots intact. All positions are island-local; no stage or bridge geometry.
type Vec = { number }
type Piece = {
	name: string,
	at: Vec,
	size: Vec,
	color: Vec,
	material: string,
	shape: string?,
	angles: Vec?,
	transparency: number?,
	fog: { rate: number, color: Vec }?,
}
type Assembly = { name: string, zone: string, at: Vec, foot: Vec?, parts: { Piece } }

local BARK = { 73, 59, 51 }
local OLD_WOOD = { 92, 78, 63 }
local HEARTWOOD = { 124, 102, 74 }
local PICKET = { 169, 173, 151 }
local PICKET_DARK = { 128, 139, 122 }
local GRANITE = { 115, 118, 109 }
local SLATE = { 89, 97, 94 }
local SOIL = { 78, 66, 57 }
local ROCK = { 102, 93, 89 }
local MOSS = { 101, 116, 75 }
local IRON = { 57, 62, 60 }
local OXIDE = { 93, 80, 69 }
local FOG = { 160, 179, 145 }

local function piece(name: string, at: Vec, size: Vec, color: Vec, mat: string, shape: string?, angles: Vec?): Piece
	return { name = name, at = at, size = size, color = color, material = mat, shape = shape, angles = angles }
end

-- Join endpoints, rather than estimating a position and angle per twig. These
-- use tapered-by-section square limbs to keep the jagged carved-bark outline.
local function limb(name: string, a: Vec, b: Vec, width: number, depth: number, color: Vec): Piece
	local x, y, z = b[1] - a[1], b[2] - a[2], b[3] - a[3]
	local len = math.sqrt(x * x + y * y + z * z)
	return piece(
		name,
		{ (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, (a[3] + b[3]) / 2 },
		{ width, len + 0.12, depth },
		color,
		"Wood",
		nil,
		{ math.deg(math.atan2(z, y)), 0, math.deg(math.asin(-x / len)) }
	)
end

local function tree(name: string, x: number, z: number, size: number, side: number): Assembly
	local function v(a: number, b: number, c: number): Vec
		return { a * side * size, b * size, c * size }
	end
	local heel, knee, fork, crown = v(0, 0.21, 0), v(-0.4, 2.9, 0.14), v(-0.83, 5.8, -0.12), v(-0.06, 8.4, 0.08)
	local left, right = v(-3.0, 6.3, 0.48), v(2.6, 6.9, -0.51)
	local highFork = if side > 0 then v(3.36, 8.38, -0.97) else v(3.1, 7.55, -1.68)
	return {
		name = name,
		zone = "Rim",
		at = { x, 0, z },
		foot = { 0.78 * size, 0.78 * size },
		parts = {
			piece(
				"RootFlare",
				v(0, 0.21, 0),
				{ 1.32 * size, 0.42 * size, 1.21 * size },
				BARK,
				"Wood",
				nil,
				{ 0, 19, 0 }
			),
			limb("Trunk", heel, knee, 0.94 * size, 0.81 * size, BARK),
			limb("SplitTrunk", knee, fork, 0.69 * size, 0.63 * size, BARK),
			limb("Crown", fork, crown, 0.48 * size, 0.42 * size, OLD_WOOD),
			limb("BrokenTip", crown, v(0.46, 9.8, 0.33), 0.24 * size, 0.22 * size, HEARTWOOD),
			limb("LeftBough", v(-0.58, 4.5, 0.03), left, 0.52 * size, 0.43 * size, BARK),
			limb("LeftFork", left, v(-3.61, 7.9, 0.62), 0.24 * size, 0.24 * size, OLD_WOOD),

			limb("RightBough", fork, right, 0.5 * size, 0.39 * size, BARK),
			limb("RightFork", right, highFork, 0.27 * size, 0.2 * size, OLD_WOOD),
			limb("CrownFork", v(-0.28, 7.67, 0), v(-1.68, 8.62, -0.87), 0.21 * size, 0.22 * size, BARK),
		},
	}
end

local function grave(
	name: string,
	x: number,
	z: number,
	width: number,
	height: number,
	tilt: number,
	color: Vec
): Assembly
	local angle = math.rad(tilt)
	local yaw = -52 + tilt * 0.6
	local facing = math.rad(yaw)
	local function pos(y: number): Vec
		local dx = -math.sin(angle) * y
		return { math.cos(facing) * dx, 0.22 + math.cos(angle) * y, -math.sin(facing) * dx }
	end
	-- Pitched to the viewer from the plaza, with a chamfered round crown
	-- and no small-font inscriptions that would alias on a phone.
	return {
		name = name,
		zone = "Rim",
		at = { x, 0, z },
		foot = { (width + 0.31) / 2, (width + 0.31) / 2 },
		parts = {
			piece("Socket", { 0, 0.11, 0 }, { 0.89, 0.22, width + 0.29 }, MOSS, "Rock", nil, { 0, yaw, 0 }),
			piece("SlantedStone", pos(height / 2), { 0.53, height, width }, color, "Slate", nil, { 0, yaw, tilt }),
			piece(
				"RoundedCrown",
				pos(height - 0.04),
				{ 0.52, width, width },
				color,
				"Slate",
				"Cylinder",
				{ 0, yaw, tilt }
			),
		},
	}
end

local function fence(name: string, x: number, z: number, broken: boolean): Assembly
	local third = if broken then 1.95 else 2.55
	local parts = {
		limb("TopRail", { -2.58, 1.59, 0 }, { third, if broken then 1.12 else 1.61, 0 }, 0.17, 0.18, PICKET_DARK),
	}
	if not broken then
		table.insert(parts, limb("BottomRail", { -2.58, 0.63, 0 }, { 2.55, 0.65, 0 }, 0.21, 0.19, PICKET_DARK))
	end
	for i, dx in { -2.36, -1.18, 0, 1.18, 2.36 } do
		local h = if broken and i >= 4 then 1.07 else 1.9 + (i % 3) * 0.13
		local sway = if broken and i >= 4 then 14 else (i % 3 - 1) * 3
		local tone = if i % 2 == 0 then PICKET_DARK else PICKET
		table.insert(
			parts,
			piece("Picket" .. i, { dx, h / 2, 0.13 }, { 0.37, h, 0.19 }, tone, "WoodPlanks", nil, { 0, 0, sway })
		)
		if h > 1.5 and i % 2 == 1 then
			table.insert(
				parts,
				piece("Point" .. i, { dx, h, 0.13 }, { 0.28, 0.28, 0.18 }, tone, "WoodPlanks", nil, { 0, 0, 45 })
			)
		end
	end
	return { name = name, zone = "Rim", at = { x, 0, z }, foot = { 2.55, 0.13 }, parts = parts }
end

local function cliff(name: string, x: number, y: number, z: number, hand: number, pipe: boolean): Assembly
	local soil = {
		piece("BrokenRockShelf", { 0, 0, 0 }, { 6.6, 4.3, 4.7 }, ROCK, "Rock", nil, { 4, -9 * hand, 8 * hand }),
		piece(
			"SoilSeam",
			{ -0.21 * hand, 0.18, 1.1 },
			{ 5.3, 1.49, 3.9 },
			SOIL,
			"Ground",
			"Wedge",
			{ 0, 16 * hand, -10 * hand }
		),
		piece(
			"FracturedClod",
			{ -0.63 * hand, -3.2, 0.21 },
			{ 4.94, 3.74, 3.44 },
			SOIL,
			"Ground",
			nil,
			{ 11, -24 * hand, -12 * hand }
		),

		limb("RootTrunk", { -1.52 * hand, -3.6, 1.42 }, { -2.17 * hand, -7.9, 2.12 }, 0.49, 0.48, BARK),
		limb("RootTwist", { -2.17 * hand, -7.9, 2.12 }, { -1.51 * hand, -10.1, 2.9 }, 0.24, 0.28, OLD_WOOD),
		limb("RootTip", { -1.51 * hand, -10.1, 2.9 }, { -1.78 * hand, -11.14, 2.74 }, 0.13, 0.13, BARK),
	}
	if pipe then
		table.insert(
			soil,
			piece(
				"IronPipe",
				{ 0.98 * hand, -4.7, 1.22 },
				{ 5.4, 0.85, 0.85 },
				IRON,
				"CorrodedMetal",
				"Cylinder",
				{ 0, 0, 72 * hand }
			)
		)
		table.insert(
			soil,
			piece(
				"PipeCollar",
				{ 0.33 * hand, -6.7, 1.22 },
				{ 0.24, 1.07, 1.07 },
				OXIDE,
				"CorrodedMetal",
				"Cylinder",
				{ 0, 0, 72 * hand }
			)
		)
		table.insert(
			soil,
			piece(
				"DarkPipeBore",
				{ 0.12 * hand, -7.32, 1.22 },
				{ 0.05, 0.6, 0.6 },
				{ 32, 34, 33 },
				"Metal",
				"Cylinder",
				{ 0, 0, 72 * hand }
			)
		)
	end
	return { name = name, zone = "Underside", at = { x, y, z }, parts = soil }
end

local fog = piece("OverhangWisp", { 0, 0.3, 3.14 }, { 6.6, 0.6, 5.3 }, FOG, "SmoothPlastic", "Wedge", { 0, 174, 0 })
fog.transparency = 0.83
fog.fog = { rate = 6, color = FOG }
local lowFog = piece(
	"FallingWisp",
	{ 0.52, -0.16, 5.08 },
	{ 4.55, 0.65, 2.75 },
	FOG,
	"SmoothPlastic",
	"Wedge",
	{ -19, 175, 0 }
)
lowFog.transparency = 0.89

local function debris(
	name: string,
	at: Vec,
	dims: Vec,
	color: Vec,
	material: string,
	shape: string?,
	angles: Vec
): Assembly
	return {
		name = name,
		zone = "Debris",
		at = at,
		parts = { piece("Fragment", { 0, 0, 0 }, dims, color, material, shape, angles) },
	}
end

local spec: { Assembly } = {
	tree("DeadTreeOld", -32.6, 33, 1.23, 1),
	tree("DeadTreeSplit", -0.8, 45.6, 1.03, -1),
	grave("GravestoneTall", -24, 39.6, 1.54, 2.28, -11, GRANITE),
	grave("GravestoneCanted", -19.3, 41.52, 1.22, 1.55, 16, SLATE),
	grave("GravestoneWeathered", -10.8, 44.52, 1.45, 1.91, -8, GRANITE),
	grave("GravestoneSmall", 3.8, 45.45, 1.05, 1.02, 18, GRANITE),
	fence("PicketFenceStanding", -15.6, 44.1, false),
	fence("PicketFenceBroken", -7.8, 46.0, true),
	{
		name = "StreetLamp",
		zone = "Rim",
		at = { 9.15, 0, 44.51 },
		foot = { 0.24, 0.27 },
		parts = {
			piece("Foot", { 0, 0.19, 0 }, { 0.37, 1.17, 1.17 }, GRANITE, "Slate", "Cylinder", { 0, 0, 90 }),
			limb("Stem", { 0, 0.3, 0 }, { -0.4, 6.6, 0.15 }, 0.28, 0.29, IRON),
			limb("Gooseneck", { -0.4, 6.6, 0.15 }, { -0.1, 7.32, 0.81 }, 0.21, 0.21, IRON),
			limb("Hanger", { -0.1, 7.32, 0.81 }, { 0.08, 6.92, 1.34 }, 0.19, 0.19, IRON),
			piece("Cap", { 0.08, 6.88, 1.34 }, { 1.0, 0.24, 0.87 }, IRON, "CorrodedMetal"),
			piece("LampHead", { 0.08, 6.31, 1.34 }, { 0.69, 0.92, 0.65 }, { 212, 219, 145 }, "Neon"),
			piece("LampShoe", { 0.08, 5.81, 1.34 }, { 0.82, 0.17, 0.75 }, IRON, "Metal"),
		},
	},
	{
		name = "FogSpill",
		zone = "Rim",
		at = { -15.1, 0, 46.0 },
		foot = { 0.32, 0.27 },
		parts = { fog, lowFog },
	},
	cliff("StrataRootShelf", -33.1, -8.8, 32, 1, true),
	cliff("StrataBuriedPipe", -10.1, -8.4, 44.2, -1, true),
	cliff("StrataSoilToe", 7.4, -8.2, 44.1, 1, false),
	debris("PicketSplinter", { -46, 2.3, 41 }, { 0.32, 2.2, 0.17 }, PICKET, "WoodPlanks", nil, { 21, 0, 48 }),
	debris("LoosePicket", { -36.5, -8.1, 49 }, { 0.36, 1.48, 0.2 }, PICKET_DARK, "WoodPlanks", nil, { -21, 36, -29 }),
	debris("GravestoneChunk", { -21.1, -1.5, 56.8 }, { 1.12, 1.52, 0.48 }, GRANITE, "Slate", "Wedge", { 9, 32, 119 }),
	debris("BrokenPlank", { 7.6, -5.9, 62 }, { 0.68, 3.08, 0.26 }, OLD_WOOD, "WoodPlanks", nil, { 32, -29, -29 }),
	debris("Rootball", { -56.1, -6.9, 32.2 }, { 2.23, 1.52, 2.03 }, SOIL, "Ground", "Wedge", { 47, -18, 25 }),
	debris("DirtClodNear", { -6.1, -11.8, 58.1 }, { 1.58, 1.13, 1.07 }, SOIL, "Ground", nil, { 11, -36, 46 }),
	debris("DirtClodFar", { 13.9, 0.8, 67.1 }, { 1.81, 1.81, 2.18 }, ROCK, "Rock", "Wedge", { -28, 24, -20 }),
}

return spec
