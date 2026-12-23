--!strict
-- Melee weapon stats, keyed by ItemDb id (category "weapon"). Pure data.
-- Killers are tough: weapons are for stunning a killer and escaping, not for easy kills.
--   damage      health removed from a killer per hit (killers have hundreds and regenerate)
--   stun        added to the killer's stun meter per hit; a full meter stuns it
--   swingTime   seconds between swings (server-enforced)
--   range       studs in front of the player
--   durability  hits before the weapon breaks (the item is used up)
export type Weapon = {
	damage: number,
	stun: number,
	swingTime: number,
	range: number,
	durability: number,
	grip: { size: { number }, color: { number } }, -- simple handheld part (studs, RGB)
}

local Weapons: { [string]: Weapon } = {
	crowbar = {
		damage = 22,
		stun = 30,
		swingTime = 0.8,
		range = 6,
		durability = 14,
		grip = { size = { 0.3, 0.3, 3.2 }, color = { 60, 60, 66 } },
	},
	nail_bat = {
		damage = 24,
		stun = 40,
		swingTime = 1.0,
		range = 6.5,
		durability = 10,
		grip = { size = { 0.5, 0.5, 3.6 }, color = { 140, 100, 60 } },
	},
	machete = {
		damage = 30,
		stun = 26,
		swingTime = 0.7,
		range = 6,
		durability = 12,
		grip = { size = { 0.2, 0.6, 3 }, color = { 170, 170, 175 } },
	},
	fire_axe = {
		damage = 48,
		stun = 60,
		swingTime = 1.15,
		range = 7,
		durability = 8,
		grip = { size = { 0.4, 1.2, 4 }, color = { 180, 30, 30 } },
	},
	sexton_spade = {
		damage = 36,
		stun = 70,
		swingTime = 1.1,
		range = 6.5,
		durability = 10,
		grip = { size = { 0.7, 0.7, 3.8 }, color = { 100, 75, 55 } },
	},
	oath_blade = {
		damage = 32,
		stun = 34,
		swingTime = 0.8,
		range = 6.5,
		durability = 12,
		grip = { size = { 0.25, 0.45, 3.1 }, color = { 195, 205, 220 } },
	},
	arc_cutter = {
		damage = 30,
		stun = 50,
		swingTime = 0.9,
		range = 5.5,
		durability = 9,
		grip = { size = { 0.45, 0.7, 2.8 }, color = { 80, 210, 230 } },
	},
	squeak_mallet = {
		damage = 28,
		stun = 80,
		swingTime = 1.2,
		range = 6,
		durability = 8,
		grip = { size = { 1.1, 1.1, 2.7 }, color = { 235, 105, 175 } },
	},
	road_hook = {
		damage = 34,
		stun = 40,
		swingTime = 1,
		range = 7,
		durability = 10,
		grip = { size = { 0.5, 0.5, 3.4 }, color = { 105, 80, 60 } },
	},
	prospectors_pick = {
		damage = 40,
		stun = 45,
		swingTime = 1.15,
		range = 6,
		durability = 9,
		grip = { size = { 0.55, 0.55, 3.6 }, color = { 175, 135, 55 } },
	},
	neon_baton = {
		damage = 26,
		stun = 95,
		swingTime = 0.7,
		range = 6,
		durability = 10,
		grip = { size = { 0.35, 0.35, 3.2 }, color = { 220, 50, 220 } },
	},
	ritual_dagger = {
		damage = 22,
		stun = 100,
		swingTime = 0.9,
		range = 5,
		durability = 4,
		grip = { size = { 0.2, 0.4, 1.8 }, color = { 120, 40, 160 } },
	},
}

return Weapons
