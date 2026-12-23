--!strict
-- Map place client entry point. Same for every map.
local LoadingScreen = require(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("LoadingScreen"))
LoadingScreen.start("sundered_realm")

local RaidHud = require(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("RaidHud"))

RaidHud.start()

-- Hit sparks and damage feedback (cosmetic: never stops the HUD).
local hitFxOk, hitFxErr = pcall(function()
	require(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("HitFx")).start()
end)
if not hitFxOk then
	warn(`[EX] hit effects failed: {hitFxErr}`)
end

-- Search feedback (optional; the HUD and HitFx are already running).
local containerFxOk, containerFxErr = pcall(function()
	require(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("ContainerFx")).start()
end)
if not containerFxOk then
	warn(`[EX] container search effects failed: {containerFxErr}`)
end

-- Post effects for the map's visual preset (cosmetic: never stops the HUD).
local fxOk, fxErr = pcall(function()
	require(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("WorldFx")).start()
end)
if not fxOk then
	warn(`[EX] world effects failed: {fxErr}`)
end

-- Brightness setting: a client-only exposure offset (optional; the HUD already started).
local brightnessOk, brightnessErr = pcall(function()
	require(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("BrightnessFx")).start()
end)
if not brightnessOk then
	warn(`[EX] brightness setting failed: {brightnessErr}`)
end

-- Optional local atmosphere does not hold up the HUD or the post effects.
local ambientOk, ambientErr = pcall(function()
	require(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("AmbientFxClient")).start(
		"sundered_realm"
	)
end)
if not ambientOk then
	warn(`[EX] raid ambient effects failed: {ambientErr}`)
end

-- Nearby loot rarity cues (optional; the HUD already started).
local lootFxOk, lootFxErr = pcall(function()
	require(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("LootFx")).start()
end)
if not lootFxOk then
	warn(`[EX] loot effects failed: {lootFxErr}`)
end

-- Secondary local presence cues; the original killer tells remain independent.
local killerFxOk, killerFxErr = pcall(function()
	require(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("KillerFx")).start()
end)
if not killerFxOk then
	warn(`[EX] killer presence effects failed: {killerFxErr}`)
end

-- Class combat kit buttons (OT-286): dodge and skills (optional; the HUD already started).
local classKitOk, classKitErr = pcall(function()
	require(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("ClassKitClient")).start()
end)
if not classKitOk then
	warn(`[EX] class kit failed: {classKitErr}`)
end

-- Stealth buttons (OT-293): crouch and vanish (optional).
local stealthOk, stealthErr = pcall(function()
	require(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("StealthClient")).start()
end)
if not stealthOk then
	warn(`[EX] stealth buttons failed: {stealthErr}`)
end
