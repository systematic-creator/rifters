--!strict
-- Rust Caravan's torn highway: charcoal slabs, desaturated paint and rust.
-- All dimensions are island-local, in studs, on the approved concept's rim.
type Vec = { number }
type Piece = {
	name: string,
	at: Vec,
	size: Vec,
	color: Vec,
	shape: string?,
	material: string?,
	angles: Vec?,
	transparency: number?,
}
type Assembly = {
	name: string,
	zone: string,
	at: Vec,
	foot: Vec?,
	parts: { Piece },
}

local TAR = { 58, 59, 65 }
local TARMAC = { 80, 80, 85 }
local CRACK = { 35, 39, 44 }
local CONCRETE = { 113, 111, 113 }
local SOIL = { 81, 69, 63 }
local IRON = { 84, 87, 89 }
local RUST = { 157, 88, 56 }
local OXIDE = { 112, 53, 40 }
local AMBER = { 184, 148, 84 }
local RUBBER = { 43, 42, 46 }
local GLASS = { 59, 77, 86 }

local function piece(
	name: string,
	x: number,
	y: number,
	z: number,
	w: number,
	h: number,
	d: number,
	color: Vec,
	material: string,
	shape: string?,
	angles: Vec?,
	alpha: number?
): Piece
	return {
		name = name,
		at = { x, y, z },
		size = { w, h, d },
		color = color,
		material = material,
		shape = shape,
		angles = angles,
		transparency = alpha,
	}
end

local road: { Piece } = {
	piece("InnerAsphalt", 0, 0.29, -1.22, 9.5, 0.58, 5.54, TAR, "Asphalt"),
	piece("BrokenAsphaltLeft", -2.72, 0.26, 2.11, 4.08, 0.52, 1.92, TARMAC, "Asphalt", nil, { 0, -6, 0 }),
	piece("BrokenAsphaltRight", 2.01, 0.23, 1.98, 4.98, 0.46, 1.7, TAR, "Asphalt", nil, { 0, 4, 0 }),
	piece("OuterRoadShard", 1.58, 0.13, 2.9, 2.44, 0.25, 1.11, TARMAC, "Asphalt", nil, { 0, 13, 0 }),
	piece("FadedCenterlineInner", -3.08, 0.588, -2.72, 0.25, 0.016, 1.95, AMBER, "Concrete"),
	piece("FadedCenterlineMiddle", -3.08, 0.589, -0.03, 0.24, 0.018, 2.26, AMBER, "Concrete"),
	piece("FadedCenterlineEdge", -3.04, 0.529, 2.1, 0.23, 0.018, 1.28, AMBER, "Concrete", nil, { 0, 4, 0 }),
}
for i, split in
	{
		{ -2.72, 0.16, 2.47, 33 },
		{ -1.45, -0.28, 1.46, -53 },
		{ -0.78, -1.01, 1.81, 48 },
		{ 1.75, -2.82, 1.56, -36 },
		{ 3.95, -1.07, 0.91, 22 },
	}
do
	table.insert(
		road,
		piece("Crack" .. i, split[1], 0.591, split[2], 0.12, 0.015, split[3], CRACK, "Asphalt", nil, { 0, split[4], 0 })
	)
end

-- Rotate about the back axle. The back tyres sit on the asphalt; the nose
-- and front tyres slope down over the torn edge without invisible supports.
local pitch = math.rad(9)
local car: { Piece } = {}
local function auto(
	name: string,
	x: number,
	y: number,
	z: number,
	w: number,
	h: number,
	d: number,
	c: Vec,
	m: string,
	shape: string?,
	tip: number?
)
	local dz = z + 2.58
	table.insert(
		car,
		piece(
			name,
			x,
			0.58 + y * math.cos(pitch) - dz * math.sin(pitch),
			-2.58 + y * math.sin(pitch) + dz * math.cos(pitch),
			w,
			h,
			d,
			c,
			m,
			shape,
			{ 9 + (tip or 0), 0, 0 }
		)
	)
