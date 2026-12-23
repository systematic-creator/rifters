--!strict
-- Pure rules for Shared.VisualPresets: which post effects a graphics tier may show, and a
-- checker the tests (and Atmosphere at boot) use. No Roblox APIs here.
local VisualQuality = {}

export type Tier = "minimal" | "low" | "medium" | "high"

-- savedLevel: UserGameSettings.SavedQualityLevel.Value (0 = Automatic, 1-10 = manual).
-- Automatic on a touch device is "medium": phones never get depth of field.
function VisualQuality.tier(savedLevel: number?, isTouch: boolean): Tier
	local level = savedLevel or 0
	if level <= 0 then
		return if isTouch then "medium" else "high"
	elseif level <= 2 then
		return "minimal"
	elseif level <= 4 then
		return "low"
	elseif level <= 7 then
		return "medium"
	end
	return if isTouch then "medium" else "high"
end

local MIN_TIER: { [string]: number } = {
	colorCorrection = 2,
	bloom = 3,
	sunRays = 3,
	depthOfField = 4,
}
local TIER_RANK: { [string]: number } = { minimal = 1, low = 2, medium = 3, high = 4 }

VisualQuality.postKinds = { "colorCorrection", "bloom", "sunRays", "depthOfField" }

-- Whether a post effect of this kind is shown at this tier.
function VisualQuality.enabled(kind: string, tier: string): boolean
	local need = MIN_TIER[kind]
	local rank = TIER_RANK[tier]
	return need ~= nil and rank ~= nil and rank >= need
end

local RANGES: { [string]: { [string]: { number } } } = {
	lighting = {
		EnvironmentDiffuseScale = { 0, 1 },
		EnvironmentSpecularScale = { 0, 1 },
		ShadowSoftness = { 0, 1 },
	},
	atmosphere = { Density = { 0, 0.6 }, Offset = { 0, 1 }, Glare = { 0, 3 }, Haze = { 0, 3 } },
	clouds = { Cover = { 0, 1 }, Density = { 0, 1 } },
	colorCorrection = { Brightness = { -0.3, 0.3 }, Contrast = { -0.3, 0.4 }, Saturation = { -1, 1 } },
	bloom = { Intensity = { 0, 1.2 }, Size = { 0, 56 }, Threshold = { 0.8, 4 } },
	sunRays = { Intensity = { 0, 0.25 }, Spread = { 0, 1 } },
	depthOfField = {
		FarIntensity = { 0, 0.3 },
		NearIntensity = { 0, 0.3 },
		FocusDistance = { 0, 200 },
		InFocusRadius = { 0, 500 },
	},
}
local COLORS: { [string]: { string } } = {
	lighting = { "ColorShift_Top", "ColorShift_Bottom" },
	atmosphere = { "Color", "Decay" },
	clouds = { "Color" },
	colorCorrection = { "TintColor" },
	bloom = {},
	sunRays = {},
	depthOfField = {},
}

local function isRgb(c: any): boolean
	if type(c) ~= "table" or #c ~= 3 then
		return false
	end
	for _, x in c do
		if type(x) ~= "number" or x < 0 or x > 255 or x ~= math.floor(x) then
			return false
		end
	end
	return true
end

local function checkSection(out: { string }, where: string, kind: string, s: any, required: boolean)
	if type(s) ~= "table" then
		table.insert(out, where .. ": not a table")
		return
	end
	local ranges, colors = RANGES[kind], COLORS[kind]
	for field, v in s do
		if ranges[field] then
			local r = ranges[field]
			if type(v) ~= "number" or v ~= v or v < r[1] or v > r[2] then
				table.insert(out, `{where}.{field} out of range`)
			end
		elseif table.find(colors, field) then
			if not isRgb(v) then
				table.insert(out, `{where}.{field} not an RGB triple`)
			end
		else
			table.insert(out, `{where}: unknown field {tostring(field)}`)
		end
	end
	if required then
		for field in ranges do
			if s[field] == nil then
				table.insert(out, `{where}.{field} missing`)
			end
		end
		for _, field in colors do
			if s[field] == nil then
				table.insert(out, `{where}.{field} missing`)
			end
		end
	end
