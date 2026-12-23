--!nonstrict
-- Toon Brigade, viewed from the bridge (local -Z):
-- 1. A striped umbrella, crooked first-stage sign, stacked cardboard and balloons.
-- 2. A curtain platform with a spotlight pole and colored bunting across the front.
-- 3. A theatre marquee, ticket booth, candy fence and oversized lollipop.
-- 4. A striped big top, a compact ferris wheel and a popcorn cart.
-- 5. The studio dome, huge star, twin spotlights and hand-print premiere walk.
local RED = { 235, 69, 73 }
local BLUE = { 74, 171, 240 }
local CREAM = { 250, 228, 180 }
local CARD = { 201, 147, 100 }
local PURPLE = { 104, 64, 139 }
local STEEL = { 67, 87, 134 }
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

local camp = {}
box(camp, "UmbrellaPole", -4.9, 2.38, 4, 0.31, 4.34, 0.31, BLUE, "Metal", true)
for i = 1, 6 do
	local a = i * TAU / 6
	wedge(
		camp,
		"UmbrellaStripe" .. i,
		-4.9 + 0.96 * math.cos(a),
		4.61,
		4 + 0.96 * math.sin(a),
		1.94,
		0.9,
		3.07,
		if i % 2 == 0 then "primary" else CREAM,
		"Fabric",
		math.atan2(math.cos(a), math.sin(a))
	)
end
ball(camp, "UmbrellaFinial", -4.9, 5.06, 4, 0.57, 0.61, 0.57, "accent", "SmoothPlastic")
add(camp, "StageOneBoard", "Block", 3.1, 2.45, 1.8, 2.2, 1.1, 0.18, "primary", "Wood", false, false, -0.25)
box(camp, "StageOneStake", 3.15, 1.24, 1.8, 0.26, 2.2, 0.27, CARD, "Wood", true)
box(camp, "StageOneNumeral", 3.1, 2.48, 1.68, 0.18, 0.72, 0.09, "accent", "SmoothPlastic")
box(camp, "StageOneFoot", 3.1, 2.16, 1.68, 0.57, 0.13, 0.09, "accent", "SmoothPlastic")
for i, v in { { 4.1, 0.9, 5.5 }, { 6.2, 0.9, 5.6 }, { 5.15, 2.56, 5.75 } } do
	box(camp, "CardboardFort" .. i, v[1], v[2], v[3], 2.02, 1.64, 1.76, CARD, "Wood", true)
	box(camp, "PackingTape" .. i, v[1], v[2] + 0.14, v[3] - 0.94, 0.39, 1.21, 0.09, CREAM, "Fabric")
end
for i, v in { { 6.2, 6.05, 5.9 }, { 7.2, 5.35, 6.3 } } do
	ball(
		camp,
		"CampBalloon" .. i,
		v[1],
		v[2],
		v[3],
		1.16,
		1.59,
		1.16,
		if i == 1 then BLUE else "accent",
		"SmoothPlastic"
	)
	box(camp, "BalloonString" .. i, v[1], (v[2] + 2) / 2, v[3], 0.072, v[2] - 2, 0.072, STEEL, "Metal")
end

local platform = {}
box(platform, "StagePlatform", 0, 0.62, 9.2, 17, 0.84, 10.1, "primary", "WoodPlanks", true)
for i = 1, 3 do
	box(platform, "StageStep" .. i, 0, 0.16 * i + 0.12, 3 + i * 0.45, 4.6, 0.28, 0.52, BLUE, "WoodPlanks", true)
end
for _, side in { -1, 1 } do
	box(platform, "CurtainPost" .. side, side * 7.9, 4.59, 5.4, 0.54, 7.35, 0.52, PURPLE, "Wood", true)
	for i = 1, 4 do
		box(
			platform,
			"CurtainFold" .. side .. "_" .. i,
			side * (4.8 + i * 0.73),
			4.8,
			5.45,
			0.71,
			6.91,
			0.48,
			if i % 2 == 0 then "primary" else RED,
			"Fabric"
		)
	end
end
box(platform, "StageTopBeam", 0, 8.34, 5.4, 16.9, 0.41, 0.58, BLUE, "Wood", true)
for i = 1, 9 do
	wedge(
		platform,
		"Bunting" .. i,
		-7.3 + (i - 1) * 1.82,
		7.64 + math.abs(5 - i) * 0.085,
		5.05,
		1.21,
		0.89,
		0.29,
		if i % 3 == 0 then BLUE elseif i % 3 == 1 then "accent" else "primary",
		"Fabric",
		math.pi
	)
