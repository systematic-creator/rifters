--!strict
-- Starts the raid minimap and full map (OT-298, D172). This LocalScript lives in
-- shared/src/client, which every place mounts as StarterPlayerScripts.FrameworkClient, the
-- hub included, so it starts the map only once the raid HUD's ScreenGui ("RaidHud", made only
-- by RaidHud.start in a raid place's client Main) appears: the hub never makes one, so the
-- hub never starts the map. Guarded so a failure can never take the raid HUD down.
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local booted = false
local function boot(gui: Instance)
	if booted or gui.Name ~= "RaidHud" or not gui:IsA("ScreenGui") then
		return
	end
	booted = true
	local ok, err = pcall(function()
		require(script.Parent:WaitForChild("MapClient")).start(gui)
	end)
	if not ok then
		warn(`[EX] minimap failed: {err}`)
	end
end

playerGui.ChildAdded:Connect(boot)
local existing = playerGui:FindFirstChild("RaidHud")
if existing then
	boot(existing)
end
