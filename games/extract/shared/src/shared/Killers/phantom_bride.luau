--!strict
-- KILLER ARCHETYPE: The Phantom Bride. Pure data, validated by KillerSchema.
-- See games/extract/docs/killers.md (the KILLER CONTRACT) for every field.
--
-- Plays like this: a ghost that keeps to the edge of your awareness. While it STALKS it
-- fades almost out of sight (ability stealth), only its faint eyes showing, and lingers
-- far away for a long time. Looking at it does not freeze it: it makes it come for you.
-- When it chases it is fully visible again (the tell), moves slowly, and closes the gap
-- with a SHORT BLINK (ability blink): a creak and a shimmer, then it appears a few
-- studs closer along a clear line toward where it last saw you. Its attack is a slow,
-- well-telegraphed reach. A small territory: it haunts one place.
return {
	id = "phantom_bride",
	genres = { "horror" },
	name = "The Phantom Bride",
	description = "A pale figure in a torn veil. You only see her when she wants you to.",
	look = {
		height = 6.6,
		body = { 226, 224, 232 }, -- faded white dress
		mask = { 238, 238, 244 }, -- the veil
		eyes = { 170, 220, 255 }, -- cold blue glow: the only part that stays visible
		crawl = false,
		weapon = { size = { 0.6, 0.6, 1.1 }, color = { 96, 74, 96 } }, -- a withered bouquet
	},
	movement = {
		mode = "blink", -- requires the blink ability (below)
		walkSpeed = 8,
		investigateSpeed = 10,
		stalkSpeed = 9,
		runSpeed = 13, -- slow on foot: the blink closes the distance
		windupSpeed = 2,
		recoverSpeed = 4,
	},
	senses = {
		sightDark = 34,
		sightLit = 80,
		close = 6,
		fov = 140,
		hearing = 0.8,
	},
	attacks = {
		{
			id = "reach",
			kind = "lunge",
			damage = 35,
			triggerRange = 7,
			hitRange = 4,
			windup = 0.6, -- she raises the bouquet; it glows
			lungeSpeed = 24,
			lungeTime = 0.25,
			recovery = 1.4,
			cooldown = 2.8,
		},
	},
	abilities = {
		-- Implemented in shared/src/server/KillerAbilities/stealth.luau
		{
			id = "stealth",
			stalkTransparency = 0.85, -- almost invisible while stalking
			eyeTransparency = 0.4, -- the eyes stay faintly visible (fair to spot)
			fadeSeconds = 1.5, -- fades out slowly; comes back at once when it stops stalking
		},
		-- Implemented in shared/src/server/KillerAbilities/blink.luau
		{
			id = "blink",
			cooldown = 10,
			firstDelay = 2, -- not the instant a chase starts
			tellSeconds = 0.6, -- creak and shimmer before it moves
			tellSound = "bride_blink",
			blinkDistance = 14, -- at most this far per blink
			keepDistance = 6, -- lands at least this far from where it last saw you
			minTargetDistance = 12, -- no blink when already close (the reach takes over)
			maxTargetDistance = 45,
			groundOffset = 3, -- root to ground for a walking body (hip 2 + half the root)
		},
	} :: { any }, -- params differ per ability
	behavior = {
		stalk = {
			enabled = true,
			minDistance = 24,
			maxDistance = 38, -- the edge of awareness
			minSeconds = 8,
			maxSeconds = 14, -- lingers
			breakDistance = 12,
			breakOnSprint = true,
			freezeWhenWatched = false, -- being seen does not stop it...
			watchedBreakSeconds = 1.5, -- ...it makes it come for you
		},
		loseTargetAfter = 6,
		investigateLinger = 4,
		stealthWhileStalking = true,
	},
	territory = { radius = 60, leash = 1.6 }, -- haunts one place
	chaseLimit = { distance = 60, seconds = 14 }, -- OT-280: haunts one place
	toughness = {
		health = 800,
		regenPerSecond = 14,
		stunThreshold = 90,
		stunSeconds = 2.5,
		stunImmunitySeconds = 8,
		stunDecayPerSecond = 6,
		retreatSeconds = 60,
	},
	sounds = { chase = "chase_choir", footsteps = "footsteps_fabric", attack = "ghost_whoosh" },
}
