--!nonstrict
-- Dust Creek Outfit, from the bridge (local -Z):
-- 1. A dusty tent with a hitching rail, barrel, cactus and a lone red flag.
-- 2. A false-front store, wood nameboard and covered well.
-- 3. A saloon, barred sheriff's office window and a raised wooden water tank.
-- 4. A bank porch, telegraph line and stable beside a bell in the town square.
-- 5. Town hall clock tower, grand saloon, short frontier train platform and lanterns.
local OCHRE = { 155, 97, 62 }
local SAND = { 208, 168, 112 }
local RED = { 169, 62, 48 }
local DARK = { 72, 51, 46 }
local IRON = { 70, 72, 76 }
local GREEN = { 89, 125, 92 }
local CREAM = { 226, 202, 150 }
local TAU = 2 * math.pi
local function add(p, name, shape, x, y, z, w, h, d, color, material, solid, light, yaw)
	table.insert(p, {
		name = name,
		shape = shape,
		size = { w, h, d },
		cf = { x = x, y = y, z = z, rotY = yaw },
		color = color,
		material = material,
		collide = solid == true,
		glow = light == true,
	})
end
local function box(p, n, x, y, z, w, h, d, c, mat, solid)
	add(p, n, "Block", x, y, z, w, h, d, c, mat, solid)
end
local function ball(p, n, x, y, z, w, h, d, c, mat, light)
	add(p, n, "Ball", x, y, z, w, h, d, c, mat, false, light)
end
local function wedge(p, n, x, y, z, w, h, d, c, mat, yaw, solid)
	add(p, n, "Wedge", x, y, z, w, h, d, c, mat, solid, false, yaw)
end
local function faceDisc(p, n, x, y, z, diameter, thickness, tint, mat)
	add(p, n, "Cylinder", x, y, z, thickness, diameter, diameter, tint, mat, false, false, math.pi / 2)
end
local function cradle(p, x, y, z, edge)
	box(p, "CrownSocket", x, y, z, 3.35, 0.22, 3.35, "accent", "Metal")
	for i = 1, 8 do
		local a = (i - 1) * TAU / 8
		add(
			p,
			"CrownCradle" .. i,
			"Block",
			x + 1.3 * math.cos(a),
			y + 0.19,
			z + 1.3 * math.sin(a),
			0.95,
			0.24,
			0.25,
			edge,
			"Metal",
			false,
			false,
			math.atan2(math.cos(a), math.sin(a))
		)
	end
end

local function lantern(p, n, x, y, z, lit)
	box(p, n .. "Bracket", x, y + 0.4, z + 0.22, 0.31, 0.23, 0.71, IRON, "Metal")
	ball(p, n .. "Flame", x, y, z, 0.63, 0.91, 0.62, "accent", "Neon", lit)
end
local function post(p, n, x, z, height, tint)
	box(p, n, x, 0.17 + height / 2, z, 0.51, height, 0.51, tint, "Wood", true)
end
local function facade(p, n, x, z, w, depth, h, tint, mat)
	box(p, n .. "Floor", x, 0.55, z - 0.83, w + 1.1, 0.45, depth + 2.56, SAND, "WoodPlanks", true)
	for _, side in { -1, 1 } do
		box(p, n .. "Side" .. side, x + side * w / 2, 0.77 + h / 2, z, 0.61, h, depth, tint, mat, true)
		local width = (w - 3.6) / 2
		box(
			p,
			n .. "Front" .. side,
			x + side * (1.8 + width / 2),
			0.77 + h / 2,
			z - depth / 2,
			width,
			h,
			0.61,
			tint,
			mat,
			true
		)
	end
	box(p, n .. "Back", x, 0.77 + h / 2, z + depth / 2, w, h, 0.61, tint, mat, true)
	box(p, n .. "DoorHead", x, 0.77 + 3.3 + (h - 3.3) / 2, z - depth / 2, 3.62, h - 3.3, 0.62, DARK, "Wood", true)
	box(p, n .. "Roof", x, h + 1.0, z, w + 0.9, 0.49, depth + 1.21, DARK, "WoodPlanks", true)
	box(p, n .. "FalseFront", x, h + 1.51, z - depth / 2 - 0.2, w + 0.38, 1.36, 0.52, "primary", "Wood", true)
