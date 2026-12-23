-- Tests: OT-291 (D169, D170), persistent skills: a slow XP curve per skill, unlock tables
-- (Stealth's quieter steps, silent searches and rare caches), titles at skill and character
-- milestones, and the optional Stash `skills` block (older profiles load with it empty).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local Config = _ExtractTestCtx.Config
	local ItemDb = _ExtractTestCtx.ItemDb
	local SHARED = _ExtractTestCtx.SHARED
	local Stash = _ExtractTestCtx.Stash
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-291 persistent skills")

	local S = loadModule(SHARED .. "SkillLevels.luau")
	local T = loadModule(SHARED .. "Titles.luau")

	test("ot-291: six skills with player-facing names, stealth among them", function()
		eq(#S.Ids, 6, "six skills")
		for _, id in { "combat", "salvaging", "foraging", "smithing", "alchemy", "stealth" } do
			check(S.isSkill(id), id .. " is a skill")
			check(type(S.Names[id]) == "string" and #S.Names[id] > 0, id .. " has a name")
			check(S.Unlocks[id] ~= nil, id .. " has an unlock table")
		end
		check(not S.isSkill("mining"), "unknown id")
		check(not S.isSkill(5), "not a string")
	end)

	test("ot-291: the curve rises steeply and level() inverts total()", function()
		eq(S.total(1), 0, "level 1 is free")
		eq(S.level(0), 1, "no xp: level 1")
		eq(S.level(-5), 1, "negative: level 1")
		eq(S.level(0 / 0), 1, "NaN: level 1")
		local prevStep = 0
		for level = 2, S.Cap do
			local step = S.total(level) - S.total(level - 1)
			check(step > prevStep, "each level costs more than the last (" .. level .. ")")
			prevStep = step
			eq(S.level(S.total(level)), level, "exactly the total reaches level " .. level)
			eq(S.level(S.total(level) - 1), level - 1, "one short stays at " .. (level - 1))
		end
		eq(S.level(1e12), S.Cap, "never past the cap")
		eq(S.MaxXp, S.total(S.Cap), "MaxXp is the cap total")
		eq(S.progress(S.MaxXp), 1, "full at the cap")
		local mid = (S.total(10) + S.total(11)) / 2
		check(math.abs(S.progress(mid) - 0.5) < 1e-9, "halfway through level 10")
	end)

	test("ot-291: skills are slow: early levels in a session, the cap takes weeks", function()
		local perHour = S.PlannedXpPerHour
		check(S.total(5) / perHour < 1, "level 5 inside an hour")
		check(S.total(20) / perHour < 15, "level 20 in a couple of weeks of evenings")
		local capHours = S.MaxXp / perHour
		-- two hours a day on one skill: the cap is weeks away, not days
		check(capHours / 2 >= 21, "the cap takes at least three weeks at two hours a day")
		-- the last ten levels cost more than the first forty
		check(S.MaxXp - S.total(40) > S.total(40), "the top is where the time goes")
	end)

	test("ot-291: unlock tables gate gear tiers, recipes and the stealth path", function()
		for _, id in S.Ids do
			local last = 0
			for _, u in S.Unlocks[id] do
				check(u.level > last and u.level <= S.Cap, id .. " unlocks in level order within the cap")
				last = u.level
				check(type(u.name) == "string" and #u.name > 0, "named")
				check(u.kind == "gear_tier" or u.kind == "recipe" or u.kind == "stealth", "known kind")
			end
		end
		local tiers = {}
		for _, u in S.Unlocks.combat do
			table.insert(tiers, u.value)
		end
		-- OT-296 (D174): Uncommon at 15 and Rare at 35; Epic 60 and Legendary 85 sit above the cap
		eq(table.concat(tiers, ","), "2,3", "combat opens the Uncommon and Rare rungs")
		eq(#S.unlocked("combat", 0), 0, "nothing at level 1")
		eq(#S.unlocked("combat", S.total(20)), 1, "Uncommon at level 20")
		eq(S.nextUnlock("combat", S.total(20)).id, "combat_gear_3", "Rare is next")
		eq(S.nextUnlock("combat", S.MaxXp), nil, "nothing after the cap")
		eq(#S.unlocked("mining", 1e9), 0, "unknown skill: none")

		local seen = {}
		for _, u in S.Unlocks.stealth do
			eq(u.kind, "stealth", "stealth unlocks are stealth kind")
			seen[u.id] = u
		end
		check(seen.stealth_quiet_steps_1 and seen.stealth_quiet_steps_2, "quieter footsteps")
		check(seen.stealth_silent_search_1 and seen.stealth_silent_search_2, "faster silent searches")
		check(seen.stealth_rare_cache ~= nil, "bonus rare-cache loot at a milestone")
		check(seen.stealth_rare_cache.value <= 0.1, "a small bonus")

		local levels = S.levels({ combat = S.total(12), stealth = "lots" })
		eq(levels.combat, 12, "levels from xp")
		eq(levels.stealth, 1, "bad xp is level 1")
		eq(levels.alchemy, 1, "missing skill is level 1")
	end)

	test("ot-291: titles unlock at skill and character milestones", function()
		local ids = {}
		for _, title in T.List do
			check(ids[title.id] == nil, "unique id " .. title.id)
			ids[title.id] = true
			check(type(title.name) == "string" and #title.name > 0, "player-facing name")
			local r = title.requires
			check(r.character or r.all or S.isSkill(r.skill), title.id .. " requires a known skill or level")
			check(r.level >= 1 and r.level <= S.Cap, "within the caps")
		end
		check(T.get("unseen") ~= nil, "a stealth title")
		eq(T.get("nope"), nil, "unknown title")

		local fresh = T.unlocked(S.levels({}), 1)
		eq(#fresh, 1, "a new Rifter has one title")
		eq(fresh[1].id, "fresh_rifter", "the starter title")

		local levels = S.levels({ combat = S.total(20), stealth = S.MaxXp })
		local got = {}
		for _, title in T.unlocked(levels, 30) do
			got[title.id] = true
		end
		check(got.veteran_rifter and not got.realm_warden, "character level 30")
		check(got.brawler and not got.rift_champion, "combat 20")
		check(got.quiet_step and got.unseen, "stealth capped")
		check(not got.jack_of_trades, "not every skill at 20")

		local all = {}
		for _, id in S.Ids do
			all[id] = S.MaxXp
		end
		eq(#T.unlocked(S.levels(all), 50), #T.List, "everything maxed: every title")
	end)

	test("ot-291: Stash keeps an optional skills block; older profiles load empty", function()
		eq(next(Stash.defaultProfile(Config).skills), nil, "a new profile starts with no skill xp")

		-- an older profile (no skills block) keeps everything and gets {}
		local old = Stash.defaultProfile(Config)
		old.coins = 777
		old.xp = 4321
		old.skills = nil
		old.version = 7
		local loaded = Stash.sanitize(old, ItemDb, Config)
		eq(next(loaded.skills), nil, "skills empty")
		eq(loaded.coins, 777, "coins kept")
		eq(loaded.xp, 4321, "character xp kept")
		eq(loaded.version, Stash.Version, "migrated to the current version")

		-- a stored block round-trips, and junk is cleaned
		local p = Stash.defaultProfile(Config)
		p.skills = {
			combat = 1200.7,
			stealth = S.MaxXp,
			future_skill = 50, -- a skill from a newer build is kept, not lost
			salvaging = -40,
			alchemy = 0 / 0,
			foraging = "999",
			["Bad Id"] = 10,
			[3] = 10,
			smithing = 1e15,
		}
		local again = Stash.sanitize(Stash.sanitize(p, ItemDb, Config), ItemDb, Config)
		eq(again.skills.combat, 1200, "whole xp")
		eq(again.skills.stealth, S.MaxXp, "kept")
		eq(again.skills.future_skill, 50, "unknown well-formed id kept")
		eq(again.skills.salvaging, 0, "negative clamped")
		eq(again.skills.alchemy, nil, "NaN dropped")
		eq(again.skills.foraging, nil, "string dropped")
		eq(again.skills["Bad Id"], nil, "bad id dropped")
		eq(again.skills[3], nil, "number key dropped")
		eq(again.skills.smithing, Stash.MaxSkillXp, "huge clamped")
		eq(Stash.sanitize({ skills = "x" }, ItemDb, Config).skills.combat, nil, "a hostile block is {}")

		local many = {}
		for i = 1, 100 do
			many["s" .. i] = i
		end
		local n = 0
		for _ in Stash.cleanSkills(many) do
			n += 1
		end
		eq(n, Stash.MaxSkills, "bounded")
	end)

	test("ot-291: skills are never bought and never feed faction CP; copy says Rifters", function()
		for _, file in { "SkillLevels.luau", "Titles.luau" } do
			local src = fs.readFile(SHARED .. file)
			local code = src:gsub("%-%-[^\n]*", "")
			for _, banned in { "Robux", "price", "cost", "MarketplaceService", "DevProduct", "addCp", "Faction" } do
				check(not code:find(banned, 1, true), file .. " has no " .. banned)
			end
			check(not src:find("Coins", 1, true), file .. " says Credits, not Coins")
		end
		local names = {}
		for _, title in T.List do
			table.insert(names, title.name)
		end
		local joined = table.concat(names, " ")
		check(joined:find("Rifter", 1, true) ~= nil, "titles say Rifter")
		check(joined:find("Realm", 1, true) ~= nil, "titles say Realm")
		check(not joined:lower():find("player", 1, true), "no 'player' in titles")
	end)
end
