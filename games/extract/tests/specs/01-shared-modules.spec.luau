-- Tests: shared modules
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local Inventory = _ExtractTestCtx.Inventory
	local ItemDb = _ExtractTestCtx.ItemDb
	local LootTables = _ExtractTestCtx.LootTables
	local SHARED = _ExtractTestCtx.SHARED
	local Shop = _ExtractTestCtx.Shop
	local Stash = _ExtractTestCtx.Stash
	local Weighted = _ExtractTestCtx.Weighted
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local seeded = _ExtractTestCtx.seeded
	local test = _ExtractTestCtx.test

	print("shared modules")

	test("ItemDb items are well formed", function()
		local n = 0
		for _, item in ItemDb.List do
			n += 1
			check(ItemDb.get(item.id) == item, "get() for " .. item.id)
			check(ItemDb.Rarities[item.rarity], "rarity of " .. item.id)
			check(item.value > 0 and item.weight > 0 and item.stack >= 1, "numbers of " .. item.id)
		end
		check(n >= 10, "expected at least 10 items")
		check(not ItemDb.isItem("nope") and not ItemDb.isItem(5), "isItem rejects junk")
	end)

	test("loot tables only reference known items", function()
		for name, t in LootTables do
			check(#t.entries > 0, name .. " has entries")
			for _, e in t.entries do
				check(e.item == nil or ItemDb.isItem(e.item), `{name}: unknown item {e.item}`)
				check(e.weight >= 0, name .. ": weight")
			end
		end
	end)

	test("Weighted.roll is deterministic per seed and in range", function()
		local a = Weighted.roll(LootTables.storage, seeded(42))
		local b = Weighted.roll(LootTables.storage, seeded(42))
		eq(#a, #b, "same length")
		for i, r in a do
			eq(r.item, b[i].item, "same item")
			eq(r.count, b[i].count, "same count")
		end
		local r = seeded(7)
		for _ = 1, 500 do
			local e = Weighted.pick({ { item = "x", weight = 1 }, { item = "y", weight = 0 } }, r)
			eq(e and e.item, "x", "zero-weight entries never picked")
		end
		eq(Weighted.pick({ { weight = 0 } }, r), nil, "all-zero table picks nothing")
	end)

	test("shop offers point at real items", function()
		for _, o in Shop do
			check(o.price > 0, o.id .. " price")
			check(o.kind == "backpack" or ItemDb.isItem(o.itemId), o.id .. " item")
		end
	end)

	test("shop sells above the trader's price (no buy/sell loop)", function()
		for _, o in Shop do
			if o.kind == "item" then
				check(o.price > ItemDb.get(o.itemId).value, o.id .. ": shop price must exceed sell value")
			end
		end
	end)

	test("item ids are unique snake_case and values follow the rarity bands", function()
		-- Bands (design.md section 7). Weapons are exempt: they carry a utility premium.
		local bands = {
			common = { 5, 15 },
			uncommon = { 25, 45 },
			rare = { 120, 160 },
			epic = { 400, 500 },
			legendary = { 1200, 1500 },
		}
		local seen = {}
		for _, item in ItemDb.List do
			check(string.match(item.id, "^[a-z][a-z0-9_]*$") ~= nil, item.id .. ": snake_case id")
			check(not seen[item.id], item.id .. ": duplicate id")
			seen[item.id] = true
			check(#item.name > 0 and #item.name <= 32, item.id .. ": name length")
			if item.category ~= "weapon" then
				local b = bands[item.rarity]
				check(item.value >= b[1] and item.value <= b[2], `{item.id}: {item.value} outside {item.rarity} band`)
			end
		end
	end)

	test("every non-consumable item can be found somewhere (default tables or a map override)", function()
		-- Sources: default loot tables, map overrides, mob drops, EvolutionLoot, and
		-- killer / final-death tables when they exist. Faction-exclusive items are
		-- shop-only (docs/faction-shops.md): they must not appear in any of those
		-- sources, except ritual_dagger, which stays world loot.
		local reachable = {}
		local function mark(item: any)
			if type(item) == "string" then
				reachable[item] = true
			end
		end
		local function scanEntries(entries: any)
			if type(entries) ~= "table" then
				return
			end
			for _, e in entries do
				if type(e) == "string" then
					mark(e)
				elseif type(e) == "table" then
					mark(e.item)
				end
			end
		end
		local function scanTable(t: any)
			if type(t) ~= "table" then
				return
			end
			if t.entries then
				scanEntries(t.entries)
			end
			-- Killer / final-death tables may use role buckets instead of entries.
			for _, key in { "legendary", "epic", "lesser", "rare", "uncommon", "common" } do
				local bucket = t[key]
				if type(bucket) == "table" then
					if bucket.entries then
						scanEntries(bucket.entries)
					else
						scanEntries(bucket)
					end
				end
			end
		end
		local function scan(tables: any)
			if type(tables) ~= "table" then
				return
			end
			if tables.entries or tables.legendary or tables.epic or tables.lesser then
				scanTable(tables)
				return
			end
			for _, t in tables do
				scanTable(t)
			end
		end
		scan(LootTables)
		for _, mapId in fs.readDir(GAME .. "/places/maps") do
			local mapDir = GAME .. "/places/maps/" .. mapId
			local manifestPath = mapDir .. "/src/map/Manifest.luau"
			if fs.isDir(mapDir) and fs.isFile(manifestPath) then
				local manifest = loadModule(manifestPath)
				scan(manifest.lootTableOverrides or {})
				local killer = manifest.killerLootTable or manifest.killerLoot or manifest.finalLoot
				if type(killer) == "table" then
					scan(killer)
				end
			end
		end
		if fs.isDir(SHARED .. "Mobs/") then
			for _, file in fs.readDir(SHARED .. "Mobs/") do
				if string.sub(file, -5) == ".luau" then
					local mob = loadModule(SHARED .. "Mobs/" .. file)
					if mob.loot and mob.loot.table then
						scanTable(mob.loot.table)
					end
				end
			end
		end
		if fs.isFile(SHARED .. "EvolutionLoot.luau") then
			scan(loadModule(SHARED .. "EvolutionLoot.luau"))
		end
		local lootableExclusive = { ritual_dagger = true }
		for _, item in ItemDb.List do
			if item.exclusiveTo and not lootableExclusive[item.id] then
				check(not reachable[item.id], item.id .. " is faction-exclusive and must not appear in loot")
			else
				check(reachable[item.id], item.id .. " is in no loot table")
			end
		end
	end)

	test("inventory slots, weight and partial adds", function()
		local inv = Inventory.new({ slots = 2, maxWeight = 10 })
		local scrap = ItemDb.get("scrap_metal")
		local added = Inventory.add(inv, ItemDb, "scrap_metal", scrap.stack * 3)
		check(added <= scrap.stack * 2, "only two slots worth fit")
		check(Inventory.slotsUsed(inv, ItemDb) <= 2, "slots respected")
		check(Inventory.weight(inv, ItemDb) <= 10 + 1e-9, "weight respected")
		local ok = Inventory.canAdd(inv, ItemDb, "strange_idol", 1)
		check(not ok, "full backpack rejects a new stack")
		check(Inventory.remove(inv, "scrap_metal", added), "remove what was added")
		check(not Inventory.remove(inv, "scrap_metal", 1), "cannot remove missing items")
		eq(Inventory.slotsUsed(inv, ItemDb), 0, "empty again")
		eq(Inventory.add(inv, ItemDb, "not_an_item", 1), 0, "unknown items rejected")
	end)

	test("Inventory.fromCounts sanitizes untrusted data", function()
		local inv = Inventory.fromCounts(
			{ bandage = 2, hacked = 99, medkit = -3, battery = 1.5, [5] = 1, gemstone = math.huge },
			{ slots = 8, maxWeight = 20 },
			ItemDb
		)
		eq(inv.items.bandage, 2, "keeps valid counts")
		eq(inv.items.hacked, nil, "drops unknown ids")
		eq(inv.items.medkit, nil, "drops negative")
		check(inv.items.battery == nil or inv.items.battery == 1, "floors or drops fractions")
		check(Inventory.weight(inv, ItemDb) <= 20 + 1e-9, "fits capacity")
		check(Inventory.fromCounts("junk", { slots = 8, maxWeight = 20 }, ItemDb), "non-table input ok")
	end)

	test("Stash.sanitize repairs bad profiles", function()
		local p = Stash.sanitize({
			coins = -50,
			xp = "lots",
			backpackLevel = 99,
			stash = { bandage = 3, fake = 10 },
			loadout = { medkit = 1 },
		}, ItemDb, Config)
		check(p.coins >= 0, "coins clamped")
		eq(p.xp, 0, "xp defaulted")
		check(p.backpackLevel <= Config.Backpack.MaxLevel, "level clamped")
		eq(p.stash.fake, nil, "unknown stash item dropped")
		eq(p.stash.bandage, 3, "valid stash item kept")
		local fresh = Stash.sanitize(nil, ItemDb, Config)
		eq(fresh.coins, Config.StartingCoins, "nil gives a default profile")
	end)

	test("raid lifecycle: begin, cancel, extract, lose", function()
		local p = Stash.defaultProfile(Config)
		p.loadout = { battery = 1, bandage = 5 }
		check(not Stash.beginRaid(p, "forest_cabin", "r1", 1), "cannot bring more than the stash holds")
		eq(p.raid, nil, "no raid started")
		p.loadout = { battery = 1, bandage = 1 }
		check(Stash.beginRaid(p, "forest_cabin", "r1", 1), "raid starts")
		eq(p.stash.battery, 1, "loadout left the stash")
		Stash.cancelRaid(p, Config.StashItemCap)
		eq(p.stash.battery, 2, "cancel returns the loadout")
		eq(p.raid, nil, "cancel clears raid")
		check(Stash.beginRaid(p, "forest_cabin", "r2", 2), "raid starts again")
		local carried = { battery = 1, bandage = 1, gold_watch = 1 }
		local value = Inventory.value(carried, ItemDb)
		Stash.extract(p, carried, value, "forest_cabin", 3, Config.StashItemCap)
		eq(p.stash.gold_watch, 1, "loot reached the stash")
		eq(p.xp, value, "xp equals carried value")
		eq(p.lastRaid.result, "extracted", "result recorded")
		p.loadout = { bandage = 1 }
		check(Stash.beginRaid(p, "forest_cabin", "r3", 4), "third raid")
		local before = p.stash.bandage or 0
		Stash.lose(p, "forest_cabin", "died", 5)
		eq(p.stash.bandage or 0, before, "death does not refund the loadout")
		eq(p.stats.deaths, 1, "death counted")
	end)

	test("renamed items keep their owners' counts (ItemDb.Aliases)", function()
		check(ItemDb.canonical("cloth") == "cloth" and ItemDb.canonical("nope") == nil, "canonical basics")
		check(ItemDb.canonical(5) == nil, "canonical rejects non-strings")
		ItemDb.Aliases.old_rag = "cloth"
		ItemDb.Aliases.dead_alias = "not_an_item"
		local p = Stash.sanitize({ stash = { old_rag = 2, cloth = 3, dead_alias = 9, junk = 1 } }, ItemDb, Config)
		eq(p.stash.cloth, 5, "alias counts merge into the current id")
		check(p.stash.old_rag == nil and p.stash.dead_alias == nil and p.stash.junk == nil, "unknown ids dropped")
		ItemDb.Aliases.old_rag = nil
		ItemDb.Aliases.dead_alias = nil
	end)

	test("backpack capacity grows with level", function()
		local a = Stash.capacity(1, Config)
		local b = Stash.capacity(Config.Backpack.MaxLevel, Config)
		check(b.slots > a.slots and b.maxWeight > a.maxWeight, "upgrades help")
		eq(Stash.level(0), 1, "level 1 at 0 xp")
	end)

	-- Sounds, weapons and combat ----------------------------------------------------------
end
