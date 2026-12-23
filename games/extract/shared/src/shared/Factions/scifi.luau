--!nonstrict
-- FACTION: Sci-Fi (Orbital Salvage Union). Pure data, validated by FactionSchema.
-- See games/extract/docs/factions.md (the FACTION CONTRACT) for every field.
-- No home map yet (no Sci-Fi map exists): the survive_raids quests stay hidden until one
-- does. Buys salvage (electronics, data drives, scrap, cells, tape) for coins plus CP and
-- sells station supplies; the best offers need a high tier and cost CP. The shop never
-- sells what a deliver quest asks for (no buy-then-deliver loops).
local faction: { [string]: any } = {
	id = "scifi",
	name = "Orbital Salvage Union",
	genre = "scifi",
	status = "open", -- "open" (complete) | "stub" (booth only, "opening soon")
	order = 3, -- booth position in the hub (1-7)
	description = "Station salvagers who strip derelict orbitals for parts. They pay for anything that still holds a charge.",
	npc = {
		name = "Unit K-7",
		title = "Salvage Quartermaster",
		greeting = "Docking clearance granted. Unload your salvage on the scanner.",
		body = { 170, 180, 192 }, -- brushed metal
		head = { 120, 200, 255 },
		accent = { 80, 220, 255 }, -- cyan running lights
		hat = "antenna",
	},
	booth = {
		sign = "SCI-FI",
		color = { 44, 52, 64 },
		accent = { 80, 220, 255 },
		material = "Metal", -- brushed metal hull plating
	},
	-- Tier from lifetime CP (cpTotal). Spending CP never lowers a tier.
	tiers = {
		{ name = "Drifter", cp = 0 },
		{ name = "Scrapper", cp = 100 },
		{ name = "Rigger", cp = 300 },
		{ name = "Salvage Chief", cp = 800 },
		{ name = "Void Captain", cp = 2000 },
	},
	-- Genre items this vendor buys: the trader's price in coins, plus cpPerCoin CP per coin.
	cpPerCoin = 0.2,
	sellItems = {
		"electronics",
		"data_drive",
		"scrap_metal",
		"duct_tape",
	},
	-- Faction-exclusive offers paid only with contribution points at the listed tier.
	shop = {
		{ id = "scifi_nano_patch", itemId = "nano_patch", cpPrice = 15, tier = 2 },
		{ id = "scifi_beam_ion", cosmeticId = "beam_ion", cpPrice = 150, tier = 2 },
		{
			id = "scifi_arc_cutter",
			itemId = "arc_cutter",
			cpPrice = 350,
			tier = 3,
			rarity = "rare",
			level = 12,
		},
		{
			id = "scifi_arc_cutter_masterwork",
			itemId = "arc_cutter",
			cpPrice = 1500,
			tier = 5,
			rarity = "epic",
			level = 24,
			prefixes = { "searing" },
		},
	},
	-- Quests on offer: `rotation.daily` daily quests and `rotation.weekly` weekly quests,
	-- picked from the lists below each day/week (the same for every player).
	rotation = { daily = 3, weekly = 2 },
	quests = {
		-- daily
		{
			id = "salvage_run",
			name = "Salvage Run",
			text = "Extract with 3 Electronics. K-7 needs working circuit boards.",
			rotation = "daily",
			kind = "extract_items",
			items = { "electronics" },
			count = 3,
			rewards = { coins = 110, cp = 30 },
		},
		{
			id = "scrap_quota",
			name = "Scrap Quota",
			text = "Extract with 8 Scrap Metal for the hull crews.",
			rotation = "daily",
			kind = "extract_items",
			items = { "scrap_metal" },
			count = 8,
			rewards = { coins = 80, cp = 25 },
		},
		{
			id = "power_couplings",
			name = "Power Couplings",
			text = "Hand in 3 Electronics from your stash to rewire the docking lights.",
			rotation = "daily",
			kind = "deliver_items",
			items = { "electronics" },
			count = 3,
			rewards = { coins = 110, cp = 30 },
		},
		{
			id = "hull_patch",
			name = "Hull Patch",
			text = "Hand in 3 Duct Tape from your stash. The airlock seals are leaking again.",
			rotation = "daily",
			kind = "deliver_items",
			items = { "duct_tape" },
			count = 3,
			rewards = { coins = 70, cp = 30 },
		},
		{
			id = "hostile_contact",
			name = "Hostile Contact",
			text = "Drive off a killer with a melee weapon, then extract.",
			rotation = "daily",
			kind = "drive_off",
			count = 1,
			rewards = { coins = 140, cp = 40 },
		},
		{
			id = "dock_shift",
			name = "Dock Shift",
			text = "Survive a raid on a sci-fi map and extract.",
			rotation = "daily",
			kind = "survive_raids",
			count = 1,
			rewards = { coins = 90, cp = 25 },
		},
		-- weekly
		{
			id = "black_box",
			name = "Black Box",
			text = "Hand in 1 Data Drive from your stash. The Union wants to know what happened out there.",
			rotation = "weekly",
			kind = "deliver_items",
			items = { "data_drive" },
			count = 1,
			rewards = { coins = 500, cp = 250 },
		},
		{
			id = "deep_salvage",
			name = "Deep Salvage",
			text = "Extract with 10 Electronics this week.",
			rotation = "weekly",
			kind = "extract_items",
			items = { "electronics" },
			count = 10,
			rewards = { coins = 550, cp = 180 },
		},
		{
			id = "station_security",
			name = "Station Security",
			text = "Drive off killers 3 times this week, extracting each time.",
			rotation = "weekly",
			kind = "drive_off",
			count = 3,
			rewards = { coins = 650, cp = 200, items = { battery = 3 } },
		},
		{
			id = "long_haul",
			name = "Long Haul",
			text = "Extract from sci-fi maps 4 times this week.",
			rotation = "weekly",
			kind = "survive_raids",
			count = 4,
			rewards = { coins = 600, cp = 160 },
		},
	},
}

return faction
