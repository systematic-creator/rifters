--!strict
-- Distant scenery stays still; nearby pieces get a shallow visual bob.
-- Every part of a debris assembly uses the same phase, so arches stay whole.
local CollectionService = game:GetService("CollectionService")
local Settings = UserSettings():GetService("UserGameSettings")

local Fx = {}
local started = false
local TAG = "EX_Orbit"
local DISTANCE = 330

local function evolvedOffset(part: BasePart): Vector3
	local zone = part.Parent and part.Parent.Parent
	local themed = zone and zone.Parent
	local torn = themed and themed.Parent
	local model = torn and torn.Parent
	local shift = model and model:GetAttribute("EvolvedOffset")
	return if typeof(shift) == "Vector3" then shift else Vector3.zero
end

function Fx.start()
	if started then
		return
	end
	started = true
	local animated: { [BasePart]: boolean } = {}
	task.spawn(function()
		while task.wait(0.1) do
			local camera = workspace.CurrentCamera
			local quality = Settings.SavedQualityLevel
			local motion = quality == Enum.SavedQualitySetting.Automatic or quality.Value >= 4
			local t = os.clock()
			for _, inst in CollectionService:GetTagged(TAG) do
				if not inst:IsA("BasePart") or not inst:IsDescendantOf(workspace) then
					continue
				end
				local base, phase = inst:GetAttribute("EX_TornBase"), inst:GetAttribute("EX_TornPhase")
				if typeof(base) ~= "CFrame" or type(phase) ~= "number" then
					continue
				end
				local standing = base + evolvedOffset(inst)
				if motion and camera and (camera.CFrame.Position - standing.Position).Magnitude <= DISTANCE then
					local a = t * 0.65 + phase
					inst.CFrame = standing + Vector3.new(0.36 * math.sin(a), 0.55 * math.cos(a), 0.36 * math.cos(a))
					animated[inst] = true
				elseif animated[inst] then
					inst.CFrame = standing
					animated[inst] = nil
				end
			end
		end
	end)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(inst)
		if inst:IsA("BasePart") then
			animated[inst] = nil
		end
	end)
end

return Fx
