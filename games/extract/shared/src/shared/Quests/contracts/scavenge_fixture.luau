--!nonstrict
-- OT-166: test-only scavenge contracts (quests.md section 2.4). They name loot-only ItemDb ids
-- (no shop sells them). testOnly pools are never offered in the game, so these pay nothing and
-- leave the economy sim untouched; a live scavenge contract comes with a listing that prices
-- it (economy_sim run in that PR).
return {
	id = "scavenge_fixture",
	testOnly = true,
	contracts = {
		{
			id = "scavenge_porcelain_pieces",
			kind = "scavenge",
			title = "Porcelain pieces",
			target = { items = { "porcelain_fragment", "porcelain_doll" }, count = 3 },
			scope = { maps = { "slasher_town" } },
			faction = "horror",
			rank = 1,
			tier = "daily",
			reward = { coins = 50, cp = 20 },
			story = "The toy shop's dolls keep turning up in pieces. Bring three out and we will learn why.",
		},
		{
			id = "scavenge_frontier_keepsakes",
			kind = "scavenge",
			title = "Frontier keepsakes",
			target = { items = { "weathered_horseshoe", "engraved_spurs" }, count = 6 },
			scope = { genre = "western" },
			tier = "weekly",
			reward = { coins = 240 },
			story = "A collector pays for real trail keepsakes. Only what you find out there counts.",
		},
	},
}
