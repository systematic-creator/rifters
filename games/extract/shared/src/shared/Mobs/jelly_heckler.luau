--!nonstrict
-- Wacky World's squat gumdrop nuisance (docs/rosters/cartoon.md, OT-153). In data only: no map
-- places it yet (OT-145 owns Sprinkle Square). Behavior parameters mirror MobBehaviors/guard:
-- it keeps to its post by a sweets stand, stretches up (the eye tell) and does one little
-- in-place body bounce. Step outside its short reach. 13+ slapstick: no stun, knockback,
-- theft, puddle or split on defeat.
return {
	id = "jelly_heckler",
	genres = { "cartoon" },
	name = "Jelly Heckler",
	description = "A squat lime gumdrop on two wide flat feet. It wobbles, it heckles, it bounces.",
	look = {
		shape = "biped",
		height = 2, -- roster band 1.7-2.2
		body = { 150, 210, 70 }, -- opaque lime gumdrop
		accent = { 244, 234, 205 }, -- cream belly
		eyes = { 255, 236, 150 }, -- high button eyes
	},
	stats = { health = 22, walkSpeed = 4, chaseSpeed = 7, fleeSpeed = 8 }, -- roster picks
	senses = { aggro = 14, aggroLit = 14, hearing = 1, leash = 24 },
	-- guard reads postLeash: the roster's short 20-26 stud post leash.
	behavior = { type = "guard", params = { postLeash = 24 } },
	attacks = {
		{
			id = "bounce",
			kind = "slam", -- a soft body bounce, in place
			damage = 3,
			range = 2.8,
			windup = 0.75,
			recovery = 0.8,
			cooldown = 2.8,
		},
	},
	spawn = { weight = 4, respawn = { 80, 120 }, perMarkerMax = 1 },
	loot = {
		chance = 0.4,
		table = {
			rolls = 1,
			-- loot_layers.md section 1, mob layer: what fits a sweets-stand toy; 1 component
			entries = {
				{ item = "rubber_duck", weight = 40, min = 1, max = 1 },
				{ item = "party_popper", weight = 35, min = 1, max = 1 },
				{ item = "plastic", weight = 25, min = 1, max = 1 }, -- component
			},
		},
	},
	-- TODO(OT-161): no slots until verified cartoon audio exists (no invented ids).
	sounds = {},
}
