--!strict
-- The Shade follows flashlight beams and loses its target quickly in darkness.
return {
	id = "shade",
	genres = { "western" },
	name = "The Shade",
	description = "A pale shape with bright eyes. It turns toward a flashlight before you see it.",
	look = {
		height = 6.1,
		body = { 191, 198, 210 },
		eyes = { 155, 226, 255 },
		crawl = false,
	},
	movement = {
		mode = "walk",
		walkSpeed = 12,
		investigateSpeed = 13,
		stalkSpeed = 0,
		runSpeed = 18,
		windupSpeed = 2,
		recoverSpeed = 5,
	},
	senses = {
		sightDark = 2,
		sightLit = 150,
		close = 2,
		fov = 175,
		hearing = 0.3,
	},
	attacks = {
		{
			id = "pale_swipe",
			kind = "swipe",
			damage = 30,
			triggerRange = 5.5,
			hitRange = 4.5,
			windup = 0.35,
			recovery = 0.95,
			cooldown = 1.85,
		},
	},
	abilities = {},
	behavior = {
		stalk = { enabled = false },
		loseTargetAfter = 3,
		investigateLinger = 2,
		stealthWhileStalking = false,
	},
	territory = { radius = 120, leash = 1.6 },
	chaseLimit = { distance = 75, seconds = 16 }, -- OT-280: a territorial elite: breaks off sooner
	toughness = {
		health = 900,
		regenPerSecond = 12,
		stunThreshold = 100,
		stunSeconds = 2.5,
		stunImmunitySeconds = 8,
		stunDecayPerSecond = 6,
		retreatSeconds = 40,
	},
	sounds = { chase = "chase_hum", footsteps = "footsteps_shuffle", attack = "killer_lunge" },
}
