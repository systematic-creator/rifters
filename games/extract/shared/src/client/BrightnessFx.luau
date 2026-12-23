--!strict
-- Brightness setting (owner t99u): a client-only exposure offset on top of the place's
-- lighting preset. Lighting is replicated, so the server publishes the preset's own
-- exposure in the Lighting attribute EX_BaseExposure (server/Atmosphere.luau) and this
-- module sets Lighting.ExposureCompensation = base + offset on this client only. The offset
-- comes from the saved settings (Settings.Limits.brightness, -0.3 to +0.6 stops), previews
-- live while the Settings panel is open, and follows the preset if the server changes it.
-- Started by every place's client Main inside a pcall, so a failure never takes a HUD down.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Settings = require(Shared:WaitForChild("Settings"))

local Device = require(script.Parent.Device)

local BASE_ATTRIBUTE = "EX_BaseExposure"

local BrightnessFx = {}
local started = false
-- The preset exposure before the first offset was applied (fallback when the server has
-- not published the attribute, e.g. a client that joins before the preset is applied).
local fallbackBase: number? = nil

function BrightnessFx.offset(): number
	return Settings.sanitize(Device.settings).brightness
end

local function base(): number
	local published = Lighting:GetAttribute(BASE_ATTRIBUTE)
	if type(published) == "number" and published == published then
		return published
	end
	if fallbackBase == nil then
		fallbackBase = Lighting.ExposureCompensation
	end
	return fallbackBase :: number
end

function BrightnessFx.apply()
	local want = base() + BrightnessFx.offset()
	if math.abs(Lighting.ExposureCompensation - want) > 1e-4 then
		Lighting.ExposureCompensation = want
	end
end

function BrightnessFx.start()
	if started then
		return
	end
	started = true
	Device.onChange(BrightnessFx.apply)
	Lighting:GetAttributeChangedSignal(BASE_ATTRIBUTE):Connect(BrightnessFx.apply)
	-- The server's exposure replicates to clients; put the offset back if it lands.
	Lighting:GetPropertyChangedSignal("ExposureCompensation"):Connect(BrightnessFx.apply)
	BrightnessFx.apply()
end

return BrightnessFx
