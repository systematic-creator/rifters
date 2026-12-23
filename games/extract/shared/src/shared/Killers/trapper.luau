--!strict
-- KILLER ARCHETYPE: The Trapper. Pure data, validated by KillerSchema.
-- See games/extract/docs/killers.md (the KILLER CONTRACT) for every field.
--
-- Plays like this: a patient, heavy hunter. While it WANDERS its medium territory it sets
-- a BEAR TRAP every 20-30 s (at most 6 at once; ability traps). A trap clicks when armed,
-- and a survivor who steps on one is hurt and slowed, and the snap is loud enough for the
-- Trapper to hear and come looking. It stalks from far away and is not put off by being
-- watched or by survivors running (they may run into its traps), then chases slowly and
-- swings a heavy, well-telegraphed hook.
return {
	id = "trapper",
	genres = { "western" },
	name = "The Trapper",
	description = "A hulking hunter in a rusted mask. Watch where you step.",
	look = {
		height = 7,
		body = { 72, 58, 44 }, -- worn leather
		mask = { 120, 112, 100 }, -- rusted metal mask
		eyes = nil,
		crawl = false,
		weapon = { size = { 0.3, 1.6, 1.2 }, color = { 110, 104, 96 } }, -- a heavy iron hook
	},
	movement = {
		mode = "walk",
		walkSpeed = 8, -- unhurried patrol
		investigateSpeed = 12,
		stalkSpeed = 6,
		runSpeed = 14, -- slow chase: its traps do the catching
		windupSpeed = 3,
		recoverSpeed = 4,
	},
	senses = {
		sightDark = 30,
		sightLit = 85,
		close = 8,
		fov = 110,
		hearing = 1.4, -- listens for its traps
	},
	attacks = {
		{
			id = "hook",
			kind = "swipe",
			damage = 35,
			triggerRange = 7,
			hitRange = 5.5,
			windup = 0.6, -- a long, readable wind-up: the hook glows and draws back
			recovery = 1.3,
			cooldown = 2.6,
		},
	},
	abilities = {
		-- Implemented in shared/src/server/KillerAbilities/traps.luau
		{
			id = "traps",
			interval = { 20, 30 }, -- seconds between traps while wandering
			firstDelay = 10,
			maxTraps = 6, -- the oldest is removed when a 7th is set
			minSpacing = 12, -- no new trap this close to another
			armSeconds = 1.5, -- placed -> armed (clicks)
			triggerRadius = 2.5,
			damage = 15, -- never more than 20 per trap
			slowFactor = 0.4, -- 60% slow
			slowSeconds = 3,
			noiseRadius = 80, -- the snap: the Trapper (and others) hear it
			lifetime = 240, -- a trap rusts away after this
			groundOffset = 3, -- root to ground for a walking body (hip 2 + half the root)
		},
	} :: { any }, -- params differ per ability
	behavior = {
		stalk = {
			enabled = true,
			minDistance = 22,
			maxDistance = 40, -- stalks from far away
			minSeconds = 6,
			maxSeconds = 10,
			breakDistance = 14,
			breakOnSprint = false, -- lets survivors run: they may run into a trap
			freezeWhenWatched = false, -- keeps closing in while watched
			watchedBreakSeconds = 4,
		},
		loseTargetAfter = 7,
		investigateLinger = 6,
		stealthWhileStalking = true,
	},
	territory = { radius = 130, leash = 1.6 },
	chaseLimit = { distance = 150, seconds = 28 }, -- OT-280: patient hunter: its traps do the catching
	toughness = {
		health = 1000,
		regenPerSecond = 10,
		stunThreshold = 110,
		stunSeconds = 2.5,
		stunImmunitySeconds = 9,
		stunDecayPerSecond = 6,
		retreatSeconds = 50,
	},
	sounds = { chase = "chase_drums", footsteps = "footsteps_chain", attack = "hook_swing" },
}
