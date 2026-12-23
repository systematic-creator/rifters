--!strict
-- The hub's atmosphere and a placeholder Sky (stars and no sun disc). Face textures
-- come from Shared.VisualPresets.hub_void.sky, applied later by Atmosphere.applyVisual.
-- Roblox still draws the stars (StarCount = 5000) over the uploaded void.
local Lighting = game:GetService("Lighting")
local HubSky = {}

function HubSky.apply()
	local sky = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
	sky.Name = "HubVoidSky"
	sky.SkyboxBk = ""
	sky.SkyboxDn = ""
	sky.SkyboxFt = ""
	sky.SkyboxLf = ""
	sky.SkyboxRt = ""
	sky.SkyboxUp = ""
	sky.StarCount = 5000
	sky.CelestialBodiesShown = true
	sky.SunAngularSize = 0
	sky.Parent = Lighting

	local air = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	air.Name = "HubVoidAtmosphere"
	air.Density = 0.18
	air.Offset = 0
	air.Color = Color3.fromRGB(120, 110, 190)
	air.Decay = Color3.fromRGB(20, 30, 70)
	air.Glare = 0
	air.Haze = 0
	air.Parent = Lighting

	-- Do not write workspace.FallenPartsDestroyHeight: scripts lack the capability and it
	-- throws (live bug, Dec 4). HubSafety returns fallen players at HubLayout.VoidY (-140),
	-- far above the engine default of -500.
end

return HubSky
