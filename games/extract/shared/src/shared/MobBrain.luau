--!strict
-- Pure, caller-clock mob decisions. Attack is a single pulse after the windup;
-- the runtime must still check range and line of sight when applying it.
-- Chase limit (OT-280, optional mob field `chaseLimit = { distance?, seconds?, cooldown? }`): a
-- chase that has run more than `distance` studs from where it began, or for more than `seconds`,
-- is broken off once the current windup and recovery are over: the mob drops the target, walks
-- home, and ignores that player for `cooldown` seconds (default MobBrain.BreakOffCooldown,
-- Config.ChaseLimit.Cooldown), even once home, so it cannot flicker back into the same chase. No
-- `chaseLimit`: today's home leash only.
export type State = "idle" | "wander" | "chase" | "attack" | "flee" | "stagger" | "dormant"
export type Seen = { id: any, pos: Vector3, dist: number, lit: boolean }
export type Intent = {
	state: State,
	moveTo: Vector3?,
	speed: number,
	faceTo: Vector3?,
	targetId: any,
	attack: any,
}
export type Brain = {
	mob: any,
	random: () -> number,
	state: State,
	targetId: any,
	lastSeenAt: number,
	lastSeenPos: Vector3?,
	staggerUntil: number,
	wasStaggered: boolean,
	attackReadyAt: number,
	attackAt: number,
	recoverUntil: number,
	pending: any,
	wanderGoal: Vector3?,
	returning: boolean,
	-- OT-280 chase limit
	chaseFrom: Vector3?, -- where the current chase began (nil: no chase)
	chaseSince: number?,
	breakOffId: any, -- the player a broken-off chase was after
	breakOffUntil: number, -- ignored until then
}
export type Percept = {
	now: number,
	pos: Vector3,
	home: Vector3,
	nearestPlayerDistance: number,
	wanderPoints: { Vector3 }?,
	wanderRadius: number?,
	config: any?, -- Config.Mobs
	visible: { Seen },
	heard: Vector3?,
	hurt: boolean?,
	carrying: boolean?,
	staggered: boolean?,
	leashDistance: number?, -- distance from home, if already computed
	packMates: { Vector3 }?,
}
export type Think = (Brain, Percept, Intent, any) -> Intent?

local MobBrain = {}
local LOSE_AFTER = 6
local STAGGER_SECONDS = 0.4
local ARRIVED = 2
-- Seconds a broken-off chase's player is ignored (mirrors Config.ChaseLimit.Cooldown; a test
-- keeps them equal: this module is pure and requires nothing).
MobBrain.BreakOffCooldown = 6

function MobBrain.new(mob: any, random: () -> number): Brain
	return {
		mob = mob,
		random = random,
		state = "idle",
		targetId = nil,
		lastSeenAt = -math.huge,
		lastSeenPos = nil,
		staggerUntil = -math.huge,
		wasStaggered = false,
		attackReadyAt = -math.huge,
		attackAt = -math.huge,
		recoverUntil = -math.huge,
		pending = nil,
		wanderGoal = nil,
		returning = false,
		chaseFrom = nil,
		chaseSince = nil,
		breakOffId = nil,
		breakOffUntil = -math.huge,
	}
end

local function distance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function clearTarget(b: Brain)
	b.targetId = nil
	b.lastSeenPos = nil
	b.lastSeenAt = -math.huge
	b.pending = nil
	b.chaseFrom = nil -- the chase (if any) is over
	b.chaseSince = nil
end

local function pickTarget(b: Brain, p: Percept): Seen?
	local best: Seen? = nil
	local blocked = if p.now < b.breakOffUntil then b.breakOffId else nil
	for _, seen in p.visible do
		if blocked ~= nil and seen.id == blocked then
			continue
		end
		local aggro = if seen.lit then b.mob.senses.aggroLit else b.mob.senses.aggro
		if (seen.id == b.targetId or seen.dist <= aggro) and distance(seen.pos, p.home) <= b.mob.senses.leash then
			if seen.id == b.targetId then
				return seen
			end
			if best == nil or seen.dist < best.dist then
				best = seen
			end
		end
	end
	return best
end

