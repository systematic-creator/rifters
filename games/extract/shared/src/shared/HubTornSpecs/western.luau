--!strict
-- Dust Creek Outfit: a cut through the old rail spur and the edge of town.
-- All coordinates are island-local. The west bridge approach stays empty.
type Vec = { number }
type Piece = { name: string, at: Vec, size: Vec, color: Vec, material: string, shape: string?, angles: Vec? }
type Assembly = { name: string, zone: string, at: Vec, foot: Vec?, parts: { Piece } }

local OCHRE = { 169, 94, 53 }
local SHALE = { 193, 97, 56 }
local SAND = { 221, 164, 100 }
local CLAY = { 137, 64, 44 }
local WOOD = { 111, 76, 52 }
local EDGE = { 156, 111, 72 }
local IRON = { 69, 63, 62 }
local RUST = { 124, 82, 58 }
local TANK = { 114, 136, 131 }
local CREAM = { 218, 194, 144 }
local GREEN = { 74, 113, 77 }
local GREEN_DARK = { 65, 95, 64 }

local function p(name: string, at: Vec, size: Vec, color: Vec, material: string, shape: string?, angles: Vec?): Piece
	return { name = name, at = at, size = size, color = color, material = material, shape = shape, angles = angles }
end

local function beam(name: string, a: Vec, b: Vec, width: number, depth: number, tint: Vec, material: string): Piece
	local x, y, z = b[1] - a[1], b[2] - a[2], b[3] - a[3]
	local len = math.sqrt(x * x + y * y + z * z)
	return p(
		name,
		{ (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, (a[3] + b[3]) / 2 },
		{ width, len + 0.04, depth },
		tint,
		material,
		nil,
		{ math.deg(math.atan2(z, y)), 0, math.deg(math.asin(-x / len)) }
	)
end

local function cactus(name: string, x: number, z: number, scale: number, flip: number): Assembly
	local function v(a: number, y: number, b: number): Vec
		return { a * scale * flip, y * scale, b * scale }
	end
	local stemTop = v(0, 4.25, 0)
	local lowElbow, highElbow = v(-0.99, 1.64, 0.18), v(0.96, 2.35, -0.06)
	return {
		name = name,
		zone = "Rim",
		at = { x, 0, z },
		foot = { 0.43 * scale, 0.4 * scale },
		parts = {
			beam("MainStem", v(0, 0.05, 0), stemTop, 0.74 * scale, 0.65 * scale, GREEN_DARK, "SmoothPlastic"),
			p("RoundedCrown", stemTop, { 0.74 * scale, 0.8 * scale, 0.65 * scale }, GREEN, "SmoothPlastic", "Ball"),
			beam("LowArm", v(0, 1.35, 0.04), lowElbow, 0.37 * scale, 0.44 * scale, GREEN, "SmoothPlastic"),
			beam("LowTip", lowElbow, v(-1.12, 2.55, 0.2), 0.45 * scale, 0.44 * scale, GREEN, "SmoothPlastic"),
			beam("HighArm", v(0, 2.05, 0), highElbow, 0.38 * scale, 0.48 * scale, GREEN, "SmoothPlastic"),
			beam("HighTip", highElbow, v(1.15, 3.57, -0.11), 0.47 * scale, 0.48 * scale, GREEN, "SmoothPlastic"),
		},
	}
end

local face = {
	p("PorchRemnant", { 0, 0.16, 0 }, { 5.7, 0.32, 2.23 }, WOOD, "WoodPlanks"),
	p("Sill", { 0, 0.55, 0.63 }, { 5.88, 0.43, 0.61 }, EDGE, "WoodPlanks"),
	p("WeatherboardLeft", { -1.84, 2.4, 0.71 }, { 2.16, 3.7, 0.51 }, OCHRE, "WoodPlanks"),
	p("WeatherboardRight", { 2.03, 2.4, 0.72 }, { 1.78, 3.69, 0.52 }, SHALE, "WoodPlanks"),
	p("RecessedDoor", { 0.19, 2.31, 0.89 }, { 1.98, 3.41, 0.32 }, WOOD, "WoodPlanks"),
	p("PorchCanopy", { 0.01, 3.95, 0.08 }, { 6.22, 0.25, 1.8 }, CLAY, "WoodPlanks", nil, { 5, 0, 0 }),
	p("FalseFrontParapet", { 0, 4.73, 0.74 }, { 6.18, 1.38, 0.44 }, OCHRE, "WoodPlanks"),
	p("SteppedCrown", { 0, 5.56, 0.72 }, { 3.88, 0.37, 0.51 }, EDGE, "Wood"),
	p("BlankPaintedSign", { -0.19, 4.76, 0.46 }, { 3.78, 0.57, 0.14 }, CREAM, "Wood"),
	beam("SplitCornerBrace", { -2.51, 0.34, 1 }, { -2.83, 3.8, 0.35 }, 0.34, 0.35, WOOD, "Wood"),
}

local rail: { Piece } = {
	p("BallastShelf", { 0, 0.16, 0 }, { 10.67, 0.32, 3.16 }, SAND, "Sandstone"),
}
for i, x in { -4.65, -2.85, -0.94, 0.94, 2.85, 4.74 } do
	table.insert(
		rail,
		p("Sleepers" .. i, { x, 0.42, 0 }, { 0.44, 0.22, 2.7 }, WOOD, "Wood", nil, { 0, (i % 3 - 1) * 3, 0 })
	)
end
for i, z in { -0.83, 0.83 } do
	table.insert(rail, p("RailHead" .. i, { -0.04, 0.675, z }, { 10.43, 0.304, 0.23 }, IRON, "Metal"))
	for j, x in { -0.99, 1.34 } do
		table.insert(
			rail,
			p("HandcarWheel" .. i .. j, { x, 1.188, z }, { 0.29, 0.73, 0.73 }, IRON, "Metal", "Cylinder", { 0, 90, 0 })
		)
	end
end
table.insert(rail, p("HandcarDeck", { 0.17, 1.66, 0 }, { 3.63, 0.33, 2.25 }, CLAY, "WoodPlanks"))
table.insert(rail, p("HandcarPumpStand", { 0.15, 2.27, 0 }, { 0.34, 1.15, 0.36 }, IRON, "Metal"))
table.insert(rail, beam("HandcarPumpLever", { -1.21, 2.34, 0 }, { 1.41, 3.26, 0 }, 0.23, 0.22, EDGE, "Wood"))
for i, q in { { -1.21, 2.34, 0 }, { 1.41, 3.26, 0 } } do
	table.insert(rail, p("HandcarGrip" .. i, q, { 0.2, 0.22, 1.08 }, WOOD, "Wood"))
end

local tower: { Piece } = {}
local tilt = math.rad(-12)
local function leaning(x: number, y: number, z: number): Vec
	return { x * math.cos(tilt) - y * math.sin(tilt), x * math.sin(tilt) + y * math.cos(tilt), z }
end
for i, x in { -1.46, 1.46 } do
	for j, z in { -0.93, 0.93 } do
		table.insert(
			tower,
			beam("TowerLeg" .. i .. j, { x * 1.13, 0.085, z * 1.2 }, leaning(x, 5.6, z), 0.37, 0.4, WOOD, "Wood")
		)
	end
end
table.insert(
	tower,
	beam("SlantedCrossBrace", { -1.57, 0.85, -0.96 }, leaning(1.45, 4.33, -0.96), 0.24, 0.22, EDGE, "Wood")
)
table.insert(tower, beam("BackCrossBrace", { 1.56, 0.87, 0.94 }, leaning(-1.45, 4.23, 0.94), 0.24, 0.22, EDGE, "Wood"))
table.insert(tower, p("CisternDeck", leaning(0, 5.6, 0), { 3.64, 0.23, 2.78 }, WOOD, "WoodPlanks", nil, { 0, 0, -12 }))
table.insert(tower, p("WaterCistern", leaning(0, 6.56, 0), { 3.12, 1.67, 2.5 }, TANK, "Metal", nil, { 0, 0, -12 }))
table.insert(
	tower,
	p("CisternLid", leaning(0, 7.43, 0), { 3.31, 0.21, 2.66 }, IRON, "CorrodedMetal", nil, { 0, 0, -12 })
)
table.insert(
	tower,
	beam("WaterPipe", leaning(-0.81, 5.68, -1.09), leaning(-0.93, 4.36, -1.36), 0.2, 0.18, RUST, "CorrodedMetal")
)

local wheel: { Piece } = {
	p("AxleHub", { 0, 1.67, 0 }, { 0.56, 0.55, 0.55 }, EDGE, "Wood", "Cylinder", { 0, 90, 0 }),
}
local function point(a: number, rad: number): Vec
	return { math.cos(a) * rad, 1.67 + math.sin(a) * rad, 0 }
end
for i = 0, 7 do
	local a = i * math.pi / 4
	table.insert(
		wheel,
		beam("IronRim" .. i, point(a, 1.52), point(a + math.pi / 4, 1.52), 0.27, 0.32, IRON, "CorrodedMetal")
	)
	if i < 4 then
		table.insert(wheel, beam("OakSpokes" .. i, point(a, 1.44), point(a + math.pi, 1.44), 0.13, 0.16, WOOD, "Wood"))
	end
end

local function strata(
	name: string,
	x: number,
	y: number,
	z: number,
	angle: number,
	width: number,
	deep: boolean
): Assembly
	local parts = {
		p("OchreShelf", { 0, 0, 0 }, { width, 3.6, 5.17 }, OCHRE, "Sandstone", nil, { -4, angle, 3 }),
		p(
			"PaleSeam",
			{ -0.41, -0.36, -1 },
			{ width * 0.95, 1.13, 4.65 },
			SAND,
			"Sandstone",
			"Wedge",
			{ 0, angle + 180, 2 }
		),
		p(
			"RedBed",
			{ 0.42, -2.79, -0.78 },
			{ width * (if angle < 0 then 0.84 else 0.97), 2.28, 4.82 },
			SHALE,
			"Sandstone",
			nil,
			{ 2, angle + 6, if angle < -15 then 9 else -5 }
		),
		p(
			"BrokenCliffToe",
			{ -0.64, -4.43, -0.64 },
			{ width * 0.64, 1.49, 3.96 },
			CLAY,
			"Slate",
			"Wedge",
			{ 3, angle - 8, 11 }
		),
	}
	if deep then
		table.insert(
			parts,
			beam("TwistedTimber", { 1.8, -2.15, -1.61 }, { 0.68, -6.56, -2.23 }, 0.61, 0.52, WOOD, "Wood")
		)
		table.insert(
			parts,
			beam("RopeDrop", { -0.63, -3.57, -1.85 }, { -0.97, -7.47, -2.27 }, 0.17, 0.17, EDGE, "Fabric")
		)
		table.insert(
			parts,
			beam("CurledRopeEnd", { -0.97, -7.47, -2.27 }, { -0.61, -8.36, -2.46 }, 0.15, 0.15, EDGE, "Fabric")
		)
	else
		table.insert(
			parts,
			beam("BentRailTail", { 1.1, -2.39, -1.35 }, { 1.95, -6.7, -2.42 }, 0.27, 0.36, IRON, "CorrodedMetal")
		)
		table.insert(
			parts,
			beam("RailFracture", { 1.95, -6.7, -2.42 }, { 2.51, -7.32, -2.81 }, 0.24, 0.29, RUST, "CorrodedMetal")
		)
	end
	return { name = name, zone = "Underside", at = { x, y, z }, parts = parts }
end

local function debris(name: string, at: Vec, contents: { Piece }): Assembly
	return { name = name, zone = "Debris", at = at, parts = contents }
end

local spec: { Assembly } = {
	cactus("SaguaroTall", -39.4, -22.8, 1.25, 1),
	cactus("SaguaroSmall", 8.8, -44.8, 0.74, -1),
	{ name = "FalseFront", zone = "Rim", at = { -29.4, 0, -34.7 }, foot = { 3.09, 1.13 }, parts = face },
	{ name = "WagonWheel", zone = "Rim", at = { -21.3, 0, -40.4 }, foot = { 0.9, 0.22 }, parts = wheel },
	{ name = "RailAndHandcar", zone = "Rim", at = { -5, 0, -45.1 }, foot = { 5.32, 1.58 }, parts = rail },
	{ name = "LeaningWaterTower", zone = "Rim", at = { 20.7, 0, -40.1 }, foot = { 1.67, 1.14 }, parts = tower },
	strata("MesaFractureWest", -35.2, -7.4, -29.1, -13, 7.85, true),
	strata("MesaFractureTrack", -11.8, -6.8, -43.6, 14, 8.7, false),
	strata("MesaFractureEast", 15.8, -7.1, -42.4, -21, 7.7, true),
	debris(
		"WeatheredPlank",
		{ -45, -6.8, -40 },
		{ p("Fragment", { 0, 0, 0 }, { 0.57, 3.12, 0.25 }, EDGE, "WoodPlanks", nil, { 17, 18, -32 }) }
	),
	debris("OldTrailSignpost", { -29, -5.2, -52.2 }, {
		p("BrokenPost", { 0, 0, 0 }, { 0.34, 3.34, 0.43 }, WOOD, "Wood", nil, { 0, 0, -26 }),
		p("UnletteredArrow", { 0.61, 0.91, -0.19 }, { 1.82, 0.49, 0.23 }, CREAM, "Wood", nil, { 0, 5, -21 }),
	}),
	debris(
		"DetachedSandstone",
		{ -8.3, -8.8, -64.2 },
		{ p("Slab", { 0, 0, 0 }, { 2.47, 1.09, 2.09 }, SHALE, "Sandstone", "Wedge", { 25, -15, 18 }) }
	),
	debris(
		"RailSleeper",
		{ 8.6, 1.5, -58.3 },
		{ p("Fragment", { 0, 0, 0 }, { 2.4, 0.51, 0.43 }, WOOD, "Wood", nil, { 15, 17, -26 }) }
	),
	debris(
		"LooseRedBed",
		{ 28.9, -3.3, -53 },
		{ p("Slab", { 0, 0, 0 }, { 2.37, 0.92, 2.41 }, OCHRE, "Sandstone", "Wedge", { -19, 27, 8 }) }
	),
	debris(
		"TornRailFragment",
		{ 38.8, -6.9, -49.4 },
		{ p("Fragment", { 0, 0, 0 }, { 0.3, 2.78, 0.31 }, IRON, "Metal", nil, { 29, 28, -29 }) }
	),
}

return spec
