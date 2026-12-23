--!nonstrict
-- OT-163: test-only survive-while-hunted contracts (quests.md section 2.3). testOnly pools are
-- never offered in the game, so these pay nothing and leave the economy sim untouched; a live
-- hunted contract comes with a listing that prices it (economy_sim run in that PR).
return {
	id = "hunted_fixture",
	testOnly = true,
	contracts = {
		{
			id = "hunted_lantern_run",
			kind = "survive",
			variant = "hunted",
			warn = "hunted",
			title = "Lantern run",
			target = { count = 2 },
			scope = { genre = "horror" },
			faction = "horror",
			rank = 2,
			tier = "daily",
			reward = { coins = 50, cp = 20 },
			story = "Something follows the lantern bearers. Carry the light through two hunts and get out alive.",
		},
		{
			id = "hunted_dust_dare",
			kind = "survive",
			variant = "hunted",
			warn = "hunted",
			title = "Dust devil's dare",
			target = { count = 6 },
			scope = { maps = { "dust_creek" } },
			faction = "western",
			rank = 3,
			tier = "weekly",
			reward = { coins = 260 },
			story = "Let the creek's drifter chase you through six hunts this week, and walk out every time.",
		},
	},
}
