--!strict
-- Map manifest: pure data, validated by Shared/ManifestSchema at startup and in tests.
local manifest: { [string]: any } = {
	id = "slasher_town",
	-- OT-142 Part 3 (D119): display name of the merged horror map; the id stays slasher_town.
	name = "Lantern's Rest",
	theme = "horror",
	description = "A small town gone quiet after dark: a diner, a toy shop, a shut-down carnival and the corn. Someone in a pale mask is still here.",
	author = "ops_admin (lead agent)",
	version = "0.1.0",
	-- OT-334: both regions side by side, centred on the world origin (x -250 to 670).
	size = { x = 1340, z = 500 },
	playerCap = 4,
	raidSeconds = 720,
	extractSeconds = 10,
	lighting = "night_fog",
	ambience = { "town_ambience", "wind" },
	defaultLootTable = "horror_room",
	lootTableOverrides = {
		toy_shop = {
			rolls = 1,
			entries = {
				{ item = nil, weight = 15 },
				{ item = "porcelain_doll", weight = 24 },
				{ item = "porcelain_fragment", weight = 14, min = 1, max = 3 },
				{ item = "music_box", weight = 12 },
				{ item = "carnival_token", weight = 25, min = 2, max = 5 },
				{ item = "battery", weight = 18 },
			} :: { any },
		},
		diner_kitchen = {
			rolls = 2,
			entries = {
				{ item = nil, weight = 20 },
				{ item = "canned_food", weight = 30, min = 1, max = 2 },
				{ item = "machete", weight = 10 },
				{ item = "cloth", weight = 20, min = 1, max = 2 },
				{ item = "bandage", weight = 15 },
			} :: { any },
		},
		carnival_prizes = {
			rolls = 1,
			entries = {
				{ item = "carnival_token", weight = 30, min = 3, max = 8 },
				{ item = "carnival_ticket_stub", weight = 15, min = 1, max = 3 },
				{ item = "faded_playbill", weight = 8 },
				{ item = "cracked_mask", weight = 6 },
				{ item = "polaroid_photo", weight = 25, min = 1, max = 2 },
				{ item = "nail_bat", weight = 12 },
				{ item = "antique_locket", weight = 8 },
			} :: { any },
		},
		-- OT-334: Forest Cabin's cellar table, unchanged from the forest_cabin manifest.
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
		cap = 14,
		raidTotalCap = 36,
		respawnSeconds = { 70, 120 },
		spawns = {
			{ mob = "gremlin", weight = 5 },
			{ mob = "hollowed", weight = 3 },
			-- OT-334: Forest Cabin's mobs join the pool so their marked spawns in region 2
			-- still spawn; every mob marker names its mob, so the town keeps Gremlins and Hollowed.
			{ mob = "thornling", weight = 5 },
			{ mob = "glimmer", weight = 3 },
		},
	},
	-- Facing is explicit indoors: each front (-Z) opens into that room's aisle.
	containers = {
		{ type = "cabinet", at = { -102.5, 39.2 }, yaw = 0 }, -- Maple: horror_room
		{ type = "drawer", at = { -52.5, 39.2 }, yaw = 0 }, -- Ashford: horror_room
		{ type = "safe", at = { 127.5, 40.55 }, yaw = 0 }, -- Corner: valuables
		{ type = "cabinet", at = { -117.5, -39.2 }, yaw = 180 }, -- Willow: horror_room
		{ type = "drawer", at = { 52.5, -39.2 }, yaw = 180 }, -- Bell: horror_room
		{ type = "cabinet", at = { 41.2, 87.5 }, yaw = 90 }, -- Elm 1: horror_room
		{ type = "drawer", at = { -41.2, 102.5 }, yaw = -90 }, -- Elm 2: horror_room
		{ type = "safe", at = { 42.55, 132.5 }, yaw = 90 }, -- Elm 3: horror_cache
		{ type = "toolbox", at = { -104, -38 }, yaw = 180 }, -- Willow's kitchen table: storage
		{ type = "fridge", at = { 77.5, 52.25 }, yaw = 90 }, -- diner: diner_kitchen
		{ type = "cabinet", at = { 63.8, 52.25 }, yaw = -90 }, -- diner: diner_kitchen
		{ type = "cash_box", at = { 68, 45 }, yaw = 180 }, -- diner register: valuables
		{ type = "crate", at = { 131.5, -47.8 }, yaw = 180 }, -- hardware: storage
		{ type = "locker", at = { 112, -44 }, yaw = 180 }, -- hardware: weapons
		{ type = "toolbox", at = { 111.2, -33.3 }, yaw = 0 }, -- hardware bench: weapons
		{ type = "crate", at = { -52.55, -120.25 }, yaw = -90 }, -- sheriff cell: weapons
		{ type = "locker", at = { -52.8, -104.82 }, yaw = -90 }, -- sheriff evidence: storage
		{ type = "crate", at = { -64.5, -35 }, yaw = 180 }, -- toy shop stock: toy_shop
		{ type = "cash_box", at = { -72, -31.25 }, yaw = 0 }, -- toy checkout: toy_shop
		{ type = "cabinet", at = { -87.75, 120.2 }, yaw = 90 }, -- church vestry: horror_room
		{ type = "cash_box", at = { -90.1, 124.9 }, yaw = 0 }, -- church vestry desk: valuables
		{ type = "safe", at = { 165, 174 }, yaw = 0 }, -- Funhouse cache: horror_cache
		{ type = "crate", at = { 177, 156 }, yaw = 90 }, -- Funhouse prizes: carnival_prizes
		{ type = "crate", at = { -178, -166 } }, -- truck bed (outside; unchanged): storage
		{ type = "crate", at = { -144, 42 }, yaw = 180 }, -- Cornfield Garden Shed: weapons
		{ type = "cash_box", at = { -144, -60 }, yaw = 180 }, -- West Bus Shelter: horror_room
		{ type = "cash_box", at = { 140, 64 }, yaw = 180 }, -- Carnival Game Stall: carnival_prizes
		-- OT-334: Forest Cabin containers, shifted to the region origin (x + 460).
		{ type = "drawer", at = { 448, 1.5 }, yaw = -90 },
		{ type = "cabinet", at = { 472.75, 6 }, yaw = 90 },
		{ type = "safe", at = { 468, 19.15 }, yaw = 0 },
		{ type = "crate", at = { 428, -20 }, yaw = 0 },
		{ type = "toolbox", at = { 435.9, -20.4 }, yaw = 0 },
		{ type = "crate", at = { 500.05, -31.8 }, yaw = 0 },
		{ type = "safe", at = { 503.95, -31.8 }, yaw = 0 },
		{ type = "safe", at = { 320, 21.2 }, yaw = 0 },
		{ type = "locker", at = { 527, 89.4 }, yaw = 0 },
		{ type = "crate", at = { 512, -98.6 }, yaw = 0 },
	} :: { { type: string, at: { number }, yaw: number? } },
	killers = {
		{ archetype = "masked_slasher", count = 1 }, -- roams the whole town
		{ archetype = "carnival_clown", count = 1 }, -- the carnival
		{ archetype = "killer_doll", count = 1 }, -- the toy shop
		{ archetype = "butcher", count = 1 }, -- the Starlite Diner back lot (OT-150)
		-- OT-334: Forest Cabin's killers, placed at their own marked spawns in region 2.
		{ archetype = "thornmother", count = 1 },
		{ archetype = "phantom_bride", count = 1 },
	},
	-- OT-141 (step M1): Slasher Town as a one-region map. OT-334 (OT-142 Part 2) joins Forest
	-- Cabin as region 2 to the east. Each region keeps its own killers, mobs and timer.
	regions = {
		{
			id = "slasher_town",
			name = "Slasher Town",
			genre = "horror",
			origin = { 0, 0, 0 },
			size = { 500, 500 },
			neighbors = { "forest_cabin" },
			raidSeconds = 720,
			unlock = { kind = "open" },
			tier = 1, -- a starter region: enemy levels 1 to 8 (OT-191)
			-- OT-208 (docs/rift_points.md section 10): three drop-and-exit points. The three
			-- extracts stay as field exits; the raid spawns stay but are unused once OT-202 lands.
			rifts = {
				{
					id = "elm_bus_stop",
					name = "Elm Street Bus Stop",
					blurb = "The south end of Elm Street.",
					default = true,
				},
				{ id = "cornfield_road", name = "Cornfield Road", blurb = "The dirt road by the corn." },
				{ id = "carnival_lane", name = "Carnival Lane", blurb = "Behind the hardware store." },
			} :: { { id: string, name: string, blurb: string, default: boolean? } },
			killers = {
				{ archetype = "masked_slasher", count = 1 }, -- roams the whole town
				{ archetype = "carnival_clown", count = 1 }, -- the carnival
				{ archetype = "killer_doll", count = 1 }, -- the toy shop
				{ archetype = "butcher", count = 1 }, -- the Starlite Diner back lot (OT-150)
			},
			mobs = {
				cap = 14,
				raidTotalCap = 36,
				respawnSeconds = { 70, 120 },
				spawns = {
					{ mob = "gremlin", weight = 5 },
					{ mob = "hollowed", weight = 3 },
				},
			},
		},
		{
			id = "forest_cabin",
			name = "Forest Cabin",
			genre = "horror",
			origin = { 460, 0, 0 },
			size = { 420, 420 },
			neighbors = { "slasher_town" },
			raidSeconds = 600,
			unlock = { kind = "open" },
			tier = 1, -- a starter region: enemy levels 1 to 8 (OT-191)
			-- The forest keeps its own region boss, the Thornmother (OT-227, D116), and the Bride.
			killers = {
				{ archetype = "thornmother", count = 1 },
				{ archetype = "phantom_bride", count = 1 },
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
			rifts = {
				{
					id = "forest_cabin_southwest_trail",
					name = "Southwest Trail",
					blurb = "The forest edge in the south-west.",
					default = true,
				},
				{
					id = "forest_cabin_northwest_clearing",
					name = "North-West Clearing",
					blurb = "A clearing past the bog.",
				},
			} :: { { id: string, name: string, blurb: string, default: boolean? } },
		},
	},
}

return manifest
