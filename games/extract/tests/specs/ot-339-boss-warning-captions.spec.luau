-- Tests: OT-339 raid subtitles caption boss blink, trap arming and Shade flicker warnings
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	local SHARED = _ExtractTestCtx.SHARED
	local Sounds = _ExtractTestCtx.Sounds
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	local Captions = loadModule(SHARED .. "Captions.luau")
	local NEW_CUES = {
		bride_blink = "[Shimmer] Phantom Bride blink",
		trap_arm = "[Click] A trap is armed nearby",
		shade_flicker = "[Flicker] The Shade noticed a light",
	}
	local NEW_KEYS = { "bride_blink", "trap_arm", "shade_flicker" }

	test("OT-339 boss warning captions: each new cue has its text, length and duration", function()
		for _, key in NEW_KEYS do
			local want = NEW_CUES[key]
			eq(Captions.line(key), want, key)
			local cue = Captions.Cues[key]
			check(cue ~= nil, key .. " has a cue")
			eq(cue.text, want, key .. " cue text")
			check(#want <= Captions.MaxChars, key .. " fits within MaxChars")
			check(#cue.text <= Captions.MaxChars, key .. " cue fits within MaxChars")
			eq(cue.seconds, 2, key .. " cue lasts 2 seconds")
			eq(Captions.seconds(key), 2, key .. " lasts 2 seconds")
			local secs = Captions.seconds(key)
			check(secs >= 1.5 and secs <= 2.5, key .. " shows 1.5 to 2.5 seconds")
		end
	end)

	test("OT-339 boss warning captions: each new key exists in Sounds with an id", function()
		for _, key in NEW_KEYS do
			local sound = Sounds[key]
			check(sound ~= nil, key .. " exists in Sounds")
			check(sound ~= nil and sound.id ~= nil, key .. " has an uploaded id")
			check(sound ~= nil and type(sound.id) == "number", key .. " id is a number")
		end
	end)

	test("OT-339 boss warning captions: Captions.push shows each new cue", function()
		for _, key in NEW_KEYS do
			local showing = Captions.push(nil, key, 10)
			check(showing ~= nil, key .. " shows a caption")
			eq(Captions.visible(showing, 10.5), NEW_CUES[key], key .. " is visible")
			eq(Captions.visible(showing, 12), "", key .. " clears after 2 seconds")
		end
	end)

	test("OT-339 boss warning captions: existing chase and trap_snap captions are unchanged", function()
		for _, key in
			{
				"chase_stinger",
				"chase_butcher",
				"chase_calliope",
				"chase_music_box",
				"chase_slasher",
				"chase_choir",
				"chase_hum",
				"chase_drums",
			}
		do
			eq(Captions.line(key), "[Chase] Something is after you", key)
			eq(Captions.seconds(key), 2.5, key .. " duration unchanged")
		end
		eq(Captions.line("trap_snap"), "[Snap] A trap closes nearby", "trap_snap")
		eq(Captions.seconds("trap_snap"), 2, "trap_snap duration unchanged")
		local showing = Captions.push(nil, "trap_snap", 20)
		eq(Captions.visible(showing, 20.5), "[Snap] A trap closes nearby", "trap_snap still shows")
	end)
end
