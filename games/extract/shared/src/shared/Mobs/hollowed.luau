--!nonstrict
-- Hollowed Townsfolk are cursed, vacant locals; the game text never labels them otherwise.
return {
	id = "hollowed",
	genres = { "horror" },
	name = "Hollowed Townsfolk",
	description = "A pale townsfolk figure that murmurs old closing-time reminders.",
	look = {
		shape = "biped",
		height = 5,
		body = { 139, 143, 132 },
		accent = { 91, 96, 91 },
		eyes = { 183, 205, 166 },
		extras = { "lantern" },
	},
	stats = { health = 90, walkSpeed = 4, chaseSpeed = 8, fleeSpeed = 8 },
	senses = { aggro = 22, aggroLit = 33, hearing = 1, leash = 90 },
	chaseLimit = { distance = 60, seconds = 15 }, -- OT-280: long leash (90): a shorter chase
	behavior = { type = "shambler", params = {} },
	attacks = {
		{
			id = "grab",
			kind = "grab",
			damage = 6,
			range = 3,
			windup = 0.8,
			recovery = 0.8,
			cooldown = 3,
			effect = { kind = "slow", factor = 0.4, seconds = 1.2 },
		},
	},
	spawn = { weight = 3, respawn = { 90, 130 }, perMarkerMax = 1 },
	loot = {
		chance = 0.7,
		table = {
			rolls = 1,
			-- OT-181 (loot_layers.md section 1, mob layer): what fits the mob, 1 or 2 components
			entries = {
				{ item = "cloth", weight = 30, min = 1, max = 1 }, -- torn clothes: components
				{ item = "paper", weight = 15, min = 1, max = 1 },
				{ item = "cassette_tape", weight = 15, min = 1, max = 1 },
				{ item = "canned_food", weight = 17, min = 1, max = 1 },
				{ item = "polaroid_photo", weight = 8, min = 1, max = 1 },
				{ item = "unmarked_vhs_tape", weight = 10, min = 1, max = 1 },
				{ item = "old_coin", weight = 5, min = 1, max = 1 },
				-- OT-195: a field dressing it carried, from loot tier 2 (level 9+)
				{ item = "bandage", weight = 5, min = 1, max = 1, minTier = 2 },
			},
		},
	},
	noise = { alert = { radius = 18, cooldown = 25 } },
	sounds = {
		idle = "mob_hollowed_mutter",
		alert = "mob_hollowed_groan",
		attack = "mob_hollowed_groan",
		hurt = "mob_humanoid_hurt",
		death = "mob_humanoid_death",
		step = "mob_step_heavy",
	},
}