end
local function barrel(p, n, x, z)
	box(p, n, x, 1.0, z, 1.5, 1.55, 1.5, OCHRE, "WoodPlanks", true)
	box(p, n .. "LowerBand", x, 0.51, z, 1.61, 0.19, 1.6, IRON, "Metal")
	box(p, n .. "UpperBand", x, 1.39, z, 1.61, 0.19, 1.6, IRON, "Metal")
end
local function board(p, n, x, y, z, w, h)
	box(p, n, x, y, z, w, h, 0.31, OCHRE, "Wood")
	box(p, n .. "Inset", x, y, z - 0.19, w * 0.79, h * 0.46, 0.12, "accent", "Wood")
end

local camp = {}
post(camp, "HitchLeft", -6.2, -1.7, 2.58, OCHRE)
post(camp, "HitchRight", -1.95, -1.7, 2.58, OCHRE)
box(camp, "HitchRail", -4.08, 2.04, -1.7, 4.8, 0.33, 0.34, "primary", "Wood", true)
for _, side in { -1, 1 } do
	wedge(camp, "RangeTent" .. side, -3.38 + side * 1.92, 2.25, 6.2, 5.6, 4.1, 3.82, SAND, "Fabric", side * math.pi / 2)
end
box(camp, "TentRoll", -3.48, 0.43, 6.62, 1.8, 0.41, 2.64, "primary", "Fabric")
barrel(camp, "CampBarrel", 3.2, 3.5)
box(camp, "CactusMain", 8.14, 2.02, 5.1, 0.81, 3.74, 0.82, GREEN, "SmoothPlastic")
for _, side in { -1, 1 } do
	local y = if side == 1 then 1.77 else 2.36
	box(camp, "CactusBranch" .. side, 8.14 + side * 0.69, y, 5.1, 0.92, 0.47, 0.55, GREEN, "SmoothPlastic")
	box(camp, "CactusTip" .. side, 8.14 + side * 1.06, y + 0.47, 5.1, 0.43, 1.17, 0.52, GREEN, "SmoothPlastic")
end
post(camp, "CampFlagPole", 2.25, 6.33, 6.47, DARK)
box(camp, "LoneFlag", 3.41, 5.94, 6.33, 2.06, 0.97, 0.13, RED, "Fabric")
box(camp, "LoneFlagStripe", 3.4, 5.62, 6.24, 1.76, 0.17, 0.08, "accent", "Fabric")

local storeFront = {}
facade(storeFront, "GeneralStore", -4.4, 10.1, 13.6, 10.4, 5.37, OCHRE, "WoodPlanks")
board(storeFront, "StoreNameboard", -4.4, 6.76, 4.52, 8.06, 1.35)
box(storeFront, "StoreAwning", -4.4, 3.81, 3.4, 14.57, 0.31, 3.27, RED, "Wood", true)
for _, side in { -1, 1 } do
	post(storeFront, "StorePorchPost" .. side, -4.4 + side * 6.65, 2.2, 3.62, OCHRE)
	lantern(storeFront, "GeneralStoreLamp" .. side, -4.4 + side * 3.4, 3.27, 4.36, false)
end
for i = 1, 8 do
	local a = i * TAU / 8
	add(
		storeFront,
		"WellRim" .. i,
		"Block",
		9.8 + 1.8 * math.cos(a),
		0.86,
		4.7 + 1.8 * math.sin(a),
		1.43,
		1.36,
		0.62,
		{ 130, 116, 103 },
		"Slate",
		true,
		false,
		math.atan2(math.cos(a), math.sin(a))
	)
end
for _, side in { -1, 1 } do
	post(storeFront, "WellSupport" .. side, 9.8 + side * 1.96, 4.7, 4.72, OCHRE)
	wedge(
		storeFront,
		"WellRoof" .. side,
		9.8,
		5.54,
		4.7 + side * 0.98,
		4.72,
		1.17,
		2,
		DARK,
		"WoodPlanks",
		if side == 1 then math.pi else 0,
		true
	)
end
box(storeFront, "WellBeam", 9.8, 4.55, 4.7, 4.46, 0.22, 0.28, OCHRE, "Wood")

