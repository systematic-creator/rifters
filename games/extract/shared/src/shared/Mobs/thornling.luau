--!nonstrict
-- Forest Cabin's root-and-twig ambusher. Behavior parameters mirror MobBehaviors/ambusher.
return {
	id = "thornling",
	genres = { "horror" },
	name = "Thornling",
	description = "A crouched stump-shape that darts from the tree line and retreats into the fog.",
	look = {
		shape = "crawler",
		height = 1.8,
		body = { 86, 61, 38 },
		accent = { 86, 112, 63 },
		eyes = { 240, 175, 65 },
		extras = { "leaves", "spikes" },
	},
	stats = { health = 40, walkSpeed = 6, chaseSpeed = 15, fleeSpeed = 16 },
	senses = { aggro = 14, aggroLit = 14, hearing = 1, leash = 50 },
	-- ambusher reads triggerRange, retreatDistance and rearmSeconds for its dart-and-retreat loop.
	behavior = { type = "ambusher", params = { triggerRange = 8, retreatDistance = 20, rearmSeconds = 6 } },
	attacks = {
		{
			id = "dart",
			kind = "bite",
			damage = 7,
			range = 3,
			windup = 0.5,
			recovery = 0.6,
			cooldown = 2,
		},
	},
	spawn = { weight = 5, respawn = { 80, 120 }, perMarkerMax = 1 },
	loot = {
		chance = 0.55,
		table = {
			rolls = 1,
			-- OT-181 (loot_layers.md section 1, mob layer): what fits the mob, 1 or 2 components
			entries = {
				{ item = "bramble_knot", weight = 45, min = 1, max = 1 },
				{ item = "lumber", weight = 30, min = 1, max = 1 }, -- deadwood: components
				{ item = "chemicals", weight = 15, min = 1, max = 1 }, -- sap
				{ item = "wisp_glass", weight = 10, min = 1, max = 1 }, -- a glint caught in its thorns
			},
		},
	},
	sounds = {
		idle = "mob_thorn_creak",
		attack = "mob_thorn_dart",
		hurt = "mob_plant_hurt",
		death = "mob_plant_death",
		step = "mob_step_light",
	},
}
