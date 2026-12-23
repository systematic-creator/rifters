-- Tests: OT-076 exclusive catalog
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local Cosmetics = _ExtractTestCtx.Cosmetics
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local MapList = _ExtractTestCtx.MapList
	local SHARED = _ExtractTestCtx.SHARED
	local Weapons = _ExtractTestCtx.Weapons
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local stashDeps = _ExtractTestCtx.stashDeps
	local test = _ExtractTestCtx.test

	-- OT-076: faction-exclusive catalog data and stamina consumable -----------------------------
	test("OT-076 faction shops: exclusive catalog, weapon stats and beam cosmetics", function()
		local expectedItems = {
			vigil_tonic = { faction = "horror", use = "heal", amount = 100, weight = 1, stack = 2 },
			moonwell_draught = { faction = "fantasy", use = "heal", amount = 60, weight = 0.4, stack = 3 },
			nano_patch = { faction = "scifi", use = "heal", amount = 50, weight = 0.3, stack = 4 },
			zip_soda = { faction = "cartoon", use = "stamina", amount = nil, weight = 0.5, stack = 3 },
			road_rations = { faction = "postapoc", use = "heal", amount = 35, weight = 0.5, stack = 5 },
			trail_canteen = { faction = "western", use = "heal", amount = 40, weight = 1, stack = 4 },
			pocket_cell = { faction = "cyberpunk", use = "battery", amount = 90, weight = 0.3, stack = 6 },
		}
		local expectedWeapons = {
			sexton_spade = {
				faction = "horror",
				rarity = "rare",
				value = 130,
				weight = 4,
				damage = 36,
				stun = 70,
				swingTime = 1.1,
				range = 6.5,
				durability = 10,
			},
			oath_blade = {
				faction = "fantasy",
				rarity = "uncommon",
				value = 110,
				weight = 2,
				damage = 32,
				stun = 34,
				swingTime = 0.8,
				range = 6.5,
				durability = 12,
			},
			arc_cutter = {
				faction = "scifi",
				rarity = "uncommon",
				value = 115,
				weight = 3,
				damage = 30,
				stun = 50,
				swingTime = 0.9,
				range = 5.5,
				durability = 9,
			},
			squeak_mallet = {
				faction = "cartoon",
				rarity = "uncommon",
				value = 100,
				weight = 3,
				damage = 28,
				stun = 80,
				swingTime = 1.2,
				range = 6,
				durability = 8,
			},
			road_hook = {
				faction = "postapoc",
				rarity = "uncommon",
				value = 105,
				weight = 4,
				damage = 34,
				stun = 40,
				swingTime = 1,
				range = 7,
				durability = 10,
			},
			prospectors_pick = {
				faction = "western",
				rarity = "uncommon",
				value = 120,
				weight = 4,
				damage = 40,
				stun = 45,
				swingTime = 1.15,
				range = 6,
				durability = 9,
			},
			neon_baton = {
				faction = "cyberpunk",
				rarity = "uncommon",
				value = 115,
				weight = 2,
				damage = 26,
				stun = 95,
				swingTime = 0.7,
				range = 6,
				durability = 10,
			},
		}
		local factionIds = {
			horror = true,
			fantasy = true,
			scifi = true,
			cartoon = true,
			postapoc = true,
			western = true,
			cyberpunk = true,
		}
		local count = 0
		for id, want in expectedItems do
			local item = ItemDb.get(id)
			check(item ~= nil, id .. " exists")
			eq(item.exclusiveTo, want.faction, id .. " faction")
			check(factionIds[item.exclusiveTo], id .. " uses a real faction id")
			eq(item.rarity, "common", id .. " rarity")
			eq(item.value, 5, id .. " CP-value cap")
			eq(item.category, want.faction, id .. " genre category")
			eq(item.use, want.use, id .. " use kind")
			eq(item.amount, want.amount, id .. " amount")
			eq(item.weight, want.weight, id .. " weight")
			eq(item.stack, want.stack, id .. " stack")
			count += 1
		end
		for id, want in expectedWeapons do
			local item = ItemDb.get(id)
			local weapon = Weapons[id]
			check(item ~= nil and weapon ~= nil, id .. " catalog and weapon data")
			eq(item.exclusiveTo, want.faction, id .. " faction")
			check(factionIds[item.exclusiveTo], id .. " uses a real faction id")
			eq(item.rarity, want.rarity, id .. " rarity")
			eq(item.value, want.value, id .. " value")
			eq(item.weight, want.weight, id .. " weight")
			for _, key in { "damage", "stun", "swingTime", "range", "durability" } do
				eq(weapon[key], want[key], id .. " D16 " .. key)
			end
			local stats = stashDeps.WeaponAffix.stats(
				{ id = id, rarity = item.rarity, level = 50, prefixes = {} },
				Weapons,
				Config.WeaponAffix
			)
			check(stats.damage <= Config.WeaponAffix.MaxWeaponDamage, id .. " D33 damage cap")
			check(
				stats.maxDurability * stats.damage < Config.WeaponAffix.MaxInstanceTotalDamage + 1,
				id .. " D33 total cap"
			)
		end
		eq(count, 7, "seven consumables")
		local seenCosmetics = {}
		local colors = {
			beam_amber = { 255, 190, 95 },
			beam_moonsilver = { 200, 220, 255 },
			beam_ion = { 110, 230, 255 },
			beam_bubblegum = { 255, 140, 200 },
			beam_ember = { 255, 140, 60 },
			beam_minelamp = { 255, 215, 120 },
			beam_magenta = { 255, 70, 220 },
		}
		for _, cosmetic in Cosmetics.List do
			check(not seenCosmetics[cosmetic.id], "unique cosmetic id")
			seenCosmetics[cosmetic.id] = true
			eq(cosmetic.kind, "beam", cosmetic.id .. " kind")
			check(factionIds[cosmetic.faction], cosmetic.id .. " uses a real faction id")
			for i = 1, 3 do
				eq(cosmetic.color[i], colors[cosmetic.id][i], cosmetic.id .. " color")
			end
		end
		eq(#Cosmetics.List, 7, "seven beam cosmetics")
		eq(table.concat(Cosmetics.defaultBeam, ","), "255,244,205", "default beam")
		local movement = fs.readFile(GAME .. "/shared/src/server/Movement.luau")
		local raid = fs.readFile(GAME .. "/shared/src/server/RaidManager.luau")
		check(string.find(movement, "function Movement.refillStamina", 1, true) ~= nil, "stamina refill API")
		check(string.find(movement, "s.exhausted = false", 1, true) ~= nil, "refill clears exhausted")
		check(string.find(raid, 'item.use == "stamina"', 1, true) ~= nil, "UseItem handles stamina")
		check(string.find(raid, "Movement.refillStamina(player)", 1, true) ~= nil, "UseItem calls refill")
	end)

	test("PlaceIds routing: listed Dev universe preserves all current destinations", function()
		local ids = loadModule(SHARED .. "PlaceIds.luau", { game = { GameId = 10781154263 } })
		eq(ids.hub, 86461897014183, "Dev hub")
		eq(ids.maps.slasher_town, 101203462784230, "Dev Slasher Town")
		eq(ids.maps.forest_cabin, 108261530688573, "Dev Forest Cabin")
		eq(ids.maps.dust_creek, 119437572634299, "Dev Dust Creek")
	end)

	test("PlaceIds routing: unconfigured Prod and unknown experiences cannot deploy to Dev", function()
		for _, universeId in { 0, 1 } do
			local ids = loadModule(SHARED .. "PlaceIds.luau", { game = { GameId = universeId } })
			eq(ids.hub, 0, "unavailable hub")
			for _, mapInfo in MapList do
				eq(ids.maps[mapInfo.id], 0, mapInfo.id .. " is unavailable")
			end
		end
	end)
end
