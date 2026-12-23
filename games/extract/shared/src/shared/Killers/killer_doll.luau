--!strict
-- KILLER ARCHETYPE: The Killer Doll. Pure data, validated by KillerSchema.
-- See games/extract/docs/killers.md (the KILLER CONTRACT) for every field.
--
-- Plays like this: a small porcelain doll that crawls around a tiny territory (the toy
-- shop). A MUSIC BOX tune gives it away before you see it. It only moves while nobody is
-- looking: it freezes while watched during the stalk (behavior.stalk.freezeWhenWatched)
-- and during the chase (ability still_when_watched). Look away and it scuttles at you
-- with a quick, short chase. Its swipe is weak and it is easy to drive off, but hard to
-- catch in the act.
return {
	id = "killer_doll",
	genres = { "horror" },
	name = "The Killer Doll",
	description = "A cracked porcelain doll. It only moves when you look away.",
	look = {
		height = 2.5,
		body = { 196, 170, 186 }, -- faded pink dress
		mask = { 244, 236, 228 }, -- porcelain face
		eyes = { 120, 200, 255 }, -- glassy blue glow
		crawl = true,
		weapon = { size = { 0.1, 0.25, 0.9 }, color = { 205, 205, 210 } }, -- sewing scissors
	},
	movement = {
		mode = "crawl",
		walkSpeed = 6, -- slow wander
		investigateSpeed = 9,
		stalkSpeed = 8,
		runSpeed = 17, -- quick, short chase (still below the sprint speed of 20)
		windupSpeed = 2,
		recoverSpeed = 3,
	},
	senses = {
		sightDark = 22,
		sightLit = 70,
		close = 6,
		fov = 160, -- glass eyes, wide stare
		hearing = 1.1,
	},
	attacks = {
		{
			id = "snip",
			kind = "swipe",
			damage = 15, -- weak: the danger is that it keeps coming back
			triggerRange = 4.5,
			hitRange = 4,
			windup = 0.4, -- the scissors glow and open
			recovery = 1.0,
			cooldown = 1.5,
		},
	},
	abilities = {
		-- Implemented in shared/src/server/KillerAbilities/still_when_watched.luau
		{ id = "still_when_watched", freezeSeconds = 0.3 },
		-- Implemented in shared/src/server/KillerAbilities/music_box.luau
		{ id = "music_box", radius = 40, cooldown = 7, firstDelay = 3 },
	} :: { any }, -- params differ per ability
	behavior = {
		stalk = {
			enabled = true,
			minDistance = 8,
			maxDistance = 20,
			minSeconds = 6,
			maxSeconds = 12, -- patient: creeps closer between glances
			breakDistance = 6,
			breakOnSprint = true,
			freezeWhenWatched = true, -- stands perfectly still while looked at
			watchedBreakSeconds = 6, -- stare too long and it stops pretending
		},
		loseTargetAfter = 3, -- easy to lose: break line of sight and it gives up
		investigateLinger = 5,
		stealthWhileStalking = true, -- no footsteps: only the music box gives it away
	},
	territory = { radius = 45, leash = 1.5 }, -- tiny: it never leaves the toy shop for long
	chaseLimit = { distance = 55, seconds = 10 }, -- OT-280: never far from the toy shop
	toughness = {
		health = 500, -- still the frailest killer, but above a catalog machete's total damage
		regenPerSecond = 4,
		stunThreshold = 60,
		stunSeconds = 2,
		stunImmunitySeconds = 6,
		stunDecayPerSecond = 6,
		retreatSeconds = 30, -- but it comes back soon
	},
	sounds = { chase = "chase_music_box", footsteps = "footsteps_tiny", attack = "scissors_snip" },
}
