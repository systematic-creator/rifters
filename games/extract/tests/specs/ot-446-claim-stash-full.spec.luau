--!strict
return function(ctx: any)
	local Q = ctx.loadModule(ctx.SHARED .. "Quests/init.luau")
	local eq = ctx.eq
	local cap = ctx.Config.StashItemCap
	local function ready(have: number, items: any)
		local profile: any =
			{ coins = 10, stash = { bandage = have }, factions = { western = { cp = 4, cpTotal = 8 } } }
		local block = Q.block(profile)
		block.active.test = { state = "ready" }
		local contract = { tier = "daily", faction = "western", reward = { coins = 90, cp = 25, items = items } }
		local function claim()
			return Q.claim(profile, "test", contract, 1700000000, ctx.Config, ctx.ItemDb, cap)
		end
		return profile, block, claim
	end

	local function checkPaid(profile: any, block: any)
		eq(profile.coins, 100, "Credits")
		eq(profile.factions.western.cp, 29, "FP")
		eq(profile.factions.western.cpTotal, 33, "total FP")
		eq(block.active.test.state, "claimed", "claim complete")
		eq(block.caps.dayPaid, 1, "one payout")
	end

	ctx.test("OT-446: exact fit pays in full and skips unknown items", function()
		local profile, block, claim =
			ready(cap - 2, { { id = "bandage", count = 2 }, { id = "unknown_item", count = cap + 1 } })
		local ok, _, paid = claim()
		eq(ok, true, "claim")
		checkPaid(profile, block)
		eq(profile.stash.bandage, cap, "exact fit")
		eq(paid.items.bandage, 2, "paid record")
		eq(profile.stash.unknown_item, nil, "unknown skipped")
	end)

	ctx.test("OT-446: combined overflow leaves the contract ready for retry", function()
		local profile, block, claim = ready(cap - 1, { { id = "bandage", count = 1 }, { id = "bandage", count = 1 } })
		block.caps.dayPaid = 2
		local before = table.clone(block.caps)
		local ok, reason, paid = claim()
		eq(ok, false, "blocked")
		eq(reason, "Your stash is full. Make space, then claim this contract.", "reason")
		eq(paid, nil, "no payout")
		eq(profile.coins, 10, "Credits unchanged")
		eq(profile.factions.western.cp, 4, "FP unchanged")
		eq(profile.factions.western.cpTotal, 8, "total FP unchanged")
		eq(profile.stash.bandage, cap - 1, "stash unchanged")
		for key, value in before do
			eq(block.caps[key], value, key)
		end
		eq(block.active.test.state, "ready", "still ready")
		profile.stash.bandage -= 1
		local success, _, payout = claim()
		eq(success, true, "retry")
		checkPaid(profile, block)
		eq(profile.stash.bandage, cap, "full reward")
		eq(payout.items.bandage, 2, "combined payout")
	end)

	ctx.test("OT-446: itemless reward pays with a full stack", function()
		local profile, block, claim = ready(cap, nil)
		eq(claim(), true, "claim")
		checkPaid(profile, block)
		eq(profile.stash.bandage, cap, "stash unchanged")
	end)
end
