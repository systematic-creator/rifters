-- Tests: OT-162 genre ambience keys (docs/audio-genres.md, OT-155)
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	local Sounds = _ExtractTestCtx.Sounds
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local test = _ExtractTestCtx.test

	print("genre ambience")

	-- The genre ambience keys from docs/audio-genres.md exist as silent placeholders. Every
	-- band below is the spec's suggested volume band; the entry must sit at its midpoint, keep
	-- the spec's category and playback, and carry no id until the lead wires one.
	test("OT-162 genre ambience keys are silent placeholders at their spec bands", function()
		type Spec = { lo: number, hi: number, category: string, looped: boolean }
		local spec: { [string]: Spec } = {
			horror_distant_bell = { lo = 0.06, hi = 0.11, category = "ambience", looped = false },
			horror_wood_creak = { lo = 0.06, hi = 0.12, category = "foley", looped = false },
			horror_radio_hum = { lo = 0.04, hi = 0.09, category = "ambience", looped = true },
			western_wind = { lo = 0.16, hi = 0.25, category = "ambience", looped = true },
			western_sign_creak = { lo = 0.07, hi = 0.13, category = "foley", looped = false },
			western_rail_clatter = { lo = 0.08, hi = 0.15, category = "foley", looped = false },
			western_harmonica = { lo = 0.04, hi = 0.09, category = "ambience", looped = false },
			postapoc_metal_wind = { lo = 0.14, hi = 0.23, category = "ambience", looped = true },
			postapoc_gantry_creak = { lo = 0.07, hi = 0.14, category = "foley", looped = false },
			postapoc_engine_tick = { lo = 0.04, hi = 0.10, category = "foley", looped = false },
			postapoc_distant_horn = { lo = 0.05, hi = 0.11, category = "ambience", looped = false },
			cartoon_xylophone_bed = { lo = 0.06, hi = 0.12, category = "ambience", looped = true },
			cartoon_rubber_squeak = { lo = 0.05, hi = 0.11, category = "foley", looped = false },
			cartoon_slide_whistle = { lo = 0.04, hi = 0.09, category = "ambience", looped = false },
			cartoon_music_box_fragment = { lo = 0.05, hi = 0.10, category = "ambience", looped = false },
			fantasy_tree_wind = { lo = 0.14, hi = 0.23, category = "ambience", looped = true },
			fantasy_arcane_hum = { lo = 0.04, hi = 0.09, category = "ambience", looped = true },
			fantasy_horn_call = { lo = 0.05, hi = 0.10, category = "ambience", looped = false },
			fantasy_distant_horn = { lo = 0.05, hi = 0.10, category = "ambience", looped = false },
			fantasy_bell = { lo = 0.06, hi = 0.11, category = "ambience", looped = false },
		}
		local count = 0
		for key, want in spec do
			count += 1
			local snd = Sounds[key]
			check(snd ~= nil, key .. ": missing OT-162 sound entry")
			eq(snd.id, nil, key .. ".id stays nil until a verified asset exists")
			eq(snd.category, want.category, key .. ".category matches audio-genres.md")
			eq(snd.looped, want.looped, key .. ".looped matches the spec's Loop or One-shot")
			check(#snd.use > 0, key .. ".use is written")
			local midpoint = (want.lo + want.hi) / 2
			check(math.abs(snd.volume - midpoint) < 0.001, `{key}.volume sits at the band midpoint`)
			check(snd.volume >= want.lo and snd.volume <= want.hi, key .. ".volume stays inside the spec band")
		end
		eq(count, 20, "every new genre ambience key from the spec is covered")
		-- The two withdrawn keys never come back.
		eq(Sounds.fantasy_lute_pluck, nil, "fantasy_lute_pluck stays withdrawn")
		eq(Sounds.fantasy_chimes, nil, "fantasy_chimes stays withdrawn")
	end)

	-- Adding keys must never renumber or retune a sound the game already plays.
	test("OT-162 does not disturb the existing entries", function()
		local existing = {
			town_ambience = 9112835836,
			town_day = 9112874053,
			wind = 9113286969,
			footsteps_soft = 9120062862,
			killer_footsteps = 9114523345,
			door_creak = 9114135682,
		}
		for key, id in existing do
			local snd = Sounds[key]
			check(snd ~= nil, key .. ": existing entry is still there")
			eq(snd.id, id, key .. ".id is unchanged")
		end
		eq(Sounds.town_ambience.volume, 0.35, "town_ambience keeps its tuning")
		eq(Sounds.wind.volume, 0.25, "wind keeps its tuning")
	end)
end
