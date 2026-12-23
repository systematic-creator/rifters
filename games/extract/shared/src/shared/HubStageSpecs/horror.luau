--!nonstrict
-- The Lantern Wake, from the bridge (local -Z):
-- 1. A leaning canvas shelter, amber lantern and signal fire beside stacked crates.
-- 2. A timber vigil hut and well inside the square of four lantern posts.
-- 3. A slate chapel and bell frame beside leaning stone markers and lantern lines.
-- 4. An iron-arched cemetery gate, walled yard and taller lantern watchtower.
-- 5. A buttressed gothic hall, colored window panes, giant lantern spire and bell tower.
local IRON = { 53, 51, 59 }
local SLATE = { 75, 72, 84 }
local ASH = { 97, 88, 89 }
local WOOD = { 92, 65, 54 }
local CANVAS = { 113, 87, 72 }
local AMBER = { 249, 155, 67 }
local BLUE = { 100, 148, 217 }
local ROSE = { 210, 97, 124 }
local TAU = 2 * math.pi

local function add(parts, name, shape, size, x, y, z, color, material, collide, glow, yaw)
	table.insert(parts, {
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

local function box(p, n, sx, sy, sz, x, y, z, color, mat, solid)
	add(p, n, "Block", { sx, sy, sz }, x, y, z, color, mat, solid)
end

local function wedge(p, n, sx, sy, sz, x, y, z, color, mat, yaw, solid)
	add(p, n, "Wedge", { sx, sy, sz }, x, y, z, color, mat, solid, false, yaw)
end

local function lantern(p, prefix, x, z, height, lit)
	box(p, prefix .. "Post", 0.48, height, 0.48, x, height / 2 + 0.14, z, IRON, "Metal", true)
	box(p, prefix .. "Cap", 1.24, 0.24, 1.24, x, height + 1.09, z, IRON, "Metal")
	add(p, prefix .. "Lamp", "Block", { 0.84, 0.88, 0.84 }, x, height + 0.59, z, "accent", "Neon", false, lit)
end

local function gable(p, n, width, length, rise, x, wallTop, z, color)
	wedge(p, n .. "FrontRoof", width, rise, length / 2, x, wallTop + rise / 2, z - length / 4, color, "Slate", 0, true)
	wedge(
		p,
		n .. "BackRoof",
		width,
		rise,
		length / 2,
		x,
		wallTop + rise / 2,
		z + length / 4,
		color,
		"Slate",
		math.pi,
		true
	)
end

local function hall(p, n, width, length, height, x, z)
	local depth = length / 2
	box(p, n .. "Floor", width + 1, 0.35, length + 1, x, 0.63, z, ASH, "Slate", true)
	for _, side in { -1, 1 } do
		box(
			p,
			n .. "Side" .. side,
			0.75,
			height,
			length,
			x + side * width / 2,
			0.8 + height / 2,
			z,
			"primary",
			"Brick",
			true
		)
		local span = (width - 4) / 2
		box(
			p,
			n .. "Front" .. side,
			span,
			height,
			0.75,
			x + side * (2 + span / 2),
			0.8 + height / 2,
			z - depth,
			"primary",
			"Brick",
			true
		)
	end
	box(p, n .. "Back", width, height, 0.75, x, 0.8 + height / 2, z + depth, "primary", "Brick", true)
	box(
		p,
		n .. "Headstone",
		4.2,
		height - 3.4,
		0.76,
		x,
		3.4 + 0.8 + (height - 3.4) / 2,
		z - depth,
		SLATE,
		"Slate",
		true
	)
	gable(p, n, width + 2, length + 2, height * 0.42, x, 0.8 + height, z, IRON)
end

local camp = {}
wedge(camp, "LeaningTarp", 7.8, 4, 5, -4.5, 2.2, 5, CANVAS, "Fabric", math.pi / 2, false)
box(camp, "TarpRidge", 0.23, 0.24, 5.3, -6.6, 4.3, 5, WOOD, "Wood")
box(camp, "GroundCloth", 7.2, 0.17, 5, -4.5, 0.37, 5, "primary", "Fabric")
box(camp, "Bedroll", 2.1, 0.38, 2.9, -3.8, 0.62, 5.9, ASH, "Fabric")
lantern(camp, "CampLantern", 3.8, 4, 4.1, true)
for i = 1, 3 do
	box(camp, "SupplyCrate" .. i, 1.65, 1.4, 1.55, 5 + (i - 1) * 1.73, 0.78, 7, WOOD, "Wood", true)
end
for i = 1, 6 do
	local a = i * TAU / 6
	add(
		camp,
		"FireRock" .. i,
		"Ball",
		{ 0.8, 0.39, 0.8 },
		4.5 + 1.32 * math.cos(a),
		0.31,
		-3.3 + 1.32 * math.sin(a),
		SLATE,
		"Slate"
	)
end
add(camp, "CampEmber", "Ball", { 1.6, 0.9, 1.6 }, 4.5, 0.62, -3.3, AMBER, "Neon", false, true)

local outpost = {}
box(outpost, "VigilFloor", 12, 0.46, 10, 0, 0.44, 9, WOOD, "WoodPlanks", true)
for _, side in { -1, 1 } do
	box(outpost, "VigilSide" .. side, 0.55, 5, 10, side * 5.6, 3.1, 9, WOOD, "WoodPlanks", true)
	box(outpost, "VigilBrow" .. side, 4.4, 5, 0.53, side * 3.7, 3.1, 4, "primary", "Wood", true)
end
box(outpost, "VigilBack", 11.8, 5, 0.55, 0, 3.1, 14, WOOD, "WoodPlanks", true)
box(outpost, "VigilLintel", 3.2, 1.4, 0.6, 0, 4.8, 4, IRON, "Wood", true)
gable(outpost, "Vigil", 13.6, 12, 2.2, 0, 5.6, 9, ASH)
for i = 1, 8 do
	box(outpost, "WalkBoard" .. i, 3.8, 0.18, 1.14, 0, 0.49, -10 + i * 1.55, WOOD, "WoodPlanks")
end
for i, v in { { -8, -4 }, { 8, -4 }, { -8, 16 }, { 8, 16 } } do
	lantern(outpost, "RingLantern" .. i, v[1], v[2], 5.2, true)
end
for i = 1, 8 do
	local a = i * TAU / 8
	add(
		outpost,
		"WellStone" .. i,
		"Block",
		{ 1.7, 1.25, 0.68 },
		12 + 2 * math.cos(a),
		0.83,
		5 + 2 * math.sin(a),
		SLATE,
		"Slate",
		true,
		false,
		math.atan2(math.cos(a), math.sin(a))
	)
end
box(outpost, "WellWater", 2.6, 0.08, 2.6, 12, 0.52, 5, { 59, 77, 96 }, "Glass")

local chapel, graveyard = {}, {}
hall(chapel, "Chapel", 14, 11, 6, -6, 10)
for _, side in { -1, 1 } do
	box(chapel, "BellFrame" .. side, 0.72, 3, 0.8, -6 + side * 1.8, 9.9, 7, WOOD, "Wood", true)
	box(chapel, "ChapelPane" .. side, 1.9, 2.5, 0.13, -6 + side * 4.2, 4.2, 4.02, "accent", "Neon")
end
box(chapel, "BellLintel", 4.8, 0.54, 1.1, -6, 11.4, 7, IRON, "Metal", true)
add(chapel, "ChapelBell", "Ball", { 1.4, 1.7, 1.4 }, -6, 10.1, 7, { 166, 132, 82 }, "Metal")
for i = 1, 6 do
	local x = 10.5 + (i - 1) % 3 * 4
	local z = if i < 4 then 8 else 14
	box(graveyard, "MarkerBase" .. i, 1.7, 0.35, 1.05, x, 0.6, z, SLATE, "Slate")
	wedge(
		graveyard,
		"LeaningMarker" .. i,
		1.28,
		2.4,
		0.94,
		x,
		1.85,
		z,
		ASH,
		"Slate",
		if i % 2 == 0 then math.pi else 0,
		false
	)
end
for i = 1, 7 do
	box(graveyard, "FencePicket" .. i, 0.25, 2.45, 0.25, 8 + (i - 1) * 1.65, 1.48, 4.5, IRON, "Metal", true)
end
box(graveyard, "FenceRail", 10.6, 0.18, 0.19, 13, 1.8, 4.5, IRON, "Metal", true)
lantern(graveyard, "GraveWest", 8.2, 4.45, 3.6, false)
lantern(graveyard, "GraveEast", 17.8, 4.45, 3.6, false)
for i = 1, 4 do
	add(
		graveyard,
		"LanternLine" .. i,
		"Ball",
		{ 0.42, 0.6, 0.42 },
		9.5 + i * 1.45,
		3.08 + math.abs(2.5 - i) * 0.15,
		4.42,
		"accent",
		"Neon"
	)
end

local gate, tower = {}, {}
for _, side in { -1, 1 } do
	box(gate, "YardWall" .. side, 13.5, 2.7, 0.9, side * 9.8, 1.55, -6, "primary", "Brick", true)
	box(gate, "WallCoping" .. side, 13.5, 0.25, 1.2, side * 9.8, 2.95, -6, SLATE, "Slate", true)
	box(gate, "ArchPillar" .. side, 0.8, 5.4, 1.15, side * 3.1, 2.9, -6, IRON, "Metal", true)
	box(gate, "ArchShoulder" .. side, 1.7, 0.55, 1, side * 2.1, 5.6, -6, IRON, "Metal", true)
	box(gate, "Chain" .. side, 0.16, 1.45, 0.16, side * 2.1, 4.56, -6.4, IRON, "Metal")
	add(
		gate,
		"HangingLantern" .. side,
		"Ball",
		{ 0.77, 0.89, 0.77 },
		side * 2.1,
		3.75,
		-6.4,
		"accent",
		"Neon",
		false,
		true
	)
end
box(gate, "ArchKeystone", 2.7, 0.62, 1.02, 0, 6.02, -6, IRON, "Metal", true)
box(tower, "WatchtowerStone", 7.8, 10.6, 7.4, -12, 5.51, 11, "primary", "Brick", true)
box(tower, "WatchDeck", 9.1, 0.55, 8.9, -12, 11.08, 11, WOOD, "WoodPlanks", true)
for _, x in { -1, 1 } do
	for _, z in { -1, 1 } do
		box(
			tower,
			"WatchPost" .. x .. "_" .. z,
			0.44,
			3.6,
			0.44,
			-12 + 3.65 * x,
			13.1,
			11 + 3.5 * z,
			IRON,
			"Metal",
			true
		)
	end
end
add(tower, "WatchLamp", "Ball", { 2, 2.2, 2 }, -12, 13.4, 11, "accent", "Neon", false, true)
gable(tower, "Watchtower", 9.7, 9.5, 3.2, -12, 14.86, 11, IRON)

local hq = {}
hall(hq, "WakeHall", 21, 17, 11.3, -3, 14)
for i = 1, 3 do
	local z = 8.2 + (i - 1) * 5.5
	for _, side in { -1, 1 } do
		local x = -3 + side * 11.25
		box(hq, "Buttress" .. side .. "_" .. i, 2, 7.6, 1.25, x, 4.02, z, SLATE, "Slate", true)
		wedge(hq, "ButtressSlope" .. side .. "_" .. i, 2, 2, 1.25, x, 8.82, z, SLATE, "Slate", side * math.pi / 2, true)
	end
end
for i = 1, 3 do
	local x = -3 + (i - 2) * 5.4
	box(hq, "WindowFrame" .. i, 3.1, 4.3, 0.25, x, 7.6, 5.28, IRON, "Metal")
	for j, rgb in { BLUE, AMBER, ROSE } do
		box(
			hq,
			"WindowPane" .. i .. "_" .. j,
			0.7,
			if j == 2 then 3.8 else 2.75,
			0.13,
			x + (j - 2) * 0.9,
			7.45,
			5.06,
			rgb,
			"Neon"
		)
	end
end
box(hq, "SpireShaft", 4.4, 8.0, 4.4, -3, 20.2, 14, SLATE, "Slate", true)
for _, x in { -1, 1 } do
	for _, z in { -1, 1 } do
		box(hq, "LanternCage" .. x .. "_" .. z, 0.32, 3.4, 0.32, -3 + x * 1.55, 25.8, 14 + z * 1.55, IRON, "Metal")
	end
end
add(hq, "SpireLantern", "Ball", { 2.9, 2.9, 2.9 }, -3, 25.8, 14, "accent", "Neon", false, true)
box(hq, "SpireCap", 4.25, 0.53, 4.25, -3, 27.72, 14, IRON, "Metal", true)
box(hq, "CrownSocket", 3.8, 0.24, 3.8, -3, 28.11, 14, "accent", "Metal")
for i = 1, 8 do
	local a = i * TAU / 8
	add(
		hq,
		"CrownRim" .. i,
		"Block",
		{ 1.11, 0.27, 0.32 },
		-3 + 1.45 * math.cos(a),
		28.38,
		14 + 1.45 * math.sin(a),
		IRON,
		"Metal",
		false,
		false,
		math.atan2(math.cos(a), math.sin(a))
	)
end

box(hq, "BellTowerShaft", 5.2, 11.5, 5.2, 11.5, 6, 19, "primary", "Brick", true)
for _, x in { -1, 1 } do
	for _, z in { -1, 1 } do
		box(hq, "BellTowerBeam" .. x .. "_" .. z, 0.45, 4.1, 0.45, 11.5 + x * 2.05, 13.78, 19 + z * 2.05, IRON, "Metal")
	end
end
add(hq, "HallBell", "Ball", { 2, 2.3, 2 }, 11.5, 12.9, 19, { 168, 132, 77 }, "Metal")
gable(hq, "BellTower", 6.8, 6.8, 3, 11.5, 15.85, 19, IRON)

return {
	groups = {
		{ id = "wake_camp", stage = 1, parts = camp },
		{ id = "vigil_hut", stage = 2, remove = { "wake_camp" }, parts = outpost },
		{ id = "wake_chapel", stage = 3, remove = { "vigil_hut" }, parts = chapel },
		{ id = "wake_graveyard", stage = 3, parts = graveyard },
		{ id = "cemetery_gate", stage = 4, parts = gate },
		{ id = "lantern_watchtower", stage = 4, remove = { "wake_chapel" }, parts = tower },
		{ id = "lantern_wake_hall", stage = 5, remove = { "lantern_watchtower" }, parts = hq },
	},
	fx = {
		{ part = "CampEmber", kind = "flicker" },
		{ part = "HangingLantern-1", kind = "sway" },
		{ part = "HangingLantern1", kind = "sway" },
		{ part = "SpireLantern", kind = "sway" },
	},
}
