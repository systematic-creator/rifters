--!nonstrict
-- FACTION: Fantasy (The Gilded Oath). Pure data, validated by FactionSchema.
-- See games/extract/docs/factions.md (the FACTION CONTRACT) for every field.
-- No home map yet (no fantasy map exists): the survive_raids quest stays hidden
-- until one does. Sells the melee weapons (rarer ones need a higher tier) and buys
-- golden relics for coins plus contribution points (CP).
local faction: { [string]: any } = {
	id = "fantasy",
	name = "The Gilded Oath",
	genre = "fantasy",
	status = "open", -- "open" (complete) | "stub" (booth only, "opening soon")
	order = 2, -- booth position in the hub (1-7)
	description = "Knights and wizards of the Gilded Oath pay in gold for enchanted relics. Swear the oath, bring back wonders, and rise from squire to legend.",
	npc = {
		name = "Sir Aldric",
		title = "Oathkeeper",
		greeting = "Well met, traveller. The Oath rewards those who bring back wonders.",
		body = { 80, 58, 138 }, -- royal purple robe
		head = { 230, 200, 170 },
		accent = { 230, 190, 80 }, -- warm gold
		hat = "crown",
	},
	booth = {
		sign = "FANTASY",
		color = { 84, 52, 130 }, -- royal purple
		accent = { 230, 190, 80 }, -- warm gold
		material = "Slate",
	},
	-- Tier from lifetime CP (cpTotal). Spending CP never lowers a tier.
	tiers = {
		{ name = "Squire", cp = 0 },
		{ name = "Knight", cp = 100 },
		{ name = "Spellblade", cp = 300 },
		{ name = "Champion", cp = 800 },
		{ name = "Legend", cp = 2000 },
	},
	-- Genre items this vendor buys: the trader's price in coins, plus cpPerCoin CP per coin.
	cpPerCoin = 0.2,
	sellItems = {
		"old_coin",
		"gold_watch",
		"gemstone",
		"gold_bar",
		"strange_idol",
	},
	-- Faction-exclusive offers paid only with contribution points at the listed tier.
	shop = {
		{ id = "fantasy_moonwell_draught", itemId = "moonwell_draught", cpPrice = 20, tier = 2 },
		{ id = "fantasy_beam_moonsilver", cosmeticId = "beam_moonsilver", cpPrice = 150, tier = 2 },
		{
			id = "fantasy_oath_blade",
			itemId = "oath_blade",
			cpPrice = 350,
			tier = 3,
			rarity = "rare",
			level = 12,
		},
		{
			id = "fantasy_oath_blade_masterwork",
			itemId = "oath_blade",
			cpPrice = 1500,
			tier = 5,
			rarity = "epic",
			level = 24,
			prefixes = { "luminous" },
		},
	},
	-- Quests on offer: `rotation.daily` daily quests and `rotation.weekly` weekly quests,
	-- picked from the lists below each day/week (the same for every player).
	rotation = { daily = 3, weekly = 2 },
	quests = {
		-- daily
		{
			id = "relic_hunt",
			name = "Relic Hunt",
			text = "Extract with a relic: a gemstone or a strange idol.",
			rotation = "daily",
			kind = "extract_items",
			items = { "gemstone", "strange_idol" },
			count = 1,
			rewards = { coins = 130, cp = 35 },
		},
		{
			id = "old_coin_tribute",
			name = "Old Coin Tribute",
			text = "Hand in 5 old coins from your stash as tribute to the Oath.",
			rotation = "daily",
			kind = "deliver_items",
			items = { "old_coin" },
			count = 5,
			rewards = { coins = 100, cp = 35 },
		},
		{
			id = "monster_slayer",
			name = "Monster Slayer",
			text = "Drive off a killer with a melee weapon, then extract. The Oath calls it slaying a monster.",
			rotation = "daily",
			kind = "drive_off",
			count = 1,
			rewards = { coins = 150, cp = 40 },
		},
		{
			id = "gilded_haul",
			name = "Gilded Haul",
			text = "Extract with 2 golden treasures: gold bars or gold watches.",
			rotation = "daily",
			kind = "extract_items",
			items = { "gold_bar", "gold_watch" },
			count = 2,
			rewards = { coins = 120, cp = 30 },
		},
		{
			id = "oathbound_raid",
			name = "Oathbound Raid",
			text = "Survive a raid on a fantasy map and extract.",
			rotation = "daily",
			kind = "survive_raids",
			count = 1,
			rewards = { coins = 90, cp = 25 },
		},
		-- weekly
		{
			id = "tribute_of_kings",
			name = "Tribute of Kings",
			text = "Hand in 2 treasures fit for a king: gemstones, gold bars or strange idols.",
			rotation = "weekly",
			kind = "deliver_items",
			items = { "gemstone", "gold_bar", "strange_idol" },
			count = 2,
			rewards = { coins = 600, cp = 250 },
		},
		{
			id = "week_of_monsters",
			name = "Week of Monsters",
			text = "Drive off killers 3 times this week (and live to tell it).",
			rotation = "weekly",
			kind = "drive_off",
			count = 3,
			rewards = { coins = 700, cp = 200, items = { medkit = 1 } },
		},
		{
			id = "relic_keeper",
			name = "Relic Keeper",
			text = "Extract with 3 relics: gemstones, idols, gold bars or gold watches.",
			rotation = "weekly",
			kind = "extract_items",
			items = { "gemstone", "strange_idol", "gold_bar", "gold_watch" },
			count = 3,
			rewards = { coins = 450, cp = 160 },
		},
	},
}

return faction
