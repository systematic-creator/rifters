--!strict
-- Tests: OT-554, container search noise N1: pure search time and noise radius
-- rules (spec 06 section 22, D374 to D379).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local test, eq, check = ctx.test, ctx.eq, ctx.check
	local R = ctx.loadModule(ctx.SHARED .. "SearchNoiseRules.luau")
	local ContainerTypes = ctx.loadModule(ctx.SHARED .. "ContainerTypes.luau")

	print("ot-554 search noise rules")

	local function near(a: number, b: number, msg: string)
		check(math.abs(a - b) < 1e-9, `{msg}: expected {tostring(b)}, got {tostring(a)}`)
	end

	local expected: { [string]: { number } } = {
		drawer = { 1.5, 10 },
		toolbox = { 1.5, 10 },
		cabinet = { 2, 14 },
		fridge = { 2, 14 },
		cash_box = { 2, 14 },
		crate = { 2.5, 18 },
		locker = { 2.5, 22 },
		reliquary_chest = { 3, 26 },
		safe = { 4, 32 },
	}

	test("ot-554: every type keeps its search time and gets its own noise radius", function()
		for id, pair in expected do
			near(R.searchSeconds(id, false, 0), pair[1], id .. " search time")
			near(R.noiseRadius(id), pair[2], id .. " noise radius")
			near(R.noiseRadius(id, {}), pair[2], id .. " noise radius with empty opts")
		end
		-- the times still match ContainerTypes, the current source of truth
		for _, id in ContainerTypes.ids() do
			local containerType = ContainerTypes.get(id)
			check(containerType ~= nil, id .. " exists in ContainerTypes")
			near(R.searchSeconds(id, false, 0), containerType.searchSeconds, id .. " matches ContainerTypes")
			check(expected[id] ~= nil, id .. " has a noise radius")
		end
	end)

	test("ot-554: Quick Search takes half the time and makes 2.5 times the noise", function()
		for id, pair in expected do
			near(R.searchSeconds(id, true, 0), math.max(0.6, pair[1] * 0.5), id .. " quick time")
			near(R.noiseRadius(id, { quick = true }), math.min(60, pair[2] * 2.5), id .. " quick radius")
		end
		near(R.searchSeconds("safe", true, 0), 2, "safe quick time")
		near(R.noiseRadius("drawer", { quick = true }), 25, "drawer quick radius")
	end)

	test("ot-554: the 0.6 s floor and the -25% time bonus cap", function()
		-- drawer: 1.5 * 0.75 * 0.5 = 0.5625, floored to 0.6
		near(R.searchSeconds("drawer", true, 0.25), 0.6, "quick search floor")
		near(R.searchSeconds("toolbox", true, 1), 0.6, "quick search floor at the cap")
		near(R.searchSeconds("safe", false, 0.25), 3, "safe at the -25% cap")
		near(R.searchSeconds("safe", false, 0.9), 3, "a bonus past the cap is clamped")
		near(R.searchSeconds("safe", true, 0.9), 1.5, "the cap applies before Quick Search halves")
		near(R.searchSeconds("crate", false, 0.1), 2.25, "a 10% bonus")
		near(R.searchSeconds("safe", false, -0.5), 4, "a negative bonus never slows a search")
		near(R.searchSeconds("safe", false, nil), 4, "no bonus")
	end)

	test("ot-554: crouch and vanish use the StealthRules search factors", function()
		local StealthRules = ctx.loadModule(ctx.SHARED .. "StealthRules.luau")
		eq(R.CrouchNoiseFactor, StealthRules.CrouchNoise.search, "crouch factor matches StealthRules")
		eq(R.VanishNoiseFactor, StealthRules.VanishNoise.search, "vanish factor matches StealthRules")
		near(R.noiseRadius("crate", { crouching = true }), 10.8, "crouched crate")
		near(R.noiseRadius("crate", { vanished = true }), 7.2, "vanished crate")
		near(R.noiseRadius("crate", { crouching = true, vanished = true }), 7.2, "vanish wins over crouch")
		near(R.noiseRadius("crate", { crouching = false, vanished = false }), 18, "standing crate")
	end)

	test("ot-554: noise reduction is capped at 40%", function()
		near(R.noiseRadius("safe", { noiseReduction = 0.2 }), 25.6, "a 20% reduction")
		near(R.noiseRadius("safe", { noiseReduction = 0.4 }), 19.2, "a 40% reduction")
		near(R.noiseRadius("safe", { noiseReduction = 0.9 }), 19.2, "a reduction past the cap is clamped")
		near(R.noiseRadius("safe", { noiseReduction = 1 }), 19.2, "a search is never silent")
		near(R.noiseRadius("safe", { noiseReduction = -0.5 }), 32, "a negative reduction never amplifies")
		near(R.noiseRadius("safe", { noiseReduction = 0 }), 32, "no reduction")
	end)

	test("ot-554: Resonator and event amplifiers multiply the radius", function()
		near(R.noiseRadius("crate", { resonator = true }), 23.4, "Resonator alone")
		near(R.noiseRadius("cabinet", { bloodMoon = true }), 17.5, "Blood Moon alone")
		near(R.noiseRadius("cabinet", { riftSurge = true }), 17.5, "Rift Surge alone")
		near(R.noiseRadius("cabinet", { bloodMoon = true, riftSurge = true }), 17.5, "both events count once")
		near(R.noiseRadius("locker", { resonator = true, bloodMoon = true }), 35.75, "amplifiers multiply together")
		-- order: quick, stealth, reduction, then amplifiers
		near(
			R.noiseRadius("locker", { quick = true, crouching = true, noiseReduction = 0.4, resonator = true }),
			22 * 2.5 * 0.6 * 0.6 * 1.3,
			"modifier order"
		)
	end)

	test("ot-554: the radius clamps to 6 to 60 studs", function()
		near(R.noiseRadius("drawer", { vanished = true }), 6, "the 6-stud floor")
		near(R.noiseRadius("drawer", { vanished = true, noiseReduction = 0.4 }), 6, "the floor after reduction")
		near(R.noiseRadius("safe", { quick = true }), 60, "the 60-stud ceiling")
		near(
			R.noiseRadius("safe", { quick = true, resonator = true, riftSurge = true }),
			60,
			"the ceiling after amplifiers"
		)
	end)

	test("ot-554: nearby search noises stack only a little", function()
		near(R.combineRadii({}), 0, "no noises")
		near(R.combineRadii({ 18 }), 18, "one noise")
		near(R.combineRadii({ 18, 10 }), 20.5, "the largest plus 25% of the other")
		near(R.combineRadii({ 10, 18 }), 20.5, "order does not matter")
		near(R.combineRadii({ 20, 20, 20 }), 30, "the 1.5 times stacking cap")
		near(R.combineRadii({ 10, 10, 10, 10 }), 15, "the stacking cap with small radii")
		near(R.combineRadii({ 50, 50 }), 60, "stacking never goes above 60")
		near(R.combineRadii({ 32, 32 }), 40, "two safes")
	end)

	test("ot-554: noise labels follow the ring thresholds", function()
		eq(R.noiseLabel(6), "Quiet", "the floor is Quiet")
		eq(R.noiseLabel(15.9), "Quiet", "under 16 is Quiet")
		eq(R.noiseLabel(16), "Loud", "16 is Loud")
		eq(R.noiseLabel(35.9), "Loud", "under 36 is Loud")
		eq(R.noiseLabel(36), "Very loud", "36 is Very loud")
		eq(R.noiseLabel(60), "Very loud", "the ceiling is Very loud")
		eq(R.noiseLabel(R.noiseRadius("drawer")), "Quiet", "a drawer reads Quiet")
		eq(R.noiseLabel(R.noiseRadius("locker")), "Loud", "a locker reads Loud")
		eq(R.noiseLabel(R.noiseRadius("safe", { quick = true })), "Very loud", "a quick safe reads Very loud")
	end)

	test("ot-554: unknown type ids fall back to the current search", function()
		for _, id in { "nope", "", nil, 42 } do
			near(R.searchSeconds(id, false, 0), 2, "unknown search time")
			near(R.noiseRadius(id), 14, "unknown noise radius")
		end
		near(R.searchSeconds("nope", true, 0), 1, "unknown quick time")
		near(R.noiseRadius("nope", { quick = true }), 35, "unknown quick radius")
		eq(R.FallbackNoiseRadius, ctx.Config.Containers.SearchNoise, "the fallback is the current SearchNoise")
		near(R.searchSeconds("nope", false, 0.25), 1.5, "unknown time with the capped bonus")
	end)
end
