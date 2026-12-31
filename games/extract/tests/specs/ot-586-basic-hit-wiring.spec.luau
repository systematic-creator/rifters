-- Tests: OT-586 basic weapon hits build class resources through the raid Swing handler
-- (spec 04 section 8, D318). The Swing handler calls ClassSkills.basicHit once with the
-- server's Melee.swing result, directly after the swing. Loaded by
-- games/extract/tests/run.luau. Do not run this file directly.
return function(ctx)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local fs = ctx.fs
	local SHARED = ctx.SHARED
	local SERVER = ctx.GAME .. "/shared/src/server/"
	local R = ctx.loadModule(SHARED .. "ClassResources.luau")

	local function count(haystack: string, needle: string): number
		local n = 0
		local at = 1
		while true do
			local found = haystack:find(needle, at, true)
			if not found then
				return n
			end
			n += 1
			at = found + #needle
		end
	end

	local function near(a: number, b: number, what: string)
		check(math.abs(a - b) < 1e-6, `{what}: expected {b}, got {a}`)
	end

	local function pool(classId: string): any
		return R.new(classId, R.modifiers({ {} }), 0)
	end

	-- The gain ClassSkills.basicHit makes for one Melee.swing result: it counts only a
	-- landed hit on a mob or a killer, then gains "basic" once. Mirrors the server rule
	-- so the amounts below run through the same pure ClassResources functions.
	local function applyBasicHit(p: any, swing: any, now: number): number
		if type(swing) ~= "table" then
			return 0
		end
		local target = if swing.mob ~= nil then "mob" elseif swing.killer ~= nil then "killer" else nil
		if not R.basicHitCounts({ landed = swing.hit == true, target = target, wasAlive = true }) then
			return 0
		end
		return R.gain(p, "basic", now)
	end

	test("OT-586 Swing handler calls ClassSkills.basicHit exactly once, directly after Melee.swing", function()
		local code = fs.readFile(SERVER .. "RaidManager.luau")
		check(
			code:find("local ClassSkills = require(script.Parent.ClassSkills)", 1, true) ~= nil,
			"RaidManager requires ClassSkills beside the other server modules"
		)
		eq(count(code, "ClassSkills.basicHit("), 1, "ClassSkills.basicHit is called exactly once")
		eq(count(code, "Melee.swing("), 1, "Melee.swing is called exactly once")
		local swingHandler = code:find('Remotes.on("Swing"', 1, true)
		check(swingHandler ~= nil, "the Swing handler exists")
		local swingAt = code:find("local swing = Melee.swing(", swingHandler, true)
		check(swingAt ~= nil, "the Swing handler calls Melee.swing")
		local basicAt = code:find("ClassSkills.basicHit(player, swing)", swingHandler, true)
		check(basicAt ~= nil, "the Swing handler calls ClassSkills.basicHit(player, swing)")
		check(basicAt > swingAt, "the basic hit call comes after Melee.swing")
		-- directly after: the call is on the line right after the Melee.swing call closes
		check(
			code:find("end)\n\t\tClassSkills.basicHit(player, swing)\n", swingAt, true) ~= nil,
			"ClassSkills.basicHit is the next line after Melee.swing"
		)
		-- and it runs before the knockout, kill and drive-off handling of that swing
		local handledAt = code:find("if swing and swing.result", swingAt, true)
		check(handledAt ~= nil and basicAt < handledAt, "the basic hit is counted before the swing is handled")
		-- no require cycle: ClassSkills never requires RaidManager
		local skills = fs.readFile(SERVER .. "ClassSkills.luau")
		check(skills:find("RaidManager", 1, true) == nil, "ClassSkills does not require RaidManager")
	end)

	test("OT-586 Build & Spend gains 4 per landed basic hit", function()
		for _, classId in { "knight", "sexton", "scrapper", "drover" } do
			local p = pool(classId)
			local start = p.value
			near(applyBasicHit(p, { hit = true, mob = {}, broke = false }, 1), 4, classId .. ": one landed mob hit")
			near(p.value, start + 4, classId .. ": the pool grew by 4")
			near(
				applyBasicHit(p, { hit = true, killer = "a_killer", broke = false }, 2),
				4,
				classId .. ": a landed killer hit"
			)
			near(p.value, start + 8, classId .. ": the pool grew by 4 again")
		end
	end)

	test("OT-586 Charges restore 1 charge per 3 landed basic hits", function()
		for _, classId in { "wayfarer", "prospector", "gizmo_tinker", "prankster", "void_salvager" } do
			local p = pool(classId)
			p.value = 0
			p.pipClock = 0
			applyBasicHit(p, { hit = true, mob = {}, broke = false }, 1)
			applyBasicHit(p, { hit = true, mob = {}, broke = false }, 2)
			eq(p.value, 0, classId .. ": two landed hits are progress only")
			near(p.pipClock, R.Families.charges.pipSeconds * 2 / 3, classId .. ": two thirds of a charge banked")
			applyBasicHit(p, { hit = true, mob = {}, broke = false }, 3)
			eq(p.value, 1, classId .. ": the third landed hit restores a charge")
			near(p.pipClock, 0, classId .. ": nothing left over")
		end
	end)

	test("OT-586 misses and no swing result give nothing", function()
		local buildSpend = pool("knight")
		local buildStart = buildSpend.value
		eq(applyBasicHit(buildSpend, { hit = false, broke = false }, 1), 0, "Build & Spend: a miss gives nothing")
		eq(buildSpend.value, buildStart, "Build & Spend: a miss leaves the pool unchanged")
		eq(applyBasicHit(buildSpend, nil, 2), 0, "Build & Spend: no swing result gives nothing")
		eq(buildSpend.value, buildStart, "Build & Spend: no swing result leaves the pool unchanged")

		local charges = pool("wayfarer")
		charges.value = 0
		charges.pipClock = 0
		eq(applyBasicHit(charges, { hit = false, broke = false }, 1), 0, "Charges: a miss gives nothing")
		eq(charges.value, 0, "Charges: a miss restores no charge")
		eq(charges.pipClock, 0, "Charges: a miss banks no progress")
		eq(applyBasicHit(charges, nil, 2), 0, "Charges: no swing result gives nothing")
		eq(charges.value, 0, "Charges: no swing result restores no charge")
		eq(charges.pipClock, 0, "Charges: no swing result banks no progress")
	end)

	test("OT-586 Steady Regen gains nothing from basic hits", function()
		for _, classId in { "runecaller", "lamplighter", "herbwarden", "circuit_adept" } do
			local p = pool(classId)
			p.value = 10
			eq(
				applyBasicHit(p, { hit = true, mob = {}, broke = false }, 1),
				0,
				classId .. ": a landed hit gives nothing"
			)
			eq(p.value, 10, classId .. ": the pool is unchanged by a landed hit")
			eq(applyBasicHit(p, { hit = false, broke = false }, 2), 0, classId .. ": a miss gives nothing")
			eq(applyBasicHit(p, nil, 3), 0, classId .. ": no swing result gives nothing")
			eq(p.value, 10, classId .. ": the pool is unchanged")
		end
	end)
end
