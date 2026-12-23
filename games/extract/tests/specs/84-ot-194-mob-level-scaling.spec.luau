-- Tests: OT-194 mob level scaling (health, damage, senses, cooldowns; caps and floors)
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local luau = _ExtractTestCtx.luau
	local test = _ExtractTestCtx.test

	local function ot194Tests()
		local env = table.clone(buildEnv)
		local Weighted = loadModule(SHARED .. "Weighted.luau", buildEnv)
		env.script = { Parent = { Config = Config, Weighted = Weighted } }
		env.require = function(m: any): any
			return m
		end
		local MobRules = loadModule(SHARED .. "MobRules.luau", env)
		local EnemyLevel = loadModule(SHARED .. "EnemyLevel.luau", env)
		local caps = MobRules.LevelCaps
		local mobs: { any } = {}
		local files = fs.readDir(SHARED .. "Mobs")
		table.sort(files)
		for _, file in files do
			if string.sub(file, -5) == ".luau" then
				table.insert(mobs, loadModule(SHARED .. "Mobs/" .. file))
			end
		end
		local function near(a: number, b: number, why: string)
			check(math.abs(a - b) < 1e-9, `{why}: expected {b}, got {a}`)
		end
		local LEVELS = { 1, 2, 5, 8, 16, 25, 40, 65 }

		test("OT-194 mob factors at levels 1, 5, 8, 25 and 65 match enemy_levels.md 4.2", function()
			local want = {
				[1] = { health = 0.88, damage = 0.92, senses = 0.98, cooldown = 1.02 },
				[5] = { health = 1, damage = 1, senses = 1, cooldown = 1 },
				[8] = { health = 1.09, damage = 1.06, senses = 1.015, cooldown = 0.985 },
				[25] = { health = 1.60, damage = 1.40, senses = 1.10, cooldown = 0.90 },
				[65] = { health = 1.60, damage = 1.50, senses = 1.20, cooldown = 0.85 },
			}
			for level, w in want do
				local s = EnemyLevel.mobScale(level)
				for stat, v in w do
					near(s[stat], v, `level {level} {stat}`)
				end
			end
			eq(caps.HealthMul, Config.Enemy.Mob.health[3], "the health cap is the doc's range max")
			eq(caps.Hit, Config.Enemy.MobHitCap, "the hit cap is Config.Enemy.MobHitCap")
		end)

		test("OT-194 level 5 is today's mob exactly; the registry data is never written", function()
			check(#mobs > 0, "registry mobs found")
			for _, mob in mobs do
				local before = mob.stats.health
				check(rawequal(MobRules.levelled(mob, EnemyLevel.mobScale(5)), mob), mob.id .. ": level 5 is the data")
				for _, level in LEVELS do
					MobRules.levelled(mob, EnemyLevel.mobScale(level))
				end
				eq(mob.stats.health, before, mob.id .. ": registry health untouched")
			end
		end)

		test("OT-194 health, hits and senses scale inside the caps; speeds and windups never move", function()
			for _, mob in mobs do
				for _, level in LEVELS do
					local s = EnemyLevel.mobScale(level)
					local lm = MobRules.levelled(mob, s)
					local base = mob.stats.health
					local h = lm.stats.health
					check(h <= base * caps.HealthMul and h <= caps.HealthMax, `{mob.id} L{level}: health {h}`)
					check(math.abs(h - base * s.health) <= 0.5, `{mob.id} L{level}: health is base x factor`)
					for field, v in mob.stats do
						if field ~= "health" then
							eq(lm.stats[field], v, `{mob.id} L{level}: stats.{field}`)
						end
					end
					near(lm.senses.aggro, mob.senses.aggro * s.senses, `{mob.id} L{level}: aggro`)
					near(lm.senses.aggroLit, mob.senses.aggroLit * s.senses, `{mob.id} L{level}: aggroLit`)
					near(lm.senses.hearing, mob.senses.hearing * s.senses, `{mob.id} L{level}: hearing`)
					eq(lm.senses.leash, mob.senses.leash, `{mob.id} L{level}: leash`)
					for i, a in mob.attacks do
						local b = lm.attacks[i]
						eq(b.windup, a.windup, `{mob.id} L{level}: {a.id} windup`)
						eq(b.range, a.range, `{mob.id} L{level}: {a.id} range`)
						if type(a.damage) == "number" then
							check(b.damage <= caps.Hit, `{mob.id} L{level}: {a.id} hit {b.damage}`)
							near(b.damage, math.min(caps.Hit, a.damage * s.damage), `{mob.id} L{level}: {a.id} damage`)
						end
					end
				end
			end
		end)

		test("OT-194 floors: windup 0.4, cooldown 1.2 and the player's 15 health at every level", function()
			local fake = {
				id = "fake",
				stats = { health = 90 },
				senses = { aggro = 30, aggroLit = 40, hearing = 20, leash = 60 },
				attacks = {
					{ id = "swipe", damage = 14, windup = 0.4, cooldown = 1.3 },
					{ id = "nip", damage = 4, windup = 0.5, cooldown = 1.0 },
					{ id = "slam", damage = 20, windup = 0.6, cooldown = 3 },
				},
			}
			local top = MobRules.levelled(fake, EnemyLevel.mobScale(65))
			eq(top.stats.health, 144, "90 health reaches the 144 cap")
			eq(top.attacks[1].damage, 15, "14 x 1.5 caps at 15")
			eq(top.attacks[1].cooldown, 1.2, "1.3 x 0.85 stops at 1.2")
			eq(top.attacks[2].cooldown, 1.0, "a base under 1.2 never drops")
			eq(top.attacks[3].damage, 20, "a base above the cap is kept, not raised")
			near(top.attacks[3].cooldown, 2.55, "a long cooldown shortens")
			eq(top.attacks[1].windup, 0.4, "windup stays at its floor")
			local floor = Config.Mobs.PlayerHealthFloor
			for _, mob in mobs do
				for _, level in LEVELS do
					local lm = MobRules.levelled(mob, EnemyLevel.mobScale(level))
					for _, a in lm.attacks do
						if type(a.damage) == "number" and a.damage > 0 then
							local health = 100
							for _ = 1, 200 do
								health -= MobRules.clampDamage(health, a.damage, floor)
							end
							check(health >= floor, `{mob.id} L{level}: {a.id} takes a player to {health}`)
						end
					end
				end
			end
		end)

		test("OT-194 MobRuntime levels once at spawn; mob_budget checks 1 to 65", function()
			local rt = fs.readFile(GAME .. "/shared/src/server/MobRuntime.luau")
			local levelAt = string.find(rt, "rules().levelled(data, EnemyLevel.mobScale(level))", 1, true) or 0
			local healthAt = string.find(rt, "local health: number = data.stats.health", 1, true) or 0
			check(levelAt > 0 and healthAt > levelAt, "levelled before the spawn's health is read")
			check(string.find(rt, 'm:SetAttribute("ex_level", level)', 1, true) ~= nil, "ex_level from the same roll")
			local _, rolls = string.gsub(rt, 'levelForSpawn%("mob"', "")
			eq(rolls, 1, "one roll per spawn")
			check(string.find(rt, "brain.mob = mob.data", 1, true) ~= nil, "the brain reads the levelled data")
			local Budget =
				luau.load(fs.readFile(GAME .. "/tools/mob_budget.luau"), { debugName = "mob_budget" })("module")
			for _, mob in mobs do
				local problems = Budget.levelCheck(mob, MobRules, EnemyLevel, 65)
				eq(#problems, 0, mob.id .. ": " .. table.concat(problems, "; "))
			end
			-- a broken levelled() (no caps, no level-5 identity) is caught
			local broken = {
				LevelCaps = caps,
				levelled = function(data: any, scale: any): any
					local out = table.clone(data)
					out.stats = table.clone(data.stats)
					out.stats.health = data.stats.health * scale.health * 2
					return out
				end,
			}
			check(#Budget.levelCheck(mobs[1], broken, EnemyLevel, 65) > 0, "uncapped health is caught")
		end)
	end
	ot194Tests()
end
