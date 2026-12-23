--!nonstrict
-- OT-165: test-only escort contracts (quests.md section 2.4). testOnly pools are never offered
-- in the game, so these pay nothing and leave the economy sim untouched; a live escort contract
-- comes with a listing that places the map's escort markers and prices it (economy_sim).
return {
	id = "escort_fixture",
	testOnly = true,
	contracts = {
		{
			id = "escort_lamplighter",
			kind = "escort",
			title = "The lamplighter",
			target = { count = 1, to = "marker" },
			scope = { maps = { "slasher_town" } },
			faction = "horror",
			rank = 2,
			tier = "daily",
			reward = { coins = 50, cp = 20 },
			story = "The lamplighter will not cross town alone after dark. Walk them to the chapel.",
		},
		{
			id = "escort_surveyor",
			kind = "escort",
			title = "The surveyor",
			target = { count = 2, to = "extract" },
			scope = { maps = { "dust_creek" } },
			tier = "weekly",
			reward = { coins = 240 },
			story = "A surveyor needs to reach the road out. Keep them moving and keep them close.",
		},
	},
}
