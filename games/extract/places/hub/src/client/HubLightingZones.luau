--!strict
-- H9. Only loaded by HubCelestialFx for Config.Hub.LayoutV2.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local HubDistricts = require(Shared:WaitForChild("HubDistricts"))
local base = require(Shared:WaitForChild("LightingPresets")).hub_void
local shifts = require(Shared:WaitForChild("VisualPresets")).hub_void.lighting

local Zones = { BlendSeconds = 1.5, BrightnessFloor = 1.85 }
-- OT-219 can pass a listener position and the same ring centre.
Zones.forPoint = HubDistricts.forPoint

local offsets: { [string]: { number } } = {
	cartoon = { 24, 8, 18 },
	horror = { -6, 8, 12 },
	fantasy = { 18, 12, 4 },
	western = { 24, 10, -6 },
	postapoc = { 14, 8, 2 },
	scifi = { 0, 12, 20 },
	cyberpunk = { 16, 0, 22 },
}
local neutral = { 0, 0, 0 }

function Zones.target(id: string?)
	local delta = offsets[id or ""] or neutral
	local function tint(rgb: { number }): { number }
		local result = {}
		for i = 1, 3 do
			result[i] = math.clamp(rgb[i] + delta[i], 0, 255)
		end
		return result
	end
	return {
		Brightness = math.max(base.Brightness, Zones.BrightnessFloor),
		Ambient = tint(base.Ambient),
		OutdoorAmbient = tint(base.OutdoorAmbient),
		ColorShift_Top = tint(shifts.ColorShift_Top),
		ColorShift_Bottom = tint(shifts.ColorShift_Bottom),
		FogColor = tint(base.FogColor),
		-- HubSky's atmosphere supersedes fog. Leave evolved density and haze alone.
		Color = tint({ 120, 110, 190 }),
	}
end

local function color(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

function Zones.start(centre: Vector3): () -> ()
	local lighting = game:GetService("Lighting")
	local service = game:GetService("TweenService")
	local info = TweenInfo.new(Zones.BlendSeconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	local active: { Tween } = {}
	local function cancel()
		for _, tween in active do
			tween:Cancel()
			tween:Destroy()
		end
		table.clear(active)
	end
	local function blend(object: Instance, goals: { [string]: any })
		local tween = service:Create(object, info, goals)
		table.insert(active, tween)
		tween:Play()
	end
	local previous: string? = nil
	local lastAir: Atmosphere? = nil
	local alive = true
	local function sample()
		if not alive then
			return
		end
		local camera = workspace.CurrentCamera
		if camera then
			local wedge = Zones.forPoint(camera.CFrame.Position, centre)
			local id = if wedge then wedge.id else ""
			local air = lighting:FindFirstChildOfClass("Atmosphere")
			if previous ~= id or air ~= lastAir then
				previous, lastAir = id, air
				cancel()
				local t = Zones.target(id)
				blend(lighting, {
					Ambient = color(t.Ambient),
					OutdoorAmbient = color(t.OutdoorAmbient),
					ColorShift_Top = color(t.ColorShift_Top),
					ColorShift_Bottom = color(t.ColorShift_Bottom),
					FogColor = color(t.FogColor),
					Brightness = t.Brightness,
				})
				if air then
					blend(air, { Color = color(t.Color) })
				end
			end
		end
		task.delay(0.2, sample)
	end
	sample()
	return function()
		alive = false
		cancel()
	end
end

return Zones
