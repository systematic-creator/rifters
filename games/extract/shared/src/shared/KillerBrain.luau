--!strict
-- The killer decision-maker: a pure state machine driven by an archetype (Killers/*.luau)
-- and a percept the runtime builds each tick. No Roblox services, so Lune tests it.
-- Uses only Vector3 math.
--
-- States:
--   wander       roam the territory (patrol points inside it, or random spots)
--   investigate  go to the last noise / last seen position, linger, then wander
--   stalk        (optional) keep a distance from a seen survivor, freeze when watched
--   chase        run at the target
--   windup       telegraph an attack (slow, facing the target)
--   attack       the strike itself (a lunge dashes through the target's position)
--   recover      slow after an attack (the survivor's window to escape)
--   stunned      hit by a weapon hard enough (runtime reports it)
--   knockout     health reached 0 and the killer is down for a while (runtime reports it,
--                `knockedOut`); harmless, no moves, no abilities. It gets up buffed (D31)
--   dead         the final death (runtime reports it, `dead`); nothing runs until the
--                runtime respawns it with a fresh brain
--   return       went past the territory leash or its chase limit; walk home and ignore noise
--
-- Chase limit (OT-280, optional archetype field `chaseLimit = { distance?, seconds?, cooldown? }`):
-- a chase (stalk and chase, through its attacks and a lost-sight investigate) that has run more
-- than `distance` studs from where it began, or for more than `seconds`, is broken off once the
-- current attack is over: the killer drops the target and walks all the way home, and does not
-- notice that survivor again for `cooldown` seconds (default KillerBrain.BreakOffCooldown,
-- Config.ChaseLimit.Cooldown), even once home, so a break-off near home cannot flicker back into
-- the same chase. No `chaseLimit`: today's territory leash only.
--
-- Extension: new behavior belongs in archetype data or an ability module
-- (shared/src/server/KillerAbilities). Change this file only for behavior every killer
-- can use, keep it data-driven, and add a test.

export type Seen = {
	id: any,
	pos: Vector3,
	dist: number,
	watching: boolean, -- the survivor is looking at the killer
	sprinting: boolean,
}

export type Percept = {
	now: number,
	dt: number,
	pos: Vector3,
	home: Vector3,
	radius: number,
	wanderPoints: { Vector3 },
	visible: { Seen },
	heard: Vector3?,
	stunned: boolean,
	knockedOut: boolean?, -- down after a knockout (D31)
	dead: boolean?, -- final death, waiting to respawn
	retreating: boolean?, -- deprecated alias: treated exactly like `knockedOut`
}

export type Intent = {
	state: string,
	changed: boolean,
	previous: string,
	moveTo: Vector3?,
	speed: number,
	faceTo: Vector3?,
	targetId: any,
	attack: any, -- the attack definition while in windup/attack/recover
}

export type Brain = {
	archetype: any,
	random: () -> number,
	state: string,
	previous: string,
	since: number,
	targetId: any,
	lastSeenPos: Vector3?,
	lastSeenAt: number,
	stalked: boolean,
	stalkUntil: number,
	watchedFor: number,
	attack: any,
	phaseUntil: number,
	attackReadyAt: number,
	lungeTarget: Vector3?,
	goal: Vector3?,
	lingerUntil: number,
	ignoreUntil: number?, -- survivors are not noticed until then (after a chase was given up)
	-- OT-280 chase limit
	lastPos: Vector3?, -- where the killer was at its last step
	chaseFrom: Vector3?, -- where the current chase began (nil: no chase)
	chaseSince: number?, -- when it began
	breakOffId: any, -- the survivor a broken-off chase was after
	breakOffUntil: number, -- not noticed again until then
	breakingOff: boolean, -- walking home after a break-off (all the way, not half the radius)
}

local KillerBrain = {}

local ARRIVE = 4
-- Seconds a broken-off chase's survivor is ignored (mirrors Config.ChaseLimit.Cooldown; a test
-- keeps them equal: this module is pure and requires nothing).
KillerBrain.BreakOffCooldown = 6

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

function KillerBrain.new(archetype: any, random: () -> number): Brain
	return {
		archetype = archetype,
		random = random,
		state = "wander",
		previous = "wander",
		since = 0,
		targetId = nil,
		lastSeenPos = nil,
		lastSeenAt = -math.huge,
		stalked = false,
		stalkUntil = 0,
		watchedFor = 0,
		attack = nil,
		phaseUntil = 0,
		attackReadyAt = 0,
		lungeTarget = nil,
		goal = nil,
		lingerUntil = 0,
		breakOffUntil = -math.huge,
		breakingOff = false,
	}
end

local function setState(b: Brain, s: string, now: number)
	if b.state ~= s then
		b.previous = b.state
		b.state = s
		b.since = now
		if s == "wander" or s == "return" or s == "knockout" or s == "dead" then
			b.targetId = nil
			b.stalked = false
			b.goal = nil
			b.chaseFrom = nil -- the chase (if any) is over
			b.chaseSince = nil
		end
		if s ~= "return" then
			b.breakingOff = false
		end
		if (s == "chase" or s == "stalk") and b.chaseSince == nil then
			b.chaseSince = now
			b.chaseFrom = b.lastPos
		end
		if s == "knockout" or s == "dead" then
			-- a downed killer drops any attack in progress; it must not resume it on getting up
			b.attack = nil
			b.lungeTarget = nil
			b.phaseUntil = 0
		end
		b.lingerUntil = 0
	end
end

local function pickWander(b: Brain, p: Percept): Vector3
	local inside = {}
	for _, pt in p.wanderPoints do
		if flat(pt, p.home) <= p.radius then
			table.insert(inside, pt)
		end
	end
	if #inside > 0 then
		return inside[math.clamp(math.floor(b.random() * #inside) + 1, 1, #inside)]
	end
	local angle = b.random() * math.pi * 2
	local r = math.sqrt(b.random()) * p.radius
	return p.home + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
end

local function pickTarget(b: Brain, visible: { Seen }): Seen?
	local best: Seen? = nil
	for _, s in visible do
		if s.id == b.targetId then
			return s
		end
		if best == nil or s.dist < (best :: Seen).dist then
			best = s
		end
	end
	return best
end

local function chooseAttack(attacks: { any }, dist: number): any
	for _, a in attacks do
		if dist <= a.triggerRange then
			return a
		end
	end
	return nil
end

-- Something told the killer exactly where a survivor is (it was hit, or an ability such as
-- a reveal). It hunts that survivor: chase, skipping the stalk.
function KillerBrain.provoke(b: Brain, id: any, pos: Vector3, now: number)
	b.targetId = id
	b.lastSeenPos = pos
	b.lastSeenAt = now
	b.stalked = true
	if b.state == "wander" or b.state == "investigate" or b.state == "stalk" or b.state == "return" then
		setState(b, "chase", now)
	end
end

-- Pressure (Config.Pressure): the raid sends a roaming killer to look at a spot, exactly as
-- if it had heard a noise there. Accepted only while wandering or investigating; a stalking,
-- chasing, attacking, stunned, downed or returning killer ignores it. Returns whether it took it.
function KillerBrain.lure(b: Brain, pos: Vector3, now: number): boolean
	if b.state ~= "wander" and b.state ~= "investigate" then
		return false
	end
	setState(b, "investigate", now)
	b.goal = pos
	b.lingerUntil = 0
	return true
end

-- A stuck chase is given up: forget the target, ignore survivors for `seconds` (so it does not
-- walk straight back into the same wall) and go back to wandering.
function KillerBrain.abandon(b: Brain, now: number, seconds: number)
	b.targetId = nil
	b.lastSeenPos = nil
	b.lastSeenAt = -math.huge
	b.stalked = false
	b.attack = nil
	b.lungeTarget = nil
	b.phaseUntil = 0
	b.ignoreUntil = now + seconds
	setState(b, "wander", now)
	b.goal = nil
end

function KillerBrain.step(b: Brain, p: Percept): Intent
	local k = b.archetype
	local m = k.movement
	local beh = k.behavior
	local now = p.now
	local before = b.state

	local function out(moveTo: Vector3?, speed: number, faceTo: Vector3?): Intent
		return {
			state = b.state,
			changed = b.state ~= before,
			previous = if b.state ~= before then before else b.previous,
			moveTo = moveTo,
			speed = speed,
			faceTo = faceTo,
			targetId = b.targetId,
			attack = b.attack,
		}
	end

	if p.dead then
		setState(b, "dead", now)
		return out(nil, 0, nil)
	end
	if p.knockedOut or p.retreating then
		setState(b, "knockout", now)
		return out(nil, 0, nil)
	end
	if p.stunned then
		setState(b, "stunned", now)
		return out(nil, 0, nil)
	end

	b.lastPos = p.pos
	if b.chaseSince ~= nil and b.chaseFrom == nil then
		b.chaseFrom = p.pos -- a chase begun before the first step (provoke)
	end

	-- Perception (a broken-off chase's survivor stays unnoticed for the cooldown)
	local ignoring = b.ignoreUntil ~= nil and now < (b.ignoreUntil :: number)
	local visible = p.visible
	if b.breakOffId ~= nil and now < b.breakOffUntil then
		visible = {}
		for _, s in p.visible do
			if s.id ~= b.breakOffId then
				table.insert(visible, s)
			end
		end
	end
	local seen = if ignoring then nil else pickTarget(b, visible)
	if seen then
		b.targetId = seen.id
		b.lastSeenPos = seen.pos
		b.lastSeenAt = now
	end
	local lost = b.targetId ~= nil and now - b.lastSeenAt > beh.loseTargetAfter

	if b.state == "stunned" or b.state == "knockout" or b.state == "dead" then
		if b.state == "knockout" or b.state == "dead" then
			-- Back on its feet: straight into a chase if a survivor is in sight (no stalk
			-- after a knockout), otherwise wander.
			if seen then
				b.stalked = true
				setState(b, "chase", now)
			else
				setState(b, "wander", now)
			end
		elseif b.targetId ~= nil and not lost then
			setState(b, "chase", now)
		else
			setState(b, "investigate", now)
			b.goal = b.lastSeenPos
		end
	end

	-- Attack sequence: windup -> attack -> recover
	if b.state == "windup" then
		if now >= b.phaseUntil then
			setState(b, "attack", now)
			local atk = b.attack
			local aim = b.lastSeenPos or p.pos
			local dir = Vector3.new(aim.X - p.pos.X, 0, aim.Z - p.pos.Z)
			if dir.Magnitude > 0.01 then
				dir = dir.Unit
			end
			if atk.kind == "lunge" then
				b.lungeTarget = p.pos + dir * (atk.lungeSpeed * atk.lungeTime)
				b.phaseUntil = now + atk.lungeTime
			else
				b.lungeTarget = aim
				b.phaseUntil = now + 0.15
			end
			return out(b.lungeTarget, if atk.kind == "lunge" then atk.lungeSpeed else m.windupSpeed, aim)
		end
		return out(b.lastSeenPos, m.windupSpeed, b.lastSeenPos)
	elseif b.state == "attack" then
		local atk = b.attack
		if now >= b.phaseUntil then
			setState(b, "recover", now)
			b.phaseUntil = now + atk.recovery
			b.attackReadyAt = now + atk.cooldown
			return out(nil, m.recoverSpeed, b.lastSeenPos)
		end
		return out(b.lungeTarget, if atk.kind == "lunge" then atk.lungeSpeed else m.windupSpeed, b.lungeTarget)
	elseif b.state == "recover" then
		if now < b.phaseUntil then
			return out(b.lastSeenPos, m.recoverSpeed, b.lastSeenPos)
		end
		b.attack = nil
		if lost or b.targetId == nil then
			setState(b, "investigate", now)
			b.goal = b.lastSeenPos
		else
			setState(b, "chase", now)
		end
	end

	-- Territory leash
	local leash = p.radius * k.territory.leash
	if (b.state == "chase" or b.state == "stalk" or b.state == "investigate") and flat(p.pos, p.home) > leash then
		setState(b, "return", now)
	end

	-- Chase limit (OT-280): checked here, after the attack sequence, so a windup, strike or
	-- recovery always finishes before the killer breaks off.
	local limit = k.chaseLimit
	if
		limit ~= nil
		and b.chaseSince ~= nil
		and (b.state == "chase" or b.state == "stalk" or b.state == "investigate")
	then
		local far = limit.distance ~= nil
			and b.chaseFrom ~= nil
			and flat(p.pos, b.chaseFrom :: Vector3) > limit.distance
		local long = limit.seconds ~= nil and now - (b.chaseSince :: number) > limit.seconds
		if far or long then
			b.breakOffId = b.targetId
			b.breakOffUntil = now + (limit.cooldown or KillerBrain.BreakOffCooldown)
			setState(b, "return", now)
			b.breakingOff = true
			seen = nil -- not this tick: the target is dropped
		end
	end

	-- Acquire a target
	if seen then
		local inTerritory = flat(seen.pos, p.home) <= p.radius
		if b.state == "wander" or b.state == "investigate" or (b.state == "return" and inTerritory) then
			local st = beh.stalk
			if st and st.enabled and not b.stalked then
				setState(b, "stalk", now)
				b.stalked = true
				b.stalkUntil = now + st.minSeconds + (st.maxSeconds - st.minSeconds) * b.random()
				b.watchedFor = 0
			else
				setState(b, "chase", now)
			end
		end
	end

	-- Hearing
	if p.heard and (b.state == "wander" or b.state == "investigate") then
		setState(b, "investigate", now)
		b.goal = p.heard
		b.lingerUntil = 0
	end

	if b.state == "stalk" then
		local st = beh.stalk
		if lost then
			setState(b, "investigate", now)
			b.goal = b.lastSeenPos
		else
			local target = b.lastSeenPos :: Vector3
			local d = if seen then seen.dist else flat(target, p.pos)
			if seen and seen.watching then
				b.watchedFor += p.dt
			else
				b.watchedFor = math.max(0, b.watchedFor - p.dt)
			end
			local broke = (seen ~= nil and d <= st.breakDistance)
				or (seen ~= nil and st.breakOnSprint == true and seen.sprinting)
				or now >= b.stalkUntil
				or b.watchedFor >= (st.watchedBreakSeconds or math.huge)
			if broke then
				setState(b, "chase", now)
			elseif st.freezeWhenWatched and seen and seen.watching then
				return out(nil, 0, target)
			elseif d > st.maxDistance then
				return out(target, m.stalkSpeed, target)
			else
				return out(nil, 0, target) -- inside the comfort band: hold and watch
			end
		end
	end

	if b.state == "chase" then
		if lost then
			setState(b, "investigate", now)
			b.goal = b.lastSeenPos
		else
			local target = b.lastSeenPos :: Vector3
			if seen and now >= b.attackReadyAt then
				local atk = chooseAttack(k.attacks, seen.dist)
				if atk then
					setState(b, "windup", now)
					b.attack = atk
					b.phaseUntil = now + atk.windup
					return out(target, m.windupSpeed, target)
				end
			end
			return out(target, m.runSpeed, target)
		end
	end

	if b.state == "investigate" then
		local goal = b.goal or b.lastSeenPos
		if goal == nil then
			setState(b, "wander", now)
		else
			b.goal = goal
			if flat(goal, p.pos) <= ARRIVE then
				if b.lingerUntil == 0 then
					b.lingerUntil = now + beh.investigateLinger
				elseif now >= b.lingerUntil then
					setState(b, "wander", now)
				end
				if b.state == "investigate" then
					return out(nil, 0, nil)
				end
			else
				return out(goal, m.investigateSpeed, nil)
			end
		end
	end

	if b.state == "return" then
		-- after a break-off it walks all the way home; after the leash, back inside half its radius
		local back = if b.breakingOff then math.max(ARRIVE * 2, math.min(p.radius * 0.25, 20)) else p.radius * 0.5
		if flat(p.pos, p.home) <= back then
			setState(b, "wander", now)
		else
			return out(p.home, m.walkSpeed, nil)
		end
	end

	-- wander
	if b.goal == nil or flat(b.goal :: Vector3, p.pos) <= ARRIVE then
		b.goal = pickWander(b, p)
	end
	return out(b.goal, m.walkSpeed, nil)
end

-- Turns a flat heading (hx, hz) toward a desired direction (dx, dz) by at most
-- `maxRadians`. Pure 2D math (used for the slow turning of bursts; see
-- movement.burstTurnRate). Returns a unit vector; a zero desired keeps the heading.
function KillerBrain.turnToward(hx: number, hz: number, dx: number, dz: number, maxRadians: number): (number, number)
	local hl = math.sqrt(hx * hx + hz * hz)
	local dl = math.sqrt(dx * dx + dz * dz)
	if dl < 1e-6 then
		if hl < 1e-6 then
			return 0, -1
		end
		return hx / hl, hz / hl
	end
	dx, dz = dx / dl, dz / dl
	if hl < 1e-6 then
		return dx, dz
	end
	hx, hz = hx / hl, hz / hl
	local cross = hx * dz - hz * dx
	local dot = hx * dx + hz * dz
	local angle = math.atan2(cross, dot) -- signed angle from heading to desired
	if math.abs(angle) <= maxRadians then
		return dx, dz
	end
	local a = if angle > 0 then maxRadians else -maxRadians
	local c, s = math.cos(a), math.sin(a)
	return hx * c - hz * s, hx * s + hz * c
end

return KillerBrain
