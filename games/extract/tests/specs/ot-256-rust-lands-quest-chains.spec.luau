--!strict
return function(ctx: any)
	local shared = ctx.SHARED
	local quests = ctx.loadModule(shared .. "Quests/init.luau")
	local pool = ctx.loadModule(shared .. "Quests/contracts/western.luau")
	local factions = {}
	for _, file in ctx.fs.readDir(shared .. "Factions") do
		if file:sub(-5) == ".luau" then
			table.insert(factions, ctx.loadModule(shared .. "Factions/" .. file))
		end
	end
	local western = ctx.loadModule(shared .. "Factions/western.luau")
	local manifest = ctx.loadModule(ctx.GAME .. "/places/maps/dust_creek/src/map/Manifest.luau")
	local mobs = {}
	local drops = {}
	for _, spawnInfo in manifest.mobs.spawns do
		local family = spawnInfo.mob
		mobs[family] = true
		local mob = ctx.loadModule(shared .. "Mobs/" .. family .. ".luau")
		for _, entry in mob.loot.table.entries do
			if entry.item then
				drops[entry.item] = true
			end
		end
	end
	for _, entry in ctx.LootTables.killer_dust_creek.entries do
		if entry.item then
			drops[entry.item] = true
		end
	end
	local deps = {
		config = ctx.Config,
		itemDb = ctx.ItemDb,
		mapList = ctx.MapList,
		factions = { [western.id] = true },
		mobs = mobs,
		sold = quests.soldItems(ctx.Shop, factions),
	}
	ctx.test("Rust Lands questlines validate and use obtainable Dust Creek targets", function()
		for _, c in pool.contracts do
			if c.tier ~= "line" then
				continue
			end
			local ok, problems = quests.validate(c, deps)
			ctx.check(ok, c.id .. table.concat(problems, ", "))
			ctx.check(quests.available(c, deps), c.id .. " available")
			ctx.eq(c.faction, "western", c.id)
			ctx.eq(#c.scope.maps, 1, c.id)
			ctx.eq(c.scope.maps[1], "dust_creek", c.id)
			if c.target.family then
				ctx.check(mobs[c.target.family] == true, c.id)
			end
			for _, id in c.target.items or {} do
				ctx.check(drops[id] == true, c.id .. " missing drop " .. id)
			end
			local value = c.reward.coins
			for _, item in c.reward.items or {} do
				local definition = ctx.ItemDb.get(item.id)
				ctx.check(definition ~= nil, c.id .. " unknown reward " .. item.id)
				value += definition.value * item.count
			end
			ctx.check(value <= 82 and c.reward.cp <= 30, c.id .. " normal step budget")
		end
	end)
	ctx.test("Rust Lands questlines have four ordered steps and one item finale each", function()
		local counts: { [string]: number } = { water_for_dust_creek = 0, the_assay_ledger = 0 }
		for _, c in pool.contracts do
			if c.tier ~= "line" then
				continue
			end
			ctx.check(counts[c.line] ~= nil, c.id)
			counts[c.line] += 1
			ctx.eq(c.step, counts[c.line], c.id)
			ctx.eq(c.finale == true, c.step == 4, c.id)
			if c.finale then
				ctx.eq(#c.reward.items, 1, c.id)
			end
		end
		for line, count in counts do
			ctx.eq(count, 4, line)
		end
	end)
end
