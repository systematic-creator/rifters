--!strict
-- Starts the Rift Challenge visuals and HUD line (OT-299, D173). This LocalScript lives in
-- shared/src/client, which every place mounts as StarterPlayerScripts.FrameworkClient, the
-- hub included, so it starts only once the raid HUD's ScreenGui ("RaidHud", made only by
-- RaidHud.start in a raid place) appears: the hub never makes one. Guarded.
local Players = game:GetService("Players")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local booted = false
local function boot(gui: Instance)
	if booted or gui.Name ~= "RaidHud" or not gui:IsA("ScreenGui") then
		return
	end
	booted = true
	local ok, err = pcall(function()
		require(script.Parent:WaitForChild("RiftChallengeClient")).start()
	end)
	if not ok then
		warn(`[EX] rift challenge visuals failed: {err}`)
	end
end
playerGui.ChildAdded:Connect(boot)
local existing = playerGui:FindFirstChild("RaidHud")
if existing then
	boot(existing)
end
