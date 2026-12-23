--!nonstrict
-- Orbital Salvage Union, from the landing (local -Z):
-- 1. A low pod caught inside a shallow gravel rim, a cyan beacon and salvage crates.
-- 2. A prefab habitat, blue solar rack and a working-shaped cargo crane.
-- 3. Twin habs with an enclosed tube, a glass greenhouse and a marked landing pad.
-- 4. A dish-topped mast, tanks, a box hangar and a parked silhouette behind its doors.
-- 5. Salvage Station: a raised orbital ring, dish, docking spire and two cargo drones.
local STEEL = { 112, 132, 151 }
local DARK = { 34, 47, 61 }
local ROCK = { 84, 95, 105 }
local WHITE = { 187, 211, 222 }
local SOLAR = { 41, 93, 155 }
local GLASS = { 95, 181, 175 }
local WARNING = { 228, 157, 69 }
local TAU = 2 * math.pi

local function piece(p, n, shape, size, x, y, z, color, material, solid, glow, yaw)
	table.insert(p, {
		name = n,
		shape = shape,
		size = size,
		cf = { x = x, y = y, z = z, rotY = yaw },
		color = color,
		material = material,
		collide = solid == true,
		glow = glow == true,
	})
end
local function box(p, n, w, h, d, x, y, z, color, mat, solid)
	piece(p, n, "Block", { w, h, d }, x, y, z, color, mat, solid)
end
local function frame(p, n, x, y, z, w, h, d)
	for _, edge in { -1, 1 } do
		box(p, n .. "Leg" .. edge, 0.6, h, d, x + edge * w / 2, y, z, STEEL, "Metal", true)
	end
	box(p, n .. "Header", w + 0.5, 0.6, d, x, y + h / 2, z, STEEL, "Metal", true)
end
local function light(p, n, x, z, top, enabled)
	box(p, n .. "Pole", 0.26, top, 0.26, x, top / 2 + 0.2, z, DARK, "Metal")
	piece(p, n .. "Glow", "Block", { 0.65, 0.5, 0.65 }, x, top + 0.42, z, "accent", "Neon", false, enabled)
end
local function cargo(p, n, x, y, z, tint)
	box(p, n, 2.15, 1.45, 1.78, x, y, z, tint, "Metal", true)
	box(p, n .. "Belt", 0.2, 1.5, 1.82, x + 0.46, y, z, STEEL, "Metal")
end
local function hab(p, n, x, z, width, length, h)
	box(p, n .. "Shell", width, h, length, x, 0.3 + h / 2, z, "primary", "Metal", true)
	box(p, n .. "Roof", width + 0.84, 0.33, length + 0.75, x, h + 0.48, z, STEEL, "Metal", true)
	box(p, n .. "Visor", width * 0.74, h * 0.33, 0.16, x, h * 0.72, z - length / 2 - 0.1, GLASS, "Glass")
	box(p, n .. "Door", width * 0.33, h * 0.55, 0.2, x, h * 0.285 + 0.3, z - length / 2 - 0.13, DARK, "Metal")
	box(p, n .. "RunningTrim", width * 0.86, 0.15, 0.21, x, h * 0.49, z - length / 2 - 0.18, "accent", "Neon")
end
local function dish(p, n, x, y, z, radius)
	piece(p, n .. "Bowl", "Ball", { radius * 2, radius * 2, radius * 0.57 }, x, y, z, STEEL, "Metal")
	piece(
		p,
		n .. "Inner",
		"Ball",
		{ radius * 1.51, radius * 1.51, radius * 0.29 },
		x,
		y,
		z - radius * 0.25,
		DARK,
		"Metal"
	)
	box(p, n .. "Receiver", 0.42, 0.42, radius * 0.78, x, y, z - radius * 0.45, "accent", "Metal")
end

local camp = {}
piece(camp, "BuriedPod", "Cylinder", { 6.4, 3.24, 3.24 }, -4, 1.69, 5.8, "primary", "Metal", true, false, math.pi / 2)
piece(camp, "PodHatch", "Cylinder", { 0.31, 2.4, 2.4 }, -4, 1.77, 2.61, STEEL, "Metal", false, false, math.pi / 2)
box(camp, "PodVisor", 1.42, 0.49, 0.19, -4, 2.15, 2.36, "accent", "Neon")
for i = 1, 8 do
	local a = i * TAU / 8
	piece(
		camp,
		"CraterRim" .. i,
		"Wedge",
		{ 3, 0.67 + i % 3 * 0.19, 1.76 },
		-4 + 4.7 * math.cos(a),
		0.64,
		5.7 + 4.7 * math.sin(a),
		ROCK,
		"Slate",
		false,
		false,
		math.atan2(math.cos(a), math.sin(a))
	)
