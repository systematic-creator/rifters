--!strict
-- KILLER ARCHETYPE: The Thornmother. Pure data, validated by KillerSchema.
-- See games/extract/docs/killers.md (the KILLER CONTRACT) for every field, and
-- games/extract/docs/bosses.md (OT-227, D116, D124) for her place in the roster.
--
-- Forest Cabin's region boss (D116): the old root the Thornlings grew from. Related to the
-- Thornling, not a copy (D124): the same bark brown, moss green and amber eyes, but tall and
-- slow, a mother-tree that walks. Plays like this: she stays still among the pines (she does
-- not move while watched, like a tree), then comes on slowly and heavily. Her attack is a
-- ROOT SLAM: a long, readable wind-up as she rears back, then a wide sweep in front of her
-- that hits anyone close. Between slams she lurches forward in short root SURGES (ability
-- burst) that are still slower than a sprinting survivor. A large territory: the whole
-- forest is hers. 13+: unsettling, never gory.
return {
	id = "thornmother",
	genres = { "horror" },
	name = "The Thornmother",
	description = "A tall knot of roots and bark that walks between the pines. The Thornlings came from her.",
	look = {
		height = 9,
		body = { 86, 61, 38 }, -- bark brown, the Thornling's body colour
		mask = { 86, 112, 63 }, -- a mossy face of leaves, the Thornling's accent
		eyes = { 240, 175, 65 }, -- the Thornling's amber eyes: readable in the fog
		crawl = false,
		weapon = { size = { 0.9, 0.9, 3.2 }, color = { 70, 52, 34 } }, -- a heavy root limb
	},
	movement = {
		mode = "walk",
		walkSpeed = 7, -- heavy and slow
		investigateSpeed = 9,
		stalkSpeed = 5,
		runSpeed = 14, -- slower than the Masked Slasher (17): she relies on surges and reach
		windupSpeed = 1,
		recoverSpeed = 3,
	},
	senses = {
		sightDark = 24,
		sightLit = 85,
		close = 9, -- feels footsteps through her roots
		fov = 120,
		hearing = 1.2,
	},
	attacks = {
		{
			id = "root_slam",
			kind = "swipe", -- a wide sweep in front of her: the root slam
			damage = 40,
			triggerRange = 8,
			hitRange = 6.5, -- long reach: roots, not a blade
			windup = 0.9, -- the longest of any region boss: she rears back and creaks
			recovery = 1.6, -- slow to recover: the survivor's chance to get away
			cooldown = 3,
		},
	},
	abilities = {
		-- Implemented in shared/src/server/KillerAbilities/burst.luau: a short root surge,
		-- still below sprint speed (20), so it needs no turn-rate limit.
		{ id = "burst", speed = 19, duration = 1.6, cooldown = 9, minDistance = 10, maxDistance = 30 },
	},
	behavior = {
		stalk = {
			enabled = true,
			minDistance = 20,
			maxDistance = 36,
			minSeconds = 6,
			maxSeconds = 12,
			breakDistance = 12,
			breakOnSprint = true,
			freezeWhenWatched = true, -- watched, she is just another tree...
			watchedBreakSeconds = 3, -- ...until she is not
		},
		loseTargetAfter = 6,
		investigateLinger = 5,
		stealthWhileStalking = true,
	},
	territory = { radius = 140, leash = 1.8 }, -- the Build marker's TerritoryRadius covers the map
	chaseLimit = { distance = 170, seconds = 30 }, -- OT-280: roaming boss: a real chase across the woods, then home
	toughness = {
		health = 1400, -- bosses.md: about 1400 (tunable); squad scaling and levels apply on top
		regenPerSecond = 12,
		stunThreshold = 140, -- hard to stagger: she is mostly wood
		stunSeconds = 2,
		stunImmunitySeconds = 10,
		stunDecayPerSecond = 7,
		retreatSeconds = 60,
	},
	-- Verified audio only: the existing Thornling creak for her steps; the chase and slam reuse
	-- the roster's verified tracks.
	sounds = { chase = "chase_slasher", footsteps = "mob_thorn_creak", attack = "killer_lunge" },
}
