--!strict
-- OT-045: local effects for the evolved hub (docs/hub-world.md section 9). The server owns
-- all geometry (HubEvolved); this adds the sky, the aurora, the Tree's motes, crystal
-- glints, faster void dust and drifting far chunks, and flashes the pillars on each ritual
-- surge. Never touches controls or the HUD, and never destroys a server instance.
-- Quality gate (as HubSkyFx and HubVisuals, OT-036/OT-039): Automatic (value 0) counts as
-- capable; grading-class effects need level 3+, moving particles level 4+.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Settings = UserSettings():GetService("UserGameSettings")

local Spec = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HubEvolvedSpec"))

local HubEvolvedFx = {}
local started = false

local BLOOM_BOOST = 0.15 -- added to whatever HubSkyFx's bloom is (relative, not absolute)
local MOON_SCALE = 1.5
local AIR_VIOLET = Color3.fromRGB(150, 110, 215)
local DUST_SPEED = 1.6
local SHIFT_SECONDS = 4

local function level(): (boolean, number)
	local quality = Settings.SavedQualityLevel
	return quality == Enum.SavedQualitySetting.Automatic, quality.Value
end

function HubEvolvedFx.allowsGrade(): boolean
	local auto, value = level()
	return auto or value > 2
end

function HubEvolvedFx.allowsMotion(): boolean
	local auto, value = level()
	return auto or value > 3
end

local function emitter(name: string, color: ColorSequence, rate: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	-- the default sprite: no uploaded assets
	e.Name = name
	e.Color = color
	e.LightEmission = 0.8
	e.Rate = rate -- the hub budget allows at most 15 per emitter
	e.Lifetime = NumberRange.new(2, 4)
	e.Size = NumberSequence.new(0.2)
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.4),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Enabled = false
	return e
end

