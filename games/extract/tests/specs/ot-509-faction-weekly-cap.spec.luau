-- Tests: OT-509 weekly FP allowance, pure rules (spec 07 section 4, D209, D344, D132).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local Cap = ctx.loadModule(ctx.GAME .. "/shared/src/shared/FactionWeeklyCap.luau")

	-- Known UTC times: Monday 2026-12-28 00:00 and the Sunday and Monday around it.
	local MONDAY = 1798416000
	local NEXT_MONDAY = 1799020800
	local SUNDAY = 1798329600
	local HOUR = 3600

	test("OT-509 weeks start Monday 00:00 UTC", function()
		eq(Cap.Allowance, 600, "600 FP a week")
		eq(Cap.weekOf(345600), 0, "Monday 1970-01-05 starts week 0")
		eq(Cap.weekOf(345599), -1, "the second before is the week before")
		eq(Cap.weekOf(0), -1, "the epoch (a Thursday) is in the week before")
		local week = Cap.weekOf(MONDAY)
		eq(Cap.weekStart(week), MONDAY, "the week starts on the Monday")
		eq(Cap.weekOf(MONDAY - 1), week - 1, "Sunday 23:59:59 is the week before")
		eq(Cap.weekOf(SUNDAY), week - 1, "Sunday 00:00 is the week before")
		eq(Cap.weekOf(MONDAY + 6 * 86400 + 23 * HOUR + 3599), week, "the next Sunday 23:59:59 is the same week")
		eq(Cap.weekOf(NEXT_MONDAY), week + 1, "the next Monday is a new week")
		eq(Cap.weekStart(week + 1), NEXT_MONDAY, "seven days later")
		check(Cap.weekOf(MONDAY + 0.5) == week, "fractions of a second")
	end)

	test("OT-509 exactly 600 is paid and then the cap is reached", function()
		local pay, counts = Cap.pay(nil, "horror", 600, MONDAY + HOUR)
		eq(pay.paid, 600, "all 600 paid")
		eq(pay.left, 0, "nothing left")
		check(pay.capped, "the cap is reached")
		local more = Cap.pay(counts, "horror", 1, MONDAY + 2 * HOUR)
		eq(more.paid, 0, "nothing more this week")
		eq(more.left, 0, "still nothing left")
		check(more.capped, "still capped")
		local under = Cap.pay(nil, "horror", 599, MONDAY)
		eq(under.paid, 599, "599 paid")
		eq(under.left, 1, "1 left")
		check(not under.capped, "not capped at 599")
	end)

	test("OT-509 a gain is paid partly at the cap", function()
		local _, counts = Cap.pay(nil, "fantasy", 550, MONDAY)
		local pay, after = Cap.pay(counts, "fantasy", 120, MONDAY + HOUR)
		eq(pay.paid, 50, "only the 50 left is paid")
		eq(pay.left, 0, "nothing left")
		check(pay.capped, "the cap is reached")
		eq(after.counted.fantasy, 600, "counted 600")
		eq(counts.counted.fantasy, 550, "the input counter is unchanged")
		eq(Cap.remaining(after, "fantasy", MONDAY + HOUR), 0, "remaining")
		eq(Cap.counted(after, "fantasy", MONDAY + HOUR), 600, "counted")
	end)

	test("OT-509 the Ashfall Union's two records share one allowance", function()
		eq(Cap.keyOf("western"), Cap.keyOf("postapoc"), "one key")
		local w, counts = Cap.pay(nil, "western", 400, MONDAY)
		eq(w.paid, 400, "western pays 400")
		eq(w.key, "ashfall", "under the shared key")
		local p, after = Cap.pay(counts, "postapoc", 400, MONDAY + HOUR)
		eq(p.paid, 200, "postapoc gets only the 200 left")
		check(p.capped, "the union is capped")
		eq(Cap.remaining(after, "western", MONDAY + HOUR), 0, "western sees the shared cap")
		eq(Cap.remaining(after, "postapoc", MONDAY + HOUR), 0, "postapoc sees the shared cap")
		eq(after.counted.western, nil, "no separate western count")
		eq(after.counted.postapoc, nil, "no separate postapoc count")
	end)

	test("OT-509 separate factions keep separate allowances", function()
		local counts = nil
		for _, id in { "horror", "fantasy", "cartoon", "cyberpunk", "scifi" } do
			local pay
			pay, counts = Cap.pay(counts, id, 600, MONDAY)
			eq(pay.paid, 600, `{id} pays its own 600`)
			eq(pay.key, id, `{id} counts under its own key`)
		end
		local w = Cap.pay(counts, "western", 600, MONDAY)
		eq(w.paid, 600, "the Ashfall Union still has its own 600")
		check(Cap.keyOf("cyberpunk") ~= Cap.keyOf("scifi"), "the Neon Spire rivals stay separate")
	end)

	test("OT-509 a new week resets the count and nothing carries over", function()
		local _, counts = Cap.pay(nil, "horror", 600, SUNDAY + 23 * HOUR)
		eq(Cap.remaining(counts, "horror", SUNDAY + 23 * HOUR), 0, "capped on Sunday")
		local pay, after = Cap.pay(counts, "horror", 700, MONDAY)
		eq(pay.paid, 600, "Monday pays the full 600 again, never more")
		eq(after.week, Cap.weekOf(MONDAY), "the counter moved to the new week")
		-- unused allowance does not carry over
		local _, light = Cap.pay(nil, "fantasy", 100, SUNDAY)
		eq(Cap.remaining(light, "fantasy", MONDAY), 600, "500 unused does not carry into the new week")
		local big = Cap.pay(light, "fantasy", 1100, MONDAY)
		eq(big.paid, 600, "still at most 600")
		-- a counter from two weeks ago is stale too
		local _, old = Cap.pay(nil, "cartoon", 600, MONDAY - 14 * 86400)
		eq(Cap.remaining(old, "cartoon", MONDAY), 600, "an old counter is ignored")
	end)

	test("OT-509 bad input pays nothing and never breaks the cap", function()
		for _, gain in { 0, -50, 0 / 0, math.huge, -math.huge } do
			local pay = Cap.pay(nil, "horror", gain, MONDAY)
			eq(pay.paid, 0, `gain {tostring(gain)} pays nothing`)
			eq(pay.left, 600, "the allowance is untouched")
		end
		eq(Cap.pay(nil, "horror", 12.9, MONDAY).paid, 12, "FP is whole")
		-- a damaged saved counter is clamped, never above the allowance or below 0
		local bad = { week = Cap.weekOf(MONDAY), counted = { horror = 9999, fantasy = -40, cartoon = "x" } }
		eq(Cap.remaining(bad, "horror", MONDAY), 0, "a count above 600 reads as capped")
		eq(Cap.remaining(bad, "fantasy", MONDAY), 600, "a negative count reads as 0")
		eq(Cap.remaining(bad, "cartoon", MONDAY), 600, "a non-number reads as 0")
		eq(Cap.remaining({ week = "x" } :: any, "horror", MONDAY), 600, "a malformed counter starts fresh")
		local cur = Cap.current(nil, MONDAY)
		eq(cur.week, Cap.weekOf(MONDAY), "an empty counter for this week")
		eq(next(cur.counted), nil, "nothing counted")
	end)

	test("OT-509 pure: no requires, no saves, no live reward wiring", function()
		local src = ctx.fs.readFile(ctx.GAME .. "/shared/src/shared/FactionWeeklyCap.luau")
		check(string.find(src, "require%(") == nil, "no requires")
		for _, word in { "DataStore", "Remote", "Players", "game:" } do
			check(string.find(src, word, 1, true) == nil, `no {word}`)
		end
	end)
end
