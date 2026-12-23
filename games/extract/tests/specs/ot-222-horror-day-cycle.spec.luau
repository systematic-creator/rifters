-- Tests: OT-222, the short day/night cycle for the horror world (Shared/DayCycle.luau and
-- server/Atmosphere.luau). Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local LightingPresets = _ExtractTestCtx.LightingPresets
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-222 horror day cycle")

	local DayCycle = loadModule(SHARED .. "DayCycle.luau", {
		script = { Parent = { LightingPresets = "LightingPresets" } },
		require = function(name: string): any
			return if name == "LightingPresets" then LightingPresets else error("unexpected require " .. name)
		end,
	})

	local function near(a: number, b: number, tol: number?): boolean
		return math.abs(a - b) <= (tol or 1e-6)
	end

	-- Forward distance in in-game hours from a to b on the 24 h clock.
	local function forward(a: number, b: number): number
		return (b - a) % 24
	end

	test("ot-222: a horror day lasts 9 real minutes with a short day and a 3x night", function()
		local length = DayCycle.lengthSeconds("horror")
		check(length ~= nil, "horror has a cycle")
		check(length >= 8 * 60 and length <= 10 * 60, "one in-game day takes 8 to 10 real minutes")
		eq(length, 540, "9 real minutes by default")
		eq(DayCycle.phaseSeconds("horror", "day"), 120, "day about 2.0 min")
		eq(DayCycle.phaseSeconds("horror", "dusk"), 30, "dusk about 0.5 min")
		eq(DayCycle.phaseSeconds("horror", "night"), 360, "night about 6.0 min")
		eq(DayCycle.phaseSeconds("horror", "dawn"), 30, "dawn about 0.5 min")
		check(
			DayCycle.phaseSeconds("horror", "night") >= 3 * DayCycle.phaseSeconds("horror", "day"),
			"night is at least 3x the day"
		)
		-- the phases are contiguous and cover all 24 in-game hours
		local hours = 0
		local phases = DayCycle.Cycles.horror.phases
		for i, phase in phases do
			hours += (phase.toHour - phase.fromHour) % 24
			local nextPhase = phases[i % #phases + 1]
			eq(phase.toHour % 24, nextPhase.fromHour % 24, phase.name .. " runs into " .. nextPhase.name)
		end
		eq(hours, 24, "phases cover one in-game day")
		eq(DayCycle.phaseAt("horror", 20), "night", "20:00 is night")
		eq(DayCycle.phaseAt("horror", 2), "night", "02:00 is night")
		eq(DayCycle.phaseAt("horror", 12), "day", "noon is day")
		eq(DayCycle.phaseAt("horror", 5.5), "dawn", "05:30 is dawn")
	end)

	test("ot-222: a horror raid starts at dusk, or at a given time-of-day pick", function()
		check(near(DayCycle.clockTimeAt("horror", 0), 18), "no pick: dusk at 18:00")
		eq(DayCycle.phaseAt("horror", DayCycle.clockTimeAt("horror", 0)), "dusk", "the raid opens at dusk")
		-- after dusk's 30 s the night begins; 6 more minutes later, dawn
		check(near(DayCycle.clockTimeAt("horror", 30), 19), "night at 19:00 after 30 s")
		check(near(DayCycle.clockTimeAt("horror", 390), 5), "dawn at 05:00 after 6.5 min")
		check(near(DayCycle.clockTimeAt("horror", 420), 6), "day at 06:00 after 7 min")
		-- OT-213's pick only sets the starting point; the cycle runs from there
		check(near(DayCycle.clockTimeAt("horror", 0, 12), 12), "a noon pick starts at noon")
		check(near(DayCycle.clockTimeAt("horror", 60, 12), 18), "and reaches dusk 60 s later")
		check(near(DayCycle.clockTimeAt("horror", 0, 2), 2), "a night pick starts at 02:00")
		-- Slasher Town (12 min) and Forest Cabin (10 min) both see more than one full day
		check(720 / DayCycle.lengthSeconds("horror") > 1, "Slasher Town sees the whole cycle")
		check(600 / DayCycle.lengthSeconds("horror") > 1, "Forest Cabin sees the whole cycle")
	end)

	test("ot-222: clockTimeAt is continuous, moves forward and wraps from 24 to 0", function()
		local length = DayCycle.lengthSeconds("horror")
		local prev = DayCycle.clockTimeAt("horror", 0)
		local wrapped = false
		local maxStep = 0
		for i = 1, length * 4 do -- two full days in 0.5 s steps
			local t = DayCycle.clockTimeAt("horror", i * 0.5)
			check(t >= 0 and t < 24, "ClockTime stays in [0, 24)")
			if t < prev then
				wrapped = true
			end
			maxStep = math.max(maxStep, forward(prev, t))
			prev = t
		end
		check(wrapped, "the clock wraps past midnight")
		-- the fastest phase (day: 12 h in 120 s) moves 0.05 h per half second
		check(maxStep <= 0.05 + 1e-9, "no jumps: at most 0.05 in-game hours per 0.5 s")
		check(near(DayCycle.clockTimeAt("horror", length), 18), "one cycle later it is dusk again")
		check(near(DayCycle.clockTimeAt("horror", -5), 18), "negative elapsed clamps to the start")
	end)

	test("ot-222: every other genre keeps its fixed preset ClockTime", function()
		for genre, want in { western = 17.9, hub = 0.5, postapoc = 15, cartoon = 13 } do
			eq(DayCycle.cycle(genre), nil, genre .. " has no cycle")
			eq(DayCycle.lengthSeconds(genre), nil, genre .. " has no cycle length")
			for _, s in { 0, 60, 300, 1000 } do
				eq(DayCycle.clockTimeAt(genre, s), want, genre .. " fixed at " .. want)
			end
		end
		-- the stored preset data is unchanged (lead-lighting-brightness pins the same values)
		eq(LightingPresets.night_fog.ClockTime, 0.5, "night_fog")
		eq(LightingPresets.dusk.ClockTime, 17.9, "dusk")
		eq(LightingPresets.overcast.ClockTime, 15, "overcast")
		eq(LightingPresets.daylight.ClockTime, 13, "daylight")
		eq(LightingPresets.hub_void.ClockTime, 0.5, "hub_void")
		eq(LightingPresets.night_fog.genre, "horror", "night_fog is the horror preset")
	end)

	test("ot-222: night ambient stays at night_fog and below the flashlight lift", function()
		local lift = loadModule(SHARED .. "FlashlightRules.luau", { math = math, type = type }).AmbientLift
		local p = LightingPresets.night_fog
		for i = 1, 3 do
			check(p.Ambient[i] < lift[i], "night ambient below the flashlight lift")
			check(p.OutdoorAmbient[i] < lift[i], "night outdoor ambient below the flashlight lift")
		end
		-- the cycle only moves ClockTime: Atmosphere writes no ambient, brightness or exposure in it
		local src = fs.readFile(GAME .. "/shared/src/server/Atmosphere.luau")
		local loop = string.match(src, "function Atmosphere%.startDayCycle.-\nend\n")
		check(loop ~= nil, "startDayCycle found")
		if loop then
			for _, prop in { "Ambient", "Brightness", "Exposure", "GlobalShadows", "Instance.new" } do
				check(string.find(loop, prop, 1, true) == nil, "the cycle leaves " .. prop .. " alone")
			end
			check(string.find(loop, "task.wait(Atmosphere.CycleStepSeconds)", 1, true) ~= nil, "steps by the clock")
			check(string.find(loop, "Heartbeat", 1, true) == nil, "no per-frame server work")
			check(string.find(loop, "RenderStepped", 1, true) == nil, "server only")
		end
	end)

	test("ot-222: Atmosphere starts the cycle for horror only, and a later apply stops it", function()
		local src = fs.readFile(GAME .. "/shared/src/server/Atmosphere.luau")
		check(
			string.find(src, 'if (p :: any).genre == "horror" then', 1, true) ~= nil,
			"source: the cycle starts only for the horror genre"
		)

		local attrs = {}
		local lighting = {
			SetAttribute = function(_, k, v)
				attrs[k] = v
			end,
			FindFirstChildOfClass = function()
				return nil
			end,
		}
		local spawned = {}
		local modules = {
			LightingPresets = LightingPresets,
			VisualPresets = loadModule(SHARED .. "VisualPresets.luau"),
			VisualQuality = loadModule(SHARED .. "VisualQuality.luau"),
			DayCycle = DayCycle,
			TimeOfDay = loadModule(SHARED .. "TimeOfDay.luau", {
				script = { Parent = { LightingPresets = "LightingPresets", VisualPresets = "VisualPresets" } },
				require = function(name: string): any
					return if name == "LightingPresets"
						then LightingPresets
						else loadModule(SHARED .. "VisualPresets.luau")
				end,
			}),
		}
		local shared = {
			WaitForChild = function(_, name: string)
				return modules[name]
			end,
		}
		local Atmos = loadModule(GAME .. "/shared/src/server/Atmosphere.luau", {
			game = {
				GetService = function(_, name: string)
					if name == "ReplicatedStorage" then
						return {
							WaitForChild = function()
								return shared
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
			workspace = {
				FindFirstChildOfClass = function()
					return nil
				end,
			},
			task = {
				spawn = function(fn)
					table.insert(spawned, fn)
				end,
				wait = function() end,
			},
			Color3 = {
				fromRGB = function(r, g, b)
					return { r, g, b }
				end,
			},
			Vector3 = {
				new = function(x, y, z)
					return { x, y, z }
				end,
			},
		})

		Atmos.apply("night_fog", {})
		check(near(lighting.ClockTime, 18), "a horror raid opens at dusk")
		eq(#spawned, 1, "one cycle loop for horror")
		eq(attrs.EX_BaseExposure, LightingPresets.night_fog.ExposureCompensation, "base exposure still published")
		eq(lighting.GlobalShadows, true, "shadows stay on")

		Atmos.apply("night_fog", {}, 12)
		check(near(lighting.ClockTime, 12), "a time-of-day pick sets the starting point")
		eq(#spawned, 2, "re-applying starts a fresh loop")

		Atmos.apply("dusk", {})
		eq(lighting.ClockTime, 17.9, "western keeps its fixed ClockTime")
		Atmos.apply("hub_void", {})
		eq(lighting.ClockTime, 0.5, "the hub keeps its fixed ClockTime")
		eq(#spawned, 2, "no loop for western or the hub")

		-- the old loops see the newer apply and stop without touching ClockTime
		for _, fn in spawned do
			fn()
		end
		eq(lighting.ClockTime, 0.5, "stopped loops leave the hub's time alone")

		-- OT-213's raid pick only sets the horror cycle's starting hour
		local before = #spawned
		Atmos.apply("night_fog", {})
		check(Atmos.applyTimeOfDay("night_fog", "day"), "horror time of day applies")
		check(near(lighting.ClockTime, 12), "a day pick starts the horror cycle at noon")
		eq(#spawned, before + 2, "the pick restarts the cycle (apply's dusk loop, then the pick's)")
		spawned[before + 1]() -- apply's dusk loop sees the newer start and stops at once
		check(near(lighting.ClockTime, 12), "the stale dusk loop leaves the picked hour alone")
		Atmos.apply("dusk", {})
		local western = #spawned
		check(Atmos.applyTimeOfDay("dusk", "night"), "western time of day applies")
		eq(#spawned, western, "no cycle for western")
	end)
end
