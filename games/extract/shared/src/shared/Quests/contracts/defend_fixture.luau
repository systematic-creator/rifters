--!nonstrict
-- OT-164: test-only defend contracts (quests.md section 2.4). testOnly pools are never offered
-- in the game, so these pay nothing and leave the economy sim untouched; a live defend contract
-- comes with a listing that places the map's EX_QuestDefend site and prices it (economy_sim).
return {
	id = "defend_fixture",
	testOnly = true,
	contracts = {
		{
			id = "defend_freight_generator",
			kind = "defend",
			title = "Hold the freight shed",
			target = { count = 1 },
			scope = { maps = { "dust_creek" } },
			faction = "western",
			rank = 2,
			tier = "daily",
			reward = { coins = 50, cp = 20 },
			story = "Something keeps hitting the freight shed generator. Keep it running through three waves.",
		},
		{
			id = "defend_town_beacon",
			kind = "defend",
			title = "Keep the lamp lit",
			target = { count = 2 },
			scope = { maps = { "slasher_town" } },
			tier = "weekly",
			reward = { coins = 240 },
			story = "The town lamp keeps the gremlins honest. Hold it through two nights of waves.",
		},
	},
}
