--!strict
-- The optional stealth playstyle (OT-293, Bible rev 40 D170): crouch, ambush and backstab, and
-- a short-cooldown vanish (smoke-step) to drop aggro and slip past a pack. Pure: no Roblox
-- APIs, so the Lune spec checks every number. The server (Stealth, Movement, Noise,
-- MobDirector, MobRuntime, KillerAI) applies them; clients only ask to crouch or vanish.
--
-- Stealth stays optional: a Rifter who never crouches or vanishes is unchanged (every factor
-- is 1 for them), and it never adds a class slot. Bosses stay dangerous at every level: a
-- killer still sees a crouching Rifter up close, vanish breaks its chase only briefly, and an
-- ambush on a killer is a small bonus.
local StealthRules = {}

-- Crouch: slower and quieter. The speed is a share of walk speed (12 -> 6.6).
StealthRules.CrouchSpeedFactor = 0.55

-- Noise a crouching or vanished Rifter makes, as a share of the usual radius, by noise kind.
-- Fighting stays loud (swing, skill, extract and anything unlisted keep factor 1).
StealthRules.CrouchNoise = table.freeze({ step = 0.35, sprint = 0.35, loot = 0.6, search = 0.6, dodge = 0.6 })
StealthRules.VanishNoise = table.freeze({ step = 0.2, sprint = 0.2, loot = 0.4, search = 0.4, dodge = 0.4 })
-- A noise counts as a Rifter's own when it starts this close to them (studs).
StealthRules.NoiseOwnerRadius = 3

-- How far enemies notice a Rifter by sight, as a share of their usual range.
StealthRules.CrouchSight = 0.6
StealthRules.VanishSight = 0 -- mobs: unseen while vanished
StealthRules.KillerVanishSight = 0.35 -- killers still notice a vanished Rifter close by

-- Vanish (smoke-step): unseen for a moment, then a short cooldown.
StealthRules.VanishSeconds = 2.5
StealthRules.VanishCooldown = 30
StealthRules.MobForgetSeconds = 4 -- a mob that was after the Rifter ignores them this long
StealthRules.KillerBreakSeconds = 2 -- a killer's chase breaks only briefly (bosses stay dangerous)

-- Ambush and backstab: a hit on an unaware enemy from crouch or from behind.
StealthRules.BehindDot = -0.5 -- within 60 degrees of straight behind
StealthRules.MobAmbush = 1.5 -- any class
StealthRules.KillerAmbush = 1.2 -- killers and bosses: a small bonus only
StealthRules.StealthKitBonus = 0.25 -- extra for a stealth kit (added to the multiplier)
StealthRules.MaxAmbush = 1.75 -- never past this (combined caps, Bible 3.15)
-- Kits with the extra ambush scaling (D170's Rogue / stealth kits). The launch roster has no
-- Rogue, so the scout Wayfarer carries it until a stealth class exists.
StealthRules.StealthKits = table.freeze({ wayfarer = true })

-- Brain states where an enemy is unaware of everyone (no target, not chasing or attacking).
StealthRules.MobUnaware = table.freeze({ idle = true, wander = true, dormant = true })
StealthRules.KillerUnaware = table.freeze({ wander = true, investigate = true, ["return"] = true })

local function finite(n: any): boolean
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

-- Whether an enemy in `state` with `targetId` is unaware of the attacker.
function StealthRules.unaware(kind: string, state: any, targetId: any, attackerId: any): boolean
	local set = if kind == "killer" then StealthRules.KillerUnaware else StealthRules.MobUnaware
	if type(state) ~= "string" or not set[state] then
		return false
	end
	return targetId == nil or targetId ~= attackerId
end

-- Whether the attacker stands behind the target. `look` is the target's flat facing and
-- `toAttacker` the flat vector from the target to the attacker (x, z pairs).
function StealthRules.behind(lookX: number, lookZ: number, toX: number, toZ: number): boolean
	local lm = math.sqrt(lookX * lookX + lookZ * lookZ)
	local tm = math.sqrt(toX * toX + toZ * toZ)
	if not (finite(lm) and finite(tm)) or lm < 1e-6 or tm < 1e-6 then
		return false
	end
	return (lookX * toX + lookZ * toZ) / (lm * tm) <= StealthRules.BehindDot
end

-- Whether a hit is an ambush: the enemy is unaware and the Rifter is crouched or behind it.
function StealthRules.isAmbush(unaware: boolean, crouching: boolean, behind: boolean): boolean
	return unaware and (crouching or behind)
end

-- The damage multiplier of an ambush on a "mob" or a "killer" by a Rifter of `classId`.
function StealthRules.ambushMult(kind: string, classId: any): number
	local base = if kind == "killer" then StealthRules.KillerAmbush else StealthRules.MobAmbush
	local extra = if type(classId) == "string" and StealthRules.StealthKits[classId]
		then StealthRules.StealthKitBonus
		else 0
	if kind == "killer" then
		extra *= 0.4 -- a stealth kit's edge on a killer stays small
	end
	return math.min(StealthRules.MaxAmbush, base + extra)
end

-- The damage of a hit: `amount` times the ambush multiplier when it is an ambush.
function StealthRules.ambushDamage(amount: number, ambush: boolean, kind: string, classId: any): number
	if not ambush or not finite(amount) or amount <= 0 then
		return amount
	end
	return amount * StealthRules.ambushMult(kind, classId)
end

-- The whole check for one hit, as the server's takeHit sees it: returns the multiplier (1 when
-- the hit is not an ambush). `look` is the enemy's flat facing, `to` the flat vector from it
-- to the attacker.
function StealthRules.hitMult(
	kind: string,
	state: any,
	targetId: any,
	attackerId: any,
	crouching: boolean,
	lookX: number,
	lookZ: number,
	toX: number,
	toZ: number,
	classId: any
): number
	local ambush = StealthRules.isAmbush(
		StealthRules.unaware(kind, state, targetId, attackerId),
		crouching,
		StealthRules.behind(lookX, lookZ, toX, toZ)
	)
	return if ambush then StealthRules.ambushMult(kind, classId) else 1
end

-- A noise radius for a Rifter's own noise of `kind` while crouching or vanished.
function StealthRules.noiseFactor(kind: string, crouching: boolean, vanished: boolean): number
	if vanished then
		return StealthRules.VanishNoise[kind] or 1
	elseif crouching then
		return StealthRules.CrouchNoise[kind] or 1
	end
	return 1
end

-- How far a "mob" or a "killer" notices the Rifter by sight, as a share of its usual range.
function StealthRules.sightFactor(kind: string, crouching: boolean, vanished: boolean): number
	if vanished then
		return if kind == "killer" then StealthRules.KillerVanishSight else StealthRules.VanishSight
	elseif crouching then
		return StealthRules.CrouchSight
	end
	return 1
end

-- Vanish: whether it is ready, and the seconds left on its cooldown.
function StealthRules.vanishLeft(now: number, lastAt: number?): number
	if lastAt == nil then
		return 0
	end
	return math.max(0, lastAt + StealthRules.VanishCooldown - now)
end

return table.freeze(StealthRules)
