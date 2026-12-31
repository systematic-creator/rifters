--!strict
return function(ctx: any)
	local test, eq = ctx.test, ctx.eq
	local shared = ctx.GAME .. "/shared/src/shared/"
	local Model = ctx.loadModule(shared .. "CodexModel.luau")
	local Catalog = ctx.loadModule(shared .. "CodexCatalog.luau")
	local Progress = ctx.loadModule(shared .. "CodexProgress.luau", {
		script = { Parent = { CodexModel = Model, CodexCatalog = Catalog } },
		require = function(module: any)
			return module
		end,
	})
	local mob, boss = "gremlin", "masked_slasher"
	local kill = { final = true, killingBlow = true }

	test("OT-534 encounters require close sight or direct interaction", function()
		local save = Model.default()
		Progress.recordEncounter(save, mob, { sound = true, distance = 1 })
		Progress.recordEncounter(save, mob, { lineOfSight = true, distance = 30.01 })
		eq(save.b[mob], nil, "sound and distant sight ignored")
		Progress.recordEncounter(save, mob, { lineOfSight = true, distance = 30 })
		eq(save.b[mob], "1:0:0", "inclusive sight boundary")
		for _, signal in { "attacked", "affected", "damaged" } do
			local fresh = Model.default()
			Progress.recordEncounter(fresh, boss, { [signal] = true })
			eq(Model.stage(fresh, boss), 1, signal)
		end
		Progress.recordDefeat(save, "training_dummy", kill)
		eq(save.b.training_dummy, nil, "excluded creature")
	end)

	test("OT-534 final defeats reveal stages and cap counts", function()
		local save = Model.default()
		Progress.recordDefeat(save, boss, { final = true, knockdown = true, killingBlow = true })
		Progress.recordDefeat(save, boss, { final = false, distance = 2 })
		eq(save.b[boss], nil, "knockdown and nonfinal events ignored")
		for _, id in { mob, boss } do
			local behavior = if id == mob then 3 else 1
			local cap = if id == mob then 10 else 3
			for n = 1, cap + 1 do
				Progress.recordDefeat(save, id, kill)
				eq(Model.stage(save, id), if n >= cap then 3 elseif n >= behavior then 2 else 1, `{id} stage {n}`)
				eq(Model.defeats(save, id), math.min(n, cap), "capped defeats")
				eq(Model.isRead(save, id), n ~= 1 and n ~= behavior and n ~= cap, "only new stages unread")
				Progress.markRead(save, Catalog.byEnemyId(id).key)
			end
		end
	end)

	test("OT-534 squad credit is independent of loot ownership", function()
		local save = Model.default()
		Progress.recordDefeat(save, mob, { final = true, distance = 40.01, lootOwner = true })
		eq(save.b[mob], nil, "distant loot owner")
		Progress.recordDefeat(save, mob, { final = true, distance = 40, lootOwner = false })
		eq(save.b[mob], "1:1:0", "nearby squadmate")
		Progress.recordDefeat(save, mob, { final = true, distance = 50, sighted = true })
		Progress.recordDefeat(save, mob, { final = true, distance = 50, damaged = true })
		eq(save.b[mob], "2:3:0", "sight or damage also qualifies")
	end)

	test("OT-534 failure drops only pending lore", function()
		local save, raid = Model.default(), { pendingLore = {} }
		Progress.recordEncounter(save, mob, { attacked = true })
		Progress.recordDefeat(save, boss, kill)
		Progress.queueLore(raid, Catalog.byEnemyId(boss).loreKey)
		Progress.failRaid(raid)
		Progress.commitExtraction(save, raid)
		eq(save.b[mob], "1:0:0", "encounter retained")
		eq(save.b[boss], "2:1:0", "defeat retained")
		eq(save.lore.boss_masked_slasher, nil, "no carryover")
	end)

	test("OT-534 extraction unlocks pages once and read flags drive section badges", function()
		local save, raid = Model.default(), { pendingLore = {} }
		Progress.markRead(save, "lore:hub_intro")
		Progress.recordDefeat(save, mob, kill)
		Progress.queueLore(raid, "lore:hub_intro")
		Progress.queueLore(raid, "hidden_page")
		Progress.queueLore(raid, Catalog.byEnemyId(boss).loreKey)
		eq(Progress.getUnreadCounts(save).lore, 0, "pending pages hidden")
		eq(save.lore.hidden_page, nil, "no early unlock")
		Progress.commitExtraction(save, raid)
		eq(next(raid.pendingLore), nil, "queue drained")
		eq(save.lore.hub_intro, 1, "read page preserved")
		eq(save.lore.hidden_page, 0, "hidden page unlocked")
		local counts = Progress.getUnreadCounts(save)
		eq(counts.bestiary, 1, "bestiary badge")
		eq(counts.lore, 2, "lore badge")
		eq(counts.total, 3, "tab badge")
		Progress.markRead(save, "lore:boss_masked_slasher")
		eq(Progress.getUnreadCounts(save).total, 2, "single read")
		Progress.markAllRead(save)
		eq(Progress.getUnreadCounts(save).total, 0, "all cleared")
		eq(Model.unreadCount(save), 0, "model agrees")
		eq(save.b[mob], "1:1:1", "progress preserved")
	end)
end
