--!strict
-- Optional local effects. Only the dust anchor needs a render-frame update.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Settings = UserSettings():GetService("UserGameSettings")

local HubSkyFx = {}
local started = false
local rng = Random.new()
local BINDING = "ExtractHubVoidDust"

local function anchor(name: string): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.new(0.25, 0.25, 0.25)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	return p
end

function HubSkyFx.start()
	local player = Players.LocalPlayer
	if started or not player then
		return
	end
	started = true
	local alive = true
	local dustBound = false
	local useSkyMotion = false
	local currentTween: Tween?
	local folder = Instance.new("Folder")
	folder.Name = "LocalHubSkyFx"
	folder.Parent = workspace
	-- The hub's colour grade and bloom moved to Shared.VisualPresets.hub_void (FrameworkClient.WorldFx).

	local dust = anchor("VoidDustAnchor")
	dust.Size = Vector3.new(36, 14, 36)
	dust.Parent = folder
	local mote = Instance.new("ParticleEmitter")
	-- Keep the Roblox default particle sprite; no uploaded assets.
	mote.Name = "VoidDust"
	mote.Shape = Enum.ParticleEmitterShape.Box
	mote.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	mote.LockedToPart = false
	mote.Rate = 5
	mote.Lifetime = NumberRange.new(4) -- 5 per second x 4 seconds = about 20
	mote.Speed = NumberRange.new(0.3, 0.7)
	mote.SpreadAngle = Vector2.new(35, 35)
	mote.Color = ColorSequence.new(Color3.fromRGB(170, 177, 236))
	mote.Size = NumberSequence.new(0.18)
	mote.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.52),
		NumberSequenceKeypoint.new(0.82, 0.60),
		NumberSequenceKeypoint.new(1, 1),
	})
	mote.Enabled = false
	mote.Parent = dust

	local star = anchor("ShootingStar")
	star.Size = Vector3.new(1, 1, 1)
	star.Shape = Enum.PartType.Ball
	star.Color = Color3.fromRGB(206, 226, 255)
	star.Material = Enum.Material.Neon
	star.Parent = folder
	local a = Instance.new("Attachment")
	a.Position = Vector3.new(0, 0.45, 0)
	a.Parent = star
	local b = Instance.new("Attachment")
	b.Position = Vector3.new(0, -0.45, 0)
	b.Parent = star
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a, b
	trail.Lifetime = 0.4
	trail.LightEmission = 1
	trail.Enabled = false
	trail.Transparency = NumberSequence.new(0.12, 1)
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Parent = star

	local function followCamera()
		local camera = workspace.CurrentCamera
		if camera then
			dust.Position = camera.CFrame.Position + camera.CFrame.LookVector * 16
		end
	end

	local function qualityChanged()
		local quality = Settings.SavedQualityLevel
		local auto = quality == Enum.SavedQualitySetting.Automatic
		local useDust = auto or quality.Value > 3
		useSkyMotion = useDust
		if not useSkyMotion then
			star.Transparency = 1
			trail.Enabled = false
			trail:Clear()
			if currentTween then
				currentTween:Cancel()
			end
		end
		if useDust and not dustBound then
			followCamera()
			dustBound = true
			RunService:BindToRenderStep(BINDING, Enum.RenderPriority.Camera.Value + 1, followCamera)
		elseif not useDust and dustBound then
			dustBound = false
			RunService:UnbindFromRenderStep(BINDING)
			mote:Clear()
		end
		mote.Enabled = useDust
	end
	qualityChanged()
	local qualityConn = Settings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(qualityChanged)
	local leaveConn: RBXScriptConnection?
	local ancestryConn: RBXScriptConnection?
	local timer: thread?

	local function later(delaySeconds: number, nextStep: () -> ())
		timer = task.delay(delaySeconds, function()
			timer = nil
			if alive then
				nextStep()
			end
		end)
	end

	local scheduleStar: (number) -> ()
	scheduleStar = function(travelSeconds: number)
		later(rng:NextNumber(15, 25) - travelSeconds, function()
			if not useSkyMotion then
				scheduleStar(0)
				return
			end
			local dir = if rng:NextNumber() < 0.5 then -1 else 1
			local z = rng:NextNumber(-400, 400)
			local origin = Vector3.new(540 * dir, rng:NextNumber(245, 380), z)
			local destination = Vector3.new(-540 * dir, origin.Y - 90, z + 125)
			trail.Enabled = false
			star.Position = origin
			trail:Clear()
			star.Transparency = 0
			trail.Enabled = true
			local tween =
				TweenService:Create(star, TweenInfo.new(1.9, Enum.EasingStyle.Linear), { Position = destination })
			currentTween = tween
			tween:Play()
			later(1.9, function()
				star.Transparency = 1
				trail.Enabled = false
				tween:Destroy()
				currentTween = nil
				-- Include travel time in the 15–25 second start-to-start interval.
				scheduleStar(1.9)
			end)
		end)
	end

	local function cleanup()
		if not alive then
			return
		end
		alive = false
		started = false
		qualityConn:Disconnect()
		if leaveConn then
			leaveConn:Disconnect()
		end
		if ancestryConn then
			ancestryConn:Disconnect()
		end
		if dustBound then
			RunService:UnbindFromRenderStep(BINDING)
		end
		if timer then
			task.cancel(timer)
		end
		if currentTween then
			currentTween:Cancel()
			currentTween:Destroy()
		end
		folder:Destroy()
	end

	leaveConn = Players.PlayerRemoving:Connect(function(leaving)
		if leaving == player then
			cleanup()
		end
	end)
	ancestryConn = player.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			cleanup()
		end
	end)
	scheduleStar(0)
end

return HubSkyFx
