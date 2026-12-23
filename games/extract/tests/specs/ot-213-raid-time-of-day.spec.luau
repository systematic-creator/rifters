-- Tests: OT-213, raid time of day (Shared/TimeOfDay.luau, server/Atmosphere.applyTimeOfDay,
-- the RaidManager pick and the raid loading screen label).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local LightingPresets = _ExtractTestCtx.LightingPresets
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-213 raid time of day")

	local VisualPresets = loadModule(SHARED .. "VisualPresets.luau")
	local VisualQuality = loadModule(SHARED .. "VisualQuality.luau")
	local FlashlightRules = loadModule(SHARED .. "FlashlightRules.luau", { math = math, type = type })
	local Strings = loadModule(SHARED .. "Strings.luau")
	local TimeOfDay = loadModule(SHARED .. "TimeOfDay.luau", {
		script = { Parent = { LightingPresets = LightingPresets, VisualPresets = VisualPresets } },
		require = function(m: any)
			return m
		end,
	})

	local NAMES = { "dawn", "day", "dusk", "night" }
	local RANGES = {
		ClockTime = { 0, 24 },
		Brightness = { 0, 10 },
		ExposureCompensation = { -3, 3 },
	}

	-- The lighting preset each raid map's manifest names.
	local function mapPresets(): { [string]: string }
		local out = {}
		local dir = GAME .. "/places/maps"
		for _, name in fs.readDir(dir) do
			local path = `{dir}/{name}/src/map/Manifest.luau`
			if fs.isDir(`{dir}/{name}`) and fs.isDir(`{dir}/{name}/src/map`) and fs.isFile(path) then
				local preset = string.match(fs.readFile(path), 'lighting%s*=%s*"([%w_]+)"')
				if preset then
					out[name] = preset
				end
			end
		end
		return out
	end

	test("ot-213: weights sum to 1, night is about 15 %", function()
		local sum = 0
		for _, name in NAMES do
			local w = TimeOfDay.Weights[name]
			check(type(w) == "number" and w > 0, name .. " has a weight")
			sum += w
		end
		check(math.abs(sum - 1) < 1e-9, "weights sum to 1")
		eq(TimeOfDay.Weights.night, 0.15, "night 15 %")
		eq(#TimeOfDay.Order, 4, "four presets in a fixed order")
		for _, name in TimeOfDay.Order do
			check(TimeOfDay.Weights[name] ~= nil, name .. " in the order has a weight")
		end
	end)

	test("ot-213: the pick is deterministic per seed and close to the weights over many seeds", function()
		for _, seed in { 0, 1, 42, 1734700000, 4294967295, -7 } do
			local a = TimeOfDay.pick(seed)
			eq(TimeOfDay.pick(seed), a, "same seed, same pick")
			check(TimeOfDay.Weights[a] ~= nil, "pick is a known preset")
		end
		eq(TimeOfDay.seedFrom("job-1", 1000), TimeOfDay.seedFrom("job-1", 1000), "seed is deterministic")
		check(TimeOfDay.seedFrom("job-1", 1000) ~= TimeOfDay.seedFrom("job-2", 1000), "servers differ")
		check(TimeOfDay.seedFrom("", 1000) >= 0, "an empty JobId (Studio) still seeds")
		for _, start in { 1, 1734700000 } do
			local counts = {}
			local n = 20000
			for s = start, start + n - 1 do
				local name = TimeOfDay.pick(s)
				counts[name] = (counts[name] or 0) + 1
			end
			for _, name in NAMES do
				local share = (counts[name] or 0) / n
				check(math.abs(share - TimeOfDay.Weights[name]) < 0.02, `{name}: {share} close to its weight`)
			end
		end
	end)

	test("ot-213: the pick happens once per raid on the server, before anyone joins", function()
		local raid = fs.readFile(GAME .. "/shared/src/server/RaidManager.luau")
		local _, picks = string.gsub(raid, "TimeOfDay%.pick%(", "")
		eq(picks, 1, "one pick in RaidManager")
		local applyAt = string.find(raid, "Atmosphere.apply(manifest.lighting, manifest.ambience)", 1, true)
		local pickAt = string.find(raid, "TimeOfDay.pick(TimeOfDay.seedFrom(game.JobId, os.time()))", 1, true)
		local todAt = string.find(raid, "Atmosphere.applyTimeOfDay(manifest.lighting, timeOfDay)", 1, true)
		local raidersAt = string.find(raid, "local raiders: { [Player]: Raider } = {}", 1, true)
		check(applyAt and pickAt and todAt and raidersAt, "pick and apply found")
		if applyAt and pickAt and todAt and raidersAt then
			check(applyAt < pickAt and pickAt < todAt, "map preset first, then the time of day")
			check(todAt < raidersAt, "picked at raid start, not per player")
		end
	end)

	test("ot-213: every look stays inside the preset ranges; horror only moves the clock", function()
		local presets = mapPresets()
		check(next(presets) ~= nil, "found raid manifests")
		for map, preset in presets do
			check(TimeOfDay.Looks[preset] ~= nil, map .. ": its preset has time-of-day looks")
		end
		eq(TimeOfDay.Looks.hub_void, nil, "the hub has no looks")
		eq(TimeOfDay.resolve("hub_void", "night"), nil, "the hub never changes")
		eq(TimeOfDay.resolve("dusk", "noon"), nil, "unknown time of day refused")
		-- VisualQuality's atmosphere ranges (kept local there)
		local airRange = { Density = { 0, 0.6 }, Haze = { 0, 3 } }
		for preset, looks in TimeOfDay.Looks do
			check(LightingPresets[preset] ~= nil, preset .. " is a lighting preset")
			for _, name in NAMES do
				check(looks[name] ~= nil, `{preset} has {name}`)
				local r = TimeOfDay.resolve(preset, name)
				check(r ~= nil, `{preset} {name} resolves`)
				if r then
					eq(r.timeOfDay, name, "resolved name")
					for field, range in RANGES do
						local v = r[field]
						check(v >= range[1] and v <= range[2], `{preset} {name} {field} {v} in range`)
					end
					check(r.ClockTime < 24, `{preset} {name} ClockTime below 24`)
					for _, field in { "Ambient", "OutdoorAmbient" } do
						eq(#r[field], 3, `{preset} {name} {field} rgb`)
						for _, c in r[field] do
							check(c >= 0 and c <= 255 and c == math.floor(c), `{preset} {name} {field} channel`)
						end
					end
					for _, field in { "Density", "Haze" } do
						local v = r[field]
						if v ~= nil then
							local range = airRange[field]
							check(v >= range[1] and v <= range[2], `{preset} {name} atmosphere {field} in range`)
						end
					end
				end
			end
		end
		-- horror: the moonlit look at every hour; the pick only sets the start of OT-222's cycle
		for _, name in NAMES do
			local look = TimeOfDay.Looks.night_fog[name]
			for key in look do
				eq(key, "ClockTime", `night_fog {name} changes only ClockTime`)
			end
		end
		eq(TimeOfDay.resolve("night_fog", "night").ClockTime, LightingPresets.night_fog.ClockTime, "horror night")
		eq(TimeOfDay.resolve("dusk", "dusk").ClockTime, LightingPresets.dusk.ClockTime, "Dust Creek dusk")
	end)

	test("ot-213: night stays below the flashlight lift and never darker than the map baseline", function()
		local lift = FlashlightRules.AmbientLift
		for preset in TimeOfDay.Looks do
			local r = TimeOfDay.resolve(preset, "night")
			local base = LightingPresets[preset]
			check(r ~= nil, preset .. " night")
			if r then
				for i = 1, 3 do
					check(r.Ambient[i] < lift[i], `{preset} night ambient below the lift`)
					check(r.OutdoorAmbient[i] < lift[i], `{preset} night outdoor ambient below the lift`)
				end
				check(r.ExposureCompensation >= base.ExposureCompensation, preset .. " night exposure >= baseline")
				check(r.Ambient[3] >= r.Ambient[1], preset .. " night stays cool (blue >= red)")
				check(r.ClockTime < 5 or r.ClockTime >= 19, preset .. " night is night")
			end
		end
		-- the base presets from the brightness pass are untouched
		eq(LightingPresets.night_fog.ClockTime, 0.5, "night_fog unchanged")
		eq(LightingPresets.dusk.ClockTime, 17.9, "dusk unchanged")
		eq(LightingPresets.dusk.ExposureCompensation, 0.15, "dusk exposure unchanged")
	end)

	test("ot-213: Atmosphere applies the look, keeps shadows and publishes the applied exposure", function()
		local attrs = {}
		local air = { Density = 0.26, Haze = 1.3 }
		local lighting = {
			SetAttribute = function(_, k, v)
				attrs[k] = v
			end,
			FindFirstChildOfClass = function(_, className)
				return if className == "Atmosphere" then air else nil
			end,
		}
		local modules = {
			LightingPresets = LightingPresets,
			VisualPresets = VisualPresets,
			VisualQuality = VisualQuality,
			TimeOfDay = TimeOfDay,
		}
		local Atmos = loadModule(GAME .. "/shared/src/server/Atmosphere.luau", {
			game = {
				GetService = function(_, name: string)
					if name == "ReplicatedStorage" then
						return {
							WaitForChild = function()
								return {
									WaitForChild = function(_, m: string)
										return modules[m]
									end,
								}
							end,
						}
					end
					return lighting
				end,
			},
			require = function(m: any)
				return m
			end,
			warn = function() end,
			script = { Parent = { SoundFx = { ambience = function() end } } },
			Color3 = {
				fromRGB = function(r, g, b)
					return { r, g, b }
				end,
			},
		})

		for preset, looks in TimeOfDay.Looks do
			for name in looks do
				lighting.GlobalShadows = false
				check(Atmos.applyTimeOfDay(preset, name), `{preset} {name} applied`)
				local r = TimeOfDay.resolve(preset, name)
				eq(lighting.ClockTime, r.ClockTime, `{preset} {name} ClockTime`)
				eq(lighting.Brightness, r.Brightness, `{preset} {name} Brightness`)
				eq(lighting.ExposureCompensation, r.ExposureCompensation, `{preset} {name} exposure`)
				eq(attrs.EX_BaseExposure, lighting.ExposureCompensation, "EX_BaseExposure is the applied exposure")
				eq(lighting.GlobalShadows, true, "shadows stay on")
				eq(table.concat(lighting.Ambient, ","), table.concat(r.Ambient, ","), "ambient")
				eq(table.concat(lighting.OutdoorAmbient, ","), table.concat(r.OutdoorAmbient, ","), "outdoor")
				eq(attrs.EX_TimeOfDay, name, "time of day named for the client")
			end
		end
		Atmos.applyTimeOfDay("dusk", "night")
		eq(air.Density, 0.24, "Dust Creek night density")
		eq(air.Haze, 0.8, "Dust Creek night haze")
		attrs.EX_TimeOfDay = nil
		check(not Atmos.applyTimeOfDay("hub_void", "night"), "hub refused")
		eq(attrs.EX_TimeOfDay, nil, "the hub is not tagged")
	end)

	test("ot-213: the raid loading screen shows the time of day in words with a shape", function()
		for _, name in NAMES do
			local key = TimeOfDay.StringKeys[name]
			eq(key, "time_of_day." .. name, name .. " string key")
			local text = Strings.en[key]
			check(type(text) == "string" and #text > 0 and #text <= 12, name .. " label exists and is short")
		end
		eq(Strings.en["time_of_day.night"], "Night", "Night")
		eq(Strings.en["time_of_day.dawn"], "Dawn", "Dawn")
		local csv = fs.readFile(GAME .. "/docs/localization-en.csv")
		for _, name in NAMES do
			check(string.find(csv, "\ntime_of_day." .. name .. ",", 1, true) ~= nil, name .. " in the CSV")
		end
		local src = fs.readFile(GAME .. "/shared/src/client/LoadingScreen.luau")
		check(string.find(src, '"EX_TimeOfDay"', 1, true) ~= nil, "reads the server's attribute")
		check(string.find(src, '"time_of_day." .. todName', 1, true) ~= nil, "shows the word from Strings")
		check(string.find(src, '"TimeOfDayIcon"', 1, true) ~= nil, "and a shape, not colour alone")
		check(string.find(src, "GetAttributeChangedSignal(TIME_OF_DAY_ATTRIBUTE)", 1, true) ~= nil, "late pick")
		check(string.find(src, "not hub", 1, true) ~= nil, "not shown in the hub")
		eq(TimeOfDay.Attribute, "EX_TimeOfDay", "same attribute on both sides")
	end)
end
