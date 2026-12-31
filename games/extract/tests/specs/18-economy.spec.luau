-- Tests: economy
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local Cosmetics = _ExtractTestCtx.Cosmetics
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local luau = _ExtractTestCtx.luau
	local test = _ExtractTestCtx.test

	print("economy")

	local EconomySim =
		luau.load(fs.readFile(GAME .. "/tools/economy_sim.luau"), { debugName = "economy_sim" })("module")
	local econData = EconomySim.load()
	local ECON_PLAYERS = 30
	local econReport = EconomySim.run(econData, ECON_PLAYERS, 30)
	local function econArch(id: string): any
		for _, a in econReport.archetypes do
			if a.id == id then
				return a
			end
		end
		error("no archetype " .. id)
	end
	local function econTier(a: any, faction: string, tier: number): any
		for _, r in a.tiers do
			if r.faction == faction and r.tier == tier then
				return r
			end
		end
		return nil
	end

	test("economy: the simulation is deterministic", function()
		local a = EconomySim.format(econData, EconomySim.run(econData, 4, 5))
		local b = EconomySim.format(econData, EconomySim.run(econData, 4, 5))
		check(a == b, "two runs print the same report")
		check(#econData.open >= 1, "at least one open faction")
		check(#econData.maps >= 1, "at least one map")
	end)

	test("economy: knockout pots and final loot only land on extract", function()
		local expected = {
			cautious = { driveOff = 0.01, knockout = 0.20 },
			steady = { driveOff = 0.08, knockout = 0.30 },
			greedy = { driveOff = 0.15, knockout = 0.40 },
		}
		for _, arche in EconomySim.ASSUMPTIONS.archetypes do
			eq(arche.driveOff, expected[arche.id].driveOff, arche.id .. ": finish chance")
			eq(arche.knockout, expected[arche.id].knockout, arche.id .. ": knockout chance")
		end
		for _, a in econReport.archetypes do
			check(a.totals.knockouts > 0, a.id .. ": knockouts are simulated")
			check(a.totals.knockoutCoins <= a.totals.extracted * 3 * 24, a.id .. ": pending pots require extraction")
			check(a.totals.knockoutCp <= a.totals.extracted * 3 * 4, a.id .. ": pending CP requires extraction")
			check(a.totals.finishLootValue <= a.totals.extracted * 637, a.id .. ": final loot requires extraction")
			check(a.knockoutCoinShare >= 0 and a.knockoutCoinShare < 0.1, a.id .. ": knockout coins stay modest")
			local baseline = ({ cautious = 616, steady = 1035, greedy = 1205 })[a.id]
			check(a.coinsPerRaid <= baseline * 1.1, a.id .. ": coins/raid stays within the 10% economy band")
		end
	end)

	-- The legacy case name stays stable; CP consumables may be resold within the D34 limit.
	test("economy: buy-then-sell never makes coins or CP (every shop item)", function()
		local n = 0
		for _, r in EconomySim.roundTrips(econData) do
			n += 1
			if r.price == 0 and r.cpPrice > 0 then
				if Cosmetics.get(r.item) or econData.Weapons[r.item] then
					eq(r.sellCoins, 0, r.offer .. " cosmetic or bound weapon cannot be sold")
				else
					check(
						r.sellCoins * 100 <= r.cpPrice * 35,
						r.offer .. " consumable resale is at most 35% of CP cost"
					)
				end
			else
				check(
					r.price > r.sellCoins,
					`{r.shop}/{r.offer}: price {r.price} must exceed the sell-back {r.sellCoins}`
				)
			end
			eq(r.sellCp, 0, `{r.shop}/{r.offer}: selling {r.item} back to {r.sellTo} must not earn CP`)
		end
		check(n >= #econData.Shop - 1, "covers the hub shop and the faction shops: " .. n)
	end)

	test("economy: quest reward averages sit inside the contract ranges", function()
		-- docs/factions.md: dailies about 60-150 coins and 20-40 CP; weeklies about 400-700 coins
		-- and 150-300 CP (averages per faction; single quests may go outside).
		for _, q in EconomySim.questAverages(econData) do
			if q.dailies > 0 then
				check(q.dailyCoins >= 60 and q.dailyCoins <= 150, `{q.faction}: daily coins avg {q.dailyCoins}`)
				check(q.dailyCp >= 20 and q.dailyCp <= 40, `{q.faction}: daily CP avg {q.dailyCp}`)
			end
			if q.weeklies > 0 then
				check(q.weeklyCoins >= 400 and q.weeklyCoins <= 700, `{q.faction}: weekly coins avg {q.weeklyCoins}`)
				check(q.weeklyCp >= 150 and q.weeklyCp <= 300, `{q.faction}: weekly CP avg {q.weeklyCp}`)
			end
		end
	end)

	test("economy: proposed bands that hold today (docs/economy.md)", function()
		local steady, cautious, greedy = econArch("steady"), econArch("cautious"), econArch("greedy")
		-- B1: a steady player reaches Horror tier 2 in 1-3 days
		local t2 = econTier(steady, "horror", 2)
		check(t2 and t2.day and t2.day >= 1 and t2.day <= 3, `steady Horror tier 2 on day {t2 and t2.day}`)
		-- B3 (Horror only today): Horror tier 5 is not reachable in a week
		local t5 = econTier(steady, "horror", 5)
		check(t5 == nil or t5.day == nil or t5.day > 7, `steady Horror tier 5 on day {t5 and t5.day}`)
		-- B5: risk pays per hour (greedy >= cautious), and greedy loses the most to deaths
		check(
			greedy.coinsPerHour >= cautious.coinsPerHour,
			`coins/hour greedy {math.floor(greedy.coinsPerHour)} vs cautious {math.floor(cautious.coinsPerHour)}`
		)
		check(
			greedy.totals.lootValueLost > steady.totals.lootValueLost
				and steady.totals.lootValueLost > cautious.totals.lootValueLost,
			"death losses grow with greed"
		)
	end)

	test("economy: weapon instance prices stay modest (OT-073, docs/economy.md section 9)", function()
		-- the same players with catalog weapon prices (before D33) against instance prices
		local catalogReport = EconomySim.run(econData, ECON_PLAYERS, 30, false, true)
		for _, r in EconomySim.compareWeapons(catalogReport, econReport) do
			check(
				r.rise >= 0 and r.rise <= 0.10,
				`{r.id}: coins/raid {math.floor(r.rise * 1000) / 10}% (band: at most +10%)`
			)
			check(r.tierShift <= 1, `{r.id}: a median tier day moves {r.tierShift} days (band: at most 1)`)
			check(
				r.weaponExtraShare < 0.05,
				`{r.id}: {r.weaponExtraShare} of coin income is instance value above catalog`
			)
		end
		-- assumptions: a found weapon's expected value stays within 2x catalog on every map
		for _, m in econData.maps do
			for _, id in econData.weaponIds do
				local catalog = ItemDb.get(id).value
				local v = m.weaponValue[id]
				check(v >= catalog and v <= 2 * catalog, `{m.id}/{id}: expected {v} vs catalog {catalog}`)
			end
		end
		-- shop weapons: never cheaper than the level-1 offer price, and still lose coins when sold back
		for _, f in econData.open do
			for _, o in f.shop do
				if o.itemId and econData.Weapons[o.itemId] then
					local price, value = EconomySim.offerPrice(econData, o)
					if o.price == nil then
						eq(price, 0, o.id .. " costs no coins")
						eq(value, 0, o.id .. " bound weapon has no sell-back")
					else
						check(price >= o.price, `{o.id}: instance price {price} >= offer price {o.price}`)
						check(price >= 2 * value, `{o.id}: price {price} is at least 2x the sell-back {value}`)
					end
				end
			end
		end
	end)

	test("economy: focused sets report real purchase milestones and pacing exceptions", function()
		local focusedReport = EconomySim.runFocused(econData, 21, 30)
		for ai, a in focusedReport.archetypes do
			eq(a.id, econReport.archetypes[ai].id, "same archetypes as pooled mode")
			eq(#a.factions, #econData.open, a.id .. " reports all open factions")
			local starts = 0
			for _, r in a.factions do
				local beam, signature, master = table.unpack(r.buys)
				starts += r.starts
				check(r.starts > 0 and r.raids >= r.starts, r.id .. " was focused on")
				eq(r.cpPerRaid, r.cp / r.raids, r.id .. " CP per focused raid, including failures")
				check(
					r.starts >= beam.reached
						and beam.reached >= signature.reached
						and signature.reached >= master.reached,
					r.id .. " only buys in order and once per player"
				)
				for _, b in r.buys do
					if b.reached > 0 then
						check(
							b.raid and b.raid >= 1 and b.day and b.day >= 1 and b.day <= 30,
							r.id .. " valid purchase"
						)
					else
						check(b.raid == nil and b.day == nil, r.id .. " no fabricated median for missing purchases")
					end
				end
				eq(r.finishDay == nil, master.reached == 0, r.id .. " masterwork completes the set")
				check(
					r.starts >= r.startsWithTime and r.startsWithTime >= r.finishedOnTime,
					r.id .. " pacing denominator"
				)
				if a.id == "steady" then
					eq(r.tooFast, master.raid ~= nil and master.raid < 25, r.id .. " flags fewer than 25 raids")
					local missedDeadline = (master.day ~= nil and master.day > 15)
						or (r.startsWithTime > 0 and r.finishedOnTime * 2 < r.startsWithTime)
					eq(r.tooSlow, missedDeadline, r.id .. " flags more than 15 days, including censored runs")
				end
			end
			if a.id == "steady" then
				check(starts > focusedReport.players, "finishing one set starts another")
			end
		end
		local a = EconomySim.formatFocused(econData, EconomySim.runFocused(econData, 7, 5), econReport)
		local b = EconomySim.formatFocused(econData, EconomySim.runFocused(econData, 7, 5), econReport)
		eq(a, b, "the focus and store tables are deterministic")
	end)

	test("economy: pooled income stays in band and all General Store spend is accounted for", function()
		-- Pinned from the unmodified simulator at 30 players and 30 days on the OT-083 base;
		-- re-pinned for OT-514 (D347: the Ashfall Union offers one shared rotation of 3 daily and
		-- 2 weekly quests, and the simulator models the Union as one faction, D132).
		local prior = {
			cautious = { 563.693, 4227.698, 3945.851 },
			steady = { 898.585, 4492.927, 4492.927 },
			greedy = { 998.102, 4611.251, 3994.624 },
		}
		local focusedReport = EconomySim.runFocused(econData, 7, 5)
		for _, a in econReport.archetypes do
			for i, actual in { a.coinsPerRaid, a.coinsPerHour, a.coinsPerDay } do
				check(math.abs(actual / prior[a.id][i] - 1) <= 0.05, a.id .. " pooled coin income within 5%")
			end
		end
		for _, report in { econReport, focusedReport } do
			for _, a in report.archetypes do
				local spend = 0
				for _, coins in a.totals.storeSpend do
					check(coins >= 0, a.id .. " section spend is nonnegative")
					spend += coins
				end
				eq(spend, a.totals.coinsKit + a.totals.coinsBackpack, a.id .. " all store spend has a section")
				check(
					math.abs(a.coinsIn + Config.StartingCoins - spend / report.players - a.finalCoins) < 0.00001,
					a.id .. " day-end coins reconcile to income minus store spend"
				)
			end
		end
	end)

	-- Localization (OT-030): the Strings table, Strings.get and the CSV export.

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.ECON_PLAYERS = ECON_PLAYERS
	_ExtractTestCtx.EconomySim = EconomySim
	_ExtractTestCtx.econData = econData
	_ExtractTestCtx.econReport = econReport
end
