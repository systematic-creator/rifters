-- Tests: OT-525 tutorial skip and daily replay reward rules (spec 08 section 11, D268,
-- D269, D357, D117, D23). Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local Tutorial = ctx.loadModule(ctx.SHARED .. "Tutorial.luau")
	local ItemDb = ctx.loadModule(ctx.SHARED .. "ItemDb.luau")

	local CAP = 999
	local DAY = 86400
	-- Wednesday 2026-12-30 10:00 UTC, and the same day just before midnight
	local MORNING = 1798588800 + 10 * 3600
	local LATE = 1798588800 + DAY - 1
	local NEXT_DAY = 1798588800 + DAY

	local function profile()
		return { tutorial = Tutorial.sanitize(nil, nil), stash = {} }
	end
	local function total(stash): number
		local n = 0
		for _, c in stash do
			n += c
		end
		return n
	end

	test("OT-525 skipping gives the starter kit only, once, and no tutorial loot", function()
		local p = profile()
		local changed, granted = Tutorial.handle(p, "skip", CAP)
		check(changed and granted, "the skip grants the kit")
		for id, n in Tutorial.StarterKit do
			eq(p.stash[id], n, `starter kit {id}`)
		end
		for id in Tutorial.ReplayReward do
			if Tutorial.StarterKit[id] == nil then
				eq(p.stash[id], nil, `no tutorial loot: {id}`)
			end
		end
		eq(total(p.stash), 4, "exactly the 4 starter kit items")
		check(not p.tutorial.completed, "a skip is not a completed run")
		eq(p.tutorial.replayDay, -1, "and gives no replay reward")
		Tutorial.handle(p, "restart", CAP)
		local _, again = Tutorial.handle(p, "skip", CAP)
		check(not again, "skipping again never grants the kit twice (D23)")
		eq(total(p.stash), 4, "still 4")
	end)

	test("OT-525 the first completion keeps its current rewards", function()
		local p = profile()
		local r = Tutorial.finish(p, true, MORNING, CAP)
		eq(r.kind, "first", "the first completed run")
		eq(next(r.items), nil, "no replay bundle on the first completion")
		eq(total(p.stash), 0, "the first completion's loot and Camp Kit come from the raid as before")
		check(p.tutorial.completed, "completed is saved")
		eq(p.tutorial.replayDay, -1, "the first completion does not use up the day's replay reward")
		-- a skipper who later completes a run gets the first completion, not a replay
		local s = profile()
		Tutorial.handle(s, "skip", CAP)
		eq(Tutorial.finish(s, true, MORNING, CAP).kind, "first", "after a skip, the first run is still first")
	end)

	test("OT-525 the first completed replay of the UTC day gives 3 common materials", function()
		local p = profile()
		Tutorial.finish(p, true, MORNING, CAP)
		local r = Tutorial.finish(p, true, MORNING + 60, CAP)
		eq(r.kind, "replay", "a replay on the same day as the first completion still pays")
		eq(total(r.items), 3, "3 material units")
		eq(total(p.stash), 3, "added to the stash")
		for id, n in Tutorial.ReplayReward do
			eq(p.stash[id], n, `{id} added`)
		end
		eq(p.tutorial.replayDay, Tutorial.utcDay(MORNING), "the day is saved")
		-- the stash cap still applies
		local full = profile()
		full.tutorial.completed = true
		full.stash.cloth = CAP
		Tutorial.finish(full, true, MORNING, CAP)
		eq(full.stash.cloth, CAP, "never above the stash cap")
	end)

	test("OT-525 a second completed replay on the same UTC day gives nothing", function()
		local p = profile()
		p.tutorial.completed = true
		Tutorial.finish(p, true, MORNING, CAP)
		local before = total(p.stash)
		local r = Tutorial.finish(p, true, LATE, CAP)
		eq(r.kind, "already_today", "23:59:59 UTC is the same day")
		eq(next(r.items), nil, "nothing")
		eq(total(p.stash), before, "the stash is unchanged")
	end)

	test("OT-525 the next UTC day pays again", function()
		local p = profile()
		p.tutorial.completed = true
		Tutorial.finish(p, true, LATE, CAP)
		local r = Tutorial.finish(p, true, NEXT_DAY, CAP)
		eq(r.kind, "replay", "00:00 UTC starts a new day")
		eq(total(p.stash), 6, "two days, two bundles")
		eq(p.tutorial.replayDay, Tutorial.utcDay(NEXT_DAY), "the new day is saved")
		eq(Tutorial.utcDay(NEXT_DAY) - Tutorial.utcDay(LATE), 1, "one day apart")
	end)

	test("OT-525 an unfinished run gives nothing", function()
		local p = profile()
		local r = Tutorial.finish(p, false, MORNING, CAP)
		eq(r.kind, "unfinished", "unfinished first run")
		check(not p.tutorial.completed, "an unfinished run is not the first completion")
		p.tutorial.completed = true
		local r2 = Tutorial.finish(p, false, MORNING, CAP)
		eq(r2.kind, "unfinished", "unfinished replay")
		eq(total(p.stash), 0, "nothing given")
		eq(p.tutorial.replayDay, -1, "the day's reward is still available")
		eq(Tutorial.finish(p, true, MORNING, CAP).kind, "replay", "finishing later the same day still pays")
	end)

	test("OT-525 replay rewards are common materials only", function()
		local n = 0
		for id, count in Tutorial.ReplayReward do
			local item = ItemDb.ById[id]
			check(item ~= nil, `{id} exists in ItemDb`)
			if item then
				eq(item.rarity, "common", `{id} is common, never rare or legendary`)
				eq(item.category, "component", `{id} is a crafting material`)
				check(item.exclusiveTo == nil and item.bound ~= true, `{id} is an ordinary item`)
			end
			n += count
		end
		eq(n, 3, "3 units (D357)")
		for _, word in { "credits", "coins", "xp", "fp", "cp" } do
			eq(Tutorial.ReplayReward[word], nil, `no {word}`)
		end
		local r = Tutorial.finishReward({ completed = true, replayDay = -1 } :: any, true, MORNING)
		for k in r :: any do
			check(k == "kind" or k == "items", `a reward carries only kind and items, not {k}`)
		end
	end)

	test("OT-525 saved fields are read safely", function()
		local t = Tutorial.sanitize({ step = "done", completed = true, replayDay = 20000 }, nil)
		check(t.completed, "completed kept")
		eq(t.replayDay, 20000, "replayDay kept")
		for _, bad in { -5, 1.5, 0 / 0, math.huge, "x", true } do
			local s = Tutorial.sanitize({ step = "done", replayDay = bad }, nil)
			eq(s.replayDay, -1, `replayDay {tostring(bad)} reads as none`)
		end
		eq(Tutorial.sanitize({ completed = "yes" }, nil).completed, false, "only true is completed")
		local fresh = Tutorial.default()
		eq(fresh.completed, false, "new profiles have not completed")
		eq(fresh.replayDay, -1, "and have no replay day")
	end)
end
