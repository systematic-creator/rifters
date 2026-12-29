--!nonstrict
-- Dust Creek's dust-caked mine guard. Behavior parameters mirror MobBehaviors/guard.
return {
	id = "prospector_husk",
	genres = { "western" },
	name = "Prospector Husk",
	description = "A dust-caked miner keeps watch beside the ore road, lantern dim and pickaxe ready.",
	look = {
		shape = "biped",
		height = 3.8,
		body = { 103, 91, 72 },
		accent = { 63, 57, 48 },
		eyes = { 224, 178, 83 },
		extras = { "lantern", "pickaxe" },
		-- OT-091: the dim mine lantern, a warm shadowless PointLight on the `lantern` part.
		light = { color = { 255, 186, 104 }, brightness = 1, range = 12 },
	},
	stats = { health = 80, walkSpeed = 4, chaseSpeed = 8, fleeSpeed = 9 },
	senses = { aggro = 20, aggroLit = 20, hearing = 1, leash = 40 },
	-- guard reads postLeash to keep the miner close to its authored post.
	behavior = { type = "guard", params = { postLeash = 40 } },
	attacks = {
		{
			id = "pickaxe_swing",
			kind = "slam",
			damage = 9,
			range = 3.5,
			windup = 1,
			recovery = 0.9,
			cooldown = 3.5,
			effect = { kind = "knockback", studs = 10 },
		},
	},
	spawn = { weight = 3, respawn = { 100, 140 }, perMarkerMax = 1 },
	loot = {
		chance = 0.7,
		table = {
			rolls = 1,
			-- OT-181 (loot_layers.md section 1, mob layer): what fits the mob, 1 or 2 components
			entries = {
				{ item = "scrap_metal", weight = 25, min = 1, max = 1 }, -- mine scrap: components
				{ item = "precious_metal", weight = 2, min = 1, max = 1 }, -- a gold nugget, rarely
				{ item = "old_coin", weight = 22, min = 1, max = 1 },
				{ item = "prospector_pan", weight = 20, min = 1, max = 1 },
				{ item = "weathered_horseshoe", weight = 19, min = 1, max = 1 },
				{ item = "mine_lantern", weight = 12, min = 1, max = 1 },
				-- OT-195: a miner's ration tin, from loot tier 4 (level 25+)
				{ item = "canned_food", weight = 4, min = 1, max = 1, minTier = 4 },
			},
		},
	},
	sounds = {
		idle = "mob_husk_idle",
		alert = "mob_husk_grunt",
		attack = "mob_husk_clank",
		hurt = "mob_humanoid_hurt",
		death = "mob_humanoid_death",
		step = "mob_step_heavy",
	},
}
