--!strict
return function(ctx: any)
	local login = ctx.loadModule(ctx.SHARED .. "LoginRewards.luau")
	local eq = ctx.eq
	local day = 86400

	ctx.test("Login rewards refuse a second claim until UTC midnight", function()
		eq(login.status(nil, day), "claimable")
		local first = login.claim(nil, day)
		eq(first.cycleDay, 1)
		eq(first.lastClaimedUtcDay, 1)
		eq(login.utcDay(2 * day - 1), 1)
		eq(login.status(first, 2 * day - 1), "alreadyClaimedToday")
		local refused, reward = login.claim(first, 2 * day - 1)
		eq(refused, nil)
		eq(reward, nil)
		eq(login.utcDay(2 * day), 2)
		eq(login.status(first, 2 * day), "claimable")
		local second = login.claim(first, 2 * day)
		eq(second.cycleDay, 2)
	end)

	ctx.test("Login rewards advance through seven payouts and wrap to day one", function()
		local materials = { 3, 0, 4, 0, 5, 0, 0, 3 }
		local credits = { 0, 25, 0, 40, 0, 50, 75, 0 }
		local state: any = nil
		for i = 1, 8 do
			eq(login.status(state, i * day), "claimable")
			local nextState, reward = login.claim(state, i * day, "test_title")
			eq(nextState.cycleDay, if i == 8 then 1 else i)
			eq(nextState.lastClaimedUtcDay, i)
			eq(reward.commonMaterials, materials[i])
			eq(reward.credits, credits[i])
			eq(reward.titleId, if i == 7 then "test_title" else nil)
			state = nextState
		end
	end)

	ctx.test("A missed login restarts at day one and preserves earlier claims", function()
		local first, items = login.claim(nil, 0)
		local second, credits = login.claim(first, day)
		eq(login.status(second, 3 * day), "restarted")
		local restarted, reward = login.claim(second, 3 * day)
		eq(restarted.cycleDay, 1)
		eq(restarted.lastClaimedUtcDay, 3)
		eq(reward.commonMaterials, 3)
		eq(reward.credits, 0)
		eq(second.cycleDay, 2)
		eq(second.lastClaimedUtcDay, 1)
		eq(items.commonMaterials, 3)
		eq(credits.credits, 25)
	end)
end
