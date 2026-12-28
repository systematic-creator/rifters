--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Sounds = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Sounds"))

local PlayerSteps = {}

function PlayerSteps.start()
	local def = Sounds.footsteps_soft
	if not def or not def.id then
		return
	end
	local step = Instance.new("Sound")
	step.SoundId = "rbxassetid://" .. tostring(def.id)
	step.Volume = math.min(def.volume, 0.12)
	step.Parent = SoundService

	-- The HUD survives respawns. Resolve the current character only at step time.
	local nextStep = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now < nextStep then
			return
		end
		nextStep = now + 0.1
		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if
			not humanoid
			or humanoid:GetState() ~= Enum.HumanoidStateType.Running
			or humanoid.FloorMaterial == Enum.Material.Air
			or humanoid.MoveDirection.Magnitude < 0.1
		then
			return
		end
		local root = humanoid.RootPart
		if root and root.AssemblyLinearVelocity:Dot(humanoid.MoveDirection) > 1 then
			nextStep = now + 0.4
			step:Play()
			task.delay(0.22, function()
				step:Stop()
			end)
		end
	end)
end

return PlayerSteps
