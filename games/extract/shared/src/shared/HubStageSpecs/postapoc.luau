--!nonstrict
-- Rust Caravan, from the bridge (local -Z):
-- 1. A broken wagon, tarp lean-to, campfire and stack of old tires.
-- 2. Three repaired wagons circle the yard with water drums and a scrap lookout.
-- 3. A sheet-metal gate, anvil workshop and plank rope bridges over the yard.
-- 4. A high lookout, segmented spiked barricades, fuel depot and rag flags.
-- 5. A container fortress with a broad gate, water tower and wind turbine.
local RUST = { 157, 85, 50 }
local DUST = { 178, 144, 101 }
local SCRAP = { 100, 100, 96 }
local IRON = { 58, 62, 65 }
local TAR = { 43, 45, 50 }
local BLUE = { 82, 124, 133 }
local CLOTH = { 123, 108, 78 }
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

local function wagon(p, n, x, z, worn)
	box(p, n .. "Bed", x, 1.78, z, 4.45, 0.69, 6.0, "primary", "WoodPlanks", true)
	box(p, n .. "Draft", x, 1.29, z - 3.88, 0.28, 0.34, 2.13, SCRAP, "Metal")
	for _, k in { -1, 1 } do
		box(p, n .. "Rail" .. k, x + k * 1.99, 2.43, z, 0.25, 0.86, 5.76, RUST, "Wood", true)
		for _, i in { -1, 1 } do
			local y = if worn and k == -1 and i == -1 then 0.87 else 1.08
			add(
				p,
				n .. "Wheel" .. k .. "_" .. i,
				"Cylinder",
				x + k * 2.26,
				y,
				z + i * 1.95,
				0.43,
				1.66,
				1.66,
				TAR,
				"Metal",
				true
			)
		end
	end
end
local function drum(p, n, x, z, c)
	box(p, n, x, 1.24, z, 1.54, 2.03, 1.54, c, "Metal", true)
	box(p, n .. "Band", x, 1.57, z, 1.65, 0.22, 1.65, SCRAP, "Metal")
end
local function lamp(p, n, x, y, z, lit)
	ball(p, n, x, y, z, 0.84, 0.81, 0.84, "accent", "Neon", lit)
end
local function sheetFence(p, n, z, left, count, step, height)
	for i = 1, count do
		local x = left + (i - 1) * step
		local t = height + (i % 3 - 1) * 0.36
		box(
			p,
			n .. "Sheet" .. i,
			x,
			t / 2 + 0.22,
			z,
			step + 0.04,
			t,
			0.36,
			if i % 2 == 0 then RUST else SCRAP,
			"Metal",
			true
		)
	end
end

local camp = {}
wagon(camp, "WreckedWagon", -5.3, 5.9, true)
wedge(camp, "TarpLeanTo", 3.51, 2.27, 6, 6.4, 4.08, 5.3, CLOTH, "Fabric", math.pi / 2)
box(camp, "TarpPole", 5.63, 2.13, 4.02, 0.28, 3.77, 0.32, SCRAP, "Metal", true)
for i = 1, 4 do
	local a = i * TAU / 4
	ball(
		camp,
		"HearthRock" .. i,
		3.17 + 1.22 * math.cos(a),
		0.37,
		-3.13 + 1.22 * math.sin(a),
		0.75,
		0.41,
		0.75,
		SCRAP,
		"Slate"
	)
end
lamp(camp, "CampFire", 3.17, 0.75, -3.13, true)
for i = 1, 3 do
	add(
		camp,
		"TireStack" .. i,
		"Cylinder",
		7.1,
		0.68 + (i - 1) * 0.66,
		3.42,
		0.62,
		1.3,
		1.3,
		if i % 2 == 0 then IRON else TAR,
		"SmoothPlastic"
	)
end

local caravan = {}
for i, v in { { -9, 6.9 }, { 8.83, 6.9 }, { 0, 15.3 } } do
	wagon(caravan, "CircleWagon" .. i, v[1], v[2], false)
	box(caravan, "WagonCanopy" .. i, v[1], 3.01, v[2], 4.26, 0.3, 5.4, if i == 3 then "accent" else CLOTH, "Fabric")
end
for i = 1, 4 do
	drum(caravan, "WaterDrum" .. i, 8.15 + (i - 1) * 1.92, -3.12, BLUE)
end
for _, x in { -1, 1 } do
	for _, z in { -1, 1 } do
		box(
			caravan,
			"LookoutScrapLeg" .. x .. "_" .. z,
			-13.4 + x * 1.27,
			2.48,
			10.8 + z * 1.22,
			0.36,
			4.49,
			0.34,
			RUST,
			"Metal",
			true
		)
	end
