-- Tests: OT-190 enemy levels
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local SHARED = _ExtractTestCtx.SHARED
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	-- OT-190: enemy levels and region level bands (docs/enemy_levels.md sections 2 to 6) ----------
	local function ot190Tests()
		local function levelModule(file: string): any
			local env = table.clone(buildEnv)
			env.script = { Parent = { Config = "Config" } }
			env.require = function(name: string): any
				return if name == "Config" then Config else error("unexpected require " .. tostring(name))
			end
			return loadModule(SHARED .. file, env)
		end
		local function nearLv(a: number, b: number, tol: number, why: string)
			check(math.abs(a - b) <= tol, `{why}: expected {b}, got {a}`)
		end

		test("OT-190 LevelBands: tier bands, validation and the status word", function()
			local LB = levelModule("LevelBands.luau")
			eq(Config.Enemy.L0, 5, "today's data is level 5")
			local want = { { 1, 8 }, { 7, 16 }, { 15, 25 }, { 24, 35 }, { 34, 45 }, { 44, 55 }, { 54, 65 }, { 64, 75 } }
			for tier, w in want do
				local b = LB.bandFor(tier)
				eq(b and b.min, w[1], `tier {tier} min`)
				eq(b and b.max, w[2], `tier {tier} max`)
			end
			eq(LB.bandFor(9).min, 74, "tier 9 follows the rule: 10 after tier 8")
			eq(LB.mid(LB.bandFor(1)), 4.5, "starter mid")
			eq(LB.mid(LB.bandFor(2)), 11.5, "tier 2 mid")
			eq(LB.bandFor(0), nil, "no tier 0")
			eq(LB.bandFor(1.5), nil, "tiers are whole")
			-- a region without a tier is a tier-1 starter region
			local starter = LB.regionBand({ id = "slasher_town" })
			eq(starter.min, 1, "default tier 1 min")
			eq(starter.max, 8, "default tier 1 max")
			eq(LB.regionBand({ tier = 2, levelBand = { 8, 15 } }).min, 8, "an own band wins")
			eq(#LB.validate({ id = "x" }), 0, "no tier, no band: valid")
			eq(#LB.validate({ tier = 2, levelBand = { 5, 18 } }), 0, "inside the slack of 2")
			check(#LB.validate({ tier = 2, levelBand = { 4, 16 } }) > 0, "below tierMin - 2")
			check(#LB.validate({ tier = 2, levelBand = { 7, 19 } }) > 0, "above tierMax + 2")
			check(#LB.validate({ tier = 5, levelBand = { 33, 47 } }) == 0, "a width of 14 is allowed")
			check(#LB.validate({ tier = 7, levelBand = { 52, 67 } }) > 0, "a width over 14 is not")
			check(#LB.validate({ tier = 1, levelBand = { 6, 3 } }) > 0, "min above max")
			check(#LB.validate({ tier = 1, levelBand = { 0, 3 } }) > 0, "min below 1")
			check(#LB.validate({ tier = 1, levelBand = { 1.5, 3 } }) > 0, "whole levels")
			check(#LB.validate({ tier = 0 }) > 0, "tier from 1")
			check(#LB.validate({ tier = "1" }) > 0, "tier is a number")
			local b = LB.bandFor(1)
			eq(LB.status(1, b), "in_range", "level 1 in the starter band")
			eq(LB.status(8, b), "in_range", "the band's max is in range")
			eq(LB.status(9, b), "outgrown", "above the max")
			eq(LB.status(6, LB.bandFor(2)), "under", "under tier 2")
		end)

		test("OT-190 EnemyLevel: the nudge, the roll stays in the band and is seeded", function()
			local EL = levelModule("EnemyLevel.luau")
			local LB = levelModule("LevelBands.luau")
			local starter = LB.bandFor(1)
			eq(EL.nudge(starter, 1), -1, "a solo level-1 player: nudge -1")
			eq(EL.nudge(starter, 7.84), 1, "average 7.84: +1")
			eq(EL.nudge(starter, 7.8), 0, "average 7.8: 0")
			eq(EL.nudge(starter, 50), 1, "never more than +1")
			eq(EL.nudge(starter, nil), 0, "no average, no nudge")
			eq(EL.nudge(LB.bandFor(2), 14.84), 1, "tier 2: +1 from 14.84")
			eq(EL.round(2.5), 3, "half away from zero")
			eq(EL.round(-2.5), -3, "half away from zero (negative)")
			eq(EL.round(-0.4), 0, "small negatives round to 0")
			local seenLv: { [number]: boolean } = {}
			local rolls: { [number]: boolean } = {}
			for tier = 1, 8 do
				local band = LB.bandFor(tier)
				for _, avg in { 1, 4.5, 7.84, 12, 30, 50 } do
					for r = 1, 25 do
						for _, kind in { "killer", "mob" } do
							for i = 1, 4 do
								local level, info = EL.roll(`raid{r}:region{tier}`, band, avg, kind, i)
								check(level >= band.min and level <= band.max, "the level is inside the band")
								check(level % 1 == 0, "a whole level")
								eq(info.base, math.ceil(LB.mid(band)), "base = ceil(mid)")
								check(math.abs(info.raidRoll) <= 1 and math.abs(info.spawnRoll) <= 1, "rolls -1 to +1")
								rolls[info.raidRoll + info.spawnRoll] = true
								local again = EL.roll(`raid{r}:region{tier}`, band, avg, kind, i)
								eq(again, level, "the same seed gives the same level")
								if tier == 1 and avg == 4.5 then
									seenLv[level] = true
								end
							end
						end
					end
				end
			end
			for v = -2, 2 do
				check(rolls[v], `raidRoll + spawnRoll reaches {v}`)
			end
			for level = 3, 7 do
				check(seenLv[level], `the starter band rolls level {level} (5 +/- 2)`)
			end
			eq(EL.roll("r:x", starter, 4.5, "mob", 1), EL.roll("r:x", starter, 4.5, "mob", 1), "replayable")
			-- the raid roll is shared by every spawn of a kind; the spawn roll moves per enemy
			local _, a = EL.roll("raidA:slasher_town", starter, 4.5, "killer", 1)
			local _, b = EL.roll("raidA:slasher_town", starter, 4.5, "killer", 2)
			eq(a.raidRoll, b.raidRoll, "one raid roll per raid and kind")
			eq(EL.hash("abc"), 440920331, "FNV-1a 32 of abc")
			eq(EL.hash(""), 2166136261, "FNV-1a 32 offset basis")
		end)

		test("OT-190 EnemyLevel: scale factors, the worked examples, hit caps and loot tiers", function()
			local EL = levelModule("EnemyLevel.luau")
			local levels = { 1, 5, 8, 20, 40 }
			local examples = {
				{ "killer", "health", 900, { 792, 900, 981, 1305, 1845 }, 0.5 },
				{ "killer", "damage", 40, { 38, 40, 41, 46, 54 }, 0.5 },
				{ "killer", "senses", 90, { 88, 90, 91, 97, 106 }, 0.5 },
				{ "mob", "health", 30, { 26, 30, 33, 43, 48 }, 0.5 },
				{ "mob", "damage", 6, { 5.5, 6, 6.4, 7.8, 9 }, 0.05 },
			}
			for _, row in examples do
				for i, level in levels do
					local scale = if row[1] == "killer" then EL.killerScale(level) else EL.mobScale(level)
					nearLv(row[3] * scale[row[2]], row[4][i], row[5], `{row[1]} {row[2]} {row[3]} at level {level}`)
				end
			end
			-- the stated ranges
			nearLv(EL.killerScale(65).health, 2.20, 1e-9, "killer health tops out at x2.20")
			nearLv(EL.killerScale(1).health, 0.88, 1e-9, "killer health at level 1")
			nearLv(EL.killerScale(25).damage, 1.20, 1e-9, "killer damage at level 25")
			nearLv(EL.killerScale(65).damage, 1.60, 1e-9, "killer damage range max")
			nearLv(EL.killerScale(65).senses, 1.25, 1e-9, "killer senses range max")
			nearLv(EL.killerScale(65).cooldown, 0.80, 1e-9, "killer cooldowns range min")
			nearLv(EL.killerScale(1).cooldown, 1.02, 1e-9, "killer cooldowns at level 1")
			nearLv(EL.mobScale(65).health, 1.60, 1e-9, "mob health at most 1.6 times")
			nearLv(EL.mobScale(65).damage, 1.50, 1e-9, "mob damage range max")
			nearLv(EL.mobScale(65).senses, 1.20, 1e-9, "mob senses range max")
			nearLv(EL.mobScale(65).cooldown, 0.85, 1e-9, "mob cooldowns range min")
			for level = 1, 65 do
				for _, s in { EL.killerScale(level), EL.mobScale(level) } do
					for _, k in { "speed", "windup", "recovery", "range" } do
						eq(s[k], 1, `{k} never scales (level {level})`)
					end
				end
				check(EL.mobScale(level).health * 90 <= 144, "a scaled mob has at most 144 health")
				for base = 1, 60 do
					check(EL.killerHit(base, level) <= 60, `no killer hit over 60 (base {base}, level {level})`)
				end
				for base = 1, 10 do
					check(EL.mobHit(base, level) <= 15, `no mob hit over 15 (base {base}, level {level})`)
				end
			end
			eq(EL.killerHit(60, 65), 60, "a 60 hit stays 60")
			nearLv(EL.killerHit(40, 25), 48, 1e-9, "below the cap a hit scales")
			for level, tier in { [1] = 1, [8] = 1, [9] = 2, [16] = 2, [17] = 3, [41] = 6, [65] = 6 } do
				eq(EL.lootTier(level), tier, `loot tier at level {level}`)
			end
		end)

		test("OT-190 EnemyLevel: the outgrown edge and the reward taper table", function()
			local EL = levelModule("EnemyLevel.luau")
			for d, e in { [-5] = 0, [0] = 0, [10] = 0.05, [20] = 0.10, [35] = 0.10 } do
				nearLv(EL.edge(d), e, 1e-9, `edge at d = {d}`)
			end
			local taper = { [2] = 1, [4] = 0.88, [6] = 0.76, [8] = 0.64, [10] = 0.52, [12] = 0.40, [14] = 0.28 }
			for d, t in taper do
				nearLv(EL.taper(d), t, 1e-9, `taper at d = {d}`)
			end
			for _, d in { 15, 20, 40 } do
				eq(EL.taper(d), 0.25, `taper floor at d = {d}`)
			end
			for _, d in { -10, 0, 1 } do
				eq(EL.taper(d), 1, `no taper in or under the band (d = {d})`)
			end
			nearLv(EL.taper(3), 0.94, 1e-9, "the taper starts after the grace of 2")
		end)
	end
	ot190Tests()
end