function HubEvolvedFx.start()
	local player = Players.LocalPlayer
	if started or not player then
		return
	end
	started = true
	local root = workspace:WaitForChild("HubWorld", 60)
	if not root then
		return
	end
	local applied = false
	local folder: Folder?
	local tweens: { Tween } = {}
	local emitters: { ParticleEmitter } = {}
	local aurora: { BasePart } = {}

	local function tween(target: Instance, seconds: number, goal: { [string]: any }, loop: boolean?): Tween
		local info = if loop
			then TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			else TweenInfo.new(seconds, Enum.EasingStyle.Sine)
		local t = TweenService:Create(target, info, goal)
		t:Play()
		if loop then
			table.insert(tweens, t)
		end
		return t
	end

	local function qualityChanged()
		local grade, motion = HubEvolvedFx.allowsGrade(), HubEvolvedFx.allowsMotion()
		for _, part in aurora do
			part.LocalTransparencyModifier = if grade then 0 else 1
		end
		for _, e in emitters do
			e.Enabled = motion
		end
		for _, t in tweens do
			if motion then
				t:Play()
			else
				t:Pause()
			end
		end
	end

	-- Sky, bloom and atmosphere: relative to what HubSky/WorldFx set, shifted once.
	local function shiftSky(seconds: number)
		local sky = Lighting:FindFirstChildOfClass("Sky")
		if sky then
			sky.StarCount = math.max(sky.StarCount, 5000)
			sky.MoonAngularSize *= MOON_SCALE
		end
		-- WorldFx owns the hub bloom now (VisualPresets.hub_void); the old name is kept as a fallback.
		local bloom = Lighting:FindFirstChild("EX_Local_bloom") or Lighting:FindFirstChild("HubVoidBloom")
		if bloom and bloom:IsA("BloomEffect") then
			tween(bloom, seconds, { Intensity = bloom.Intensity + BLOOM_BOOST })
		end
		local air = Lighting:FindFirstChildOfClass("Atmosphere")
		if air then
			tween(air, seconds, { Color = air.Color:Lerp(AIR_VIOLET, 0.6) })
		end
	end

	local function build(fx: Folder)
		for _, d in Spec.groups.aurora do
			local p = Instance.new("Part")
			p.Name = d.name
			p.Size = Vector3.new(d.size[1], d.size[2], d.size[3])
			p.CFrame = CFrame.new(d.pos[1], d.pos[2], d.pos[3]) * CFrame.Angles(0, math.rad(d.ry or 0), 0)
			p.Color = Color3.fromRGB(d.color[1], d.color[2], d.color[3])
			p.Material = Enum.Material.Neon
			p.Transparency = d.transparency or 0.85
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Parent = fx
			table.insert(aurora, p)
			-- slow sine sway
			tween(p, 9 + #aurora * 2, { CFrame = p.CFrame * CFrame.Angles(0, math.rad(6), math.rad(2)) }, true)
		end
		-- Crystal glints: one box emitter over the island ring.
		local glints = Instance.new("Part")
		glints.Name = "CrystalGlints"
		glints.Size = Vector3.new(340, 6, 340)
		glints.CFrame = CFrame.new(Spec.Centre.x, 4, Spec.Centre.z)
		glints.Transparency = 1
		glints.Anchored, glints.CanCollide, glints.CanQuery, glints.CanTouch = true, false, false, false
		glints.Parent = fx
		local glint = emitter("Glints", ColorSequence.new(Color3.fromRGB(200, 245, 255)), 8)
		glint.Shape = Enum.ParticleEmitterShape.Box
		glint.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		glint.Speed = NumberRange.new(0)
		glint.Lifetime = NumberRange.new(0.6, 1.2)
		glint.Parent = glints
		table.insert(emitters, glint)
		-- The Tree's rising motes, on its top trunk part (server part, local child only).
		local evolved = root:WaitForChild("Evolved", 15)
		local tree = evolved and evolved:WaitForChild("TreeOfLight", 10)
		local top = tree and tree:WaitForChild("Trunk6", 10)
		if top then
			local motes = emitter(
				"RisingMotes",
				ColorSequence.new(Color3.fromRGB(160, 245, 255), Color3.fromRGB(220, 160, 255)),
				6
			)
			motes.Speed = NumberRange.new(1, 3)
			motes.SpreadAngle = Vector2.new(25, 25)
			motes.EmissionDirection = Enum.NormalId.Top
			motes.Parent = top
			table.insert(emitters, motes)
		end
		-- Faster void dust (HubSkyFx's emitter) and a slow drift on the far chunks.
		local localFx = workspace:FindFirstChild("LocalHubSkyFx")
		local dust = localFx and localFx:FindFirstChild("VoidDust", true)
		if dust and dust:IsA("ParticleEmitter") then
			dust.Speed = NumberRange.new(dust.Speed.Min * DUST_SPEED, dust.Speed.Max * DUST_SPEED)
		end
		local terrain = workspace:FindFirstChild("HubTerrain")
		local far = terrain and terrain:FindFirstChild("FarChunks")
		if far then
			for i, chunk in far:GetChildren() do
				for _, part in chunk:GetChildren() do
					if part:IsA("BasePart") then
						tween(part, 14 + i, { CFrame = part.CFrame + Vector3.new(0, 4, 0) }, true)
					end
				end
			end
		end
	end

	local function apply(animated: boolean)
		if applied then
			return
		end
		applied = true
		local fx = Instance.new("Folder")
		fx.Name = "LocalHubEvolvedFx"
		fx.Parent = workspace
		folder = fx
		shiftSky(if animated then SHIFT_SECONDS else 0.01)
		build(fx)
		qualityChanged()
	end

	-- Each ritual surge flashes the Beacon's pillars (a local Highlight, no parts).
	local flash = Instance.new("Highlight")
	flash.Name = "RitualSurgeFlash"
	flash.FillColor = Color3.fromRGB(220, 240, 255)
	flash.OutlineTransparency = 1
	flash.FillTransparency = 1
	flash.DepthMode = Enum.HighlightDepthMode.Occluded
	local function surge()
		local beacon = root:FindFirstChild("Beacon")
		if not beacon then
			return
		end
		flash.Adornee = beacon
		flash.Parent = beacon
		flash.FillTransparency = 0.25
		tween(flash, 0.9, { FillTransparency = 1 })
	end

	local qualityConn = Settings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(qualityChanged)
	local surgeConn = root:GetAttributeChangedSignal("RitualSurge"):Connect(surge)
	local evolvedConn: RBXScriptConnection?
	if root:GetAttribute("Evolved") == true then
		-- a late joiner: the final state at once
		task.spawn(apply, false)
	else
		evolvedConn = root:GetAttributeChangedSignal("Evolved"):Connect(function()
			if root:GetAttribute("Evolved") == true then
				task.spawn(apply, true)
			end
		end)
	end

	player.AncestryChanged:Connect(function(_, parent)
		if parent ~= nil then
			return
		end
		qualityConn:Disconnect()
		surgeConn:Disconnect()
		if evolvedConn then
			evolvedConn:Disconnect()
		end
		for _, t in tweens do
			t:Cancel()
		end
		if folder then
			folder:Destroy()
		end
		flash:Destroy()
	end)
end

return HubEvolvedFx
