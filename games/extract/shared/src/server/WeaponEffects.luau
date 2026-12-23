--!strict
-- Runtime prefix effects that last after a hit (OT-071, docs/weapon-scaling.md sections 2
-- and 8): Searing (damage over time on a killer or mob) and Warding (a short slow on a
-- killer). The numbers come from WeaponAffix.stats (`dot`, `slow`); this module only keeps
-- the timers. Melee calls `onHit` after a landed swing and `start` once; `step(now)` does
-- the work, so the tests drive it with a fake clock.
--
-- Rules:
-- - Searing: one DoT per target. A new hit refreshes it to its full length (the pending
--   tick keeps its time), so hits never stack ticks. On a killer it floors health at
--   `floorsKillerAt` (1): it can never empty a knockout bar or finish a killer, and it stops
--   while the killer is down or gone. It may kill a mob.
-- - Warding: one slow per killer. A new hit refreshes the end time, the factor never stacks.
--   The killer's own loop sets its Humanoid WalkSpeed every step, so the slow scales each
--   new value it sets until the slow ends, then puts the last one back. Limit: a value
--   equal to the current (slowed) speed fires no change signal, so that one write is not
--   slowed (at most until the next different write or the 2 s end).

local WeaponEffects = {}

local TICK_SECONDS = 1
-- Humanoid.WalkSpeed is a 32-bit float: a value read back differs slightly from the double
-- written, so our own writes are recognised with a tolerance and by the value read back.
local SPEED_EPSILON = 1e-3

local function sameSpeed(a: number, b: number): boolean
	return math.abs(a - b) <= SPEED_EPSILON
end

-- Writes a WalkSpeed and returns the value actually stored (float32).
local function writeSpeed(humanoid: any, value: number): number
	humanoid.WalkSpeed = value
	return humanoid.WalkSpeed
end

type Dot = {
	killer: any?,
	mob: any?,
	attacker: Player,
	perTick: number,
	ticks: number,
	ticksLeft: number,
	nextAt: number,
	floor: number,
}

type Slow = {
	humanoid: any,
	factor: number,
	untilAt: number,
	lastSet: number,
	conn: any?,
}

local dots: { [string]: Dot } = {}
local slows: { [number]: Slow } = {}
local started = false

local function keyOf(killer: any?, mob: any?): string
	return if killer then "k" .. tostring(killer.uid) else "m" .. tostring(mob.uid)
end

-- Searing: start or refresh the DoT on the target that was hit.
function WeaponEffects.addDot(attacker: Player, killer: any?, mob: any?, dot: any, now: number)
	if not killer and not mob then
		return
	end
	local ticks = math.max(1, math.floor(dot.seconds / TICK_SECONDS + 0.5))
	local key = keyOf(killer, mob)
	local d = dots[key]
	if d then
		d.ticksLeft = d.ticks -- refresh: full length again, the pending tick keeps its time
		d.attacker = attacker
		return
	end
	dots[key] = {
		killer = killer,
		mob = mob,
		attacker = attacker,
		perTick = dot.damage / ticks,
		ticks = ticks,
		ticksLeft = ticks,
		nextAt = now + TICK_SECONDS,
		floor = dot.floorsKillerAt or 1,
	}
end

-- Warding: start or refresh the slow on a killer that was hit.
function WeaponEffects.addSlow(killer: any, slow: any, now: number)
	local s = slows[killer.uid]
	if s then
		s.untilAt = now + slow.seconds -- refresh, never a second factor
		return
	end
	local humanoid = killer.model and killer.model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local factor = math.clamp(slow.factor, 0, 1)
	local entry: Slow = {
		humanoid = humanoid,
		factor = factor,
		untilAt = now + slow.seconds,
		lastSet = humanoid.WalkSpeed * factor,
		conn = nil,
	}
	-- registered before the first write, so a signal fired by that write sees our own value
	slows[killer.uid] = entry
	-- the killer loop writes a fresh speed every step: scale each new one exactly once
	entry.conn = humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
		local current = humanoid.WalkSpeed
		if slows[killer.uid] == entry and not sameSpeed(current, entry.lastSet) then
			entry.lastSet = current * entry.factor -- seen by a signal fired during the write
			entry.lastSet = writeSpeed(humanoid, entry.lastSet)
		end
	end)
	entry.lastSet = writeSpeed(humanoid, entry.lastSet)
end

-- Called by Melee after a swing landed (not ignored), with the weapon's stats.
function WeaponEffects.onHit(attacker: Player, killer: any?, mob: any?, stats: any, now: number)
	if stats.dot then
		WeaponEffects.addDot(attacker, killer, mob, stats.dot, now)
	end
	if stats.slow and killer then
		WeaponEffects.addSlow(killer, stats.slow, now)
	end
end

local function applyTick(d: Dot): boolean
	local killer, mob = d.killer, d.mob
	if killer then
		if not killer.isTargetable() then
			return false -- down or gone: the burn ends
		end
		local life = killer.life()
		if life.health > d.floor then
			life.health = math.max(d.floor, life.health - d.perTick)
			killer.model:SetAttribute("Health", life.health)
		end
		return true
	end
	if not mob.isAlive() then
		return false
	end
	local r = mob.takeHit({ damage = d.perTick, stun = 0 }, d.attacker)
	return not r.killed
end

-- Runs the DoT ticks that are due and ends slows that ran out.
function WeaponEffects.step(now: number)
	for key, d in dots do
		while d.ticksLeft > 0 and now >= d.nextAt do
			d.ticksLeft -= 1
			d.nextAt += TICK_SECONDS
			if not applyTick(d) then
				d.ticksLeft = 0
			end
		end
		if d.ticksLeft <= 0 then
			dots[key] = nil
		end
	end
	for uid, s in slows do
		if now >= s.untilAt then
			slows[uid] = nil
			if s.conn then
				s.conn:Disconnect()
			end
			if sameSpeed(s.humanoid.WalkSpeed, s.lastSet) and s.factor > 0 then
				s.humanoid.WalkSpeed = s.lastSet / s.factor
			end
		end
	end
end

-- Active effects, for tests: the number of DoTs and slows.
function WeaponEffects.counts(): (number, number)
	local nd, ns = 0, 0
	for _ in dots do
		nd += 1
	end
	for _ in slows do
		ns += 1
	end
	return nd, ns
end

-- Drops every effect (a new raid server, or tests).
function WeaponEffects.clear()
	for _, s in slows do
		if s.conn then
			s.conn:Disconnect()
		end
	end
	dots = {}
	slows = {}
end

-- Starts the server loop once.
function WeaponEffects.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		while true do
			task.wait(0.1)
			WeaponEffects.step(os.clock())
		end
	end)
end

return WeaponEffects
