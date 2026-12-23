--!strict
-- OT-195 level-scaled loot (enemy_levels.md section 5, loot_layers.md section 1.3): a region's
-- tier scales its containers by RF(T), a mob's loot tier scales its pool by 1 + 0.08 (t - 1),
-- the extra only in general items and components; tier 1 is today's loot and the genre layer
-- (the CP-bearing part) never moves. Loaded by games/extract/tests/run.luau.
return function(ctx)
	local GAME = ctx.GAME
	local ItemDb = ctx.ItemDb
	local LootTables = ctx.LootTables
	local MapList = ctx.MapList
	local SHARED = ctx.SHARED
	local Config = ctx.Config
	local check = ctx.check
	local eq = ctx.eq
	local fs = ctx.fs
	local loadModule = ctx.loadModule
	local test = ctx.test

	local ContainerTypes = loadModule(SHARED .. "ContainerTypes.luau")
	local deps = { ItemDb = ItemDb, LootTables = LootTables, MapList = MapList, ContainerTypes = ContainerTypes }
	local LootLayers = loadModule(
		SHARED .. "LootLayers.luau",
		(
				{
					script = {
						Parent = {
							ItemDb = "ItemDb",
							LootTables = "LootTables",
							MapList = "MapList",
							ContainerTypes = "ContainerTypes",
						},
					},
					require = function(name: string): any
						return deps[name] or error("LootLayers requires an unknown module " .. tostring(name))
					end,
					math = math,
					table = table,
					type = type,
					pairs = pairs,
					ipairs = ipairs,
					setmetatable = setmetatable,
					tostring = tostring,
					error = error,
				}
			) :: any
	)
	local levelEnv = table.clone(ctx.buildEnv)
	levelEnv.script = { Parent = { Config = Config } }
	levelEnv.require = function(m: any): any
		return m
	end
	local EnemyLevel = loadModule(SHARED .. "EnemyLevel.luau", levelEnv)

	local function near(a: number, b: number, rel: number): boolean
		return math.abs(a - b) <= rel * math.max(math.abs(a), math.abs(b), 1e-9)
	end
	local function totalWeight(t: any): number
		local w = 0
		for _, row in t.entries do
			w += row.weight
		end
		return w
	end
	-- coins per roll outside the general layer (genre, map and off-genre rows)
	local function held(values: { [string]: number }): number
		local v = 0
		for layer, x in values do
			if layer ~= "general" and layer ~= "empty" then
				v += x
			end
		end
		return v
	end

	local maps = {}
	for _, entry in MapList do
		local path = `{GAME}/places/maps/{entry.id}/src/map/Manifest.luau`
		if entry.genre and fs.isFile(path) then
			local manifest = loadModule(path)
			local tables = table.clone(LootTables)
			for name, t in manifest.lootTableOverrides or {} do
				tables[name] = t
			end
			table.insert(maps, { id = entry.id, genre = entry.genre, tables = tables })
		end
	end

	local mobs = {}
	for _, file in fs.readDir(SHARED .. "Mobs/") do
		if string.sub(file, -5) == ".luau" then
			local mob = loadModule(SHARED .. "Mobs/" .. file)
			if type(mob.loot) == "table" and type(mob.loot.table) == "table" then
				table.insert(mobs, mob)
			end
		end
	end
	table.sort(mobs, function(a, b)
		return a.id < b.id
	end)

	test("OT-195 the tier factors: RF(T) to 1.60, the loot-tier factor to 1.40, tier 1 is 1", function()
		eq(LootLayers.regionFactor(nil), 1, "no tier")
		eq(LootLayers.regionFactor(1), 1, "tier 1")
		check(near(LootLayers.regionFactor(2), 1.10, 1e-12), "tier 2")
		check(near(LootLayers.regionFactor(4), 1.30, 1e-12), "tier 4")
		check(near(LootLayers.regionFactor(12), 1.60, 1e-12), "RF cap")
		eq(LootLayers.lootTierFactor(1), 1, "loot tier 1")
		check(near(LootLayers.lootTierFactor(3), 1.16, 1e-12), "loot tier 3")
		check(near(LootLayers.lootTierFactor(6), 1.40, 1e-12), "loot tier 6")
		check(near(LootLayers.lootTierFactor(9), 1.40, 1e-12), "loot-tier cap")
		eq(EnemyLevel.lootTier(8), 1, "level 8 is loot tier 1")
		eq(EnemyLevel.lootTier(9), 2, "level 9 is loot tier 2")
	end)

	test("OT-195 containers: tier 1 unchanged; tiers 2-4 pay RF(T), the genre layer held", function()
		local scaled = 0
		for _, m in maps do
			for name, base in m.tables do
				if type(base) ~= "table" or base.entries == nil or string.sub(name, 1, 7) == "killer_" then
					continue
				end
				local one = LootLayers.compose(m.id, nil, name, { tables = m.tables })
				local tier1 = LootLayers.compose(m.id, nil, name, { tables = m.tables, tier = 1 })
				check(tier1 == one, `{m.id}/{name}: tier 1 is not today's table`)
				local v1 = LootLayers.expectedValue(one)
				local layers1 = LootLayers.layerValues(one, m.genre, m.id)
				for _, tier in { 2, 3, 4 } do
					local t = LootLayers.compose(m.id, nil, name, { tables = m.tables, tier = tier })
					local label = `{m.id}/{name} tier {tier}`
					eq(t.rolls, one.rolls, label .. ": rolls")
					check(near(totalWeight(t), totalWeight(one), 1e-9), label .. ": total weight")
					local layers = LootLayers.layerValues(t, m.genre, m.id)
					check(near(held(layers), held(layers1), 1e-9), label .. ": the genre layer moved")
					if (layers1.general or 0) > 0 then
						local want = v1 * LootLayers.regionFactor(tier)
						check(
							near(LootLayers.expectedValue(t), want, 0.02),
							`{label}: {LootLayers.expectedValue(t)} vs {want}`
						)
						scaled += 1
					else
						check(near(LootLayers.expectedValue(t), v1, 1e-9), label .. ": no general rows, no change")
					end
					for _, row in t.entries do
						check(row.min == nil or row.min >= 1, label .. ": count below 1")
					end
				end
			end
		end
		check(scaled > 0, "no container table was scaled")
	end)

	test("OT-195 mob pools: tier rows from their tier, value 1 + 0.08 (t - 1), genre rows held", function()
		local tierRows = 0
		for _, mob in mobs do
			local pool = mob.loot.table
			local base = LootLayers.levelTable(pool, 1)
			local hasTierRows = false
			for _, row in pool.entries do
				if row.minTier ~= nil then
					hasTierRows = true
					tierRows += 1
					check(row.minTier >= 2 and row.minTier <= 6, `{mob.id}: minTier {row.minTier}`)
					local item = ItemDb.get(row.item)
					check(
						item ~= nil and (item.category == "component" or table.find(item.genres or {}, "all") ~= nil),
						`{mob.id}: a tier row must be general or a component ({row.item})`
					)
				end
			end
			if not hasTierRows then
				check(base == pool, `{mob.id}: tier 1 is not the pool itself`)
			end
			local v1 = LootLayers.expectedValue(base)
			local layers1 = LootLayers.layerValues(base)
			for t = 1, 6 do
				local scaled = LootLayers.levelTable(pool, t)
				local label = `{mob.id} loot tier {t}`
				eq(scaled.rolls, pool.rolls, label .. ": rolls")
				for _, row in scaled.entries do
					check(row.minTier == nil, label .. ": minTier left on a row")
				end
				for _, row in pool.entries do
					if row.minTier ~= nil then
						local found = false
						for _, r in scaled.entries do
							found = found or r.item == row.item
						end
						check(found == (t >= row.minTier), `{label}: {row.item} (minTier {row.minTier})`)
					end
				end
				check(near(held(LootLayers.layerValues(scaled)), held(layers1), 1e-9), label .. ": genre rows moved")
				if (layers1.general or 0) > 0 then
					local want = v1 * LootLayers.lootTierFactor(t)
					check(
						near(LootLayers.expectedValue(scaled), want, 0.02),
						`{label}: {LootLayers.expectedValue(scaled)} vs {want}`
					)
				end
			end
		end
		check(tierRows >= 3, "fewer than 3 mob tier rows")
	end)

	test("OT-195 scaling never changes item values or adds items, and the knockout pot is 24", function()
		for _, mob in mobs do
			local items: { [string]: boolean } = {}
			for _, row in mob.loot.table.entries do
				if row.item then
					items[row.item] = true
				end
			end
			for _, row in LootLayers.levelTable(mob.loot.table, 6).entries do
				check(row.item == nil or items[row.item], `{mob.id}: {row.item} is not in its pool`)
			end
		end
		eq(Config.Knockout.KnockoutCoins, 24, "the knockout pot does not scale")
		-- base tables untouched by composing and levelling
		local before = LootLayers.expectedValue(LootTables.storage)
		for _, tier in { 2, 3, 4 } do
			LootLayers.compose(maps[1].id, nil, "storage", { tables = maps[1].tables, tier = tier })
		end
		check(near(LootLayers.expectedValue(LootTables.storage), before, 1e-12), "compose changed the base table")
	end)
end
