-- Tests: lighting brightness pass and the Brightness setting (owner t99u)
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local LightingPresets = _ExtractTestCtx.LightingPresets
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	local Settings = loadModule(SHARED .. "Settings.luau")
	local VisualPresets = loadModule(SHARED .. "VisualPresets.luau")
	local FlashlightRules = loadModule(SHARED .. "FlashlightRules.luau", { math = math, type = type })

	test("brightness pass: night and dusk are lifted but night stays below the flashlight lift", function()
		local night = LightingPresets.night_fog
		check(night.Brightness > 0.5, "night moonlight brighter than 0.5")
		check(night.ExposureCompensation > -0.25, "night exposure lifted from -0.25")
		for i = 1, 3 do
			check(night.Ambient[i] > ({ 20, 22, 32 })[i], "night ambient lifted")
			check(night.OutdoorAmbient[i] > ({ 32, 36, 52 })[i], "night outdoor ambient lifted")
		end
		-- the flashlight must still clearly lift the scene
		for _, field in { "Ambient", "OutdoorAmbient" } do
			for i = 1, 3 do
				check(night[field][i] < FlashlightRules.AmbientLift[i], "night_fog " .. field .. " below the lift")
			end
		end
		-- cool moonlit hue kept: blue is the strongest channel
		check(night.Ambient[3] > night.Ambient[1] and night.Ambient[3] > night.Ambient[2], "night stays cool")
		local v = VisualPresets.night_fog
		check(v.atmosphere.Density < 0.4 and v.atmosphere.Haze < 1.6, "night haze thinner")

		local dusk = LightingPresets.dusk
		check(dusk.Brightness > 1.8 and dusk.ExposureCompensation > 0, "dusk lifted")
		check(dusk.ClockTime == 17.9, "dusk stays golden hour")
		check(night.ClockTime == 0.5, "night stays night")
		-- hub and daylight unchanged
		eq(LightingPresets.hub_void.Brightness, 1.6, "hub brightness unchanged")
		eq(LightingPresets.daylight.Brightness, 2, "daylight unchanged")
	end)

	test("brightness setting: default 0, clamped to -0.3..+0.6, snapped, migrated", function()
		eq(Settings.default().brightness, 0, "default 0")
		eq(Settings.sanitize(nil).brightness, 0, "no settings: 0")
		eq(Settings.sanitize({ buttonScale = 1.2, haptics = false }).brightness, 0, "older saved settings: 0")
		eq(Settings.sanitize({ brightness = 5 }).brightness, 0.6, "max +0.6")
		eq(Settings.sanitize({ brightness = -5 }).brightness, -0.3, "min -0.3")
		eq(Settings.sanitize({ brightness = math.huge }).brightness, 0.6, "infinity clamps")
		eq(Settings.sanitize({ brightness = 0 / 0 }).brightness, 0, "NaN falls back")
		eq(Settings.sanitize({ brightness = "bright" }).brightness, 0, "non-number falls back")
		eq(Settings.sanitize({ brightness = 0.23 }).brightness, 0.25, "snapped to 0.05")
		eq(Settings.sanitize({ brightness = -0.12 }).brightness, -0.1, "negative snapped")
		eq(Settings.Limits.brightness[1], -0.3, "limit min")
		eq(Settings.Limits.brightness[2], 0.6, "limit max")
		-- other settings survive alongside it
		local s = Settings.sanitize({ brightness = 0.4, hudScale = 1.1, showHints = false })
		eq(s.hudScale, 1.1, "hud scale kept")
		eq(s.showHints, false, "hints kept")
		eq(Settings.sanitize(s).brightness, 0.4, "round trip")
	end)

	test("brightness setting: signed text for the row", function()
		eq(Settings.brightnessText(0), "0", "zero")
		eq(Settings.brightnessText(0.3), "+0.3", "positive")
		eq(Settings.brightnessText(-0.3), "-0.3", "negative")
		eq(Settings.brightnessText(9), "+0.6", "clamped before display")
		eq(Settings.BrightnessStep, 0.1, "step")
	end)

	test("brightness setting: saved through SaveSettings and applied client-side in every place", function()
		local onboarding = fs.readFile(GAME .. "/shared/src/server/Onboarding.luau")
		check(string.find(onboarding, 'brightness = "number"', 1, true) ~= nil, "SaveSettings accepts brightness")
		local atmos = fs.readFile(GAME .. "/shared/src/server/Atmosphere.luau")
		check(
			string.find(atmos, "Lighting:SetAttribute(Atmosphere.ExposureAttribute, p.ExposureCompensation)", 1, true)
				~= nil,
			"server publishes the preset exposure"
		)
		local fx = fs.readFile(GAME .. "/shared/src/client/BrightnessFx.luau")
		check(string.find(fx, '"EX_BaseExposure"', 1, true) ~= nil, "client reads the base exposure")
		check(string.find(fx, "Device.onChange", 1, true) ~= nil, "follows the settings (live preview)")
		local panel = fs.readFile(GAME .. "/shared/src/client/SettingsPanel.luau")
		check(string.find(panel, "brightnessRow(3)", 1, true) ~= nil, "Settings panel has the brightness row")
		check(string.find(panel, "settings.brightness_value", 1, true) ~= nil, "row shows the signed value")
		local places = { "places/hub/src/client/Main.client.luau" }
		for _, m in { "slasher_town", "forest_cabin", "dust_creek" } do
			table.insert(places, "places/maps/" .. m .. "/src/client/Main.client.luau")
		end
		for _, path in places do
			local src = fs.readFile(GAME .. "/" .. path)
			local at = string.find(src, 'WaitForChild("BrightnessFx")', 1, true)
			check(at ~= nil and string.find(src, "pcall", 1, true) ~= nil, path .. ": BrightnessFx started, guarded")
		end
	end)
end
