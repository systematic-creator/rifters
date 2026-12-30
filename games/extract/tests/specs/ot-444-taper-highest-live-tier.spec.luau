-- Tests: OT-444 the reward taper stays off on the highest live tier (D64, D142)
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local MapList = _ExtractTestCtx.MapList
	local SHARED = _ExtractTestCtx.SHARED
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	local SERVER = GAME .. "/shared/src/server/"
	-- RewardTaper loaded as the OT-196 spec loads it, with or without MapList beside it
	local function loadTaper(withMapList: boolean): (any, any, any)
		local mods: { [string]: any } = { Config = Config }
		if withMapList then
			mods.MapList = MapList
		end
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
		return loadModule(SERVER .. "RewardTaper.luau", env), mods.LevelBands, mods.EnemyLevel
	end

	local RT, LB, EL = loadTaper(true)
	local tier1 = LB.bandFor(1) -- 1 to 8
	local tier2 = LB.bandFor(2)
	-- A test map list whose highest tier is 2
	local twoTiers = {
		{ id = "low_map", genre = "horror", tier = 1 },
		{ id = "high_map", genre = "western", tier = 2 },
	}
	-- A map with a tier-1 region in the west and no tier in the east (a starter region)
	local manifest = {
		id = "test_map",
		regions = {
			{ id = "west", tier = 1, origin = { 0, 0, 0 }, size = { 100, 100 } },
			{ id = "east", origin = { 200, 0, 0 }, size = { 100, 100 } },
		},
	}

	test("OT-444 on today's MapList every region is on the highest live tier and pays in full", function()
		eq(RT.highestLiveTier(MapList), 1, "every live map is tier 1")
		eq(RT.highestLiveTier(nil), 1, "MapList is the default list")
		for _, m in MapList do
			check(RT.isHighestLiveTier(m.tier or 1), `{m.id} is on the highest live tier`)
		end
		local west = RT.withTier(RT.bandAt(manifest, 0, 0), RT.tierAt(manifest, 0, 0))
		eq(west.tier, 1, "the west region's own tier")
		eq(west.max, tier1.max, "min and max unchanged")
		eq(RT.factor(40, west), 1, "a level 40 player in a tier 1 region: taper 1")
		local east = RT.withTier(RT.bandAt(manifest, 200, 0), RT.tierAt(manifest, 200, 0))
		eq(east.tier, 1, "a region without a tier is tier 1")
		eq(RT.factor(40, east), 1, "and pays in full")
		local default = RT.withTier(RT.regionBand(manifest, nil), RT.regionTier(manifest, nil))
		eq(RT.factor(40, default), 1, "the raid's default region (no position)")
		eq(RT.tierAt(manifest, 999, 999), 1, "outside every footprint: the default region's tier")
		eq(RT.regionTier({ id = "solo" }, nil), 1, "a map without regions is one starter region")
		for gap = 0, 60 do
			eq(RT.factor(tier1.max + gap, west), 1, `every level gap pays in full (gap {gap})`)
		end
	end)

	test("OT-444 a tier 1 contract pays full coins, FP and components", function()
		local c = {
			id = "test_contract",
			scope = { maps = { "slasher_town" } },
			reward = { coins = 100, cp = 40, items = { { id = "scrap_metal", count = 4 } } },
		}
		local band = RT.contractBand(c, MapList)
		eq(band.min, tier1.min, "min unchanged")
		eq(band.max, tier1.max, "max unchanged")
		eq(band.tier, 1, "the band remembers its tier")
		local t = RT.factor(40, band)
		eq(t, 1, "taper 1 for a level 40 player")
		local paid = RT.contract(c, t, ItemDb)
		eq(paid.reward.coins, 100, "full coins")
		eq(paid.reward.cp, 40, "full FP")
		eq(paid.reward.items[1].count, 4, "full components")
		local byGenre = RT.contractBand({ scope = { genre = "horror" }, reward = {} }, MapList)
		eq(byGenre.tier, 1, "a contract scoped by genre")
		eq(RT.factor(40, byGenre), 1, "pays in full too")
		local own = RT.contractBand({ levelBand = { 15, 25 }, scope = { maps = { "slasher_town" } } }, MapList)
		eq(own.min, 15, "its own band: min unchanged")
		eq(own.max, 25, "its own band: max unchanged")
		eq(own.tier, 1, "and the tier of the maps it is done on")
	end)

	test("OT-444 with a higher tier live, lower tiers keep the unchanged taper", function()
		eq(RT.highestLiveTier(twoTiers), 2, "the test map list's highest tier")
		local low = RT.withTier(tier1, 1)
		for gap = 0, 30 do
			local level = tier1.max + gap
			eq(RT.factor(level, low, twoTiers), EL.taper(level - tier1.max), `tier 1, gap {gap}: the formula`)
			eq(RT.factor(level, low, twoTiers), RT.factor(level, tier1), `tier 1, gap {gap}: as before`)
		end
		check(RT.factor(18, low, twoTiers) < 1, "a level 18 player in a tier 1 band is tapered")
		local high = RT.withTier(tier2, 2)
		eq(RT.factor(60, high, twoTiers), 1, "a tier 2 band is not tapered")
		eq(RT.factor(60, RT.withTier(tier2, 3), twoTiers), 1, "a tier above the highest is not tapered")
		local lowContract = RT.contractBand({ scope = { maps = { "low_map" } } }, twoTiers)
		eq(lowContract.tier, 1, "a contract on the tier 1 map")
		eq(RT.factor(18, lowContract, twoTiers), EL.taper(18 - tier1.max), "is tapered by the formula")
		local highContract = RT.contractBand({ scope = { genre = "western" } }, twoTiers)
		eq(highContract.tier, 2, "a contract on the tier 2 map")
		eq(RT.factor(60, highContract, twoTiers), 1, "pays in full")
		check(
			RT.offerAllowed({ reward = { items = { { id = "sexton_spade", count = 1 } } } }, 60, low, ItemDb) == false,
			"gear offers unchanged"
		)
	end)

	test("OT-444 bad input and unknown tiers behave as before", function()
		local nan = 0 / 0
		for _, bad in { nil, nan, 0, -3, math.huge } :: { any } do
			eq(RT.factor(bad, RT.withTier(tier1, 1)), 1, `level {tostring(bad)}: no taper, as before`)
		end
		eq(RT.factor(40, nil), 1, "no band, no taper")
		local before = RT.factor(40, tier1)
		check(before < 1, "a plain band with no tier is still tapered")
		for _, t in { nan, 0, -1, 1.5, "1", math.huge } :: { any } do
			eq(RT.factor(40, { min = tier1.min, max = tier1.max, tier = t }), before, `tier {tostring(t)}: as before`)
		end
		eq(RT.factor(40, RT.withTier(tier1, 1), {}), before, "an empty map list: no highest tier, as before")
		local none = RT.contractBand({ scope = { maps = { "no_such_map" } } }, MapList)
		eq(none.tier, nil, "a contract no listed map can take has no tier")
		eq(RT.factor(40, none), before, "and is tapered as before")
		eq(RT.regionTier({ id = "bad", tier = 1.5 }, nil), nil, "a broken region tier is unknown")
		-- Without MapList beside it (offline harnesses), no tier is the highest live tier
		local bare = loadTaper(false)
		eq(bare.highestLiveTier(nil), nil, "no MapList: no highest tier")
		eq(bare.factor(40, bare.withTier(tier1, 1)), before, "no MapList: tapered as before")
		eq(bare.factor(40, bare.withTier(tier1, 1), MapList), 1, "a passed list still works")
	end)

	test("OT-444 forPlayer gives the band the region's own tier, and the callers are unchanged", function()
		local src = fs.readFile(SERVER .. "RewardTaper.luau")
		local fp = string.match(src, "function RewardTaper%.forPlayer.-\nend") or ""
		check(
			string.find(fp, "RewardTaper.tierAt(raid.manifest, position.X, position.Z)", 1, true) ~= nil,
			"by position"
		)
		check(string.find(fp, "RewardTaper.regionTier(raid.manifest, nil)", 1, true) ~= nil, "default region")
		check(string.find(fp, "band = RewardTaper.withTier(band, tier)", 1, true) ~= nil, "the band remembers it")
		check(string.find(fp, "return RewardTaper.factor(Stash.level(profile.xp), band)", 1, true) ~= nil, "factor")
		local qs = fs.readFile(SERVER .. "QuestService.luau")
		check(
			string.find(qs, "taper.factor(Stash.level(profile.xp or 0), taper.contractBand(c, MapList))", 1, true)
				~= nil,
			"contracts: factor with contractBand's band"
		)
	end)
end
