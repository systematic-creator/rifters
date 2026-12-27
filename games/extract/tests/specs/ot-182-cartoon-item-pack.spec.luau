-- Tests: OT-182, the cartoon item and loot pack (Wacky World toys, party gear and toy-factory
-- parts, and two opt-in tables; docs/loot_layers.md sections 1 and 4, maps_genres.md section 1.1).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local LootTables = _ExtractTestCtx.LootTables
	local SHARED = _ExtractTestCtx.SHARED
	local Shop = _ExtractTestCtx.Shop
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local factions = _ExtractTestCtx.factions
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-182 cartoon item pack")

	-- The pack: rarity, value, weight, stack.
	local pack = {
		rubber_duck = { "common", 8, 0.3, 6 },
		party_popper = { "common", 6, 0.2, 10 },
		wind_up_key = { "uncommon", 30, 0.6, 4 },
		patchwork_plush = { "uncommon", 34, 0.6, 3 },
		coil_spring = { "uncommon", 40, 0.9, 3 },
		golden_kazoo = { "rare", 140, 0.3, 2 },
		ringmaster_figurine = { "rare", 155, 1.2, 1 },
		gumball_machine = { "epic", 460, 3, 1 },
	}
	-- docs/design.md "Value bands"
	local bands = {
		common = { 5, 15 },
		uncommon = { 25, 45 },
		rare = { 120, 160 },
		epic = { 400, 500 },
		legendary = { 1200, 1500 },
	}
	local tables = { "cartoon_room", "cartoon_cache" }
	-- 13+ and alcohol-free (docs/loot_layers.md section 4); whole words, lower case
	local banned = {
		"wine",
		"ale",
		"beer",
		"spirit",
		"spirits",
		"whiskey",
		"whisky",
		"vodka",
		"rum",
		"gin",
		"brandy",
		"liquor",
		"cider",
		"mead",
		"champagne",
		"flask",
		"keg",
		"kegs",
		"tankard",
		"tankards",
		"booze",
		"cocktail",
	}
	-- no real-looking weapons
	local weaponWords = { "gun", "pistol", "rifle", "knife", "blade", "sword", "bomb", "grenade", "bullet" }

	local function words(text: string): { [string]: boolean }
		local out = {}
		for w in string.gmatch(string.lower(text), "%a+") do
			out[w] = true
		end
		return out
	end

	test("ot-182: six to eight cartoon items, common to epic, inside the value bands", function()
		local count = 0
		local rarities = {}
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
				eq(table.concat(item.genres, ","), "cartoon", id .. " is tagged cartoon")
				eq(item.category, "cartoon", id .. " is a cartoon keepsake")
				eq(item.use, nil, id .. " has no use effect")
				eq(item.exclusiveTo, nil, id .. " is not faction-exclusive")
				check(type(item.description) == "string" and #item.description > 0, id .. " has a description")
				rarities[item.rarity] = true
				local text = words(item.name .. " " .. item.description)
				for _, w in banned do
					check(not text[w], `{id}: no alcohol word "{w}"`)
				end
				for _, w in weaponWords do
					check(not text[w], `{id}: no weapon word "{w}"`)
				end
			end
		end
		check(count >= 6 and count <= 8, "six to eight items")
		for _, r in { "common", "uncommon", "rare", "epic" } do
			check(rarities[r] == true, "the pack has a " .. r .. " item")
		end
	end)

	test("ot-182: every new item is findable in a cartoon table; both tables sum to 100", function()
		local seen = {}
		for _, name in tables do
			local t = LootTables[name]
			check(t ~= nil, name .. " exists")
			if t then
				eq(table.concat(t.genres, ","), "cartoon", name .. " is a cartoon table")
				local sum = 0
				for _, e in t.entries do
					sum += e.weight
					if e.item ~= nil then
						check(ItemDb.isItem(e.item), `{name}: {e.item} is a known item`)
						local item = ItemDb.get(e.item)
						check(item ~= nil and item.exclusiveTo == nil, `{name}: {e.item} is not faction-exclusive`)
						if e.weight > 0 then
							seen[e.item] = true
						end
					end
					if e.min ~= nil or e.max ~= nil then
						check(e.min ~= nil and e.max ~= nil and e.min <= e.max, `{name}: a valid count range`)
					end
				end
				eq(sum, 100, name .. " weights sum to 100")
			end
		end
		for id in pack do
			check(seen[id] == true, id .. " is findable (a weighted row in a cartoon table)")
		end
		local hasEmpty = false
		for _, e in LootTables.cartoon_room.entries do
			hasEmpty = hasEmpty or e.item == nil
		end
		check(hasEmpty, "the room table has an empty row")
		for _, e in LootTables.cartoon_cache.entries do
			local item = ItemDb.get(e.item)
			check(item ~= nil and item.rarity ~= "common", "the cache holds no commons: " .. tostring(e.item))
		end
	end)

	test("ot-182: opt-in only, never sold by a shop or a faction", function()
		local folder = GAME .. "/places/maps"
		for _, map in fs.readDir(folder) do
			local path = `{folder}/{map}/src/map/Manifest.luau`
			if fs.isDir(`{folder}/{map}`) and fs.isDir(`{folder}/{map}/src/map`) and fs.isFile(path) then
				local src = fs.readFile(path)
				for _, name in tables do
					if map ~= "cartoon" then
						check(string.find(src, name, 1, true) == nil, `{map} does not roll {name} yet`)
					end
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

	test("ot-182: every new item has a model and a salvage yield that never beats selling", function()
		local LootModels = loadModule(SHARED .. "LootModels.luau")
		local Salvage = loadModule(SHARED .. "Salvage.luau", {
			script = { Parent = { ItemDb = "ItemDb" } },
			require = function()
				return ItemDb
			end,
		})
		for id in pack do
			local entry = LootModels.Items[id]
			check(entry ~= nil, id .. " has a world-model entry")
			if entry then
				check(entry.kind ~= nil and LootModels.Templates[entry.kind] ~= nil, id .. " uses a known model kind")
			end
			local gives, per = Salvage.yield(id)
			check(gives ~= nil, id .. " has a salvage yield")
			local item = ItemDb.get(id)
			if gives and item then
				check(Salvage.value(gives) / per <= 0.6 * item.value, id .. ": salvage never beats selling")
			end
		end
		-- the rares and the epic give back the cartoon essence (Toon Putty), like the other packs
		for _, id in { "ringmaster_figurine", "gumball_machine" } do
			local gives = Salvage.yield(id)
			check(gives ~= nil and (gives.essence_putty or 0) >= 1, id .. " yields Toon Putty")
		end
	end)
end
