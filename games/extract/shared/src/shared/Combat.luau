--!strict
-- Weapon-vs-killer rules (pure, tested in Lune). A killer has a toughness block from its
-- archetype; its runtime keeps a CombatState and calls these functions.
--
-- Hits remove health and fill a stun meter. A full meter stuns the killer for
-- `stunSeconds`, then it is immune to new stuns for `stunImmunitySeconds` (no stun-locks).
-- Health regenerates. At 0 health (D31, docs/killer-knockout.md) the killer is knocked out
-- (KillerKnockout): down and harmless for `Config.Knockout.KnockoutSeconds`, then it gets
-- up buffed. The fourth deplete is a final death; the killer respawns at base power after
-- `Config.Knockout.RespawnSeconds`. A downed or dead killer ignores every hit.
-- `toughness.retreatSeconds` is deprecated: archetypes may still carry it, nothing reads it.

local Config = require(script.Parent.Config)
local KillerKnockout = require(script.Parent.KillerKnockout)

export type Toughness = {
	health: number,
	regenPerSecond: number,
	stunThreshold: number,
	stunSeconds: number,
	stunImmunitySeconds: number,
	stunDecayPerSecond: number,
	retreatSeconds: number?, -- deprecated (D31): ignored
}

-- The knockout life (stage, clocks, health, damage books) plus the stun clocks.
export type CombatState = KillerKnockout.Life & {
	stunnedUntil: number,
	immuneUntil: number,
}

export type HitResult = {
	damage: number,
	stunAdded: number,
	stunned: boolean,
	knockedOut: boolean, -- this hit emptied the bar and the killer is now down (not finished)
	finished: boolean, -- this hit emptied the bar for the fourth time: final death
	-- Deprecated alias kept for RaidManager's drive-off check: true only for a final death.
	-- KillerAI clears it again for a spawn-camped finish (no drive-off credit).
	retreated: boolean,
	camped: boolean?, -- set by KillerAI on a knockout/finish: spawn-camped (D31 section 8)
	stage: number, -- the killer's stage after this hit (a knockout raises it; buffs apply on revive)
	ignored: boolean, -- the killer was down or dead (nothing to hit)
}

export type NewStateOptions = {
	movement: any?,
	attacks: any?,
	abilities: any?,
	now: number?,
	config: any?, -- Config.Knockout (tests may pass their own)
}

local Combat = {}

function Combat.newState(t: Toughness, opts: NewStateOptions?): CombatState
	local o: NewStateOptions = if opts
		then opts
		else { movement = nil, attacks = nil, abilities = nil, now = nil, config = nil }
	local life = KillerKnockout.newLife(t, o.movement, o.attacks, o.config or Config.Knockout, o.now)
	life.baseAbilities = o.abilities
	local s = life :: any
	s.stunnedUntil = 0
	s.immuneUntil = 0
	return s :: CombatState
end

function Combat.isStunned(s: CombatState, now: number): boolean
	return now < s.stunnedUntil
end

function Combat.isKnockedOut(s: CombatState, now: number): boolean
	return KillerKnockout.isKnockedOut(s, now)
end

function Combat.isDead(s: CombatState, now: number): boolean
	return KillerKnockout.isDead(s, now)
end

-- Down or dead: nothing to hit, nothing that attacks.
function Combat.isHarmless(s: CombatState, now: number): boolean
	return KillerKnockout.isHarmless(s, now)
end

function Combat.hit(
	s: CombatState,
	t: Toughness,
	weapon: { damage: number, stun: number },
	now: number,
	config: any?
): HitResult
	if Combat.isHarmless(s, now) then
		return {
			damage = 0,
			stunAdded = 0,
			stunned = false,
			knockedOut = false,
			finished = false,
			retreated = false,
			stage = s.stage,
			ignored = true,
		}
	end
	local result: HitResult = {
		damage = weapon.damage,
		stunAdded = 0,
		stunned = false,
		knockedOut = false,
		finished = false,
		retreated = false,
		stage = s.stage,
		ignored = false,
	}
	s.health = math.max(0, s.health - weapon.damage)
	if s.health <= 0 then
		local outcome = KillerKnockout.onBarEmpty(s, now, config or Config.Knockout)
		s.stun = 0
		s.stunnedUntil = 0
		result.knockedOut = outcome == "knockout"
		result.finished = outcome == "dead"
		result.retreated = result.finished
		result.stage = s.stage
		return result
	end
	if now >= s.immuneUntil and not Combat.isStunned(s, now) then
		s.stun += weapon.stun
		result.stunAdded = weapon.stun
		if s.stun >= t.stunThreshold then
			s.stun = 0
			s.stunnedUntil = now + t.stunSeconds
			s.immuneUntil = s.stunnedUntil + t.stunImmunitySeconds
			result.stunned = true
		end
	end
	return result
end

-- Call every tick: regenerates health and drains the stun meter while the killer is up
-- (never while down or dead). Returns "revived" on the tick a knockout ends (buffed, full
-- health, stun cleared), "respawned" on the tick the 5-minute death timer ends (stage 0,
-- base power), otherwise nil.
function Combat.tick(s: CombatState, _t: Toughness, dt: number, now: number, config: any?): string?
	local event = KillerKnockout.tick(s, dt, now, config or Config.Knockout)
	if event ~= nil then
		s.stunnedUntil = 0
		s.immuneUntil = 0
	end
	return event
end

-- Weapon wear: returns the durability left after one hit (0 = broken).
function Combat.wear(durability: number): number
	return math.max(0, durability - 1)
end

return Combat
