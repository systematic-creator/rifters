--!strict
-- Applies a named lighting preset (Shared.LightingPresets), its visual layer
-- (Shared.VisualPresets: extra Lighting properties, Atmosphere, Clouds, Sky) and ambient beds
-- (Shared.Sounds names). On a horror preset it then runs the short day/night cycle
-- (Shared.DayCycle, OT-222): ClockTime advances once a second; every other genre keeps the
-- preset's fixed ClockTime. Post effects are client-only (FrameworkClient.WorldFx), which reads
-- the preset name from the Lighting attribute EX_VisualPreset and picks a graphics tier.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Presets = require(Shared:WaitForChild("LightingPresets"))
local VisualPresets = require(Shared:WaitForChild("VisualPresets"))
local VisualQuality = require(Shared:WaitForChild("VisualQuality"))

local SoundFx = require(script.Parent.SoundFx)

local Atmosphere = {}

Atmosphere.Attribute = "EX_VisualPreset"
-- The preset's own exposure, so the client's brightness setting (client/BrightnessFx.luau)
-- can add the player's offset on top without drifting when the preset is re-applied.
Atmosphere.ExposureAttribute = "EX_BaseExposure"

-- Bumped by every apply, so a running day cycle stops when another preset takes over.
local cycleToken = 0

-- How often the day cycle writes ClockTime (real seconds). Lighting.ClockTime replicates, so
-- late joiners see the current time.
Atmosphere.CycleStepSeconds = 1

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- Numbers stay numbers; SkyboxOrientation becomes a Vector3; other { r, g, b } tables
-- become a Color3. A property the engine refuses (an older client build, a renamed
-- property) is skipped with a warning, never fatal.
local function assign(inst: Instance, props: { [string]: any })
	for key, value in props do
		local v: any
		if key == "SkyboxOrientation" and type(value) == "table" then
			v = Vector3.new(value[1], value[2], value[3])
		elseif type(value) == "table" then
			v = rgb(value)
		else
			v = value
		end
		local ok, err = pcall(function()
			(inst :: any)[key] = v
		end)
		if not ok then
			warn(`[Atmosphere] {inst.ClassName}.{key}: {err}`)
		end
	end
end

local function child(parent: Instance, className: string, name: string): Instance
	local existing = parent:FindFirstChildOfClass(className)
	if existing then
		return existing
	end
	local inst = Instance.new(className)
	inst.Name = name
	inst.Parent = parent
	return inst
end

-- The visual layer only; returns false when the preset is missing or invalid.
function Atmosphere.applyVisual(presetName: string, lighting: Instance?, terrain: Instance?): boolean
	local target = lighting or Lighting
	local v = VisualPresets[presetName]
	if not v then
		warn("[Atmosphere] no visual preset " .. tostring(presetName))
		return false
	end
	local problems = VisualQuality.problems(presetName, v)
	if #problems > 0 then
		warn("[Atmosphere] invalid visual preset: " .. table.concat(problems, "; "))
		return false
	end
	if v.lighting then
		assign(target, v.lighting)
	end
	if v.atmosphere then
		assign(child(target, "Atmosphere", "EX_Atmosphere"), v.atmosphere)
	end
	local ground = terrain or workspace:FindFirstChildOfClass("Terrain")
	if v.clouds and ground then
		assign(child(ground, "Clouds", "EX_Clouds"), v.clouds)
	end
	if v.sky then
		assign(child(target, "Sky", "EX_Sky"), v.sky)
	end
	target:SetAttribute(Atmosphere.Attribute, presetName)
	return true
end

