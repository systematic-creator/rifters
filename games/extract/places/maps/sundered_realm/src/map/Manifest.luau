--!strict
-- Sundered Realm (high fantasy). Region 1 is Ashgrove Keep (OT-148); Whisperwood (OT-172)
-- and Emberfall (OT-173) join later as more regions. The first region's id is the map id.
return {
	id = "sundered_realm",
	name = "Sundered Realm",
	theme = "fantasy",
	description = "The high citadel has fallen. An ancient ward still burns above the Crown Gate.",
	author = "Rifters",
	version = "0.2.0",
	-- Ashgrove Keep at the origin, Whisperwood east of it (the map is centred on the origin)
	size = { x = 1320, z = 440 },
	playerCap = 4,
	regions = {
		{
			id = "sundered_realm",
			name = "Ashgrove Keep",
			genre = "fantasy",
			origin = { 0, 0, 0 },
			size = { 440, 440 },
			neighbors = { "whisperwood" },
			unlock = { kind = "open" },
			tier = 1,
			levelBand = { 1, 8 },
			rifts = {
				{
					id = "ashgrove_kings_road",
					name = "King's Road",
					blurb = "Open fields below the King's Gate.",
					default = true,
				},
				{ id = "ashgrove_shrine_hollow", name = "Shrine Hollow", blurb = "Ash trees west of the fallen wall." },
				{ id = "ashgrove_watchfall", name = "Watchfall Ridge", blurb = "Below the ruined watch post." },
			} :: { { id: string, name: string, blurb: string?, default: boolean? } },
		},
		{
			id = "whisperwood",
			name = "Whisperwood",
			genre = "fantasy",
			origin = { 440, 0, 0 },
			size = { 440, 440 },
			neighbors = { "sundered_realm" },
			-- a placeholder date for the lead to set (D167: OT-267 may move this to a questline unlock)
			unlock = { kind = "date", utc = "2027-01-15" },
			tier = 2,
			rifts = {
				{ id = "whisperwood_rune_avenue", name = "Rune Avenue", blurb = "Ward stones along the west trail." },
				{ id = "whisperwood_brookfall", name = "Brookfall", blurb = "Where the brook leaves the woods." },
				{
					id = "whisperwood_fernhollow",
					name = "Fernhollow",
					blurb = "Ferns below the south trail.",
					default = true,
				},
			} :: { { id: string, name: string, blurb: string?, default: boolean? } },
		},
	} :: { any },
	raidSeconds = 660,
	extractSeconds = 10,
	-- the lead adds twilight_glade (docs/maps_genres.md section 1); overcast until then
	lighting = "overcast",
	ambience = { "fantasy_tree_wind", "fantasy_arcane_hum" },
	defaultLootTable = "fantasy_room",
	mobs = {
		cap = 10,
		raidTotalCap = 28,
		respawnSeconds = { 80, 130 },
		spawns = {
			-- stand-ins until spectral_sentinel and animated_guardian exist (README, Framework requests)
			{ mob = "glimmer", weight = 4 },
			{ mob = "hollowed", weight = 3 },
		},
	},
	containers = {
		{ type = "reliquary_chest", at = { -8, -127 } }, -- keep ward room
		{ type = "reliquary_chest", at = { 8, -127 } }, -- keep ward room
		{ type = "reliquary_chest", at = { 108.5, -80 } }, -- chapel, beside the altar
		{ type = "reliquary_chest", at = { 86, 59.5 } }, -- crypt podium
		{ type = "crate", at = { -111, -66 } }, -- armoury stores
		{ type = "crate", at = { -120, 197.5 } }, -- siege camp
	} :: { { type: string, at: { number }, yaw: number? } },
	-- stand-ins until hollow_knight and runebound_sorcerer exist (README, Framework requests)
	killers = {
		{ archetype = "masked_slasher", count = 2 }, -- one in Ashgrove Keep, one in Whisperwood
		{ archetype = "phantom_bride", count = 1 },
	},
}
