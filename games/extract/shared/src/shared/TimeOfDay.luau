--!strict
-- Raid time of day (OT-213). Pure: no Roblox services.
--
-- Each raid gets one time of day (dawn, day, dusk, night), picked once on the server from a
-- seed, so raids look different and night stays the rarer, tenser one (about 15 %). The server
-- applies the map's lighting preset first (Atmosphere.apply), then the look below on top of it
-- (Atmosphere.applyTimeOfDay). Each map keeps its own hue and mood: a cool moonlit night for
-- horror, a warm golden dusk for the western map. A look only lists what it changes; anything
-- it leaves out keeps the preset's value.
--
-- Rules the tests hold (docs: studio/docs/visual-direction.md, "Raid time of day"):
-- - night ambient stays below FlashlightRules.AmbientLift, so the flashlight still matters;
-- - night exposure is never below the map's own baseline (readable on a phone at Brightness 0);
-- - every value stays inside the LightingPresets / VisualPresets ranges.
-- Horror maps (night_fog): the pick only sets the starting hour of the horror day cycle
-- (OT-222, lead decision 2026-12-08), so their looks change ClockTime and nothing else.
local LightingPresets = require(script.Parent.LightingPresets)
local VisualPresets = require(script.Parent.VisualPresets)

export type Look = {
	ClockTime: number?,
	Brightness: number?,
	Ambient: { number }?,
	OutdoorAmbient: { number }?,
	ExposureCompensation: number?,
	Density: number?, -- Atmosphere.Density
	Haze: number?, -- Atmosphere.Haze
}

export type Resolved = {
	timeOfDay: string,
	ClockTime: number,
	Brightness: number,
	Ambient: { number },
	OutdoorAmbient: { number },
	ExposureCompensation: number,
	Density: number?,
	Haze: number?,
}

local TimeOfDay = {}

-- Lighting attribute the server sets to the picked name, for the client display.
TimeOfDay.Attribute = "EX_TimeOfDay"

-- Pick order is fixed so a seed always maps to the same preset.
TimeOfDay.Order = { "dawn", "day", "dusk", "night" }

TimeOfDay.Weights = {
	dawn = 0.25,
	day = 0.35,
	dusk = 0.25,
	night = 0.15,
} :: { [string]: number }

-- UI string keys (Shared.Strings) for the words shown with the icon.
TimeOfDay.StringKeys = {
	dawn = "time_of_day.dawn",
	day = "time_of_day.day",
	dusk = "time_of_day.dusk",
	night = "time_of_day.night",
} :: { [string]: string }

