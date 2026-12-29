--!strict
-- Tests: OT-343, the title unlock notice overflow line in shared/TitleNotice.luau:
-- one to three titles keep their exact lines, past three the first two titles are
-- named and the third line counts every title not named above it. Covered through
-- diff, observeSkills, observeCharacter and the combined observe, including when
-- one side alone overflows, and Popups Off still shows nothing.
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

	print("ot-343 title notice overflow")

	local function allSkills(level: number): { [string]: number }
		local out: { [string]: number } = {}
		for _, id in SkillLevels.Ids do
			out[id] = level
		end
		return out
	end

	local function expectLines(lines: any, expected: { string }, label: string)
		check(lines ~= nil, label .. ": lines shown")
		eq(#lines, #expected, label .. ": line count")
		eq(#lines, math.min(#expected, TitleNotice.MaxLines), label .. ": within the line cap")
		for i, want in expected do
			eq(lines[i], want, label .. ": line " .. i)
		end
	end

	ctx.test("ot-343: diff names one and three titles exactly, with no overflow line", function()
		local one, oneLines = TitleNotice.diff({ combat = 19 }, nil, { combat = 20 }, nil)
		eq(#one, 1, "one title")
		expectLines(oneLines, { "Title unlocked: Brawler" }, "diff one")

		local three, threeLines =
			TitleNotice.diff(allSkills(1), nil, { combat = 20, salvaging = 20, foraging = 20 }, nil)
		eq(#three, 3, "three titles")
		expectLines(threeLines, {
			"Title unlocked: Brawler",
			"Title unlocked: Scrapper",
			"Title unlocked: Pathfinder",
		}, "diff three")
	end)

	ctx.test("ot-343: diff counts four and more titles on the third line", function()
		local four, fourLines = TitleNotice.diff(allSkills(1), nil, { combat = 50, salvaging = 20, foraging = 20 }, nil)
		eq(#four, 4, "four titles")
		expectLines(fourLines, {
			"Title unlocked: Brawler",
			"Title unlocked: Rift Champion",
			"+2 more titles unlocked",
		}, "diff four")

		local many, manyLines = TitleNotice.diff(allSkills(1), nil, allSkills(50), nil)
		eq(#many, 14, "every skill title at the cap")
		expectLines(manyLines, {
			"Title unlocked: Brawler",
			"Title unlocked: Rift Champion",
			"+12 more titles unlocked",
		}, "diff many")
	end)

	ctx.test("ot-343: observeSkills keeps one and three exact and counts four and more", function()
		local oneState = TitleNotice.newState()
		local _, oneBase = TitleNotice.observeSkills(oneState, { combat = 19 }, "Full")
		eq(oneBase, nil, "one: baseline")
		local _, oneLines = TitleNotice.observeSkills(oneState, { combat = 20 }, "Full")
		expectLines(oneLines, { "Title unlocked: Brawler" }, "observeSkills one")

		local threeState = TitleNotice.newState()
		local _, threeBase = TitleNotice.observeSkills(threeState, allSkills(1), "Full")
		eq(threeBase, nil, "three: baseline")
		local _, threeLines =
			TitleNotice.observeSkills(threeState, { combat = 20, salvaging = 20, foraging = 20 }, "Full")
		expectLines(threeLines, {
			"Title unlocked: Brawler",
			"Title unlocked: Scrapper",
			"Title unlocked: Pathfinder",
		}, "observeSkills three")

		local fourState = TitleNotice.newState()
		local _, fourBase = TitleNotice.observeSkills(fourState, allSkills(1), "Full")
		eq(fourBase, nil, "four: baseline")
		local _, fourLines =
			TitleNotice.observeSkills(fourState, { combat = 50, salvaging = 20, foraging = 20 }, "Full")
		expectLines(fourLines, {
			"Title unlocked: Brawler",
			"Title unlocked: Rift Champion",
			"+2 more titles unlocked",
		}, "observeSkills four")

		local manyState = TitleNotice.newState()
		local _, manyBase = TitleNotice.observeSkills(manyState, allSkills(1), "Full")
		eq(manyBase, nil, "many: baseline")
		local _, manyLines = TitleNotice.observeSkills(manyState, allSkills(50), "Full")
		expectLines(manyLines, {
			"Title unlocked: Brawler",
			"Title unlocked: Rift Champion",
			"+12 more titles unlocked",
		}, "observeSkills many")
		local _, again = TitleNotice.observeSkills(manyState, allSkills(50), "Full")
		eq(again, nil, "overflow titles are still shown only once")
	end)

	ctx.test("ot-343: observeCharacter keeps one and three exact and counts four", function()
		local oneState = TitleNotice.newState()
		local _, oneBase = TitleNotice.observeCharacter(oneState, { level = 14 }, "Full")
		eq(oneBase, nil, "one: baseline")
		local _, oneLines = TitleNotice.observeCharacter(oneState, { level = 15 }, "Full")
		expectLines(oneLines, { "Title unlocked: Seasoned Rifter" }, "observeCharacter one")

		local threeState = TitleNotice.newState()
		local _, threeBase = TitleNotice.observeCharacter(threeState, { level = 1 }, "Full")
		eq(threeBase, nil, "three: baseline")
		local _, threeLines = TitleNotice.observeCharacter(threeState, { level = 50 }, "Full")
		expectLines(threeLines, {
			"Title unlocked: Seasoned Rifter",
			"Title unlocked: Veteran Rifter",
			"Title unlocked: Realm Warden",
		}, "observeCharacter three")

		-- A first real read always baselines Fresh Rifter, so four new character
		-- titles at once need a state whose character baseline is already spent.
		local fourState = TitleNotice.newState()
		fourState.characterSeen = true
		local _, fourLines = TitleNotice.observeCharacter(fourState, { level = 50 }, "Full")
		expectLines(fourLines, {
			"Title unlocked: Fresh Rifter",
			"Title unlocked: Seasoned Rifter",
			"+2 more titles unlocked",
		}, "observeCharacter four")
	end)

	ctx.test("ot-343: combined observe counts skill and character titles together", function()
		local oneState, oneBase = TitleNotice.observe(nil, { combat = 19 }, 14, "Full")
		eq(oneBase, nil, "one: baseline")
		local _, oneLines = TitleNotice.observe(oneState, { combat = 20 }, 14, "Full")
		expectLines(oneLines, { "Title unlocked: Brawler" }, "observe one")

		local threeState, threeBase = TitleNotice.observe(nil, allSkills(1), 1, "Full")
		eq(threeBase, nil, "three: baseline")
		local _, threeLines = TitleNotice.observe(threeState, { combat = 20, salvaging = 20, foraging = 20 }, 1, "Full")
		expectLines(threeLines, {
			"Title unlocked: Brawler",
			"Title unlocked: Scrapper",
			"Title unlocked: Pathfinder",
		}, "observe three")

		-- Two titles a side: neither side overflows alone, the total does.
		local fourState, fourBase = TitleNotice.observe(nil, allSkills(1), 1, "Full")
		eq(fourBase, nil, "four: baseline")
		local _, fourLines = TitleNotice.observe(fourState, { combat = 20, salvaging = 20 }, 30, "Full")
		expectLines(fourLines, {
			"Title unlocked: Brawler",
			"Title unlocked: Scrapper",
			"+2 more titles unlocked",
		}, "observe four across both sides")

		-- The skill side alone overflows, and the character title still counts.
		local skillState, skillBase = TitleNotice.observe(nil, allSkills(1), 1, "Full")
		eq(skillBase, nil, "skill overflow: baseline")
		local _, skillLines =
			TitleNotice.observe(skillState, { combat = 50, salvaging = 20, foraging = 20 }, 15, "Full")
		expectLines(skillLines, {
			"Title unlocked: Brawler",
			"Title unlocked: Rift Champion",
			"+3 more titles unlocked",
		}, "observe skill overflow plus character")

		-- One skill title plus the three remaining character titles.
		local charState, charBase = TitleNotice.observe(nil, allSkills(1), 1, "Full")
		eq(charBase, nil, "character side: baseline")
		local _, charLines = TitleNotice.observe(charState, { combat = 20 }, 50, "Full")
		expectLines(charLines, {
			"Title unlocked: Brawler",
			"Title unlocked: Seasoned Rifter",
			"+2 more titles unlocked",
		}, "observe character titles past the cap")

		local manyState, manyBase = TitleNotice.observe(nil, allSkills(1), 1, "Full")
		eq(manyBase, nil, "many: baseline")
		local _, manyLines = TitleNotice.observe(manyState, allSkills(50), 50, "Full")
		expectLines(manyLines, {
			"Title unlocked: Brawler",
			"Title unlocked: Rift Champion",
			"+15 more titles unlocked",
		}, "observe many across both sides")
	end)

	ctx.test("ot-343: Popups Off still shows nothing and never replays overflow titles", function()
		local skillState = TitleNotice.newState()
		local _, skillBase = TitleNotice.observeSkills(skillState, allSkills(1), "Off")
		eq(skillBase, nil, "skills: baseline")
		local _, skillMuted = TitleNotice.observeSkills(skillState, allSkills(50), "Off")
		eq(skillMuted, nil, "observeSkills Off shows nothing")
		local _, skillReplay = TitleNotice.observeSkills(skillState, allSkills(50), "Full")
		eq(skillReplay, nil, "observeSkills Off titles never replay")

		local charState = TitleNotice.newState()
		local _, charBase = TitleNotice.observeCharacter(charState, { level = 1 }, "Off")
		eq(charBase, nil, "character: baseline")
		local _, charMuted = TitleNotice.observeCharacter(charState, { level = 50 }, "Off")
		eq(charMuted, nil, "observeCharacter Off shows nothing")
		local _, charReplay = TitleNotice.observeCharacter(charState, { level = 50 }, "Full")
		eq(charReplay, nil, "observeCharacter Off titles never replay")

		local bothState, bothBase = TitleNotice.observe(nil, allSkills(1), 1, "Off")
		eq(bothBase, nil, "combined: baseline")
		local _, bothMuted = TitleNotice.observe(bothState, allSkills(50), 50, "Off")
		eq(bothMuted, nil, "observe Off shows nothing")
		local _, bothReplay = TitleNotice.observe(bothState, allSkills(50), 50, "Full")
		eq(bothReplay, nil, "observe Off titles never replay")
	end)
end
