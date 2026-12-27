--!nonstrict
-- Dust Creek's circling pair. Behavior parameters mirror MobBehaviors/circler.
return {
	id = "dust_coyote",
	genres = { "western" },
	name = "Dust Coyote",
	description = "A dust-grey coyote circles the trail in a pair, eyes bright under the western dusk.",
	look = {
		shape = "quadruped",
		height = 1.7,
		body = { 112, 99, 82 },
		accent = { 65, 59, 51 },
		eyes = { 238, 194, 91 },
		extras = { "tail" },
	},
	stats = { health = 35, walkSpeed = 10, chaseSpeed = 16, fleeSpeed = 17 },
	senses = { aggro = 40, aggroLit = 40, hearing = 1, leash = 80 },
	chaseLimit = { distance = 60, seconds = 14 }, -- OT-280: long leash (80): a shorter chase
	-- circler reads circleRadius and giveUpSeconds while one coyote distracts at range.
	behavior = { type = "circler", params = { circleRadius = 14, giveUpSeconds = 12 } },
	attacks = {
		{
			id = "pounce",
			kind = "bite",
			damage = 5,
			range = 3,
			windup = 0.5,
			recovery = 0.6,
			cooldown = 2,
		},
	},
	pack = { min = 2, max = 2, tether = 20 },
	spawn = { weight = 5, respawn = { 80, 120 }, perMarkerMax = 1 },
	loot = {
		chance = 0.5,
		table = {
			rolls = 1,
			-- OT-181 (loot_layers.md section 1, mob layer): what fits the mob, 1 or 2 components
			entries = {
				{ item = "leather", weight = 20, min = 1, max = 1 }, -- hide: the fitting components
				{ item = "cloth", weight = 15, min = 1, max = 1 }, -- a torn bandana
				{ item = "coyote_charm", weight = 20, min = 1, max = 1 },
				{ item = "saloon_token", weight = 35, min = 1, max = 1 },
				{ item = "canned_food", weight = 10, min = 1, max = 1 }, -- scavenged from camps
			},
		},
	},
	sounds = {
		idle = "mob_coyote_idle",
		alert = "mob_coyote_yip",
		attack = "mob_coyote_growl",
		hurt = "mob_canid_hurt",
		death = "mob_canid_death",
		step = "mob_step_light",
	},
}
