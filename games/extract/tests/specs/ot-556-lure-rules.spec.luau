--!strict
-- Tests: OT-556, container search noise N3: pure lure rules for thrown
-- Noise Lures and amplifiers (spec 06 section 22.5, D376, D379).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local test, eq, check = ctx.test, ctx.eq, ctx.check
	local R = ctx.loadModule(ctx.SHARED .. "LureRules.luau")
	local SearchNoiseRules = ctx.loadModule(ctx.SHARED .. "SearchNoiseRules.luau")

	print("ot-556 lure rules")

	local function near(a: number, b: number, msg: string)
		check(math.abs(a - b) < 1e-9, `{msg}: expected {tostring(b)}, got {tostring(a)}`)
	end

	local function pulseList(thrownAt: number, now: number): string
		return table.concat(R.pulses(thrownAt, now), ",")
	end

	test("ot-556: throw distance clamps at 30 studs along the flat facing", function()
		eq(R.MaxThrowStuds, 30, "max throw distance")
		eq(R.PulseRadiusStuds, 40, "pulse radius")
		local ahead = R.landingPoint({ x = 0, z = 0 }, { x = 0, z = 1 }, 10)
		near(ahead.x, 0, "straight ahead x")
		near(ahead.z, 10, "straight ahead z")
		local clamped = R.landingPoint({ x = 0, z = 0 }, { x = 0, z = 1 }, 45)
		near(clamped.z, 30, "a long throw clamps to 30")
		local full = R.landingPoint({ x = 5, z = 5 }, { x = 1, z = 0 })
		near(full.x, 35, "no distance throws the full 30")
		near(full.z, 5, "no distance keeps the line")
		-- facing is flattened and normalised: a pitched, long vector throws 30 flat
		local pitched = R.landingPoint({ x = 0, y = 3, z = 0 }, { x = 0, y = 99, z = 4 }, 30)
		near(pitched.x, 0, "pitched throw x")
		near(pitched.z, 30, "pitched throw is flat")
		near(pitched.y, 3, "the origin height is kept")
		local diagonal = R.landingPoint({ x = 0, z = 0 }, { x = 3, z = 4 }, 10)
		near(diagonal.x, 6, "diagonal x is normalised")
		near(diagonal.z, 8, "diagonal z is normalised")
		local noFacing = R.landingPoint({ x = 2, z = 7 }, { x = 0, z = 0 }, 20)
		near(noFacing.x, 2, "no facing lands at the origin x")
		near(noFacing.z, 7, "no facing lands at the origin z")
		local held = R.landingPoint({ x = 2, z = 7 }, { x = 1, z = 0 }, -5)
		near(held.x, 2, "a negative distance lands at the origin")
	end)

	test("ot-556: pulses run every 1.5 s for 6 s from landing", function()
		near(R.PulseIntervalSeconds, 1.5, "pulse interval")
		near(R.DurationSeconds, 6, "lure duration")
		eq(pulseList(100, 99.9), "", "no pulse before the throw")
		eq(pulseList(100, 100), "100", "the landing pulse")
		eq(pulseList(100, 101.4), "100", "no pulse before 1.5 s")
		eq(pulseList(100, 101.5), "100,101.5", "the second pulse at 1.5 s")
		eq(pulseList(100, 103), "100,101.5,103", "the third pulse at 3 s")
		eq(pulseList(100, 104.5), "100,101.5,103,104.5", "the last pulse at 4.5 s")
		eq(pulseList(100, 106), "100,101.5,103,104.5", "no pulse at 6 s, the life is over")
		eq(pulseList(100, 1000), "100,101.5,103,104.5", "no pulses after the 6 s life")
		eq(#R.pulses(0, 6), 4, "four pulses in 6 s")
	end)

	test("ot-556: active only during the 6 s window", function()
		check(not R.active(100, 99.9), "not active before the throw")
		check(R.active(100, 100), "active on landing")
		check(R.active(100, 103), "active mid-life")
		check(R.active(100, 105.9), "active just before 6 s")
		check(not R.active(100, 106), "not active at 6 s")
		check(not R.active(100, 200), "not active long after")
	end)

	test("ot-556: carry limit is 3 and an empty bag cannot throw", function()
		eq(R.MaxCarry, 3, "carry limit")
		check(not R.canThrow(0), "no lures, no throw")
		check(R.canThrow(1), "one lure can throw")
		check(R.canThrow(3), "a full bag of 3 can throw")
		check(not R.canThrow(-1), "a negative count cannot throw")
		check(not R.canThrow(nil), "no count cannot throw")
	end)

	test("ot-556: a Resonator is 1.3 and counts at most once", function()
		eq(R.ResonatorFactor, SearchNoiseRules.ResonatorFactor, "Resonator factor matches SearchNoiseRules")
		near(R.amplifierFactors(1).resonator, 1.3, "one Resonator")
		near(R.amplifierFactors(1).combined, 1.3, "one Resonator combined")
		near(R.amplifierFactors(2).resonator, 1.3, "two Resonators still count once")
		near(R.amplifierFactors(3).combined, 1.3, "a full bag of Resonators still counts once")
		near(R.amplifierFactors(true).combined, 1.3, "a carried Resonator")
		near(R.amplifierFactors({ resonator = true }).combined, 1.3, "Resonator in options")
		near(R.amplifierFactors({ resonatorCount = 2 }).combined, 1.3, "Resonator count in options")
	end)

	test("ot-556: Blood Moon or Rift Surge is 1.25, counted once", function()
		eq(R.EventFactor, SearchNoiseRules.EventFactor, "event factor matches SearchNoiseRules")
		near(R.amplifierFactors(0, true, false).event, 1.25, "Blood Moon")
		near(R.amplifierFactors(0, false, true).event, 1.25, "Rift Surge")
		near(R.amplifierFactors(0, true, true).event, 1.25, "both events count once")
		near(R.amplifierFactors(0, true, true).combined, 1.25, "both events combined")
		near(R.amplifierFactors({ bloodMoon = true }).combined, 1.25, "Blood Moon in options")
		near(R.amplifierFactors({ riftSurge = true }).combined, 1.25, "Rift Surge in options")
		-- the factors feed SearchNoiseRules.noiseRadius unchanged
		near(
			SearchNoiseRules.noiseRadius("crate", { resonator = true, bloodMoon = true }),
			18 * R.amplifierFactors(1, true, false).combined,
			"the combined factor matches noiseRadius"
		)
	end)

	test("ot-556: no amplifier gives 1 and amplifiers multiply together", function()
		local none = R.amplifierFactors(0, false, false)
		near(none.resonator, 1, "no Resonator factor")
		near(none.event, 1, "no event factor")
		near(none.combined, 1, "no amplifier combined")
		near(R.amplifierFactors().combined, 1, "no arguments gives 1")
		near(R.amplifierFactors({}).combined, 1, "empty options gives 1")
		near(R.amplifierFactors(1, true, false).combined, 1.625, "Resonator and event multiply")
		near(R.amplifierFactors(2, true, true).combined, 1.625, "each amplifier counts once when both apply")
	end)
end
