-- Tests: OT-541 free weekly boosters and the free monthly cosmetic (spec 11 section 6,
-- D240, D369, D388). Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local G = ctx.loadModule(ctx.SHARED .. "FreePremiumGrants.luau")
	local Catalog = ctx.loadModule(ctx.SHARED .. "PremiumCatalog.luau")

	local HOUR = 3600
	local MON = 1798416000 -- Monday 2026-12-28 00:00 UTC
	local JAN1 = 1798761600 -- Friday 2027-01-01 00:00 UTC
	local NEXT_MON = 1799020800 -- Monday 2027-01-04 00:00 UTC
	local FEB1 = 1801440000 -- 2027-02-01 00:00 UTC
	local MAR1 = 1803859200 -- 2027-03-01 00:00 UTC
	local LEAP_DAY = 1835395200 -- 2028-02-29 00:00 UTC
	local LEAP_MAR1 = 1835481600 -- 2028-03-01 00:00 UTC
	local ROT = { "free_a", "free_b", "free_c" }

	test("OT-541 the weekly reset is Monday 00:00 UTC", function()
		local w = G.weekOf(MON)
		eq(G.weekOf(MON - 1), w - 1, "Sunday 23:59:59 is the week before")
		eq(G.weekOf(NEXT_MON - 1), w, "the whole week through Sunday")
		eq(G.weekOf(NEXT_MON), w + 1, "the next Monday starts a new week")
		eq(G.weekEnd(w), NEXT_MON, "the week ends at the next Monday 00:00 UTC")
		eq(G.weekOf(4 * 86400), 0, "Monday 1970-01-05 starts week 0")
		local ok, _, s = G.claim(G.default(), "xp_booster", NEXT_MON - 1)
		check(ok, "claimed on Sunday night")
		check(not (G.claim(s, "xp_booster", NEXT_MON - 1)), "not again the same week")
		check((G.claim(s, "xp_booster", NEXT_MON)), "again at Monday 00:00 UTC")
	end)

	test("OT-541 the monthly reset is the UTC calendar month", function()
		eq(G.monthOf(JAN1) - G.monthOf(JAN1 - 1), 1, "1 January starts a new month")
		eq(G.monthOf(FEB1 - 1), G.monthOf(JAN1), "31 January 23:59:59 is still January")
		eq(G.monthEnd(G.monthOf(JAN1 - 1)), JAN1, "December ends on 1 January (year rollover)")
		eq(G.monthEnd(G.monthOf(JAN1)), FEB1, "January ends on 1 February")
		eq(G.monthEnd(G.monthOf(FEB1)), MAR1, "February ends on 1 March")
		eq(G.monthEnd(G.monthOf(LEAP_DAY)), LEAP_MAR1, "a leap February ends on 1 March")
		local ok, _, s = G.claim(G.default(), "cosmetic", JAN1 - HOUR, {}, ROT)
		check(ok, "claimed on 31 December")
		check(not (G.claim(s, "cosmetic", JAN1 - 1, {}, ROT)), "not again in December")
		check((G.claim(s, "cosmetic", JAN1, { "free_a" }, ROT)), "again on 1 January")
	end)

	test("OT-541 one claim per period, and missed periods never stack", function()
		local s = G.default()
		local ok, grant
		ok, grant, s = G.claim(s, "resource_booster", MON + HOUR)
		check(ok, "first claim")
		eq(grant.key, "resource_booster_1", "the Tier I resource booster")
		local again, reason = G.claim(s, "resource_booster", MON + 2 * HOUR)
		check(not again, "a second claim the same week is refused")
		eq(reason, "claimed", "reason")
		-- skip three weeks: one claim, not four
		local later = MON + 4 * 7 * 86400 + HOUR
		local count = 0
		for _ = 1, 5 do
			local got
			got, _, s = G.claim(s, "resource_booster", later)
			if got then
				count += 1
			end
		end
		eq(count, 1, "only one claim after missing weeks")
		-- skip months: one cosmetic, not several
		local c = G.default()
		local owned: { [string]: boolean } = {}
		local n = 0
		for _ = 1, 3 do
			local got, g
			got, g, c = G.claim(c, "cosmetic", MAR1 + HOUR, owned, ROT)
			if got then
				n += 1
				owned[g.key] = true
			end
		end
		eq(n, 1, "only one cosmetic after missing months")
		-- the XP and resource boosters are claimed separately in the same week
		local x = G.default()
		local okX
		okX, _, x = G.claim(x, "xp_booster", MON)
		local okR = G.claim(x, "resource_booster", MON)
		check(okX and okR, "both weekly boosters in one week")
		-- the input state is never changed
		local before = G.default()
		G.claim(before, "xp_booster", MON)
		eq(before.xpWeek, -1, "claim returns a new state")
	end)

	test("OT-541 the monthly cosmetic never duplicates and reports all_owned", function()
		eq((G.nextCosmetic({}, ROT)), "free_a", "the first in rotation order")
		eq((G.nextCosmetic({ free_a = true }, ROT)), "free_b", "owned items are skipped (set)")
		eq((G.nextCosmetic({ "free_a", "free_b" }, ROT)), "free_c", "owned items are skipped (list)")
		local s, owned = G.default(), {}
		local got: { string } = {}
		for m = 0, 4 do
			local now = G.monthEnd(G.monthOf(MON) + m - 1) + HOUR
			local ok, g
			ok, g, s = G.claim(s, "cosmetic", now, owned, ROT)
			if ok then
				table.insert(got, g.key)
				table.insert(owned, g.key)
			else
				eq(g, "all_owned", "after the rotation is owned")
			end
		end
		eq(table.concat(got, ","), "free_a,free_b,free_c", "each item once, in order")
		local id, status = G.nextCosmetic(owned, ROT)
		eq(id, nil, "nothing left")
		eq(status, "all_owned", "a clean all_owned status")
		local v = G.view(s, MAR1 + 40 * 86400, owned, ROT)
		eq(v[3].status, "all_owned", "the view shows all_owned")
		eq(v[3].available, false, "and nothing to claim")
		-- an all_owned refusal does not use up the month
		local fresh = G.default()
		local ok2, reason, after = G.claim(fresh, "cosmetic", MON, owned, ROT)
		check(not ok2, "refused")
		eq(reason, "all_owned", "reason")
		eq(after.cosmeticMonth, -1, "the month is not marked claimed")
		-- no rotation yet: a distinct status, never a random paid item
		eq(#G.Rotation, 0, "the shipped rotation is empty until curated")
		local id3, status3 = G.nextCosmetic({}, nil)
		eq(id3, nil, "no item")
		eq(status3, "no_rotation", "no_rotation status")
		eq(select(2, G.claim(G.default(), "cosmetic", MON, {})), "no_rotation", "claim refused")
		eq((G.nextCosmetic({}, { 7 :: any, "", "free_a" })), "free_a", "malformed rotation entries skipped")
	end)

	test("OT-541 every grant is bound and pays no FP or Credits", function()
		local s = G.default()
		local seen = 0
		for _, kind in G.Kinds do
			local ok, g
			ok, g, s = G.claim(s, kind, MON, {}, ROT)
			check(ok, kind .. " claimed")
			eq(g.bound, true, kind .. " bound")
			eq(g.fp, 0, kind .. " no FP")
			eq(g.credits, 0, kind .. " no Credits")
			check(table.isfrozen(g), kind .. " grant is read-only")
			seen += 1
		end
		eq(seen, 3, "three free rewards")
		for kind, key in G.BoosterKeys do
			local entry = Catalog.ByKey[key]
			check(entry ~= nil, key .. " is a catalog key")
			eq(entry.category, kind, key .. " category")
		end
		check(not (G.claim(G.default(), "fp_booster", MON)), "no FP booster kind")
		eq(select(2, G.claim(G.default(), "credits", MON)), "unknown_kind", "unknown kinds refused")
	end)

	test("OT-541 the Free Rewards view and saved state are safe", function()
		local v = G.view(G.default(), MON + HOUR, {}, ROT)
		eq(#v, 3, "three entries")
		eq(v[1].kind, "xp_booster", "XP first")
		eq(v[1].available, true, "available")
		eq(v[1].resetsAt, NEXT_MON, "resets next Monday")
		eq(v[3].key, "free_a", "the cosmetic it would grant")
		eq(v[3].resetsAt, JAN1, "resets on 1 January")
		local _, _, s = G.claim(G.default(), "xp_booster", MON + HOUR)
		local v2 = G.view(s, MON + 2 * HOUR, {}, ROT)
		eq(v2[1].claimed, true, "claimed this week")
		eq(v2[1].available, false, "not available")
		eq(v2[2].available, true, "the resource booster is separate")
		eq(G.sanitize(nil).xpWeek, -1, "missing state")
		local bad = G.sanitize({ xpWeek = "3", resourceWeek = 1.5, cosmeticMonth = -9, extra = 1 })
		eq(bad.xpWeek, -1, "string dropped")
		eq(bad.resourceWeek, -1, "fraction dropped")
		eq(bad.cosmeticMonth, -1, "below -1 dropped")
		eq(bad.extra, nil, "unknown field dropped")
		local good = G.sanitize({ xpWeek = 2973, resourceWeek = -1, cosmeticMonth = 24323 })
		eq(good.xpWeek, 2973, "kept")
		eq(good.cosmeticMonth, 24323, "kept")
		local okS = G.claim({ xpWeek = math.huge } :: any, "xp_booster", MON)
		check(okS, "a hostile saved state is cleaned before the check")
	end)
end
