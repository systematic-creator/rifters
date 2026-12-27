--!nonstrict
-- Slasher Town's small pack thief. Behavior parameters mirror MobBehaviors/pack_thief.
return {
	id = "gremlin",
	genres = { "horror" },
	name = "Gremlin",
	description = "A grey-green scavenger with bright eyes and a sack of stolen trinkets.",
	look = {
		shape = "biped",
		height = 2.6,
		body = { 83, 101, 78 },
		accent = { 55, 68, 54 },
		eyes = { 190, 226, 104 },
		extras = { "ears", "sack" },
	},
	stats = { health = 30, walkSpeed = 9, chaseSpeed = 16, fleeSpeed = 17 },
	senses = { aggro = 35, aggroLit = 35, hearing = 1, leash = 70 },
	chaseLimit = { distance = 50, seconds = 12 }, -- OT-280: long leash (70): a shorter chase
	behavior = { type = "pack_thief", params = { tether = 25 } },
	attacks = {
		{
			id = "steal",
			kind = "steal",
			damage = 3,
			range = 3,
			windup = 0.5,
			recovery = 0.6,
			cooldown = 2,
			effect = { kind = "steal" },
		},
	},
	pack = { min = 3, max = 5, tether = 25 },
	spawn = { weight = 5, respawn = { 70, 120 }, perMarkerMax = 3 },
	loot = {
		chance = 0.6,
		table = {
			rolls = 1,
			-- OT-181 (loot_layers.md section 1, mob layer): what fits the mob, 1 or 2 components
			entries = {
				{ item = "wire", weight = 25, min = 1, max = 1 }, -- chewed wiring: components
				{ item = "gnawed_button", weight = 25, min = 1, max = 1 },
				{ item = "battery", weight = 30, min = 1, max = 1 },
				{ item = "mech_parts", weight = 12, min = 1, max = 1 },
				{ item = "carnival_token", weight = 8, min = 1, max = 1 },
			},
		},
	},
	noise = { alert = { radius = 14, cooldown = 20 } },
	sounds = {
		idle = "mob_gremlin_chitter",
		alert = "mob_gremlin_squeal",
		attack = "mob_gremlin_squeal",
		hurt = "mob_pest_hurt",
		death = "mob_pest_death",
		step = "mob_step_light",
	},
}
