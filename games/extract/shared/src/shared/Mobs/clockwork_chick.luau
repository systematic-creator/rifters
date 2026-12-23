--!nonstrict
-- Wacky World's wind-up toy chick (docs/rosters/cartoon.md, OT-153). In data only: no map
-- places it yet (OT-145 owns Sprinkle Square). Behavior parameters mirror MobBehaviors/ambusher:
-- a loose pair at the toy route edges; one notices you close up, dips (the eye tell), pecks
-- once and scurries back to rearm. A step out of range beats it. No lift, projectile or
-- synchronized strike. 13+ slapstick: a blunt toy beak, nothing sharp.
return {
	id = "clockwork_chick",
	genres = { "cartoon" },
	name = "Clockwork Chick",
	description = "A lemon tin egg on pin legs with a blue wind-up plate. One blunt peck, then off it whirs.",
	look = {
		shape = "biped",
		height = 1.6, -- roster band 1.4-1.8
		body = { 248, 222, 96 }, -- lemon tin
		accent = { 80, 128, 206 }, -- blue flank plate
		eyes = { 255, 244, 214 },
		extras = { "tail" }, -- the stub tail
	},
	stats = { health = 25, walkSpeed = 7, chaseSpeed = 13, fleeSpeed = 14 }, -- roster band picks (25: x 1.6 stays whole)
	senses = { aggro = 12, aggroLit = 12, hearing = 1, leash = 32 }, -- home leash 28-36
	-- ambusher reads triggerRange, retreatDistance and rearmSeconds (roster: 7 / 10 / 6).
	behavior = { type = "ambusher", params = { triggerRange = 7, retreatDistance = 10, rearmSeconds = 6 } },
	attacks = {
		{
			id = "peck",
			kind = "bite", -- one blunt toy peck
			damage = 4,
			range = 2.25,
			windup = 0.6,
			recovery = 0.7,
			cooldown = 3,
		},
	},
	pack = { min = 2, max = 2, tether = 18 }, -- a loose pair; roster tether 16-20
	spawn = { weight = 4, respawn = { 80, 120 }, perMarkerMax = 1 },
	loot = {
		chance = 0.5,
		table = {
			rolls = 1,
			-- loot_layers.md section 1, mob layer: clockwork innards; 2 components
			entries = {
				{ item = "mech_parts", weight = 30, min = 1, max = 1 }, -- component
				{ item = "scrap_metal", weight = 30, min = 1, max = 1 }, -- component
				{ item = "party_popper", weight = 30, min = 1, max = 1 },
				{ item = "wind_up_key", weight = 10, min = 1, max = 1 },
				-- OT-195: a spare cell in its clockwork, from loot tier 3 (level 17+)
				{ item = "battery", weight = 5, min = 1, max = 1, minTier = 3 },
			},
		},
	},
	-- TODO(OT-161): no slots until verified cartoon audio exists (no invented ids).
	sounds = {},
}
