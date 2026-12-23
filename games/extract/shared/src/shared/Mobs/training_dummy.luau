--!nonstrict
-- Copy this example when authoring a mob. The dummy isn't in any map's spawn pool.
return {
	id = "training_dummy", -- must match the module name
	genres = { "all" },
	name = "Training Dummy", -- display name
	description = "A straw target that shambles when nudged.", -- player-facing text
	look = {
		shape = "biped", -- primitive rig family
		height = 4, -- studs
		body = { 141, 115, 74 }, -- RGB
		accent = { 89, 60, 43 }, -- contrasting RGB
		eyes = { 189, 169, 106 }, -- optional RGB
		extras = { "hat" }, -- optional named accessories
	},
	stats = { health = 40, walkSpeed = 4, chaseSpeed = 7, fleeSpeed = 8 }, -- HP and studs/second
	senses = { aggro = 22, aggroLit = 30, hearing = 1, leash = 40 }, -- sight radii, hearing scale, home leash
	behavior = { type = "shambler", params = {} }, -- params reserved for the behavior module
	attacks = {
		{
			id = "slow_grab", -- unique within this mob
			kind = "grab", -- animation/attack family
			damage = 3, -- health per hit
			range = 3, -- studs
			windup = 0.8, -- seconds before contact
			recovery = 0.7, -- seconds after contact
			cooldown = 2.5, -- minimum time between attacks
			effect = { kind = "slow", factor = 0.6, seconds = 1.2 }, -- temporary speed multiplier
		},
	},
	-- pack omitted: a solitary mob. Optional keys: min/max size and tether in studs.
	spawn = { weight = 0, respawn = { 70, 120 }, perMarkerMax = 1 }, -- disabled, delay range, per-raid marker uses
	loot = {
		chance = 0.5, -- before decay
		table = {
			rolls = 1,
			-- OT-181 (loot_layers.md section 1, mob layer): what fits the mob, 1 or 2 components
			entries = {
				{ item = "cloth", weight = 80, min = 1, max = 1 }, -- its stuffing: components
				{ item = "lumber", weight = 20, min = 1, max = 1 }, -- its frame
			},
		},
	},
	-- noise omitted: silent to killers. Add alert radius/cooldown only if the design calls for it.
	sounds = { -- optional hooks, keyed by the playback event
		idle = "mob_hollowed_mutter",
		alert = "mob_hollowed_groan",
		attack = "mob_hollowed_groan",
		hurt = "mob_hit",
		death = "mob_death",
		step = "mob_step_light",
	},
}