end
box(caravan, "ScrapLookout", -13.4, 4.86, 10.8, 3.55, 0.44, 3.58, SCRAP, "DiamondPlate", true)
lamp(caravan, "LookoutWarning", -13.4, 5.48, 10.8, false)

local workshop, outerGate = {}, {}
for _, side in { -1, 1 } do
	sheetFence(outerGate, "GateWall" .. side, -0.75, if side == -1 then -16.5 else 5.5, 5, 2.72, 2.71)
	box(outerGate, "GateJamb" .. side, side * 3.68, 2.54, -0.78, 0.8, 4.6, 1.02, IRON, "Metal", true)
end
box(outerGate, "ScrapGateHeader", 0, 4.83, -0.74, 8.55, 0.63, 1.08, "accent", "Metal", true)
for i, x in { -9.25, 10.22 } do
	box(workshop, "WorkshopRear" .. i, x, 2.83, 16.98, 8.4, 5.16, 0.55, "primary", "Metal", true)
	box(
		workshop,
		"WorkshopOuterSide" .. i,
		x + (if i == 1 then -4.02 else 4.02),
		2.8,
		13,
		0.48,
		5.13,
		8.5,
		RUST,
		"Metal",
		true
	)
	box(workshop, "WorkshopRoof" .. i, x, 5.46, 13, 8.79, 0.65, 8.97, SCRAP, "DiamondPlate", true)
	box(workshop, "WorkshopCanopyBeam" .. i, x, 4.58, 8.86, 8.27, 0.37, 0.44, DUST, "Wood")
end
box(workshop, "AnvilBlock", -8.4, 0.91, 11, 1.7, 1.31, 1.3, DUST, "Wood", true)
box(workshop, "AnvilFoot", -8.4, 1.65, 11, 1.13, 0.29, 0.91, IRON, "Metal", true)
box(workshop, "WorkshopAnvil", -8.13, 1.96, 11, 2.26, 0.34, 0.66, IRON, "Metal", true)
wedge(workshop, "AnvilHorn", -6.92, 1.97, 11, 0.7, 0.33, 0.52, IRON, "Metal", math.pi / 2)
for i = 1, 9 do
	local x = -4.75 + (i - 1) * 1.2
	box(
		workshop,
		"RoofBridgePlank" .. i,
		x,
		5.67 - 0.21 * math.sin(i * math.pi / 10),
		13.06,
		1.22,
		0.26,
		2.38,
		DUST,
		"WoodPlanks",
		true
	)
end
for _, edge in { -1, 1 } do
	box(workshop, "RoofBridgeRope" .. edge, 0.08, 5.93, 13.06 + edge * 1.09, 10.65, 0.12, 0.11, CLOTH, "Fabric", true)
end

local stronghold = {}
for _, x in { -1, 1 } do
	for _, z in { -1, 1 } do
		box(
			stronghold,
			"TowerLeg" .. x .. "_" .. z,
			-10.8 + 2.3 * x,
			6.47,
			11.7 + 2.25 * z,
			0.61,
			12.5,
			0.67,
			IRON,
			"Metal",
			true
		)
	end
end
box(stronghold, "WatchCab", -10.8, 13.51, 11.7, 6.49, 2.95, 6.02, RUST, "Metal", true)
box(stronghold, "WatchRoof", -10.8, 15.3, 11.7, 7.4, 0.62, 7.16, SCRAP, "Metal", true)
box(stronghold, "RagFlagMast", -10.8, 17.27, 11.7, 0.31, 3.6, 0.3, IRON, "Metal")
for i = 1, 3 do
	wedge(
		stronghold,
		"RagFlag" .. i,
		-9.5,
		17.96 - i * 0.39,
		11.7,
		2.6 - (i - 1) * 0.38,
		0.54,
		0.24,
		if i % 2 == 0 then CLOTH else "accent",
		"Fabric"
	)
end
for i = 1, 6 do
	local x = -18.2 + (i - 1) * 2.33
	box(stronghold, "BarrierBase" .. i, x, 0.85, 2.09, 2.2, 1.29, 0.9, SCRAP, "Metal", true)
	wedge(stronghold, "BarrierSpike" .. i, x, 1.9, 1.86, 0.74, 1.45, 1.38, IRON, "Metal", 0, false)
end
box(stronghold, "FuelDepot", 11.7, 0.58, 12.8, 10.9, 0.63, 8.35, IRON, "DiamondPlate", true)
for i = 1, 4 do
	drum(stronghold, "FuelDrum" .. i, 8.3 + (i - 1) * 2.35, 12.75, RUST)