end
auto("Chassis", 0, 1.23, 0, 3.78, 0.37, 7.44, IRON, "Metal")
auto("RustedBody", 0, 1.68, -0.05, 4.04, 0.78, 7.92, RUST, "CorrodedMetal")
auto("Hood", 0, 2.16, 2.53, 3.88, 0.22, 2.92, RUST, "CorrodedMetal", nil, 3)
auto("HoodOxide", -0.96, 2.31, 2.98, 1.28, 0.075, 0.84, OXIDE, "CorrodedMetal", nil, 3)
auto("Trunk", 0, 2.12, -3.23, 3.98, 0.2, 1.47, OXIDE, "CorrodedMetal")
auto("Cabin", 0, 2.71, -0.73, 3.38, 1.18, 3.08, GLASS, "Metal")
auto("Windshield", 0, 2.63, 0.91, 3.27, 1.16, 0.16, GLASS, "Metal", nil, -27)
auto("RearGlass", 0, 2.6, -2.4, 3.16, 1.01, 0.16, GLASS, "Metal", nil, 28)
auto("Roof", 0, 3.36, -0.77, 3.52, 0.23, 3.17, RUST, "CorrodedMetal")
-- Layer broad oxide stains over the surviving paint; the panels still read
-- separately from the glass and stay exactly on the car body.
auto("DoorOxideL", -2.036, 1.81, -0.84, 0.05, 0.32, 1.27, OXIDE, "CorrodedMetal")
auto("DoorOxideR", 2.036, 1.68, 0.29, 0.05, 0.23, 0.96, OXIDE, "CorrodedMetal")
auto("RoofOxide", 0.88, 3.48, -1.23, 0.92, 0.034, 0.72, OXIDE, "CorrodedMetal")

auto("Grille", 0, 1.64, 3.98, 2.42, 0.43, 0.12, CRACK, "Metal")
auto("Bumper", -0.1, 1.34, 4.00, 4.08, 0.19, 0.35, CONCRETE, "CorrodedMetal", nil, 6)
for _, side in { -1, 1 } do
	local id = if side < 0 then "L" else "R"
	auto("SideSill" .. id, 2.038 * side, 1.71, -0.4, 0.13, 0.21, 3.8, OXIDE, "CorrodedMetal")
	auto("CabinPillar" .. id, 1.75 * side, 2.75, -0.73, 0.15, 1.12, 0.2, OXIDE, "CorrodedMetal")
	auto("Headlamp" .. id, 1.49 * side, 1.86, 3.98, 0.63, 0.26, 0.12, { 158, 151, 130 }, "Metal")
	for _, ax in { -2.58, 2.31 } do
		local tire = (if ax < 0 then "Rear" else "Front") .. id
		auto("Wheel" .. tire, 1.99 * side, 0.93, ax, 0.6, 1.86, 1.86, RUBBER, "Rubber", "Cylinder")
		auto("Hub" .. tire, 2.3 * side, 0.93, ax, 0.14, 1.0, 1.0, IRON, "CorrodedMetal", "Cylinder")
	end
end

local fence: { Piece } = {
	piece("Panel", 0, 1.82, 0, 5.43, 3.18, 0.08, IRON, "Metal", nil, nil, 0.82),
	piece("TopRail", 0, 3.39, 0, 5.6, 0.14, 0.17, IRON, "CorrodedMetal"),
	piece("BottomWire", 0, 0.29, 0, 5.6, 0.12, 0.13, OXIDE, "CorrodedMetal"),
	piece("LeftPost", -2.85, 1.86, 0, 0.26, 3.72, 0.27, IRON, "CorrodedMetal", nil, { 0, 0, -3 }),
	piece("RightPost", 2.85, 1.78, 0, 0.26, 3.56, 0.27, IRON, "CorrodedMetal", nil, { 0, 0, 4 }),
}
for i, x in { -1.51, 0, 1.51 } do
	for _, s in { -1, 1 } do
		table.insert(
			fence,
			piece("Link" .. i .. "_" .. s, x, 1.85, -0.055, 0.062, 3.84, 0.065, IRON, "Metal", nil, { 0, 0, 34 * s })
		)
	end
end

local function tyre(name: string, x: number, z: number, yaw: number): Assembly
	return {
		name = name,
		zone = "Rim",
		at = { x, 0, z },
		foot = { 0.85, 0.85 },
		parts = {
			piece("Sidewall", 0, 0.25, 0, 0.5, 1.88, 1.88, RUBBER, "Rubber", "Cylinder", { 0, yaw, 90 }),
			piece("Inset", 0, 0.502, 0, 0.036, 0.94, 0.94, CRACK, "Metal", "Cylinder", { 0, yaw, 90 }),
		},
	}
end

