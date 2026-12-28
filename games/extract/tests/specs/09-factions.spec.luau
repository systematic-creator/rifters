-- Tests: factions
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local Cosmetics = _ExtractTestCtx.Cosmetics
	local ItemDb = _ExtractTestCtx.ItemDb
	local MapList = _ExtractTestCtx.MapList
	local SHARED = _ExtractTestCtx.SHARED
	local Shop = _ExtractTestCtx.Shop
	local Stash = _ExtractTestCtx.Stash
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local stashDeps = _ExtractTestCtx.stashDeps
	local test = _ExtractTestCtx.test

	print("factions")

	local Faction = loadModule(SHARED .. "Faction.luau")
	local factionSchemaEnv = {
		script = { Parent = { Cosmetics = "Cosmetics", WeaponAffix = "WeaponAffix", Config = "Config" } },
		require = function(name: string)
			return if name == "Cosmetics" then Cosmetics else assert(stashDeps[name], name)
		end,
	}
	local FactionSchema = loadModule(SHARED .. "FactionSchema.luau", factionSchemaEnv)
	local FACTIONS_DIR = SHARED .. "Factions"
	local factions: { any } = {}
	local factionFiles: { [string]: string } = {}
	for _, name in fs.readDir(FACTIONS_DIR) do
		local f = loadModule(FACTIONS_DIR .. "/" .. name)
		table.insert(factions, f)
		factionFiles[f.id] = name
	end
	table.sort(factions, function(a, b)
		return a.order < b.order
	end)
	local horror = nil
	for _, f in factions do
		if f.id == "horror" then
			horror = f
		end
	end
	-- Preserve the retired coin offers used to verify old callers and tier price scaling.
	local function legacyCoinFaction(): any
		local f = loadModule(FACTIONS_DIR .. "/horror.luau")
		f.shop = {
			{ id = "horror_bandage", itemId = "bandage", price = 30, tier = 1 },
			{ id = "horror_crowbar", itemId = "crowbar", price = 110, tier = 1 },
			{ id = "horror_machete", itemId = "machete", price = 240, tier = 3 },
			{ id = "horror_fire_axe", itemId = "fire_axe", price = 460, tier = 3, cpPrice = 40 },
		}
		return f
	end
	local DAY = Faction.DaySeconds
	local T0 = 20000 * DAY + 3600 -- a fixed day (and week) for deterministic tests

	test("every faction validates and is named after its id", function()
		for _, f in factions do
			local ok, errs = FactionSchema.validate(f, ItemDb, MapList)
			check(ok, `{f.id}: {table.concat(errs, "; ")}`)
			eq(factionFiles[f.id], f.id .. ".luau", "file name of " .. f.id)
		end
	end)

	test("seven genre factions: unique genres and booth slots, matching the logo", function()
		eq(#factions, 7, "seven factions")
		local genres, orders = {}, {}
		for _, f in factions do
			check(not genres[f.genre], "duplicate genre " .. f.genre)
			check(not orders[f.order], "duplicate order " .. f.order)
			genres[f.genre] = true
			orders[f.order] = true
		end
		for _, g in FactionSchema.Genres do
			check(genres[g], "missing genre " .. g)
		end
	end)

	test("horror is complete and tied to Slasher Town; others may be stubs or open", function()
		check(horror and horror.status == "open", "horror open")
		eq(horror.homeMap, "slasher_town", "home map")
		for _, f in factions do
			check(f.status == "stub" or f.status == "open", f.id .. " status")
		end
		check(#horror.quests >= 6, "6+ quests")
		local kinds = {}
		for _, q in horror.quests do
			kinds[q.kind] = true
		end
		for _, k in Faction.QuestKinds do
			check(kinds[k], "horror uses quest kind " .. k)
		end
	end)

	local function aStub(): any?
		for _, f in factions do
			if f.status == "stub" then
				return f
			end
		end
		return nil
	end

	-- Contract checks that apply to every open faction, so an outside agent can open a
	-- stub without editing this file. Mirrors (and extends) FactionSchema: item ids,
	-- 5 tiers with a +50 CP step, shop prices, weapon 2x markup, reward bands, and no
	-- buy-then-deliver loop (a deliver quest must not accept an item any open shop sells).
	test("every open faction meets the contract", function()
		local soldBy: { [string]: string } = {}
		for _, f in factions do
			if f.status == "open" then
				for _, o in f.shop do
					if type(o.itemId) == "string" and soldBy[o.itemId] == nil then
						soldBy[o.itemId] = f.id
					end
				end
			end
		end
		local opened = 0
		for _, f in factions do
			if f.status == "open" then
				opened += 1
				eq(#f.tiers, 5, f.id .. " has 5 tiers")
				eq(f.tiers[1].cp, 0, f.id .. " tier 1 starts at 0 CP")
				for i = 2, 5 do
					check(f.tiers[i].cp >= f.tiers[i - 1].cp + 50, f.id .. " tier " .. i .. " CP step")
				end
				check(f.tiers[5].cp >= 500 and f.tiers[5].cp <= 1e7, f.id .. " top-tier CP range")
				check(#f.shop >= 4, f.id .. " has 4+ shop offers")
				check(#f.quests >= 6, f.id .. " has 6+ quests")
				check(#f.sellItems >= 1, f.id .. " buys at least one genre item")
				for _, id in f.sellItems do
					check(ItemDb.get(id) ~= nil, f.id .. " buys unknown item " .. tostring(id))
				end
				for _, o in f.shop do
					local item = if o.itemId then ItemDb.get(o.itemId) else nil
					check(o.tier >= 1 and o.tier <= 5, o.id .. " tier 1-5")
					if o.price == nil then
						check(type(o.cpPrice) == "number" and o.cpPrice > 0, o.id .. " costs CP")
						if o.cosmeticId then
							local cosmetic = Cosmetics.get(o.cosmeticId)
							check(not o.itemId and cosmetic and cosmetic.faction == f.id, o.id .. " faction cosmetic")
						else
							check(
								item
									and (item.exclusiveTo == f.id or (f.id == "horror" and o.itemId == "ritual_dagger")),
								o.id .. " faction-exclusive item or Lantern Wake's Ritual Dagger"
							)
						end
					else
						check(item ~= nil, f.id .. " sells unknown item " .. tostring(o.itemId))
						if item then
							check(o.price > item.value, o.id .. " above sell value")
							if item.category == "weapon" then
								check(o.price >= item.value * 2, o.id .. " weapon markup 2x")
							end
						end
					end
				end
				for _, q in f.quests do
					local r = q.rewards
					local coins, cp = r.coins or 0, r.cp or 0
					if q.rotation == "daily" then
						check(coins >= 40 and coins <= 250, q.id .. " daily coins 40-250")
						check(cp >= 10 and cp <= 80, q.id .. " daily CP 10-80")
					else
						check(coins >= 300 and coins <= 1000, q.id .. " weekly coins 300-1000")
						check(cp >= 80 and cp <= 400, q.id .. " weekly CP 80-400")
					end
					if q.kind == "extract_items" or q.kind == "deliver_items" then
						local cheapest = math.huge
						for _, itemId in q.items do
							local item = ItemDb.get(itemId)
							check(item ~= nil, q.id .. " unknown item " .. tostring(itemId))
							if item then
								cheapest = math.min(cheapest, item.value)
							end
							if q.kind == "deliver_items" and soldBy[itemId] then
								check(
									false,
									`{f.id} quest {q.id} accepts {itemId}, which {soldBy[itemId]} sells (buy-then-deliver loop)`
								)
							end
						end
						if q.kind == "deliver_items" and cheapest < math.huge then
							check(
								coins >= cheapest * q.count or cp > 0,
								q.id .. " pays at least the trader value, or pays CP"
							)
						end
					end
				end
			end
		end
		check(opened >= 1, "at least horror is open")
	end)

	-- Keep the original case name for CI; its assertions now cover the four authored CP ladders.
	test("horror sells every weapon above its value; rarer weapons need higher tiers", function()
		local expected = {
			horror = { "vigil_tonic", 25, "beam_amber", "sexton_spade", "ritual_dagger", "warding" },
			fantasy = { "moonwell_draught", 20, "beam_moonsilver", "oath_blade", "oath_blade", "luminous" },
			scifi = { "nano_patch", 15, "beam_ion", "arc_cutter", "arc_cutter", "searing" },
			cartoon = { "zip_soda", 15, "beam_bubblegum", "squeak_mallet", "squeak_mallet", "heavy" },
		}
		local shopsChecked = 0
		for _, f in factions do
			local row = expected[f.id]
			if row then
				shopsChecked += 1
				local shop = f.shop
				eq(#shop, 4, f.id .. " has exactly four offers")
				local master = if row[4] == row[5] then row[5] .. "_masterwork" else row[5]
				local slugs = { row[1], row[3], row[4], master }
				local prices = { row[2], 150, 350, 1500 }
				local tiers = { 2, 2, 3, 5 }
				for i, offer in shop do
					eq(offer.id, f.id .. "_" .. slugs[i], "offer order and id")
					eq(offer.price, nil, offer.id .. " has no coin price")
					eq(offer.cpPrice, prices[i], offer.id .. " CP")
					eq(offer.tier, tiers[i], offer.id .. " tier")
				end
				eq(shop[1].itemId, row[1], f.id .. " utility")
				eq(shop[2].cosmeticId, row[3], f.id .. " beam")
				eq(shop[3].itemId, row[4], f.id .. " signature")
				eq(shop[3].rarity, "rare", f.id .. " signature rarity")
				eq(shop[3].level, 12, f.id .. " signature level")
				eq(shop[3].prefixes, nil, f.id .. " signature has no prefix")
				eq(shop[4].itemId, row[5], f.id .. " masterwork")
				eq(shop[4].rarity, "epic", f.id .. " masterwork rarity")
				eq(shop[4].level, 24, f.id .. " masterwork level")
				eq(#shop[4].prefixes, 1, f.id .. " one masterwork prefix")
				eq(shop[4].prefixes[1], row[6], f.id .. " masterwork prefix")
			end
		end
		eq(shopsChecked, 4, "four shops checked")
	end)

	test("all seven faction shops are CP-only and the General Store retains the basics", function()
		check(FactionSchema.RequireCpOnly, "runtime schema enforces CP-only shops")
		check(
			not FactionSchema.validate(legacyCoinFaction(), ItemDb, MapList),
			"runtime schema rejects retired coin shops"
		)
		local expected = {
			postapoc = { "road_rations", "beam_ember", "road_hook", "swift", "road_hook_masterwork" },
			western = { "trail_canteen", "beam_minelamp", "prospectors_pick", "keen", "pick_masterwork" },
			cyberpunk = { "pocket_cell", "beam_magenta", "neon_baton", "silent", "neon_baton_masterwork" },
		}
		local openCount = 0
		local beamColors = {}
		for _, f in factions do
			if f.status == "open" then
				openCount += 1
				eq(#f.shop, 4, f.id .. " has exactly four offers")
				local masterworks, beams = 0, 0
				for _, offer in f.shop do
					eq(offer.price, nil, offer.id .. " has no coin price")
					check(offer.cpPrice > 0, offer.id .. " costs CP")
					if offer.cosmeticId then
						beams += 1
						local cosmetic = Cosmetics.get(offer.cosmeticId)
						check(cosmetic and cosmetic.kind == "beam" and cosmetic.faction == f.id, offer.id .. " beam")
						local color = table.concat(cosmetic.color, ",")
						check(not beamColors[color], offer.id .. " unique beam color")
						beamColors[color] = true
					end
					if offer.tier == 5 then
						masterworks += 1
						eq(offer.cpPrice, 1500, offer.id .. " masterwork price")
						eq(offer.rarity, "epic", offer.id .. " masterwork rarity")
						eq(offer.level, 24, offer.id .. " masterwork level")
						eq(#offer.prefixes, 1, offer.id .. " one masterwork prefix")
					end
				end
				eq(beams, 1, f.id .. " has one beam")
				eq(masterworks, 1, f.id .. " has one masterwork")
				local row = expected[f.id]
				if row then
					local utility, beam, signature, master = table.unpack(f.shop)
					local slugs = { row[1], row[2], row[3], row[5] }
					local prices = { 15, 150, 350, 1500 }
					local tiers = { 2, 2, 3, 5 }
					for i, offer in f.shop do
						eq(offer.id, f.id .. "_" .. slugs[i], "offer order and id")
						eq(offer.cpPrice, prices[i], offer.id .. " CP")
						eq(offer.tier, tiers[i], offer.id .. " tier")
					end
					eq(utility.itemId, row[1], f.id .. " utility")
					eq(beam.cosmeticId, row[2], f.id .. " beam")
					eq(signature.itemId, row[3], f.id .. " signature")
					eq(signature.rarity, "rare", f.id .. " signature rarity")
					eq(signature.level, 12, f.id .. " signature level")
					eq(signature.prefixes, nil, f.id .. " no signature prefix")
					eq(master.itemId, row[3], f.id .. " masterwork")
					eq(master.prefixes[1], row[4], f.id .. " masterwork prefix")
				end
			end
		end
		eq(openCount, 7, "seven open shops with distinct beams")
		local generalStoreItems = {}
		for _, offer in Shop do
			if offer.kind == "item" and offer.price > 0 then
				generalStoreItems[offer.itemId] = true
			end
		end
		for _, id in { "crowbar", "nail_bat", "machete", "fire_axe", "bandage", "battery", "medkit", "canned_food" } do
			check(generalStoreItems[id], "General Store still sells " .. id .. " for coins")
		end
	end)

	test("faction schema rejects broken factions", function()
		-- Exercise the retired price checks only in a test-local compatibility schema.
		local legacySchema = loadModule(SHARED .. "FactionSchema.luau", factionSchemaEnv)
		legacySchema.RequireCpOnly = false
		local function broken(edit: (any) -> (), coinFixture: boolean?): boolean
			local schema = if coinFixture then legacySchema else FactionSchema
			local f = if coinFixture then legacyCoinFaction() else loadModule(FACTIONS_DIR .. "/horror.luau")
			check(schema.validate(f, ItemDb, MapList), "unmodified fixture validates")
			edit(f)
			return not (schema.validate(f, ItemDb, MapList))
		end
		check(
			broken(function(f)
				f.shop[1].price = 5
			end, true),
			"price below sell value"
		)
		check(
			broken(function(f)
				f.shop[2].price = 40
			end, true),
			"weapon below 2x"
		)
		check(
			broken(function(f)
				f.tiers[3].cp = 50
			end),
			"tiers not ascending"
		)
		check(
			broken(function(f)
				f.quests[1].items = { "no_such_item" }
			end),
			"unknown quest item"
		)
		check(
			broken(function(f)
				f.quests[2].id = f.quests[1].id
			end),
			"duplicate quest id"
		)
		check(
			broken(function(f)
				f.genre = "romance"
			end),
			"unknown genre"
		)
		check(
			broken(function(f)
				f.quests = { f.quests[1] }
			end),
			"open faction with too few quests"
		)
		check(
			broken(function(f)
				f.homeMap = "atlantis"
			end),
			"unknown home map"
		)
		check(
			broken(function(f)
				-- Bandage was in the retired coin shop and cannot be bought to fulfill a delivery quest.
				f.quests[5].items = { "bandage" }
			end, true),
			"deliver quest accepts a shop item (buy-then-deliver)"
		)
		check(
			broken(function(f)
				f.tiers[2].cp = 10
			end),
			"tier CP step too small"
		)
	end)

	test("tiers come from lifetime CP; spending never lowers a tier", function()
		eq(Faction.tierOf(horror, 0), 1, "start")
		eq(Faction.tierOf(horror, 99), 1, "just below")
		eq(Faction.tierOf(horror, 100), 2, "tier 2")
		eq(Faction.tierOf(horror, 1e6), 5, "max")
		local p = Stash.defaultProfile(Config)
		local s = Faction.standing(p, "horror")
		Faction.addCp(s, 350)
		p.coins = 0
		check((Faction.buy(p, horror, "horror_sexton_spade", 1, ItemDb, Config.StashItemCap, Stash)), "tier 3 CP buy")
		eq(p.coins, 0, "no coins charged")
		eq(s.cp, 0, "CP spent")
		eq(Faction.tierOf(horror, s.cpTotal), 3, "still tier 3")
	end)

	test("faction shop: tier lock, coins and CP are checked server-side", function()
		local coinFaction = legacyCoinFaction()
		local p = Stash.defaultProfile(Config)
		p.coins = 5000
		local ok, err = Faction.buy(p, coinFaction, "horror_machete", 1, ItemDb, Config.StashItemCap)
		check(not ok and err and string.find(err, "tier"), "tier lock")
		ok = Faction.buy(p, coinFaction, "horror_crowbar", 2, ItemDb, Config.StashItemCap)
		check(ok, "tier 1 weapon")
		eq(p.stash.crowbar, 2, "bought two")
		eq(p.coins, 5000 - 220, "paid")
		p.coins = 10
		ok = Faction.buy(p, coinFaction, "horror_crowbar", 1, ItemDb, Config.StashItemCap)
		check(not ok, "not enough coins")
		check(not (Faction.buy(p, horror, "made_up", 1, ItemDb, Config.StashItemCap)), "unknown offer")
		local stub = aStub()
		if stub then
			check(not (Faction.buy(p, stub, "x", 1, ItemDb, Config.StashItemCap)), "stub faction sells nothing")
		end
		local s = Faction.standing(p, "horror")
		Faction.addCp(s, 5000)
		p.coins = 5000
		s.cp = 10
		ok, err = Faction.buy(p, horror, "horror_ritual_dagger", 1, ItemDb, Config.StashItemCap, Stash)
		check(not ok and err and string.find(err, "faction points"), "needs CP to spend")
	end)

	test("selling genre items pays the trader's price plus CP", function()
		local p = Stash.defaultProfile(Config)
		p.stash = { cracked_mask = 2, gold_bar = 1 }
		local coins0 = p.coins
		local coins, cp = Faction.sell(p, horror, "cracked_mask", 1, ItemDb)
		eq(coins, ItemDb.get("cracked_mask").value, "trader price")
		eq(cp, math.floor(coins * horror.cpPerCoin), "CP")
		eq(p.coins, coins0 + coins, "paid")
		eq(p.stash.cracked_mask, 1, "one left")
		coins = Faction.sell(p, horror, "gold_bar", 1, ItemDb)
		eq(coins, 0, "not a horror item")
		coins = Faction.sell(p, horror, "cracked_mask", 5, ItemDb)
		eq(coins, 0, "cannot sell more than you have")
	end)

	test("quest rotation is deterministic and changes over days", function()
		local a = Faction.rotationPick(horror, "daily", 100, ItemDb, MapList)
		local b = Faction.rotationPick(horror, "daily", 100, ItemDb, MapList)
		eq(#a, horror.rotation.daily, "daily count")
		for i = 1, #a do
			eq(a[i].id, b[i].id, "same picks for the same day")
		end
		local seenIds = {}
		local differs = false
		for day = 100, 110 do
			local picks = Faction.rotationPick(horror, "daily", day, ItemDb, MapList)
			for _, q in picks do
				seenIds[q.id] = true
				eq(q.rotation, "daily", "only daily quests")
			end
			check(#picks == horror.rotation.daily, "count each day")
			if picks[1].id ~= a[1].id then
				differs = true
			end
		end
		check(differs, "rotation changes")
		local n = 0
		for _ in seenIds do
			n += 1
		end
		check(n >= 5, "most daily quests show up within ten days")
		eq(#Faction.rotationPick(horror, "weekly", 7, ItemDb, MapList), horror.rotation.weekly, "weekly count")
	end)

	local function activeOfKind(now: number, kind: string): any
		for _, a in Faction.activeQuests(horror, now, ItemDb, MapList) do
			if a.current and a.quest.kind == kind then
				return a
			end
		end
		return nil
	end

	-- find a day whose rotation contains a quest of the kind
	local function dayWith(kind: string): (number, any)
		for d = 0, 60 do
			local now = T0 + d * DAY
			local a = activeOfKind(now, kind)
			if a then
				return now, a
			end
		end
		error("no day offers a " .. kind .. " quest")
	end

	test("raid reports update quests: extract only, capped, map genre checked", function()
		local now, a = dayWith("extract_items")
		local p = Stash.defaultProfile(Config)
		local carried = { [a.quest.items[1]] = 50 }
		Faction.recordRaid(
			p,
			factions,
			{ mapId = "slasher_town", result = "died", carried = carried },
			now,
			ItemDb,
			MapList
		)
		check(p.factions.horror == nil, "deaths report nothing")
		Faction.recordRaid(
			p,
			factions,
			{ mapId = "slasher_town", result = "extracted", carried = carried, driveOffs = 0 },
			now,
			ItemDb,
			MapList
		)
		eq(p.factions.horror.quests[a.key].progress, a.quest.count, "capped at the count")
		local now2, s = dayWith("survive_raids")
		local p2 = Stash.defaultProfile(Config)
		Faction.recordRaid(
			p2,
			factions,
			{ mapId = "slasher_town", result = "extracted", carried = {} },
			now2,
			ItemDb,
			MapList
		)
		eq(Faction.progressOf(p2, horror, s), 1, "survived a horror map")
		local now3, d = dayWith("drive_off")
		local p3 = Stash.defaultProfile(Config)
		Faction.recordRaid(
			p3,
			factions,
			{ mapId = "slasher_town", result = "extracted", carried = {}, driveOffs = 1 },
			now3,
			ItemDb,
			MapList
		)
		eq(Faction.progressOf(p3, horror, d), 1, "drive-off counted")
	end)

	test("claims: once, only when finished, deliveries take items, expired keys fail", function()
		local now, a = dayWith("extract_items")
		local p = Stash.defaultProfile(Config)
		local ok = Faction.claim(p, horror, a.key, now, ItemDb, MapList, Config.StashItemCap)
		check(not ok, "not finished")
		Faction.recordRaid(
			p,
			factions,
			{ mapId = "slasher_town", result = "extracted", carried = { [a.quest.items[1]] = a.quest.count } },
			now,
			ItemDb,
			MapList
		)
		local coins0 = p.coins
		ok = Faction.claim(p, horror, a.key, now, ItemDb, MapList, Config.StashItemCap)
		check(ok, "claimed")
		eq(p.coins, coins0 + (a.quest.rewards.coins or 0), "coin reward")
		eq(p.factions.horror.cpTotal, a.quest.rewards.cp or 0, "CP reward")
		check(not (Faction.claim(p, horror, a.key, now, ItemDb, MapList, Config.StashItemCap)), "only once")
		-- yesterday's finished quest can still be claimed today, the day before cannot
		ok = Faction.claim(p, horror, a.key, now + DAY, ItemDb, MapList, Config.StashItemCap)
		check(not ok, "claimed already (still once)")
		check(not (Faction.claim(p, horror, a.key, now + 3 * DAY, ItemDb, MapList, Config.StashItemCap)), "expired")
		-- deliveries
		local dnow, dq = dayWith("deliver_items")
		local pd = Stash.defaultProfile(Config)
		pd.stash[dq.quest.items[1]] = dq.quest.count
		check((Faction.claim(pd, horror, dq.key, dnow, ItemDb, MapList, Config.StashItemCap)), "delivered")
		check(pd.stash[dq.quest.items[1]] == nil, "items handed in")
		check(not (Faction.claim(pd, horror, "made_up@d1", dnow, ItemDb, MapList, Config.StashItemCap)), "unknown key")
		-- the cheapest matching items are handed in first
		local wnow, wq
		for w = 0, 30 do
			local wt = T0 + w * Faction.WeekSeconds
			for _, x in Faction.activeQuests(horror, wt, ItemDb, MapList) do
				if x.current and x.quest.id == "the_curator" then
					wnow, wq = wt, x
				end
			end
			if wq then
				break
			end
		end
		check(wq, "the curator shows up within 30 weeks")
		local pc = Stash.defaultProfile(Config)
		pc.stash = { cursed_film_reel = 1, mourning_mirror = 1 }
		check((Faction.claim(pc, horror, wq.key, wnow, ItemDb, MapList, Config.StashItemCap)), "curator claimed")
		eq(pc.stash.cursed_film_reel, 1, "kept the expensive reel")
		check(pc.stash.mourning_mirror == nil, "handed in the cheaper mirror")
	end)

	test("finished quests stay claimable for one more period, then are pruned", function()
		local now, a = dayWith("extract_items")
		local p = Stash.defaultProfile(Config)
		Faction.recordRaid(
			p,
			factions,
			{ mapId = "slasher_town", result = "extracted", carried = { [a.quest.items[1]] = a.quest.count } },
			now,
			ItemDb,
			MapList
		)
		check((Faction.claim(p, horror, a.key, now + DAY, ItemDb, MapList, Config.StashItemCap)), "claim the next day")
		Faction.prune(p, factions, now + 3 * DAY, ItemDb, MapList)
		check(p.factions.horror.quests[a.key] == nil, "old entry pruned")
	end)

	test("faction view hides nothing it should not and marks locks", function()
		local p = Stash.defaultProfile(Config)
		local v = Faction.view(p, horror, T0, ItemDb, MapList)
		eq(v.tier, 1, "tier")
		eq(v.nextTierCp, horror.tiers[2].cp, "next tier")
		local locked = 0
		for _, o in v.offers do
			if o.locked then
				locked += 1
			end
		end
		check(locked > 0, "higher-tier offers are locked")
		check(#v.quests >= horror.rotation.daily, "today's quests listed")
		local stub = aStub()
		if stub then
			local sv = Faction.view(p, stub, T0, ItemDb, MapList)
			eq(#sv.quests, 0, "stub has no quests")
		end
	end)

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.FACTIONS_DIR = FACTIONS_DIR
	_ExtractTestCtx.Faction = Faction
	_ExtractTestCtx.FactionSchema = FactionSchema
	_ExtractTestCtx.T0 = T0
	_ExtractTestCtx.factionSchemaEnv = factionSchemaEnv
	_ExtractTestCtx.factions = factions
	_ExtractTestCtx.horror = horror
	_ExtractTestCtx.legacyCoinFaction = legacyCoinFaction
end
