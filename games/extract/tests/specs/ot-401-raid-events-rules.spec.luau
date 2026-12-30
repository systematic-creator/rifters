--!strict
return function(ctx: any)
	local test, eq, check = ctx.test, ctx.eq, ctx.check
	local events = ctx.loadModule(ctx.SHARED .. "RaidEvents.luau")
	local rust = { genre = "western" }
	local horror = { genre = "horror" }
	print("ot-401 raid events")

	test("ot-401: one repeatable result and conditional odds", function()
		local moons, surges = 0, 0
		local n = 100000
		for seed = 1, n do
			local result = events.roll(seed, rust, "night")
			assert(result == events.roll(seed, rust, "night"), "roll changed")
			if result == "blood_moon" then
				moons += 1
			elseif result == "rift_surge" then
				surges += 1
			else
				assert(result == nil, "unexpected or stacked events")
			end
		end
		check(math.abs(moons / n - 0.075) < 0.003, "moon odds")
		check(math.abs(surges / (n - moons) - 0.015) < 0.002, "surge odds after moon misses")
	end)

	test("ot-401: absent genres and opt-outs skip both events", function()
		for seed = 1, 1000 do
			assert(events.roll(seed, {}, "night") == nil, "ineligible map rolled")
			assert(events.roll(seed, { genre = "", events = true }, "night") == nil, "ineligible map rolled")
			assert(events.roll(seed, { genre = "horror", events = false }, "night") == nil, "ineligible map rolled")
		end
	end)

	test("ot-401: horror rolls at every stage and other maps need dusk or night for moons", function()
		local moon, surge = false, false
		for seed = 1, 1000 do
			local night = events.roll(seed, rust, "night")
			moon = moon or night == "blood_moon"
			assert(events.roll(seed, rust, "dusk") == night, "dusk differs from night")
			for _, stage in { "day", "dawn", "dusk", "night" } do
				assert(events.roll(seed, horror, stage) == night, "horror stage changed roll")
			end
			for _, stage in { "day", "dawn" } do
				local result = events.roll(seed, rust, stage)
				assert(result == nil or result == "rift_surge", "daytime moon")
				surge = surge or result == "rift_surge"
			end
		end
		check(moon and surge, "both events observed")
	end)

	test("ot-401: only horror moon effects follow the cycle", function()
		for _, phase in { "day", "dawn", "dusk", "night" } do
			eq(events.active("blood_moon", "horror", phase), phase == "dusk" or phase == "night", phase)
			check(events.active("blood_moon", "western", phase), "fixed stage")
		end
		check(not events.active(nil, "horror", "night"), "no moon")
		check(not events.active("rift_surge", "western", "night"), "surge is not a moon")
	end)

	test("ot-401: exact visitor sets by Realm", function()
		local lands = "clockwork_chick,gremlin,hollowed,thornling"
		for genre, expected in
			{
				horror = "clockwork_chick,dust_coyote,jelly_heckler,prospector_husk",
				western = lands,
				postapoc = lands,
				cartoon = "dust_coyote,glimmer,gremlin",
				fantasy = "dust_coyote,glimmer,prospector_husk,thornling",
				scifi = "",
				cyberpunk = "",
			}
		do
			local ids = events.visitors(genre)
			table.sort(ids)
			eq(table.concat(ids, ","), expected, genre)
		end
	end)

	test("ot-401: seeded start and four pulses in elapsed seconds", function()
		local seen: { [number]: boolean } = {}
		for seed = 1, 100 do
			local plan = events.surgePlan(seed)
			local minute = plan.startMinute
			assert(minute >= 3 and minute <= 5 and minute == math.floor(minute), "invalid start")
			seen[minute] = true
			assert(#plan.pulseTimes == 4, "pulse count")
			local repeatPlan = events.surgePlan(seed)
			for i, t in plan.pulseTimes do
				assert(t == minute * 60 + (i - 1) * 90 and t == repeatPlan.pulseTimes[i], "pulse timing")
			end
		end
		check(seen[3] and seen[4] and seen[5], "all start minutes")
		eq(table.concat(events.RiftSurge.perPulse, ","), "3,5", "visitor bounds")
		eq(events.RiftSurge.leash, 30, "leash")
		eq(events.RiftSurge.lifeSeconds, 120, "lifetime")
	end)

	test("ot-401: Realm banners", function()
		for genre, title in
			{
				horror = "Blood Moon rising",
				western = "Harvest Moon rising",
				postapoc = "Harvest Moon rising",
				cartoon = "Jelly Moon rising",
				fantasy = "Crimson Eclipse",
			}
		do
			eq(events.banner("blood_moon", genre), title, genre)
			eq(events.banner("rift_surge", genre), "Rift Surge: something crossed over", genre)
		end
		eq(events.banner(nil, "horror"), nil, "no banner")
	end)
end