end
light(camp, "LandingBeacon", 4.8, -3.6, 3.5, true)
cargo(camp, "LandingCargoA", 3.4, 0.88, 4.6, DARK)
cargo(camp, "LandingCargoB", 5.86, 0.91, 5.7, WARNING)

local outpost = {}
hab(outpost, "PrefabHab", -4, 9.8, 12, 8, 5.9)
for i = 1, 4 do
	local x = -8.4 + (i - 1) * 2.8
	piece(outpost, "SolarProp" .. i, "Wedge", { 2.15, 1.02, 2.1 }, x, 0.81, -3.2, STEEL, "Metal")
	box(outpost, "SolarPanel" .. i, 2.48, 0.15, 3.02, x, 1.37, -3.2, SOLAR, "Glass")
	box(outpost, "SolarBus" .. i, 2.37, 0.08, 0.16, x, 1.48, -3.2, WHITE, "Metal")
end
box(outpost, "CraneBase", 4.8, 0.47, 4.8, 9.8, 0.5, 6.2, DARK, "Metal", true)
box(outpost, "CraneMast", 0.85, 9.8, 0.85, 9.8, 5.52, 6.2, WARNING, "Metal", true)
box(outpost, "CraneJib", 7.6, 0.52, 0.8, 12.6, 10.24, 6.2, WARNING, "Metal")
box(outpost, "CraneLine", 0.12, 6.02, 0.12, 15.8, 7.18, 6.2, STEEL, "Metal")
cargo(outpost, "CraneLoad", 15.8, 3.52, 6.2, DARK)

local colony, pad = {}, {}
hab(colony, "WestHab", -11.4, 12.9, 8.4, 7.5, 4.8)
hab(colony, "EastHab", 11.4, 12.9, 8.4, 7.5, 4.8)
piece(colony, "HabConnector", "Cylinder", { 15.4, 3, 3 }, 0, 3.05, 12.9, STEEL, "Metal", true)
piece(colony, "ConnectorBand", "Cylinder", { 0.45, 3.15, 3.15 }, 0, 3.05, 12.9, "accent", "Neon")
piece(colony, "GreenhouseDome", "Ball", { 12, 6.4, 10.5 }, -13.1, 3.34, 0, GLASS, "Glass", true)
box(colony, "GreenhouseSkirt", 11.25, 0.35, 10.2, -13.1, 0.58, 0, STEEL, "Metal", true)
for i = 1, 3 do
	box(colony, "HydroTray" .. i, 1.22, 0.75, 5, -16.1 + i * 1.41, 0.93, 0, { 114, 163, 116 }, "Grass")
end
box(pad, "LandingPad", 13.2, 0.43, 11.3, 0, 0.52, -7.1, DARK, "Metal", true)
for _, side in { -1, 1 } do
	box(pad, "LandingLane" .. side, 0.31, 0.07, 8.4, side * 2.3, 0.77, -7.1, WHITE, "SmoothPlastic")
	for _, edge in { -1, 1 } do
		piece(
			pad,
			"PadLamp" .. side .. "_" .. edge,
			"Block",
			{ 0.49, 0.16, 0.49 },
			side * 5.94,
			0.8,
			-7.1 + edge * 4.82,
			"accent",
			"Neon"
		)
	end
end

local industrial = {}
box(industrial, "AntennaTower", 3.4, 13.8, 3.4, -14.1, 7.3, 8.3, STEEL, "Metal", true)
box(industrial, "AntennaStem", 0.51, 5.4, 0.53, -14.1, 16.86, 8.3, DARK, "Metal")
dish(industrial, "TowerDish", -14.1, 16.6, 7.1, 2.45)
for i = 1, 2 do
	local x = 10.8 + (i - 1) * 5.2
	piece(
		industrial,
		"FuelTank" .. i,
		"Cylinder",
		{ 6.3, 3.94, 3.94 },
		x,
		2.51,
		18.5,
		STEEL,
		"Metal",
		true,
		false,
		math.pi / 2
	)
	box(industrial, "FuelSaddle" .. i, 3.5, 0.44, 4.78, x, 0.42, 18.5, DARK, "Metal", true)
	box(industrial, "FuelMark" .. i, 0.57, 0.37, 0.21, x, 3.26, 15.25, WARNING, "Metal")
end
for _, side in { -1, 1 } do
	box(industrial, "HangarSide" .. side, 0.6, 7.1, 11.7, side * 7, 3.98, 15.2, "primary", "Metal", true)
