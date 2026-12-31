--!strict
-- Tests: OT-520 multi-route main questline data and route choice rules
-- (spec 08 section 5, D216, D217, D353).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local Routes = ctx.loadModule(ctx.SHARED .. "MainQuestRoutes.luau")
	local pool = ctx.loadModule(ctx.SHARED .. "Quests/contracts/main_routes.luau")
	local contracts = pool.contracts

	local LINE_IDS = { "lanterns_rest_main", "rust_lands_main" }

	local function rarityOrder(id: string): number
		local item = ctx.ItemDb.get(id)
		check(item ~= nil, `reward item {id} exists`)
		return ctx.ItemDb.Rarities[item.rarity].order
	end

	test("OT-520 data: two new main lines validate and keep existing line ids", function()
		eq(pool.id, "main_routes", "pool id")
		local Q = ctx.loadModule(ctx.SHARED .. "Quests/init.luau")
		local factions: { [string]: boolean } = {}
		for _, file in ctx.fs.readDir(ctx.SHARED .. "Factions") do
			if string.sub(file, -5) == ".luau" then
				local faction = ctx.loadModule(ctx.SHARED .. "Factions/" .. file)
				factions[faction.id] = true
			end
		end
		local deps = { itemDb = ctx.ItemDb, mapList = ctx.MapList, config = ctx.Config, factions = factions }
		eq(pool.testOnly, true, "the pool stays out of live offers until the wiring lands")
		eq(#Q.loadPools({ pool }, deps, false), 0, "nothing live is offered from the new pool yet")
		local list, errs = Q.loadPools({ pool }, deps, true)
		eq(#errs, 0, "main_routes validates: " .. table.concat(errs, "; "))
		eq(#list, #contracts, "every main route contract is offerable in shape")
		local ok, problems = Routes.validateLines(contracts)
		check(ok, "validateLines: " .. table.concat(problems, "; "))
		eq(Routes.Lines.lanterns_rest_main.opensRegion, "forest_cabin", "Lantern's Rest opens Forest Cabin")
		eq(Routes.Lines.rust_lands_main.opensRegion, "rust_junction", "Rust Lands opens Rust Junction")
		-- Existing line ids stay unchanged and are not reused by the new lines.
		for _, file in { "horror.luau", "western.luau" } do
			local old = ctx.loadModule(ctx.SHARED .. "Quests/contracts/" .. file)
			for _, contract in old.contracts do
				check(contract.line ~= "lanterns_rest_main", "new Lantern line is a new id")
				check(contract.line ~= "rust_lands_main", "new Rust line is a new id")
			end
		end
		local horror = ctx.loadModule(ctx.SHARED .. "Quests/contracts/horror.luau")
		local western = ctx.loadModule(ctx.SHARED .. "Quests/contracts/western.luau")
		local seen: { [string]: boolean } = {}
		for _, contract in horror.contracts do
			seen[contract.line or ""] = true
		end
		for _, contract in western.contracts do
			seen[contract.line or ""] = true
		end
		check(seen.lamplighters_round, "existing lamplighters_round line stays")
		check(seen.water_for_dust_creek, "existing water_for_dust_creek line stays")
	end)

	test("OT-520 data: opening, three routes of two steps and a shared finale per line", function()
		for _, lineId in LINE_IDS do
			local opening = Routes.openingStep(contracts, lineId)
			check(opening ~= nil, lineId .. " has an opening step")
			eq(opening.kind, "capture", "opening is a capture step")
			eq(opening.variant, "hold_zone", "opening holds a zone")
			eq(opening.step, 1, "opening is step 1")
			for _, route in Routes.Routes do
				local steps = Routes.routeSteps(contracts, lineId, route)
				eq(#steps, 2, `{lineId} {route} has two steps`)
				eq(steps[1].step, 2, "first route step is step 2")
				eq(steps[2].step, 3, "second route step is step 3")
				local finale = Routes.finaleStep(contracts, lineId, route)
				check(finale ~= nil, `{lineId} {route} has a finale`)
				eq(finale.kind, "capture", "finale is a capture step")
				eq(finale.variant, "carry_item", "finale carries an item out")
				eq(finale.step, 4, "finale is step 4")
			end
			local fight = Routes.routeSteps(contracts, lineId, "fight")
			for _, step in fight do
				eq(step.kind, "eliminate", "fight steps use eliminate")
				eq(step.variant, "killer_knockout", "fight steps use boss knockdowns")
				check(table.find(ctx.killerIds, step.target.killer) ~= nil, "fight target is a real boss")
			end
			local stealth = Routes.routeSteps(contracts, lineId, "stealth")
			eq(stealth[1].kind, "capture", "stealth first step is a capture")
			eq(stealth[1].unseen, true, "stealth first step rewards staying unseen")
			eq(stealth[2].variant, "carry_item", "stealth second step carries an item out")
			eq(stealth[2].unseen, true, "stealth second step rewards staying unseen")
			for _, step in Routes.routeSteps(contracts, lineId, "scavenge") do
				eq(step.kind, "scavenge", "scavenge steps use scavenge")
				check(#step.target.items >= 2 and #step.target.items <= 4, "scavenge names 2 to 4 alternatives")
				for _, id in step.target.items do
					eq(ctx.ItemDb.get(id).rarity, "common", "scavenge asks for common materials")
				end
			end
		end
	end)

	test("OT-520 data: no step needs a time stage, event, rare drop or faction rank", function()
		for _, contract in contracts do
			eq(contract.timeStage, nil, contract.id .. " has no time stage")
			eq(contract.warn, nil, contract.id .. " has no event warning")
			eq(contract.rank, 1, contract.id .. " needs no faction rank beyond rank 1")
			check(contract.tier == "line", contract.id .. " is a line step")
		end
	end)

	test("OT-520 route choice: choose after the opening, change until the first route step", function()
		local fresh = Routes.newProgress("lanterns_rest_main")
		eq(Routes.nextStage(fresh), "opening", "a new line starts at the opening")
		local refused, reason = Routes.chooseRoute(fresh, "fight")
		check(not refused, "no route choice before the opening")
		eq(reason, "opening_not_done", "reason")

		local opened = Routes.completeOpening(fresh)
		eq(Routes.nextStage(opened), "choose_route", "after the opening a route is chosen")
		check(Routes.canChooseRoute(opened), "route can be chosen after the opening")
		local unknown, unknownReason = Routes.chooseRoute(opened, "fly")
		check(not unknown, "an unknown route is refused")
		eq(unknownReason, "unknown_route", "reason")

		local ok, _, chosen = Routes.chooseRoute(opened, "fight")
		check(ok, "fight can be chosen")
		eq(chosen.route, "fight", "fight is chosen")
		eq(opened.route, nil, "the input progress is unchanged")

		local withProgress = Routes.recordRouteProgress(chosen, 2)
		eq(withProgress.routeProgress, 2, "partial route progress is recorded")
		local changedOk, _, changed = Routes.chooseRoute(withProgress, "stealth")
		check(changedOk, "the route can change before the first route step is done")
		eq(changed.route, "stealth", "stealth is now chosen")
		eq(changed.routeProgress, 0, "progress on the abandoned route is dropped")
		eq(#changed.routeStepsDone, 0, "no route steps carry over")

		local steppedOk, _, stepped = Routes.completeRouteStep(changed, 1)
		check(steppedOk, "the first stealth step can be done")
		local locked, lockedReason = Routes.chooseRoute(stepped, "scavenge")
		check(not locked, "the route cannot change after the first route step is done")
		eq(lockedReason, "route_locked", "reason")
		check(not Routes.canChooseRoute(stepped), "choice is closed after the first route step")

		local abandoned = Routes.abandonRoute(withProgress)
		eq(abandoned.route, nil, "abandoning drops the route")
		eq(abandoned.routeProgress, 0, "abandoning drops its progress")
		eq(Routes.nextStage(abandoned), "choose_route", "a new route can be chosen after abandoning")
	end)

	test("OT-520 route abandon: refused after a route step or the finale is done", function()
		local state = Routes.completeOpening(Routes.newProgress("lanterns_rest_main"))
		local _, _, chosen = Routes.chooseRoute(state, "fight")
		local withProgress = Routes.recordRouteProgress(chosen, 2)
		local abandoned = Routes.abandonRoute(withProgress)
		eq(abandoned.route, nil, "abandoning before any route step still drops the route")
		eq(abandoned.routeProgress, 0, "abandoning before any route step still drops its progress")

		local _, _, stepped = Routes.completeRouteStep(chosen, 1)
		local steppedProgress = Routes.recordRouteProgress(stepped, 3)
		eq(steppedProgress.routeProgress, 3, "partial progress toward the next step is recorded")
		local kept = Routes.abandonRoute(steppedProgress)
		eq(kept.route, "fight", "abandoning after the first route step keeps the route")
		eq(#kept.routeStepsDone, 1, "abandoning after the first route step keeps done steps")
		eq(kept.routeStepsDone[1], 1, "the first route step stays done")
		eq(kept.routeProgress, 3, "abandoning after the first route step keeps partial progress")
		local switched, switchReason = Routes.chooseRoute(kept, "stealth")
		check(not switched, "abandoning then choosing cannot switch routes after a step is done")
		eq(switchReason, "route_locked", "reason")

		local _, _, afterTwo = Routes.completeRouteStep(stepped, 2)
		local _, _, done = Routes.completeFinale(afterTwo)
		local keptDone = Routes.abandonRoute(done)
		eq(keptDone.route, "fight", "abandoning after the finale keeps the route")
		eq(#keptDone.routeStepsDone, 2, "abandoning after the finale keeps done steps")
		eq(keptDone.finaleDone, true, "abandoning after the finale keeps the finale done")
		eq(Routes.nextStage(keptDone), "done", "the line stays done after a refused abandon")

		local finaleOnly = Routes.newProgress("lanterns_rest_main")
		finaleOnly.openingDone = true
		finaleOnly.route = "stealth"
		finaleOnly.routeProgress = 4
		finaleOnly.finaleDone = true
		local keptFinale = Routes.abandonRoute(finaleOnly)
		eq(keptFinale.route, "stealth", "a done finale alone refuses abandoning")
		eq(keptFinale.routeProgress, 4, "a done finale alone keeps partial progress")
		eq(keptFinale.finaleDone, true, "a done finale alone stays done")
	end)

	test("OT-520 route progress: only while a route step remains on an active route", function()
		local fresh = Routes.newProgress("lanterns_rest_main")
		eq(Routes.recordRouteProgress(fresh, 5).routeProgress, 0, "no progress before the opening")

		local beforeOpening = Routes.newProgress("lanterns_rest_main")
		beforeOpening.route = "fight"
		beforeOpening.routeProgress = 1
		eq(Routes.recordRouteProgress(beforeOpening, 5).routeProgress, 1, "no progress before the opening is done")

		local opened = Routes.completeOpening(fresh)
		eq(Routes.recordRouteProgress(opened, 5).routeProgress, 0, "no progress without a chosen route")
		opened.routeProgress = 4
		eq(Routes.recordRouteProgress(opened, 5).routeProgress, 4, "existing progress is unchanged without a route")

		local _, _, chosen = Routes.chooseRoute(Routes.completeOpening(fresh), "fight")
		eq(Routes.recordRouteProgress(chosen, 2).routeProgress, 2, "progress is recorded on an active route")

		local _, _, stepped = Routes.completeRouteStep(chosen, 1)
		eq(Routes.recordRouteProgress(stepped, 3).routeProgress, 3, "progress is recorded while a step remains")

		local _, _, afterTwo = Routes.completeRouteStep(stepped, 2)
		eq(Routes.recordRouteProgress(afterTwo, 5).routeProgress, 0, "no progress after both route steps")
		afterTwo.routeProgress = 3
		eq(Routes.recordRouteProgress(afterTwo, 5).routeProgress, 3, "existing progress is unchanged at the finale")

		local _, _, ready = Routes.completeRouteStep(stepped, 2)
		local _, _, done = Routes.completeFinale(ready)
		eq(Routes.recordRouteProgress(done, 5).routeProgress, 0, "no progress after the finale is done")
	end)

	test("OT-520 each route reaches the shared finale", function()
		for _, lineId in LINE_IDS do
			for _, route in Routes.Routes do
				local state = Routes.completeOpening(Routes.newProgress(lineId))
				local ok, _, chosen = Routes.chooseRoute(state, route)
				check(ok, `{lineId} {route} can be chosen`)
				eq(Routes.nextStage(chosen), "route", "route steps come next")
				local early, earlyReason = Routes.completeFinale(chosen)
				check(not early, "the finale cannot be done before the route steps")
				eq(earlyReason, "not_ready_for_finale", "reason")
				local outOfOrder, orderReason = Routes.completeRouteStep(chosen, 2)
				check(not outOfOrder, "route steps are done in order")
				eq(orderReason, "out_of_order", "reason")
				local _, _, afterOne = Routes.completeRouteStep(chosen, 1)
				check(not Routes.isReadyForFinale(afterOne), "one route step is not enough")
				local _, _, afterTwo = Routes.completeRouteStep(afterOne, 2)
				check(Routes.isReadyForFinale(afterTwo), `{lineId} {route} reaches the finale`)
				eq(Routes.nextStage(afterTwo), "finale", "the finale comes next")
				local doneOk, _, done = Routes.completeFinale(afterTwo)
				check(doneOk, "the finale can be done")
				eq(Routes.nextStage(done), "done", "the line is done after the finale")
			end
		end
	end)

	test("OT-520 finale rewards differ by route, stay within caps and are tunable", function()
		for _, lineId in LINE_IDS do
			local line = Routes.Lines[lineId]
			local coins: { [string]: number } = {}
			for _, route in Routes.Routes do
				local reward = Routes.finaleReward(lineId, route)
				check(reward ~= nil, `{lineId} {route} has a finale reward`)
				eq(reward.tunable, true, "finale rewards are marked tunable")
				eq(reward.keepsake, line.keepsake, "the keepsake is the same on every route")
				check(ctx.ItemDb.get(reward.keepsake) ~= nil, "the keepsake is an existing item")
				check(Routes.withinCaps(reward), `{lineId} {route} reward is within the caps`)
				check(reward.coins <= ctx.Config.Quests.MaxRewardCoins, "coins within the live cap")
				check(#reward.items <= ctx.Config.Quests.MaxRewardItems, "item stacks within the live cap")
				coins[route] = reward.coins
				-- The data finale matches the pure reward for the same route.
				local finale = Routes.finaleStep(contracts, lineId, route)
				eq(finale.reward.coins, reward.coins, "data and rules agree on Credits")
				eq(#finale.reward.items, #reward.items, "data and rules agree on item stacks")
				eq(finale.keepsake, reward.keepsake, "data and rules agree on the keepsake")
			end
			eq(coins.fight, 250, "fight finale pays 250 Credits (C)")
			eq(coins.stealth, 200, "stealth finale pays 200 Credits (C)")
			eq(coins.scavenge, 150, "scavenge finale pays 150 Credits (C)")
			check(coins.fight ~= coins.stealth and coins.stealth ~= coins.scavenge, "Credits differ by route")

			local fight = Routes.finaleReward(lineId, "fight")
			eq(fight.items[1].id, "scrap_metal", "fight pays Scrap Metal")
			eq(fight.items[1].count, 10, "fight pays 10 Scrap Metal")
			check(
				rarityOrder(fight.items[2].id) >= 2 and rarityOrder(fight.items[2].id) <= 3,
				"fight item is Uncommon to Rare"
			)
			eq(fight.items[2].count, 1, "fight pays one such item")

			local stealth = Routes.finaleReward(lineId, "stealth")
			eq(stealth.items[1].id, line.mainMaterial, "stealth pays the region main material")
			eq(stealth.items[1].count, 12, "stealth pays 12 of it")
			eq(ctx.ItemDb.get(stealth.items[2].id).rarity, "rare", "stealth item is Rare")
			eq(stealth.items[2].count, 1, "stealth pays one Rare item")

			local scavenge = Routes.finaleReward(lineId, "scavenge")
			eq(scavenge.items[1].id, line.mainMaterial, "scavenge pays the region main material")
			eq(scavenge.items[1].count, 15, "scavenge pays 15 of it")
			eq(#scavenge.items, 3, "scavenge pays the material plus two items")
			for i = 2, 3 do
				check(rarityOrder(scavenge.items[i].id) <= 2, "scavenge items are Common to Uncommon")
				eq(scavenge.items[i].count, 1, "each scavenge item is one")
			end
			check(not Routes.withinCaps({ coins = 601 }), "rewards above the Credit cap are refused")
			check(
				not Routes.withinCaps({ coins = 10, items = { { id = "cloth", count = 21 } } }),
				"oversized stacks are refused"
			)
		end
		eq(Routes.finaleReward("no_such_line", "fight"), nil, "an unknown line has no finale reward")
		eq(Routes.finaleReward("lanterns_rest_main", "fly"), nil, "an unknown route has no finale reward")
	end)

	test("OT-520 pure: no requires or live wiring", function()
		for _, path in
			{
				ctx.GAME .. "/shared/src/shared/MainQuestRoutes.luau",
				ctx.GAME .. "/shared/src/shared/Quests/contracts/main_routes.luau",
			}
		do
			local src = ctx.fs.readFile(path)
			check(string.find(src, "require%(") == nil, path .. " has no requires")
			for _, word in { "DataStore", "MemoryStore", "MessagingService", "Remote", "Players", "game:" } do
				check(string.find(src, word, 1, true) == nil, `no {word} in {path}`)
			end
		end
		local questSource = ctx.fs.readFile(ctx.GAME .. "/shared/src/shared/Quests/init.luau")
		check(string.find(questSource, "main_routes", 1, true) == nil, "Quests does not load the new pool yet")
		check(string.find(questSource, "MainQuestRoutes", 1, true) == nil, "Quests does not load the new rules yet")
	end)
end
