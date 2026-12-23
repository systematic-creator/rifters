--!strict
-- Return living hub players to spawn with the same teleport grace as other server moves.
local Players = game:GetService("Players")
local Framework = game:GetService("ServerScriptService"):WaitForChild("Framework")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local HubLayout = require(Shared:WaitForChild("HubLayout"))
local AntiCheat = require(Framework:WaitForChild("AntiCheat"))
local Remotes = require(Framework:WaitForChild("Remotes"))
local Zones = require(Framework:WaitForChild("Zones"))

local HubSafety = {}
local running = false
local HORIZONTAL_LIMIT = 900
local STEP = 0.25

function HubSafety.inVoid(position: Vector3, voidY: number?): boolean
	return position.Y < (voidY or HubLayout.VoidY)
		or math.abs(position.X) > HORIZONTAL_LIMIT
		or math.abs(position.Z) > HORIZONTAL_LIMIT
end

function HubSafety.start()
	if running then
		return
	end
	running = true
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local root = Zones.rootOf(player)
				if not character or not root or not HubSafety.inVoid(root.Position) then
					continue
				end
				local humanoid = Zones.humanoidOf(player)
				if not humanoid or humanoid.Health <= 0 then
					continue
				end
				local spawn = workspace:FindFirstChild("SpawnLocation")
				local target = if spawn and spawn:IsA("SpawnLocation")
					then spawn.CFrame + Vector3.new(0, spawn.Size.Y * 0.5 + 4, 0)
					else CFrame.new(HubLayout.Spawn.x, HubLayout.Spawn.y + 4.5, HubLayout.Spawn.z)
				AntiCheat.allowTeleport(player)
				character:PivotTo(target)
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero
				Remotes.fire("Message", player, "The void gave you back.")
			end
			task.wait(STEP)
		end
	end)
end

return HubSafety
