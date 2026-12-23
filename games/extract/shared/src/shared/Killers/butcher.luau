--!strict
-- Slow patrol and heavy charges, with no stalk phase or chase-speed boost.
return {
	id = "butcher",
	genres = { "horror" },
	name = "The Butcher",
	description = "A towering figure in a work apron. Its heavy steps give it away.",
	look = {
		height = 8.8,
		body = { 101, 76, 45 },
		mask = { 87, 83, 74 },
		crawl = false,
		weapon = { size = { 0.5, 0.85, 3.2 }, color = { 155, 140, 96 } },
	},
	movement = {
		mode = "walk",
		walkSpeed = 7,
		investigateSpeed = 8,
		stalkSpeed = 0,
		runSpeed = 13,
		windupSpeed = 2,
		recoverSpeed = 2,
	},
	senses = {
		sightDark = 23,
		sightLit = 76,
		close = 8,
		fov = 105,
		hearing = 1.15,
	},
	attacks = {
		{
			id = "heavy_charge",
			kind = "lunge",
			damage = 58,
			triggerRange = 11,
			hitRange = 5,
			windup = 1.05,
			lungeSpeed = 32,
			lungeTime = 0.5,
			recovery = 2.4,
			cooldown = 4.5,
		},
	},
	abilities = {},
	behavior = {
		stalk = { enabled = false },
		loseTargetAfter = 5,
		investigateLinger = 6,
		stealthWhileStalking = false,
	},
	territory = { radius = 220, leash = 1.5 },
	chaseLimit = { distance = 110, seconds = 22 }, -- OT-280: the diner back lot and the street beyond it
	toughness = {
		health = 1100,
		regenPerSecond = 12,
		stunThreshold = 100,
		stunSeconds = 2.5,
		stunImmunitySeconds = 8,
		stunDecayPerSecond = 6,
		retreatSeconds = 45,
	},
	sounds = { chase = "chase_butcher", footsteps = "footsteps_heavy", attack = "cleaver_swing" },
}