end

local SKY_FACES = { "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp" }
local SKY_NUMBERS: { [string]: { number } } = {
	StarCount = { 0, 5000 },
	SunAngularSize = { 0, 60 },
	MoonAngularSize = { 0, 60 },
}

local function isSkyAsset(value: any): boolean
	if type(value) == "number" then
		return value > 0 and value == math.floor(value)
	end
	if type(value) ~= "string" then
		return false
	end
	-- Avoid the string library: tests load this module with a tight environment.
	local prefix = "rbxassetid://"
	if #value <= #prefix or value:sub(1, #prefix) ~= prefix then
		return false
	end
	local n = 0
	for i = #prefix + 1, #value do
		local b = value:byte(i)
		if b < 48 or b > 57 then
			return false
		end
		n = n * 10 + (b - 48)
	end
	return n > 0
end

local function isOrientation(value: any): boolean
	if type(value) ~= "table" or #value ~= 3 then
		return false
	end
	for _, x in value do
		if type(x) ~= "number" or x ~= x then
			return false
		end
	end
	return true
end

local function checkSky(out: { string }, where: string, s: any)
	if type(s) ~= "table" then
		table.insert(out, where .. ": not a table")
		return
	end
	for field, v in s do
		if table.find(SKY_FACES, field) then
			if not isSkyAsset(v) then
				table.insert(out, `{where}.{field} is not an rbxassetid`)
			end
		elseif SKY_NUMBERS[field] then
			local r = SKY_NUMBERS[field]
			if type(v) ~= "number" or v ~= v or v < r[1] or v > r[2] then
				table.insert(out, `{where}.{field} out of range`)
			end
		elseif field == "CelestialBodiesShown" then
			if type(v) ~= "boolean" then
				table.insert(out, `{where}.CelestialBodiesShown must be a boolean`)
			end
		elseif field == "SkyboxOrientation" then
			if not isOrientation(v) then
				table.insert(out, where .. ".SkyboxOrientation must be an x,y,z degree triple")
			end
		else
			table.insert(out, `{where}: unknown field {tostring(field)}`)
		end
	end
	for _, field in SKY_FACES do
		if s[field] == nil then
			table.insert(out, `{where}.{field} missing`)
		end
	end
end

-- Problems with one preset (empty when it is valid).
function VisualQuality.problems(name: string, p: any): { string }
	local out = {}
	if type(p) ~= "table" then
		return { name .. ": not a table" }
	end
	for section, s in p do
		if section == "lighting" then
			checkSection(out, name .. ".lighting", "lighting", s, false)
		elseif section == "atmosphere" or section == "clouds" then
			checkSection(out, `{name}.{section}`, section, s, true)
		elseif section == "post" then
			if type(s) ~= "table" then
				table.insert(out, name .. ".post: not a table")
			else
				for kind, fx in s do
					if RANGES[kind] == nil or kind == "lighting" or kind == "atmosphere" or kind == "clouds" then
						table.insert(out, `{name}.post: unknown effect {tostring(kind)}`)
					else
						checkSection(out, `{name}.post.{kind}`, kind, fx, true)
					end
				end
			end
		elseif section == "sky" then
			checkSky(out, name .. ".sky", s)
		else
			table.insert(out, `{name}: unknown section {tostring(section)}`)
		end
	end
	return out
end

-- Every lighting preset needs a visual preset and vice versa.
function VisualQuality.validateAll(visual: { [string]: any }, lighting: { [string]: any }): { string }
	local out = {}
	for name in lighting do
		if visual[name] == nil then
			table.insert(out, name .. ": no visual preset")
		end
	end
	for name, p in visual do
		if lighting[name] == nil then
			table.insert(out, name .. ": no matching lighting preset")
		end
		for _, problem in VisualQuality.problems(name, p) do
			table.insert(out, problem)
		end
	end
	table.sort(out)
	return out
end

return VisualQuality
