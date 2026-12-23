-- Tests: OT-226, the D105 boss loot by tier in economy_sim (docs/bosses.md section 5,
-- docs/economy.md section 14). The game still grants the D31 final loot; the sim's D105 model
-- shows what the shares would do before they are built.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local luau = _ExtractTestCtx.luau
	local test = _ExtractTestCtx.test

	print("ot-226 boss loot by tier")

	local Sim = luau.load(fs.readFile(GAME .. "/tools/economy_sim.luau"), { debugName = "economy_sim" })("module")
	local data = Sim.load()

	local function near(a: number, b: number, msg: string)
		check(math.abs(a - b) < 0.01, `{msg}: {a} vs {b}`)
	end
	local function average(ids: { string }): number
		local total = 0
		for _, id in ids do
			total += ItemDb.get(id).value
		end
		return total / #ids
	end

	test("ot-226: every killer on a live map has a D105 tier", function()
		local seen = 0
		for _, map in data.maps do
			check(#map.killers > 0, map.id .. " lists its killers")
			for _, k in map.killers do
				seen += 1
				check(Sim.BossTiers[k.archetype] ~= nil, `{map.id}: {k.archetype} has a tier`)
			end
		end
		check(seen >= 8, "the three live maps list at least 8 killers")
		eq(Sim.BossTiers.masked_slasher, "region_boss", "the Masked Slasher is a region boss")
		eq(Sim.BossTiers.trapper, "region_boss", "the Trapper is a region boss")
		eq(Sim.BossTiers.shade, "elite", "the Shade is an elite")
	end)

	test("ot-226: the D105 shares and the value of each tier", function()
		eq(Sim.D105.EliteRare, 0.15, "elite: 1 roll, 15 % rare")
		eq(Sim.D105.BossEpic, 0.20, "boss: a rare, 20 % epic")
		eq(Sim.D105.RegionLegendary, 0.10, "region boss: an epic plus 10 % legendary")
		local t = data.LootTables.killer_slasher_town
		local rare, epic, legendary = average(t.lesser), average(t.epic), average(t.legendary)
		for _, id in t.lesser do
			eq(ItemDb.get(id).rarity, "rare", "the boss table's lesser items are rares: " .. id)
		end
		local v = Sim.bossTierValues(data, "slasher_town")
		near(v.elite, 0.15 * rare, "elite")
		near(v.boss, 0.8 * rare + 0.2 * epic, "boss")
		near(v.quest_boss, epic, "quest boss")
		near(v.region_boss, epic + 0.1 * legendary, "region boss")
		check(v.elite < v.boss and v.boss < v.quest_boss and v.quest_boss < v.region_boss, "loot improves with tier")
	end)

	test("ot-226: the D31 grant the sim uses matches the live boss tables", function()
		for _, map in data.maps do
			local d31 = Sim.d31FinishValue(data, map.id)
			check(math.abs(d31 - 637) <= 5, `{map.id}: D31 finish value {d31} is about 637`)
		end
	end)

	test("ot-226: D105 changes only finish loot and keeps faction progression slow", function()
		local tiered = Sim.withBossTiers(data)
		for _, map in data.maps do
			near(tiered.finishValue[map.id], Sim.bossFinishValue(data, map), map.id .. " finish value")
		end
		check(data.finishValue == nil, "the live data keeps the D31 grant")
		-- OT-144: the Rust Lands map (dust_creek) now has two regions with their own loot tables.
		-- A raid plays one region (and walks into its neighbour), and the sim draws every search
		-- from one map-wide pool, so the pacing check runs once per region loot pool: Dust Creek's
		-- own spots, then Rust Junction's postapoc spots. Other maps are checked whole, as before.
		local pools: { { label: string, data: any, tiered: any } } = { { label = "", data = data, tiered = tiered } }
		local dustIndex: number? = nil
		for i, map in data.maps do
			if map.id == "dust_creek" then
				dustIndex = i
			end
		end
		if dustIndex then
			local own, rust = {}, {}
			for _, spot in data.maps[dustIndex].spots do
				table.insert(if string.sub(spot, 1, 9) == "postapoc_" then rust else own, spot)
			end
			if #rust > 0 then
				pools = {}
				for _, pool in { { "dust_creek region: ", own }, { "rust_junction region: ", rust } } do
					local d = table.clone(data)
					d.maps = table.clone(data.maps)
					d.maps[dustIndex] = table.clone(data.maps[dustIndex])
					d.maps[dustIndex].spots = pool[2]
					table.insert(pools, { label = pool[1], data = d, tiered = Sim.withBossTiers(d) })
				end
			end
		end
		for _, pool in pools do
			local base = Sim.run(pool.data, 12, 20)
			local after = Sim.run(pool.tiered, 12, 20)
			for i, row in Sim.compareBossTiers(base, after) do
				eq(
					base.archetypes[i].totals.raids,
					after.archetypes[i].totals.raids,
					pool.label .. row.id .. ": the same raids"
				)
				check(
					row.finishLootAfter <= row.finishLootBefore,
					pool.label .. row.id .. ": D105 pays less finish loot than D31"
				)
				check(row.earlierDays <= 1, pool.label .. row.id .. ": no tier or offer more than a day earlier")
				eq(row.crossed, 0, pool.label .. row.id .. ": nothing newly reached by most")
			end
		end
	end)
end
