--!nonstrict
-- The Gilded Oath, from the bridge (local -Z):
-- 1. A blue-and-gold pavilion, oath banner, small campfire and sword set in a stone.
-- 2. A timber lodge beside three round archery targets and an outdoor round table.
-- 3. A thatched stone great hall, stable, two market stalls and a fountain.
-- 4. A square keep with battlements and a gate in its banner-lined curtain wall.
-- 5. The Gilded Hall, four gilded spires, a drawbridge gate and a hovering crest.
local GOLD = { 213, 162, 63 }
local BLUE = { 50, 77, 148 }
local STONE = { 122, 127, 145 }
local SHADOW = { 76, 84, 118 }
local TIMBER = { 110, 80, 57 }
local THATCH = { 166, 127, 67 }
local CREAM = { 217, 198, 151 }
local WATER = { 94, 166, 220 }
local TAU = 2 * math.pi

local function put(parts, n, shape, size, x, y, z, color, material, solid, glow, yaw)
	table.insert(parts, {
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
local function block(p, n, sx, sy, sz, x, y, z, color, material, solid)
	put(p, n, "Block", { sx, sy, sz }, x, y, z, color, material, solid)
end
local function wedge(p, n, sx, sy, sz, x, y, z, color, material, yaw, solid)
	put(p, n, "Wedge", { sx, sy, sz }, x, y, z, color, material, solid, false, yaw)
end
local function roof(p, prefix, x, top, z, w, d, rise, color, material, solid)
	wedge(p, prefix .. "FrontRoof", w, rise, d / 2, x, top + rise / 2, z - d / 4, color, material, 0, solid)
	wedge(p, prefix .. "BackRoof", w, rise, d / 2, x, top + rise / 2, z + d / 4, color, material, math.pi, solid)
end
local function banner(p, prefix, x, y, z, width, height)
	block(p, prefix .. "Crossbar", width + 0.45, 0.16, 0.23, x, y + height / 2, z, GOLD, "Metal")
	block(p, prefix .. "Cloth", width, height, 0.12, x, y, z, "primary", "Fabric")
	block(p, prefix .. "Stripe", width * 0.2, height * 0.73, 0.045, x, y - 0.10, z - 0.074, "accent", "Fabric")
	block(p, prefix .. "Hem", width, 0.15, 0.15, x, y - height / 2, z, GOLD, "Fabric")
end
local function roundBands(p, prefix, x, y, z, radius, thick, color, material, solid)
	for i = -3, 3 do
		local step = radius * 2 / 7
		local edge = (math.abs(i) + 0.5) * step
		local chord = 2 * math.sqrt(radius ^ 2 - math.min(radius * radius, edge * edge - 0.09 * radius ^ 2))
		block(p, prefix .. i, step + 0.02, thick, chord, x + i * step, y, z, color, material, solid)
	end
end
local function walls(p, name, x, z, w, d, h, tint, material)
	block(p, name .. "Floor", w + 1.4, 0.4, d + 1.4, x, 0.61, z, STONE, "Slate", true)
	for _, side in { -1, 1 } do
		block(p, name .. "Side" .. side, 0.7, h, d, x + side * w / 2, 0.81 + h / 2, z, tint, material, true)
		local panel = (w - 4) / 2
		block(
			p,
			name .. "Front" .. side,
			panel,
			h,
			0.68,
			x + side * (2 + panel / 2),
			0.81 + h / 2,
			z - d / 2,
			tint,
			material,
			true
		)
	end
	block(p, name .. "Rear", w, h, 0.7, x, 0.81 + h / 2, z + d / 2, tint, material, true)
	block(p, name .. "DoorHead", 4.2, h - 3.4, 0.72, x, 0.81 + 3.4 + (h - 3.4) / 2, z - d / 2, SHADOW, "Slate", true)
end

local camp = {}
block(camp, "PavilionMat", 8.5, 0.18, 7.5, -3.7, 0.34, 5.5, "primary", "Fabric")
for _, a in { -1, 1 } do
	for _, b in { -1, 1 } do
		block(
			camp,
			"PavilionPole" .. a .. "_" .. b,
			0.31,
			3.5,
			0.31,
			-3.7 + a * 3.45,
			1.97,
			5.5 + b * 2.85,
			TIMBER,
			"Wood",
			true
		)
	end
end
roof(camp, "Pavilion", -3.7, 3.64, 5.5, 8.6, 7.4, 1.85, "primary", "Fabric", false)
block(camp, "PavilionRidgeTrim", 8.1, 0.13, 0.23, -3.7, 5.47, 5.5, "accent", "Fabric")
block(camp, "OathBannerPole", 0.28, 6.2, 0.28, 4.7, 3.28, 5.5, GOLD, "Metal", true)
banner(camp, "PavilionBanner", 4.7, 4.7, 5.35, 1.8, 2.1)
for i = 1, 3 do
	local a = i * TAU / 3
	put(
		camp,
		"CampRock" .. i,
		"Ball",
		{ 0.68, 0.38, 0.68 },
		5.2 + math.cos(a) * 1.2,
		0.32,
		-3.7 + math.sin(a) * 1.2,
		STONE,
		"Slate"
	)
end
put(camp, "OathCampfire", "Ball", { 1.2, 0.9, 1.24 }, 5.2, 0.61, -3.7, GOLD, "Neon", false, true)
wedge(camp, "OathStone", 2.6, 1.6, 2.3, 8.7, 1.01, 5.1, STONE, "Slate", math.pi, true)
block(camp, "StoneBlade", 0.31, 1.38, 0.12, 8.7, 1.68, 5.28, { 181, 192, 213 }, "Metal")
block(camp, "StoneGuard", 0.83, 0.16, 0.27, 8.7, 2.39, 5.28, "accent", "Metal")
block(camp, "StoneHilt", 0.21, 0.47, 0.2, 8.7, 2.65, 5.28, BLUE, "Metal")

local lodge = {}
walls(lodge, "TimberLodge", -4.1, 10.8, 12.7, 10.5, 5.35, TIMBER, "WoodPlanks")
roof(lodge, "TimberLodge", -4.1, 6.16, 10.8, 15.1, 12.5, 2.8, "primary", "WoodPlanks", true)
banner(lodge, "LodgeBanner", -8.5, 4.55, 5.18, 1.55, 2.3)
for i = 1, 3 do
	local px = 6.5 + (i - 1) * 4.1
	block(lodge, "TargetStand" .. i, 0.27, 3.4, 0.29, px, 1.85, 12.7, TIMBER, "Wood", true)
	for j, rgb in { CREAM, BLUE, GOLD } do
		local dia = 2.65 - (j - 1) * 0.74
		put(
			lodge,
			"TargetRing" .. i .. "_" .. j,
			"Cylinder",
			{ 0.12, dia, dia },
			px,
			3.1,
			12.64 - j * 0.065,
			rgb,
			"Wood",
			false,
			false,
			math.pi / 2
		)
	end
end
block(lodge, "RoundTableFoot", 0.77, 1.5, 0.77, -10.6, 1.0, -4, TIMBER, "Wood", true)
roundBands(lodge, "RoundTable", -10.6, 1.91, -4, 2.55, 0.23, TIMBER, "WoodPlanks", true)
for i = 1, 4 do
	local a = i * TAU / 4
	block(
		lodge,
		"CouncilStool" .. i,
		1.27,
		0.87,
		1.27,
		-10.6 + 3.35 * math.cos(a),
		0.69,
		-4 + 3.35 * math.sin(a),
		TIMBER,
		"Wood",
		true
	)
end

local settlement, fountain = {}, {}
walls(settlement, "GreatHall", -3, 14.5, 15.4, 12.5, 7.25, STONE, "Brick")
roof(settlement, "GreatHall", -3, 8.06, 14.5, 17.5, 14, 3.5, THATCH, "Sand", true)
banner(settlement, "GreatHallBanner", -8, 5.8, 7.85, 1.7, 2.1)
for _, x in { -1, 1 } do
	for _, z in { -1, 1 } do
		block(
			settlement,
			"StablePost" .. x .. "_" .. z,
			0.65,
			4.2,
			0.65,
			14.2 + 3 * x,
			2.33,
			13.3 + 3.15 * z,
			TIMBER,
			"Wood",
			true
		)
	end
end
block(settlement, "StableBack", 6.3, 2.75, 0.43, 14.2, 1.69, 16.15, TIMBER, "WoodPlanks", true)
block(settlement, "StableHay", 1.65, 0.77, 1.44, 16.01, 0.76, 15.2, THATCH, "Sand", true)
roof(settlement, "Stable", 14.2, 4.45, 13.3, 7.5, 7.9, 1.75, THATCH, "Sand", true)
for i = 1, 2 do
	local px = 10 + i * 4.55
	block(settlement, "MarketCounter" .. i, 3.6, 1.45, 1.6, px, 1.03, 0.2, TIMBER, "WoodPlanks", true)
	for _, side in { -1, 1 } do
		block(
			settlement,
			"MarketPost" .. i .. "_" .. side,
			0.2,
			3.3,
			0.2,
			px + side * 1.65,
			1.88,
			0.61,
			TIMBER,
			"Wood",
			true
		)
	end
	wedge(
		settlement,
		"MarketAwning" .. i,
		4,
		0.8,
		2.9,
		px,
		3.8,
		0.2,
		if i == 1 then "primary" else "accent",
		"Fabric",
		0,
		false
	)
end
roundBands(fountain, "FountainBasin", -9.2, 0.78, -3.7, 3.2, 0.62, STONE, "Slate", true)
roundBands(fountain, "WaterDisk", -9.2, 1.12, -3.7, 2.64, 0.07, WATER, "Glass", false)
block(fountain, "FountainStem", 0.66, 1.58, 0.66, -9.2, 1.9, -3.7, STONE, "Slate")
put(fountain, "FountainDrop", "Ball", { 0.63, 0.87, 0.63 }, -9.2, 2.94, -3.7, WATER, "Glass")

local keep, curtain = {}, {}
block(keep, "KeepTower", 10, 11.5, 10, -4.7, 6.0, 12.8, STONE, "Brick", true)
block(keep, "KeepCap", 11, 0.65, 11, -4.7, 12.05, 12.8, SHADOW, "Slate", true)
for i = 1, 4 do
	local pos = -3.95 + (i - 1) * 2.63
	for _, side in { -1, 1 } do
		block(
			keep,
			"KeepBattlementX" .. i .. "_" .. side,
			1.25,
			1.12,
			0.82,
			-4.7 + pos,
			12.93,
			12.8 + side * 4.96,
			STONE,
			"Brick",
			true
		)
		block(
			keep,
			"KeepBattlementZ" .. i .. "_" .. side,
			0.82,
			1.12,
			1.25,
			-4.7 + side * 4.96,
			12.93,
			12.8 + pos,
			STONE,
			"Brick",
			true
		)
	end
end
banner(keep, "KeepBanner", -4.7, 9.1, 7.63, 2.05, 3.3)
for _, side in { -1, 1 } do
	block(curtain, "CurtainWall" .. side, 12, 3.6, 0.85, side * 10, 2.01, 2.2, STONE, "Brick", true)
	for i = 1, 3 do
		local x = side * (4.05 + (i - 1) * 5.7)
		block(curtain, "CurtainPost" .. side .. "_" .. i, 1.3, 5.4, 1.32, x, 2.9, 2.18, SHADOW, "Slate", true)
		banner(curtain, "CurtainBanner" .. side .. "_" .. i, x, 4.6, 1.44, 1, 1.68)
	end
end
block(curtain, "CurtainGateHead", 7.9, 1.3, 1.02, 0, 5.35, 2.18, STONE, "Brick", true)
block(curtain, "CurtainGateCrest", 2.1, 0.61, 0.18, 0, 5.45, 1.56, "accent", "Metal")

local castle = {}
walls(castle, "GildedHall", 1.5, 15.2, 18.8, 15.6, 10.2, STONE, "Brick")
roof(castle, "GildedHall", 1.5, 11.01, 15.2, 21, 17.8, 4.1, BLUE, "Slate", true)
block(castle, "DrawbridgeDeck", 4.4, 0.23, 5.8, 1.5, 0.66, 4.9, TIMBER, "WoodPlanks", true)
for _, side in { -1, 1 } do
	local x = 1.5 + side * 2.15
	block(castle, "DrawbridgeRail" .. side, 0.15, 0.5, 5.7, x, 1.0, 4.9, GOLD, "Metal", true)
	block(castle, "GateJamb" .. side, 0.4, 4.6, 0.55, x, 3.09, 7.05, SHADOW, "Slate", true)
	banner(castle, "HallHeroBanner" .. side, 1.5 + side * 5.2, 7.6, 7.01, 2.1, 3.75)
end
block(castle, "GateGlyph", 2.7, 0.73, 0.2, 1.5, 5.5, 6.99, "accent", "Metal")
for i, v in { { -9.5, 7.1 }, { 12.6, 7.1 }, { -9.5, 23.1 }, { 12.6, 23.1 } } do
	local x, z = v[1], v[2]
	local high = if i == 3 then 18.2 else 16.1
	local n = "GildedSpire" .. i
	block(castle, n .. "Shaft", 5.1, high, 5.1, x, 0.35 + high / 2, z, SHADOW, "Brick", true)
	block(castle, n .. "Collar", 5.7, 0.55, 5.7, x, high + 0.58, z, GOLD, "Metal", true)
	for tier = 1, 5 do
		local width = 5.15 - (tier - 1) * 0.92
		block(
			castle,
			n .. "Gilding" .. tier,
			width,
			1.29,
			width,
			x,
			high + 1.47 + (tier - 1) * 1.28,
			z,
			if tier % 2 == 0 then "accent" else GOLD,
			"Metal",
			true
		)
	end
	if i == 3 then
		block(castle, n .. "Platform", 3.45, 0.29, 3.45, x, high + 7.35, z, GOLD, "Metal", true)
		block(castle, "CrownSocket", 3.3, 0.19, 3.3, x, high + 7.59, z, "accent", "Metal")
		for rim = 1, 8 do
			local angle = (rim - 1) * TAU / 8
			put(
				castle,
				"CrownRim" .. rim,
				"Block",
				{ 1.07, 0.24, 0.28 },
				x + math.cos(angle) * 1.34,
				high + 7.79,
				z + math.sin(angle) * 1.34,
				BLUE,
				"Metal",
				false,
				false,
				math.atan2(math.cos(angle), math.sin(angle))
			)
		end
	else
		put(castle, n .. "Finial", "Ball", { 0.69, 0.9, 0.69 }, x, high + 7.02, z, "accent", "Neon")
	end
end
put(castle, "GoldenCrest", "Ball", { 3, 3, 3 }, 1.5, 19.1, 14.5, GOLD, "Neon", false, true)

return {
	groups = {
		{ id = "oath_pavilion", stage = 1, parts = camp },
		{ id = "gilded_lodge", stage = 2, remove = { "oath_pavilion" }, parts = lodge },
		{ id = "oath_great_hall", stage = 3, remove = { "gilded_lodge" }, parts = settlement },
		{ id = "oath_fountain", stage = 3, parts = fountain },
		{ id = "oath_keep", stage = 4, remove = { "oath_great_hall" }, parts = keep },
		{ id = "oath_curtain_wall", stage = 4, parts = curtain },
		{ id = "gilded_hall", stage = 5, remove = { "oath_keep", "oath_curtain_wall" }, parts = castle },
	},
	fx = {
		{ part = "OathCampfire", kind = "flicker" },
		{ part = "PavilionBannerCloth", kind = "sway" },
		{ part = "FountainDrop", kind = "bob" },
		{ part = "GoldenCrest", kind = "bob" },
	},
}
