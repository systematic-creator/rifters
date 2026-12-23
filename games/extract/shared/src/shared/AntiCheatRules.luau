--!strict
-- Pure anti-cheat maths (Lune-tested); the runtime is server/AntiCheat.luau.
local AntiCheatRules = {}

-- Horizontal studs per second between two positions (falling and jumping do not count).
function AntiCheatRules.horizontalSpeed(a: any, b: any, seconds: number): number
	if seconds <= 0 then
		return 0
	end
	local dx, dz = b.X - a.X, b.Z - a.Z
	return math.sqrt(dx * dx + dz * dz) / seconds
end

-- Too fast for the server-set walk speed? Generous on purpose: lag spikes and physics
-- pushes must not trip it.
function AntiCheatRules.tooFast(speed: number, allowed: number, tolerance: number, slack: number): boolean
	return speed > allowed * tolerance + slack
end

-- Does a ray hit count as a wall the player went through? Only tall, anchored, collidable
-- parts hit side-on (not floors, ramps or roofs), and not at the very ends of the segment.
function AntiCheatRules.isWall(
	anchored: boolean,
	canCollide: boolean,
	height: number,
	normalY: number,
	hitDistance: number,
	segment: number,
	minHeight: number
): boolean
	return anchored
		and canCollide
		and height >= minHeight
		and math.abs(normalY) < 0.3
		and hitDistance > 0.3
		and hitDistance < segment - 0.3
end

-- Per-player token count for dropped remote calls: returns the new count and whether it
-- crossed the flood limit (count resets every second).
function AntiCheatRules.floodStep(
	count: number,
	windowStart: number,
	now: number,
	limit: number
): (number, number, boolean)
	if now - windowStart >= 1 then
		return 1, now, false
	end
	count += 1
	return count, windowStart, count == limit + 1
end

-- Movement rules added in OT-029 (docs/anticheat.md, "Movement rules"). Each takes plain
-- numbers. They are tuned so normal play (walk, sprint, jump, fall, lag) never trips them:
-- a miss is better than a false positive.

-- Hover time: add `dt` while the player is airborne (no floor, not climbing or swimming)
-- with a vertical speed under `hoverSpeed`, else reset to 0. A jump's apex passes the
-- band in a few hundredths of a second; a fall is fast; a hover or fly stays in it.
function AntiCheatRules.hoverStep(
	airSeconds: number,
	dt: number,
	airborne: boolean,
	vy: number,
	hoverSpeed: number
): number
	if airborne and math.abs(vy) < hoverSpeed then
		return airSeconds + dt
	end
	return 0
end

-- Hovering or flying: airborne with a near-zero vertical speed for longer than a whole
-- jump plus slack.
function AntiCheatRules.airborneTooLong(airSeconds: number, maxJumpAirSeconds: number, slack: number): boolean
	return airSeconds > maxJumpAirSeconds + slack
end

-- Climbing faster than a jump plus a ledge can explain: rising `dy` studs in `seconds`
-- is allowed up to one jump-and-ledge (`maxRise`) plus `slack` studs per second (stairs,
-- ramps and ladders). Falling (dy < 0) never counts.
function AntiCheatRules.verticalTooFast(dy: number, seconds: number, maxRise: number, slack: number): boolean
	if dy <= 0 or seconds < 0 then
		return false
	end
	return dy > maxRise + slack * seconds
end

-- The distance the teleport check measures: horizontal distance plus any rise. A drop
-- is left out, so falling from a roof is never a teleport.
function AntiCheatRules.jumpDistance(a: any, b: any): number
	local dx, dz = b.X - a.X, b.Z - a.Z
	return math.sqrt(dx * dx + dz * dz) + math.max(0, b.Y - a.Y)
end

-- One sample to the next moved farther than anything allowed. `seconds` is the time
-- since the player last moved (not since the last sample), so a lagging client that
-- freezes and then catches up is not a teleport.
function AntiCheatRules.teleportJump(distance: number, seconds: number, maxSpeed: number): boolean
	if distance <= 0 then
		return false
	end
	if seconds <= 0 then
		return true -- moved with no time passing: only a teleport does that
	end
	return distance / seconds > maxSpeed
end

-- Sprinting with an empty stamina bar: moving faster than the server-set walk speed
-- (times `tolerance`) while stamina is empty. Flag only (no correction).
function AntiCheatRules.sprintWithoutStamina(
	speed: number,
	walkSpeed: number,
	staminaEmpty: boolean,
	tolerance: number
): boolean
	return staminaEmpty and speed > walkSpeed * tolerance
end

return AntiCheatRules
