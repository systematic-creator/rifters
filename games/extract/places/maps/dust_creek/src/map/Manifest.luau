--!strict
type Entry = { item: string?, weight: number, min: number?, max: number? }

local overrides: { [string]: { rolls: number, entries: { Entry } } } = {
	dc_saloon = {
		rolls = 1,
		entries = {
			{ item = nil, weight = 15 },
			{ item = "canned_food", weight = 26 },
			{ item = "bandage", weight = 20 },
			{ item = "cloth", weight = 15 },
			{ item = "old_coin", weight = 20, min = 1, max = 2 },
			{ item = "gold_watch", weight = 4 },
		},
	},
	dc_bank = {
		rolls = 1,
		entries = {
			{ item = nil, weight = 18 },
			{ item = "old_coin", weight = 42, min = 2, max = 4 },
			{ item = "gold_watch", weight = 30 },
			{ item = "gold_bar", weight = 10 },
		},
	},
	dc_sheriff = {
		rolls = 1,
		entries = {
			{ item = nil, weight = 17 },
			{ item = "bandage", weight = 30 },
			{ item = "medkit", weight = 12 },
			{ item = "crowbar", weight = 16 },
			{ item = "old_coin", weight = 25, min = 1, max = 2 },
		},
	},
	dc_depot = {
		rolls = 1,
		entries = {
			{ item = nil, weight = 16 },
			{ item = "scrap_metal", weight = 22 },
			{ item = "canned_food", weight = 20 },
			{ item = "battery", weight = 17 },
			{ item = "old_coin", weight = 20, min = 1, max = 2 },
			{ item = "gold_watch", weight = 5 },
		},
	},
	dc_water = {
		rolls = 1,
		entries = {
			{ item = nil, weight = 20 },
			{ item = "scrap_metal", weight = 25 },
			{ item = "duct_tape", weight = 22 },
			{ item = "battery", weight = 18 },
			{ item = "bandage", weight = 15 },
		},
	},
	dc_mine = {
		rolls = 1,
		entries = {
			{ item = nil, weight = 16 },
			{ item = "scrap_metal", weight = 26 },
			{ item = "old_coin", weight = 24, min = 1, max = 3 },
			{ item = "gold_watch", weight = 12 },
			{ item = "gemstone", weight = 14 },
			{ item = "gold_bar", weight = 8 },
		},
	},
	dc_church = {
		rolls = 1,
		entries = {
			{ item = nil, weight = 19 },
			{ item = "cloth", weight = 25 },
			{ item = "bandage", weight = 25 },
			{ item = "old_coin", weight = 25, min = 1, max = 3 },
			{ item = "gold_watch", weight = 6 },
		},
	},
	dc_boot = {
		rolls = 1,
		entries = {
			{ item = nil, weight = 25 },
			{ item = "cloth", weight = 20 },
			{ item = "duct_tape", weight = 15 },
			{ item = "old_coin", weight = 25, min = 1, max = 2 },
			{ item = "gold_watch", weight = 15 },
		},
	},
}

