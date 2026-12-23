--!strict
-- Killer watchdog (pure; the runtime is KillerAI). A killer that is lost (outside the world,
-- a broken position) or stuck (it wants to walk but has not moved for a while) looks to a
-- survivor like a killer that never spawned or is invisible. KillerAI asks this module once a
-- tick; it answers "lost", "stuck" or nil, and does the recovery itself.
--
--   lost   the root is not a finite position, or it is far below / above its home
--   stuck  it wanted to walk at a real speed for StuckSeconds and moved less than StuckDistance
local KillerWatch = {}

KillerWatch.StuckSeconds = 14 -- trying to walk without getting anywhere for this long
KillerWatch.StuckDistance = 2 -- studs; moving less than this counts as not moving
KillerWatch.MinWalkSpeed = 5 -- below this a killer is lingering, winding up or recovering
KillerWatch.LostBelow = 60 -- studs below home (fell out of the map)
KillerWatch.LostAbove = 250 -- studs above home (flung away)
KillerWatch.LostRange = 3000 -- studs from the world origin (a broken position)

-- While chasing, a survivor is waiting: the window is much shorter, and failed paths shorten it more.
KillerWatch.ChaseStuckSeconds = 5 -- little progress for this long while chasing is stuck
KillerWatch.ChaseFailedPathSeconds = 3 -- ... or this long when the last paths failed
KillerWatch.FailedPaths = 2 -- consecutive failed paths that count as "the path is failing"

-- Chase warning (the KillerChase event: chase music and the HUD "you are being hunted").
KillerWatch.WarnDistance = 60 -- it starts only when the pursuer is this close...
KillerWatch.WarnClearDistance = 80 -- ... and ends when it is farther than this
KillerWatch.WarnGraceSeconds = 1.5 -- no valid path or no progress for this long ends it

-- Where a stuck chaser may be put back (a spawn-like point, unseen, near the target).
KillerWatch.RepositionMin = 30 -- studs from the target (never on top of a survivor)
KillerWatch.RepositionMax = 90
KillerWatch.RepositionIdeal = 45
KillerWatch.RepositionSurvivorMin = 30 -- studs from every survivor

export type Watch = {
	anchor: Vector3?, -- where the current attempt to walk started
	since: number, -- raid clock when it started
	strikes: number, -- consecutive stuck verdicts (reset when it moves)
	chaseStrikes: number?, -- consecutive stuck verdicts while chasing
}

function KillerWatch.new(): Watch
	return { anchor = nil, since = 0, strikes = 0 }
end

local function finite(n: number): boolean
	return n == n and math.abs(n) < math.huge
end

-- Is `pos` a position the killer can be in? `home` is where it was placed.
function KillerWatch.isLost(pos: Vector3, home: Vector3): boolean
	if not (finite(pos.X) and finite(pos.Y) and finite(pos.Z)) then
		return true
	end
	if math.abs(pos.X) > KillerWatch.LostRange or math.abs(pos.Z) > KillerWatch.LostRange then
		return true
	end
	return pos.Y < home.Y - KillerWatch.LostBelow or pos.Y > home.Y + KillerWatch.LostAbove
end

-- One tick. `walking` is true when the brain wants the killer to walk at `speed`. `chasing` is true
-- in the chase state and `failedPaths` is how many paths in a row failed: both shorten the window.
function KillerWatch.step(
	w: Watch,
	now: number,
	pos: Vector3,
	home: Vector3,
	walking: boolean,
	speed: number,
	chasing: boolean?,
	failedPaths: number?
): string?
	if KillerWatch.isLost(pos, home) then
		w.anchor, w.strikes = nil, 0
		return "lost"
	end
	if not walking or speed < KillerWatch.MinWalkSpeed then
		w.anchor, w.strikes = nil, 0
		return nil
	end
	local anchor = w.anchor
	if anchor == nil then
		w.anchor, w.since = pos, now
		return nil
	end
	local moved = Vector3.new(pos.X - anchor.X, 0, pos.Z - anchor.Z).Magnitude
	if moved >= KillerWatch.StuckDistance then
		w.anchor, w.since, w.strikes = pos, now, 0
		return nil
	end
	local window = KillerWatch.StuckSeconds
	if chasing == true then
		window = if (failedPaths or 0) >= KillerWatch.FailedPaths
			then KillerWatch.ChaseFailedPathSeconds
			else KillerWatch.ChaseStuckSeconds
	end
	if now - w.since >= window then
		w.anchor, w.since = pos, now
		w.strikes += 1
		return "stuck"
	end
	return nil
