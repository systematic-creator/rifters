--!nonstrict
-- Generic island content used until a faction has its own OT-040 to OT-042 spec.
-- Each group is intentionally small: the server adds one stage and removes the replaced camp.
local function part(name, shape, size, x, y, z, color, material, collide, glow)
	return {
		name = name,
		shape = shape,
		size = size,
		cf = { x = x, y = y, z = z, rotY = 0 },
		color = color,
		material = material,
		collide = collide,
		glow = glow,
	}
end

return {
	-- Frontier camp -> outpost -> settlement -> stronghold -> HQ placeholder.
	groups = {
		{
			id = "frontier_camp",
			stage = 1,
			parts = {
				part("CampFloor", "Block", { 10, 0.4, 8 }, 0, 0.3, 0, "primary", "WoodPlanks", true),
				part("Tent", "Wedge", { 8, 5, 6 }, 0, 2.8, 2, "primary", "Fabric", false),
				part("FlagPole", "Cylinder", { 0.35, 7, 0.35 }, -4, 3.5, -2, "accent", "Metal", false),
				part("Signal", "Ball", { 1.4, 1.4, 1.4 }, 0, 1.3, -3, "accent", "Neon", false, true),
				part("Crate", "Block", { 2, 2, 2 }, 4, 1.3, 2, "primary", "Wood", true),
			},
		},
		{
			id = "frontier_outpost",
			stage = 2,
			remove = { "frontier_camp" },
			parts = {
				part("OutpostFloor", "Block", { 16, 0.4, 12 }, 0, 0.5, 0, "primary", "WoodPlanks", true),
				part("OutpostWall", "Block", { 12, 6, 0.6 }, 0, 3.5, 4, "primary", "Wood", true),
				part("OutpostRoof", "Wedge", { 15, 3, 12 }, 0, 8, 0, "accent", "WoodPlanks", true),
				part("OutpostBeacon", "Cylinder", { 0.5, 10, 0.5 }, -5, 5, -3, "accent", "Neon", false, true),
				part("OutpostCrate", "Block", { 3, 2, 2 }, 5, 1.5, 2, "primary", "Wood", true),
			},
		},
		{
			id = "frontier_settlement",
			stage = 3,
			remove = { "frontier_outpost" },
			parts = {
				part("SettlementFloor", "Block", { 24, 0.4, 18 }, 0, 0.7, 0, "primary", "Concrete", true),
				part("SettlementHall", "Block", { 14, 8, 10 }, 2, 4.8, 2, "primary", "Brick", true),
				part("SettlementRoof", "Wedge", { 17, 4, 12 }, 2, 10.8, 2, "accent", "WoodPlanks", true),
				part("SettlementLamp", "Cylinder", { 0.5, 12, 0.5 }, -8, 6, -4, "accent", "Neon", false, true),
			},
		},
		{
			id = "frontier_stronghold",
			stage = 4,
			remove = { "frontier_settlement" },
			parts = {
				part("StrongholdFloor", "Block", { 32, 0.4, 24 }, 0, 0.9, 0, "primary", "Slate", true),
				part("StrongholdKeep", "Block", { 16, 14, 12 }, 0, 7.9, 1, "primary", "Brick", true),
				part("StrongholdTower", "Cylinder", { 6, 19, 6 }, -10, 10.4, -5, "accent", "Metal", true),
				part("StrongholdLight", "Ball", { 1.5, 1.5, 1.5 }, -10, 20.5, -5, "accent", "Neon", false, true),
			},
		},
		{
			id = "frontier_hq",
			stage = 5,
			remove = { "frontier_stronghold" },
			parts = {
				part("HQFloor", "Block", { 40, 0.4, 30 }, 0, 1.1, 0, "primary", "Concrete", true),
				part("HQHall", "Block", { 22, 16, 16 }, 0, 9.3, 1, "primary", "Brick", true),
				part("HQSpire", "Cylinder", { 5, 24, 5 }, 0, 21.3, -3, "accent", "Metal", true),
				part("CrownSocket", "Cylinder", { 4, 0.5, 4 }, 0, 33.6, -3, "accent", "Metal", false),
				part("HQBeacon", "Ball", { 1.8, 1.8, 1.8 }, 0, 34.8, -3, "accent", "Neon", false, true),
			},
		},
	},
}
