--!strict
-- Lighting presets a manifest can name. Colors are { r, g, b } in 0-255 so this stays pure data.
-- Genre is readable metadata, not a raw Roblox property/section. The preset
-- validator and applicator can keep enumerating only the actual settings.
return {
	-- Moody but readable (docs/visual-direction.md): a cool moonlit floor that stays below
	-- FlashlightRules.AmbientLift so the light still matters. Brightened 2026-12-07 (owner
	-- t99u: maps looked too dark on a phone): more fill, exposure and moonlight, same cool hue.
	-- VisualPresets adds an Atmosphere, which replaces the Fog* values below while it exists
	-- (they remain the fallback).
	night_fog = setmetatable({
		ClockTime = 0.5,
		Brightness = 1.2,
		Ambient = { 36, 38, 45 },
		OutdoorAmbient = { 42, 44, 56 },
		FogColor = { 30, 34, 48 },
		FogStart = 0,
		FogEnd = 220,
		ExposureCompensation = 0.2,
	}, { __index = table.freeze({ genre = "horror" }) }),
	overcast = setmetatable({
		ClockTime = 15,
		Brightness = 1.6,
		Ambient = { 110, 110, 115 },
		OutdoorAmbient = { 130, 130, 135 },
		FogColor = { 180, 180, 185 },
		FogStart = 50,
		FogEnd = 600,
		ExposureCompensation = 0.1,
	}, { __index = table.freeze({ genre = "postapoc" }) }),
	-- Golden hour with the sun just above the bluffs, so shadows and sun rays read.
	dusk = setmetatable({
		ClockTime = 17.9,
		Brightness = 2.2,
		Ambient = { 88, 70, 62 },
		OutdoorAmbient = { 138, 106, 90 },
		FogColor = { 140, 98, 84 },
		FogStart = 40,
		FogEnd = 450,
		ExposureCompensation = 0.15,
	}, { __index = table.freeze({ genre = "western" }) }),
	-- Rev 12 (owner t103u): lit by the celestial bodies (Shared/HubCelestialSpec). ClockTime
	-- stays 0.5 so the key light is the moon, and the Crown is placed on the moon's direction
	-- (it hides the disc): the key comes from the Crown (its gold is VisualPresets'
	-- ColorShift_Top). The fill leans violet-pink toward the Candy Aurora and is a touch
	-- brighter (was Ambient 70, 78, 120 / Outdoor 95, 110, 160 / exposure 0.25).
	hub_void = setmetatable({
		ClockTime = 0.5,
		Brightness = 1.6,
		Ambient = { 80, 80, 126 },
		OutdoorAmbient = { 108, 110, 170 },
		FogColor = { 6, 8, 20 },
		FogStart = 600,
		FogEnd = 3500,
		ExposureCompensation = 0.3,
	}, { __index = table.freeze({ genre = "all" }) }),
	daylight = setmetatable({
		ClockTime = 13,
		Brightness = 2,
		Ambient = { 120, 120, 120 },
		OutdoorAmbient = { 140, 140, 140 },
		FogColor = { 190, 200, 215 },
		FogStart = 200,
		FogEnd = 2000,
		ExposureCompensation = 0,
	}, { __index = table.freeze({ genre = "cartoon" }) }),
}
