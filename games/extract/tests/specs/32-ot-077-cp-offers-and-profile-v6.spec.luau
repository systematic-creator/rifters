-- Tests: OT-077 CP offers and profile v6
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local Cosmetics = _ExtractTestCtx.Cosmetics
	local EconomySim = _ExtractTestCtx.EconomySim
	local FACTIONS_DIR = _ExtractTestCtx.FACTIONS_DIR
	local Faction = _ExtractTestCtx.Faction
	local FactionSchema = _ExtractTestCtx.FactionSchema
	local GAME = _ExtractTestCtx.GAME
	local Inventory = _ExtractTestCtx.Inventory
	local ItemDb = _ExtractTestCtx.ItemDb
	local LootTables = _ExtractTestCtx.LootTables
	local MapList = _ExtractTestCtx.MapList
	local PlaceIds = _ExtractTestCtx.PlaceIds
	local RemoteArgs = _ExtractTestCtx.RemoteArgs
	local SHARED = _ExtractTestCtx.SHARED
	local Shop = _ExtractTestCtx.Shop
	local Stash = _ExtractTestCtx.Stash
	local T0 = _ExtractTestCtx.T0
	local WeaponAffix = _ExtractTestCtx.WeaponAffix
	local Weapons = _ExtractTestCtx.Weapons
	local affixConfig = _ExtractTestCtx.affixConfig
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local factionSchemaEnv = _ExtractTestCtx.factionSchemaEnv
	local factions = _ExtractTestCtx.factions
	local fs = _ExtractTestCtx.fs
	local legacyCoinFaction = _ExtractTestCtx.legacyCoinFaction
	local loadLootSpawner = _ExtractTestCtx.loadLootSpawner
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local stashDeps = _ExtractTestCtx.stashDeps
	local test = _ExtractTestCtx.test

	-- OT-077: CP offers, bound gear and profile v6 -------------------------------------
	do
		local cap = Config.StashItemCap

		local function cpFaction(): any
			local f = loadModule(FACTIONS_DIR .. "/horror.luau")
			f.shop = {
				{ id = "cp_tonic", itemId = "vigil_tonic", cpPrice = 25, tier = 2 },
				{ id = "cp_beam", cosmeticId = "beam_amber", cpPrice = 150, tier = 2 },
				{ id = "cp_spade", itemId = "sexton_spade", cpPrice = 350, tier = 3, rarity = "rare" },
				{
					id = "cp_dagger",
					itemId = "ritual_dagger",
					cpPrice = 1500,
					tier = 5,
					rarity = "epic",
					level = 24,
					prefixes = { "warding" },
				},
			}
			return f
		end

		local function profile(cp: number, total: number): any
			local p = Stash.defaultProfile(Config)
			p.coins = 0
			p.factions.horror = { cp = cp, cpTotal = total, quests = {} }
			p.factions.western = { cp = 4100, cpTotal = 5000, quests = {} }
			return p
		end

		local function validate(f: any): (boolean, { string })
			return FactionSchema.validate(f, ItemDb, MapList, {
				cosmetics = Cosmetics,
				affix = WeaponAffix,
				config = affixConfig,
			})
		end

		-- The real Stash module, with the v6 cosmetic dependency available for this fixture.
		local Save = loadModule(SHARED .. "Stash.luau", {
			script = {
				Parent = {
					Config = "Config",
					ItemDb = "ItemDb",
					Weapons = "Weapons",
					WeaponAffix = "WeaponAffix",
					Cosmetics = "Cosmetics",
				},
			},
			require = function(name: string)
				return if name == "Cosmetics" then Cosmetics else assert(stashDeps[name], name)
			end,
		})

		test("OT-077: schema accepts CP-only offers and rejects crossing currencies or catalogs", function()
			local ok, errors = validate(cpFaction())
			check(ok, table.concat(errors, "; "))
			for _, f in factions do
				local valid, issues = validate(f)
				check(valid, table.concat(issues, "; "))
			end
			for _, edit in
				{
					function(f)
						f.shop[1] = { id = "coin_bandage", itemId = "bandage", price = 50, tier = 1 }
					end,
					function(f)
						f.shop[1].price = 100
					end,
					function(f)
						f.shop[1].cpPrice = 0
					end,
					function(f)
						f.shop[1].cpPrice = 5001
					end,
					function(f)
						f.shop[1].cpPrice = 24.5
					end,
					function(f)
						f.shop[1].cpPrice = 10
					end, -- 5-coin consumable exceeds the 35% resale limit
					function(f)
						f.shop[1].cosmeticId = "beam_amber"
					end,
					function(f)
						f.shop[2].cosmeticId = "beam_moonsilver"
					end,
					function(f)
						f.shop[2].cosmeticId = "missing_color"
					end,
					function(f)
						f.shop[2].level = 2
					end,
					function(f)
						f.shop[3].itemId = "oath_blade"
					end,
					function(f)
						f.shop[3].rarity = "uncommon"
					end,
					function(f)
						f.shop[3].tier = 6
					end,
					function(f)
						f.shop[3].level = 50.5
					end,
					function(f)
						f.shop[4].level = 0
					end,
					function(f)
						f.shop[4].prefixes = { "not_an_affix" }
					end,
					function(f)
						f.shop[4].prefixes = { "keen", "warding" }
					end,
					function(f)
						f.shop[4].prefixes = { "sturdy", "notched" }
						f.shop[4].rarity = "legendary"
					end,
					function(f)
						f.shop[4].prefixes = { [2] = "warding" }
					end,
					function(f)
						f.quests[1].kind = "extract_items"
						f.quests[1].items = { "vigil_tonic" }
					end,
					function(f)
						f.quests[1].kind = "deliver_items"
						f.quests[1].items = { "oath_blade" }
					end,
				}
			do
				local f = cpFaction()
				edit(f)
				check(not validate(f), "invalid CP offer or quest accepted")
			end
			local strictSchema = loadModule(SHARED .. "FactionSchema.luau", factionSchemaEnv)
			strictSchema.RequireCpOnly = true
			for _, f in factions do
				if f.status == "open" then
					local acceptsShop = strictSchema.validate(f, ItemDb, MapList)
					eq(acceptsShop, f.shop[1].price == nil, "strict mode accepts only CP shops: " .. f.id)
				end
			end
			check(
				not strictSchema.validate(legacyCoinFaction(), ItemDb, MapList),
				"strict mode rejects retired coin offers"
			)
			check(
				strictSchema.validate(cpFaction(), ItemDb, MapList, {
					cosmetics = Cosmetics,
					affix = WeaponAffix,
					config = affixConfig,
				}),
				"CP shop is accepted with strict mode on"
			)
		end)

		test("OT-077: purchases enforce rank, faction balance, quantity and capacity atomically", function()
			local f = cpFaction()
			local lowRank = profile(1, 10)
			local ok, reason = Faction.buy(lowRank, f, "cp_tonic", 1, ItemDb, cap, Stash)
			check(not ok and string.find(reason or "", "Needs", 1, true) == 1, "rank is checked first")
			eq(lowRank.factions.horror.cp, 1, "rank failure does not charge")
			local p = profile(49, f.tiers[5].cp)
			ok, reason = Faction.buy(p, f, "cp_tonic", 2, ItemDb, cap, Stash)
			eq(ok, false, "short on horror CP")
			eq(reason, "Not enough contribution points.", "currency error")
			eq(p.factions.horror.cp, 49, "no charge on failure")
			eq(p.stash.vigil_tonic, nil, "no items on failure")
			p.factions.horror.cp = 55
			p.stash.vigil_tonic = cap - 1
			check(not Faction.buy(p, f, "cp_tonic", 2, ItemDb, cap, Stash), "can't charge for a clipped quantity")
			eq(p.factions.horror.cp, 55, "full stash does not charge")
			eq(p.stash.vigil_tonic, cap - 1, "full stash stays the same")
			p.stash.vigil_tonic = nil
			local success, _, receipt = Faction.buy(p, f, "cp_tonic", 2, ItemDb, cap, Stash)
			check(success, "bought without coins")
			eq(receipt.spent, 50, "exact receipt")
			eq(receipt.balance, 5, "authoritative balance")
			eq(p.coins, 0, "no coin payment")
			eq(p.factions.western.cp, 4100, "other CP untouched")
			eq(p.factions.horror.cpTotal, f.tiers[5].cp, "lifetime CP stays put")
			eq(p.stash.vigil_tonic, 2, "exact purchase quantity")
			local view = Faction.view(p, f, T0, ItemDb, MapList, Stash)
			eq(view.tier, 5, "spending can't drop the rank")
			eq(view.offers[3].price, nil, "no coin price")
			eq(view.offers[3].level, WeaponAffix.shopLevel(3, affixConfig), "default level preview")
			eq(view.offers[3].tierName, f.tiers[3].name, "rank label")
			eq(view.offers[1].kind, "consumable", "consumable view")
			eq(view.offers[3].kind, "weapon", "weapon view")
		end)

		test("OT-077: deterministic weapons remain bound through pickup, checkpoint and extract", function()
			local f = cpFaction()
			local p = profile(3000, 4000)
			local ok, _, receipt = Faction.buy(p, f, "cp_dagger", 20, ItemDb, cap, Stash)
			check(ok, "weapon purchase")
			eq(receipt.count, 1, "one weapon per purchase")
			eq(#p.gear, 1, "one item in the stash")
			local g = p.gear[1]
			eq(g.rarity, "epic", "fixed rarity")
			eq(g.level, 24, "fixed level")
			eq(table.concat(g.prefixes, ","), "warding", "fixed prefix")
			eq(g.bound, true, "weapon is bound")
			eq(g.durability, WeaponAffix.stats(g, Weapons, affixConfig).maxDurability, "full durability")
			local sanitized = assert(WeaponAffix.sanitizeInstance(g, ItemDb, Weapons, affixConfig))
			for _, key in { "uid", "id", "rarity", "level", "seed", "bound", "durability" } do
				eq(sanitized[key], g[key], "sanitize keeps " .. key)
			end
			eq(table.concat(sanitized.prefixes, ","), "warding", "sanitize keeps the prefix")
			check(Faction.buy(p, f, "cp_dagger", 1, ItemDb, cap, Stash), "second weapon purchase")
			check(p.gear[2].uid ~= g.uid and p.gear[2].seed ~= g.seed, "fresh identity and seed")
			local full = profile(3000, 4000)
			full.gear = table.create(Stash.MaxGear, g)
			check(not Faction.buy(full, f, "cp_dagger", 1, ItemDb, cap, Stash), "weapon cap")
			eq(full.factions.horror.cp, 3000, "weapon cap does not charge")
			p.loadoutGear = { g.uid }
			check(Stash.beginRaid(p, "forest_cabin", "ot077", 100), "deploy")
			local inRaid = Save.sanitize(p, ItemDb, Config)
			eq(inRaid.raid.gear[1].bound, true, "bound survives deploy save")
			Stash.checkpoint(inRaid, { ritual_dagger = 1 }, 101, inRaid.raid.gear)
			inRaid = Save.sanitize(inRaid, ItemDb, Config)
			Stash.extract(inRaid, { ritual_dagger = 1 }, 0, "forest_cabin", 102, cap, inRaid.raid.gear)
			local returned = assert(Stash.findGear(inRaid.gear, g.uid))
			eq(returned.bound, true, "same bound uid after extract")
			local loot, world = loadLootSpawner()
			local pickup = loot.createPickup(g.id, 1, roblox.Vector3.new(), function() end, { weapons = { returned } })
			local collected = loot.takeWeapons(pickup, 1)[1]
			eq(collected.uid, nil, "pickup doesn't carry the old player's uid")
			eq(collected.bound, true, "actual pickup preserves bound")
			eq(collected.seed, g.seed, "actual pickup preserves seed")
			world:Destroy()
		end)

		test("OT-077: v5 records keep counts, standing, unbound gear and evolution on migration", function()
			local p = profile(220, 600)
			p.version = 5
			p.cosmetics = nil
			p.coins = 137
			p.stash.battery = 7
			p.stats.raids = 9
			p.hub.evolution.state = "active"
			p.hub.evolution.startedAt = 40
			local g = Stash.newGear(p, "ritual_dagger", 1)
			p.gear = { g }
			p.loadoutGear = { g.uid }
			local save = Save.sanitize(p, ItemDb, Config)
			eq(save.version, 10, "migrated to v10")
			eq(save.coins, 137, "coins unchanged")
			eq(save.stash.battery, 7, "items unchanged")
			eq(save.stats.raids, 9, "raid stats unchanged")
			eq(save.factions.horror.cp, 220, "unspent CP unchanged")
			eq(save.factions.horror.cpTotal, 600, "lifetime CP unchanged")
			eq(save.gear[1].uid, g.uid, "legacy dagger unchanged")
			eq(save.gear[1].bound, nil, "old dagger remains sellable")
			eq(save.loadoutGear[1], g.uid, "same loadout")
			eq(save.hub.evolution.state, "active", "same evolution state")
			eq(save.hub.evolution.startedAt, 40, "same evolution timestamp")
			check(next(save.cosmetics.owned) == nil and save.cosmetics.beam == nil, "empty cosmetic defaults")
			save.cosmetics = { owned = { beam_amber = true, beam_ion = 1, removed_beam = true }, beam = "beam_amber" }
			local again = Save.sanitize(save, ItemDb, Config)
			eq(again.cosmetics.owned.beam_amber, true, "known ownership kept")
			eq(again.cosmetics.owned.beam_ion, nil, "invalid ownership dropped")
			eq(again.cosmetics.owned.removed_beam, nil, "unknown id dropped")
			eq(again.cosmetics.beam, "beam_amber", "equipped beam kept")
			save.cosmetics.beam = "beam_ion"
			eq(Save.sanitize(save, ItemDb, Config).cosmetics.beam, nil, "unowned beam cleared")
		end)

		test("OT-077: profile migration preserves and banks knockout checkpoints exactly once", function()
			local record = profile(220, 600)
			record.version = 5
			record.cosmetics = nil
			local oldGear = Stash.newGear(record, "ritual_dagger", 1)
			record.gear = { oldGear }
			record.loadoutGear = { oldGear.uid }
			check(Stash.beginRaid(record, "forest_cabin", "ot077_checkpoint", 100), "deploy legacy record")
			local knockout = Config.Knockout
			record.raid.pendingCoins = knockout.CoinCapPerPlayer + 1
			record.raid.pendingCp = knockout.CpCapPerPlayer + 1
			record.raid.pendingFaction = "horror"

			local upgraded = Save.sanitize(record, ItemDb, Config)
			eq(upgraded.version, 10, "legacy checkpoint migrated")
			eq(upgraded.raid.pendingCoins, knockout.CoinCapPerPlayer, "pending coins capped, not dropped")
			eq(upgraded.raid.pendingCp, knockout.CpCapPerPlayer, "pending CP capped, not dropped")
			eq(upgraded.raid.pendingFaction, "horror", "checkpoint retains its recipient faction")
			check(Stash.recover(upgraded, 120, cap) > 0, "recover the checkpoint")
			eq(upgraded.coins, knockout.CoinCapPerPlayer, "bank coins")
			eq(upgraded.factions.horror.cp, 220 + knockout.CpCapPerPlayer, "bank spendable CP")
			eq(upgraded.factions.horror.cpTotal, 600 + knockout.CpCapPerPlayer, "bank lifetime CP")
			eq(upgraded.factions.western.cp, 4100, "other factions are not credited")
			eq(upgraded.gear[1].uid, oldGear.uid, "gear returned with the same uid")
			eq(upgraded.gear[1].bound, nil, "pre-v6 gear remains unbound")
			eq(Stash.recover(upgraded, 121, cap), 0, "checkpoint consumed")
			eq(upgraded.coins, knockout.CoinCapPerPlayer, "second recovery does not pay")
			eq(upgraded.factions.horror.cp, 220 + knockout.CpCapPerPlayer, "second recovery does not add CP")
		end)

		test("OT-077: actual hub handlers sell only unbound gear and equip only owned beams", function()
			local p, f = profile(4000, 4000), cpFaction()
			f.sellItems = { "ritual_dagger" } -- exercise faction sale, not just the item allowlist
			local handlers, intervals, messages, analytics = {}, {}, {}, {}
			local lastState
			local noop = function() end
			local event = { Connect = noop }
			local fakeShared = {
				WaitForChild = function(_, name)
					return name
				end,
			}
			local modules = {
				Config = Config,
				Cosmetics = Cosmetics,
				Faction = Faction,
				Inventory = Inventory,
				ItemDb = ItemDb,
				MapList = MapList,
				PlaceIds = PlaceIds,
				Shop = Shop,
				Stash = Stash,
				RemoteArgs = RemoteArgs,
				FactionRegistry = {
					all = function()
						return { f }
					end,
					get = function(id)
						return if id == f.id then f else nil
					end,
				},
				AntiCheat = { start = noop, flag = noop },
				Analytics = {
					log = function(_, name, fields)
						analytics[#analytics + 1] = { name, fields }
					end,
					sale = noop,
				},
				Atmosphere = { apply = noop },
				Onboarding = { start = noop },
				ProfileStore = {
					onLoaded = noop,
					beforeRelease = noop,
					start = noop,
					get = function()
						return p
					end,
				},
				Remotes = {
					init = noop,
					on = function(name, interval, handler)
						handlers[name], intervals[name] = handler, interval
					end,
					fire = function(name, _, payload)
						if name == "Message" then
							table.insert(messages, payload)
						end
						if name == "HubState" then
							lastState = payload
						end
					end,
				},
				Teleport = {
					available = function()
						return false
					end,
				},
			}
			local services = {
				Players = { PlayerRemoving = event },
				ReplicatedStorage = {
					WaitForChild = function()
						return fakeShared
					end,
				},
				ServerScriptService = {
					FindFirstChild = function()
						return nil
					end,
				},
				TeleportService = { TeleportInitFailed = event },
				HttpService = {},
			}
			local hub = loadModule(GAME .. "/shared/src/server/HubServer.luau", {
				game = {
					GetService = function(_, name)
						return assert(services[name], name)
					end,
				},
				script = {
					Parent = setmetatable({}, {
						__index = function(_, name)
							return name
						end,
					}),
				},
				require = function(name)
					return assert(modules[name], name)
				end,
				task = { spawn = noop },
				Instance = {
					new = function()
						return { Triggered = event }
					end,
				},
				Enum = { KeyCode = { ButtonX = "ButtonX" } },
			})
			hub.start({ deployBoards = {}, trader = {}, shop = {}, stash = {} })
			local player = {}
			handlers.FactionBuy(player, "horror", "unknown", 1)
			eq(#messages, 0, "unknown offer silently ignored")
			handlers.FactionBuy(player, "horror", "cp_dagger", 10)
			local g = p.gear[1]
			check(g and g.bound, "new gear via real hub remote")
			eq(lastState.gear[1].bound, true, "owner view carries bound")
			eq(lastState.gear[1].value, 0, "owner view shows no trader payout")
			eq(analytics[1][1], "shop_buy", "analytics event name")
			eq(analytics[1][2].cpSpent, 1500, "receipt for one weapon")
			eq(analytics[1][2].cpBalance, 2500, "balance after purchase")
			handlers.Sell(player, g.uid, 1)
			eq(messages[#messages], "Bound to you.", "trader rejection")
			handlers.FactionSell(player, "horror", g.uid, 1)
			eq(messages[#messages], "Bound to you.", "faction rejection")
			handlers.Sell(player, g.id, 1)
			handlers.FactionSell(player, "horror", g.id, 1)
			eq(#p.gear, 1, "catalog id can't bypass the bound check")
			eq(p.coins, 0, "no coins paid")
			eq(p.factions.horror.cp, 2500, "no CP paid")
			local ordinary = Stash.newGear(p, g.id, 1)
			table.insert(p.gear, ordinary)
			local coins, cp = Faction.sell(p, f, g.uid, 1, ItemDb, Stash)
			eq(coins + cp, 0, "pure faction sale also rejects the bound uid")
			handlers.FactionSell(player, "horror", g.id, 1)
			eq(#p.gear, 1, "catalog sale chooses only an unbound instance")
			eq(p.gear[1].uid, g.uid, "bound weapon still present")
			check(p.coins > 0, "v5 weapon is still sellable")
			ordinary = Stash.newGear(p, g.id, 1)
			table.insert(p.gear, ordinary)
			handlers.Sell(player, g.id, 1)
			eq(#p.gear, 1, "trader also sells only unbound from a mixed stash")
			eq(p.gear[1].uid, g.uid, "trader also keeps the bound instance")
			eq(intervals.CosmeticEquip, intervals.FactionBuy, "equip shares the buy rate limit")
			handlers.CosmeticEquip(player, "beam_amber")
			eq(p.cosmetics.beam, nil, "unowned equip silently ignored")
			local before = p.factions.horror.cp
			handlers.FactionBuy(player, "horror", "cp_beam", 20)
			eq(p.factions.horror.cp, before - 150, "one cosmetic charged")
			handlers.FactionBuy(player, "horror", "cp_beam", 1)
			eq(p.factions.horror.cp, before - 150, "duplicate refused without charge")
			eq(lastState.factions[1].offers[2].owned, true, "owning the color appears in state")
			handlers.CosmeticEquip(player, "beam_amber")
			eq(p.cosmetics.beam, "beam_amber", "equipped an owned beam")
			handlers.CosmeticEquip(player, "", "extra")
			eq(p.cosmetics.beam, "beam_amber", "extra arguments ignored")
			handlers.CosmeticEquip(player, "beam_ion")
			eq(p.cosmetics.beam, "beam_amber", "unowned input does not replace equipped")
			handlers.CosmeticEquip(player, "")
			eq(p.cosmetics.beam, nil, "empty clears")
		end)

		test("OT-077: the CP analytics payload is separately validated", function()
			local Events = loadModule(SHARED .. "AnalyticsEvents.luau")
			local fields = {
				vendor = "horror",
				product = "faction_item",
				quantity = 1,
				coins = 0,
				balance = 10,
				cpSpent = 150,
				cpBalance = 0,
			}
			local valid = assert(Events.validate("shop_buy", fields))
			eq(valid.cpSpent, 150, "spend accepted")
			eq(valid.cpBalance, 0, "zero remaining is valid")
			local bad = table.clone(fields)
			bad.cpBalance = nil
			eq(Events.validate("shop_buy", bad), nil, "partial CP receipt rejected")
			bad = table.clone(fields)
			bad.vendor = "trader"
			eq(Events.validate("shop_buy", bad), nil, "a trader cannot charge faction CP")
			bad = table.clone(fields)
			bad.coins = 1
			eq(Events.validate("shop_buy", bad), nil, "CP-only")
			check(Events.validate("shop_buy", Events.catalogue.shop_buy.sample), "legacy coin sample is unchanged")
		end)

		test("OT-077: the Roblox analytics sink receives CP amount and ending balance, not coins", function()
			local Events = loadModule(SHARED .. "AnalyticsEvents.luau")
			local sent = {}
			local sharedFolder = {
				WaitForChild = function(_, name)
					return name
				end,
			}
			local services = {
				ReplicatedStorage = {
					WaitForChild = function()
						return sharedFolder
					end,
				},
				RunService = {
					IsStudio = function()
						return false
					end,
				},
				AnalyticsService = {
					LogEconomyEvent = function(_, ...)
						table.insert(sent, table.pack(...))
					end,
				},
			}
			local sink = loadModule(GAME .. "/shared/src/server/Analytics.luau", {
				game = {
					GetService = function(_, name)
						return assert(services[name], name)
					end,
				},
				Enum = roblox.Enum,
				require = function(name)
					eq(name, "AnalyticsEvents", "real validator")
					return Events
				end,
				task = {
					defer = function(fn)
						fn()
					end,
				},
			})
			local buyer = { Parent = true }
			sink.log(buyer, "shop_buy", {
				vendor = "horror",
				product = "faction_item",
				quantity = 2,
				coins = 0,
				balance = 717,
				cpSpent = 50,
				cpBalance = 5,
			})
			eq(#sent, 1, "CP purchase is sent")
			eq(sent[1][2], roblox.Enum.AnalyticsEconomyFlowType.Sink, "currency sink")
			eq(sent[1][3], "CP", "correct dashboard currency")
			eq(sent[1][4], 50, "actual CP spent")
			eq(sent[1][5], 5, "remaining CP, not the coin balance")
			eq(sent[1][8][roblox.Enum.AnalyticsCustomFieldKeys.CustomField01.Name], "horror", "faction dimension")
			sink.log(buyer, "shop_buy", Events.catalogue.shop_buy.sample)
			eq(sent[2][3], "Coins", "legacy purchases still report coins")
			eq(sent[2][4], 30, "legacy coin price unchanged")
			eq(sent[2][5], 42, "legacy coin balance unchanged")
		end)

		test("OT-077: no faction-exclusive item is sourced by loot tables or quests", function()
			local function scanIds(data: any, label: string)
				if type(data) == "string" then
					local item = ItemDb.get(data)
					check(not item or not item.exclusiveTo, label .. " includes exclusive item " .. data)
				elseif type(data) == "table" then
					for key, value in data do
						scanIds(key, label)
						scanIds(value, label)
					end
				end
			end
			scanIds(LootTables, "world and killer loot")
			scanIds(loadModule(SHARED .. "EvolutionLoot.luau"), "Convergence loot")
			for _, id in fs.readDir(GAME .. "/places/maps") do
				local mapDir = GAME .. "/places/maps/" .. id
				local file = mapDir .. "/src/map/Manifest.luau"
				if fs.isDir(mapDir) and fs.isFile(file) then
					local m = loadModule(file)
					scanIds(m.lootTableOverrides, id .. " world loot")
					scanIds(m.killerLootTable or m.killerLoot or m.finalLoot, id .. " killer final loot")
				end
			end
			for _, file in fs.readDir(SHARED .. "Mobs/") do
				if string.sub(file, -5) == ".luau" then
					scanIds(loadModule(SHARED .. "Mobs/" .. file).loot, file .. " mob loot")
				end
			end
			for _, f in factions do
				for _, quest in f.quests do
					scanIds(quest.items, f.id .. " quest " .. quest.id)
					scanIds(quest.rewards.items, f.id .. " quest reward " .. quest.id)
				end
			end
			-- The ordinary Ritual Dagger is intentionally lootable. Only the authored
			-- Warding CP purchase is bound; it doesn't remove the existing loot entry.
			check(not ItemDb.get("ritual_dagger").exclusiveTo, "Ritual Dagger loot exception")
		end)

		test("OT-077: the economy sim tolerates every CP offer without changing legacy costs", function()
			local Sim = EconomySim
			local data = Sim.load()
			local f = cpFaction()
			for _, offer in f.shop do
				eq((Sim.offerPrice(data, offer)), 0, offer.id .. " costs no coins")
			end
			for _, offer in legacyCoinFaction().shop do
				eq((Sim.offerPrice(data, offer, true)), offer.price, offer.id .. " keeps its coin price")
			end
			data.open = { f }
			local rows = Sim.roundTrips(data)
			eq(rows[#rows].sellCoins, 0, "bound weapon cannot be sold")
			eq(rows[#rows - 2].sellCoins, 0, "cosmetic cannot be sold")
		end)
	end
end
