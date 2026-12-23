--!strict
-- KILLER ARCHETYPE: The Masked Slasher. Pure data, validated by KillerSchema.
-- See games/extract/docs/killers.md (the KILLER CONTRACT) for every field.
--
-- Plays like this: wanders its territory; on seeing a survivor it STALKS first (keeps
-- 18-34 studs away, freezes and stares when watched), then CHASES with short speed
-- BURSTS, and kills with a telegraphed LUNGE (wind-up, dash, long recovery on a miss).
return {
	id = "masked_slasher",
	genres = { "horror" },
	name = "The Masked Slasher",
	description = "A silent figure in a pale mask. It watches before it runs.",
	look = {
		height = 6.4,
		body = { 34, 30, 30 },
		mask = { 236, 230, 214 },
		eyes = nil, -- no glowing eyes: it is hard to spot in the dark
		crawl = false,
		weapon = { size = { 0.15, 0.5, 2.2 }, color = { 190, 190, 195 } },
	},
	movement = {
		mode = "walk", -- "walk" | "crawl" (low and slow) | "blink" (needs the blink ability)
		walkSpeed = 10,
		investigateSpeed = 12,
		stalkSpeed = 7,
		runSpeed = 17, -- slower than a sprinting survivor (20): it relies on bursts and stamina
		windupSpeed = 3,
		recoverSpeed = 4,
		-- While a burst is faster than a sprinting survivor it turns at most this many
		-- degrees per second: a sharp turn (or a corner) shakes it off. Required by the
		-- schema for any burst at or above sprint speed.
		burstTurnRate = 90,
	},
	senses = {
		sightDark = 26, -- studs it can see a survivor whose flashlight is off
		sightLit = 90, -- studs it can see a survivor whose flashlight is on
		close = 8, -- always senses anyone this close (no line of sight needed)
		fov = 130, -- degrees of vision cone (close range ignores it)
		hearing = 1.0, -- multiplier on noise radius
	},
	attacks = {
		{
			id = "lunge",
			kind = "lunge", -- runtime-supported kinds: "lunge", "swipe"
			damage = 40,
			triggerRange = 9, -- starts the wind-up when the target is this close
			hitRange = 4.5,
			windup = 0.45, -- telegraph: the killer slows and raises its blade
			lungeSpeed = 34,
			lungeTime = 0.35,
			recovery = 1.2, -- slow after the attack: the survivor's chance to get away
			cooldown = 2.4,
		},
	},
	abilities = {
		-- Implemented in shared/src/server/KillerAbilities/burst.luau
		{ id = "burst", speed = 25, duration = 1.4, cooldown = 7, minDistance = 10, maxDistance = 35 },
	},
	behavior = {
		stalk = {
			enabled = true,
			minDistance = 18,
			maxDistance = 34,
			minSeconds = 5,
			maxSeconds = 9,
			breakDistance = 13, -- the survivor came too close: chase
			breakOnSprint = true, -- the survivor ran: chase
			freezeWhenWatched = true, -- stands still and stares while being looked at
			watchedBreakSeconds = 2.5, -- stared at this long: chase
		},
		loseTargetAfter = 5,
		investigateLinger = 3,
		stealthWhileStalking = true, -- no footsteps or chase music while stalking
	},
	territory = { radius = 110, leash = 1.8 }, -- marker attribute TerritoryRadius overrides radius
	chaseLimit = { distance = 170, seconds = 30 }, -- OT-280: roaming boss: a real chase, but not across the whole map
	toughness = {
		health = 900,
		regenPerSecond = 12,
		stunThreshold = 100,
		stunSeconds = 2.5,
		stunImmunitySeconds = 8,
		stunDecayPerSecond = 6,
		retreatSeconds = 40,
	},
	sounds = { chase = "chase_slasher", footsteps = "killer_footsteps", attack = "killer_lunge" },
}
