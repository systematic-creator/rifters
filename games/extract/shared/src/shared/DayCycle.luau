--!strict
-- Short day/night cycle for the horror world (OT-222). Pure: no Roblox services.
--
-- Owner design note (2026-12-08): "the day cycle should be short for the horror world", with a
-- short daytime and a much longer night. One in-game day (24 in-game hours) runs in 9 real
-- minutes; the night alone (6.0 min) is 3x the day (2.0 min). Every other genre keeps the fixed
-- ClockTime of its lighting preset (Shared.LightingPresets), exactly as before.
--
-- The lead tunes the cycle here: each phase names its in-game hours and its real seconds.
-- On the horror maps a per-raid time-of-day pick (OT-213, once merged) only sets the starting
-- hour; with no pick a horror raid starts at dusk.
local LightingPresets = require(script.Parent.LightingPresets)

export type Phase = {
	name: string,
	fromHour: number, -- in-game hour the phase starts at (0-24)
	toHour: number, -- in-game hour it ends at; may wrap past 24 (night 19 -> 5)
	seconds: number, -- real seconds the phase lasts
}

export type Cycle = {
	startHour: number, -- where a raid starts when no time-of-day pick is given
	phases: { Phase }, -- in order, contiguous, covering 24 in-game hours
}

local DayCycle = {}

DayCycle.Cycles = {
	horror = {
		startHour = 18, -- dusk: the raid opens in the moonlit look and slides into night
		phases = {
			{ name = "dawn", fromHour = 5, toHour = 6, seconds = 30 },
			{ name = "day", fromHour = 6, toHour = 18, seconds = 120 },
			{ name = "dusk", fromHour = 18, toHour = 19, seconds = 30 },
			{ name = "night", fromHour = 19, toHour = 5, seconds = 360 },
		},
	},
} :: { [string]: Cycle }

-- The preset each genre's maps light with, for the fixed ClockTime of the genres without a cycle.
DayCycle.FixedPreset = {
	horror = "night_fog",
	western = "dusk",
	postapoc = "overcast",
	cartoon = "daylight",
	hub = "hub_void",
} :: { [string]: string }

-- How many in-game hours a phase spans (wrapping past midnight).
local function span(phase: Phase): number
	return (phase.toHour - phase.fromHour) % 24
end

-- The genre's cycle, or nil when the genre keeps a fixed ClockTime (every genre but horror).
function DayCycle.cycle(genre: string): Cycle?
	return DayCycle.Cycles[genre]
end

-- Real seconds for one full in-game day of the genre's cycle (nil without a cycle).
function DayCycle.lengthSeconds(genre: string): number?
	local c = DayCycle.Cycles[genre]
	if not c then
		return nil
	end
	local total = 0
	for _, phase in c.phases do
		total += phase.seconds
	end
	return total
end

-- Real seconds a phase lasts in the genre's cycle (nil when there is no such phase).
function DayCycle.phaseSeconds(genre: string, name: string): number?
	local c = DayCycle.Cycles[genre]
	if not c then
		return nil
	end
	for _, phase in c.phases do
		if phase.name == name then
			return phase.seconds
		end
	end
	return nil
end

-- Real seconds into the cycle (measured from the first phase's start) at which the cycle shows
-- the given in-game hour.
local function secondsAtHour(c: Cycle, hour: number): number
	hour %= 24
	local elapsed = 0
	for _, phase in c.phases do
		local into = (hour - phase.fromHour) % 24
		local s = span(phase)
		if into < s then
			return elapsed + phase.seconds * (into / s)
		end
		elapsed += phase.seconds
	end
	return 0
end

-- The phase name at an in-game hour (nil without a cycle).
function DayCycle.phaseAt(genre: string, hour: number): string?
	local c = DayCycle.Cycles[genre]
	if not c then
		return nil
	end
	hour %= 24
	for _, phase in c.phases do
		if (hour - phase.fromHour) % 24 < span(phase) then
			return phase.name
		end
	end
	return nil
end

-- Lighting.ClockTime after `elapsedSeconds` of real time. Horror loops through its cycle from
-- `startHour` (an OT-213 pick) or from dusk; every other genre returns its preset's fixed
-- ClockTime. Continuous, and always in [0, 24).
function DayCycle.clockTimeAt(genre: string, elapsedSeconds: number, startHour: number?): number
	local c = DayCycle.Cycles[genre]
	if not c then
		local preset = LightingPresets[DayCycle.FixedPreset[genre] or ""]
		return if preset then preset.ClockTime else 12
	end
	local length = DayCycle.lengthSeconds(genre) :: number
	local t = (secondsAtHour(c, startHour or c.startHour) + math.max(0, elapsedSeconds)) % length
	for _, phase in c.phases do
		if t < phase.seconds then
			return (phase.fromHour + span(phase) * (t / phase.seconds)) % 24
		end
		t -= phase.seconds
	end
	return c.phases[1].fromHour % 24
end

return DayCycle
