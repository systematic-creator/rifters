--!strict
-- Client-only post effects for the place's visual preset (Shared.VisualPresets.post).
-- The server names the preset in the Lighting attribute EX_VisualPreset (Atmosphere.luau);
-- this builds one local effect per kind and switches each on or off by graphics tier
-- (Shared.VisualQuality): nothing on minimal, colour grade on low, bloom and sun rays on
-- medium (phones on Automatic), depth of field only on high. Started by every place's client
-- Main inside a pcall, so a failure never takes a HUD down.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local UserSettingsService = UserSettings():GetService("UserGameSettings")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local VisualPresets = require(Shared:WaitForChild("VisualPresets"))
local VisualQuality = require(Shared:WaitForChild("VisualQuality"))

local ATTRIBUTE = "EX_VisualPreset"
local CLASS: { [string]: string } = {
	colorCorrection = "ColorCorrectionEffect",
	bloom = "BloomEffect",
	sunRays = "SunRaysEffect",
	depthOfField = "DepthOfFieldEffect",
}

local WorldFx = {}
local started = false
local effects: { [string]: Instance } = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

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

local function refreshTier()
	local tier = currentTier()
	for kind, inst in effects do
		(inst :: any).Enabled = VisualQuality.enabled(kind, tier)
	end
end

local function build(presetName: any)
	for _, inst in effects do
		inst:Destroy()
	end
	table.clear(effects)
	local preset = if type(presetName) == "string" then VisualPresets[presetName] else nil
	if not preset or not preset.post then
		return
	end
	for _, kind in VisualQuality.postKinds do
		local props = preset.post[kind]
		if props then
			local inst = Instance.new(CLASS[kind])
			inst.Name = "EX_Local_" .. kind
			for key, value in props do
				(inst :: any)[key] = if type(value) == "table" then rgb(value) else value
			end
			(inst :: any).Enabled = false
			inst.Parent = Lighting
			effects[kind] = inst
		end
	end
	refreshTier()
end

function WorldFx.start()
	if started then
		return
	end
	started = true
	Lighting:GetAttributeChangedSignal(ATTRIBUTE):Connect(function()
		build(Lighting:GetAttribute(ATTRIBUTE))
	end)
	UserSettingsService:GetPropertyChangedSignal("SavedQualityLevel"):Connect(refreshTier)
	build(Lighting:GetAttribute(ATTRIBUTE))
end

return WorldFx