return {
	id = "dust_creek",
	name = "Rust Lands",
	theme = "adventure",
	description = "Pick through an abandoned gold-rush town, then get out with what you can carry.",
	author = "(RW)dum",
	version = "0.1.0",
	size = { x = 1480, z = 450 },
	playerCap = 4,
	-- OT-210 (docs/rift_points.md section 10): one region and its four rift points, on the old
	-- S1 to S4 trail entries. The extracts stay as field exits.
	regions = {
		{
			id = "dust_creek",
			name = "Rust Lands",
			genre = "western",
			origin = { 0, 0, 0 },
			size = { 600, 450 },
			neighbors = { "rust_junction" },
			unlock = { kind = "open" },
			tier = 1, -- a starter region: enemy levels 1 to 8 (OT-191, enemy_levels.md section 2)
			levelBand = { 1, 8 },
			rifts = {
				{ id = "west_ridge", name = "West Ridge", blurb = "High ground above the creek." },
				{ id = "sheriff_yard", name = "Sheriff Yard", blurb = "Cover behind the yard fence." },
				{ id = "south_track", name = "South Track", blurb = "Open ground by the rail line.", default = true },
				{ id = "rail_siding", name = "Rail Siding", blurb = "Between the old freight cars." },
			},
		},
		{
			id = "rust_junction",
			name = "Rust Junction",
			genre = "postapoc",
			origin = { 520, 0, 0 },
			size = { 440, 360 },
			neighbors = { "dust_creek" },
			unlock = { kind = "open" },
			tier = 1,
			levelBand = { 1, 8 },
			rifts = {
				{
					id = "rust_junction_interchange",
					name = "Interchange Ramp",
					blurb = "Below the fallen highway spans.",
					default = true,
				},
				{ id = "rust_junction_scrapyard", name = "Scrapyard Gate", blurb = "By the fenced scrap rows." },
				{ id = "rust_junction_convoy", name = "Convoy Halt", blurb = "Beside the stalled convoy." },
			} :: { { id: string, name: string, blurb: string, default: boolean? } },
		},
	},
	raidSeconds = 660,
	extractSeconds = 10,
	lighting = "dusk",
	ambience = { "wind" },
	defaultLootTable = "dc_water",
	lootTableOverrides = overrides,
	mobs = {
		cap = 10,
		raidTotalCap = 26,
		respawnSeconds = { 80, 130 },
		spawns = {
			{ mob = "prospector_husk", weight = 3 },
			{ mob = "dust_coyote", weight = 5 },
		},
	},
	-- Lootable containers (t57u). Each sits on one EX_LootSpawn spot and holds that spot's
	-- loot until searched (ContainerRules); facing is automatic (away from the nearest wall).
	-- Spots already on a chest or box prop (Vestry, Collection Box, Caretaker Box) stay open.
	containers = {
		{ type = "cash_box", at = { -78.2, 15 }, yaw = -90 }, -- saloon till
		{ type = "drawer", at = { -53.3, 14.5 }, yaw = 90 }, -- saloon guest storage
		{ type = "cabinet", at = { -63.8, 35.55 }, yaw = 0 }, -- saloon sideboard
		{ type = "cash_box", at = { 35.6, 45 }, yaw = 0 }, -- bank teller
		{ type = "safe", at = { 54, 57.6 }, yaw = 0 }, -- bank vault
		{ type = "cash_box", at = { -110, -63 }, yaw = 0 }, -- sheriff duty desk
		{ type = "locker", at = { -95, -48 }, yaw = 0 }, -- sheriff property
		{ type = "cash_box", at = { 129, -22.3 }, yaw = 0 }, -- depot ticket counter
		{ type = "locker", at = { 142, -18 }, yaw = 0 }, -- depot lost property
		{ type = "crate", at = { 158.5, -17.3 }, yaw = 0 }, -- freight shed pallet
		{ type = "toolbox", at = { 134.9, 147.3 }, yaw = 0 }, -- assay bench
		{ type = "crate", at = { 115.6, 137 }, yaw = -90 }, -- mine sorting pallet
		{ type = "cash_box", at = { -120, 39.6 }, yaw = -90 }, -- chapel collection
		{ type = "crate", at = { -106, 62.2 }, yaw = 90 }, -- vestry
		{ type = "toolbox", at = { -139, 98.5 }, yaw = 0 }, -- pump hut bench
		{ type = "toolbox", at = { -158, 87 }, yaw = 0 }, -- existing water tower repair slot, now roofed
		{ type = "toolbox", at = { -48, 110.3 }, yaw = 0 }, -- Boot Hill tool hut: dc_boot
		{ type = "crate", at = { 32, -62.55 }, yaw = 180 }, -- stagecoach layby: dc_boot
	} :: { { type: string, at: { number }, yaw: number? } },
	killers = {
		{ archetype = "trapper", count = 1 },
		{ archetype = "shade", count = 1 },
	},
}