local street, water = {}, {}
facade(street, "MarketSaloon", -6.3, 12.04, 13.2, 11.8, 5.93, OCHRE, "WoodPlanks")
board(street, "MarketSaloonSign", -6.3, 7.42, 5.61, 7.4, 1.3)
for _, side in { -1, 1 } do
	add(
		street,
		"SwingDoorProp" .. side,
		"Block",
		-6.3 + side * 1.16,
		2.19,
		5.9,
		1.43,
		1.28,
		0.21,
		SAND,
		"Wood",
		false,
		false,
		side * 0.37
	)
	lantern(street, "SaloonLamp" .. side, -6.3 + side * 2.22, 4.1, 5.49, true)
end
facade(street, "SheriffOffice", 10.3, 12.1, 9.84, 10, 5.42, "primary", "WoodPlanks")
board(street, "SheriffPlaque", 10.3, 7.0, 6.64, 5.14, 1.18)
box(street, "JailWindow", 13.16, 3.18, 6.84, 2.3, 2.47, 0.16, DARK, "Metal")
for i = 1, 4 do
	box(street, "JailBar" .. i, 12.3 + (i - 1) * 0.55, 3.18, 6.7, 0.16, 2.51, 0.18, IRON, "Metal")
end
for _, x in { -1, 1 } do
	for _, z in { -1, 1 } do
		post(water, "TankStilt" .. x .. "_" .. z, 19.1 + x * 1.45, 18.7 + z * 1.45, 6.62, DARK)
	end
end
box(water, "WaterTowerTank", 19.1, 8.51, 18.7, 4.3, 3.64, 4.3, OCHRE, "WoodPlanks", true)
box(water, "TankBand", 19.1, 8.34, 18.7, 4.53, 0.27, 4.53, IRON, "Metal")
box(water, "TankCap", 19.1, 10.53, 18.7, 4.91, 0.49, 4.91, DARK, "Wood", true)

local square = {}
facade(square, "DustBank", -8.95, 13.2, 13.45, 11.1, 6.48, { 167, 140, 114 }, "Brick")
board(square, "BankNameplate", -8.95, 7.29, 7.34, 8.5, 1.34)
for i = 1, 4 do
	local x = -14.3 + (i - 1) * 3.53
	box(square, "BankColumn" .. i, x, 2.87, 5.91, 0.79, 4.97, 0.79, CREAM, "Slate", true)
	box(square, "ColumnCap" .. i, x, 5.35, 5.91, 1.17, 0.35, 1.17, CREAM, "Slate", true)
end
box(square, "BankPorch", -8.95, 5.82, 6.3, 14.11, 0.54, 2.82, DARK, "Wood", true)
for i = 1, 4 do
	local x = 3.7 + (i - 1) * 5.37
	post(square, "TelegraphPole" .. i, x, 1.65, 7.51, DARK)
	box(square, "TelegraphCrossbar" .. i, x, 7.16, 1.65, 2.64, 0.19, 0.21, OCHRE, "Wood")
	if i < 4 then
		box(square, "TelegraphWire" .. i, x + 2.69, 7.26, 1.65, 5.44, 0.08, 0.08, IRON, "Metal")
	end
end
for _, side in { -1, 1 } do
	post(square, "StablePost" .. side, 9.9 + side * 3.16, 10.6, 4.37, OCHRE)
	box(square, "StableWing" .. side, 9.9 + side * 3.3, 2.25, 13.34, 0.39, 3.88, 5.8, "primary", "WoodPlanks", true)
	wedge(
		square,
		"StableRoof" .. side,
		9.9,
		5.5,
		13.4 + side * 1.62,
		7.69,
		1.73,
		3.25,
		DARK,
		"WoodPlanks",
		if side == 1 then math.pi else 0,
		true
	)
end
box(square, "StableBack", 9.9, 2.24, 16.3, 6.49, 3.99, 0.49, OCHRE, "WoodPlanks", true)
box(square, "BellSquare", -4.3, 0.59, -4.4, 6.97, 0.5, 5.2, SAND, "Slate", true)
for _, side in { -1, 1 } do
	post(square, "BellSquarePost" .. side, -4.3 + side * 1.2, -4.41, 3.63, OCHRE)
end
box(square, "SquareBellBeam", -4.3, 3.89, -4.41, 2.96, 0.28, 0.43, DARK, "Wood")
ball(square, "TownSquareBell", -4.3, 3.11, -4.41, 0.92, 1.11, 0.93, "accent", "Metal")

