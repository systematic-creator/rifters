--!strict
-- Starts the Delve / Ready-Up Panel on the hub client (OT-237, H7, D178), like MinimapBoot, so
-- Main.client stays untouched. It waits for two things: the hub HUD ("HubHud", which starts
-- Device and Nav) and the portal's remotes (ReplicatedStorage.PartyQueue, made only when
-- Config.Hub.LayoutV2 is on). With the old layout the folder never appears and nothing
-- starts. Guarded.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local booted = false

local function tryBoot()
	if booted then
		return
	end
	if not ReplicatedStorage:FindFirstChild("PartyQueue") or not playerGui:FindFirstChild("HubHud") then
		return
	end
	booted = true
	local ok, err = pcall(function()
		local gui = Instance.new("ScreenGui")
		gui.Name = "ReadyUp"
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 5
		gui.Parent = playerGui
		require(script.Parent:WaitForChild("ReadyUpPanel")).mount(gui)
	end)
	if not ok then
		warn(`[EX] ready-up panel failed: {err}`)
	end
end

ReplicatedStorage.ChildAdded:Connect(tryBoot)
playerGui.ChildAdded:Connect(tryBoot)
tryBoot()
