-- Tests: OT-196 reward taper above a region's band (XP, loot rolls, drops, contracts)
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local Faction = _ExtractTestCtx.Faction
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local MapList = _ExtractTestCtx.MapList
	local RemoteArgs = _ExtractTestCtx.RemoteArgs
	local SHARED = _ExtractTestCtx.SHARED
	local Stash = _ExtractTestCtx.Stash
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	local function ot196Tests()
		local SERVER = GAME .. "/shared/src/server/"
		local mods: { [string]: any } = { Config = Config, MapList = MapList }
		local env = table.clone(buildEnv)
		env.script = {
			Parent = {
				Config = "Config",
				LevelBands = "LevelBands",
				ManifestSchema = "ManifestSchema",
				MapList = "MapList",
			},
		}
		env.require = function(name: string): any
			return mods[name] or error("unexpected require " .. tostring(name))
		end
		env.game = {
			GetService = function()
				return {
					WaitForChild = function()
						return {
							WaitForChild = function(_, key)
								return key
							end,
						}
					end,
				}
			end,
		}
		mods.LevelBands = loadModule(SHARED .. "LevelBands.luau", env)
		mods.ManifestSchema = loadModule(SHARED .. "ManifestSchema.luau", env)
		mods.EnemyLevel = loadModule(SHARED .. "EnemyLevel.luau", env)
		local RT = loadModule(SERVER .. "RewardTaper.luau", env)
		local LootTables = loadModule(SHARED .. "LootTables.luau")
		local starter = mods.LevelBands.bandFor(1) -- 1 to 8
		local function xpFor(level: number): number
			return (level - 1) ^ 2 * 100 -- Stash.level is floor(sqrt(xp / 100)) + 1
		end
		local function near(a: number, b: number, why: string)
			check(math.abs(a - b) < 1e-9, `{why}: expected {b}, got {a}`)
		end
		local function itemChance(t: any): number
			local items, all = 0, 0
			for _, e in t.entries do
				if e.weight > 0 then
					all += e.weight
					if e.item then
						items += e.weight
					end
				end
			end
			return items / all
		end

		test("OT-196 taper: 1 up to d = 2, the enemy_levels.md 6.2 table, the 0.25 floor", function()
			local want = { [-5] = 1, [0] = 1, [2] = 1, [4] = 0.88, [6] = 0.76, [8] = 0.64, [10] = 0.52 }
			want[12], want[14], want[15], want[30] = 0.40, 0.28, 0.25, 0.25
			for d, t in want do
				near(RT.factor(starter.max + d, starter), t, `d = {d}`)
			end
			eq(Stash.level(xpFor(18)), 18, "the xp helper gives level 18")
			near(RT.factor(Stash.level(xpFor(18)), starter), 0.52, "a level-18 player in a starter region")
			for _, bad in { nil, 0, -3, 0 / 0, math.huge, "20" } :: { any } do
				eq(RT.factor(bad, starter), 1, `no taper for level {tostring(bad)}`)
			end
			eq(RT.factor(40, nil), 1, "no band, no taper")
			eq(RT.percent(0.52), 52, "percent")
			eq(RT.percent(0.25), 25, "percent floor")
			-- a region's band: its own, else its tier's, else tier 1
			local m = {
				id = "fixture",
				regions = {
					{ id = "west", origin = { 0, 0, 0 }, size = { 100, 100 } },
					{ id = "east", origin = { 200, 0, 0 }, size = { 100, 100 }, tier = 2 },
				},
			}
			eq(RT.bandAt(m, 0, 0).max, 8, "west is a starter region")
			eq(RT.bandAt(m, 210, 10).max, 16, "east is tier 2")
			eq(RT.bandAt(m, 999, 999).max, 8, "outside every footprint: the default region")
			eq(RT.regionBand({ id = "solo" }, nil).max, 8, "a map without regions is one starter band")
		end)

		test("OT-196 loot rolls: only the empty weight rises; per player, never added", function()
			for name, t in LootTables do
				if type(t) == "table" and type(t.entries) == "table" and itemChance(t) > 0 then
					check(rawequal(RT.lootTable(t, 1), t), name .. ": no taper is the very same table")
					for _, f in { 0.88, 0.52, 0.25 } do
						local lt = RT.lootTable(t, f)
						near(itemChance(lt), itemChance(t) * f, `{name} x{f}: item chance`)
						eq(lt.rolls, t.rolls, name .. ": the roll count never changes")
						local seen = 0
						for _, e in lt.entries do
							if e.item then
								seen += 1
								local same = false
								for _, o in t.entries do
									same = same or rawequal(o, e)
								end
								check(same, `{name}: item entries are the originals`)
							end
						end
						local before = 0
						for _, e in t.entries do
							before += if e.item then 1 else 0
						end
						eq(seen, before, name .. ": no item added or removed")
					end
				end
			end
			-- a table with no empty entry gets one; the original is never written
			local plain =
				{ rolls = 2, entries = { { item = "scrap_metal", weight = 3 }, { item = "cloth", weight = 1 } } }
			local lt = RT.lootTable(plain, 0.5)
			eq(#plain.entries, 2, "original untouched")
			eq(#lt.entries, 3, "an empty entry is added")
			near(itemChance(lt), 0.5, "half the item chance")
			-- a squad: the low player's rolls are the normal table whatever the mate's level
			local low = RT.factor(Stash.level(xpFor(3)), starter)
			local high = RT.factor(Stash.level(xpFor(40)), starter)
			eq(low, 1, "level 3 in band")
			eq(high, 0.25, "level 40 at the floor")
			check(rawequal(RT.lootTable(LootTables.common_room, low), LootTables.common_room), "the mate is unchanged")
			-- killer finish loot: a single grant kept with chance t
			local rolls = { 0.1, 0.6 }
			local i = 0
			local function rng(): number
				i += 1
				return rolls[i]
			end
			check(RT.keep(0.52, rng), "0.1 < 0.52 keeps")
			check(not RT.keep(0.52, rng), "0.6 drops it")
			check(RT.keep(1, rng), "no taper always keeps")
		end)

		test("OT-196 XP from extracted value; item values and salvage yields never taper", function()
			eq(RT.xp(1000, 1), 1000, "in band: full XP")
			eq(RT.xp(1000, 0.52), 520, "d = 10: 52 %")
			eq(RT.xp(333, 0.25), 83, "the floor, rounded")
			eq(RT.xp(0, 0.25), 0, "nothing extracted")
			local scrap = (ItemDb.get("scrap_metal") :: any).value
			RT.lootTable(LootTables.common_room, 0.25)
			RT.contract({ reward = { coins = 10, items = { { id = "scrap_metal", count = 4 } } } }, 0.25, ItemDb)
			eq((ItemDb.get("scrap_metal") :: any).value, scrap, "item values untouched")
			for _, file in { "Salvage.luau", "Inventory.luau", "Faction.luau" } do
				local path = SHARED .. file
				if fs.isFile(path) then
					check(string.find(fs.readFile(path), "RewardTaper", 1, true) == nil, file .. " never tapers")
				end
			end
			local rm = fs.readFile(SERVER .. "RaidManager.luau")
			check(string.find(rm, "profile.xp = xpBefore + RewardTaper.xp(value, taper)", 1, true) ~= nil, "XP")
			check(string.find(rm, "Stash.extract(profile, r.inv.items, value,", 1, true) ~= nil, "value unchanged")
			-- the analytics field rides on either raid_extract contract, only when it applies
			local Events = loadModule(SHARED .. "AnalyticsEvents.luau")
			local base = { map = "slasher_town", seconds = 121, value_bucket = "100_499" }
			local f = table.clone(base)
			f.reward_taper = 52
			check(Events.validate("raid_extract", f) ~= nil, "reward_taper accepted")
			f.exit, f.home = "rift", 1
			check(Events.validate("raid_extract", f) ~= nil, "with the exit kind too")
			f.reward_taper = 100
			check(Events.validate("raid_extract", f) == nil, "100 is not a taper")
			check(Events.validate("raid_extract", base) ~= nil, "the plain event is unchanged")
		end)

		test("OT-196 contracts: their own band, tapered coins, CP and components; gear gated", function()
			local slasher = { scope = { maps = { "slasher_town" } }, reward = {} }
			eq(RT.contractBand(slasher, MapList).max, 8, "a tier-1 map's band")
			eq(RT.contractBand({ scope = { genre = "horror" }, reward = {} }, MapList).min, 1, "by genre")
			eq(RT.contractBand({ levelBand = { 15, 25 }, scope = {}, reward = {} }, MapList).max, 25, "its own")
			local c = {
				id = "t",
				reward = {
					coins = 100,
					cp = 40,
					items = { { id = "scrap_metal", count = 4 }, { id = "sexton_spade", count = 1 } },
				},
			}
			check(rawequal(RT.contract(c, 1), c), "no taper: the contract itself")
			local p = RT.contract(c, 0.52, ItemDb)
			eq(p.reward.coins, 52, "coins")
			eq(p.reward.cp, 21, "CP")
			eq(p.reward.items[1].count, 2, "components")
			eq(p.reward.items[2].count, 1, "gear is paid in full")
			eq(c.reward.coins, 100, "the contract data is never written")
			check(RT.offerAllowed(c, 8 + 14, starter, ItemDb), "14 above: gear still offered")
			check(not RT.offerAllowed(c, 8 + 15, starter, ItemDb), "15 above: gear not offered")
			check(RT.offerAllowed(p, 8 + 15, { min = 1, max = 30 }, ItemDb), "in a higher band it is")
			local noGear = { reward = { coins = 5, items = { { id = "scrap_metal", count = 1 } } } }
			check(RT.offerAllowed(noGear, 60, starter, ItemDb), "other contracts are always offered")
		end)

		test("OT-196 QuestService pays the tapered CP and hides far-outgrown gear contracts", function()
			local Q = loadModule(SHARED .. "Quests/init.luau")
			local pool = loadModule(SHARED .. "Quests/contracts/example.luau")
			local daily
			for _, c in pool.contracts or pool do
				if type(c) == "table" and c.id == "example_daily" then
					daily = c
				end
			end
			check(daily ~= nil, "the example daily")
			local c = table.clone(daily)
			c.scope = { maps = { "slasher_town" } } -- a tier-1 map: band 1 to 8
			c.reward = { coins = 100, cp = 40, items = { { id = "scrap_metal", count = 4 } } }
			local gear = table.clone(c)
			gear.id = "example_gear"
			gear.reward = { coins = 10, items = { { id = "sexton_spade", count = 1 } } }
			local factions: { any } = {}
			for _, file in fs.readDir(SHARED .. "Factions") do
				if string.sub(file, -5) == ".luau" then
					local fac = loadModule(SHARED .. "Factions/" .. file)
					if type(fac) == "table" and fac.id then
						table.insert(factions, fac)
					end
				end
			end
			local deps: { [string]: any } = {
				Config = Config,
				Faction = Faction,
				FactionRegistry = {
					all = function()
						return factions
					end,
					get = function(id: string)
						for _, fac in factions do
							if fac.id == id then
								return fac
							end
						end
						return nil
					end,
				},
				ItemDb = ItemDb,
				MapList = MapList,
				Quests = Q,
				RemoteArgs = RemoteArgs,
				Stash = Stash,
				AntiCheat = {},
				ProfileStore = {},
				Remotes = {},
				RewardTaper = RT,
			}
			local qenv = table.clone(buildEnv)
			qenv.game = env.game
			qenv.script = {
				Parent = {
					AntiCheat = "AntiCheat",
					ProfileStore = "ProfileStore",
					Remotes = "Remotes",
					RewardTaper = "RewardTaper",
				},
			}
			qenv.require = function(key: any): any
				return assert(deps[key], "unexpected require " .. tostring(key))
			end
			local Service = loadModule(SERVER .. "QuestService.luau", qenv)
			Service.setContracts({ c, gear })
			local now = os.time()
			local function claimAt(level: number): any
				local profile = Stash.defaultProfile(Config)
				profile.xp = xpFor(level)
				local block = Q.block(profile)
				local key = Q.offerKey(c, Q.period("daily", now))
				block.active[key] = { acceptedAt = now, progress = 3, state = "ready", shared = false }
				local ok, msg = Service.act(profile, { action = "claim", id = key }, now)
				check(ok, `level {level} claim: {msg}`)
				return profile
			end
			local inBand = claimAt(5)
			local outgrown = claimAt(18)
			eq(inBand.factions.western.cpTotal, 40, "in band: full CP")
			eq(outgrown.factions.western.cpTotal, 21, "d = 10: the tapered CP")
			eq(outgrown.stash.scrap_metal or 0, (Stash.defaultProfile(Config).stash.scrap_metal or 0) + 2, "components")
			local function offered(level: number, id: string): boolean
				local profile = Stash.defaultProfile(Config)
				profile.xp = xpFor(level)
				for _, o in Service.offersFor(profile, now) do
					if o.contract.id == id then
						return true
					end
				end
				return false
			end
			local anyGearOffer = offered(5, "example_gear")
			if anyGearOffer then
				check(offered(22, "example_gear"), "14 above the band: still offered")
				check(not offered(23, "example_gear"), "15 above the band: not offered")
			end
			check(not offered(40, "example_gear"), "never to a level-40 player in a starter band")
		end)

		test("OT-196 wiring: each loot path tapers only the searching or credited player", function()
			local function has(file: string, needle: string)
				check(string.find(fs.readFile(SERVER .. file), needle, 1, true) ~= nil, `{file}: {needle}`)
			end
			has("Containers.luau", "taper.lootTable(lootTable, taper.forPlayer(player, body.Position))")
			has("MobLoot.luau", "local t = taper.forPlayer(owner, at)")
			has("MobLoot.luau", "MobCredit.resolveKill(book(owner), data,")
			has("KillerLoot.luau", "taper.keep(taper.forPlayer(player, event.position)")
			has("QuestService.luau", "local paid = QuestService.taperedContract(profile, contractFor(key))")
			has("QuestService.luau", "taper.offerAllowed(o.contract, level,")
			has("RaidManager.luau", "extractFields.reward_taper = RewardTaper.percent(taper)")
			has("RewardTaper.luau", "return RewardTaper.factor(Stash.level(profile.xp), band)")
		end)
	end
	ot196Tests()
end
