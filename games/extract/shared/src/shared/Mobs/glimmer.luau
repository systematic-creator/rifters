--!nonstrict
-- Forest Cabin's drifting lantern-light. Behavior parameters mirror MobBehaviors/drifter.
return {
	id = "glimmer",
	genres = { "horror" },
	name = "Glimmer",
	description = "A pale lantern-light that hums through the clearing and fades when the beam turns bright.",
	look = {
		shape = "orb",
		height = 1.2,
		body = { 164, 224, 190 },
		accent = { 104, 179, 190 },
		eyes = { 220, 255, 225 },
		extras = { "lantern" },
		-- OT-091: a faint cool glow on the Core (orb lights stay at brightness 0.6, range 8 or less).
		light = { color = { 186, 255, 214 }, brightness = 0.5, range = 7 },
	},
	stats = { health = 20, walkSpeed = 3, chaseSpeed = 7, fleeSpeed = 10 },
	senses = { aggro = 30, aggroLit = 8, hearing = 1, leash = 60 },
	-- drifter reads avoidDistance when choosing how far to pop away from a bright light.
	behavior = { type = "drifter", params = { avoidDistance = 8 } },
	attacks = {
		{
			id = "drain",
			kind = "drain",
			damage = 0,
			range = 4,
			windup = 0.6,
			recovery = 0.8,
			cooldown = 4,
			effect = { kind = "drain_battery", seconds = 12 },
		},
	},
	spawn = { weight = 3, respawn = { 90, 130 }, perMarkerMax = 1 },
	loot = {
		chance = 0.4,
		table = {
			rolls = 1,
			-- OT-181 (loot_layers.md section 1, mob layer): what fits the mob, 1 or 2 components
			entries = {
				{ item = "glass", weight = 55, min = 1, max = 1 }, -- its shell: the fitting component
				{ item = "wisp_glass", weight = 30, min = 1, max = 1 },
				{ item = "battery", weight = 10, min = 1, max = 1 }, -- it feeds on light
			},
		},
	},
	sounds = {
		idle = "mob_wisp_hum",
		attack = "mob_wisp_pop",
		hurt = "mob_hit",
		death = "mob_death",
		step = "mob_step_light",
	},
}
