--!strict
-- KILLER ARCHETYPE: The Wind-Up Mayor. Pure data, validated by KillerSchema.
-- See games/extract/docs/killers.md (the KILLER CONTRACT) for every field, and
-- games/extract/docs/rosters/cartoon.md (OT-153) for the design brief. Wacky World's boss
-- (bosses.md, D67/D68). In data only: no map places it yet (OT-145 owns Sprinkle Square).
--
-- Plays like this: a clockwork toy mayor on his parade loop. He walks slowly and plainly
-- (no stealth: a brass band of a boss), and his one attack is a short toy LUNGE. The big
-- brass key in his back is the tell: it is the rig's Weapon part, so the stock wind-up makes
-- it glow. Step sideways while the key lights and walk past during his long recovery. No
-- laugh, splash, dash chain or ranged hit. 13+ slapstick: a clean toy bump, never a blade.
return {
	id = "windup_mayor",
	genres = { "cartoon" },
	name = "The Wind-Up Mayor",
	description = "A clockwork toy mayor with a brass key in his back. When the key turns, step aside.",
	look = {
		height = 6.8, -- roster band 6.5-7.0
		body = { 152, 214, 186 }, -- mint-painted wood
		mask = { 238, 228, 204 }, -- cream lapels and face
		eyes = { 255, 214, 90 }, -- small warm-yellow toy eyes
		crawl = false,
		weapon = { size = { 4.6, 0.4, 0.4 }, color = { 196, 160, 82 } }, -- the muted brass key
	},
	movement = {
		mode = "walk",
		walkSpeed = 6,
		investigateSpeed = 9,
		stalkSpeed = 6,
		runSpeed = 15, -- below sprint speed (20): the lunge is his only reach
		windupSpeed = 1, -- he stands and winds (roster: low windup movement 0-2)
		recoverSpeed = 3,
	},
	senses = {
		sightDark = 24,
		sightLit = 80,
		close = 7,
		fov = 140,
		hearing = 1.0,
	},
	attacks = {
		{
			id = "toy_lunge",
			kind = "lunge", -- a short, straight wind-up wobble: not the Clown's mallet swipe
			damage = 26,
			triggerRange = 8,
			hitRange = 4,
			windup = 1.05, -- the key glows and turns
			lungeSpeed = 22, -- roster: 21-23 for 0.25-0.30 s (about 6 studs)
			lungeTime = 0.28,
			recovery = 1.8, -- the run-down spring: the chance to walk past
			cooldown = 3.8,
		},
	},
	abilities = {},
	behavior = {
		stalk = {
			enabled = false, -- he parades in the open
			minDistance = 16,
			maxDistance = 28,
			minSeconds = 2,
			maxSeconds = 4,
			breakDistance = 10,
			breakOnSprint = true,
			freezeWhenWatched = false,
			watchedBreakSeconds = 2,
		},
		loseTargetAfter = 5,
		investigateLinger = 4,
		stealthWhileStalking = false,
	},
	territory = { radius = 88, leash = 1.45 }, -- roster: solo, 80-95 studs, leash 1.4-1.5
	chaseLimit = { distance = 100, seconds = 20 }, -- OT-280: stays near the town hall
	toughness = {
		health = 925, -- roster: 900-950
		regenPerSecond = 10,
		stunThreshold = 100,
		stunSeconds = 2.5,
		stunImmunitySeconds = 8,
		stunDecayPerSecond = 6,
		retreatSeconds = 40,
	},
	-- TODO(OT-160): sound slots stay nil until verified cartoon audio exists (no invented ids).
	sounds = nil,
}
