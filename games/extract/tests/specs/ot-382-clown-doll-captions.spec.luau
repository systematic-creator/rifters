-- Tests: OT-382 raid subtitles caption the Clown's laugh and the Killer Doll's music box.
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
		clown_laugh = "[Laugh] A clown's laugh reveals you",
		doll_music_box = "[Music] A music box plays nearby",
	}
	local NEW_KEYS = { "clown_laugh", "doll_music_box" }

	test("OT-382 clown and doll captions: each new cue has its text, length and duration", function()
		for _, key in NEW_KEYS do
			local want = NEW_CUES[key]
			local cue = Captions.Cues[key]
			check(cue ~= nil, key .. " has a cue")
			eq(Captions.line(key), want, key)
			eq(cue.text, want, key .. " cue text")
			check(#cue.text <= Captions.MaxChars, key .. " fits within MaxChars")
			eq(cue.seconds, 2, key .. " cue lasts 2 seconds")
			local secs = Captions.seconds(key)
			check(secs >= 1.5 and secs <= 2.5, key .. " shows 1.5 to 2.5 seconds")
		end
	end)

	test("OT-382 clown and doll captions: each new key exists in Sounds with an id", function()
		for _, key in NEW_KEYS do
			local sound = Sounds[key]
			check(sound ~= nil, key .. " exists in Sounds")
			check(sound ~= nil and type(sound.id) == "number", key .. " has an uploaded id")
		end
	end)

	test("OT-382 clown and doll captions: Captions.push shows each new cue", function()
		for _, key in NEW_KEYS do
			local showing = Captions.push(nil, key, 10)
			check(showing ~= nil, key .. " shows a caption")
			eq(Captions.visible(showing, 10.5), NEW_CUES[key], key .. " is visible")
			eq(Captions.visible(showing, 12), "", key .. " clears after 2 seconds")
		end
		-- the doll's tell is its own line, separate from the doll's chase music
		eq(Captions.line("chase_music_box"), "[Chase] Something is after you", "the chase music box is unchanged")
	end)

	test("OT-382 clown and doll captions: existing captions are unchanged", function()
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
		local unchanged = {
			bride_blink = "[Shimmer] Phantom Bride blink",
			trap_arm = "[Click] A trap is armed nearby",
			shade_flicker = "[Flicker] The Shade noticed a light",
			trap_snap = "[Snap] A trap closes nearby",
		}
		for key, text in unchanged do
			eq(Captions.line(key), text, key .. " text unchanged")
			eq(Captions.seconds(key), 2, key .. " duration unchanged")
		end
	end)
end
