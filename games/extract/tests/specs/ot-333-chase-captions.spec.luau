-- Tests: OT-333 raid subtitles caption each boss's own chase sound
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	local Captions = loadModule(SHARED .. "Captions.luau")
	local CHASE_KEYS = {
		"chase_butcher",
		"chase_calliope",
		"chase_music_box",
		"chase_slasher",
		"chase_choir",
		"chase_hum",
		"chase_drums",
	}

	test("OT-333 chase captions: each boss chase key returns the chase caption", function()
		for _, key in CHASE_KEYS do
			eq(Captions.line(key), "[Chase] Something is after you", key)
			local secs = Captions.seconds(key)
			check(secs >= 1.5 and secs <= 2.5, key .. " shows 1.5 to 2.5 seconds")
		end
	end)

	test("OT-333 chase captions: chase_stinger still returns the same line", function()
		eq(Captions.line("chase_stinger"), "[Chase] Something is after you", "chase_stinger")
		local secs = Captions.seconds("chase_stinger")
		check(secs >= 1.5 and secs <= 2.5, "chase_stinger shows 1.5 to 2.5 seconds")
	end)
end
