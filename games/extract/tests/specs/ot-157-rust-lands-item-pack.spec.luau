-- Tests: OT-157, the Rust Lands item pack (five post-apocalyptic collectibles and two opt-in
-- tables; docs/design.md section 7, maps_genres.md section 1.1).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local LootTables = _ExtractTestCtx.LootTables
	local MAPS_DIR = GAME .. "/places/maps"
	local SHARED = _ExtractTestCtx.SHARED
	local Shop = _ExtractTestCtx.Shop
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local factions = _ExtractTestCtx.factions
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-157 Rust Lands item pack")

	-- The listing's numbers: rarity, value, weight, stack.
	local pack = {
		fuel_can = { "common", 10, 2, 5 },
		spare_tyre = { "common", 14, 3, 3 },
		tin_can = { "common", 6, 0.4, 10 },
		shortwave_radio = { "uncommon", 36, 1.5, 2 },
		scrap_toolkit = { "rare", 130, 2, 2 },
	}
	local bands = { common = { 5, 15 }, uncommon = { 25, 45 }, rare = { 120, 160 } }
	local tables = { "postapoc_room", "postapoc_cache" }

	test("ot-157: five post-apocalyptic collectibles inside the value bands", function()
		local count = 0
		for id, want in pack do
			count += 1
			local item = ItemDb.get(id)
			check(item ~= nil, id .. " exists")
			if item then
				eq(item.rarity, want[1], id .. " rarity")
				eq(item.value, want[2], id .. " value")
				eq(item.weight, want[3], id .. " weight")
				eq(item.stack, want[4], id .. " stack")
				local band = bands[item.rarity]
				check(band ~= nil and item.value >= band[1] and item.value <= band[2], id .. " inside its value band")
				eq(table.concat(item.genres, ","), "postapoc", id .. " is tagged postapoc")
				eq(item.use, nil, id .. " has no use effect")
				eq(item.amount, nil, id .. " has no use amount")
				eq(item.exclusiveTo, nil, id .. " is not faction-exclusive")
				check(type(item.description) == "string" and #item.description > 0, id .. " has a description")
			end
		end
		eq(count, 5, "five items")
	end)

	test("ot-157: both tables sum to 100, use known ids and include every new item", function()
		local seen = {}
		for _, name in tables do
			local t = LootTables[name]
			check(t ~= nil, name .. " exists")
			local sum = 0
			for _, e in (t and t.entries or {}) do
				sum += e.weight
				if e.item ~= nil then
					check(ItemDb.isItem(e.item), `{name}: {e.item} is a known item`)
					local item = ItemDb.get(e.item)
					check(item ~= nil and item.exclusiveTo == nil, `{name}: {e.item} is not faction-exclusive`)
					seen[e.item] = true
				end
				if e.min ~= nil or e.max ~= nil then
					check(e.min ~= nil and e.max ~= nil and e.min <= e.max, `{name}: a valid count range`)
				end
			end
			eq(sum, 100, name .. " weights sum to 100")
		end
		for id in pack do
			check(seen[id] == true, id .. " is in a Rust Lands table")
		end
		local hasEmpty = false
		for _, e in LootTables.postapoc_room.entries do
			hasEmpty = hasEmpty or e.item == nil
		end
		check(hasEmpty, "the room table has an empty row")
		local rareish = 0
		for _, e in LootTables.postapoc_cache.entries do
			local item = ItemDb.get(e.item)
			if item and item.rarity ~= "common" then
				rareish += e.weight
			end
		end
		check(rareish == 100, "the cache table holds no commons")
	end)

	test("ot-157: opt-in only, never sold by a shop or a faction", function()
		local folder = MAPS_DIR
		for _, map in fs.readDir(folder) do
			local path = `{folder}/{map}/src/map/Manifest.luau`
			if fs.isDir(`{folder}/{map}`) and fs.isFile(path) then
				local src = fs.readFile(path)
				for _, name in tables do
					check(string.find(src, name, 1, true) == nil, `{map} does not roll {name} yet`)
				end
			end
		end
		for _, offer in Shop do
			check(pack[offer.itemId or ""] == nil, "not in the General Store: " .. tostring(offer.itemId))
		end
		for _, f in factions do
			for _, id in f.sellItems or {} do
				check(pack[id] == nil, `{f.id} does not buy {id}`)
			end
			for _, offer in f.shop or {} do
				check(pack[offer.itemId or ""] == nil, `{f.id} does not sell {offer.itemId}`)
			end
		end
	end)

	test("ot-157: icons, design rows and no asset ids", function()
		local Icons = loadModule(SHARED .. "ItemIcons.luau")
		local design = fs.readFile(GAME .. "/docs/design.md")
		for id, want in pack do
			eq(Icons.files[id], id .. ".png", id .. " icon file entry")
			check(Icons.imageFor(id) ~= nil, id .. " has an approved uploaded asset id")
			check(fs.isFile(`{GAME}/art/item-icons/{id}.png`), id .. ".png exists")
			local item = ItemDb.get(id)
			local row = `| {item and item.name} | \`{id}\` | {want[1]} | {want[2]} |`
			check(string.find(design, row, 1, true) ~= nil, id .. " has a design.md row")
		end
		local LootModels = loadModule(SHARED .. "LootModels.luau")
		local Salvage = loadModule(SHARED .. "Salvage.luau", {
			script = { Parent = { ItemDb = "ItemDb" } },
			require = function()
				return ItemDb
			end,
		})
		for id in pack do
			check(LootModels.Items[id] ~= nil, id .. " has a world-model colour entry")
			local gives, per = Salvage.yield(id)
			check(gives ~= nil, id .. " has a salvage yield")
			local item = ItemDb.get(id)
			if gives and item then
				check(Salvage.value(gives) / per <= 0.6 * item.value, id .. ": salvage never beats selling")
			end
		end
		local readme = fs.readFile(GAME .. "/art/item-icons/README.md")
		check(string.find(readme, "All 75 item icons", 1, true) ~= nil, "the README count")
	end)
end