local function rubble(name: string, x: number, y: number, z: number, yaw: number): Assembly
	return {
		name = name,
		zone = "Underside",
		at = { x, y, z },
		parts = {
			piece("ConcreteShoulder", 0, 0, 0, 5.7, 3.4, 4.5, CONCRETE, "Concrete", nil, { 0, yaw, 0 }),
			piece("BrokenSoil", 0.2, -2.9, 0.35, 4.9, 3.3, 3.95, SOIL, "Ground", nil, { 0, yaw + 15, 0 }),
			piece("Aggregate", -1.37, -3.45, 1.53, 2.14, 1.37, 1.31, TARMAC, "Rock", "Wedge", { 0, yaw - 25, 0 }),
			piece("RebarUpper", -1.24, -4.3, 1.58, 0.26, 3.43, 0.26, OXIDE, "CorrodedMetal", nil, { 12, 0, -15 }),
			piece("RebarBent", -1.33, -6.3, 1.46, 0.26, 1.37, 0.26, RUST, "CorrodedMetal", nil, { -22, 0, 31 }),
			piece("WastePipe", 1.15, -4.51, 1.09, 4.09, 0.92, 0.92, IRON, "CorrodedMetal", "Cylinder", { 0, yaw, 80 }),
			piece("PipeOpenEnd", 1.48, -6.45, 1.09, 0.14, 0.61, 0.61, CRACK, "Metal", "Cylinder", { 0, yaw, 80 }),
		},
	}
end

local function shard(
	name: string,
	x: number,
	y: number,
	z: number,
	w: number,
	h: number,
	d: number,
	color: Vec,
	material: string,
	shape: string?,
	angles: Vec
): Assembly
	return {
		name = name,
		zone = "Debris",
		at = { x, y, z },
		parts = { piece("Fragment", 0, 0, 0, w, h, d, color, material, shape, angles) },
	}
end

local spec: { Assembly } = {
	{ name = "Asphalt", zone = "Rim", at = { -8, 0, 45.4 }, foot = { 4.0, 3.4 }, parts = road },
	{ name = "RustedCar", zone = "Rim", at = { -8, 0, 48 }, foot = { 1.95, 5.15 }, parts = car },
	{ name = "ChainLink", zone = "Rim", at = { -20, 0, 43.3 }, foot = { 2.9, 0.18 }, parts = fence },
	{
		name = "RoadSign",
		zone = "Rim",
		at = { 10, 0, 46 },
		foot = { 0.33, 0.34 },
		parts = {
			piece("ConcreteFoot", 0, 0.16, 0, 0.63, 0.32, 0.67, CONCRETE, "Concrete"),
			piece("PoleBase", 0.07, 1.64, 0.12, 0.23, 2.79, 0.26, IRON, "CorrodedMetal", nil, { 5, 0, -4 }),
			piece("BentTop", 0.62, 3.44, 0.28, 0.23, 1.5, 0.25, OXIDE, "CorrodedMetal", nil, { 0, 0, -37 }),
			piece("WarningDiamond", 0.98, 4.48, 0.36, 1.35, 1.35, 0.15, AMBER, "CorrodedMetal", nil, { 4, -8, 31 }),
			piece("WornLine", 1.02, 4.48, 0.46, 0.12, 0.68, 0.04, OXIDE, "Metal", nil, { 4, -8, -11 }),
		},
	},
	tyre("TyreA", 3, 46.2, 11),
	tyre("TyreB", -28.5, 35.4, 26),
	rubble("PierSpallA", -12, -7.7, 44, -11),
	rubble("PierSpallB", 9, -7.4, 44.5, 18),
	rubble("PierSpallC", -23.2, -8.7, 41.3, -22),
	shard("ConcreteBlock", 8, -3.2, 60, 3.2, 2.48, 2.3, CONCRETE, "Concrete", nil, { 19, 19, -22 }),
	shard("TyreFragment", -6, -11.2, 64, 0.61, 2.13, 2.13, RUBBER, "Rubber", "Cylinder", { -28, 33, 27 }),
	shard("DriftingPipe", 25.3, -6.9, 56.9, 3.8, 0.76, 0.76, IRON, "CorrodedMetal", "Cylinder", { 18, 22, 68 }),
	shard("SignPlate", -34, 1.5, 55, 1.49, 1.77, 0.18, AMBER, "CorrodedMetal", nil, { 23, -21, -24 }),
	shard("AsphaltSlab", 38.6, -7.5, 48.3, 2.8, 0.73, 2.7, TAR, "Asphalt", "Wedge", { 28, 12, 7 }),
	shard("LooseAggregate", -29, -6.9, 63, 1.87, 1.49, 2.14, TARMAC, "Rock", "Wedge", { 13, 58, -28 }),
	shard("RoadEdge", 17.2, 4.7, 59, 2.1, 0.5, 1.46, CRACK, "Asphalt", "Wedge", { 18, 19, -22 }),
}

return spec
