--!strict
-- Tests: OT-317 (D169 follow-up to OT-291), the title unlock notice rules in
-- shared/TitleNotice.luau: the first read only records a baseline, a skill reaching 20,
-- an every-skill title, a character level title from HubState, several titles at once
-- capped to a few lines, and malformed attributes that never error.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local SkillLevels = ctx.loadModule(ctx.SHARED .. "SkillLevels.luau")
	local Titles = ctx.loadModule(ctx.SHARED .. "Titles.luau")
	local deps = { SkillLevels = SkillLevels, Titles = Titles }
	local TitleNotice = ctx.loadModule(ctx.SHARED .. "TitleNotice.luau", {
		script = { Parent = deps },
		require = function(module: any)
			return module
		end,
	})
	local eq = ctx.eq
	local check = ctx.check

	print("ot-317 title unlock notice")

	local function allSkills(level: number): { [string]: number }
		local out: { [string]: number } = {}
		for _, id in SkillLevels.Ids do
			out[id] = level
		end
		return out
	end

	ctx.test("ot-317: the first read records unlocked titles and shows nothing", function()
		-- Even titles already earned before joining are baselined, not shown.
		local state, lines = TitleNotice.observe(nil, { combat = 20, stealth = 50 }, 30, "Full")
		eq(lines, nil, "first combined read shows nothing")
		local _, again = TitleNotice.observe(state, { combat = 20, stealth = 50 }, 30, "Full")
		eq(again, nil, "unchanged levels show nothing")

		local fresh = TitleNotice.newState()
		local _, skillLines = TitleNotice.observeSkills(fresh, { combat = 50 }, "Full")
		eq(skillLines, nil, "first skill read shows nothing")
		local _, hubLines = TitleNotice.observeCharacter(fresh, { level = 50 }, "Full")
		eq(hubLines, nil, "first HubState shows nothing")
	end)

	ctx.test("ot-317: a skill reaching 20 shows its title once", function()
		local state, baseline = TitleNotice.observeSkills(TitleNotice.newState(), { combat = 19 }, "Full")
		eq(baseline, nil, "baseline")
		local _, lines = TitleNotice.observeSkills(state, { combat = 20 }, "Full")
		eq(#lines, 1, "one line")
		eq(lines[1], "Title unlocked: Brawler", "notice text")
		local _, repeatLines = TitleNotice.observeSkills(state, { combat = 20 }, "Full")
		eq(repeatLines, nil, "shown once only")

		local titles, diffLines = TitleNotice.diff({ combat = 19 }, nil, { combat = 20 }, nil)
		eq(#titles, 1, "diff returns the title")
		eq(titles[1].id, "brawler", "diff title id")
		eq(diffLines[1], "Title unlocked: Brawler", "diff notice text")
	end)

	ctx.test("ot-317: an every skill title unlocks when the last skill reaches 20", function()
		local almost = allSkills(20)
		almost.stealth = 19
		local state, baseline = TitleNotice.observeSkills(TitleNotice.newState(), almost, "Full")
		eq(baseline, nil, "baseline")
		local _, lines = TitleNotice.observeSkills(state, allSkills(20), "Full")
		eq(#lines, 2, "the skill title and the every-skill title")
		eq(lines[1], "Title unlocked: Quiet Step", "last skill title first in list order")
		eq(lines[2], "Title unlocked: Jack of All Trades", "every skill at 20")

		local titles = TitleNotice.diff(almost, nil, allSkills(20), nil)
		eq(titles[#titles].id, "jack_of_trades", "diff ends with the every-skill title")
	end)

	ctx.test("ot-317: a character level title shows in the hub, and a raid skips it", function()
		local state, baseline = TitleNotice.observeCharacter(TitleNotice.newState(), { level = 14 }, "Full")
		eq(baseline, nil, "first HubState shows nothing")
		local _, lines = TitleNotice.observeCharacter(state, { level = 15 }, "Full")
		eq(#lines, 1, "one line")
		eq(lines[1], "Title unlocked: Seasoned Rifter", "character level 15")
		local _, repeatLines = TitleNotice.observeCharacter(state, { level = 15 }, "Full")
		eq(repeatLines, nil, "shown once only")

		-- No character level in a raid: skill titles still work, character titles do not.
		eq(#TitleNotice.unlockedFor({ combat = 20 }, nil), 1, "only the skill title without a character level")
		eq(TitleNotice.unlockedFor({ combat = 20 }, nil)[1].id, "brawler", "no Fresh Rifter in a raid")
		local raid, raidBase = TitleNotice.observe(nil, { combat = 19 }, nil, "Full")
		eq(raidBase, nil, "raid baseline")
		local _, raidLines = TitleNotice.observe(raid, { combat = 20 }, nil, "Full")
		eq(raidLines[1], "Title unlocked: Brawler", "skill title still shows in a raid")
	end)

	ctx.test("ot-317: several titles at once are capped to a few lines", function()
		local state, baseline = TitleNotice.observeSkills(TitleNotice.newState(), allSkills(1), "Full")
		eq(baseline, nil, "baseline")
		local jumped = { combat = 50, salvaging = 20, foraging = 20 }
		local titles, diffLines = TitleNotice.diff(allSkills(1), nil, jumped, nil)
		eq(#titles, 4, "four titles unlocked at once")
		eq(#diffLines, TitleNotice.MaxLines, "diff lines capped")
		local _, lines = TitleNotice.observeSkills(state, jumped, "Full")
		eq(#lines, TitleNotice.MaxLines, "at most a few lines at once")
		check(TitleNotice.MaxLines >= 1 and TitleNotice.MaxLines <= 3, "a few lines, never a wall")
		eq(lines[1], "Title unlocked: Brawler", "list order kept")
	end)

	ctx.test("ot-317: malformed attributes count as level 1 or are ignored, never an error", function()
		local skills = TitleNotice.skillsFrom({
			combat = "20",
			salvaging = 0 / 0,
			foraging = {},
			smithing = -5,
			alchemy = math.huge,
			stealth = 20.9,
		})
		eq(skills.combat, 1, "a string level counts as 1")
		eq(skills.salvaging, 1, "NaN counts as 1")
		eq(skills.foraging, 1, "a table counts as 1")
		eq(skills.smithing, 1, "a negative level clamps to 1")
		eq(skills.alchemy, 1, "an infinite level counts as 1")
		eq(skills.stealth, 20, "a fractional level floors")
		eq(TitleNotice.skillsFrom(nil).combat, 1, "missing skills are level 1")
		eq(TitleNotice.skillsFrom("bad").stealth, 1, "a non-table is level 1")
		eq(TitleNotice.skillsFrom({ SkillLevel_combat = 20 }).combat, 20, "attribute names are read too")

		eq(TitleNotice.cleanCharacterLevel(nil), nil, "missing character level ignored")
		eq(TitleNotice.cleanCharacterLevel("15"), nil, "a string character level ignored")
		eq(TitleNotice.cleanCharacterLevel({}), nil, "a HubState without a level ignored")
		eq(TitleNotice.cleanCharacterLevel({ level = "15" }), nil, "a malformed HubState level ignored")
		eq(TitleNotice.cleanCharacterLevel({ level = 0 / 0 }), nil, "NaN character level ignored")
		eq(TitleNotice.cleanCharacterLevel({ level = 0 }), nil, "level 0 ignored")
		eq(TitleNotice.cleanCharacterLevel({ level = 101 }), nil, "past the cap ignored")
		eq(TitleNotice.cleanCharacterLevel({ level = 15.9 }), 15, "a fractional HubState level floors")

		-- A malformed HubState does not spend the first-read baseline.
		local state, ignored = TitleNotice.observeCharacter(TitleNotice.newState(), { level = "bad" }, "Full")
		eq(ignored, nil, "malformed HubState shows nothing")
		local _, firstReal = TitleNotice.observeCharacter(state, { level = 30 }, "Full")
		eq(firstReal, nil, "the first real HubState is still the baseline")
		local _, after = TitleNotice.observeCharacter(state, { level = 50 }, "Full")
		eq(after[1], "Title unlocked: Realm Warden", "a later rise still shows")

		-- Malformed skill values never unlock and never error.
		local skillState, base = TitleNotice.observeSkills(TitleNotice.newState(), { combat = "bad" }, "Full")
		eq(base, nil, "malformed baseline")
		local _, badLines = TitleNotice.observeSkills(skillState, { combat = "20" }, "Full")
		eq(badLines, nil, "a string 20 unlocks nothing")
		local _, goodLines = TitleNotice.observeSkills(skillState, { combat = 20 }, "Full")
		eq(goodLines[1], "Title unlocked: Brawler", "the real level 20 shows")
	end)

	ctx.test("ot-317: Popups Off hides and records, Reduced shows for less time", function()
		eq(TitleNotice.durationFor("Off"), 0, "Off hides the notice")
		check(
			TitleNotice.durationFor("Reduced") > 0
				and TitleNotice.durationFor("Reduced") < TitleNotice.durationFor("Full"),
			"Reduced shows it shorter"
		)
		check(
			TitleNotice.durationFor("Full") >= 2 and TitleNotice.durationFor("Full") <= 3,
			"Full shows for about 2 to 3 seconds"
		)
		eq(TitleNotice.durationFor("anything"), TitleNotice.durationFor("Full"), "unknown mode is Full")

		local state, baseline = TitleNotice.observeSkills(TitleNotice.newState(), { combat = 19 }, "Off")
		eq(baseline, nil, "baseline")
		local _, muted = TitleNotice.observeSkills(state, { combat = 20 }, "Off")
		eq(muted, nil, "Off shows nothing")
		local _, replay = TitleNotice.observeSkills(state, { combat = 20 }, "Full")
		eq(replay, nil, "turning popups back on never replays it")
		local _, reduced = TitleNotice.observeSkills(state, { combat = 50 }, "Reduced")
		eq(reduced[1], "Title unlocked: Rift Champion", "Reduced still shows new titles")
	end)

	ctx.test("ot-317: the boot script only watches attributes and HubState and sends nothing", function()
		local src = ctx.fs.readFile(ctx.GAME .. "/shared/src/client/TitleNoticeBoot.client.luau")
		check(src:find("SkillLevel_", 1, true) ~= nil, "watches the skill level attributes")
		check(src:find("GetAttributeChangedSignal", 1, true) ~= nil, "attribute changes drive it")
		check(src:find("HubState", 1, true) ~= nil, "watches HubState")
		check(src:find("Device.onChange", 1, true) ~= nil, "follows Device changes")
		check(src:find("observeSkills", 1, true) ~= nil, "uses the pure skill step")
		check(src:find("observeCharacter", 1, true) ~= nil, "uses the pure character step")
		check(not src:find("FireServer", 1, true), "sends no remotes")
		check(not src:find("SetAttribute", 1, true), "writes no attributes")
	end)
end
