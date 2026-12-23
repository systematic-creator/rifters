-- Tests: sounds
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Sounds = _ExtractTestCtx.Sounds
	local check = _ExtractTestCtx.check
	local test = _ExtractTestCtx.test

	print("sounds")

	test("every sound has a verified-looking entry and a unique id", function()
		local seen = {}
		for name, snd in Sounds do
			check(type(snd.name) == "string" and #snd.name > 0, name .. ".name")
			check(type(snd.volume) == "number" and snd.volume > 0 and snd.volume <= 1, name .. ".volume 0-1")
			check(type(snd.looped) == "boolean", name .. ".looped")
			if snd.id ~= nil then
				check(type(snd.id) == "number" and snd.id > 0 and snd.id % 1 == 0, name .. ".id positive integer")
				check(not seen[snd.id], name .. ": duplicate id")
				seen[snd.id] = true
			end
		end
		for _, needed in
			{
				"town_ambience",
				"wind",
				"door_creak",
				"chase_stinger",
				"clown_laugh",
				"doll_music_box",
				"weapon_swing",
				"weapon_hit",
				"pickup",
				"extract_beep",
			}
		do
			check(Sounds[needed] ~= nil, "missing sound " .. needed)
		end
	end)
end
