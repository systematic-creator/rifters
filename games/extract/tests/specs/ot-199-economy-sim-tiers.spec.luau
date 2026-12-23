-- Tests: OT-199, the economy_sim tiers model (docs/enemy_levels.md section 7, docs/economy.md
-- section 13): region tiers 1 to 4 with the container factor, mob loot tiers from levels in the
-- band, fewer extractions per tier, and the reward taper for an outgrown player.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local luau = _ExtractTestCtx.luau
	local test = _ExtractTestCtx.test

	print("ot-199 economy_sim tiers")

	local Sim = luau.load(fs.readFile(GAME .. "/tools/economy_sim.luau"), { debugName = "economy_sim" })("module")
	local data = Sim.load()
	local LootLayers = data.LootLayers

	local function nonEmptyShare(t: any): number
		local items, total = 0, 0
		for _, e in t.entries do
			total += e.weight
			if e.item then
				items += e.weight
			end
		end
		return items / total
	end

	test("ot-199: tier 1 in-band is today's run with mobs, draw for draw", function()
		local base = Sim.run(data, 8, 6, true)
		local tier1 = Sim.run(Sim.withTiers(data, 1, 0), 8, 6, true)
		for i, a in base.archetypes do
			local b = tier1.archetypes[i]
			eq(b.totals.raids, a.totals.raids, a.id .. ": the same raids")
			eq(b.totals.extracted, a.totals.extracted, a.id .. ": the same extractions")
			eq(b.coinsPerDay, a.coinsPerDay, a.id .. ": the same Credits")
			eq(b.cpPerDay, a.cpPerDay, a.id .. ": the same CP")
		end
	end)

	test("ot-199: container spots take RF(T) in the general layer and hold the genre layer", function()
		for tier = 2, 4 do
			local model = Sim.withTiers(data, tier, 0)
			eq(model.tierModel.band.min, data.LevelBands.bandFor(tier).min, `tier {tier}: the tier's band`)
			check(math.abs(model.tierModel.extractDrop - 0.02 * (tier - 1)) < 1e-9, `tier {tier}: extraction drop`)
			eq(Sim.withTiers(data, tier, 0, 0).tierModel.extractDrop, 0, `tier {tier}: loot only keeps extractions`)
			for m, map in model.maps do
				local genre = LootLayers.genreOf(map.id) or ""
				for _, name in map.spots do
					local before = LootLayers.layerValues(data.maps[m].tables[name], genre, map.id)
					local after = LootLayers.layerValues(map.tables[name], genre, map.id)
					check(
						math.abs((after.genre or 0) - (before.genre or 0)) < 1e-6,
						`tier {tier} {map.id} {name}: genre value held`
					)
					check(
						(after.general or 0) >= (before.general or 0) - 1e-6,
						`tier {tier} {map.id} {name}: general not lower`
					)
				end
			end
		end
		-- the whole of a general table scales by the region factor
		local t = data.maps[1].tables.storage
		local scaled = Sim.withTiers(data, 3, 0).maps[1].tables.storage
		local ratio = LootLayers.expectedValue(scaled) / LootLayers.expectedValue(t)
		check(math.abs(ratio - LootLayers.regionFactor(3)) < 0.01, `storage scales by RF(3): {ratio}`)
	end)

	test("ot-199: mobs drop their pool at the loot tier, under the taper", function()
		local mob
		for _, map in data.maps do
			for _, m in map.mobMix do
				mob = mob or m.mob
			end
		end
		assert(mob, "a map has mobs")
		local inBand = Sim.withTiers(data, 3, 0).tierModel
		local t1 = Sim.tierMob(data, inBand, mob, 1)
		local t3 = Sim.tierMob(data, inBand, mob, 3)
		check(Sim.tierMob(data, inBand, mob, 3) == t3, "cached per mob and tier")
		local v1, v3 = LootLayers.expectedValue(t1.loot.table), LootLayers.expectedValue(t3.loot.table)
		check(math.abs(v3 / v1 - LootLayers.lootTierFactor(3)) < 0.01, `loot tier 3 is worth 1.16x: {v3 / v1}`)
		local outgrown = Sim.withTiers(data, 3, 15).tierModel
		eq(outgrown.taper, 0.25, "15 levels above the band: taper 25 %")
		local tapered = Sim.tierMob(data, outgrown, mob, 3)
		local share = nonEmptyShare(tapered.loot.table) / nonEmptyShare(t3.loot.table)
		check(math.abs(share - 0.25) < 1e-6, `the taper keeps a quarter of the drops: {share}`)
	end)

	test("ot-199: higher tiers pay within the limits; the taper cuts outgrown loot", function()
		local players, days = 12, 10
		local base = Sim.run(Sim.withTiers(data, 1, 0), players, days, true)
		local tier3 = Sim.compareTiers(base, Sim.run(Sim.withTiers(data, 3, 0, 0), players, days, true))
		for _, r in tier3 do
			check(r.change <= 0.24, `{r.id}: tier 3 loot only is at most +24 % ({r.change})`)
		end
		local level30 = Sim.compareTiers(base, Sim.run(Sim.withTiers(data, 1, 22), players, days, true))
		for _, r in level30 do
			check(r.loot / r.lootBase <= 0.4, `{r.id}: level 30 in tier 1 keeps about a quarter of its loot`)
			check(r.coins < r.coinsBase, `{r.id}: and earns less`)
		end
	end)

	test("ot-199: the held proposal keeps faction CP where the general layer raised it", function()
		check(data.factionGeneral.gemstone and data.factionGeneral.old_coin, "fantasy buys general items")
		local players, days = 12, 10
		local base = Sim.run(Sim.withTiers(data, 1, 0), players, days, true)
		local liveRun = Sim.run(Sim.withTiers(data, 4, 0, 0), players, days, true)
		local heldRun = Sim.run(Sim.withTiers(data, 4, 0, 0, true), players, days, true)
		for i, a in base.archetypes do
			local live, held = liveRun.archetypes[i], heldRun.archetypes[i]
			check(held.cpPerDay <= live.cpPerDay, `{a.id}: holding faction items never adds CP`)
			local f0, f1, f2 =
				a.cpPerDayByFaction.fantasy, live.cpPerDayByFaction.fantasy, held.cpPerDayByFaction.fantasy
			check(f1 > f0, `{a.id}: as built, tier 4 raises fantasy CP/day ({f0} -> {f1})`)
			check(f2 < f1, `{a.id}: held, fantasy CP/day falls back ({f2})`)
		end
	end)
end