end
box(platform, "SpotlightStand", -10.6, 3.36, 3.6, 0.36, 6.41, 0.36, STEEL, "Metal", true)
ball(platform, "SpotlightLens", -10.6, 6.53, 3.35, 1.14, 1.14, 0.78, "accent", "Neon", true)

local theatre = {}
box(theatre, "TheatreHouse", -2.6, 5.3, 12.9, 17.1, 9.8, 12.9, "primary", "Brick", true)
box(theatre, "TheatreCoping", -2.6, 10.31, 12.9, 17.75, 0.51, 13.5, PURPLE, "Wood", true)
box(theatre, "MarqueeBoard", -2.6, 7.54, 6.02, 15.1, 2.71, 0.63, STEEL, "Wood")
box(theatre, "MarqueeBand", -2.6, 7.54, 5.62, 13.8, 1.54, 0.17, "accent", "Neon")
for i = 1, 8 do
	ball(theatre, "MarqueeBulb" .. i, -8.9 + (i - 1) * 1.8, 8.48, 5.52, 0.38, 0.38, 0.35, CREAM, "Neon")
end
box(theatre, "ArtDecoDoor", -2.6, 2.93, 6.32, 4.3, 5, 0.24, BLUE, "Wood")
box(theatre, "TicketBooth", 9.8, 2.55, 8.1, 3.9, 4.5, 3.5, RED, "WoodPlanks", true)
box(theatre, "TicketGlass", 9.8, 3.2, 6.27, 2.44, 1.38, 0.13, BLUE, "Glass")
box(theatre, "TicketRoof", 9.8, 4.92, 8.1, 5.1, 0.42, 4.19, "accent", "Wood", true)
for i = 1, 9 do
	box(
		theatre,
		"CandyPicket" .. i,
		6 + i * 1.27,
		1.29,
		0.15,
		0.32,
		2.21,
		0.35,
		if i % 2 == 0 then CREAM else RED,
		"Wood",
		true
	)
end
box(theatre, "CandyRail", 12.3, 1.63, 0.15, 12.3, 0.2, 0.28, CREAM, "Wood", true)
box(theatre, "LollipopStem", -15.2, 3.97, 7.4, 0.5, 7.59, 0.5, CREAM, "Wood", true)
for i, color in { RED, CREAM, BLUE } do
	faceDisc(
		theatre,
		"LollipopColor" .. i,
		-15.2,
		8.15,
		7.4 - i * 0.15,
		6.0 - (i - 1) * 1.65,
		0.2,
		color,
		"SmoothPlastic"
	)
end

local carnival, fx = {}, {
	{ part = "CampBalloon1", kind = "bob" },
	{ part = "CampBalloon2", kind = "bob" },
}
for i = 1, 12 do
	local a = (i - 1) * TAU / 12
	local color = if i % 2 == 0 then CREAM else "primary"
	add(
		carnival,
		"BigTopWall" .. i,
		"Block",
		-5 + 8 * math.cos(a),
		2.35,
		12 + 8 * math.sin(a),
		4.25,
		4.39,
		0.23,
		color,
		"Fabric",
		false,
		false,
		math.atan2(math.cos(a), math.sin(a))
	)
	wedge(
		carnival,
		"BigTopCanvas" .. i,
		-5 + 4.1 * math.cos(a),
		6.81,
		12 + 4.1 * math.sin(a),
		4.45,
		4.44,
		8.3,
		color,
		"Fabric",
		math.atan2(-math.cos(a), -math.sin(a))
	)
end
box(carnival, "BigTopFlagPost", -5, 10.1, 12, 0.28, 2.92, 0.28, STEEL, "Wood")
wedge(carnival, "BigTopFlag", -3.81, 10.79, 12, 2.19, 0.99, 0.15, "accent", "Fabric")
box(carnival, "WheelStandLeft", 13, 3.2, 11.1, 0.58, 6.0, 0.74, STEEL, "Metal", true)
box(carnival, "WheelStandRight", 15, 3.2, 11.1, 0.58, 6.0, 0.74, STEEL, "Metal", true)
local wheelPivot = { x = 14, y = 7.65, z = 11.1 }
for i = 1, 16 do
	local a = (i - 1) * TAU / 16
	local name = "WheelRim" .. i
	ball(
		carnival,
		name,
		wheelPivot.x + 4.64 * math.cos(a),
		wheelPivot.y + 4.64 * math.sin(a),
		wheelPivot.z,
		1.99,
		1.99,
		0.4,
		STEEL,
		"Metal"
	)
	table.insert(fx, { part = name, kind = "spin", pivot = wheelPivot, axis = "z" })
	if i % 2 == 1 then
		local seat = "WheelCabin" .. i
		box(
			carnival,
			seat,
			wheelPivot.x + 4.64 * math.cos(a),
			wheelPivot.y + 4.64 * math.sin(a),
			10.66,
			0.83,
			0.91,
			0.67,
			if i % 4 == 1 then BLUE else "accent",
			"SmoothPlastic"
		)
		table.insert(fx, { part = seat, kind = "spin", pivot = wheelPivot, axis = "z" })
	end
