-- Tests: OT-485 basic hits build class resources (spec 04 section 8, D318). Loaded by
-- games/extract/tests/run.luau. Do not run this file directly.
return function(ctx)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local SHARED = ctx.SHARED
	local SERVER = ctx.GAME .. "/shared/src/server/"
	local R = ctx.loadModule(SHARED .. "ClassResources.luau")

	local function near(a: number, b: number, what: string)
		check(math.abs(a - b) < 1e-6, `{what}: expected {b}, got {a}`)
	end

	local function pool(classId: string, mods: any?): any
		return R.new(classId, R.modifiers({ mods or {} }), 0)
	end

	test("OT-485 Build & Spend: 4 per basic hit, a third of a skill hit", function()
		for _, classId in { "knight", "sexton", "scrapper", "drover" } do
			local p = pool(classId)
			local start = p.value
			near(R.gain(p, "basic", 1), 4, classId .. ": one basic hit")
			near(p.value, start + 4, classId .. ": the pool grew by 4")
			eq(p.activeAt, 1, classId .. ": a basic hit holds off the decay like any gain")
			eq(R.Families.build_spend.gainBasic * 3, R.Families.build_spend.gainHit, "a third of the 12 per skill hit")
			-- it stops at the top of the pool
			for i = 1, 40 do
				R.gain(p, "basic", 1 + i)
			end
			eq(p.value, p.max, classId .. ": never above the pool")
		end
	end)

	test("OT-485 Charges: 3 basic hits restore one charge", function()
		for _, classId in { "wayfarer", "prospector", "gizmo_tinker", "prankster", "void_salvager" } do
			local p = pool(classId)
			p.value = 0
			R.gain(p, "basic", 1)
			R.gain(p, "basic", 2)
			eq(p.value, 0, classId .. ": two basic hits are progress only")
			near(p.pipClock, R.Families.charges.pipSeconds * 2 / 3, classId .. ": two thirds of a pip banked")
			R.gain(p, "basic", 3)
			eq(p.value, 1, classId .. ": the third basic hit restores a charge")
			near(p.pipClock, 0, classId .. ": nothing left over")
			-- a full pool banks nothing
			p.value = p.max
			p.pipClock = 0
			eq(R.gain(p, "basic", 4), 0, classId .. ": full")
			eq(p.pipClock, 0, classId .. ": no progress banked while full")
		end
	end)

	test("OT-485 resource gain modifiers apply inside the +25% gain cap", function()
		-- Build & Spend: 4 x 1.25 = 5, and a larger modifier is clamped to the cap
		local b = pool("knight", { resourceGainMult = 25 })
		near(R.gain(b, "basic", 1), 5, "+25%: 5 per basic hit")
		local over = R.new("knight", R.modifiers({ { resourceGainMult = 40 }, { resourceGainMult = 30 } }), 0)
		near(R.gain(over, "basic", 1), 5, "+70% asked: still capped at +25%")
		-- Charges: each hit banks 25% more, so a charge comes on the third hit with time to spare
		local c = pool("wayfarer", { resourceGainMult = 25 })
		c.value = 0
		R.gain(c, "basic", 1)
		R.gain(c, "basic", 2)
		eq(c.value, 0, "two boosted hits are not a charge yet")
		R.gain(c, "basic", 3)
		eq(c.value, 1, "the third boosted hit restores a charge")
		near(c.pipClock, R.Families.charges.pipSeconds / 4, "a quarter pip carried over")
		local cOver = R.new("wayfarer", R.modifiers({ { resourceGainMult = 100 } }), 0)
		cOver.value = 0
		R.gain(cOver, "basic", 1)
		near(cOver.pipClock, R.Families.charges.pipSeconds / 3 * 1.25, "charges gain capped at +25% too")
	end)

	test("OT-485 steady pools ignore basic hits, and other gains are unchanged", function()
		for _, classId in { "runecaller", "lamplighter", "herbwarden", "circuit_adept", "no_such_class" } do
			local p = pool(classId)
			p.value = 10
			eq(R.gain(p, "basic", 1), 0, classId .. ": steady pools do not build from basic hits")
			eq(p.value, 10, classId .. ": unchanged")
		end
		local k = pool("knight")
		near(R.gain(k, "hit", 1), 12, "a skill hit still gives 12")
		near(R.gain(k, "dodge", 1), 10, "a dodge still gives 10")
		near(R.gain(k, "parry", 1), 15, "a parry still gives 15")
		local w = pool("wayfarer")
		w.value = 0
		R.gain(w, "crit", 1)
		near(w.pipClock, R.Families.charges.pipSeconds / 2, "a crit still banks half a pip")
	end)

	test("OT-485 hits on nothing, allies or dead enemies give nothing", function()
		check(R.basicHitCounts({ landed = true, target = "mob", wasAlive = true }), "a living mob counts")
		check(R.basicHitCounts({ landed = true, target = "killer", wasAlive = true }), "a living killer counts")
		check(not R.basicHitCounts({ landed = false, target = "mob", wasAlive = true }), "a miss")
		check(not R.basicHitCounts({ landed = false, wasAlive = true }), "a swing at nothing")
		check(not R.basicHitCounts({ landed = true, target = "ally", wasAlive = true }), "an ally")
		check(not R.basicHitCounts({ landed = true, target = "player", wasAlive = true }), "another player")
		check(not R.basicHitCounts({ landed = true, target = "mob", wasAlive = false }), "an already dead mob")
		check(not R.basicHitCounts({ landed = true, target = "killer", wasAlive = false }), "a downed killer")
		check(not R.basicHitCounts(nil), "no hit at all")
		check(not R.basicHitCounts("hit"), "a hostile value")
	end)

	test("OT-485 the server gains only from a landed swing on an enemy", function()
		local code = ctx.fs.readFile(SERVER .. "ClassSkills.luau")
		local at = code:find("function ClassSkills.basicHit(", 1, true)
		check(at ~= nil, "ClassSkills.basicHit")
		local body = code:sub(at :: number, code:find("\nend\n", at :: number, true) :: number)
		check(body:find("ClassResources.basicHitCounts", 1, true) ~= nil, "uses the pure rule")
		check(body:find('ClassResources.gain(pool, "basic"', 1, true) ~= nil, "gains a basic hit once")
		check(body:find("swing.hit == true", 1, true) ~= nil, "only a landed hit")
		check(body:find("swing.mob", 1, true) ~= nil and body:find("swing.killer", 1, true) ~= nil, "enemies only")
		check(body:find("for ", 1, true) == nil, "one gain per swing, never a loop")
	end)
end
