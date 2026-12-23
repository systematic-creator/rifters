--!strict
-- OT-174 fantasy item and opt-in loot pack validation tests.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx)
	local ItemDb = ctx.ItemDb
	local LootTables = ctx.LootTables
	local SHARED = ctx.SHARED
	local check = ctx.check
	local loadModule = ctx.loadModule
	local test = ctx.test

	local ContainerTypes = loadModule(SHARED .. "ContainerTypes.luau")
	local validRarities = {
		common = true,
		uncommon = true,
		rare = true,
		epic = true,
		legendary = true,
	}
	local fantasyItems = {
		"ritual_tallow_candle",
		"silver_herald_token",
		"moonleaf_resin",
		"ward_scroll",
		"wayfarer_runestone",
		"oathsworn_crest_shield",
		"astral_grimoire",
		"gilded_relinquary_chalice",
		"sunforged_astrolabe",
		"sovereign_crown_relic",
	}
	local fantasyTables = { "fantasy_room", "fantasy_cache", "fantasy_reliquary" }

	local function hasGenre(genres: { string }, target: string): boolean
		for _, genre in genres do
			if genre == target or genre == "all" then
				return true
			end
		end
		return false
	end

	test("OT-174 fantasy items have valid economy fields and tags", function()
		for _, id in fantasyItems do
			local item = ItemDb.get(id)
			check(item ~= nil, "missing fantasy item: " .. id)
			check(item and validRarities[item.rarity] == true, "invalid rarity: " .. id)
			check(item and item.value > 0 and item.value < 100000, "invalid value: " .. id)
			check(item and item.weight > 0 and item.stack >= 1, "invalid size/stack: " .. id)
			check(item and hasGenre(item.genres, "fantasy"), "missing fantasy tag: " .. id)
		end
		local oathBlade = ItemDb.get("oath_blade")
		check(oathBlade ~= nil and hasGenre(oathBlade.genres, "fantasy"), "existing oath_blade must remain fantasy")
	end)

	test("OT-174 fantasy tables are opt-in and reference known items", function()
		for _, tableName in fantasyTables do
			local loot = LootTables[tableName]
			check(loot ~= nil and hasGenre(loot.genres, "fantasy"), "missing fantasy loot table: " .. tableName)
			for _, entry in loot.entries do
				check(entry.weight >= 0, "negative weight in " .. tableName)
				if entry.item ~= nil then
					check(ItemDb.isItem(entry.item), "unknown item in " .. tableName .. ": " .. entry.item)
				end
				if entry.min ~= nil and entry.max ~= nil then
					check(entry.min <= entry.max, "invalid quantity range in " .. tableName)
				end
			end
		end
		local reliquary = ContainerTypes.get("reliquary_chest")
		check(reliquary ~= nil and hasGenre(reliquary.genres, "fantasy"), "missing fantasy reliquary container")
		check(reliquary and #reliquary.parts <= ContainerTypes.MaxParts, "reliquary exceeds part cap")
	end)

	test("OT-174 existing economy item values remain positive", function()
		for _, item in ItemDb.List do
			check(item.value > 0 and item.value < 100000, "invalid value: " .. item.id)
		end
	end)
end
