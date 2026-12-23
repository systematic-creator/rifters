--!strict
return function(ctx: any)
	local shared = ctx.SHARED
	local quests = ctx.loadModule(shared .. "Quests/init.luau")
	local pool = ctx.loadModule(shared .. "Quests/contracts/scifi.luau")
	local factions, known, mobs = {}, {}, {}
	for _, file in ctx.fs.readDir(shared .. "Factions") do
		if file:match("%.luau$") then
			local faction = ctx.loadModule(shared .. "Factions/" .. file)
			table.insert(factions, faction)
			known[faction.id] = true
		end
	end
	for _, file in ctx.fs.readDir(shared .. "Mobs") do
		local family = file:match("^(.+)%.luau$")
		if family then
			mobs[family] = true
		end
	end
	local deps: any = {
		config = ctx.Config,
		itemDb = ctx.ItemDb,
		mapList = ctx.MapList,
		factions = known,
		mobs = mobs,
		sold = quests.soldItems(ctx.Shop, factions),
	}
	ctx.test("Neon Spire contracts validate and require their map", function()
		ctx.eq(pool.id, "scifi", "pool id")
		local ids = {}
		local future = table.clone(deps)
		future.mapList = { { id = "neon_spire" } }
		local storage = {}
		for _, entry in ctx.LootTables.storage.entries do
			if entry.item then
				storage[entry.item] = true
			end
		end
		for _, c in pool.contracts do
			local ok, problems = quests.validate(c, deps)
			ctx.check(ok, c.id .. " " .. table.concat(problems, ", "))
			ctx.check(not ids[c.id], c.id .. " is unique")
			ids[c.id] = true
			ctx.check(not quests.available(c, deps), c.id .. " waits for registration")
			ctx.check(quests.available(c, future), c.id .. " available on Neon Spire")
			if c.target.family then
				ctx.check(mobs[c.target.family] == true, c.id .. " known mob family")
			end
			for _, id in c.target.items or {} do
				ctx.check(storage[id] and ctx.ItemDb.get(id) ~= nil, c.id .. " storage loot " .. id)
			end
			for _, item in c.reward.items or {} do
				ctx.check(ctx.ItemDb.get(item.id) ~= nil, c.id .. " known reward " .. item.id)
				ctx.eq(item.count, 1, c.id .. " single item")
			end
		end
	end)

	ctx.test("Neon Spire lines have ordered steps and a single item finale at normal CP", function()
		local lengths: { [string]: number } =
			{ static_in_the_undercity = 4, the_elevator_key = 3, dead_decks = 4, lights_in_the_lab = 4 }
		local seen: { [string]: number } = {}
		for _, c in pool.contracts do
			ctx.eq(c.tier, "line", c.id)
			ctx.check(lengths[c.line] ~= nil, c.id .. " expected line")
			seen[c.line] = (seen[c.line] or 0) + 1
			ctx.eq(c.step, seen[c.line], c.id .. " step")
			ctx.eq(c.faction, if c.line == "static_in_the_undercity" then "cyberpunk" else "scifi", c.id .. " faction")
			local last = c.step == lengths[c.line]
			ctx.eq(c.finale == true, last, c.id .. " finale")
			ctx.eq(#(c.reward.items or {}), if last then 1 else 0, c.id .. " item count")
			ctx.eq(c.reward.cp, 20, c.id .. " CP")
			ctx.eq(c.reward.coins, 150, c.id .. " Credits")
		end
		for line, count in lengths do
			ctx.eq(seen[line], count, line .. " length")
		end
	end)
end
