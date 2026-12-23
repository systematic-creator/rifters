--!strict
-- KILLER ARCHETYPE: Jack-in-the-Box. Pure data, validated by KillerSchema.
-- See games/extract/docs/killers.md (the KILLER CONTRACT) for every field, and
-- games/extract/docs/rosters/cartoon.md (OT-153) for the design brief. Wacky World's elite
-- (bosses.md; look per D134: a lanky spring-limbed jester, here rising from the roster's
-- lavender pop-up box). In data only: no map places it yet (OT-145 owns Sprinkle Square).
--
-- Plays like this: tucked by a toy display in plain sight (never disguised as loot), it
-- watches briefly, then bobs over on its springs and does one close POP-AND-BUMP swipe.
-- The crooked cream lid is the tell: it is the rig's Weapon part, so the stock wind-up makes
-- it glow. Back off as the lid lights and walk past once it settles. No freeze-when-watched
-- (that is the Killer Doll's), no teleport, no attack through a prop. 13+ slapstick only.
return {
	id = "jack_in_the_box",
	genres = { "cartoon" },
	name = "Jack-in-the-Box",
	description = "A lanky jester on coiled springs, bobbing out of a lavender toy box. Watch the lid.",
	look = {
		height = 4.8, -- roster band 4.2-4.8, lid to crown
		body = { 176, 150, 214 }, -- lavender painted wood
		mask = { 238, 228, 204 }, -- matte cream face and lid
		eyes = { 255, 214, 90 }, -- warm-yellow toy eyes
		crawl = false,
		weapon = { size = { 2.4, 0.25, 2.4 }, color = { 238, 228, 204 } }, -- the crooked lid
	},
	movement = {
		mode = "walk",
		walkSpeed = 5,
		investigateSpeed = 8,
		stalkSpeed = 4,
		runSpeed = 14,
		windupSpeed = 2, -- it compresses like a spring
		recoverSpeed = 3,
	},
	senses = {
		sightDark = 22,
		sightLit = 75,
		close = 6,
		fov = 150,
		hearing = 1.1,
	},
	attacks = {
		{
			id = "pop_swipe",
			kind = "swipe", -- one close pop-and-bump
			damage = 22,
			triggerRange = 5,
			hitRange = 3.5,
			windup = 0.8, -- the lid lip lights
			recovery = 1.5,
			cooldown = 3.2,
		},
	},
	abilities = {},
	behavior = {
		stalk = {
			enabled = true, -- observes briefly before it approaches
			minDistance = 10,
			maxDistance = 20,
			minSeconds = 1.5,
			maxSeconds = 3,
			breakDistance = 7,
			breakOnSprint = true,
			freezeWhenWatched = false,
			watchedBreakSeconds = 2,
		},
		loseTargetAfter = 4,
		investigateLinger = 3,
		stealthWhileStalking = false,
	},
	territory = { radius = 52, leash = 1.35 }, -- roster: solo, 45-60 studs, leash 1.3-1.4
	chaseLimit = { distance = 55, seconds = 12 }, -- OT-280: springs out, chases briefly, goes back to its box
	toughness = {
		health = 910, -- roster: 900-930
		regenPerSecond = 10,
		stunThreshold = 90,
		stunSeconds = 2.5,
		stunImmunitySeconds = 8,
		stunDecayPerSecond = 6,
		retreatSeconds = 40,
	},
	-- TODO(OT-160): sound slots stay nil until verified cartoon audio exists (no invented ids).
	sounds = nil,
}
