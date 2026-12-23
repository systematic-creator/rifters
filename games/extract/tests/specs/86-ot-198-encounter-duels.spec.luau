-- Tests: OT-198 encounter_sim straight-fight duels (docs/enemy_levels.md section 8)
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local luau = _ExtractTestCtx.luau
	local test = _ExtractTestCtx.test

	local function ot198Tests()
		local Sim =
			luau.load(fs.readFile(GAME .. "/tools/encounter_sim.luau"), { debugName = "encounter_sim" })("module")
		local data = Sim.duelData()
		local function near(a: number, b: number, why: string)
			check(math.abs(a - b) < 1e-6, `{why}: expected {b}, got {a}`)
		end
		local function rngFrom(seed: number): () -> number
			local state = seed
			return function(): number
				state = (state * 48271) % 2147483647
				return state / 2147483647
			end
		end

		test("OT-198 duel targets and the pacing targets are unchanged", function()
			eq(Sim.DuelTargets.inBand, 0.90, "in or under the band")
			eq(Sim.DuelTargets.plus10, 0.75, "10 above")
			eq(Sim.DuelTargets.plus20, 0.60, "20 above")
			eq(Sim.Targets.killerMedianSeconds, 150, "pacing: killer median")
			eq(Sim.Targets.killerP90Seconds, 220, "pacing: killer p90")
			eq(Sim.Targets.mobMedianSeconds, 60, "pacing: mob median")
			eq(Sim.Targets.mobsPassedBy180, 3, "pacing: mobs by 180 s")
		end)

		test("OT-198 the maxed-for-band player: the combined caps, the best weapon, the edge", function()
			local p = Sim.duelPlayer(8, 0, data)
			eq(p.maxHealth, 115, "100 + the +15 health cap")
			eq(p.edge, 0, "no edge in the band")
			check(p.weapon.damage <= Config.WeaponAffix.MaxWeaponDamage, "the weapon damage cap holds")
			near(p.hit, p.weapon.damage * 1.15, "melee +15 %")
			near(p.takenMult, 0.9, "damage taken -10 %")
			local far = Sim.duelPlayer(28, 20, data)
			eq(far.edge, 0.10, "the edge at d = 20")
			near(far.hit, far.weapon.damage * 1.15 * 1.10, "dealt x (1 + edge)")
			near(far.takenMult, 0.9 * 0.9, "taken x (1 - edge)")
			check(far.takenMult >= 0.6, "never below 60 % of the un-edged hit")
			-- the best weapon is the most damage per second among every catalog weapon
			local bestDps = far.weapon.damage / far.weapon.swingTime
			for id in data.Weapons do
				local st = data.WeaponAffix.stats(
					{ id = id, rarity = "legendary", level = 48, prefixes = {} },
					data.Weapons,
					Config.WeaponAffix
				)
				check(st.damage / st.swingTime <= bestDps + 1e-9, id .. " is not better")
			end
		end)

		test("OT-198 a duel is reproducible, uses the levelled killer and the knockout loop", function()
			local p = Sim.duelPlayer(8, 0, data)
			local doll = data.archetypes.killer_doll
			local a1, k1, t1 = Sim.duel(p, doll, 5, rngFrom(7), data)
			local a2, k2, t2 = Sim.duel(p, doll, 5, rngFrom(7), data)
			eq(a1, a2, "same seed, same result")
			eq(k1, k2, "same knockouts")
			eq(t1, t2, "same length")
			check(k1 >= 0 and k1 <= Config.Knockout.KnockoutsBeforeDeath, "knockouts within the loop")
			if a1 then
				eq(k1, Config.Knockout.KnockoutsBeforeDeath, "a win needs every knockout first")
			end
			-- an unbeatable player never wins; a helpless killer always loses
			local weak = table.clone(p)
			weak.hit = 0
			local won = Sim.duel(weak, doll, 5, rngFrom(3), data)
			check(not won, "no damage, no win")
			local harmless = table.clone(doll)
			harmless.attacks = {}
			local strong = table.clone(p)
			strong.hit = 1000
			local beat, kos = Sim.duel(strong, harmless, 5, rngFrom(3), data)
			check(beat, "a killer that never attacks is finished")
			eq(kos, Config.Knockout.KnockoutsBeforeDeath, "after three knockouts")
		end)

		test("OT-198 duels: four cases per killer and tier, misses reported, the level cap", function()
			local rows, misses =
				Sim.duels({ fights = 20, killers = { "masked_slasher", "killer_doll" }, tiers = { 1, 5 } })
			local count = 0
			for _, r in rows do
				count += 1
				check(r.lossRate >= 0 and r.lossRate <= 1, "a rate")
				check(r.level <= Sim.DuelMaxPlayerLevel, "no player above level 50")
				if r.case == "band min" then
					eq(r.level, r.band.min, "band min row")
				elseif r.case == "band max" then
					eq(r.d, 0, "band max row")
				end
			end
			-- tier 1: 4 cases; tier 5 (34-45): min, max, +10 is 55 > 50 so 2 cases; two killers
			eq(count, 2 * (4 + 2), "rows per killer and tier")
			for _, m in misses do
				check(string.find(m, "%%") ~= nil, "a miss names its rate")
			end
			local lines = Sim.duelTable(rows)
			eq(#lines, 2 + 4, "a header and one line per killer and tier")
			check(string.find(lines[3], "| - |", 1, true) == nil, "tier 1 has every case")
			check(string.find(lines[4], "| - |", 1, true) ~= nil, "tier 5 marks the cases past the cap")
		end)

		test("OT-198 the duel mode exits non-zero on a miss and the doc has the table", function()
			local src = fs.readFile(GAME .. "/tools/encounter_sim.luau")
			local modeAt = string.find(src, 'if args.mode == "duel" then', 1, true) or 0
			local exitAt = string.find(src, "process.exit(1)", modeAt, true) or 0
			check(modeAt > 0 and exitAt > modeAt, "a miss exits 1")
			local doc = fs.readFile(GAME .. "/docs/enemy_levels.md")
			check(string.find(doc, "### 8.1 Duel results (OT-198)", 1, true) ~= nil, "section 8.1")
			for _, id in data.ids do
				check(string.find(doc, `| {id} | 1 (1-8) |`, 1, true) ~= nil, id .. " in the table")
			end
		end)
	end
	ot198Tests()
end