-- startHour: optional starting in-game hour for a cycling (horror) preset; nil starts at dusk.
function Atmosphere.apply(presetName: string, ambience: { string }?, startHour: number?)
	local p = Presets[presetName]
	if not p then
		warn("[Atmosphere] unknown preset " .. tostring(presetName))
		return
	end
	Lighting.ClockTime = p.ClockTime
	Lighting.Brightness = p.Brightness
	Lighting.Ambient = rgb(p.Ambient)
	Lighting.OutdoorAmbient = rgb(p.OutdoorAmbient)
	Lighting.FogColor = rgb(p.FogColor)
	Lighting.FogStart = p.FogStart
	Lighting.FogEnd = p.FogEnd
	Lighting.ExposureCompensation = p.ExposureCompensation
	Lighting:SetAttribute(Atmosphere.ExposureAttribute, p.ExposureCompensation)
	Lighting.GlobalShadows = true
	cycleToken += 1

	-- Cosmetic: a failure here must not stop the ambience or the raid.
	local ok, err = pcall(Atmosphere.applyVisual, presetName)
	if not ok then
		warn("[Atmosphere] visual layer failed: " .. tostring(err))
	end

	SoundFx.ambience(ambience)

	if (p :: any).genre == "horror" then
		Atmosphere.startDayCycle("horror", startHour)
	end
end

-- Loops ClockTime through the genre's DayCycle from `startHour` (an OT-213 pick, or the cycle's
-- own start: dusk for horror). Server only, one write a second; a later apply stops it.
-- Returns false when the genre has no cycle.
function Atmosphere.startDayCycle(genre: string, startHour: number?): boolean
	local ok, DayCycle = pcall(function()
		return require(Shared:WaitForChild("DayCycle")) :: any
	end)
	if not ok or not DayCycle or not DayCycle.cycle(genre) then
		return false
	end
	cycleToken += 1
	local token = cycleToken
	local started = os.clock()
	Lighting.ClockTime = DayCycle.clockTimeAt(genre, 0, startHour)
	task.spawn(function()
		while true do
			task.wait(Atmosphere.CycleStepSeconds)
			if token ~= cycleToken then
				return
			end
			Lighting.ClockTime = DayCycle.clockTimeAt(genre, os.clock() - started, startHour)
		end
	end)
	return true
end

-- Raid time of day (OT-213, Shared.TimeOfDay): applied after `apply`, on top of the map preset.
-- On a horror preset it restarts the day cycle from the picked hour.
-- Sets the final ClockTime, Brightness, Ambient, OutdoorAmbient and exposure, retunes the
-- Atmosphere density / haze, keeps shadows on, republishes EX_BaseExposure as the exposure
-- actually applied (the player's Brightness setting still offsets on top) and names the pick in
-- the Lighting attribute EX_TimeOfDay for the loading screen. Returns false (and changes
-- nothing) for a preset with no looks, such as the hub.
function Atmosphere.applyTimeOfDay(presetName: string, timeOfDay: string): boolean
	local ok, TimeOfDay = pcall(function()
		return require(Shared:WaitForChild("TimeOfDay")) :: any
	end)
	if not ok or not TimeOfDay then
		return false
	end
	local r = TimeOfDay.resolve(presetName, timeOfDay)
	if not r then
		return false
	end
	Lighting.ClockTime = r.ClockTime
	Lighting.Brightness = r.Brightness
	Lighting.Ambient = rgb(r.Ambient)
	Lighting.OutdoorAmbient = rgb(r.OutdoorAmbient)
	Lighting.ExposureCompensation = r.ExposureCompensation
	Lighting:SetAttribute(Atmosphere.ExposureAttribute, r.ExposureCompensation)
	Lighting.GlobalShadows = true
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	if air then
		local props = {}
		if r.Density then
			props.Density = r.Density
		end
		if r.Haze then
			props.Haze = r.Haze
		end
		assign(air, props)
	end
	Lighting:SetAttribute(TimeOfDay.Attribute, timeOfDay)
	-- Horror (OT-222, lead decision 2026-12-08): the pick only sets the starting hour; the short
	-- day/night cycle restarts from it (replacing the dusk start that `apply` began).
	local preset = Presets[presetName]
	if preset and (preset :: any).genre == "horror" then
		Atmosphere.startDayCycle("horror", r.ClockTime)
	end
	return true
end

return Atmosphere