end
box(industrial, "HangarRear", 14.5, 7.1, 0.65, 0, 3.98, 21, DARK, "Metal", true)
box(industrial, "HangarRoof", 15.6, 0.58, 13.2, 0, 7.83, 15.2, STEEL, "Metal", true)
frame(industrial, "HangarEntry", 0, 3.76, 9.15, 14.1, 6.95, 1.2)
piece(industrial, "ShipNose", "Wedge", { 3.15, 1.8, 4.25 }, 0, 1.15, 11.92, WHITE, "Metal")
box(industrial, "ShipWing", 8.5, 0.27, 2, 0, 1.22, 14.83, DARK, "Metal")
box(industrial, "ShipCore", 3, 1.42, 4.7, 0, 1.21, 15.7, STEEL, "Metal")
for i, v in { { -20, -4 }, { -21, 14 }, { 21, 14 }, { 20, -4 } } do
	light(industrial, "Perimeter" .. i, v[1], v[2], 4.6, i % 2 == 0)
end

local station = {}
local fx: { { part: string, kind: string, pivot: { x: number, y: number, z: number }? } } = {}
for _, side in { -1, 1 } do
	box(station, "StationModule" .. side, 9.6, 7.3, 9.9, side * 7.2, 4.08, 14, "primary", "Metal", true)
	box(station, "ModuleStripe" .. side, 8.25, 0.23, 0.22, side * 7.2, 5.42, 9, "accent", "Neon")
	box(station, "ModuleFoot" .. side, 11.1, 0.58, 11, side * 7.2, 0.48, 14, STEEL, "Metal", true)
	box(station, "RingSupport" .. side, 1.2, 11.8, 1.2, side * 8.9, 10.9, 15, STEEL, "Metal", true)
end
for i = 1, 12 do
	local a = (i - 1) * TAU / 12
	local n = "OrbitalRing" .. i
	piece(
		station,
		n,
		"Block",
		{ 5.35, 1.23, 1.45 },
		10 * math.cos(a),
		17.4,
		15 + 10 * math.sin(a),
		if i % 3 == 0 then "accent" else STEEL,
		if i % 3 == 0 then "Neon" else "Metal",
		false,
		false,
		math.atan2(math.cos(a), math.sin(a))
	)
	table.insert(fx, { part = n, kind = "spin", pivot = { x = 0, y = 17.4, z = 15 } })
end
box(station, "DishStanchion", 2.5, 10.5, 2.62, -16, 5.61, 8, DARK, "Metal", true)
dish(station, "StationDish", -16, 12.25, 7.6, 4.5)
box(station, "DockingSpire", 4.5, 22.4, 4.8, 14.2, 11.5, 16.8, "primary", "Metal", true)
box(station, "DockingCollar", 5.55, 0.68, 5.55, 14.2, 22.94, 16.8, STEEL, "Metal", true)
box(station, "DockingTip", 2.52, 4.4, 2.52, 14.2, 25.4, 16.8, STEEL, "Metal", true)
box(station, "CrownSocket", 3.1, 0.29, 3.1, 14.2, 27.71, 16.8, "accent", "Metal")
for i = 1, 8 do
	local a = (i - 1) * TAU / 8
	piece(
		station,
		"DockingCradleRim" .. i,
		"Block",
		{ 0.93, 0.25, 0.26 },
		14.2 + 1.25 * math.cos(a),
		27.98,
		16.8 + 1.25 * math.sin(a),
		STEEL,
		"Metal",
		false,
		false,
		math.atan2(math.cos(a), math.sin(a))
	)
end
for i, v in { { -15.4, 7.1, -1.2 }, { 14.2, 8.9, 0.4 } } do
	local n = "CargoDrone" .. i
	box(station, n, 3.7, 0.83, 2.65, v[1], v[2], v[3], STEEL, "Metal")
	box(station, n .. "Light", 2.3, 0.27, 0.22, v[1], v[2] - 0.08, v[3] - 1.37, "accent", "Neon")
	table.insert(fx, { part = n, kind = "bob" })
	table.insert(fx, { part = n .. "Light", kind = "bob" })
end

return {
	groups = {
		{ id = "salvage_crater", stage = 1, parts = camp },
		{ id = "salvage_prefab", stage = 2, remove = { "salvage_crater" }, parts = outpost },
		{ id = "salvage_colony", stage = 3, remove = { "salvage_prefab" }, parts = colony },
		{ id = "salvage_pad", stage = 3, parts = pad },
		{ id = "salvage_hangar", stage = 4, remove = { "salvage_colony" }, parts = industrial },
		{ id = "salvage_station", stage = 5, remove = { "salvage_hangar" }, parts = station },
	},
	fx = fx,
}
