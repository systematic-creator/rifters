--!nonstrict
-- Neon Syndicate, from the landing (local -Z):
-- 1. A pallet terminal, one magenta sign, a cyan power cell and scattered rubble.
-- 2. Offset containers, vending kiosk and an exterior cable run.
-- 3. Dark data hub, bright screen wall, noodle counter and overhead service cables.
-- 4. A tall flickering sign, antenna mast and raised maintenance walkway.
-- 5. An ornamental-glass arcology with stepped tiers, floating signs and a holo ring.
local STEEL = { 65, 68, 92 }
local DARK = { 28, 30, 49 }
local RUBBLE = { 80, 75, 95 }
local CYAN = { 68, 208, 231 }
local GLASS = { 59, 107, 129 }
local PURPLE = { 95, 61, 117 }
local YELLOW = { 214, 170, 102 }
local TAU = 2 * math.pi

local function part(p, name, shape, size, x, y, z, color, material, collide, glow, yaw)
	table.insert(p, {
		name = name,
		shape = shape,
		size = size,
		cf = { x = x, y = y, z = z, rotY = yaw },
		color = color,
		material = material,
		collide = collide == true,
		glow = glow == true,
	})
end
local function box(p, n, w, h, d, x, y, z, c, m, solid)
	part(p, n, "Block", { w, h, d }, x, y, z, c, m, solid)
end
local function panel(p, n, w, h, x, y, z, c, light)
	part(p, n, "Block", { w, h, 0.16 }, x, y, z, c, "Neon", false, light)
end
local function cable(p, n, ax, az, bx, bz, y, tint)
	local dx, dz = bx - ax, bz - az
	part(
		p,
		n,
		"Block",
		{ 0.16, 0.15, math.sqrt(dx * dx + dz * dz) },
		(ax + bx) / 2,
		y,
		(az + bz) / 2,
		tint,
		"Metal",
		false,
		false,
		math.atan2(dx, dz)
	)
end
local function printlessSign(p, n, x, y, z, w, h, tint, active)
	box(p, n .. "Back", w + 0.39, h + 0.41, 0.34, x, y, z, STEEL, "Metal")
	panel(p, n, w, h, x, y, z - 0.23, tint, active)
	box(p, n .. "MarkA", w * 0.12, h * 0.71, 0.09, x - w * 0.23, y, z - 0.35, DARK, "Metal")
	box(p, n .. "MarkB", w * 0.28, h * 0.19, 0.09, x + w * 0.12, y + h * 0.15, z - 0.35, DARK, "Metal")
end

local camp = {}
for i = 1, 4 do
	box(camp, "PalletPlank" .. i, 4.2, 0.19, 0.62, -3.6, 0.35, 2 + i * 0.67, RUBBLE, "WoodPlanks")
end
box(camp, "TerminalBody", 2.05, 2.9, 1.43, -3.6, 1.88, 3.8, "primary", "Metal", true)
panel(camp, "TerminalPanel", 1.5, 0.83, -3.6, 2.72, 3.0, CYAN, false)
box(camp, "TerminalShelf", 2.03, 0.22, 0.82, -3.6, 1.92, 2.83, STEEL, "Metal")
box(camp, "SoloSignPole", 0.3, 5.43, 0.3, 1.7, 2.9, 5.3, STEEL, "Metal")
printlessSign(camp, "SoloNeonSign", 1.7, 5.29, 5.13, 2.6, 0.8, "accent", true)
box(camp, "PowerCellCase", 1.76, 1.55, 1.55, 5.35, 0.95, 2.8, STEEL, "Metal", true)
panel(camp, "PowerCellCharge", 0.88, 0.84, 5.35, 1.01, 1.97, CYAN, false)
for i = 1, 4 do
	part(
		camp,
		"PalletRubble" .. i,
		"Wedge",
		{ 0.9 + i * 0.21, 0.31 + i * 0.11, 1.1 },
		3.4 + i * 1.17,
		0.43,
		6.6 + i % 2 * 0.82,
		RUBBLE,
		"Slate",
		false,
		false,
		i * 0.37
	)
end

local stack = {}
for i, v in { { -5.3, 2.58, 9.2 }, { -5.99, 6.78, 9.9 }, { 3.25, 2.58, 10.5 } } do
	local x, y, z = v[1], v[2], v[3]
	box(stack, "Container" .. i, 7.7, 4.15, 6, x, y, z, if i == 2 then DARK else "primary", "Metal", true)
	for j = 1, 5 do
		box(
			stack,
			"ContainerRib" .. i .. "_" .. j,
			0.2,
			3.65,
			0.19,
			x - 2.9 + (j - 1) * 1.44,
			y,
			z - 3.1,
			STEEL,
			"Metal"
		)
	end
	panel(stack, "ContainerStrip" .. i, 6.35, 0.19, x, y + 1.78, z - 3.24, if i == 3 then CYAN else "accent", false)
