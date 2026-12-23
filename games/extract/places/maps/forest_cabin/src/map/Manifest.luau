--!strict
-- Map manifest: pure data, validated by Shared/ManifestSchema at startup and in tests.
local manifest: { [string]: any } = {
	id = "forest_cabin",
	name = "Forest Cabin",
	theme = "horror",
	description = "A foggy pine forest around an abandoned cabin and shed. Something walks between the trees.",
	author = "ops_admin (lead agent)",
	version = "0.1.0",
	size = { x = 420, z = 420 },
	playerCap = 4,
	raidSeconds = 600,
	extractSeconds = 8,
	lighting = "night_fog",
	ambience = { "town_ambience", "wind" }, -- Shared/Sounds names (verified ids)
	defaultLootTable = "common_room",
	lootTableOverrides = {
		cabin_cellar = {
			rolls = 2,
			entries = {
				{ item = "old_coin", weight = 30, min = 2, max = 5 },
				{ item = "gold_watch", weight = 25 },
				{ item = "medkit", weight = 20 },
				{ item = "gemstone", weight = 6 },
				{ item = "strange_idol", weight = 2 },
			} :: { any },
		},
	},
	mobs = {
		cap = 8,
		raidTotalCap = 20,
		respawnSeconds = { 80, 130 },
		spawns = {
			{ mob = "thornling", weight = 5 },
			{ mob = "glimmer", weight = 3 },
		},
	},
	-- Lootable containers (t57u). Each sits on one EX_LootSpawn spot and holds that spot's
	-- loot until searched (ContainerRules). Angles face into the room, away from the wall.
	containers = {
		{ type = "drawer", at = { -12, 1.5 }, yaw = -90 }, -- main room: common_room
		{ type = "cabinet", at = { 12.75, 6 }, yaw = 90 }, -- pantry: storage
		{ type = "safe", at = { 8, 19.15 }, yaw = 0 }, -- cellar hatch nook: cabin_cellar
		{ type = "crate", at = { -32, -20 }, yaw = 0 }, -- tool shed: storage
		{ type = "toolbox", at = { -24.1, -20.4 }, yaw = 0 }, -- workbench: storage
		{ type = "crate", at = { 40.05, -31.8 }, yaw = 0 }, -- camp canvas lean-to: common_room
		{ type = "safe", at = { 43.95, -31.8 }, yaw = 0 }, -- camp canvas lean-to: valuables
		{ type = "safe", at = { -140, 21.2 }, yaw = 0 }, -- western hunter blind: valuables
		{ type = "locker", at = { 67, 89.4 }, yaw = 0 }, -- ranger lookout: common_room
		{ type = "crate", at = { 52, -98.6 }, yaw = 0 }, -- south trail woodshed: common_room
	},
	-- OT-209 (docs/rift_points.md section 10): Forest Cabin as a one-region map with two
	-- drop-and-exit points. The extracts stay as field exits; the raid spawns stay but are unused
	-- once OT-202 lands. The tier moves onto the region (OT-191: a map with regions sets it there).
	regions = {
		{
			id = "forest_cabin",
			name = "Forest Cabin",
			genre = "horror",
			origin = { 0, 0, 0 },
			size = { 420, 420 },
			neighbors = {},
			unlock = { kind = "open" },
			tier = 1, -- a starter region: enemy levels 1 to 8 (OT-191)
			rifts = {
				{
					id = "southwest_trail",
					name = "Southwest Trail",
					blurb = "The forest edge in the south-west.",
					default = true,
				},
				{ id = "northwest_clearing", name = "North-West Clearing", blurb = "A clearing past the bog." },
			} :: { { id: string, name: string, blurb: string, default: boolean? } },
		},
	},
	killers = {
		-- OT-227 (D116): the Thornmother is Forest Cabin's region boss and replaces the Masked
		-- Slasher here; the Masked Slasher stays Slasher Town's region boss.
		{ archetype = "thornmother", count = 1 },
		{ archetype = "phantom_bride", count = 1 },
	},
}

return manifest
