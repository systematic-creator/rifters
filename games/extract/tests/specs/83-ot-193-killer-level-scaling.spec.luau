-- Tests: OT-193 killer level scaling (health, attack damage, senses, ability cooldowns)
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local KillerKnockout = _ExtractTestCtx.KillerKnockout
	local KillerSchema = _ExtractTestCtx.KillerSchema
	local archetypes = _ExtractTestCtx.archetypes
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local killerIds = _ExtractTestCtx.killerIds
	local luau = _ExtractTestCtx.luau
	local test = _ExtractTestCtx.test

	local function ot193Tests()
		local Enemy = Config.Enemy
		local CAP = Enemy.KillerHitCap
		local function near(a: number, b: number, why: string)
			check(math.abs(a - b) < 1e-9, `{why}: expected {b}, got {a}`)
		end

		test("OT-193 factors at levels 1, 5, 8, 25 and 65 match enemy_levels.md 4.1", function()
			local want = {
				[1] = { health = 0.88, damage = 0.96, senses = 0.98, cooldown = 1.02 },
				[5] = { health = 1, damage = 1, senses = 1, cooldown = 1 },
				[8] = { health = 1.09, damage = 1.03, senses = 1.015, cooldown = 0.985 },
				[25] = { health = 1.60, damage = 1.20, senses = 1.10, cooldown = 0.90 },
				[65] = { health = 2.20, damage = 1.60, senses = 1.25, cooldown = 0.80 },
			}
			local k = archetypes.masked_slasher
			for level, w in want do
				local s = KillerSchema.levelScale(k, level, Enemy)
				for stat, v in w do
					near(s[stat], v, `level {level} {stat}`)
				end
				for _, fixed in { "speed", "windup", "recovery", "range" } do
					eq(s[fixed], 1, `level {level}: {fixed} never scales`)
				end
			end
			-- no level (or a bad one) is level 5
			for _, bad in { nil, "6", 0 / 0, math.huge } :: { any } do
				local s = KillerSchema.levelScale(k, bad, Enemy)
				eq(s.health, 1, "no level: health x1")
				eq(s.damage, 1, "no level: damage x1")
			end
		end)

		test("OT-193 level 5 is today's killer exactly; speeds, windup and recovery never move", function()
			for _, id in killerIds do
				local k = archetypes[id]
				local same = KillerSchema.levelled(k, KillerSchema.levelScale(k, 5, Enemy), CAP)
				check(rawequal(same, k), id .. ": level 5 is the very same data")
				local none = KillerSchema.levelled(k, KillerSchema.levelScale(k, nil, Enemy), CAP)
				check(rawequal(none, k), id .. ": no level behaves as level 5")
				for _, level in { 1, 2, 8, 16, 25, 40, 65 } do
					local s = KillerSchema.levelScale(k, level, Enemy)
					local lk = KillerSchema.levelled(k, s, CAP)
					for field, v in k.movement do
						eq(lk.movement[field], v, `{id} L{level}: movement.{field}`)
					end
					check(lk.movement.runSpeed < Config.SprintSpeed, `{id} L{level}: run below sprint`)
					for i, a in k.attacks do
						local b = lk.attacks[i]
						for _, f in
							{ "windup", "recovery", "triggerRange", "hitRange", "lungeSpeed", "lungeTime", "cooldown" }
						do
							eq(b[f], a[f], `{id} L{level}: {a.id}.{f}`)
						end
						check(b.damage <= math.max(CAP, a.damage), `{id} L{level}: {a.id} hit at most {CAP}`)
						near(b.damage, math.min(CAP, a.damage * s.damage), `{id} L{level}: {a.id} damage`)
					end
					for i, a in k.abilities do
						for f, v in a do
							if f ~= "cooldown" then
								eq(lk.abilities[i][f], v, `{id} L{level}: ability {a.id}.{f} (damage and speeds stay)`)
							end
						end
						if type(a.cooldown) == "number" then
							near(lk.abilities[i].cooldown, a.cooldown * s.cooldown, `{id} L{level}: cooldown`)
						end
					end
					near(lk.toughness.health, k.toughness.health * s.health, `{id} L{level}: health`)
					eq(lk.toughness.regenPerSecond, k.toughness.regenPerSecond, `{id} L{level}: regen unchanged`)
					eq(lk.toughness.stunThreshold, k.toughness.stunThreshold, `{id} L{level}: stun unchanged`)
					near(lk.senses.sightLit, k.senses.sightLit * s.senses, `{id} L{level}: sightLit`)
					near(lk.senses.sightDark, k.senses.sightDark * s.senses, `{id} L{level}: sightDark`)
					near(lk.senses.hearing, k.senses.hearing * s.senses, `{id} L{level}: hearing`)
					eq(lk.senses.close, k.senses.close, `{id} L{level}: close never changes`)
					eq(lk.senses.fov, k.senses.fov, `{id} L{level}: fov never changes`)
				end
				-- the shared archetype data is never written
				eq(archetypes[id].toughness.health, k.toughness.health, id .. ": archetype untouched")
			end
		end)

		test("OT-193 the 3-knockout loop is unchanged by a level", function()
			local cfg = Config.Knockout
			for _, id in killerIds do
				local k = archetypes[id]
				for _, level in { 1, 25, 65 } do
					local s = KillerSchema.levelScale(k, level, Enemy)
					local lk = KillerSchema.levelled(k, s, CAP)
					local a = KillerKnockout.newLife(k.toughness, k.movement, k.attacks, cfg, 0)
					local b = KillerKnockout.newLife(lk.toughness, lk.movement, lk.attacks, cfg, 0)
					near(b.maxHealth, a.maxHealth * s.health, `{id} L{level}: only health moves`)
					local now = 0
					for step = 1, cfg.KnockoutsBeforeDeath + 1 do
						now += 1000
						local ra = KillerKnockout.onBarEmpty(a, now, cfg)
						local rb = KillerKnockout.onBarEmpty(b, now, cfg)
						eq(rb, ra, `{id} L{level}: bar {step} gives the same result`)
						eq(b.stage, a.stage, `{id} L{level}: same stage`)
					end
					eq(b.knockouts, cfg.KnockoutsBeforeDeath, `{id} L{level}: three knockouts, then dead`)
				end
			end
		end)

		test("OT-193 levelScale override: a rate per killer, never past the ranges", function()
			local base = archetypes.masked_slasher
			local function withScale(ls: any): any
				local k = table.clone(base)
				k.levelScale = ls
				return k
			end
			local abilityIds = { "burst", "blink", "lurch", "trap", "stalk_freeze", "veil", "scream", "lure" }
			local function valid(k: any): boolean
				local ok, errs = KillerSchema.validate(k, abilityIds)
				local levelErrs = 0
				for _, e in errs do
					if string.find(e, "levelScale", 1, true) then
						levelErrs += 1
					end
				end
				return ok or levelErrs == 0
			end
			check(valid(withScale({ health = 0.04 })), "a health rate")
			check(valid(withScale({ cooldown = -0.008, senses = 0 })), "cooldown and a flat senses rate")
			check(not valid(withScale({ speed = 0.01 })), "speed has no rate")
			check(not valid(withScale({ health = 0.2 })), "too steep")
			check(not valid(withScale({ cooldown = 0.01 })), "cooldowns never grow with level")
			check(not valid(withScale("fast")), "not a table")
			local k = withScale({ health = 0.05 })
			near(KillerSchema.levelScale(k, 9, Enemy).health, 1.2, "the override rate is used")
			eq(KillerSchema.levelScale(k, 65, Enemy).health, Enemy.Killer.health[3], "still clamped to the range")
			eq(KillerSchema.levelScale(k, 1, Enemy).health, 0.85, "and the floor")
		end)

		test("OT-193 KillerAI applies the scale once from ex_level; killer_balance checks 1 to 65", function()
			local ai = fs.readFile(GAME .. "/shared/src/server/KillerAI.luau")
			check(
				string.find(ai, "KillerSchema.levelled(k, KillerSchema.levelScale(k, lv, Config.Enemy)", 1, true) ~= nil,
				"the levelled archetype"
			)
			check(string.find(ai, "Config.Enemy.KillerHitCap", 1, true) ~= nil, "with the per-hit cap")
			local setAt = string.find(ai, 'model:SetAttribute("ex_level", level)', 1, true) or 0
			local applyAt = string.find(ai, "applyLevel(level)", setAt, true) or 0
			check(setAt > 0 and applyAt > setAt, "applied right after ex_level is set")
			check(string.find(ai, "if level == nil then", 1, true) ~= nil, "only once")
			local Balance =
				luau.load(fs.readFile(GAME .. "/tools/killer_balance.luau"), { debugName = "killer_balance" })("module")
			for _, id in killerIds do
				local problems, samples = Balance.levelCheck(archetypes[id], KillerSchema, Config, 65)
				eq(#problems, 0, id .. ": " .. table.concat(problems, "; "))
				eq(#samples, #Balance.LevelSamples, id .. ": a row per sample level")
			end
		end)
	end
	ot193Tests()
end