end
box(stack, "VendingKiosk", 2.73, 4.25, 1.71, 10.3, 2.36, 5.1, PURPLE, "Metal", true)
panel(stack, "VendingDisplay", 1.78, 1.36, 10.32, 3.13, 4.18, CYAN, true)
box(stack, "PickupSlot", 1.17, 0.35, 0.21, 10.32, 1.02, 4.17, DARK, "Metal")
cable(stack, "ContainerFeed", 7.1, 6.9, 10.3, 5.8, 0.44, STEEL)
cable(stack, "ContainerReturn", 7.1, 7.2, 10.3, 6.1, 0.44, PURPLE)

local dataHub, noodles = {}, {}
box(dataHub, "DataVault", 15.8, 8.65, 10.8, -5.4, 4.66, 12.4, "primary", "Metal", true)
box(dataHub, "DataRoof", 16.7, 0.59, 11.7, -5.4, 9.14, 12.4, STEEL, "Metal", true)
for i = 1, 4 do
	local x = -11.1 + (i - 1) * 3.68
	printlessSign(dataHub, "ScreenWall" .. i, x, 5.55, 6.92, 3.19, 2.37, if i % 2 == 1 then "accent" else CYAN, i == 2)
end
box(dataHub, "DataHatch", 3.6, 3.17, 0.39, -5.4, 2.0, 6.65, DARK, "Metal")
box(dataHub, "DataThreshold", 4.1, 0.25, 1.8, -5.4, 0.6, 6.18, STEEL, "DiamondPlate", true)
for i = 1, 3 do
	local off = (i - 2) * 0.42
	cable(dataHub, "CableSpanA" .. i, 1.12 + off, 9.1, 5.3 + off, 7.15, 5.9 - i * 0.12, STEEL)
	cable(dataHub, "CableSpanB" .. i, 5.3 + off, 7.15, 9.5 + off, 4.3, 5.9 - i * 0.12, DARK)
end
for _, x in { 2.1, 6.05, 10.2 } do
	box(dataHub, "ServicePole" .. x, 0.36, 6.4, 0.36, x, 3.38, 8 - (x - 2.1) * 0.45, STEEL, "Metal", true)
end
box(noodles, "NoodleCounter", 6.75, 2.16, 2.29, 11.9, 1.34, 2.9, DARK, "Metal", true)
for _, edge in { -1, 1 } do
	box(noodles, "AwningPole" .. edge, 0.32, 4.6, 0.32, 11.9 + edge * 3.12, 2.49, 3.14, STEEL, "Metal", true)
end
part(noodles, "NoodleAwning", "Wedge", { 7.3, 0.8, 3.38 }, 11.9, 5.02, 2.9, PURPLE, "Fabric")
panel(noodles, "NoodleTrim", 5.8, 0.18, 11.9, 2.29, 1.67, "accent", false)
for i = 1, 3 do
	local x = 9.68 + (i - 1) * 2.18
	box(noodles, "BowlStand" .. i, 0.37, 0.62, 0.37, x, 2.65, 2.72, DARK, "Metal")
	part(noodles, "NoodleBowl" .. i, "Ball", { 0.8, 0.35, 0.8 }, x, 2.94, 2.72, YELLOW, "SmoothPlastic")
end

local relay = {}
box(relay, "BillboardTower", 9.4, 14.8, 8, -9.9, 7.68, 13.2, "primary", "Metal", true)
printlessSign(relay, "HoloBillboard", -9.9, 16.2, 8.98, 10.2, 3.8, "accent", true)
box(relay, "AntennaMast", 0.74, 11.5, 0.74, -12.1, 19.9, 15.3, STEEL, "Metal")
box(relay, "AntennaSpread", 4.7, 0.17, 0.25, -12.1, 24.17, 15.3, STEEL, "Metal")
panel(relay, "MastStatus", 0.41, 0.39, -12.1, 25.68, 15.3, CYAN, true)
for i = 1, 7 do
	local x = -4.7 + (i - 1) * 2.41
	box(relay, "WalkwayDeck" .. i, 2.43, 0.45, 3.8, x, 6.02, 9.78, STEEL, "DiamondPlate", true)
	if i % 2 == 1 then
		box(relay, "WalkwayPier" .. i, 0.57, 5.6, 0.61, x, 3.0, 10.0, DARK, "Metal", true)
	end
end
for _, side in { -1, 1 } do
	box(relay, "WalkwayRail" .. side, 17, 0.18, 0.23, 2.53, 7.36, 9.78 + 1.74 * side, STEEL, "Metal", true)