local function pickGoal(b: Brain, p: Percept): Vector3?
	local radius = math.min(p.wanderRadius or 25, b.mob.senses.leash)
	local points: { Vector3 } = {}
	local wanderPoints: { Vector3 } = p.wanderPoints or {}
	for _, pt in wanderPoints do
		if distance(pt, p.home) <= radius then
			table.insert(points, pt)
		end
	end
	if #points > 0 then
		return points[math.floor(b.random() * #points) + 1]
	elseif radius > ARRIVED then
		local angle, range = b.random() * 2 * math.pi, math.sqrt(b.random()) * radius
		return p.home + Vector3.new(range * math.cos(angle), 0, range * math.sin(angle))
	end
	return nil
end

function MobBrain.step(b: Brain, p: Percept, think: Think?): Intent
	local mob, now = b.mob, p.now
	local function out(
		state: State,
		moveTo: Vector3?,
		speed: number,
		faceTo: Vector3?,
		attack: any,
		canThink: boolean?
	): Intent
		b.state = state
		local result: Intent =
			{ state = state, moveTo = moveTo, speed = speed, faceTo = faceTo, targetId = b.targetId, attack = attack }
		if canThink and think then
			local override = think(b, p, result, mob.behavior.params)
			result = override or result
			-- A steering hook may veto the windup, but may not emit an early hit.
			result.attack = attack
			b.state = result.state
		end
		return result
	end
	if p.nearestPlayerDistance > (if p.config then p.config.DormantRadius else 120) then
		clearTarget(b)
		return out("dormant", nil, 0, nil, nil)
	end
	if p.staggered and not b.wasStaggered then
		b.staggerUntil = now + STAGGER_SECONDS
		b.pending = nil
	end
	b.wasStaggered = p.staggered == true
	if now < b.staggerUntil then
		return out("stagger", nil, 0, b.lastSeenPos, nil)
	end

	local fromHome = p.leashDistance or distance(p.pos, p.home)
	if fromHome > mob.senses.leash then
		b.returning = true
		clearTarget(b)
		b.wanderGoal = nil
	end
	if b.returning then
		if fromHome > ARRIVED then
			return out("wander", p.home, mob.stats.walkSpeed, p.home, nil)
		end
		b.returning = false
	end

	local target = pickTarget(b, p)
	-- Finish the current telegraph against the original target or cancel it.
	if b.pending and (not target or target.id ~= b.targetId) then
		b.pending = nil
	end
	if target then
		b.targetId, b.lastSeenPos, b.lastSeenAt = target.id, target.pos, now
		if b.chaseSince == nil then
			b.chaseSince, b.chaseFrom = now, p.pos
		end
	elseif now - b.lastSeenAt >= LOSE_AFTER then
		clearTarget(b)
	end

	-- Chase limit (OT-280): never mid-windup or mid-recovery, so an attack always finishes.
	local limit = mob.chaseLimit
	if limit ~= nil and b.chaseSince ~= nil and b.pending == nil and now >= b.recoverUntil then
		local far = limit.distance ~= nil
			and b.chaseFrom ~= nil
			and distance(p.pos, b.chaseFrom :: Vector3) > limit.distance
		local long = limit.seconds ~= nil and now - (b.chaseSince :: number) > limit.seconds
		if far or long then
			b.breakOffId = b.targetId
			b.breakOffUntil = now + (limit.cooldown or MobBrain.BreakOffCooldown)
			clearTarget(b)
			b.returning = true
			b.wanderGoal = nil
			return out("wander", p.home, mob.stats.walkSpeed, p.home, nil)
		end
	end

	if p.carrying or (p.hurt and b.lastSeenPos ~= nil) then
		b.pending = nil
		local from = b.lastSeenPos or p.home
		local away = Vector3.new(p.pos.X - from.X, 0, p.pos.Z - from.Z)
		local goal = if away.Magnitude > 0 then p.pos + away.Unit * 16 else p.home
		return out("flee", goal, mob.stats.fleeSpeed, goal, nil, true)
	end
	if b.pending then
		local atk = b.pending
		if now < b.attackAt then
			return out("attack", nil, 0, b.lastSeenPos, nil)
		end
		b.pending = nil
		b.recoverUntil = now + atk.recovery
		b.attackReadyAt = now + atk.cooldown
		return out("attack", nil, 0, b.lastSeenPos, if target and target.dist <= atk.range then atk else nil)
	end
	if now < b.recoverUntil then
		return out("attack", nil, 0, b.lastSeenPos, nil)
	end
	if target and now >= b.attackReadyAt then
		for _, atk in mob.attacks do
			if target.dist <= atk.range then
				-- Give behaviors a chance to choose repositioning instead of a windup.
				local intent = out("attack", nil, 0, target.pos, nil, true)
				if intent.state == "attack" then
					b.pending = atk
					b.attackAt = now + atk.windup
				end
				return intent
			end
		end
	end
	if b.targetId == nil and p.heard and mob.senses.hearing > 0 and distance(p.heard, p.home) <= mob.senses.leash then
		b.lastSeenPos, b.lastSeenAt = p.heard, now
	end
	if b.lastSeenPos ~= nil then
		return out("chase", b.lastSeenPos, mob.stats.chaseSpeed, b.lastSeenPos, nil, true)
	end
	if b.wanderGoal == nil then
		b.wanderGoal = pickGoal(b, p)
	end
	local goal = b.wanderGoal
	if goal and distance(p.pos, goal) > ARRIVED then
		return out("wander", goal, mob.stats.walkSpeed, goal, nil, true)
	end
	b.wanderGoal = nil
	return out("idle", nil, 0, nil, nil, true)
end

return MobBrain
