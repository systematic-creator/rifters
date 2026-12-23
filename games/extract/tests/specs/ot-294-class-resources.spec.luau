-- Tests: OT-294 (D171), class resource pools: the three families, the 13 class mappings,
-- pool rules (regen, build and decay, pips), skill costs, the shared Resource stat modifiers
-- and their caps, and the server's spend-once and refuse rules in ClassSkills.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-294 class resources")

	local R = loadModule(SHARED .. "ClassResources.luau")
	local K = loadModule(SHARED .. "ClassKits.luau")
	local SERVER = GAME .. "/shared/src/server/"
	local CLIENT = GAME .. "/shared/src/client/"

	-- ticks a pool like the server does (every 0.25 s) from `from` to `to`
	local function run(p: any, from: number, to: number)
		local t = from
		while t < to - 1e-9 do
			local nextT = math.min(to, t + 0.25)
			R.tick(p, t, nextT)
			t = nextT
		end
	end

	local function codeOf(path: string): string
		-- the source without comments, so a check never passes on a comment
		local src = fs.readFile(path)
		src = src:gsub("%-%-%[%[.-%]%]", "")
		return (src:gsub("%-%-[^\n]*", ""))
	end

	test("ot-294: three families and all 13 D171 class mappings", function()
		eq(table.concat(R.FamilyOrder, ","), "steady_regen,build_spend,charges", "families")
		local expected = {
			runecaller = { "steady_regen", "Mana" },
			lamplighter = { "steady_regen", "Lumens" },
			herbwarden = { "steady_regen", "Verdance" },
			circuit_adept = { "steady_regen", "Volt" },
			knight = { "build_spend", "Valor" },
			sexton = { "build_spend", "Resolve" },
			scrapper = { "build_spend", "Torque" },
			drover = { "build_spend", "Grit" },
			wayfarer = { "charges", "Focus" },
			prospector = { "charges", "Charges" },
			gizmo_tinker = { "charges", "Cells" },
			prankster = { "charges", "Gags" },
			void_salvager = { "charges", "Pulse" },
		}
		local n = 0
		for id in R.Classes do
			n += 1
			check(expected[id] ~= nil, "an unexpected class " .. id)
		end
		eq(n, 13, "13 class mappings")
		for id, want in expected do
			local family, name = R.forClass(id)
			eq(family, want[1], id .. " family")
			eq(name, want[2], id .. " name")
		end
		-- every class with a kit today has a pool
		for id in K.Kits do
			check(R.Classes[id] ~= nil, id .. " (a kit) has a resource")
		end
		local family, name = R.forClass(nil)
		eq(family, "steady_regen", "no class: a steady pool")
		eq(name, "Energy", "no class: Energy")
		eq(select(2, R.forClass("not_a_class")), "Energy", "unknown class falls back")
	end)

	test("ot-294: steady regen starts full and refills over time", function()
		local p = R.new("runecaller", nil, 0)
		eq(p.value, 100, "starts full")
		check(R.spend(p, 40, 0), "spends")
		eq(R.shown(p), 60, "60 left")
		R.tick(p, 0, 5)
		eq(R.shown(p), 80, "4 per second")
		R.tick(p, 5, 100)
		check(R.shown(p) <= 100 and R.shown(p) >= 99, "a long gap is clamped, and never past max")
		R.tick(p, 100, 200)
		eq(R.shown(p), 100, "capped at max")
		eq(R.gain(p, "hit", 200), 0, "hits do nothing for steady pools")
	end)

	test("ot-294: build & spend starts low, builds from hits and dodges, decays to rest", function()
		local p = R.new("knight", nil, 0)
		eq(p.value, 30, "starts low (30 %) so the first skill can be cast")
		check(R.gain(p, "hit", 1) > 0, "a hit builds")
		check(R.gain(p, "dodge", 1) > 0, "a dodge builds")
		check(R.gain(p, "parry", 1) > 0, "a parry builds")
		eq(R.gain(p, "crit", 1), 0, "crits do not build Valor")
		eq(R.shown(p), 30 + 12 + 10 + 15, "the gains add up")
		for _ = 1, 20 do
			R.gain(p, "hit", 1)
		end
		eq(R.shown(p), 100, "capped at max")
		R.tick(p, 1, 5)
		eq(R.shown(p), 100, "no decay in combat (under 6 s since the last gain)")
		R.tick(p, 7, 12)
		eq(R.shown(p), 80, "decays 4 per second out of combat")
		R.tick(p, 12, 1000)
		check(R.shown(p) >= 30, "a long gap is clamped")
		for t = 1000, 1100 do
			R.tick(p, t, t + 1)
		end
		eq(R.shown(p), 30, "decay stops at the resting level")
		check(R.spend(p, 25, 2000), "spends below rest")
		R.tick(p, 2000, 3000)
		eq(R.shown(p), 5, "decay never raises a pool")
	end)

	test("ot-294: charges are pips that recover one at a time, faster on a crit or stealth", function()
		local p = R.new("wayfarer", nil, 0)
		eq(p.max, 3, "3 pips")
		eq(p.value, 3, "starts full")
		check(R.spend(p, 2, 0), "spends 2 pips")
		eq(R.shown(p), 1, "1 left")
		run(p, 0, 11)
		eq(R.shown(p), 1, "not yet")
		run(p, 11, 12)
		eq(R.shown(p), 2, "a pip every 12 s")
		R.gain(p, "crit", 12)
		R.gain(p, "stealth", 12)
		eq(R.shown(p), 3, "two half-pips make a pip")
		R.gain(p, "crit", 12)
		eq(R.shown(p), 3, "never past max")
		eq(p.pipClock, 0, "no banked time at max")
		eq(R.gain(p, "hit", 12), 0, "hits do not refill pips")
	end)

	test("ot-294: costs follow cooldowns, and every kit skill is payable from a fresh pool", function()
		eq(R.costOf("charges", { cooldown = 10 }), 1, "a small skill: 1 pip")
		eq(R.costOf("charges", { cooldown = 30 }), 2, "a big skill: 2 pips")
		eq(R.costOf("steady_regen", { cooldown = 10 }), 15, "minimum 15")
		eq(R.costOf("build_spend", { cooldown = 40 }), 50, "maximum 50")
		eq(R.costOf("steady_regen", { cooldown = 0 / 0 }), 15, "NaN cooldown is the minimum")
		for id, k in K.Kits do
			local family = R.forClass(id)
			local p = R.new(id, nil, 0)
			for _, s in k.skills do
				local cost = R.costOf(family, s)
				check(cost >= 1 and cost <= R.maxOf(family), `{id} {s.id}: a sane cost`)
				if family ~= "build_spend" then
					check(R.canSpend(p, cost), `{id} {s.id}: payable from a fresh pool`)
				end
			end
			if family == "build_spend" then
				local cheapest = math.huge
				for _, s in k.skills do
					cheapest = math.min(cheapest, R.costOf(family, s))
				end
				check(R.canSpend(p, cheapest), id .. ": the cheapest skill is payable at the start")
			end
		end
		for _, s in K.Default.skills do
			check(R.canSpend(R.new(nil, nil, 0), R.costOf("steady_regen", s)), "the Default kit is payable")
		end
	end)

	test("ot-294: the shared Resource stat scales pools and stays inside its caps", function()
		eq(R.maxOf("steady_regen", { maxResourceBonus = 10 }), 110, "+10 % pool")
		eq(R.maxOf("steady_regen", { maxResourceBonus = 900 }), 125, "+25 % at most")
		eq(R.maxOf("charges", { maxResourceBonus = 12.5 }), 4, "+1 pip")
		eq(R.maxOf("charges", { maxResourceBonus = 999 }), R.MaxPips, "5 pips at most")
		local m = R.modifiers({
			{ maxResourceBonus = 20, resourceRegenMult = 20, resourceGainMult = 20 },
			{ maxResourceBonus = 20, resourceRegenMult = 0 / 0, resourceGainMult = -50 },
			{ resourceGainMult = math.huge },
		})
		for key, cap in R.Caps do
			check(m[key] >= 0 and m[key] <= cap, key .. " clamped to its cap")
		end
		eq(m.maxResourceBonus, 25, "summed, then capped")
		eq(m.resourceRegenMult, 20, "NaN adds nothing")

		local fast = R.new("runecaller", { resourceRegenMult = 25 }, 0)
		local slow = R.new("runecaller", nil, 0)
		R.spend(fast, 50, 0)
		R.spend(slow, 50, 0)
		R.tick(fast, 0, 4)
		R.tick(slow, 0, 4)
		eq(R.shown(slow), 66, "base regen")
		eq(R.shown(fast), 70, "regen +25 %")
		local strong = R.new("knight", { resourceGainMult = 25 }, 0)
		R.gain(strong, "hit", 0)
		eq(R.shown(strong), 30 + 15, "gain +25 %")
		local pips = R.new("prospector", { resourceRegenMult = 25 }, 0)
		R.spend(pips, 1, 0)
		run(pips, 0, 9.75)
		eq(R.shown(pips), 3, "pip recovery +25 %")
	end)

	test("ot-294: a refused cast spends nothing and a cast spends exactly once", function()
		local p = R.new("knight", nil, 0)
		check(not R.spend(p, 50, 0), "too little: refused")
		eq(R.shown(p), 30, "refused spends nothing")
		check(R.spend(p, 30, 0), "exactly enough")
		eq(R.shown(p), 0, "spent once")
		check(not R.canSpend(p, 1), "empty")
		check(not R.canSpend(p, -1), "a negative cost is refused")

		-- the server: check the pool before the effect, spend it after, once, and refuse with a message
		local code = codeOf(SERVER .. "ClassSkills.luau")
		local useAt = code:find("function ClassSkills.use(", 1, true)
		check(useAt ~= nil, "ClassSkills.use")
		local body = code:sub(useAt :: number, code:find("function ClassSkills.dodge(", 1, true) :: number)
		local checkAt = body:find("if not ClassResources.canSpend(pool, cost) then", 1, true)
		local refuseAt = body:find('return nil, "resource"', 1, true)
		local effectAt = body:find('if effect.kind == "strike" then', 1, true)
		local spendAt = body:find("ClassResources.spend(pool, cost, now)", 1, true)
		check(checkAt and refuseAt and effectAt and spendAt, "check, refuse, effect and spend are all there")
		check((checkAt :: number) < (effectAt :: number), "the pool is checked before the effect")
		check((refuseAt :: number) < (effectAt :: number), "a refused cast returns before the effect")
		check((spendAt :: number) > (effectAt :: number), "the pool is spent after the effect")
		local _, spends = body:gsub("ClassResources%.spend%(", "")
		eq(spends, 1, "one spend per cast")
		check(code:find('why == "resource"', 1, true) ~= nil, "a clear refusal message")
		check(code:find('gain(player, "dodge", 1)', 1, true) ~= nil, "dodges build")
		check(code:find('gain(player, "hit", math.min(hits, 3))', 1, true) ~= nil, "skill hits build")
		for _, attr in { "ClassResource", "ClassResourceMax", "ClassResourceName", "ClassResourceFamily" } do
			check(code:find(`SetAttribute("{attr}"`, 1, true) ~= nil, "publishes " .. attr)
		end
		check(code:find("ClassResources.tick(pool, s.tickAt, now)", 1, true) ~= nil, "the server ticks the pools")
	end)

	test("ot-294: the client only draws the server's attributes", function()
		local code = codeOf(CLIENT .. "ClassKitClient.luau")
		check(not code:find('SetAttribute("ClassResource', 1, true), "the client never sets a resource")
		check(not code:find("ClassResources.spend", 1, true), "the client never spends")
		check(not code:find("ClassResources.tick", 1, true), "the client never ticks a pool")
		check(code:find('GetAttribute("ClassResource")', 1, true) ~= nil, "reads the value")
		check(
			code:find("resourceLabel.Text = `{name} {value}/{max}`", 1, true) ~= nil,
			"a text label, not colour alone"
		)
		check(code:find("ClassResources.family(family).pips", 1, true) ~= nil, "pips for charges classes")
		-- no new remote: the resource rides on attributes
		local net = fs.readFile(SHARED .. "Net.luau")
		check(not net:find("ClassResource", 1, true), "no new remote")
	end)
end