end
for i, x in { -5.5, 2.5, 10.5 } do
	-- the open side of the rail needs posts: it stood a stud above the deck on nothing
	box(relay, "WalkwayRailPost" .. i, 0.2, 1.2, 0.2, x, 6.845, 8.04, STEEL, "Metal")
end
for i = 1, 9 do
	box(
		relay,
		"WalkwayStair" .. i,
		1.03,
		0.61,
		3.6,
		10.47 + i * 1.01,
		6.17 - i * 0.645,
		9.78,
		STEEL,
		"DiamondPlate",
		true
	)
end
box(relay, "WalkwayServicePod", 4.7, 2.87, 4.92, 8.3, 7.65, 13.18, DARK, "Metal", true)
panel(relay, "RelayIndicator", 2.3, 0.22, 8.3, 8.8, 10.63, CYAN, false)

local arcology, fx =
	{}, {
		{ part = "SoloNeonSign", kind = "flicker" },
		{ part = "HoloBillboard", kind = "flicker" },
	}
for i, k in { { 19, 6.7, 14, 0.34 }, { 15, 5.7, 12, 7.04 }, { 11.4, 5.15, 9.6, 12.74 }, { 8.4, 5.22, 7.5, 17.89 } } do
	local w, h, d, y = k[1], k[2], k[3], k[4]
	box(arcology, "ArcologyTier" .. i, w, h, d, -2, y + h / 2, 15, "primary", "Metal", true)
	box(arcology, "TierCoping" .. i, w + 0.55, 0.22, d + 0.55, -2, y + h + 0.125, 15, STEEL, "Metal", true)
	box(arcology, "TierGlass" .. i, w * 0.76, h * 0.69, 0.19, -2, y + h * 0.52, 15 - d / 2 - 0.12, GLASS, "Glass")
	panel(
		arcology,
		"TierNeon" .. i,
		w * 0.81,
		0.14,
		-2,
		y + h - 0.44,
		15 - d / 2 - 0.26,
		if i % 2 == 0 then CYAN else "accent",
		false
	)
end
for i = 1, 12 do
	local a = (i - 1) * TAU / 12
	local n = "ArcologyHoloRing" .. i
	part(
		arcology,
		n,
		"Block",
		{ 3.95, 0.29, 0.68 },
		-2 + 7.6 * math.cos(a),
		19.5,
		15 + 7.6 * math.sin(a),
		if i % 2 == 0 then "accent" else CYAN,
		"Neon",
		false,
		false,
		math.atan2(math.cos(a), math.sin(a))
	)
	table.insert(fx, { part = n, kind = "spin", pivot = { x = -2, y = 19.5, z = 15 } })
end
for _, side in { -1, 1 } do
	local x = -2 + side * 3.15
	panel(arcology, "NeonCrownFin" .. side, 1.28, 1.71, x, 24.1, 13.1, "accent", true)
	box(arcology, "CrownFlank" .. side, 1.85, 1.4, 4.45, x, 23.88, 15, STEEL, "Metal", true)
end
-- the socket hung 1.65 above the tower coping on nothing; a plinth carries it
box(arcology, "CrownPlinth", 1.1, 1.65, 1.1, -2, 24.17, 15, STEEL, "Metal")
box(arcology, "CrownSocket", 3.37, 0.27, 3.37, -2, 25.13, 15, STEEL, "Metal")
for i = 1, 8 do
	local a = (i - 1) * TAU / 8
	part(
		arcology,
		"ArcologyCradle" .. i,
		"Block",
		{ 0.97, 0.25, 0.24 },
		-2 + 1.31 * math.cos(a),
		25.38,
		15 + 1.31 * math.sin(a),
		CYAN,
		"Metal",
		false,
		false,
		math.atan2(math.cos(a), math.sin(a))
	)
end
for i, v in { { -17.2, 9.3, 4 }, { 13.2, 12.4, 1.9 } } do
	local n = "FloatingBillboard" .. i
	printlessSign(arcology, n, v[1], v[2], v[3], 5.4, 1.9, if i == 1 then CYAN else "accent", true)
	for _, suff in { "Back", "", "MarkA", "MarkB" } do
		table.insert(fx, { part = n .. suff, kind = "bob" })
	end
end

return {
	groups = {
		{ id = "syndicate_pallet", stage = 1, parts = camp },
		{ id = "syndicate_containers", stage = 2, remove = { "syndicate_pallet" }, parts = stack },
		{ id = "syndicate_data_hub", stage = 3, remove = { "syndicate_containers" }, parts = dataHub },
		{ id = "syndicate_noodle_counter", stage = 3, parts = noodles },
		{ id = "syndicate_relay", stage = 4, remove = { "syndicate_data_hub" }, parts = relay },
		{ id = "syndicate_arcology", stage = 5, remove = { "syndicate_relay" }, parts = arcology },
	},
	fx = fx,
}
