--!strict
-- KILLER ARCHETYPE: The Clown. Pure data, validated by KillerSchema.
-- See games/extract/docs/killers.md (the KILLER CONTRACT) for every field.
--
-- Plays like this: haunts a small territory (the carnival). It is loud, not sneaky: it
-- LAUGHS on a cooldown when survivors are near, which tells it where everyone within
-- about 60 studs is (and tells them it is coming). It stalks only briefly and never
-- freezes when watched (it plays to the crowd), then CHASES in an ERRATIC weave of
-- lurches and stumbling pauses, and attacks with a quick, short SWIPE.
return {
	id = "carnival_clown",
	genres = { "horror" },
	name = "The Clown",
	description = "A grinning carnival clown. You hear it laugh long before it finds you.",
	look = {
		height = 6.8,
		body = { 150, 32, 44 }, -- faded red costume
		mask = { 240, 236, 226 }, -- white face paint
		eyes = { 255, 214, 70 }, -- glowing yellow: easy to spot, it wants to be seen
		crawl = false,
		weapon = { size = { 0.7, 0.7, 1.8 }, color = { 92, 60, 150 } }, -- an oversized mallet
	},
	movement = {
		mode = "walk",
		walkSpeed = 9,
		investigateSpeed = 12,
		stalkSpeed = 8,
		runSpeed = 15, -- slow base chase: the erratic lurches (23) make up the distance
		windupSpeed = 5,
		recoverSpeed = 6,
		-- The erratic lurch (23) is faster than a sprint: turn slowly so it can be juked (D17).
		burstTurnRate = 120,
	},
	senses = {
		sightDark = 24,
		sightLit = 80,
		close = 7,
		fov = 150, -- wide eyes, but it mostly finds people by laughing and listening
		hearing = 1.3,
	},
	attacks = {
		{
			id = "swipe",
			kind = "swipe", -- short reach, quick: not the Masked Slasher's lunge
			damage = 30,
			triggerRange = 6,
			hitRange = 5,
			windup = 0.35, -- the mallet glows and goes up
			recovery = 0.9,
			cooldown = 1.8,
		},
	},
	abilities = {
		-- Implemented in shared/src/server/KillerAbilities/laugh.luau
		{
			id = "laugh",
			radius = 60, -- survivors this close are revealed
			revealSeconds = 3, -- how long the killer keeps tracking them
			revealInterval = 0.5, -- refresh rate of the reveal while it lasts
			noiseRadius = 90, -- the laugh is a tell: other survivors hear it too
			cooldown = 18,
			firstDelay = 8, -- no laugh right after spawning
		},
		-- Implemented in shared/src/server/KillerAbilities/erratic.luau
		{
			id = "erratic",
			lurchSpeed = 23,
			lurchSeconds = { 0.5, 0.9 },
			stumbleSpeed = 2, -- 0 would stand still; a shuffle reads better
			stumbleSeconds = { 0.3, 0.6 },
			steadySeconds = { 0.8, 1.6 }, -- normal runSpeed between lurches
			minDistance = 5, -- closer than this the swipe takes over
			maxDistance = 45,
		},
	} :: { any }, -- params differ per ability
	behavior = {
		stalk = {
			enabled = true,
			minDistance = 12,
			maxDistance = 24,
			minSeconds = 2,
			maxSeconds = 4, -- impatient: a short stalk, then the chase
			breakDistance = 9,
			breakOnSprint = true,
			freezeWhenWatched = false, -- it does not hide from being seen
			watchedBreakSeconds = 1.5,
		},
		loseTargetAfter = 4,
		investigateLinger = 4,
		stealthWhileStalking = false, -- footsteps and chase music all the way
	},
	territory = { radius = 70, leash = 1.6 }, -- small: it stays near the carnival
	chaseLimit = { distance = 70, seconds = 15 }, -- OT-280: stays near the carnival
	toughness = {
		health = 700,
		regenPerSecond = 10,
		stunThreshold = 90,
		stunSeconds = 2.5,
		stunImmunitySeconds = 8,
		stunDecayPerSecond = 6,
		retreatSeconds = 45,
	},
	sounds = { chase = "chase_calliope", footsteps = "footsteps_squeak", attack = "mallet_hit" },
}
