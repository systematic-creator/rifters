-- Tests: OT-059 killer knockout rewards
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local KillerKnockout = _ExtractTestCtx.KillerKnockout
	local LootTables = _ExtractTestCtx.LootTables
	local MapList = _ExtractTestCtx.MapList
	local Stash = _ExtractTestCtx.Stash
	local Weapons = _ExtractTestCtx.Weapons
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local farPos = _ExtractTestCtx.farPos
	local freshProfile = _ExtractTestCtx.freshProfile
	local fs = _ExtractTestCtx.fs
	local home = _ExtractTestCtx.home
	local knockoutConfig = _ExtractTestCtx.knockoutConfig
	local loadModule = _ExtractTestCtx.loadModule
	local newSlasher = _ExtractTestCtx.newSlasher
	local test = _ExtractTestCtx.test

	-- ---------------------------------------------------------------- OT-059 killer knockout rewards

	-- KillerLoot (server) is loaded with mocked services so the wiring itself is under test.
	local function loadKillerLoot(rolls: { number }?)
		local pickups: { any } = {}
		local flags: { any } = {}
		local rollIndex = 0
		local mods: { [string]: any } = {
			Config = Config,
			KillerKnockout = KillerKnockout,
			LootTables = LootTables,
			LootSpawner = {
				createPickup = function(itemId: string, count: number, position: any, _onPickup: any, opts: any)
					table.insert(pickups, { itemId = itemId, count = count, position = position, opts = opts })
				end,
				isWeapon = function(itemId: any): boolean
					return Weapons[itemId] ~= nil
				end,
				dropRolledWeapon = function(
					itemId: string,
					source: string,
					mapId: string?,
					lootLevel: number?,
					position: any,
					_onPickup: any,
					opts: any
				)
					table.insert(pickups, {
						itemId = itemId,
						count = 1,
						position = position,
						opts = opts,
						source = source,
						mapId = mapId,
						lootLevel = lootLevel,
					})
				end,
			},
			AntiCheat = {
				flag = function(player: any, kind: string, detail: string)
					table.insert(flags, { player = player, kind = kind, detail = detail })
				end,
			},
		}
		local function holder(): any
			return {
				WaitForChild = function(_self: any, name: string)
					return mods[name]
				end,
			}
		end
		mods.Shared = holder()
		local env = {
			game = {
				GetService = function(_self: any, _name: string)
					return holder()
				end,
			},
			script = { Parent = mods },
			require = function(m: any)
				return m
			end,
			Random = {
				new = function()
					return {
						NextNumber = function()
							rollIndex += 1
							local list = rolls or { 0.5 }
							return list[math.min(rollIndex, #list)]
						end,
					}
				end,
			},
			pairs = pairs,
			ipairs = ipairs,
			type = type,
			math = math,
			table = table,
			string = string,
		}
		local KillerLoot = loadModule(GAME .. "/shared/src/server/KillerLoot.luau", env)
		return KillerLoot, pickups, flags
	end

	-- A raid context: players keyed by user id, each with a raider record and a profile.
	local function killerCtx(mapId: string, userIds: { number })
		local players: { any } = {}
		local raiders: { [any]: any } = {}
		local profiles: { [any]: any } = {}
		local byId: { [number]: any } = {}
		local messages: { string } = {}
		for _, id in userIds do
			local player = { UserId = id }
			table.insert(players, player)
			byId[id] = player
			raiders[player] = { state = "alive" }
			local profile = Stash.defaultProfile(Config)
			Stash.beginRaid(profile, mapId, "r" .. id, 100)
			profiles[player] = profile
		end
		local ctx = {
			mapId = mapId,
			players = function()
				return players
			end,
			raider = function(p: any)
				return raiders[p]
			end,
			playerByUserId = function(id: number)
				return byId[id]
			end,
			profile = function(p: any)
				return profiles[p]
			end,
			message = function(_p: any, text: string)
				table.insert(messages, text)
			end,
			onPickup = function() end,
		}
		return ctx, byId, raiders, profiles, messages
	end

	local function koEvent(extra: { [string]: any }?): any
		local event = {
			kind = "knockout",
			killerUid = 1,
			barIndex = 1,
			camped = false,
			position = { x = 0, y = 0, z = 0 },
			damageByUserId = { [11] = 300, [12] = 100 },
			totalDamageByUserId = { [11] = 300, [12] = 100 },
		}
		for k, v in extra or {} do
			event[k] = v
		end
		return event
	end

	test("killer knockout pot is split by damage with remainder to the top, and per-player caps hold", function()
		local KillerLoot = loadKillerLoot()
		local ctx, byId, raiders, profiles, messages = killerCtx("slasher_town", { 11, 12 })
		KillerLoot.beginRaid()
		KillerLoot.onLifeEvent(koEvent(), ctx)
		-- 300 vs 100 damage: coins 24 -> 18 + 6, CP 4 -> 3 + 1.
		eq(raiders[byId[11]].pendingCoins, 18, "top damager coins")
		eq(raiders[byId[12]].pendingCoins, 6, "other damager coins")
		eq(raiders[byId[11]].pendingCp, 3, "top damager CP")
		eq(raiders[byId[12]].pendingCp, 1, "other damager CP")
		eq(#messages, 2, "each paid player is told")
		-- the profile's raid record mirrors the pending amounts (this is what a checkpoint saves)
		eq(profiles[byId[11]].raid.pendingCoins, 18, "checkpoint coins")
		eq(profiles[byId[11]].raid.pendingCp, 3, "checkpoint CP")
		eq(profiles[byId[12]].raid.pendingFaction, "horror", "checkpoint faction")
		-- a player who is not alive is not paid and the pot goes to the others
		local ctx2, byId2, raiders2 = killerCtx("slasher_town", { 11, 12 })
		raiders2[byId2[12]].state = "dead"
		KillerLoot.beginRaid()
		KillerLoot.onLifeEvent(koEvent(), ctx2)
		eq(raiders2[byId2[11]].pendingCoins, 24, "survivor takes the whole pot")
		eq(raiders2[byId2[12]].pendingCoins, nil, "a dead player is not paid")
		-- caps: PayoutCapPerPlayer (6) pots, then nothing more, whatever the bar
		local ctx3, byId3, raiders3 = killerCtx("slasher_town", { 11 })
		KillerLoot.beginRaid()
		for bar = 1, knockoutConfig.PayoutCapPerPlayer + 2 do
			KillerLoot.onLifeEvent(koEvent({ barIndex = bar, damageByUserId = { [11] = 50 } }), ctx3)
		end
		eq(raiders3[byId3[11]].pendingCoins, knockoutConfig.CoinCapPerPlayer, "coins stop at the cap")
		eq(raiders3[byId3[11]].pendingCp, knockoutConfig.CpCapPerPlayer, "CP stops at the cap")
	end)

	test("a spawn-camped knockout or finish pays nothing and drops nothing", function()
		local KillerLoot, pickups, flags = loadKillerLoot({ 0 })
		local ctx, byId, raiders = killerCtx("slasher_town", { 11 })
		KillerLoot.beginRaid()
		KillerLoot.onLifeEvent(koEvent({ camped = true, damageByUserId = { [11] = 400 } }), ctx)
		eq(raiders[byId[11]].pendingCoins, nil, "no coins for a camped knockout")
		eq(raiders[byId[11]].pendingCp, nil, "no CP for a camped knockout")
		KillerLoot.onLifeEvent(
			koEvent({ kind = "finished", camped = true, totalDamageByUserId = { [11] = 400 }, lastHit = byId[11] }),
			ctx
		)
		eq(#pickups, 0, "no loot for a camped finish")
		eq(#flags, 0, "no farm flag for a camped finish")
		-- the pure rule that sets `camped`: inside the grace window, or near home without a chase
		local life = newSlasher(100)
		check(KillerKnockout.isSpawnCamped(life, nil, 105, knockoutConfig), "a fresh spawn is camped")
		KillerKnockout.recordDamage(life, 11, 100, farPos(), home, true)
		check(not KillerKnockout.isSpawnCamped(life, nil, 130, knockoutConfig), "a chased killer hit far away is real")
	end)

	test(
		"extract grants pending knockout CP to the genre faction (horror / western) and coins to the profile",
		function()
			local KillerLoot = loadKillerLoot()
			for mapId, genre in { slasher_town = "horror", forest_cabin = "horror", dust_creek = "western" } do
				local ctx, byId, raiders, profiles = killerCtx(mapId, { 11 })
				KillerLoot.beginRaid()
				KillerLoot.onLifeEvent(koEvent({ damageByUserId = { [11] = 10 } }), ctx)
				local r = raiders[byId[11]]
				eq(r.pendingFaction, genre, mapId .. " pays the " .. genre .. " faction")
				local profile = profiles[byId[11]]
				local coinsBefore = profile.coins
				-- what RaidManager does on a valid extract
				Stash.bankPending(profile, r.pendingCoins, r.pendingCp, r.pendingFaction)
				eq(profile.coins, coinsBefore + 24, mapId .. " coins banked")
				eq(profile.factions[genre].cp, 4, mapId .. " spendable CP")
				eq(profile.factions[genre].cpTotal, 4, mapId .. " lifetime CP")
				local other = if genre == "horror" then "western" else "horror"
				eq(profile.factions[other], nil, mapId .. " does not touch the other faction")
			end
			local raid = fs.readFile(GAME .. "/shared/src/server/RaidManager.luau")
			check(
				string.find(raid, "Stash.bankPending(profile, r.pendingCoins", 1, true) ~= nil,
				"extract banks via Stash"
			)
			check(string.find(raid, "KillerLoot.onLifeEvent", 1, true) ~= nil, "RaidManager wires the knockout hook")
			-- bad input never adds value
			local p = freshProfile()
			Stash.bankPending(p, -5, 0, "horror")
			Stash.bankPending(p, 0, 9, "Not A Faction!")
			Stash.bankPending(p, nil, nil, nil)
			eq(p.coins, Config.StartingCoins, "no coins from bad input")
			eq(next(p.factions), nil, "no faction from bad input")
		end
	)

	test("a death, timeout or disconnect forfeits pending knockout rewards", function()
		local p = freshProfile()
		Stash.beginRaid(p, "slasher_town", "r1", 100)
		p.raid.pendingCoins, p.raid.pendingCp, p.raid.pendingFaction = 24, 4, "horror"
		Stash.checkpoint(p, { bandage = 1 }, 130)
		local coins = p.coins
		Stash.lose(p, "slasher_town", "died", 140)
		eq(Stash.recover(p, 150, Config.StashItemCap), 0, "nothing to recover after a death")
		eq(p.coins, coins, "no coins after a death")
		eq(p.factions.horror, nil, "no CP after a death")
		eq(p.stats.deaths, 1, "the death still counts")
	end)

	test("D18: recover banks the checkpointed pending coins and CP exactly once", function()
		local p = freshProfile()
		Stash.beginRaid(p, "dust_creek", "r1", 100)
		p.raid.pendingCoins, p.raid.pendingCp, p.raid.pendingFaction = 30, 5, "western"
		Stash.checkpoint(p, { bandage = 1, gold_bar = 1 }, 130)
		-- the crash path: the record is saved, reloaded and sanitized before the hub recovers it
		local reloaded = Stash.sanitize(p, ItemDb, Config)
		eq(reloaded.raid.pendingCoins, 30, "pending coins survive the save")
		eq(reloaded.raid.pendingCp, 5, "pending CP survive the save")
		eq(reloaded.raid.pendingFaction, "western", "pending faction survives the save")
		local coins = reloaded.coins
		local n = Stash.recover(reloaded, 200, Config.StashItemCap, "recovered")
		eq(n, 2, "items still come back")
		eq(reloaded.coins, coins + 30, "pending coins banked")
		eq(reloaded.factions.western.cp, 5, "pending CP banked")
		eq(reloaded.factions.western.cpTotal, 5, "pending CP banked to lifetime too")
		eq(reloaded.stash.gold_bar, 1, "loot back in the stash")
		check(reloaded.raid == nil, "raid cleared")
		eq(Stash.recover(reloaded, 201, Config.StashItemCap), 0, "second recover returns nothing")
		eq(reloaded.coins, coins + 30, "not banked twice")
		eq(reloaded.factions.western.cp, 5, "CP not banked twice")
		-- a shutdown: checkpoint then recover on the same live profile, then a second pass
		local live = freshProfile()
		Stash.beginRaid(live, "slasher_town", "r2", 100)
		live.raid.pendingCoins, live.raid.pendingCp, live.raid.pendingFaction = 24, 4, "horror"
		Stash.checkpoint(live, { bandage = 1 }, 150)
		Stash.recover(live, 160, Config.StashItemCap, "server_closed")
		Stash.recover(live, 161, Config.StashItemCap, "recovered")
		eq(live.factions.horror.cp, 4, "shutdown banks CP once")
		eq(live.coins, Config.StartingCoins + 24, "shutdown banks coins once")
		-- a raid with no knockout rewards is unchanged
		local plain = freshProfile()
		Stash.beginRaid(plain, "slasher_town", "r3", 100)
		Stash.recover(plain, 110, Config.StashItemCap)
		eq(plain.coins, Config.StartingCoins, "no coins when nothing pending")
		eq(next(plain.factions), nil, "no faction when nothing pending")
		-- tampered pending values are clamped and need a valid faction id
		local tampered = freshProfile()
		Stash.beginRaid(tampered, "slasher_town", "r4", 100)
		tampered.raid.pendingCoins, tampered.raid.pendingCp, tampered.raid.pendingFaction = 1e9, 1e9, "horror"
		local clean = Stash.sanitize(tampered, ItemDb, Config)
		eq(clean.raid.pendingCoins, knockoutConfig.CoinCapPerPlayer, "coins clamped to the raid cap")
		eq(clean.raid.pendingCp, knockoutConfig.CpCapPerPlayer, "CP clamped to the raid cap")
		tampered.raid.pendingFaction = "../evil"
		local noFaction = Stash.sanitize(tampered, ItemDb, Config)
		eq(noFaction.raid.pendingCp, nil, "CP dropped without a valid faction")
		eq(noFaction.raid.pendingFaction, nil, "bad faction dropped")
	end)

	test("a knockout payout receipt cannot pay the same bar twice (rejoin, replayed event)", function()
		local KillerLoot = loadKillerLoot()
		local ctx, byId, raiders = killerCtx("slasher_town", { 11 })
		KillerLoot.beginRaid()
		local event = koEvent({ damageByUserId = { [11] = 80 } })
		KillerLoot.onLifeEvent(event, ctx)
		KillerLoot.onLifeEvent(event, ctx)
		eq(raiders[byId[11]].pendingCoins, 24, "one pot, not two")
		eq(raiders[byId[11]].pendingCp, 4, "one CP pot, not two")
		-- the next bar of the same killer is a new receipt
		KillerLoot.onLifeEvent(koEvent({ barIndex = 2, damageByUserId = { [11] = 80 } }), ctx)
		eq(raiders[byId[11]].pendingCoins, 48, "a new bar pays again")
		-- a new raid starts with an empty book
		KillerLoot.beginRaid()
		KillerLoot.onLifeEvent(event, ctx)
		eq(raiders[byId[11]].pendingCoins, 72, "receipts are raid-scoped")
		-- final loot has its own receipt: one pickup per player per finished killer
		local KL, pickups = loadKillerLoot({ 0.9 })
		local lctx, lby = killerCtx("slasher_town", { 11 })
		KL.beginRaid()
		local fin = koEvent({ kind = "finished", totalDamageByUserId = { [11] = 500 }, lastHit = lby[11] })
		KL.onLifeEvent(fin, lctx)
		KL.onLifeEvent(fin, lctx)
		eq(#pickups, 1, "a replayed finish grants once")
	end)

	test("final loot: top damager rolls epic/legendary, others roll lesser, pickups are owner-reserved", function()
		-- a constant rng makes the rolls order-independent: 0.1 beats both chances, 0.9 beats neither
		local KillerLoot, pickups = loadKillerLoot({ 0.1 })
		local ctx = killerCtx("slasher_town", { 11, 12 })
		KillerLoot.beginRaid()
		local fin = koEvent({
			kind = "finished",
			totalDamageByUserId = { [11] = 900, [12] = 100 },
			damageByUserId = {},
		})
		KillerLoot.onLifeEvent(fin, ctx)
		eq(#pickups, 2, "both contributors get one pickup")
		local byOwner = {}
		for _, pk in pickups do
			byOwner[pk.opts.ownerUserId] = pk
			eq(pk.count, 1, "one item")
			eq(pk.opts.lifetime, knockoutConfig.PickupLifetime, "pickups last 60 s")
		end
		-- user 11 is top: rng 0.1 < 0.25 -> legendary list
		eq(ItemDb.get(byOwner[11].itemId).rarity, "legendary", "top damager gets a legendary on a low roll")
		-- user 12 is not top: rng 0.1 < 0.20 -> upgrade to epic, never legendary
		check(ItemDb.get(byOwner[12].itemId).rarity ~= "legendary", "a lesser contributor never gets a legendary")
		-- high rolls: top gets an epic, others a rare
		local KL2, pickups2 = loadKillerLoot({ 0.9 })
		local ctx2 = killerCtx("slasher_town", { 11, 12 })
		KL2.beginRaid()
		KL2.onLifeEvent(fin, ctx2)
		local rarities = {}
		for _, pk in pickups2 do
			rarities[pk.opts.ownerUserId] = ItemDb.get(pk.itemId).rarity
		end
		eq(rarities[11], "epic", "top damager's guaranteed epic")
		eq(rarities[12], "rare", "other contributors get a rare")
		-- farm flag: three valid last-hit finishes by one player raise killer_farm once
		local KL3, _, flags = loadKillerLoot({ 0.9 })
		local ctx3, by3 = killerCtx("slasher_town", { 11 })
		KL3.beginRaid()
		for i = 1, 4 do
			KL3.onLifeEvent(
				koEvent({ kind = "finished", killerUid = i, totalDamageByUserId = { [11] = 10 }, lastHit = by3[11] }),
				ctx3
			)
		end
		eq(#flags, 1, "killer_farm is raised once")
		eq(flags[1].kind, "killer_farm", "flag kind")
	end)

	test("all three killer_* loot tables use real ItemDb ids of the promised rarities", function()
		local names = { "killer_slasher_town", "killer_forest_cabin", "killer_dust_creek" }
		for _, name in names do
			local t = LootTables[name]
			check(t ~= nil, name .. " exists")
			check(#t.epic > 0 and #t.legendary > 0 and #t.lesser > 0, name .. " has all three lists")
			for _, id in t.epic do
				check(ItemDb.get(id) ~= nil, name .. " epic id exists: " .. id)
				eq(ItemDb.get(id).rarity, "epic", name .. " " .. id)
			end
			for _, id in t.legendary do
				check(ItemDb.get(id) ~= nil, name .. " legendary id exists: " .. id)
				eq(ItemDb.get(id).rarity, "legendary", name .. " " .. id)
			end
			for _, id in t.lesser do
				check(ItemDb.get(id) ~= nil, name .. " lesser id exists: " .. id)
				eq(ItemDb.get(id).rarity, "rare", name .. " " .. id)
			end
			for _, e in t.entries do
				check(e.item == nil or ItemDb.get(e.item) ~= nil, name .. " entry id exists")
			end
		end
		-- every registered map resolves to a table (dust_creek has its own name)
		for _, m in MapList do
			local key = if m.id == "dust_creek" then "killer_dust_creek" else "killer_" .. m.id
			check(LootTables[key] ~= nil, m.id .. " has a killer loot table")
		end
	end)

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.killerCtx = killerCtx
	_ExtractTestCtx.koEvent = koEvent
	_ExtractTestCtx.loadKillerLoot = loadKillerLoot
end
