-- Tests: weapon gear (profile v5)
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local Faction = _ExtractTestCtx.Faction
	local GAME = _ExtractTestCtx.GAME
	local Inventory = _ExtractTestCtx.Inventory
	local ItemDb = _ExtractTestCtx.ItemDb
	local MapList = _ExtractTestCtx.MapList
	local Stash = _ExtractTestCtx.Stash
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local horror = _ExtractTestCtx.horror
	local legacyCoinFaction = _ExtractTestCtx.legacyCoinFaction
	local stashDeps = _ExtractTestCtx.stashDeps
	local test = _ExtractTestCtx.test

	print("weapon gear (profile v5)")

	local function gearOf(list: { any }, id: string): { any }
		local out = {}
		for _, g in list do
			if g.id == id then
				table.insert(out, g)
			end
		end
		return out
	end

	test("v5 migration: weapon counts become plain level-1 instances, other counts stay", function()
		local v4 = {
			version = 4,
			coins = 900,
			stash = { crowbar = 2, battery = 3, machete = 1 },
			loadout = { crowbar = 1, battery = 1 },
			raid = { id = "r", mapId = "slasher_town", items = { fire_axe = 1, bandage = 2 }, startedAt = 1 },
			hub = { evolution = { state = "active", chapters = { hold_the_line = 3 } } },
		}
		local p = Stash.sanitize(v4, ItemDb, Config)
		eq(p.version, 10, "v10")
		eq(p.stash.crowbar, nil, "no crowbar count left")
		eq(p.stash.machete, nil, "no machete count left")
		eq(p.stash.battery, 3, "batteries stay counts")
		eq(p.loadout.crowbar, nil, "no loadout weapon count")
		eq(p.loadout.battery, 1, "loadout counts stay")
		local crowbars = gearOf(p.gear, "crowbar")
		eq(#crowbars, 2, "two crowbars")
		eq(#gearOf(p.gear, "machete"), 1, "one machete")
		local uids = {}
		for _, g in p.gear do
			eq(g.rarity, ItemDb.get(g.id).rarity, `{g.id} catalog rarity`)
			eq(g.level, 1, `{g.id} level 1`)
			eq(#g.prefixes, 0, `{g.id} no prefixes`)
			eq(g.seed, 0, `{g.id} seed 0`)
			eq(g.durability, stashDeps.Weapons[g.id].durability, `{g.id} full catalog durability`)
			check(Stash.isUid(g.uid) and not uids[g.uid], `{g.id} has a fresh unique uid ({g.uid})`)
			uids[g.uid] = true
		end
		-- stable order: ids sorted, then 1..n
		eq(p.gear[1].id, "crowbar", "sorted ids: crowbar first")
		eq(p.gear[3].id, "machete", "then machete")
		eq(#p.loadoutGear, 1, "the loadout's crowbar is packed")
		eq(Stash.findGear(p.gear, p.loadoutGear[1]).id, "crowbar", "packed a crowbar")
		-- the raid's weapon got an instance; the count stays as the mirror for the raid backpack
		eq(#p.raid.gear, 1, "raid gear")
		eq(p.raid.gear[1].id, "fire_axe", "the fire axe")
		eq(p.raid.items.fire_axe, 1, "mirror count kept")
		check(not uids[p.raid.gear[1].uid], "raid uid unique too")
		-- v4 fields kept
		eq(p.hub.evolution.state, "active", "hub.evolution kept")
		eq(p.hub.evolution.chapters.hold_the_line, 3, "chapter kept")
		-- idempotent: a second load changes nothing
		local again = Stash.sanitize(p, ItemDb, Config)
		eq(#again.gear, #p.gear, "same gear count")
		for i, g in p.gear do
			eq(again.gear[i].uid, g.uid, "same uid " .. i)
		end
		eq(again.raid.gear[1].uid, p.raid.gear[1].uid, "same raid uid")
		eq(again.loadoutGear[1], p.loadoutGear[1], "same packed uid")
		eq(again.gearSerial, p.gearSerial, "no new uids issued")
		-- a later leftover weapon count is converted one for one
		again.stash.nail_bat = 1
		local third = Stash.sanitize(again, ItemDb, Config)
		eq(#gearOf(third.gear, "nail_bat"), 1, "leftover count converted")
		eq(third.stash.nail_bat, nil, "and removed")
		eq(#third.gear, #p.gear + 1, "nothing else added")
		-- a new uid never reuses an old one
		local u = Stash.newUid(third)
		for _, g in third.gear do
			check(g.uid ~= u, "fresh uid is new")
		end
	end)

	test("v5 sanitize clamps tampered gear and never upgrades it", function()
		local p = Stash.sanitize({
			version = 5,
			gear = {
				{
					uid = "g_0001",
					id = "crowbar",
					rarity = "legendary",
					level = 99,
					prefixes = { "keen", "keen", "made_up", "heavy" },
					seed = 5,
					durability = 999,
				},
				{ uid = "g_0001", id = "crowbar", rarity = "common", level = 1, prefixes = {}, durability = 3 }, -- duplicate
				{ uid = "BAD UID", id = "crowbar", rarity = "common", level = 1, prefixes = {}, durability = 3 },
				{ uid = "g_0009", id = "gold_bar", rarity = "epic", level = 1, prefixes = {}, durability = 3 }, -- not a weapon
				{ uid = "g_000a", id = "machete", rarity = "uncommon", level = 4, prefixes = {}, durability = 0 }, -- broken
				{ id = "machete", rarity = "uncommon", level = 3, prefixes = {}, durability = 5 }, -- no uid
			},
			loadoutGear = { "g_0001", "g_0001", "g_zzzz", 7 },
		}, ItemDb, Config)
		-- OT-443 (D46): the broken machete is kept at durability 0 for repair
		eq(#p.gear, 3, "the crowbar, the broken machete and the uid-less machete survive")
		local c = p.gear[1]
		eq(c.uid, "g_0001", "uid kept")
		check(c.rarity ~= "legendary", "a spoofed legendary Crowbar is clamped back")
		check(
			stashDeps.WeaponAffix.RarityOrder[c.rarity] <= stashDeps.WeaponAffix.RarityOrder.common + 2,
			"at most two steps over catalog"
		)
		eq(c.level, 50, "level clamped to 50")
		check(#c.prefixes <= 2, "at most two prefixes")
		local groups = {}
		for _, id in c.prefixes do
			local def = stashDeps.WeaponAffix.PrefixById[id]
			check(def ~= nil, "known prefix " .. id)
			check(not groups[def.group], "unique groups")
			groups[def.group] = true
		end
		local maxDur = stashDeps.WeaponAffix.stats(c, stashDeps.Weapons, Config.WeaponAffix).maxDurability
		eq(c.durability, maxDur, "durability clamped to the maximum")
		local brokenMachete, uidless = nil, nil
		for _, g in p.gear do
			if g.uid == "g_000a" then
				brokenMachete = g
			elseif g.uid ~= "g_0001" then
				uidless = g
			end
		end
		check(brokenMachete ~= nil, "the broken machete g_000a is kept")
		eq(brokenMachete and brokenMachete.durability, 0, "the broken machete stays at durability 0")
		eq(brokenMachete and brokenMachete.level, 4, "the broken machete keeps its level")
		check(uidless ~= nil, "the uid-less machete survives")
		check(Stash.isUid(uidless.uid) and uidless.uid ~= "g_0001", "a missing uid gets a fresh one")
		eq(uidless.level, 3, "level kept")
		eq(#p.loadoutGear, 1, "packed uids: owned and unique only")
		-- re-sanitizing never raises anything
		local again = Stash.sanitize(p, ItemDb, Config)
		eq(again.gear[1].rarity, c.rarity, "rarity stable")
		eq(again.gear[1].durability, c.durability, "durability stable")
		eq(#again.gear[1].prefixes, #c.prefixes, "prefixes stable")
	end)

	test("v5 raids: deploy, extract, checkpoint and recover move gear without duplicates", function()
		local function deployed(): any
			local p = Stash.sanitize(
				{ stash = { crowbar = 1, bandage = 3 }, loadout = { crowbar = 1, bandage = 2 } },
				ItemDb,
				Config
			)
			check(Stash.beginRaid(p, "slasher_town", "r1", 100), "deploy")
			return p
		end
		local p = deployed()
		local uid = p.raid.gear[1].uid
		eq(#p.gear, 0, "the packed crowbar left the stash")
		eq(p.raid.items.crowbar, 1, "the raid backpack still counts it (mirror)")
		eq(p.raid.items.bandage, 2, "bandages in the raid")
		eq(p.stash.bandage, 1, "one bandage left")
		-- extract with the crowbar: the same instance comes back, once
		Stash.extract(p, { crowbar = 1, gold_bar = 1 }, 500, "slasher_town", 200, Config.StashItemCap)
		eq(#p.gear, 1, "one crowbar")
		eq(p.gear[1].uid, uid, "the same instance")
		eq(p.stash.crowbar, nil, "not as a count")
		eq(p.stash.gold_bar, 1, "loot as a count")
		eq(p.loadoutGear[1], uid, "still packed for the next raid")
		eq(Stash.recover(p, 201, Config.StashItemCap), 0, "nothing to recover after extracting")
		eq(#p.gear, 1, "no duplicate")

		-- checkpoint, then a crash: recover returns the checkpointed gear once
		p = deployed()
		uid = p.raid.gear[1].uid
		Stash.checkpoint(p, { crowbar = 1, machete = 1, bandage = 1 }, 130) -- picked up a machete (count)
		eq(#p.raid.gear, 2, "the picked-up machete got an instance at the checkpoint")
		local macheteUid = gearOf(p.raid.gear, "machete")[1].uid
		Stash.checkpoint(p, { crowbar = 1, machete = 1, bandage = 1 }, 140)
		eq(gearOf(p.raid.gear, "machete")[1].uid, macheteUid, "a later checkpoint keeps the same uid")
		eq(Stash.recover(p, 150, Config.StashItemCap, "server_closed"), 3, "two weapons and a bandage")
		eq(#p.gear, 2, "both weapons back")
		check(Stash.findGear(p.gear, uid) ~= nil and Stash.findGear(p.gear, macheteUid) ~= nil, "with their uids")
		eq(p.stash.bandage, 2, "bandage back")
		eq(Stash.recover(p, 151, Config.StashItemCap), 0, "idempotent")
		eq(#p.gear, 2, "no double credit")
		-- the saved record round-trips with the same gear
		local loaded = Stash.sanitize(p, ItemDb, Config)
		eq(#loaded.gear, 2, "same after a reload")

		-- broken or dropped in the raid: lost; death: lost
		p = deployed()
		Stash.extract(p, { gold_bar = 1 }, 500, "slasher_town", 200, Config.StashItemCap)
		eq(#p.gear, 0, "a weapon not carried out is gone")
		eq(#p.loadoutGear, 0, "and unpacked")
		p = deployed()
		Stash.lose(p, "slasher_town", "died", 150)
		eq(#p.gear, 0, "death loses the gear")
		eq(Stash.recover(p, 151, Config.StashItemCap), 0, "and leaves nothing to recover")

		-- a failed teleport returns everything
		p = deployed()
		uid = p.raid.gear[1].uid
		Stash.cancelRaid(p, Config.StashItemCap)
		eq(#p.gear, 1, "gear back")
		eq(p.gear[1].uid, uid, "same uid")
		eq(p.stash.bandage, 3, "counts back")
		eq(p.stash.crowbar, nil, "no stray weapon count")
		eq(p.stats.raids, 0, "the raid did not count")

		-- explicit gear (once the raid backpack tracks instances) wins over the counts
		p = deployed()
		local carried = Stash.cloneGearList(p.raid.gear)
		carried[1].durability = 2
		Stash.extract(p, {}, 0, "slasher_town", 200, Config.StashItemCap, carried)
		eq(#p.gear, 1, "explicit gear returned")
		eq(p.gear[1].durability, 2, "with its wear (durability persists)")

		-- a packed uid that is no longer owned blocks the deploy (the hub reclamps first)
		local q = Stash.sanitize({ stash = { crowbar = 1 }, loadout = { crowbar = 1 } }, ItemDb, Config)
		Stash.takeGear(q, q.gear[1].uid)
		eq(#q.loadoutGear, 0, "taking gear unpacks it")
		q.loadoutGear = { "g_zzzz" }
		check(not Stash.beginRaid(q, "slasher_town", "r", 1), "missing packed uid: no deploy")
		eq(q.raid, nil, "profile untouched")
	end)

	test("v5 prices: instance value for sales, shop level and shopPrice for weapon buys", function()
		local p = Stash.sanitize({ coins = 5000 }, ItemDb, Config)
		local axe = {
			uid = "g_0100",
			id = "fire_axe",
			rarity = "rare",
			level = 15,
			prefixes = {},
			seed = 1,
			durability = 5,
		}
		table.insert(p.gear, axe)
		eq(Stash.gearValue(axe, ItemDb, Config), 233, "a rare L15 Fire Axe is worth 233")
		check(Stash.gearValue(axe, ItemDb, Config) ~= ItemDb.get("fire_axe").value, "not the catalog 140")
		-- a vendor that buys fire axes pays the instance value, by uid
		local vendor = {
			id = "test_vendor",
			status = "open",
			cpPerCoin = 0.2,
			sellItems = { "fire_axe" },
			shop = {},
			tiers = { { name = "One", cp = 0 } },
		}
		local coins, cp = Faction.sell(p, vendor, "g_0100", 1, ItemDb, Stash)
		eq(coins, 233, "faction sale pays instanceValue")
		eq(cp, math.floor(233 * 0.2), "CP from the instance value")
		eq(p.coins, 5233, "coins added")
		eq(#p.gear, 0, "the axe is gone")
		eq(Faction.sell(p, vendor, "g_0100", 1, ItemDb, Stash), 0, "a uid no longer owned sells nothing")
		-- by catalog id: the cheapest unpacked instance goes first
		table.insert(
			p.gear,
			{ uid = "g_0201", id = "fire_axe", rarity = "epic", level = 25, prefixes = {}, seed = 0, durability = 5 }
		)
		table.insert(
			p.gear,
			{ uid = "g_0202", id = "fire_axe", rarity = "rare", level = 1, prefixes = {}, seed = 0, durability = 5 }
		)
		local cheapest = Stash.cheapestGear(p, "fire_axe", 1, ItemDb, Config)
		eq(cheapest[1].uid, "g_0202", "lowest value first")
		p.loadoutGear = { "g_0202" }
		eq(Stash.cheapestGear(p, "fire_axe", 1, ItemDb, Config)[1].uid, "g_0201", "unpacked before packed")
		eq(Faction.sell(p, horror, "g_0201", 1, ItemDb, Stash), 0, "a vendor that does not buy fire axes pays nothing")
		eq(#p.gear, 2, "nothing taken")

		local coinFaction = legacyCoinFaction()
		-- a tier-3 shop Fire Axe is level 12 at shopPrice
		local buyer = Stash.sanitize({ coins = 2000 }, ItemDb, Config)
		Faction.standing(buyer, "horror").cpTotal = 400
		Faction.standing(buyer, "horror").cp = 100
		local offer
		for _, o in coinFaction.shop do
			if o.id == "horror_fire_axe" then
				offer = o
			end
		end
		eq(offer.tier, 3, "horror sells the fire axe at tier 3")
		local price = Stash.shopPrice(offer.price, offer.tier, Config)
		eq(price, 561, "460 x the level-12 multiplier")
		local ok, err = Faction.buy(buyer, coinFaction, "horror_fire_axe", 1, ItemDb, Config.StashItemCap, Stash)
		check(ok, "bought: " .. tostring(err))
		eq(buyer.coins, 2000 - price, "charged shopPrice")
		eq(buyer.factions.horror.cp, 100 - offer.cpPrice, "CP price unchanged")
		eq(buyer.stash.fire_axe, nil, "no count")
		local g = buyer.gear[1]
		check(g ~= nil and g.id == "fire_axe", "a fire axe instance")
		eq(g.level, 12, "tier 3 = level 12")
		eq(g.rarity, ItemDb.get("fire_axe").rarity, "catalog rarity")
		eq(#g.prefixes, 0, "no prefixes")
		eq(
			g.durability,
			stashDeps.WeaponAffix.stats(g, stashDeps.Weapons, Config.WeaponAffix).maxDurability,
			"full durability"
		)
		check(Stash.isUid(g.uid), "a uid")
		-- two buys give two different instances
		Faction.standing(buyer, "horror").cp = 100
		buyer.coins = 2000
		Faction.buy(buyer, coinFaction, "horror_fire_axe", 1, ItemDb, Config.StashItemCap, Stash)
		check(buyer.gear[2] ~= nil and buyer.gear[2].uid ~= g.uid, "a second, separate instance")
		-- the shop view shows the instance price
		local view = Faction.view(buyer, coinFaction, 0, ItemDb, MapList, Stash)
		for _, o in view.offers do
			if o.id == "horror_fire_axe" then
				eq(o.price, 561, "the view shows shopPrice")
			elseif o.id == "horror_crowbar" then
				eq(o.price, Stash.shopPrice(110, 1, Config), "a tier-1 crowbar stays at the level-1 price")
			end
		end
		-- without the gear API (old callers) a weapon is still a count
		local legacy = Stash.defaultProfile(Config)
		legacy.coins = 2000
		Faction.standing(legacy, "horror").cpTotal = 400
		Faction.standing(legacy, "horror").cp = 100
		check((Faction.buy(legacy, coinFaction, "horror_fire_axe", 1, ItemDb, Config.StashItemCap)), "legacy buy")
		eq(legacy.stash.fire_axe, 1, "legacy: a count (converted on the next normalize)")
		Stash.normalizeGear(legacy, Config)
		eq(#legacy.gear, 1, "normalized to one instance")
	end)

	test("v5 inventory: each gear instance is one slot at its catalog weight", function()
		local inv = Inventory.fromCounts({ bandage = 2 }, { slots = 3, maxWeight = 12 }, ItemDb)
		local slots0, weight0 = Inventory.slotsUsed(inv, ItemDb), Inventory.weight(inv, ItemDb)
		local gear = {
			{ uid = "g_0001", id = "crowbar" },
			{ uid = "g_0002", id = "crowbar" },
		}
		eq(Inventory.gearSlots(gear), 2, "two instances, two slots")
		eq(Inventory.gearWeight(gear, ItemDb), 2 * ItemDb.get("crowbar").weight, "catalog weight each")
		local slots, weight = Inventory.usage(inv, gear, ItemDb)
		eq(slots, slots0 + 2, "slots add up")
		eq(weight, weight0 + 2 * ItemDb.get("crowbar").weight, "weight adds up")
		local fits, why = Inventory.fitsWithGear(inv, gear, ItemDb)
		eq(fits, slots <= 3 and weight <= 12, "fits iff within capacity (" .. tostring(why) .. ")")
		table.insert(gear, { uid = "g_0003", id = "crowbar" })
		check(not (Inventory.fitsWithGear(inv, gear, ItemDb)), "a third crowbar does not fit")
		-- values: catalog value, or the instance value when a pricing function is given
		eq(
			Inventory.value({ bandage = 1 }, ItemDb, { { id = "crowbar" } }),
			ItemDb.get("bandage").value + 35,
			"catalog"
		)
		eq(
			Inventory.value({}, ItemDb, { { id = "crowbar" } }, function()
				return 99
			end),
			99,
			"instance pricing"
		)
		eq(Inventory.value({ bandage = 1 }, ItemDb), ItemDb.get("bandage").value, "count-only callers unchanged")
	end)

	test("v5 remotes: uids are validated, unowned uids are no-ops, hub views merge gear", function()
		check(Stash.isUid("g_0001"), "a uid")
		check(not Stash.isUid("g_1"), "too short")
		check(not Stash.isUid("g_" .. string.rep("a", 23)), "too long")
		check(not Stash.isUid("crowbar"), "a catalog id is not a uid")
		check(Stash.looksLikeUid("g_x") and not Stash.isUid("g_x"), "a malformed uid is recognised (bad_args)")
		for id in stashDeps.Weapons do
			check(not Stash.looksLikeUid(id), "no weapon id starts with g_: " .. id)
		end
		for _, item in ItemDb.List do
			check(not Stash.looksLikeUid(item.id), "no catalog id starts with g_: " .. item.id)
		end
		local src = fs.readFile(GAME .. "/shared/src/server/HubServer.luau")
		for _, remote in { "Sell", "FactionSell", "SetLoadout" } do
			local body = string.match(src, 'Remotes%.on%("' .. remote .. '".-\n\tend%)')
			check(body ~= nil, remote .. " handler found")
			check(
				body ~= nil and string.find(body, "looksLikeUid", 1, true) ~= nil,
				remote .. " rejects a malformed uid"
			)
			check(
				body ~= nil and string.find(body, 'badArgs(player, "' .. remote .. '")', 1, true) ~= nil,
				remote .. " flags bad_args"
			)
		end
		check(string.find(src, "gear = gearView(profile)", 1, true) ~= nil, "HubState sends the gear list")
		check(
			string.find(src, "stash = mergedCounts(profile.stash, profile.gear)", 1, true) ~= nil,
			"stash view counts gear"
		)
		check(
			string.find(
				src,
				"Faction.buy(profile, faction, offerId, count, ItemDb, Config.StashItemCap, Stash)",
				1,
				true
			) ~= nil,
			"faction buys create instances"
		)
		check(
			string.find(src, "Faction.sell(profile, faction, itemId, count, ItemDb, Stash)", 1, true) ~= nil,
			"faction sales price instances"
		)
		-- an unowned uid is a silent no-op in the pure helpers
		local p = Stash.sanitize({ stash = { crowbar = 1 } }, ItemDb, Config)
		eq(Stash.takeGear(p, "g_zzzz"), nil, "not owned: nothing taken")
		eq(#p.gear, 1, "gear untouched")
	end)
end
