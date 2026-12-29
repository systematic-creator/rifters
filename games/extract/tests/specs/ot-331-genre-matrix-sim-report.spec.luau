-- Tests: OT-331, the economy_sim genre matrix before/after report (classes.md section 5, D41,
-- D59, D145). The report applies GenreMatrix.multiplier to the sources D59 names, after the
-- day caps, for a player of each class genre; it changes no live reward and no existing run.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local luau = _ExtractTestCtx.luau
	local test = _ExtractTestCtx.test

	print("ot-331 economy_sim genre matrix report")

	local SIM_PATH = GAME .. "/tools/economy_sim.luau"
	local source = fs.readFile(SIM_PATH)
	local Sim = luau.load(source, { debugName = "economy_sim" })("module")
	local data = Sim.load()
	local GenreMatrix = luau.load(fs.readFile(GAME .. "/shared/src/shared/GenreMatrix.luau"))()

	-- Every field an existing report reads from a run, compared draw for draw.
	local function sameRun(a: any, b: any, label: string)
		for i, x in a.archetypes do
			local y = b.archetypes[i]
			local tag = `{label} {x.id}: `
			for _, k in
				{ "raids", "extracted", "coinsTrader", "coinsFaction", "coinsQuests", "coinsContracts", "cpSelling" }
			do
				eq(y.totals[k], x.totals[k], tag .. "the same " .. k)
			end
			for _, k in { "cpQuests", "cpContracts", "knockoutCp", "knockoutCoins", "finishLootValue" } do
				eq(y.totals[k], x.totals[k], tag .. "the same " .. k)
			end
			eq(y.coinsPerDay, x.coinsPerDay, tag .. "the same Credits")
			eq(y.cpPerDay, x.cpPerDay, tag .. "the same CP")
			eq(y.finalCoins, x.finalCoins, tag .. "the same final coins")
			for t, row in x.tiers do
				eq(y.tiers[t].day, row.day, tag .. `the same day for {row.faction} tier {row.tier}`)
				eq(y.tiers[t].share, row.share, tag .. `the same share for {row.faction} tier {row.tier}`)
			end
			for o, row in x.offers do
				eq(y.offers[o].day, row.day, tag .. `the same day for {row.offer}`)
			end
		end
	end

	-- Small contract prices for the contracts swap (the script prices them from full runs).
	local function smallSwap(): any
		local base = Sim.run(data, 4, 7)
		local removed = Sim.run(Sim.withContracts(data), 4, 7)
		return Sim.withContracts(data, Sim.contractPrices(data, base, removed))
	end

	test("ot-331: the default run is unchanged and carries no matrix", function()
		local first = Sim.run(data, 6, 6)
		check(data.classGenre == nil and data.GenreMatrix == nil, "the live data has no class genre")
		for _, a in first.archetypes do
			eq(a.totals.coinsMatrix, 0, a.id .. ": no matrix Credits in the default run")
			eq(a.totals.cpMatrix, 0, a.id .. ": no matrix CP in the default run")
			eq(next(a.totals.matrix), nil, a.id .. ": no matrix rows in the default run")
		end
		local classed = Sim.withClassGenre(data, "fantasy")
		eq(classed.classGenre, "fantasy", "the copy has the class genre")
		check(data.classGenre == nil, "withClassGenre leaves the data unchanged")
		Sim.run(classed, 6, 6)
		sameRun(first, Sim.run(data, 6, 6), "after a class run")
		eq(Sim.format(data, Sim.run(data, 6, 6)), Sim.format(data, first), "the main report is byte-for-byte the same")
	end)

	test("ot-331: the default Rifter (none) is the run without the matrix, draw for draw", function()
		sameRun(Sim.run(data, 6, 8), Sim.run(Sim.withClassGenre(data, "none"), 6, 8), "none, quests")
		local swap = smallSwap()
		sameRun(Sim.run(swap, 6, 8), Sim.run(Sim.withClassGenre(swap, "none"), 6, 8), "none, contracts")
		for _, g in GenreMatrix.Genres do
			eq(Sim.matrixFactor(GenreMatrix, "none", "contract", g), 1, "none gets 1 against " .. g)
		end
	end)

	test("ot-331: the factors are the GenreMatrix values, Rust Lands included", function()
		for _, class in Sim.ASSUMPTIONS.MATRIX_CLASSES do
			for _, genre in GenreMatrix.Genres do
				for _, src in { "raid_coins", "raid_xp", "knockout_cp", "contract", "quest", "sell_cp" } do
					local want = if class == "none" then 1 else GenreMatrix.multiplier(class, genre)
					eq(Sim.matrixFactor(GenreMatrix, class, src, genre), want, `{class} vs {genre} ({src})`)
				end
			end
		end
		eq(Sim.matrixFactor(GenreMatrix, "horror", "contract", "horror"), 1.10, "own genre: 1.10")
		eq(Sim.matrixFactor(GenreMatrix, "fantasy", "contract", "cyberpunk"), 0.60, "a 0.60 pairing")
		eq(Sim.matrixFactor(GenreMatrix, "western", "contract", "horror"), 1.025, "Rust Lands vs horror (D145)")
		eq(Sim.matrixFactor(GenreMatrix, "postapoc", "contract", "fantasy"), 0.775, "Rust Lands vs fantasy (D145)")
		eq(Sim.matrixFactor(GenreMatrix, "western", "contract", "postapoc"), 1.10, "Rust Lands with itself")
	end)

	test("ot-331: trader prices, final loot and Fusion CP are never multiplied", function()
		eq(Sim.MatrixSources.trader, false, "trader prices are not a matrix source")
		eq(Sim.MatrixSources.finish_loot, false, "final loot is not a matrix source")
		eq(Sim.MatrixSources.fusion, false, "Fusion CP is not a matrix source")
		for _, class in Sim.ASSUMPTIONS.MATRIX_CLASSES do
			for _, genre in GenreMatrix.Genres do
				for _, src in { "trader", "finish_loot", "fusion" } do
					eq(Sim.matrixFactor(GenreMatrix, class, src, genre), 1, `{class} vs {genre}: {src} stays 1`)
				end
			end
		end
		-- what the matrix multiplies is exactly knockouts, quests, contracts, faction CP and the
		-- extracted value: never a trader sale, the coins a faction pays, or final loot
		local swap = smallSwap()
		local fantasy = Sim.run(Sim.withClassGenre(swap, "fantasy"), 6, 8)
		for _, a in fantasy.archetypes do
			local t = a.totals
			local credits, cp = 0, 0
			local creditsBase, cpBase, xpBase = 0, 0, 0
			for _, row in t.matrix do
				credits += row.creditsAfter - row.creditsBefore
				cp += row.cpAfter - row.cpBefore
				creditsBase += row.creditsBefore
				cpBase += row.cpBefore
				xpBase += row.xpBefore
			end
			eq(creditsBase, t.knockoutCoins + t.coinsQuests + t.coinsContracts, a.id .. ": the Credits base")
			eq(cpBase, t.cpSelling + t.cpQuests + t.knockoutCp + t.cpContracts, a.id .. ": the CP base")
			check(
				math.abs(xpBase - (t.lootValueExtracted - t.finishLootValue)) < 1e-6,
				a.id .. ": the XP base is the extracted value without final loot"
			)
			eq(a.totals.coinsMatrix, credits, a.id .. ": the Credits the matrix moved are its rows' differences")
			eq(a.totals.cpMatrix, cp, a.id .. ": the CP the matrix moved is its rows' differences")
			check(a.totals.coinsMatrix ~= 0, a.id .. ": a fantasy class changes some Credits")
		end
	end)

	test("ot-331: the day caps apply before the multiplier", function()
		local cap = data.Config.Quests.DayCp
		eq(cap, 120, "the contract CP day cap")
		eq(Sim.matrixAmount(200, cap, 1.10), 132, "min(200, 120) x 1.10")
		eq(Sim.matrixAmount(200, cap, 0.60), 72, "min(200, 120) x 0.60")
		eq(Sim.matrixAmount(100, cap, 1.10), 110, "under the cap: 100 x 1.10")
		eq(Sim.matrixAmount(100, nil, 0.925), 92, "whole numbers, rounded down")
		-- a contract run's raw contract CP stays inside the day cap: Quests.claim checks the caps on
		-- the raw reward, and the matrix multiplies only what was paid
		local swap = smallSwap()
		local run = Sim.run(Sim.withClassGenre(swap, "horror"), 4, 7)
		for _, a in run.archetypes do
			check(
				a.totals.cpContracts <= cap * 7 * 4,
				a.id .. ": raw contract CP within the day cap (4 players, 7 days)"
			)
		end
	end)

	test("ot-331: every ClassKits genre is in the report", function()
		local kits = fs.readFile(GAME .. "/shared/src/shared/ClassKits.luau")
		local seen = 0
		for genre in string.gmatch(kits, 'kit%("[%w_]+", "[^"]+", "([%w_]+)"') do
			seen += 1
			check(table.find(Sim.ASSUMPTIONS.MATRIX_CLASSES, genre) ~= nil, "class genre in the report: " .. genre)
		end
		check(seen >= 5, "found the class kits")
		check(table.find(Sim.ASSUMPTIONS.MATRIX_CLASSES, "none") ~= nil, "the default Rifter is in the report")
	end)

	test("ot-331: the report section prints after every existing section", function()
		local tiers = string.find(source, "Sim.formatTiers(", string.find(source, "-- Script mode", 1, true), true)
		local matrix = string.find(source, "Sim.formatMatrix(", string.find(source, "-- Script mode", 1, true), true)
		check(tiers ~= nil and matrix ~= nil and matrix > tiers, "the matrix section is printed last")
		local swap = smallSwap()
		local text = Sim.formatMatrix(Sim.compareMatrix(Sim.runMatrix(swap, 3, 6, { "none", "horror", "fantasy" })))
		check(string.find(text, "## Genre matrix (OT-331)", 1, true) == 1, "the section heading")
		check(
			string.find(text, "| fantasy | 1.00 | 0.775 | 0.775 | 1.05 | 1.10 | 0.70 | 0.60 |", 1, true) ~= nil,
			"the fantasy row"
		)
		check(
			string.find(text, "| horror | 1.10 | 1.025 | 1.025 | 0.70 | 1.00 | 1.05 | 1.00 |", 1, true) ~= nil,
			"the horror row"
		)
		check(
			string.find(text, "| none | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |", 1, true) ~= nil,
			"the none row"
		)
		check(string.find(text, "Credits per day in tier 1 within +3 %", 1, true) ~= nil, "the Credits check")
		check(string.find(text, "Tier 5 reached no earlier than today", 1, true) ~= nil, "the tier 5 check")
		for _, archetype in { "cautious", "steady", "greedy" } do
			check(string.find(text, `| none | {archetype} |`, 1, true) ~= nil, "none row for " .. archetype)
		end
	end)
end
