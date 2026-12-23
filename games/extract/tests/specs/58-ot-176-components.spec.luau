-- Tests: OT-176 components
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local ItemDb = _ExtractTestCtx.ItemDb
	local LootModels = _ExtractTestCtx.LootModels
	local LootTables = _ExtractTestCtx.LootTables
	local SHARED = _ExtractTestCtx.SHARED
	local Shop = _ExtractTestCtx.Shop
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	-- OT-176: base components and genre essences (docs/loot_layers.md section 2) --------------------
	local function ot176Tests()
		local COMPONENTS = {
			"cloth",
			"scrap_metal",
			"electronics",
			"duct_tape",
			"plastic",
			"glass",
			"lumber",
			"wire",
			"rubber",
			"leather",
			"paper",
			"mech_parts",
			"chemicals",
			"precious_metal",
		}
		local ESSENCES = {
			essence_lantern_ash = "horror",
			essence_brass = "western",
			essence_cell = "postapoc",
			essence_putty = "cartoon",
			essence_rune_dust = "fantasy",
		}

		test("OT-176 components: category, stack 20, a model, a value in its band, never sold", function()
			local bandsOf = {
				common = { 5, 15 },
				uncommon = { 25, 45 },
				rare = { 120, 160 },
				epic = { 400, 500 },
				legendary = { 1200, 1500 },
			}
			local listed: { [string]: boolean } = {}
			for _, id in COMPONENTS do
				listed[id] = true
			end
			for id in ESSENCES do
				listed[id] = true
			end
			local count = 0
			for _, item in ItemDb.List do
				if item.category == "component" then
					count += 1
					check(listed[item.id], item.id .. " is a listed component or essence")
				end
			end
			eq(count, #COMPONENTS + 5, "14 components and 5 essences")
			for id in listed do
				local item = ItemDb.get(id)
				check(item ~= nil, id .. " exists")
				eq(item.category, "component", id .. " is a component")
				eq(item.stack, 20, id .. " stacks to 20")
				local band = bandsOf[item.rarity]
				check(item.value >= band[1] and item.value <= band[2], `{id}: {item.value} in the {item.rarity} band`)
				eq(item.exclusiveTo, nil, id .. " is not faction-exclusive")
				eq(item.use, nil, id .. " has no use")
				local spec = LootModels.specFor(item)
				check(spec ~= nil and #spec >= 1 and #spec <= LootModels.MaxParts, id .. " has a model of 1 to 6 parts")
				for _, part in spec or {} do
					check(part.material ~= "Neon", id .. ": no Neon")
				end
			end
			for _, id in COMPONENTS do
				local item = ItemDb.get(id)
				if table.find({ "cloth", "scrap_metal", "electronics", "duct_tape" }, id) == nil then
					eq(item.genres[1], "all", id .. " is found in every genre")
				end
			end
			for id, genre in ESSENCES do
				eq(ItemDb.get(id).genres[1], genre, id .. " belongs to its genre")
				eq(#ItemDb.get(id).genres, 1, id .. " belongs to one genre")
			end
			-- the four old materials keep their ids, values and weights
			for id, vw in { cloth = { 5, 1 }, scrap_metal = { 8, 2 }, electronics = { 30, 2 }, duct_tape = { 9, 0.5 } } do
				eq(ItemDb.get(id).value, vw[1], id .. " value unchanged")
				eq(ItemDb.get(id).weight, vw[2], id .. " weight unchanged")
			end
			-- components cannot be bought: not in the General Store, not in any faction shop
			for _, o in Shop do
				check(o.itemId == nil or not listed[o.itemId], `the store sells {tostring(o.itemId)}`)
			end
			for _, file in fs.readDir(SHARED .. "Factions") do
				if string.sub(file, -5) == ".luau" then
					local f = loadModule(SHARED .. "Factions/" .. file)
					for _, o in f.shop or {} do
						check(o.itemId == nil or not listed[o.itemId], `{f.id} sells {tostring(o.itemId)}`)
					end
				end
			end
		end)

		test("OT-176 components: every one is findable; essences only in killer tables", function()
			local where: { [string]: { string } } = {}
			for name, t in LootTables do
				for _, e in t.entries do
					if e.item then
						where[e.item] = where[e.item] or {}
						table.insert(where[e.item], name)
					end
				end
			end
			for _, id in COMPONENTS do
				check(where[id] ~= nil, id .. " is in a default loot table")
			end
			for id in ESSENCES do
				check(where[id] ~= nil, id .. " is listed in a killer table")
				for _, name in where[id] or {} do
					check(string.sub(name, 1, 7) == "killer_", `{id} only in killer tables (found in {name})`)
				end
			end
			-- new component rows are rare finds: at most 4 % of any table's weight each
			for name, t in LootTables do
				local total = 0
				for _, e in t.entries do
					total += e.weight
				end
				for _, e in t.entries do
					local item = e.item and ItemDb.get(e.item)
					if
						item
						and item.category == "component"
						and table.find({ "cloth", "scrap_metal", "electronics", "duct_tape" }, e.item) == nil
					then
						check(total == 0 or e.weight / total <= 0.04, `{name}: {e.item} weight {e.weight} of {total}`)
					end
				end
			end
		end)

		test("OT-176 content: no item is named for alcohol", function()
			local banned = {
				"whiskey",
				"whisky",
				"beer",
				"wine",
				"vodka",
				"rum",
				"gin",
				"ale",
				"brandy",
				"spirits",
				"liquor",
				"booze",
				"moonshine",
				"tequila",
				"champagne",
				"sake",
				"cider",
				"lager",
				"bourbon",
				"schnapps",
			}
			for _, item in ItemDb.List do
				local words = string.lower(item.name .. " " .. string.gsub(item.id, "_", " "))
				for word in string.gmatch(words, "[a-z']+") do
					check(table.find(banned, word) == nil, `{item.id}: "{word}" is an alcohol word (13+ content)`)
				end
			end
		end)
	end
	ot176Tests()
end
