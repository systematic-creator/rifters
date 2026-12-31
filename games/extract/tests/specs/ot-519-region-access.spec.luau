--!strict
-- Tests: OT-519 squad region access (spec 08 section 4.1, D291, D215, D301, D167, D217, D383).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local Access = ctx.loadModule(ctx.SHARED .. "RegionAccess.luau")
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test

	local function ids(list: { number }): string
		local parts: { string } = {}
		for _, id in list do
			table.insert(parts, tostring(id))
		end
		return table.concat(parts, ",")
	end

	test("OT-519 solo player with access may enter before and after parties", function()
		for _, parties in { false, true } do
			local result = Access.check({ 101 }, { [101] = true }, 101, parties, false)
			eq(result.allowed, true, "allowed")
			eq(result.reason, "allowed", "reason")
			eq(result.leaderHasAccess, true, "leader has access")
			eq(ids(result.missing), "", "nobody missing")
			eq(ids(result.carried), "", "nobody carried")
			eq(result.carriesMembers, false, "carries nobody")
		end
	end)

	test("OT-519 solo player without access may not enter before or after parties", function()
		for _, parties in { false, true } do
			local result = Access.check({ 101 }, { [101] = false }, 101, parties, false)
			eq(result.allowed, false, "denied")
			eq(result.leaderHasAccess, false, "leader lacks access")
			eq(ids(result.missing), "101", "the solo player is missing")
			eq(ids(result.carried), "", "nobody is carried into a denied entry")
		end
		eq(Access.check({ 101 }, {}, 101, false, false).allowed, false, "no unlock state fails closed")
	end)

	test("OT-519 full squad with access may enter before and after parties", function()
		local unlocked = { [101] = true, [102] = true, [103] = true }
		for _, parties in { false, true } do
			local result = Access.check({ 101, 102, 103 }, unlocked, 101, parties, false)
			eq(result.allowed, true, "allowed")
			eq(ids(result.missing), "", "nobody missing")
			eq(ids(result.carried), "", "nobody carried")
			eq(result.carriedMayFinishIfLeaderLeaves, false, "no carried members to protect")
		end
	end)

	test("OT-519 one member missing access blocks the squad before parties", function()
		local unlocked = { [101] = true, [102] = false, [103] = true }
		local result = Access.check({ 101, 102, 103 }, unlocked, 101, false, false)
		eq(result.allowed, false, "every member needs access before parties")
		eq(result.reason, "members_missing_access", "reason")
		eq(result.leaderHasAccess, true, "leader has access")
		eq(ids(result.missing), "102", "only the member without access is missing")
		eq(ids(result.carried), "", "nobody is carried before parties")
		eq(result.carriesMembers, false, "carries nobody")
	end)

	test("OT-519 one member missing access is carried after parties", function()
		local unlocked = { [101] = true, [102] = false, [103] = true }
		local result = Access.check({ 101, 102, 103 }, unlocked, 101, true, false)
		eq(result.allowed, true, "only the leader needs access after parties")
		eq(result.reason, "allowed", "reason")
		eq(ids(result.missing), "102", "the member still lacks their own access")
		eq(ids(result.carried), "102", "the member is marked carried")
		eq(result.carriesMembers, true, "carried flag is set")
		eq(Access.isCarried(result, 102), true, "carried member reports carried")
		eq(Access.isCarried(result, 103), false, "member with access is not carried")
		eq(Access.isCarried(result, 101), false, "leader is not carried")
	end)

	test("OT-519 leader missing access blocks the squad after parties", function()
		local unlocked = { [101] = false, [102] = true, [103] = true }
		local result = Access.check({ 101, 102, 103 }, unlocked, 101, true, false)
		eq(result.allowed, false, "the leader needs access after parties")
		eq(result.reason, "leader_missing_access", "reason")
		eq(result.leaderHasAccess, false, "leader lacks access")
		eq(ids(result.missing), "101", "the leader is missing")
		eq(ids(result.carried), "", "nobody enters, so nobody is carried")
	end)

	test("OT-519 a carried member never gains an unlock from the visit", function()
		local unlocked = { [101] = true, [102] = false }
		local result = Access.check({ 101, 102 }, unlocked, 101, true, false)
		eq(result.allowed, true, "the squad enters under the leader")
		eq(Access.visitGrantsUnlock(result, 102), false, "carried member gains no unlock")
		eq(Access.visitGrantsUnlock(result, 101), false, "the visit grants nobody an unlock")
	end)

	test("OT-519 carried members may finish the raid if the leader leaves", function()
		local unlocked = { [101] = true, [102] = false, [103] = true }
		local result = Access.check({ 101, 102, 103 }, unlocked, 101, true, false)
		eq(result.carriedMayFinishIfLeaderLeaves, true, "carried finish flag is set")
		local left = Access.leaderLeft(result)
		eq(left.mayFinish, true, "the remaining members may finish")
		eq(left.carriedMayFinish, true, "carried members may finish")
		eq(ids(left.kicked), "", "nobody is kicked when the leader leaves")

		local noCarried = Access.check({ 101, 103 }, unlocked, 101, true, false)
		local leftNoCarried = Access.leaderLeft(noCarried)
		eq(leftNoCarried.mayFinish, true, "members with access may finish")
		eq(leftNoCarried.carriedMayFinish, false, "no carried members in that squad")
		eq(ids(leftNoCarried.kicked), "", "still nobody kicked")
	end)

	test("OT-519 the first region of a released Realm is always allowed", function()
		local locked: { [number]: boolean } = {}
		for _, parties in { false, true } do
			local result = Access.check({ 101, 102, 103 }, locked, 101, parties, true)
			eq(result.allowed, true, "first region allows the whole squad")
			eq(result.leaderHasAccess, true, "the first region grants the leader access")
			eq(ids(result.missing), "", "nobody counts as missing in the first region")
			eq(ids(result.carried), "", "nobody is carried in the first region")
		end
		local solo = Access.check({ 101 }, locked, 101, false, true)
		eq(solo.allowed, true, "first region allows a solo player with no unlocks")
	end)

	test("OT-519 region locks apply to everyone with no grandfathered access", function()
		-- Forest Cabin and Rust Junction are second regions: isFirstReleasedRegion is false.
		-- A long-standing member whose own finale is unclaimed is locked the same as anyone.
		local before = Access.check({ 101, 102 }, { [101] = true, [102] = false }, 101, false, false)
		eq(before.allowed, false, "before parties the locked member blocks Forest Cabin entry")
		eq(ids(before.missing), "102", "the unclaimed member is missing for Rust Junction too")

		local leaderLocked = Access.check({ 101, 102 }, { [101] = false, [102] = true }, 101, true, false)
		eq(leaderLocked.allowed, false, "after parties a locked leader cannot open the region")

		local carried = Access.check({ 101, 102 }, { [101] = true, [102] = false }, 101, true, false)
		eq(carried.allowed, true, "after parties the leader may carry the locked member")
		eq(Access.visitGrantsUnlock(carried, 102), false, "being carried does not reopen the region")
	end)

	test("OT-519 an empty squad or an absent leader may not enter", function()
		eq(Access.check({}, {}, 101, true, false).allowed, false, "empty squad denied")
		eq(Access.check({}, {}, 101, true, false).reason, "no_squad", "empty reason")
		local absent = Access.check({ 102, 103 }, { [102] = true, [103] = true }, 101, true, false)
		eq(absent.allowed, false, "leader outside the squad denied")
		eq(absent.reason, "leader_not_in_squad", "absent leader reason")
		eq(absent.leaderHasAccess, false, "an absent leader has no access for the squad")
		eq(ids(Access.leaderLeft(absent).kicked), "", "a denied squad still kicks nobody")
		eq(Access.leaderLeft(absent).mayFinish, false, "a denied squad has no raid to finish")
	end)

	test("OT-519 pure: no requires or live wiring", function()
		local src = ctx.fs.readFile(ctx.GAME .. "/shared/src/shared/RegionAccess.luau")
		check(string.find(src, "require%(") == nil, "no requires")
		for _, word in { "DataStore", "MemoryStore", "MessagingService", "Remote", "Players", "game:" } do
			check(string.find(src, word, 1, true) == nil, `no {word}`)
		end
	end)
end