local town, fx = {}, {
	{ part = "LoneFlag", kind = "sway" },
	{ part = "LoneFlagStripe", kind = "sway" },
}
facade(town, "TownHall", 3.8, 16.1, 16.15, 13.35, 8.14, OCHRE, "WoodPlanks")
board(town, "TownHallHeader", 3.8, 9.58, 8.9, 8.41, 1.24)
box(town, "ClockTower", 3.8, 12.81, 16.1, 6.5, 8.86, 6.78, "primary", "Brick", true)
box(town, "ClockCornice", 3.8, 17.56, 16.1, 7.35, 0.51, 7.48, DARK, "Wood", true)
faceDisc(town, "ClockDial", 3.8, 14.36, 12.55, 4.25, 0.25, CREAM, "SmoothPlastic")
for i = 1, 12 do
	local a = (i - 1) * TAU / 12
	box(
		town,
		"ClockMarker" .. i,
		3.8 + 1.71 * math.cos(a),
		14.36 + 1.71 * math.sin(a),
		12.38,
		0.13,
		0.13,
		0.11,
		IRON,
		"Metal"
	)
end
local face = { x = 3.8, y = 14.36, z = 12.28 }
box(town, "ClockHour", 3.8, 14.85, 12.27, 0.18, 1.0, 0.13, IRON, "Metal")
box(town, "ClockMinute", 4.46, 14.36, 12.25, 1.34, 0.12, 0.13, IRON, "Metal")
table.insert(fx, { part = "ClockHour", kind = "spin", pivot = face, axis = "z", period = 144 })
table.insert(fx, { part = "ClockMinute", kind = "spin", pivot = face, axis = "z", period = 12 })
box(town, "ClockCupola", 3.8, 19.15, 16.1, 4.5, 2.63, 4.43, DARK, "Wood", true)
box(town, "ClockRoofDeck", 3.8, 20.67, 16.1, 5.1, 0.35, 5.1, IRON, "Metal", true)
cradle(town, 3.8, 20.95, 16.1, IRON)

facade(town, "GrandSaloon", -12.5, 13.72, 12.14, 12.21, 6.64, RED, "WoodPlanks")
board(town, "GrandSaloonBoard", -12.5, 8.02, 7.2, 8.1, 1.41)
box(town, "GrandPorch", -12.5, 4.49, 6.34, 13.43, 0.31, 2.67, DARK, "WoodPlanks", true)
for _, side in { -1, 1 } do
	post(town, "GrandPorchPost" .. side, -12.5 + side * 5.87, 5.17, 4.24, SAND)
	lantern(town, "GrandSaloonLantern" .. side, -12.5 + side * 3.39, 3.69, 7.19, true)
	lantern(town, "HallLantern" .. side, 3.8 + side * 2.22, 4.81, 8.96, true)
end

local station = {}
box(station, "RailPlatform", 19, 0.74, 4.9, 5.05, 0.83, 16.32, OCHRE, "WoodPlanks", true)
box(station, "StationCanopy", 19.1, 4.55, 7.55, 5.66, 0.44, 11.36, DARK, "Wood", true)
for _, side in { -1, 1 } do
	for i = 1, 3 do
		post(station, "StationPost" .. side .. "_" .. i, 19.2 + side * 2.19, 2.56 + (i - 1) * 4.85, 4.19, SAND)
	end
end
board(station, "StationNameboard", 19.05, 4.16, 1.84, 5.22, 1.0)
for i = 1, 12 do
	box(station, "RailTie" .. i, 23.92, 0.36, -2.65 + i * 1.47, 3.35, 0.21, 0.51, DARK, "Wood", true)
end
for _, side in { -1, 1 } do
	box(station, "RailTrack" .. side, 23.92 + side * 1.17, 0.56, 6.18, 0.19, 0.21, 17.36, IRON, "Metal", true)
end
lantern(station, "PlatformLantern", 19.08, 3.74, 2.02, true)

return {
	groups = {
		{ id = "drift_camp", stage = 1, parts = camp },
		{ id = "general_store", stage = 2, remove = { "drift_camp" }, parts = storeFront },
		{ id = "dust_main_street", stage = 3, remove = { "general_store" }, parts = street },
		{ id = "dust_water_tower", stage = 3, parts = water },
		{ id = "dust_town_square", stage = 4, remove = { "dust_main_street" }, parts = square },
		{ id = "dust_town_hall", stage = 5, remove = { "dust_town_square" }, parts = town },
		{ id = "dust_rail_platform", stage = 5, parts = station },
	},
	fx = fx,
}
