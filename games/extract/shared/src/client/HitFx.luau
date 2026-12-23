--!strict
-- Client hit and damage feedback (OT-104, studio/docs/visual-direction.md section 6).
-- - A landed swing: the server fires HitConfirm { x, y, z, kind } to the swinging player
--   only. One reused ParticleEmitter on a local anchor bursts orange-white sparks there,
--   plus a short field-of-view kick. Off on the minimal tier, sparks only (no kick) on low.
--   At most one burst per 0.1 s.
-- - Damage taken: when the local Humanoid's health drops, a red edge vignette (four edge
--   Frames with UIGradients, never a full-screen flash) fades out over 0.3 s, and the camera
--   shakes for 0.15 s, scaled by the damage and capped (no shake on minimal).
-- Everything is local and uses tweens: no per-frame render binding, no asset ids (the default
-- particle sprite). Started by each map's client Main inside a pcall, after the HUD.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local UserSettingsService = UserSettings():GetService("UserGameSettings")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local VisualQuality = require(Shared:WaitForChild("VisualQuality"))

local HitFx = {}

local BURST_GAP = 0.1 -- seconds between two spark bursts at most
local BURST_COUNT = 10
local KICK_FOV = 2.5 -- degrees added for the kick
local KICK_SECONDS = 0.08
local VIGNETTE_SECONDS = 0.3
local VIGNETTE_PEAK = 0.35 -- edge transparency at the peak (0 = solid); the centre stays clear
local SHAKE_SECONDS = 0.15
local SHAKE_PER_DAMAGE = 0.02 -- studs of camera offset per point of damage
local SHAKE_MAX = 0.6 -- studs
local SHAKE_MIN = 0.05

local started = false
local lastBurst = -math.huge
local kicking = false
local emitter: ParticleEmitter? = nil
local anchor: Part? = nil
local edges: { Frame } = {}

-- Pure helpers (tests load this module with stubs).

-- Whether a burst may play at `now` (one per BURST_GAP).
function HitFx.burstAllowed(now: number, last: number): boolean
	return now - last >= BURST_GAP
end

-- Camera shake offset in studs for a health drop, capped.
function HitFx.shakeStuds(damage: number): number
	if not (damage > 0) or damage == math.huge then
		return if damage == math.huge then SHAKE_MAX else 0
	end
	return math.clamp(SHAKE_MIN + damage * SHAKE_PER_DAMAGE, SHAKE_MIN, SHAKE_MAX)
end

-- A HitConfirm payload from the server, or nil when it is malformed.
function HitFx.parse(data: any): (Vector3?, string?)
	if type(data) ~= "table" then
		return nil, nil
	end
	local x, y, z, kind = data.x, data.y, data.z, data.kind
	local function bad(n: any): boolean
		return type(n) ~= "number" or n ~= n or math.abs(n) > 1e6
	end
	if bad(x) or bad(y) or bad(z) then
		return nil, nil
	end
	if kind ~= "killer" and kind ~= "mob" then
		return nil, nil
	end
	return Vector3.new(x, y, z), kind
end

HitFx.Limits = {
	BurstGap = BURST_GAP,
	BurstCount = BURST_COUNT,
	KickSeconds = KICK_SECONDS,
	VignetteSeconds = VIGNETTE_SECONDS,
	ShakeSeconds = SHAKE_SECONDS,
	ShakeMax = SHAKE_MAX,
}

local function savedLevel(): number
	local ok, level = pcall(function()
		return UserSettingsService.SavedQualityLevel.Value
	end)
	return if ok and type(level) == "number" then level else 0
end

local function currentTier(): VisualQuality.Tier
	-- A phone is touch without a keyboard; touch laptops keep the desktop tiers.
	local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	return VisualQuality.tier(savedLevel(), phone)
end

local function buildSparks()
	local part = Instance.new("Part")
	part.Name = "EX_HitFxAnchor"
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.Transparency = 1
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "Sparks"
	sparks.Enabled = false -- only Emit() bursts
	sparks.Rate = 0
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 170, 70), Color3.fromRGB(255, 245, 225))
	sparks.LightEmission = 1
	sparks.Lifetime = NumberRange.new(0.2, 0.35)
	sparks.Speed = NumberRange.new(12, 20)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Drag = 6
	sparks.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.18),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparks.Parent = part
	part.Parent = workspace.CurrentCamera or workspace
	anchor, emitter = part, sparks
