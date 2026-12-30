--!strict
-- Container search time and noise radius rules (spec 06 section 22, D374 to D379).
-- Pure: no Roblox services and no side effects. Nothing live requires this yet;
-- later server wiring will call it when a search finishes.
--
-- Each container type keeps its current search time from ContainerTypes and gets
-- its own normal noise radius. Quick Search halves the time after search-time
-- bonuses and makes 2.5 times the noise. Stealth factors match StealthRules for
-- "search" (crouch 0.6, vanish 0.4).
local SearchNoiseRules = {}

export type NoiseOptions = {
	quick: boolean?,
	crouching: boolean?,
	vanished: boolean?,
	noiseReduction: number?,
	resonator: boolean?,
	bloodMoon: boolean?,
	riftSurge: boolean?,
}

SearchNoiseRules.FallbackSearchSeconds = 2
SearchNoiseRules.FallbackNoiseRadius = 14 -- the current Config.Containers.SearchNoise
SearchNoiseRules.QuickTimeFactor = 0.5
SearchNoiseRules.QuickNoiseFactor = 2.5
SearchNoiseRules.MinSearchSeconds = 0.6
SearchNoiseRules.MaxTimeBonus = 0.25
SearchNoiseRules.CrouchNoiseFactor = 0.6 -- StealthRules.CrouchNoise.search
SearchNoiseRules.VanishNoiseFactor = 0.4 -- StealthRules.VanishNoise.search
SearchNoiseRules.MaxNoiseReduction = 0.4
SearchNoiseRules.ResonatorFactor = 1.3
SearchNoiseRules.EventFactor = 1.25
SearchNoiseRules.MinNoiseRadius = 6
SearchNoiseRules.MaxNoiseRadius = 60
SearchNoiseRules.CombineWindowSeconds = 2
SearchNoiseRules.CombineDistanceStuds = 8
SearchNoiseRules.CombineOthersFactor = 0.25
SearchNoiseRules.CombineMaxFactor = 1.5

local searchSecondsByType: { [string]: number } = {
	drawer = 1.5,
	toolbox = 1.5,
	cabinet = 2,
	fridge = 2,
	cash_box = 2,
	crate = 2.5,
	locker = 2.5,
	reliquary_chest = 3,
	safe = 4,
}

local noiseRadiusByType: { [string]: number } = {
	drawer = 10,
	toolbox = 10,
	cabinet = 14,
	fridge = 14,
	cash_box = 14,
	crate = 18,
	locker = 22,
	reliquary_chest = 26,
	safe = 32,
}

SearchNoiseRules.SearchSecondsByType = table.freeze(searchSecondsByType)
SearchNoiseRules.NoiseRadiusByType = table.freeze(noiseRadiusByType)

local function finite(n: any): boolean
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

local function baseSearchSeconds(typeId: any): number
	if type(typeId) == "string" then
		return searchSecondsByType[typeId] or SearchNoiseRules.FallbackSearchSeconds
	end
	return SearchNoiseRules.FallbackSearchSeconds
end

local function baseNoiseRadius(typeId: any): number
	if type(typeId) == "string" then
		return noiseRadiusByType[typeId] or SearchNoiseRules.FallbackNoiseRadius
	end
	return SearchNoiseRules.FallbackNoiseRadius
end

-- The search hold time for a container type. `timeBonus` is the search-time
-- reduction as a fraction (0.1 means 10% faster), clamped to the -25% combined
-- cap. Quick Search halves the result after the bonus, never below 0.6 s.
function SearchNoiseRules.searchSeconds(typeId: any, quick: boolean?, timeBonus: any): number
	local bonus = if finite(timeBonus) then math.clamp(timeBonus, 0, SearchNoiseRules.MaxTimeBonus) else 0
	local seconds = baseSearchSeconds(typeId) * (1 - bonus)
	if quick then
		seconds *= SearchNoiseRules.QuickTimeFactor
	end
	return math.max(SearchNoiseRules.MinSearchSeconds, seconds)
end

-- The final noise radius for a finished search, in spec 06 section 22.3 order:
-- type radius, Quick Search, stealth, noise reduction, amplifiers, then clamp.
function SearchNoiseRules.noiseRadius(typeId: any, opts: NoiseOptions?): number
	local options: NoiseOptions = opts or {}
	local radius = baseNoiseRadius(typeId)
	if options.quick then
		radius *= SearchNoiseRules.QuickNoiseFactor
	end
	if options.vanished then
		radius *= SearchNoiseRules.VanishNoiseFactor
	elseif options.crouching then
		radius *= SearchNoiseRules.CrouchNoiseFactor
	end
	local requestedReduction = options.noiseReduction
	local reduction = 0
	if type(requestedReduction) == "number" and finite(requestedReduction) then
		reduction = math.clamp(requestedReduction, 0, SearchNoiseRules.MaxNoiseReduction)
	end
	radius *= 1 - reduction
	if options.resonator then
		radius *= SearchNoiseRules.ResonatorFactor
	end
	if options.bloodMoon or options.riftSurge then
		radius *= SearchNoiseRules.EventFactor
	end
	return math.clamp(radius, SearchNoiseRules.MinNoiseRadius, SearchNoiseRules.MaxNoiseRadius)
end

-- Combines radii that the caller has already grouped (within 2 s and 8 studs):
-- the largest plus 25% of each other radius, at most 1.5 times the largest and
-- never above 60 studs. An empty or invalid list makes no noise.
function SearchNoiseRules.combineRadii(radii: { number }): number
	local largest = 0
	local total = 0
	for _, radius in radii do
		if finite(radius) and radius > 0 then
			total += radius
			if radius > largest then
				largest = radius
			end
		end
	end
	if largest <= 0 then
		return 0
	end
	local combined = largest + SearchNoiseRules.CombineOthersFactor * (total - largest)
	return math.min(combined, SearchNoiseRules.CombineMaxFactor * largest, SearchNoiseRules.MaxNoiseRadius)
end

-- The visual noise ring label for a final radius.
function SearchNoiseRules.noiseLabel(radius: number): string
	if not finite(radius) or radius < 16 then
		return "Quiet"
	elseif radius < 36 then
		return "Loud"
	end
	return "Very loud"
end

return table.freeze(SearchNoiseRules)
