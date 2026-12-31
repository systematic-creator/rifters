-- Tests: OT-456 tag registry T3, cost matching and the payment planner (spec 01 section 6.1).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local shared = ctx.GAME .. "/shared/src/shared/"

	local TagRegistry = ctx.loadModule(shared .. "TagRegistry.luau")
	local TagCosts = ctx.loadModule(shared .. "TagCosts.luau")
	local function loadWith(path: string, deps: { [string]: any }): any
		local names: { [string]: string } = {}
		for name in deps do
			names[name] = name
		end
		return ctx.loadModule(path, {
			script = { Parent = names },
			require = function(name: string): any
				return deps[name] or error(`unexpected require {tostring(name)}`)
			end,
		})
	end
	local GearAffixes = ctx.loadModule(shared .. "GearAffixes.luau")
	local GearSlots = loadWith(shared .. "GearSlots.luau", { GearAffixes = GearAffixes })
	local SkillLevels = ctx.loadModule(shared .. "SkillLevels.luau")
	local BlacksmithRules = loadWith(
		shared .. "BlacksmithRules.luau",
		{ GearAffixes = GearAffixes, GearSlots = GearSlots, SkillLevels = SkillLevels }
	)
	local BaseRules = loadWith(shared .. "BaseRules.luau", { PlotState = ctx.loadModule(shared .. "PlotState.luau") })

	-- The live registry over the real item catalog.
	local items = ctx.ItemDb.ById
	local registry = TagRegistry.build(ctx.loadModule(shared .. "TagData.luau"), { item = items })
	local live = { registry = registry, items = items }

	-- A test registry: two more Metal swaps (one cheaper, one tied with Scrap Metal), a Wood item
	-- without the swap tag, and a quest item that also carries a swap tag.
	local testItems: { [string]: any } = table.clone(items)
	testItems.test_iron = { id = "test_iron", name = "Test Iron", rarity = "common", value = 7 }
	testItems.test_tin = { id = "test_tin", name = "Test Tin", rarity = "common", value = 8 }
	testItems.test_plank = { id = "test_plank", name = "Test Plank", rarity = "common", value = 4 }
	testItems.test_relic = { id = "test_relic", name = "Test Relic", rarity = "common", value = 1 }
	local testData = ctx.loadModule(shared .. "TagData.luau")
	testData.assign.item.test_iron = { tags = { "material.metal", "swap.metal", "source.common" } }
	testData.assign.item.test_tin = { tags = { "material.metal", "swap.metal", "source.common" } }
	testData.assign.item.test_plank = { tags = { "material.wood", "source.common" } }
	testData.assign.item.test_relic = { tags = { "use.quest", "swap.metal" } }
	local testCtx = { registry = TagRegistry.build(testData, { item = testItems }), items = testItems }

	local function same(a: { [string]: number }, b: { [string]: number }): boolean
		for k, v in a do
			if b[k] ~= v then
				return false
			end
		end
		for k, v in b do
			if a[k] ~= v then
				return false
			end
		end
		return true
	end
	local function show(map: { [string]: number }): string
		local keys = {}
		for k in map do
			table.insert(keys, k)
		end
		table.sort(keys)
		local out = {}
		for _, k in keys do
			table.insert(out, `{k}={map[k]}`)
		end
		return table.concat(out, ",")
	end
	local function minus(a: { [string]: number }, b: { [string]: number }): { [string]: number }
		local out = table.clone(a)
		for k, v in b do
			out[k] -= v
			if out[k] == 0 then
				out[k] = nil
			end
		end
		return out
	end

	-- Every material cost today: Realm builds (Scrap Metal) and the Blacksmith's craft, upgrade
	-- and reroll costs across rarities and levels.
	local function todaysCosts(): { { label: string, items: { [string]: number } } }
		local out = {}
		for _, u in BaseRules.Upgrades do
			table.insert(out, { label = `build {u.action}:{u.id}`, items = { scrap_metal = u.scrap } })
		end
		for _, rarity in GearSlots.Rarities do
			for _, level in { 1, 9, 10, 15, 30, 50 } do
				local piece = { rarity = rarity, itemLevel = level }
				table.insert(
					out,
					{ label = `craft {rarity} {level}`, items = BlacksmithRules.craftCost(rarity, level).items }
				)
				table.insert(
					out,
					{ label = `upgrade {rarity} {level}`, items = BlacksmithRules.upgradeCost(piece).items }
				)
				table.insert(
					out,
					{ label = `reroll {rarity} {level}`, items = BlacksmithRules.rerollCost(piece).items }
				)
			end
		end
		return out
	end

	test("OT-456 today's Realm and Blacksmith costs as exact lines pay exactly as before", function()
		local costs = todaysCosts()
		check(#costs >= 10 + 5 * 6 * 3, "every build and Blacksmith cost is covered")
		for _, cost in costs do
			local lines = TagCosts.exactLines(cost.items)
			local ok, problem = TagCosts.validateLines(lines, registry, items)
			check(ok, `{cost.label}: valid lines ({tostring(problem)})`)
			-- plenty: the payment is exactly today's cost, and nothing else
			local plenty: { [string]: number } = { lumber = 50, essence_brass = 3 }
			for id, n in cost.items do
				plenty[id] = n + 7
			end
			local plan, reason = TagCosts.plan(lines, plenty, live)
			check(plan ~= nil, `{cost.label}: payable ({reason})`)
			check(same(plan.take, cost.items), `{cost.label}: pays {show(cost.items)}, got {show(plan.take)}`)
			local after = TagCosts.apply(plenty, plan)
			check(after ~= nil and same(after, minus(plenty, cost.items)), `{cost.label}: removes the same counts`)
			check(
				BlacksmithRules.affordable({ coins = 0, items = cost.items }, 0, plenty),
				`{cost.label}: today's check agrees it is affordable`
			)
			-- exactly enough empties those stacks
			local exact = table.clone(cost.items)
			local emptied = TagCosts.apply(exact, (TagCosts.plan(lines, exact, live)))
			check(emptied ~= nil and next(emptied) == nil, `{cost.label}: exactly enough leaves nothing`)
			-- one short on any line: no plan, nothing removed, and today's check also refuses
			for _, id in TagCosts.exactLines(cost.items) do
				local short = table.clone(cost.items)
				short[id.item] -= 1
				local before = table.clone(short)
				local none, why, shorts = TagCosts.plan(lines, short, live)
				check(none == nil, `{cost.label}: short of {id.item} has no plan`)
				eq(#shorts, 1, `{cost.label}: one short line`)
				eq(shorts[1].missing, 1, `{cost.label}: one missing`)
				check(string.find(why, "Needs 1 more", 1, true) ~= nil, `{cost.label}: says what is missing`)
				check(same(short, before), `{cost.label}: a short plan removes nothing`)
				check(
					not BlacksmithRules.affordable({ coins = 0, items = cost.items }, 0, short),
					`{cost.label}: today's check agrees it is short`
				)
			end
		end
	end)

	test("OT-456 swap lines: Metal takes Scrap Metal, never Precious Metal; Wood needs the swap tag", function()
		local plan = TagCosts.plan({ { swap = "swap.metal", n = 3 } }, { scrap_metal = 5, precious_metal = 9 }, live)
		check(plan ~= nil and same(plan.take, { scrap_metal = 3 }), "swap.metal pays with Scrap Metal")
		local none, why = TagCosts.plan({ { swap = "swap.metal", n = 3 } }, { precious_metal = 9 }, live)
		check(none == nil, "Precious Metal never pays a Metal line")
		eq(why, "Needs 3 more Metal.", "names the group that is short")
		local precious = TagCosts.plan(
			{ { swap = "swap.precious_metal", n = 2 } },
			{ scrap_metal = 9, precious_metal = 2 },
			live
		)
		check(precious ~= nil and same(precious.take, { precious_metal = 2 }), "and Metal never pays Precious Metal")
		-- material.wood alone does not make an item payable
		local wood = TagCosts.plan({ { swap = "swap.wood", n = 2 } }, { test_plank = 5 }, testCtx)
		check(wood == nil, "a Wood item without swap.wood is rejected")
		local lumber = TagCosts.plan({ { swap = "swap.wood", n = 2 } }, { test_plank = 5, lumber = 2 }, testCtx)
		check(lumber ~= nil and same(lumber.take, { lumber = 2 }), "Lumber pays it")
		-- every essence pays swap.essence
		for _, id in { "essence_brass", "essence_cell", "essence_lantern_ash", "essence_putty", "essence_rune_dust" } do
			local p = TagCosts.plan({ { swap = "swap.essence", n = 1 } }, { [id] = 1 }, live)
			check(p ~= nil and same(p.take, { [id] = 1 }), `{id} pays an Essence line`)
		end
	end)

	test("OT-456 a general line accepts only an active swap tag, and lines are well formed", function()
		local bad = {
			{ { swap = "material.wood", n = 2 } },
			{ { swap = "use.material", n = 2 } },
			{ { swap = "swap.stone", n = 2 } }, -- planned, not active
			{ { swap = "swap.nothing", n = 2 } },
			{ { item = "lumber", swap = "swap.wood", n = 2 } },
			{ { n = 2 } },
			{ { item = "lumber", n = 0 } },
			{ { item = "lumber", n = 1.5 } },
			{ { item = "lumber", n = -1 } },
			{ { item = "not_an_item", n = 1 } },
			{ { item = "quest_item", n = 1 } },
			{ [2] = { item = "lumber", n = 1 } },
		}
		for i, lines in bad do
			local ok = TagCosts.validateLines(lines, registry, items)
			check(not ok, `bad cost {i} is rejected`)
			local plan, why = TagCosts.plan(lines, { lumber = 99, quest_item = 9 }, live)
			check(plan == nil and string.find(why, "invalid", 1, true) ~= nil, `bad cost {i} plans nothing`)
		end
		check((TagCosts.validateLines({}, registry, items)), "an empty cost is valid")
		local free = TagCosts.plan({}, {}, live)
		check(free ~= nil and next(free.take) == nil, "an empty cost takes nothing")
		check(TagCosts.plan({ { item = "lumber", n = 1 } }, { lumber = 1 }, {}) == nil, "no registry, no plan")
	end)

	test("OT-456 cheapest first with an ID tie-break; exact lines first, then swaps in tag order", function()
		local holdings = { scrap_metal = 4, test_iron = 2, test_tin = 4 }
		local plan = TagCosts.plan({ { swap = "swap.metal", n = 5 } }, holdings, testCtx)
		-- Test Iron (7) first, then Scrap Metal and Test Tin (both 8) by ID
		check(plan ~= nil, "payable")
		eq(plan.lines[1].pays[1].id, "test_iron", "cheapest first")
		eq(plan.lines[1].pays[1].n, 2, "all of the cheapest")
		eq(plan.lines[1].pays[2].id, "scrap_metal", "the ID breaks the tie")
		eq(plan.lines[1].pays[2].n, 3, "the rest")
		eq(#plan.lines[1].pays, 2, "Test Tin is not needed")
		eq(
			table.concat(TagCosts.preview(plan, testItems), "; "),
			"3 × Scrap Metal; 2 × Test Iron",
			"the preview lists the exact items"
		)
		-- the exact line is served before a swap line, whatever the order written
		local mixed =
			TagCosts.plan({ { swap = "swap.metal", n = 3 }, { item = "test_iron", n = 2 } }, holdings, testCtx)
		check(mixed ~= nil, "mixed payable")
		eq(mixed.lines[1].index, 1, "lines come back in their written order")
		eq(show(mixed.take), "scrap_metal=3,test_iron=2", "the swap line pays from what the exact line left")
		-- swap lines go in tag ID order: swap.essence before swap.metal before swap.wire
		local ordered = TagCosts.plan({
			{ swap = "swap.wire", n = 1 },
			{ swap = "swap.metal", n = 1 },
			{ swap = "swap.essence", n = 1 },
		}, { wire = 1, scrap_metal = 1, essence_cell = 1 }, live)
		check(ordered ~= nil and #ordered.lines == 3, "three lines")
		-- a short swap line after an exact line that used the stock
		local short, why, shorts = TagCosts.plan(
			{ { swap = "swap.metal", n = 2 }, { item = "scrap_metal", n = 4 } },
			{ scrap_metal = 5 },
			live
		)
		check(short == nil, "the exact line took the stock first")
		eq(why, "Needs 1 more Metal.", "the swap line is the short one")
		eq(shorts[1].index, 1, "short line index")
	end)

	test("OT-456 quest items, reserved items and premium storage are never spent", function()
		-- a quest item carrying a swap tag is still never spent
		local relic = TagCosts.plan({ { swap = "swap.metal", n = 1 } }, { test_relic = 5 }, testCtx)
		check(relic == nil, "a quest item never pays")
		local cheap = TagCosts.plan({ { swap = "swap.metal", n = 1 } }, { test_relic = 5, scrap_metal = 1 }, testCtx)
		check(cheap ~= nil and same(cheap.take, { scrap_metal = 1 }), "even when it is the cheapest")
		check(not TagCosts.spendable(registry, items, "quest_item"), "quest_item is never spendable")
		check(TagCosts.spendable(registry, items, "lumber"), "lumber is")
		-- reserved counts (equipped or held back) are left alone
		local held = TagCosts.plan({ { item = "wire", n = 3 } }, { wire = 4 }, {
			registry = registry,
			items = items,
			reserved = { wire = 2 },
		})
		check(held == nil, "only 2 Wire are free")
		local fine = TagCosts.plan({ { item = "wire", n = 2 } }, { wire = 4 }, {
			registry = registry,
			items = items,
			reserved = { wire = 2 },
		})
		check(fine ~= nil and same(fine.take, { wire = 2 }), "the free 2 are spent")
		-- holdings are normal counts only: a premium block passed as holdings spends nothing
		local premium = TagCosts.plan({ { swap = "swap.cloth", n = 1 } }, { boundCloth = 50 }, live)
		check(premium == nil, "bound Cloth is not a normal item")
		local bad = TagCosts.plan({ { item = "cloth", n = 1 } }, { cloth = "lots", wire = -2 }, live)
		check(bad == nil, "malformed counts spend nothing")
	end)

	test("OT-456 the player can change a swap line's items before confirming", function()
		local holdings = { scrap_metal = 4, test_iron = 2, test_tin = 4 }
		local chosen = TagCosts.plan({ { swap = "swap.metal", n = 4 } }, holdings, {
			registry = testCtx.registry,
			items = testItems,
			choice = { [1] = { test_tin = 4 } },
		})
		check(chosen ~= nil and same(chosen.take, { test_tin = 4 }), "the player's pick is used")
		local function try(choice: any): (any, string)
			local p, why = TagCosts.plan({ { swap = "swap.metal", n = 4 }, { item = "wire", n = 1 } }, {
				scrap_metal = 4,
				test_tin = 4,
				wire = 1,
				precious_metal = 4,
				test_relic = 4,
			}, { registry = testCtx.registry, items = testItems, choice = choice })
			return p, why
		end
		check(try({ [1] = { test_tin = 3 } }) == nil, "too few")
		eq(select(2, try({ [1] = { test_tin = 5 } })), "Choose exactly 4 Metal.", "too many")
		eq(select(2, try({ [1] = { precious_metal = 4 } })), "Precious Metal cannot pay a Metal cost.", "another group")
		check(try({ [1] = { test_relic = 4 } }) == nil, "a quest item")
		check(try({ [1] = { test_tin = 2.5, scrap_metal = 1.5 } }) == nil, "fractions")
		check(try({ [2] = { lumber = 1 } }) == nil, "an exact line cannot be changed")
		local notHeld, why = try({ [1] = { test_iron = 4 } })
		check(notHeld == nil and why == "Needs 4 more Metal.", "items the player does not have")
		local ok = try({ [1] = { scrap_metal = 2, test_tin = 2 } })
		check(ok ~= nil and show(ok.take) == "scrap_metal=2,test_tin=2,wire=1", "a split pick")
	end)

	test("OT-456 plans are deterministic, pure and applied all or nothing", function()
		local lines = { { swap = "swap.metal", n = 6 }, { item = "wire", n = 2 }, { swap = "swap.essence", n = 2 } }
		local a = { scrap_metal = 3, test_iron = 1, test_tin = 9, wire = 5, essence_putty = 1, essence_brass = 4 }
		local b: { [string]: number } = {}
		for _, k in { "wire", "essence_brass", "test_tin", "scrap_metal", "essence_putty", "test_iron" } do
			b[k] = a[k]
		end
		local before = table.clone(a)
		local p1 = TagCosts.plan(lines, a, testCtx)
		local p2 = TagCosts.plan(lines, b, testCtx)
		check(p1 ~= nil and p2 ~= nil, "payable")
		eq(show(p1.take), show(p2.take), "the same plan whatever the holdings order")
		eq(show(p1.take), "essence_brass=2,scrap_metal=3,test_iron=1,test_tin=2,wire=2", "the expected plan")
		for i = 1, 3 do
			eq(#p1.lines[i].pays, #p2.lines[i].pays, `line {i} pays the same items`)
		end
		check(same(a, before), "planning never changes the holdings")
		local after = TagCosts.apply(a, p1)
		check(after ~= nil and same(a, before), "applying returns a copy")
		eq(show(after :: any), "essence_brass=2,essence_putty=1,test_tin=7,wire=3", "the counts left")
		-- the stash changed between preview and confirm: nothing is removed
		local stale = table.clone(a)
		stale.test_tin = 1
		local none, why = TagCosts.apply(stale, p1)
		check(none == nil and why == "Those items are no longer there.", "a stale plan is refused")
		eq(stale.test_tin, 1, "and nothing was removed")
		check(TagCosts.apply(a, { take = { wire = 0 } }) == nil, "a malformed plan is refused")
		check(TagCosts.apply(a, nil) == nil, "no plan")
	end)
end
