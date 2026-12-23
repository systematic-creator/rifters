--!strict
-- A single, local camera follow for all layers; nothing replicates to other players.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Settings = UserSettings():GetService("UserGameSettings")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AmbientFx = require(Shared:WaitForChild("AmbientFx"))
local VisualQuality = require(Shared:WaitForChild("VisualQuality"))

local BINDING = "ExtractRaidAmbientFx"
local AmbientFxClient = {}
local started = false

type Effect = { anchor: Part, emitter: ParticleEmitter, spec: AmbientFx.Layer }

local function sequence(curve: { { number } }): NumberSequence
	local keys = {}
	for _, pair in curve do
		table.insert(keys, NumberSequenceKeypoint.new(pair[1], pair[2]))
	end
	return NumberSequence.new(keys)
end

local function vector(a: { number }): Vector3
	return Vector3.new(a[1], a[2], a[3])
end

local function buildLayer(spec: AmbientFx.Layer): Effect
	local anchor = Instance.new("Part")
	anchor.Name = spec.name
	anchor.Size = vector(spec.box)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.CastShadow = false
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Particles"
	emitter.Enabled = false
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.EmissionDirection = Enum.NormalId.Right
	emitter.LockedToPart = false
	-- Leave the sprite at its Roblox default.
	emitter.Lifetime = NumberRange.new(spec.lifetime[1], spec.lifetime[2])
	emitter.Speed = NumberRange.new(spec.speed[1], spec.speed[2])
	emitter.SpreadAngle = Vector2.new(spec.spread, spec.spread)
	emitter.Acceleration = vector(spec.acceleration)
	emitter.Drag = spec.drag
	emitter.Color = ColorSequence.new(Color3.fromRGB(spec.color[1], spec.color[2], spec.color[3]))
	emitter.Rotation = NumberRange.new(-180, 180)
	emitter.RotSpeed = NumberRange.new(-spec.rotationSpeed, spec.rotationSpeed)
	emitter.LightEmission = spec.lightEmission
	emitter.Size = sequence(spec.size)
	emitter.Transparency = sequence(spec.alpha)
	emitter.Parent = anchor
	return { anchor = anchor, emitter = emitter, spec = spec }
end

function AmbientFxClient.start(mapId: string)
	local specs = AmbientFx[mapId]
	local player = Players.LocalPlayer
	if started or not player or not specs or #specs == 0 then
		return
	end
	started = true
	local folder: Folder?
	local effects: { Effect } = {}
	local connections: { RBXScriptConnection } = {}

	local function followCamera()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local ahead = camera.CFrame.Position + camera.CFrame.LookVector * 15
		for _, effect in effects do
			-- Use focus height for the ground layers, so pitching up does not lift the mist.
			local at = Vector3.new(ahead.X, camera.Focus.Position.Y + effect.spec.focusOffset, ahead.Z)
			if effect.anchor.Position ~= at then
				effect.anchor.Position = at
			end
			if not effect.emitter.Enabled then
				effect.emitter.Enabled = true
			end
		end
	end

	local function clear()
		if folder then
			RunService:UnbindFromRenderStep(BINDING)
			folder:Destroy()
			folder = nil
			table.clear(effects)
		end
	end

	local function refresh()
		local ok, saved = pcall(function()
			return Settings.SavedQualityLevel.Value
		end)
		local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		local tier = VisualQuality.tier(if ok and type(saved) == "number" then saved else 0, phone)
		if tier == "minimal" then
			clear()
			return
		end
		local scale = if tier == "low" then 0.5 else 1
		if not folder then
			local instance = Instance.new("Folder")
			instance.Name = "EX_LocalRaidAmbient"
			for _, spec in specs do
				local effect = buildLayer(spec)
				effect.anchor.Parent = instance
				table.insert(effects, effect)
			end
			for _, effect in effects do
				effect.emitter.Rate = effect.spec.rate * scale
			end
			folder = instance
			followCamera()
			instance.Parent = workspace
			RunService:BindToRenderStep(BINDING, Enum.RenderPriority.Camera.Value + 1, followCamera)
		else
			for _, effect in effects do
				effect.emitter.Rate = effect.spec.rate * scale
			end
		end
	end

	local function stop()
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		clear()
		started = false
	end

	table.insert(connections, Settings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(refresh))
	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(leaving)
			if leaving == player then
				stop()
			end
		end)
	)
	table.insert(connections, script.Destroying:Connect(stop))
	refresh()
end

return AmbientFxClient