end
faceDisc(carnival, "WheelHub", 14, 7.65, 11.11, 2, 0.65, "accent", "Metal")
box(carnival, "PopcornCart", 12.7, 1.45, -3, 3.9, 2.19, 2.14, RED, "WoodPlanks", true)
box(carnival, "PopcornHood", 12.7, 2.75, -3, 4.15, 0.4, 2.6, CREAM, "Wood", true)
for _, side in { -1, 1 } do
	faceDisc(carnival, "CartWheel" .. side, 12.7 + side * 1.27, 0.88, -4.12, 1.24, 0.21, STEEL, "Metal")
end

local studio = {}
box(studio, "StudioPlinth", 0, 0.56, 14.1, 26, 0.7, 19.1, PURPLE, "Slate", true)
ball(studio, "StudioDome", 0, 6.65, 14.1, 24.4, 11.6, 17.7, "primary", "SmoothPlastic")
box(studio, "StudioEntry", 0, 2.35, 5.35, 7.1, 4.1, 1.4, BLUE, "Wood", true)
box(studio, "StudioRoofDeck", 0, 12.62, 14.1, 12.1, 0.62, 10.7, PURPLE, "Wood", true)
local starPivot = { x = -3.3, y = 15.04, z = 11.8 }
ball(studio, "StudioStar", starPivot.x, starPivot.y, starPivot.z, 3.19, 2.3, 3.19, "accent", "Neon", true)
table.insert(fx, { part = "StudioStar", kind = "spin", pivot = starPivot })
for i = 1, 5 do
	local a = (i - 1) * TAU / 5
	local name = "StudioStarPoint" .. i
	wedge(
		studio,
		name,
		starPivot.x + 2 * math.cos(a),
		starPivot.y,
		starPivot.z + 2 * math.sin(a),
		1.35,
		1.95,
		2.78,
		"accent",
		"Neon",
		math.atan2(-math.cos(a), -math.sin(a))
	)
	table.insert(fx, { part = name, kind = "spin", pivot = starPivot })
end
box(studio, "CrownRooftopTower", 4.2, 14.8, 15.8, 4.9, 4.11, 4.8, BLUE, "Wood", true)
cradle(studio, 4.2, 17.05, 15.8, PURPLE)
for _, side in { -1, 1 } do
	box(studio, "SearchlightBase" .. side, side * 11.5, 1.33, 3.7, 1.31, 2.24, 1.31, STEEL, "Metal", true)
	ball(studio, "Searchlight" .. side, side * 11.5, 2.55, 3.7, 1.65, 1.3, 1.6, "accent", "Neon", true)
	local beam = "SearchlightBeam" .. side
	wedge(studio, beam, side * 11.5, 4.14, 5.3, 0.72, 2.9, 3.69, "accent", "Neon", 0)
	table.insert(fx, { part = beam, kind = "sway" })
end
for i = 1, 4 do
	local z = -11 + i * 3.25
	box(studio, "PremiereTile" .. i, 0, 0.76, z, 4.3, 0.21, 3.05, BLUE, "Slate")
	box(studio, "HandPalm" .. i, 0, 0.9, z + 0.35, 1.05, 0.06, 0.89, CREAM, "SmoothPlastic")
	for j = 1, 4 do
		box(
			studio,
			"HandFinger" .. i .. "_" .. j,
			-0.44 + j * 0.2,
			0.91,
			z - 0.2,
			0.13,
			0.06,
			0.62 - math.abs(j - 2.5) * 0.11,
			CREAM,
			"SmoothPlastic"
		)
	end
	box(studio, "HandThumb" .. i, -0.58, 0.92, z + 0.42, 0.29, 0.06, 0.25, CREAM, "SmoothPlastic")
end

return {
	groups = {
		{ id = "toon_camp", stage = 1, parts = camp },
		{ id = "toon_platform", stage = 2, remove = { "toon_camp" }, parts = platform },
		{ id = "toon_theatre", stage = 3, remove = { "toon_platform" }, parts = theatre },
		{ id = "toon_carnival", stage = 4, remove = { "toon_theatre" }, parts = carnival },
		{ id = "toon_studio", stage = 5, remove = { "toon_carnival" }, parts = studio },
	},
	fx = fx,
}