end

-- What a stuck chaser does at strike `n` (the strike count after the verdict): 1 recompute the
-- path, 2 reposition near the target, 3 and later give up the chase.
function KillerWatch.chaseAction(strikes: number): string
	if strikes <= 1 then
		return "repath"
	elseif strikes == 2 then
		return "reposition"
	end
	return "abandon"
end

-- The chase warning's state. `now` is any steady clock.
export type Warn = { on: boolean, badSince: number? }

function KillerWatch.newWarn(): Warn
	return { on = false, badSince = nil }
end

-- Should the hunted survivor be told "you are being chased" right now? Only while the killer is
-- actually pursuing (a hunting state), has a valid way to the survivor (a clear line or a good
-- path), is not stuck, and is within a sensible distance. It starts inside WarnDistance and ends
-- beyond WarnClearDistance (no flicker in between), and a path that stays bad for
-- WarnGraceSeconds ends it.
function KillerWatch.warn(
	w: Warn,
	now: number,
	input: { hunting: boolean, distance: number?, reachable: boolean, stuck: boolean }
): boolean
	local distance = input.distance
	if not input.hunting or distance == nil or input.stuck then
		w.on, w.badSince = false, nil
		return false
	end
	if distance > KillerWatch.WarnClearDistance or (not w.on and distance > KillerWatch.WarnDistance) then
		w.on, w.badSince = false, nil
		return false
	end
	if input.reachable then
		w.badSince = nil
		w.on = true
		return true
	end
	local since = w.badSince or now
	w.badSince = since
	if now - since >= KillerWatch.WarnGraceSeconds then
		w.on = false
		return false
	end
	return w.on
end

-- A put-back point for a stuck chaser: of `candidates` (spawn-like points), the one whose distance
-- to `target` is closest to RepositionIdeal, within [RepositionMin, RepositionMax] of it, at least
-- RepositionSurvivorMin from every survivor, inside `reach` studs of `home`, passing `clear` (the
-- hush and rift clearances) and not seen by any survivor (`seen`). Returns nil when none fits.
function KillerWatch.pickReposition(
	candidates: { Vector3 },
	target: Vector3,
	survivors: { Vector3 },
	home: Vector3,
	reach: number,
	clear: (Vector3) -> boolean,
	seen: (Vector3) -> boolean
): Vector3?
	local best: Vector3? = nil
	local bestScore = math.huge
	for _, p in candidates do
		local toTarget = Vector3.new(p.X - target.X, 0, p.Z - target.Z).Magnitude
		if toTarget >= KillerWatch.RepositionMin and toTarget <= KillerWatch.RepositionMax then
			local toHome = Vector3.new(p.X - home.X, 0, p.Z - home.Z).Magnitude
			local score = math.abs(toTarget - KillerWatch.RepositionIdeal)
			if toHome <= reach and score < bestScore then
				local ok = true
				for _, s in survivors do
					if Vector3.new(p.X - s.X, 0, p.Z - s.Z).Magnitude < KillerWatch.RepositionSurvivorMin then
						ok = false
						break
					end
				end
				if ok and clear(p) and not seen(p) then
					best, bestScore = p, score
				end
			end
		end
	end
	return best
end

return KillerWatch
