-- Tests: OT-510 weekly FP cap wiring (spec 07 section 3, D209, D292, D345).
-- Every FP source but the Convergence reward counts through FactionWeeklyCap: faction sales,
-- faction quests, contracts and knockdown pots. Loaded by games/extract/tests/run.luau.
-- Do not run this file directly.
return function(ctx)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local fs = ctx.fs
	local Config = ctx.Config
	local ItemDb = ctx.ItemDb
	local MapList = ctx.MapList
	local Stash = ctx.Stash
	local SHARED = ctx.SHARED
	local Faction = ctx.loadModule(SHARED .. "Faction.luau")
	local Quests = ctx.loadModule(SHARED .. "Quests/init.luau")
	local Cap = ctx.loadModule(SHARED .. "FactionWeeklyCap.luau")
	local horror = ctx.loadModule(SHARED .. "Factions/horror.luau")
	local western = ctx.loadModule(SHARED .. "Factions/western.luau")
	-- Stash with the weekly cap module supplied the way Roblox requires it
	local deps510 = table.clone(ctx.stashDeps)
	deps510.FactionWeeklyCap = Cap
	local Stash510 = ctx.loadModule(SHARED .. "Stash.luau", {
		script = {
			Parent = {
				Config = "Config",
				ItemDb = "ItemDb",
				Weapons = "Weapons",
				WeaponAffix = "WeaponAffix",
				FactionWeeklyCap = "FactionWeeklyCap",
			},
		},
		require = function(name: string): any
			return deps510[name] or error("Stash requires an unknown module " .. tostring(name))
		end,
	})
	local CAP = Config.StashItemCap
	local DAY = 86400

	-- Tuesday of a fixed UTC week, so a few days either way stay in the same cap week
	local WEEK = 2980
	local NOW = Cap.weekStart(WEEK) + DAY + 10 * 3600

	local function profile(): any
		local p = Stash.defaultProfile(Config)
		p.stash = {}
		return p
	end
	local function counted(p: any, id: string, now: number?): number
		return Cap.counted(p.fpWeek, id, now or NOW)
	end
	local function fill(p: any, id: string, n: number)
		local _, counts = Cap.pay(p.fpWeek, id, n, NOW)
		p.fpWeek = counts
	end
	local sellId = horror.sellItems[1]
	local sellItem = ItemDb.get(sellId)

	test("OT-510 sales count toward the cap and pay full Credits at the cap", function()
		check(sellItem ~= nil, "a horror sell item")
		local p = profile()
		p.stash[sellId] = 50
		local coins, cp = Faction.sell(p, horror, sellId, 2, ItemDb, nil, NOW)
		eq(coins, sellItem.value * 2, "Credits")
		eq(cp, math.floor(coins * horror.cpPerCoin), "FP under the cap")
		eq(counted(p, "horror"), cp, "the sale is counted")
		eq(p.factions.horror.cpTotal, cp, "and added to the standing")

		-- the cap is reached mid-sale
		local q = profile()
		q.stash[sellId] = 50
		fill(q, "horror", 599)
		local coinsBefore = q.coins
		local c2, cp2 = Faction.sell(q, horror, sellId, 10, ItemDb, nil, NOW)
		eq(c2, sellItem.value * 10, "full Credits at the cap")
		eq(q.coins - coinsBefore, c2, "Credits paid")
		eq(cp2, 1, "only the 1 FP left")
		eq(q.stash[sellId], 40, "the items are sold")
		eq(counted(q, "horror"), 600, "capped")
		local c3, cp3 = Faction.sell(q, horror, sellId, 1, ItemDb, nil, NOW)
		eq(c3, sellItem.value, "Credits still paid when capped")
		eq(cp3, 0, "no FP when capped")
	end)

	test("OT-510 the reduced FP is shown before the player confirms a sale", function()
		local p = profile()
		p.stash[sellId] = 50
		fill(p, "horror", 590)
		local before = table.clone(p.stash)
		local coins, full, paid = Faction.sellPreview(p, horror, sellId, 10, ItemDb, nil, NOW)
		eq(coins, sellItem.value * 10, "preview Credits")
		eq(full, math.floor(coins * horror.cpPerCoin), "the FP before the cap")
		eq(paid, math.min(full, 10), "the FP after the cap")
		eq(p.stash[sellId], before[sellId], "a preview sells nothing")
		eq(counted(p, "horror"), 590, "a preview counts nothing")
		local _, cpReal = Faction.sell(p, horror, sellId, 10, ItemDb, nil, NOW)
		eq(cpReal, paid, "the sale pays what the preview showed")
		eq(select(3, Faction.sellPreview(p, horror, "not_an_item", 1, ItemDb, nil, NOW)), 0, "bad item")
		local v = Faction.view(p, horror, NOW, ItemDb, MapList)
		eq(v.fpLeft, 0, "the view shows the FP left this week")
		eq(v.fpAllowance, 600, "out of 600")
	end)

	-- a current daily extract quest and the time it is offered
	local function dailyExtract(): (number, any)
		for d = 0, 60 do
			local now = NOW + d * DAY
			for _, a in Faction.activeQuests(horror, now, ItemDb, MapList) do
				if a.current and a.quest.kind == "extract_items" and a.quest.rotation == "daily" then
					return now, a
				end
			end
		end
		error("no daily extract quest")
	end
	local function finish(p: any, a: any, now: number)
		Faction.recordRaid(
			p,
			{ horror },
			{ mapId = "slasher_town", result = "extracted", carried = { [a.quest.items[1]] = a.quest.count } },
			now,
			ItemDb,
			MapList
		)
	end

	test("OT-510 faction quest FP counts and is reduced at the cap", function()
		local now, a = dailyExtract()
		local reward = (a.quest.rewards or {}).cp or 0
		check(reward > 0, "the quest pays FP")
		local p = profile()
		finish(p, a, now)
		local _, counts = Cap.pay(nil, "horror", 600 - 3, now)
		p.fpWeek = counts
		local coinsBefore = p.coins
		local ok, err, paid = Faction.claim(p, horror, a.key, now, ItemDb, MapList, CAP)
		check(ok, err or "claimed")
		eq(paid.cp, math.min(3, reward), "only the FP left")
		eq(paid.cpFull, reward, "the full FP is reported too")
		eq(p.coins - coinsBefore, (a.quest.rewards or {}).coins or 0, "full Credits")
		eq(Cap.counted(p.fpWeek, "horror", now), 600 - 3 + paid.cp, "counted")
	end)

	test("OT-510 completed faction quests stay claimable for 7 days", function()
		local now, a = dailyExtract()
		local p = profile()
		finish(p, a, now)
		Faction.prune(p, { horror }, now + 6 * DAY, ItemDb, MapList)
		check(p.factions.horror.quests[a.key] ~= nil, "unclaimed progress kept for the window")
		local v = Faction.view(p, horror, now + 6 * DAY, ItemDb, MapList)
		local shown = false
		for _, q in v.quests do
			if q.key == a.key then
				shown = q.expiring and q.progress >= q.count
			end
		end
		check(shown, "the view lists it as claimable")
		local ok, err = Faction.claim(p, horror, a.key, now + 6 * DAY, ItemDb, MapList, CAP)
		check(ok, err or "claimed 6 days later")
		local again = Faction.claim(p, horror, a.key, now + 6 * DAY, ItemDb, MapList, CAP)
		check(not again, "never twice")

		local late = profile()
		finish(late, a, now)
		local okLate, errLate = Faction.claim(late, horror, a.key, now + 9 * DAY, ItemDb, MapList, CAP)
		check(not okLate, "too late after 8 days")
		eq(errLate, "That quest has expired.", "reason")
		Faction.prune(late, { horror }, now + 9 * DAY, ItemDb, MapList)
		eq(late.factions.horror.quests[a.key], nil, "pruned after the window")

		-- an older quest with no recorded progress cannot be claimed (claimed markers are
		-- pruned with the active window, so a claim never repeats)
		local none = profile()
		eq(
			select(2, Faction.claim(none, horror, a.key, now + 3 * DAY, ItemDb, MapList, CAP)),
			"That quest has expired.",
			"no progress, no claim"
		)
	end)

	local function contract(cp: number, faction: string?): any
		return { tier = "daily", faction = faction or "western", reward = { coins = 40, cp = cp } }
	end

	test("OT-510 contract FP counts, and the daily contract limit still applies", function()
		local p: any = profile()
		local block = Quests.block(p)
		block.active.c1 = { state = "ready" }
		local ok, err, paid = Quests.claim(p, "c1", contract(25), NOW, Config, ItemDb, CAP)
		check(ok, err or "claimed")
		eq(paid.cp, 25, "full FP under the cap")
		eq(counted(p, "western"), 25, "counted")

		-- at the cap: full Credits, only the FP left
		local q: any = profile()
		fill(q, "western", 590)
		local qb = Quests.block(q)
		qb.active.c2 = { state = "ready" }
		local coinsBefore = q.coins
		local ok2, err2, paid2 = Quests.claim(q, "c2", contract(25), NOW, Config, ItemDb, CAP)
		check(ok2, err2 or "claimed")
		eq(q.coins - coinsBefore, 40, "full Credits")
		eq(paid2.cp, 10, "only 10 FP")
		eq(paid2.cpFull, 25, "full FP reported")
		eq(q.factions.western.cpTotal, 10, "standing gets the reduced FP")
		eq(qb.caps.dayCp, 10, "the daily limit counts the FP paid")

		-- the 120 FP a day contract limit still refuses a claim on its own
		local r: any = profile()
		local rb = Quests.block(r)
		rb.caps.day = Quests.period("daily", NOW)
		rb.caps.dayCp = Config.Quests.DayCp - 5
		rb.active.c3 = { state = "ready" }
		local ok3 = Quests.claim(r, "c3", contract(25), NOW, Config, ItemDb, CAP)
		check(not ok3, "refused over the daily contract limit")
		eq(counted(r, "western"), 0, "nothing counted")
	end)

	test("OT-510 the Ashfall Union's two ledgers share one allowance across sources", function()
		local p: any = profile()
		p.stash = {}
		fill(p, "postapoc", 595)
		local block = Quests.block(p)
		block.active.c4 = { state = "ready" }
		local _, _, paid = Quests.claim(p, "c4", contract(25, "western"), NOW, Config, ItemDb, CAP)
		eq(paid.cp, 5, "a western contract sees postapoc's count")
		eq(Faction.fpLeft(p, "western", NOW), 0, "shared allowance used up")
		eq(Faction.fpLeft(p, "postapoc", NOW), 0, "for both ledgers")
		eq(Faction.fpLeft(p, "horror", NOW), 600, "other factions keep their own")
		check(western.id == "western", "western faction data loads")
	end)

	test("OT-510 contracts completed stay claimable for 7 days", function()
		local d = Quests.period("daily", NOW)
		local key = `x@d{d}`
		eq(Quests.expired(key, { state = "ready" } :: any, NOW + 7 * DAY), false, "ready: claimable 7 days later")
		eq(Quests.expired(key, { state = "ready" } :: any, NOW + 8 * DAY), true, "ready: gone after 8 days")
		eq(Quests.expired(key, { state = "active" } :: any, NOW + DAY), true, "active: its own period only")
		local w = Quests.period("weekly", NOW)
		eq(Quests.expired(`y@w{w}`, { state = "ready" } :: any, NOW + 7 * DAY), false, "weekly: one more week")
		eq(Quests.expired(`y@w{w}`, { state = "ready" } :: any, NOW + 15 * DAY), true, "weekly: then gone")
	end)

	test("OT-510 knockdown FP counts toward the cap", function()
		local p = profile()
		fill(p, "horror", 580)
		local coinsBefore = p.coins
		local paid = Stash510.bankPending(p, 30, 50, "horror", NOW)
		eq(paid, 20, "only the 20 FP left")
		eq(p.coins - coinsBefore, 30, "full Credits")
		eq(p.factions.horror.cpTotal, 20, "standing gets the reduced FP")
		eq(counted(p, "horror"), 600, "counted")
		eq(Stash510.bankPending(p, 5, 10, "horror", NOW), 0, "nothing more this week")
		eq(Stash510.bankPending(p, 5, 10, "horror", NOW + 7 * DAY), 10, "a new week pays again")
	end)

	test("OT-510 the Convergence reward is outside the cap", function()
		local src = fs.readFile(SHARED .. "Evolution.luau")
		check(string.find(src, "FactionWeeklyCap", 1, true) == nil, "Evolution does not use the cap")
		check(string.find(src, "fpWeek", 1, true) == nil, "nor touch the weekly counter")
		check(string.find(src, "standing.cpTotal += ", 1, true) ~= nil, "it pays FP directly (D292)")
	end)

	test("OT-510 the weekly counter is saved in the profile and read safely", function()
		local p = profile()
		p.stash[sellId] = 5
		Faction.sell(p, horror, sellId, 1, ItemDb, nil, NOW)
		check(p.fpWeek ~= nil, "the sale wrote the counter in the same record as the FP")
		local loaded = Stash.sanitize(p, ItemDb, Config)
		eq(loaded.fpWeek.week, WEEK, "week kept")
		eq(loaded.fpWeek.counted.horror, p.fpWeek.counted.horror, "count kept")
		eq(Stash.cleanFpWeek(nil), nil, "missing: none")
		eq(Stash.cleanFpWeek({ week = "x" }), nil, "bad week: none")
		eq(Stash.cleanFpWeek({ week = 1.5 }), nil, "fractional week: none")
		local c = Stash.cleanFpWeek({ week = WEEK, counted = { horror = 9999, fantasy = -3, Bad = 5, ashfall = 40 } })
		eq(c.counted.horror, 600, "clamped to 600")
		eq(c.counted.fantasy, nil, "negative dropped")
		eq(c.counted.Bad, nil, "bad key dropped")
		eq(c.counted.ashfall, 40, "the shared key kept")
		local fresh = Stash.sanitize({}, ItemDb, Config)
		eq(fresh.fpWeek, nil, "an older record loads with no counter")
	end)
end
