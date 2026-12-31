--!strict
return function(t: any)
	local Caps = t.loadModule(t.SHARED .. "BoosterCaps.luau")
	local Timers = t.loadModule(t.SHARED .. "BoosterTimers.luau")
	local empty = Timers.restore(nil).queues
	local midnight = 20000 * 86400

	t.test("ot-540: two paid purchases per kind reset at UTC midnight", function()
		local daily = nil
		for _, kind in { "xp", "resource" } do
			for count = 1, 2 do
				daily = Caps.tryGrant(daily, empty, midnight - 1, kind, 1, 60, "paid")
				t.eq(daily[kind], count)
			end
			t.eq(Caps.tryGrant(daily, empty, midnight - 1, kind, 1, 60, "paid"), nil)
		end
		local fresh = Caps.tryGrant(daily, empty, midnight, "xp", 1, 60, "paid")
		t.eq(fresh.xp, 1)
		t.eq(fresh.resource, 0)
		t.eq(daily.xp, 2)
		t.eq(daily.resource, 2)
	end)

	t.test("ot-540: active and waiting seconds share one hour per kind across midnight", function()
		local queues = Timers.restore({ xp = { 1800, 1200 }, resource = 3600 }).queues
		local yesterday = { day = 19999, xp = 2, resource = 2 }
		t.eq(Caps.tryGrant(yesterday, queues, midnight, "xp", 1, 600, "paid").xp, 1)
		t.eq(Caps.tryGrant(yesterday, queues, midnight, "xp", 1, 601, "paid"), nil)
		t.eq(Caps.tryGrant(yesterday, queues, midnight, "resource", 1, 1, "weekly"), nil)
		t.eq(Caps.tryGrant(nil, empty, midnight, "resource", 1, 3601, "paid"), nil)
	end)

	t.test("ot-540: weekly grants neither consume nor require paid allowance", function()
		for _, kind in { "xp", "resource" } do
			local free = Caps.tryGrant(nil, empty, midnight, kind, 1, 60, "weekly")
			t.eq(free[kind], 0)
			local full = { day = 20000, xp = 2, resource = 2 }
			t.eq(Caps.tryGrant(full, empty, midnight, kind, 1, 60, "weekly")[kind], 2)
		end
	end)

	t.test("ot-540: only approved higher paid tiers pass and FP never passes", function()
		local approved = { xp_booster_2 = true, resource_booster_3 = true, fp_booster_2 = true }
		for _, tier in { 2, 3 } do
			local kind = if tier == 2 then "xp" else "resource"
			t.eq(Caps.tryGrant(nil, empty, midnight, kind, tier, 60, "paid"), nil)
			t.eq(Caps.tryGrant(nil, empty, midnight, kind, tier, 60, "paid", approved)[kind], 1)
			t.eq(Caps.tryGrant(nil, empty, midnight, kind, tier, 60, "weekly", approved), nil)
		end
		t.eq(Caps.tryGrant(nil, empty, midnight, "resource", 2, 60, "paid", approved), nil)
		t.eq(Caps.tryGrant(nil, empty, midnight, "fp", 2, 60, "paid", approved), nil)
		for _, source in { "weekly", "paid" } do
			t.eq(Caps.tryGrant(nil, empty, midnight, "fp", 1, 60, source), nil)
			t.eq(Caps.tryGrant(nil, empty, midnight, "skill", 1, 60, source), nil)
		end
	end)
end
