-- Tests: anti-cheat
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("anti-cheat")

	local AntiCheatRules = loadModule(SHARED .. "AntiCheatRules.luau")

	test("speed check: generous tolerance, ignores falling", function()
		local AC = Config.AntiCheat
		local a, b = { X = 0, Y = 50, Z = 0 }, { X = 0, Y = 0, Z = 20 }
		eq(AntiCheatRules.horizontalSpeed(a, b, 1), 20, "vertical ignored")
		check(not AntiCheatRules.tooFast(20, Config.SprintSpeed, AC.SpeedTolerance, AC.SpeedSlack), "sprint is fine")
		check(not AntiCheatRules.tooFast(32, Config.SprintSpeed, AC.SpeedTolerance, AC.SpeedSlack), "lag spike margin")
		check(AntiCheatRules.tooFast(60, Config.SprintSpeed, AC.SpeedTolerance, AC.SpeedSlack), "speed hack")
		check(
			AntiCheatRules.tooFast(30, Config.WalkSpeed, AC.SpeedTolerance, AC.SpeedSlack),
			"walking at sprint+ speed"
		)
		eq(AntiCheatRules.horizontalSpeed(a, b, 0), 0, "no time, no speed")
		check(AC.StrikesBeforeCorrect >= 2, "one bad window never corrects")
	end)

	test("noclip check only counts tall, solid, side-on walls", function()
		local h = Config.AntiCheat.NoclipMinWallHeight
		check(AntiCheatRules.isWall(true, true, 11, 0, 2, 4, h), "house wall")
		check(not AntiCheatRules.isWall(true, false, 11, 0, 2, 4, h), "open door (CanCollide off)")
		check(not AntiCheatRules.isWall(false, true, 11, 0, 2, 4, h), "loose part")
		check(not AntiCheatRules.isWall(true, true, 4, 0, 2, 4, h), "counter you can jump over")
		check(not AntiCheatRules.isWall(true, true, 6, 0, 2, 4, h), "fence you can jump over")
		check(not AntiCheatRules.isWall(true, true, 11, 0.9, 2, 4, h), "floor or roof")
		check(not AntiCheatRules.isWall(true, true, 11, 0, 0.1, 4, h), "touching at the start")
		check(h > 7.5, "higher than a jump")
	end)

	test("remote flood flags once per burst", function()
		local count, since, flagged = 0, 0, 0
		for i = 1, 100 do
			local over
			count, since, over = AntiCheatRules.floodStep(count, since, i * 0.005, 30)
			if over then
				flagged += 1
			end
		end
		eq(flagged, 1, "one flag for 100 calls in half a second")
		count, since = AntiCheatRules.floodStep(count, since, 5, 30)
		eq(count, 1, "window resets")
	end)

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.AntiCheatRules = AntiCheatRules
end
