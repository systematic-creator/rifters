--!strict
-- Per-place visual layer on top of Shared.LightingPresets (same names). Pure data; see
-- docs/visual-direction.md. Colors are { r, g, b } in 0-255. Every section is optional:
--   lighting   extra Lighting properties the server sets after the base preset
--   atmosphere an Atmosphere under Lighting (it replaces the Fog* properties while present)
--   clouds     procedural Clouds under workspace.Terrain (no asset)
--   post       client-only post effects, switched by graphics tier (Shared.VisualQuality):
--              colorCorrection (low and up), bloom and sunRays (medium and up),
--              depthOfField (high only, never on a phone left on Automatic)
-- The hub's atmosphere stays in places/hub/src/server/HubSky.luau, so hub_void has no
-- atmosphere section. Sky faces are the owner-approved Open Cloud Image ids recorded in
-- art/asset-record.json and art/skies/upload-manifest.json (OT-109). Atmosphere.applyVisual
-- creates or reuses a Sky under Lighting. Night maps and Dust Creek hide Roblox stars
-- (the faces already paint them); the hub keeps StarCount = 5000.
-- Genre is readable metadata, not a raw Roblox property/section. The preset
-- validator and applicator can keep enumerating only the actual settings.
return {
	night_fog = setmetatable({
		lighting = {
			EnvironmentDiffuseScale = 0.55,
			EnvironmentSpecularScale = 0.55,
			ShadowSoftness = 0.35,
			ColorShift_Top = { 46, 52, 84 },
			ColorShift_Bottom = { 0, 0, 0 },
		},
		atmosphere = {
			Density = 0.3,
			Offset = 0.05,
			Color = { 72, 80, 112 },
			Decay = { 30, 32, 50 },
			Glare = 0,
			Haze = 1.1,
		},
		post = {
			colorCorrection = { Brightness = 0.05, Contrast = 0.1, Saturation = -0.15, TintColor = { 218, 226, 255 } },
			bloom = { Intensity = 0.6, Size = 24, Threshold = 0.95 },
			depthOfField = { FarIntensity = 0.12, FocusDistance = 40, InFocusRadius = 70, NearIntensity = 0 },
		},
		sky = {
			SkyboxBk = "rbxassetid://129659171970173",
			SkyboxDn = "rbxassetid://79861802066208",
			SkyboxFt = "rbxassetid://127145608604931",
			SkyboxLf = "rbxassetid://132694875546458",
			SkyboxRt = "rbxassetid://127084606690245",
			SkyboxUp = "rbxassetid://90089577427098",
			StarCount = 0,
			CelestialBodiesShown = true,
			SunAngularSize = 21,
			SkyboxOrientation = { 0, 0, 0 },
		},
	}, { __index = table.freeze({ genre = "horror" }) }),
	dusk = setmetatable({
		lighting = {
			EnvironmentDiffuseScale = 0.5,
			EnvironmentSpecularScale = 0.6,
			ShadowSoftness = 0.25,
			ColorShift_Top = { 255, 170, 120 },
			ColorShift_Bottom = { 60, 40, 60 },
		},
		atmosphere = {
			Density = 0.26,
			Offset = 0.15,
			Color = { 206, 160, 122 },
			Decay = { 124, 72, 62 },
			Glare = 0.5,
			Haze = 1.3,
		},
		clouds = { Cover = 0.55, Density = 0.6, Color = { 255, 196, 168 } },
		post = {
			colorCorrection = { Brightness = 0.04, Contrast = 0.08, Saturation = 0.06, TintColor = { 255, 238, 220 } },
			bloom = { Intensity = 0.45, Size = 24, Threshold = 1.05 },
			sunRays = { Intensity = 0.08, Spread = 0.6 },
			depthOfField = { FarIntensity = 0.1, FocusDistance = 60, InFocusRadius = 90, NearIntensity = 0 },
		},
		sky = {
			SkyboxBk = "rbxassetid://120767502825507",
			SkyboxDn = "rbxassetid://121774701337787",
			SkyboxFt = "rbxassetid://103268294407973",
			SkyboxLf = "rbxassetid://112318844918854",
			SkyboxRt = "rbxassetid://95309933276709",
			SkyboxUp = "rbxassetid://133183080781573",
			StarCount = 0,
			CelestialBodiesShown = true,
			SunAngularSize = 21,
			-- Painted sun is on +X (rt). Roblox's sun at ClockTime 17.9 sits toward -X
			-- (afternoon GetSunDirection samples have a negative X). Yaw 180 lines them up.
			SkyboxOrientation = { 0, 180, 0 },
		},
	}, { __index = table.freeze({ genre = "western" }) }),
	overcast = setmetatable({
		lighting = {
			EnvironmentDiffuseScale = 0.6,
			EnvironmentSpecularScale = 0.5,
			ShadowSoftness = 0.6,
			ColorShift_Top = { 150, 155, 170 },
			ColorShift_Bottom = { 0, 0, 0 },
		},
		atmosphere = {
			Density = 0.3,
			Offset = 0.1,
			Color = { 182, 186, 194 },
			Decay = { 110, 114, 124 },
			Glare = 0,
			Haze = 1.2,
		},
		clouds = { Cover = 0.85, Density = 0.7, Color = { 190, 192, 200 } },
		post = {
			colorCorrection = { Brightness = 0, Contrast = 0.08, Saturation = -0.1, TintColor = { 236, 240, 248 } },
			bloom = { Intensity = 0.3, Size = 24, Threshold = 1.2 },
		},
	}, { __index = table.freeze({ genre = "postapoc" }) }),
	daylight = setmetatable({
		lighting = {
			EnvironmentDiffuseScale = 0.7,
			EnvironmentSpecularScale = 0.7,
			ShadowSoftness = 0.2,
			ColorShift_Top = { 255, 236, 200 },
			ColorShift_Bottom = { 0, 0, 0 },
		},
		atmosphere = {
			Density = 0.28,
			Offset = 0.2,
			Color = { 199, 214, 230 },
			Decay = { 106, 130, 160 },
			Glare = 0.3,
			Haze = 1,
		},
		clouds = { Cover = 0.5, Density = 0.55, Color = { 255, 255, 255 } },
		post = {
			colorCorrection = { Brightness = 0.02, Contrast = 0.08, Saturation = 0.18, TintColor = { 255, 250, 242 } },
			bloom = { Intensity = 0.35, Size = 24, Threshold = 1.2 },
			sunRays = { Intensity = 0.06, Spread = 0.5 },
		},
	}, { __index = table.freeze({ genre = "cartoon" }) }),
	-- Rev 12: key, rim and fill from the celestial bodies (Shared/HubCelestialSpec): the
	-- Crown's gold on surfaces facing it, the Shattered Moon's rift teal on the far side.
	hub_void = setmetatable({
		lighting = {
			EnvironmentDiffuseScale = 0.65,
			EnvironmentSpecularScale = 0.8,
			ShadowSoftness = 0.3,
			ColorShift_Top = { 255, 206, 150 },
			ColorShift_Bottom = { 58, 96, 122 },
		},
		post = {
			colorCorrection = { Brightness = 0.02, Contrast = 0.1, Saturation = 0.22, TintColor = { 238, 238, 255 } },
			bloom = { Intensity = 0.45, Size = 22, Threshold = 1 },
		},
		sky = {
			SkyboxBk = "rbxassetid://110596920246598",
			SkyboxDn = "rbxassetid://128140950787070",
			SkyboxFt = "rbxassetid://100617156068221",
			SkyboxLf = "rbxassetid://82756800869214",
			SkyboxRt = "rbxassetid://101331810699160",
			SkyboxUp = "rbxassetid://85723128413068",
			StarCount = 5000,
			CelestialBodiesShown = true,
			SunAngularSize = 0,
			SkyboxOrientation = { 0, 0, 0 },
		},
	}, { __index = table.freeze({ genre = "all" }) }),
}
