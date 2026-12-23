--!strict
-- Hub place client entry point.
local LoadingScreen = require(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("LoadingScreen"))
LoadingScreen.start("hub")

local HubHud = require(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("HubHud"))

HubHud.start()
-- Cosmetic extras: a failure here must never take the HUD down with it.
local function extra(name: string, fn: () -> ())
	local ok, err = (pcall :: any)(fn)
	if not ok then
		warn(`[Hub] client {name} failed: {err}`)
	end
end

extra("WorldFx", function()
	require(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("WorldFx")).start()
end)

extra("BrightnessFx", function()
	require(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("BrightnessFx")).start()
end)

extra("HubSkyFx", function()
	require(script.Parent:WaitForChild("HubSkyFx")).start()
end)

-- Game Bible rev 12 (owner t103u): the celestial bodies that light the hub (local parts only).
extra("HubCelestialFx", function()
	require(script.Parent:WaitForChild("HubCelestialFx")).start()
end)

extra("HubVisuals", function()
	require(script.Parent:WaitForChild("HubVisuals")).start()
end)

extra("HubEvolvedFx", function()
	require(script.Parent:WaitForChild("HubEvolvedFx")).start()
end)

extra("HubTornFx", function()
	require(script.Parent:WaitForChild("HubTornFx")).start()
end)

-- OT-187 (D179): the Rift Anchors and recessed dioramas on Homestead Isle (client parts only).
extra("PlotRenderer", function()
	require(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("PlotRenderer")).start()
end)

-- OT-289: the Hub Blacksmith panel (mounts once the station's remotes exist).
extra("BlacksmithPanel", function()
	require(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("BlacksmithPanel")).start()
end)

extra("PersonalRealmClient", function()
	require(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("PersonalRealmClient")).start()
end)