end

local function buildVignette(player: Player)
	local gui = Instance.new("ScreenGui")
	gui.Name = "EX_HitFxVignette"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Parent = player:WaitForChild("PlayerGui")
	-- four edge strips, each opaque at the screen edge and clear towards the centre
	type Strip = { size: UDim2, position: UDim2, rotation: number }
	local strips: { Strip } = {
		{ size = UDim2.fromScale(1, 0.22), position = UDim2.fromScale(0, 0), rotation = 90 }, -- top
		{ size = UDim2.fromScale(1, 0.22), position = UDim2.fromScale(0, 0.78), rotation = -90 }, -- bottom
		{ size = UDim2.fromScale(0.18, 1), position = UDim2.fromScale(0, 0), rotation = 0 }, -- left
		{ size = UDim2.fromScale(0.18, 1), position = UDim2.fromScale(0.82, 0), rotation = 180 }, -- right
	}
	for _, spec in strips do
		local f = Instance.new("Frame")
		f.Size, f.Position = spec.size, spec.position
		f.BackgroundColor3 = Color3.fromRGB(190, 20, 20)
		f.BackgroundTransparency = 1
		f.BorderSizePixel = 0
		f.Active = false
		local g = Instance.new("UIGradient")
		g.Rotation = spec.rotation
		g.Transparency = NumberSequence.new(0, 1)
		g.Parent = f
		f.Parent = gui
		table.insert(edges, f)
	end
end

local function kick()
	local camera = workspace.CurrentCamera
	if kicking or not camera then
		return
	end
	kicking = true
	local base = camera.FieldOfView
	camera.FieldOfView = base + KICK_FOV
	local tween = TweenService:Create(
		camera,
		TweenInfo.new(KICK_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ FieldOfView = base }
	)
	tween.Completed:Once(function()
		kicking = false
	end)
	tween:Play()
end

-- OT-284: floating damage / crit popups (cosmetic; a failure never stops HitFx).
local function showPopup(data: any)
	local ok, popups = pcall(function()
		return require(script.Parent.CombatPopups) :: any
	end)
	if ok and popups then
		pcall(function()
			popups.showHit(data)
		end)
	end
end

local function onHit(data: any)
	showPopup(data)
	local at = HitFx.parse(data)
	local tier = currentTier()
	if not at or tier == "minimal" or not emitter or not anchor then
		return
	end
	local now = os.clock()
	if not HitFx.burstAllowed(now, lastBurst) then
		return
	end
	lastBurst = now
	anchor.Position = at
	emitter:Emit(BURST_COUNT)
	if tier ~= "low" then
		kick()
	end
end

local function onDamage(humanoid: Humanoid, damage: number)
	for _, f in edges do
		f.BackgroundTransparency = VIGNETTE_PEAK
		TweenService:Create(f, TweenInfo.new(VIGNETTE_SECONDS), { BackgroundTransparency = 1 }):Play()
	end
	if currentTier() == "minimal" then
		return
	end
	local studs = HitFx.shakeStuds(damage)
	humanoid.CameraOffset = Vector3.new((math.random() * 2 - 1) * studs, (math.random() * 2 - 1) * studs, 0)
	TweenService:Create(
		humanoid,
		TweenInfo.new(SHAKE_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ CameraOffset = Vector3.zero }
	):Play()
end

local function watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") then
		return
	end
	local hum = humanoid :: Humanoid
	local last = hum.Health
	hum.HealthChanged:Connect(function(health: number)
		if health < last then
			onDamage(hum, last - health)
		end
		last = health
	end)
end

function HitFx.start()
	if started then
		return
	end
	started = true
	local player = Players.LocalPlayer
	-- CombatPopups starts here (inside the map client's pcall around HitFx.start()),
	-- so every map gets damage / XP popups with no map file change.
	local popupOk, popupErr = pcall(function()
		(require(script.Parent.CombatPopups) :: any).start()
	end)
	if not popupOk then
		warn(`[EX] combat popups failed: {popupErr}`)
	end
	buildSparks()
	buildVignette(player)
	Net.get("HitConfirm").OnClientEvent:Connect(onHit)
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end
end

return HitFx
