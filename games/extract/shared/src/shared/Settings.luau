--!strict
-- Player settings saved in the profile (pure; tested offline). Every value from a client
-- or the store goes through sanitize(), so bad values fall back to defaults.
-- `brightness` (owner t99u) is a client exposure offset in stops, capped at -0.3 to +0.6 so
-- it cannot erase darkness as a gameplay element (client/BrightnessFx.luau applies it). It
-- lives inside profile.settings, so older profiles get the default 0 with no version bump.
-- OT-158 (accessibility): `subtitles` (default on) captions a few critical sounds
-- (shared/Captions.luau); `colorblindMarkers` (default off) swaps loot rarity colours for a
-- palette that does not rely on green against red (ItemDb.RaritiesColorblind). Same rule:
-- older profiles get the defaults, no version bump.
export type Settings = {
	popups: string,
	buttonScale: number,
	hudScale: number,
	leftHanded: boolean,
	haptics: boolean,
	showHints: boolean, -- controller button hints on screen (gamepad only)
	brightness: number, -- client-only exposure offset (stops) on top of the place's lighting
	subtitles: boolean, -- OT-158: captions for key sounds
	colorblindMarkers: boolean, -- OT-158: colour-blind-safe loot rarity colours
}

local Settings = {}

Settings.Defaults = {
	popups = "Full",
	buttonScale = 1,
	hudScale = 1,
	leftHanded = false,
	haptics = true,
	showHints = true,
	brightness = 0,
	subtitles = true,
	colorblindMarkers = false,
}
Settings.Limits = { buttonScale = { 0.75, 1.5 }, hudScale = { 0.75, 1.25 }, brightness = { -0.3, 0.6 } }
Settings.Step = 0.05

local function scale(v: any, key: string): number
	local lim = Settings.Limits[key]
	if type(v) ~= "number" or v ~= v then
		return (Settings.Defaults :: any)[key]
	end
	local snapped = math.floor(v / Settings.Step + 0.5) * Settings.Step
	-- round away float noise (0.75000001)
	snapped = math.floor(snapped * 100 + 0.5) / 100
	return math.clamp(snapped, lim[1], lim[2])
end

-- One press of - / + on the brightness row (stops).
Settings.BrightnessStep = 0.1

-- "-0.3", "0", "+0.6": the brightness row's value, signed so a boost is obvious.
function Settings.brightnessText(v: number): string
	local clean = Settings.sanitize({ brightness = v }).brightness
	if math.abs(clean) < 1e-6 then
		return "0"
	end
	return string.format("%+.1f", clean)
end

function Settings.default(): Settings
	return table.clone(Settings.Defaults)
end

function Settings.sanitize(raw: any): Settings
	local s = Settings.default()
	if type(raw) ~= "table" then
		return s
	end
	s.buttonScale = scale(raw.buttonScale, "buttonScale")
	s.hudScale = scale(raw.hudScale, "hudScale")
	if type(raw.leftHanded) == "boolean" then
		s.leftHanded = raw.leftHanded
	end
	if type(raw.haptics) == "boolean" then
		s.haptics = raw.haptics
	end
	if type(raw.showHints) == "boolean" then
		s.showHints = raw.showHints
	end
	s.brightness = scale(raw.brightness, "brightness")
	if type(raw.subtitles) == "boolean" then
		s.subtitles = raw.subtitles
	end
	if type(raw.colorblindMarkers) == "boolean" then
		s.colorblindMarkers = raw.colorblindMarkers
	end
	if raw.popups == "Reduced" or raw.popups == "Off" then
		s.popups = raw.popups
	end
	return s
end

return Settings