end
box(stronghold, "DepotRoof", 11.7, 5.24, 12.7, 10.45, 0.6, 6.89, "primary", "Metal", true)
for _, side in { -1, 1 } do
	box(stronghold, "DepotUpright" .. side, 11.7 + side * 4.95, 2.91, 10.53, 0.54, 4.8, 0.55, SCRAP, "Metal", true)
end

local fortress, fx =
	{}, {
		{ part = "CampFire", kind = "flicker" },
		{ part = "RagFlag1", kind = "sway" },
		{ part = "RagFlag2", kind = "sway" },
		{ part = "RagFlag3", kind = "sway" },
	}
for _, side in { -1, 1 } do
	for row = 1, 2 do
		for i = 1, 2 do
			local x = side * (6.7 + (i - 1) * 7.8 + (row - 1) * 1.93)
			local z = 12.5 + (row - 1) * 0.48
			local y = 2.39 + (row - 1) * 4.16
			local n = "Container" .. side .. "_" .. row .. "_" .. i
			box(fortress, n, x, y, z, 7.58, 4.1, 5.25, if (row + i) % 2 == 0 then RUST else "primary", "Metal", true)
			for k = 1, 4 do
				box(fortress, n .. "Rib" .. k, x - 2.9 + (k - 1) * 1.93, y, z - 2.68, 0.18, 3.68, 0.19, IRON, "Metal")
			end
		end
	end
	wagon(fortress, "FortressWagon" .. side, side * 14.8, 5.5, false)
	box(fortress, "MainGateJamb" .. side, side * 3.12, 3.82, 8.5, 0.83, 7.24, 1.32, IRON, "Metal", true)
	box(fortress, "MainGateLeaf" .. side, side * 2.91, 2.81, 8.17, 0.27, 5.11, 3.05, RUST, "Metal", true)
end
box(fortress, "FortressGate", 0, 7.46, 8.5, 7.23, 0.88, 1.33, "accent", "Metal", true)
lamp(fortress, "FortressGateLamp", 0, 6.95, 7.7, true)
for _, edge in { -1, 1 } do
	for _, other in { -1, 1 } do
		box(
			fortress,
			"WaterTowerLeg" .. edge .. "_" .. other,
			17.8 + edge * 2.03,
			6.51,
			21.4 + other * 1.94,
			0.58,
			12.54,
			0.61,
			IRON,
			"Metal",
			true
		)
	end
end
box(fortress, "WaterTower", 17.8, 15.18, 21.4, 5.66, 5.21, 5.64, BLUE, "Metal", true)
box(fortress, "TankBand", 17.8, 15.77, 21.4, 5.83, 0.33, 5.8, SCRAP, "Metal")
box(fortress, "TankCap", 17.8, 18.14, 21.4, 6.45, 0.73, 6.46, IRON, "Metal", true)
box(fortress, "TurbineMast", -15.2, 10.3, 20.7, 1.52, 19.9, 1.48, SCRAP, "Metal", true)
faceDisc(fortress, "WindTurbine", -15.2, 20.77, 19.86, 1.4, 0.68, IRON, "Metal")
local hub = { x = -15.2, y = 20.77, z = 19.6 }
for i = 1, 3 do
	local a = (i - 1) * TAU / 3 + math.pi / 2
	for k = 1, 4 do
		local radius = k * 0.94
		local n = "TurbineBlade" .. i .. "_" .. k
		ball(
			fortress,
			n,
			hub.x + math.cos(a) * radius,
			hub.y + math.sin(a) * radius,
			hub.z,
			1.36 - k * 0.1,
			1.32 - k * 0.11,
			0.19,
			DUST,
			"Metal"
		)
		table.insert(fx, { part = n, kind = "spin", pivot = hub, axis = "z" })
	end
end
box(fortress, "CrownLookout", 0, 15.17, 22.1, 5.62, 29.9, 5.38, "primary", "Metal", true)
box(fortress, "CrownPlatform", 0, 30.31, 22.1, 6.21, 0.52, 6, IRON, "Metal", true)
cradle(fortress, 0, 30.68, 22.1, SCRAP)

return {
	groups = {
		{ id = "scrap_camp", stage = 1, parts = camp },
		{ id = "caravan_circle", stage = 2, remove = { "scrap_camp" }, parts = caravan },
		{ id = "scrap_workshop", stage = 3, remove = { "caravan_circle" }, parts = workshop },
		{ id = "caravan_outer_gate", stage = 3, parts = outerGate },
		{ id = "caravan_stronghold", stage = 4, remove = { "scrap_workshop" }, parts = stronghold },
		{
			id = "caravan_fortress",
			stage = 5,
			remove = { "caravan_stronghold", "caravan_outer_gate" },
			parts = fortress,
		},
	},
	fx = fx,
}