-- Per lighting preset: what each time of day changes. A preset with no entry is left alone.
TimeOfDay.Looks = {
	-- Horror (Slasher Town, Forest Cabin): always the moonlit night_fog look; the pick only
	-- sets the starting hour (OT-222's cycle then runs from it).
	night_fog = {
		dawn = { ClockTime = 5.5 },
		day = { ClockTime = 12 },
		dusk = { ClockTime = 18 },
		night = { ClockTime = 0.5 },
	},
	-- Western (Dust Creek): the base preset is the warm golden dusk.
	dusk = {
		dawn = {
			ClockTime = 6.4,
			Brightness = 2,
			Ambient = { 84, 74, 78 },
			OutdoorAmbient = { 128, 108, 104 },
			ExposureCompensation = 0.15,
			Haze = 1.5,
		},
		day = {
			ClockTime = 13,
			Brightness = 2.6,
			Ambient = { 110, 96, 84 },
			OutdoorAmbient = { 160, 140, 120 },
			ExposureCompensation = 0.1,
			Density = 0.22,
			Haze = 1,
		},
		dusk = {},
		-- Moonlit desert: cool, lower haze so the bluffs still read against the sky.
		night = {
			ClockTime = 0.3,
			Brightness = 1.3,
			Ambient = { 44, 44, 56 },
			OutdoorAmbient = { 56, 56, 70 },
			ExposureCompensation = 0.25,
			Density = 0.24,
			Haze = 0.8,
		},
	},
	-- Post-apocalyptic (overcast, for the Rust Lands maps to come): the base is a grey day.
	overcast = {
		dawn = {
			ClockTime = 6.5,
			Brightness = 1.4,
			Ambient = { 96, 94, 100 },
			OutdoorAmbient = { 116, 112, 118 },
		},
		day = {},
		dusk = {
			ClockTime = 18,
			Brightness = 1.4,
			Ambient = { 104, 92, 86 },
			OutdoorAmbient = { 124, 108, 100 },
		},
		night = {
			ClockTime = 0.5,
			Brightness = 1,
			Ambient = { 46, 48, 54 },
			OutdoorAmbient = { 56, 58, 66 },
			ExposureCompensation = 0.25,
			Haze = 1,
		},
	},
	-- Cartoon (daylight): bright and playful at every hour; the night is a soft blue.
	daylight = {
		dawn = {
			ClockTime = 7,
			Brightness = 1.8,
			Ambient = { 124, 114, 126 },
			OutdoorAmbient = { 146, 132, 146 },
		},
		day = {},
		dusk = {
			ClockTime = 18,
			Brightness = 1.8,
			Ambient = { 130, 108, 110 },
			OutdoorAmbient = { 150, 124, 124 },
		},
		night = {
			ClockTime = 0,
			Brightness = 1.4,
			Ambient = { 60, 62, 80 },
			OutdoorAmbient = { 68, 70, 88 },
			ExposureCompensation = 0.3,
		},
	},
} :: { [string]: { [string]: Look } }

local TWO32 = 4294967296

-- A number in [0, 1) from an integer seed (xorshift32 after a mix; bit32 keeps it exact).
function TimeOfDay.unit(seed: number): number
	local x = bit32.bxor(math.floor(math.abs(seed)) % TWO32, 0x9E3779B9)
	if x == 0 then
		x = 0x6D2B79F5
	end
	for _ = 1, 6 do
		x = bit32.bxor(x, bit32.lshift(x, 13))
		x = bit32.bxor(x, bit32.rshift(x, 17))
		x = bit32.bxor(x, bit32.lshift(x, 5))
	end
	return x / TWO32
end

-- A seed for one raid server from its JobId and the start time (os.time()).
function TimeOfDay.seedFrom(jobId: string, now: number): number
	local h = 5381
	for i = 1, #jobId do
		h = (h * 33 + string.byte(jobId, i)) % TWO32
	end
	return bit32.bxor(h, math.floor(math.abs(now)) % TWO32)
end

-- The time of day for a seed. Deterministic: the same seed always gives the same pick.
function TimeOfDay.pick(seed: number): string
	local u = TimeOfDay.unit(seed)
	local acc = 0
	for _, name in TimeOfDay.Order do
		acc += TimeOfDay.Weights[name]
		if u < acc then
			return name
		end
	end
	return TimeOfDay.Order[#TimeOfDay.Order]
end

-- OT-265 (D166): the stage a raid loads into. `seeded` is TimeOfDay.pick's result; `members`
-- the squad in join order; `leader` the squad leader if the server knows it (nil: unknown);
-- `stageOf[member]` the stage of that member's open time-specific quest (nil: none), read by
-- the caller from server-loaded profiles. The leader's quest wins; else the first member in
-- join order holding one; else the seeded pick, unchanged. Returns the stage and why:
-- "leader", "member" (a solo player's own quest counts as "member"), or "seeded".
function TimeOfDay.resolveLoad(
	seeded: string,
	members: { any },
	leader: any?,
	stageOf: { [any]: string? }
): (string, string)
	local function valid(stage: any): boolean
		return type(stage) == "string" and TimeOfDay.Weights[stage] ~= nil
	end
	if leader ~= nil and table.find(members, leader) and valid(stageOf[leader]) then
		return stageOf[leader] :: string, "leader"
	end
	for _, member in members do
		if valid(stageOf[member]) then
			return stageOf[member] :: string, "member"
		end
	end
	return seeded, "seeded"
end

-- The final lighting values for a map preset at a time of day: the preset, then the look on
-- top. Nil for an unknown time of day or a preset with no looks (the hub).
function TimeOfDay.resolve(presetName: string, timeOfDay: string): Resolved?
	local looks = TimeOfDay.Looks[presetName]
	local look = looks and looks[timeOfDay]
	local base = LightingPresets[presetName]
	if not look or not base then
		return nil
	end
	local visual = VisualPresets[presetName]
	local air = visual and visual.atmosphere
	return {
		timeOfDay = timeOfDay,
		ClockTime = look.ClockTime or base.ClockTime,
		Brightness = look.Brightness or base.Brightness,
		Ambient = look.Ambient or base.Ambient,
		OutdoorAmbient = look.OutdoorAmbient or base.OutdoorAmbient,
		ExposureCompensation = look.ExposureCompensation or base.ExposureCompensation,
		Density = look.Density or (air and air.Density),
		Haze = look.Haze or (air and air.Haze),
	}
end

return TimeOfDay
