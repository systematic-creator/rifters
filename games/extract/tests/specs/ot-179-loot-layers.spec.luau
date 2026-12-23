--!strict
-- OT-179 loot layers: LootLayers.compose keeps every map's value per loot spot, puts the
-- layers of a general table in range, adds the map's own items, and never changes rolls.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx)
	local GAME = ctx.GAME
	local ItemDb = ctx.ItemDb
	local LootTables = ctx.LootTables
	local MapList = ctx.MapList
	local SHARED = ctx.SHARED
	local check = ctx.check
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
					-- the globals LootLayers uses, passed explicitly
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

	local general = { "common_room", "storage", "valuables", "weapons" }

	-- Every MapList map with a genre and a manifest, with its tables (defaults + overrides).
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

	local function emptyWeight(t: any): number
		local w = 0
		for _, row in t.entries do
			if row.item == nil then
				w += row.weight
			end
		end
		return w
	end

	local function totalWeight(t: any): number
		local w = 0
		for _, row in t.entries do
			w += row.weight
		end
		return w
	end

	local function near(a: number, b: number, rel: number): boolean
		return math.abs(a - b) <= rel * math.max(math.abs(b), 1)
	end

	test("OT-179 a map with no genre gets today's tables", function()
		for name, t in LootTables do
			check(LootLayers.compose("no_such_map", nil, name) == t, "not the base table: " .. name)
		end
		check(LootLayers.compose("no_such_map", nil, "no_such_table") == nil, "unknown table")
	end)

	test("OT-179 composed tables keep value per roll, rolls, empty and total weight", function()
		check(#maps >= 1, "no genre maps found")
		for _, m in maps do
			for name, base in m.tables do
				-- killer drop tables are not loot spots: compose is never called on them
				if string.sub(name, 1, 7) ~= "killer_" then
					local containers: { any } = { false }
					for typeId in ContainerTypes.Types do
						table.insert(containers, typeId)
					end
					for _, container in containers do
						local c = LootLayers.compose(m.id, nil, name, {
							tables = m.tables,
							container = if container then container else nil,
						})
						local where = `{m.id} {name} {container or "-"}`
						check(c ~= nil, "nil: " .. where)
						check((c.rolls or 1) == (base.rolls or 1), "rolls changed: " .. where)
						check(near(emptyWeight(c), emptyWeight(base), 1e-9), "empty weight changed: " .. where)
						check(near(totalWeight(c), totalWeight(base), 1e-6), "total weight changed: " .. where)
						local a, b = LootLayers.expectedValue(base), LootLayers.expectedValue(c)
						check(near(b, a, 0.03), string.format("EV %s: %.2f -> %.2f", where, a, b))
						for _, row in c.entries do
							check(row.item == nil or ItemDb.get(row.item) ~= nil, "unknown item: " .. where)
							check(row.weight > 0, "non-positive weight: " .. where)
						end
					end
				end
			end
		end
	end)

	test("OT-179 general tables get the genre and map layers in range", function()
		for _, m in maps do
			for _, name in general do
				local c = LootLayers.compose(m.id, nil, name, { tables = m.tables })
				local s = LootLayers.shares(c, m.id, nil)
				local where = `{m.id} {name}`
				check(s.foreign == 0, "another map's item: " .. where)
				check(
					s.genre >= LootLayers.GenreRange[1] - 1e-6 and s.genre <= LootLayers.GenreRange[2] + 1e-6,
					string.format("genre share %.3f: %s", s.genre, where)
				)
				check(
					s.map >= LootLayers.MapRange[1] - 1e-6 and s.map <= LootLayers.MapRange[2] + 1e-6,
					string.format("map share %.3f: %s", s.map, where)
				)
			end
		end
	end)

	test("OT-179 map items drop only on their map", function()
		local mapItems = 0
		for _, item in ItemDb.ById do
			if item.maps then
				mapItems += 1
				check(#item.maps >= 1, "empty maps: " .. item.id)
			end
		end
		check(mapItems >= 3, "too few map items")
		for _, m in maps do
			for name in m.tables do
				if string.sub(name, 1, 7) ~= "killer_" then
					local c = LootLayers.compose(m.id, nil, name, { tables = m.tables })
					for _, row in c.entries do
						local item = row.item and ItemDb.get(row.item)
						if item and item.maps then
							check(LootLayers.onMap(item, m.id, nil), `{row.item} on {m.id} {name}`)
						end
					end
				end
			end
		end
		local ledger = ItemDb.get("sealed_assay_ledger")
		check(LootLayers.onMap(ledger, "dust_creek", nil), "ledger on dust_creek")
		check(LootLayers.onMap(ledger, "dust_creek", "anything"), "ledger on a dust_creek region")
		check(not LootLayers.onMap(ledger, "forest_cabin", nil), "ledger off forest_cabin")
		check(LootLayers.onMap({ maps = { "a:r1" } }, "a", "r1"), "region match")
		check(not LootLayers.onMap({ maps = { "a:r1" } }, "a", "r2"), "other region")
	end)

	test("OT-179 container affinity tilts toward its items, value held", function()
		local m = maps[1]
		local plain = LootLayers.compose(m.id, nil, "storage", { tables = m.tables })
		local tilted = LootLayers.compose(m.id, nil, "storage", { tables = m.tables, container = "toolbox" })
		local function weightOf(t: any, id: string): number
			local w = 0
			for _, row in t.entries do
				if row.item == id then
					w += row.weight
				end
			end
			return w
		end
		local favoured = 0
		for id in ContainerTypes.Types.toolbox.affinity do
			if weightOf(plain, id) > 0 then
				favoured += 1
				check(weightOf(tilted, id) > weightOf(plain, id), "not favoured: " .. id)
			end
		end
		check(favoured >= 1, "toolbox affinity names no storage item")
		for typeId, def in ContainerTypes.Types do
			for id, factor in def.affinity or {} do
				check(ItemDb.get(id) ~= nil, `{typeId} affinity: unknown item {id}`)
				check(factor > 1 and factor <= 3, `{typeId} affinity factor {id}`)
			end
		end
	end)

	test("OT-179 the region tier: tier 1 is today's table; OT-195 scales the others by RF(T)", function()
		local m = maps[1]
		local plain = LootLayers.compose(m.id, nil, "storage", { tables = m.tables })
		local one = LootLayers.compose(m.id, nil, "storage", { tables = m.tables, tier = 1 })
		check(near(LootLayers.expectedValue(one), LootLayers.expectedValue(plain), 1e-9), "tier 1 changes value")
		check(#one.entries == #plain.entries, "tier 1 changes rows")
		for _, tier in { 2, 3, 4 } do
			local t = LootLayers.compose(m.id, nil, "storage", { tables = m.tables, tier = tier })
			local want = LootLayers.expectedValue(plain) * LootLayers.regionFactor(tier)
			check(near(LootLayers.expectedValue(t), want, 1e-6), `tier {tier}: not RF(T) times tier 1`)
		end
	end)

	test("OT-179 compose is memoized and does not touch the base tables", function()
		local m = maps[1]
		local before = LootLayers.expectedValue(m.tables.common_room)
		local a = LootLayers.compose(m.id, nil, "common_room", { tables = m.tables })
		local b = LootLayers.compose(m.id, nil, "common_room", { tables = m.tables })
		check(a == b, "not memoized")
		check(a ~= m.tables.common_room, "composed is the base table")
		check(LootLayers.expectedValue(m.tables.common_room) == before, "base table changed")
	end)
end
