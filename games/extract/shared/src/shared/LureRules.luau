--!strict
-- Pure lure rules for thrown Noise Lures and search-noise amplifiers
-- (spec 06 section 22.5, D376, D379, D394). No Roblox services and no
-- side effects. Nothing live requires this yet; later raid wiring will
-- call it when a player throws a lure or finishes a search.
--
-- A thrown Noise Lure lands up to 30 studs ahead along the flat facing
-- direction and makes a 40-stud noise every 1.5 s for 6 s, starting on
-- landing: pulses at thrownAt, +1.5, +3 and +4.5. It is active from
-- thrownAt until, but not including, thrownAt + 6. A player brings at
-- most 3 Noise Lures into a raid. Amplifier factors match the factors
-- SearchNoiseRules.noiseRadius applies: a carried Resonator is 1.3
-- (at most one counts, and it is not consumed), and Blood Moon or
-- Rift Surge is 1.25 (both together still count once). Lure items
-- are found or crafted, never sold for Robux; no item ids live here.
local LureRules = {}

export type Point = { x: number, y: number?, z: number }
export type AmplifierFactors = { resonator: number, event: number, combined: number }
export type AmplifierOptions = {
	resonator: (boolean | number)?,
	resonatorCount: number?,
	bloodMoon: boolean?,
	riftSurge: boolean?,
}

LureRules.MaxThrowStuds = 30
LureRules.PulseRadiusStuds = 40
LureRules.PulseIntervalSeconds = 1.5
LureRules.DurationSeconds = 6
LureRules.MaxCarry = 3
LureRules.ResonatorFactor = 1.3 -- SearchNoiseRules.ResonatorFactor
LureRules.EventFactor = 1.25 -- SearchNoiseRules.EventFactor

local function finite(n: any): boolean
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

local function pointXZ(p: any): (number?, number?)
	if type(p) ~= "table" then
		return nil, nil
	end
	local x, z = p.x, p.z
	if not finite(x) or not finite(z) then
		x, z = p.X, p.Z
	end
	if not finite(x) or not finite(z) then
		x, z = p[1], p[2]
	end
	if finite(x) and finite(z) then
		return x, z
	end
	return nil, nil
end

-- The point where a thrown lure lands: `distance` studs from `origin`
-- along the flat (XZ) facing direction, clamped to 0 to 30 studs. A
-- missing distance throws the full 30 studs. An origin or facing that
-- cannot be read, or a facing with no flat direction, lands at the
-- origin. The origin's y is kept when it has one.
function LureRules.landingPoint(origin: any, facing: any, distance: any): Point
	local oxRead, ozRead = pointXZ(origin)
	if oxRead == nil or ozRead == nil then
		return { x = 0, z = 0 }
	end
	local ox: number = oxRead
	local oz: number = ozRead
	local fxRead, fzRead = pointXZ(facing)
	local fx: number = fxRead or 0
	local fz: number = fzRead or 0
	local length = math.sqrt(fx * fx + fz * fz)
	local clamped = LureRules.MaxThrowStuds
	if finite(distance) then
		clamped = math.clamp(distance, 0, LureRules.MaxThrowStuds)
	end
	local point: Point = { x = ox, z = oz }
	if type(origin) == "table" and finite(origin.y) then
		point.y = origin.y
	elseif type(origin) == "table" and finite(origin.Y) then
		point.y = origin.Y
	end
	if length <= 0 or clamped <= 0 then
		return point
	end
	point.x = ox + fx / length * clamped
	point.z = oz + fz / length * clamped
	return point
end

-- The pulse times due by `now`: every 1.5 s from the landing pulse at
-- thrownAt, while the lure is inside its 6 s life. Times are absolute,
-- in the same clock as thrownAt. Before the throw, or with unreadable
-- times, no pulse is due.
function LureRules.pulses(thrownAt: any, now: any): { number }
	local out: { number } = {}
	if not finite(thrownAt) or not finite(now) or now < thrownAt then
		return out
	end
	local pulseCount = math.floor(LureRules.DurationSeconds / LureRules.PulseIntervalSeconds)
	for i = 0, pulseCount - 1 do
		local at = thrownAt + i * LureRules.PulseIntervalSeconds
		if at <= now then
			table.insert(out, at)
		end
	end
	return out
end

-- True during the lure's 6 s life: at thrownAt, and no longer at
-- thrownAt + 6.
function LureRules.active(thrownAt: any, now: any): boolean
	if not finite(thrownAt) or not finite(now) then
		return false
	end
	return now >= thrownAt and now < thrownAt + LureRules.DurationSeconds
end

-- A throw needs a lure in hand. `count` is the Noise Lures the player
-- still carries; at most MaxCarry are brought into a raid.
function LureRules.canThrow(count: any): boolean
	return finite(count) and count >= 1
end

-- The search-noise amplifier factors for SearchNoiseRules.noiseRadius.
-- Accepts a Resonator count (or a true boolean for one) with separate
-- Blood Moon and Rift Surge flags, or one options table in the shape
-- SearchNoiseRules takes: { resonator, resonatorCount, bloodMoon,
-- riftSurge }. At most one Resonator counts, and the two events count
-- once between them. With no amplifier every factor is 1.
function LureRules.amplifierFactors(resonator: any, bloodMoon: any, riftSurge: any): AmplifierFactors
	local resonatorCount = 0
	local moon = bloodMoon == true
	local surge = riftSurge == true
	if type(resonator) == "table" then
		local opts: AmplifierOptions = resonator
		if finite(opts.resonatorCount) then
			resonatorCount = opts.resonatorCount or 0
		elseif type(opts.resonator) == "number" and finite(opts.resonator) then
			resonatorCount = opts.resonator :: number
		elseif opts.resonator == true then
			resonatorCount = 1
		end
		moon = opts.bloodMoon == true
		surge = opts.riftSurge == true
	elseif type(resonator) == "number" and finite(resonator) then
		resonatorCount = resonator
	elseif resonator == true then
		resonatorCount = 1
	end
	local resonatorFactor = if resonatorCount >= 1 then LureRules.ResonatorFactor else 1
	local eventFactor = if moon or surge then LureRules.EventFactor else 1
	return {
		resonator = resonatorFactor,
		event = eventFactor,
		combined = resonatorFactor * eventFactor,
	}
end

return table.freeze(LureRules)
