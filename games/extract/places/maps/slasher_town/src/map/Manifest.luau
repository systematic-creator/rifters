--!strict
-- Map manifest: pure data, validated by Shared/ManifestSchema at startup and in tests.
local manifest: { [string]: any } = {
	id = "slasher_town",
	name = "Slasher Town",
	theme = "horror",
	description = "A small town gone quiet after dark: a diner, a toy shop, a shut-down carnival and the corn. Someone in a pale mask is still here.",
	author = "ops_admin (lead agent)",
	version = "0.1.0",
	size = { x = 500, z = 500 },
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
	} :: { { type: string, at: { number }, yaw: number? } },
	killers = {
		{ archetype = "masked_slasher", count = 1 }, -- roams the whole town
		{ archetype = "carnival_clown", count = 1 }, -- the carnival
		{ archetype = "killer_doll", count = 1 }, -- the toy shop
		{ archetype = "butcher", count = 1 }, -- the Starlite Diner back lot (OT-150)
	},
	-- OT-141 (step M1): Slasher Town as a one-region map. The map-level killers, mobs and timer
	-- still apply; Forest Cabin joins as region 2 in OT-142.
	regions = {
		{
			id = "slasher_town",
			name = "Slasher Town",
			genre = "horror",
			origin = { 0, 0, 0 },
			size = { 500, 500 },
			neighbors = {},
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
		},
	},
}

return manifest
