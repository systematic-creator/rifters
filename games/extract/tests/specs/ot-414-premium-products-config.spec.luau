-- Tests: OT-414, the premium products catalog and config (Game Bible rev 48, section 14):
-- every shipped switch off and every shipped id nil, the Dev/Prod environment by universe id
-- with no fallback, and the id checks that keep a bad or duplicated id from enabling an offer.
-- The ids used here are fake test fixtures, never real products.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local luau = _ExtractTestCtx.luau
	local test = _ExtractTestCtx.test

	print("ot-414 premium products config")

	local SHARED = GAME .. "/shared/src/shared/"
	local SERVER = GAME .. "/shared/src/server/"
	local Catalog = luau.load(fs.readFile(SHARED .. "PremiumCatalog.luau"), { debugName = "PremiumCatalog" })()

	-- PremiumConfig requires the catalog from ReplicatedStorage.Shared; a stub game serves it.
	local folder = {}
	function folder:WaitForChild(name: string): any
		return if name == "Shared" then folder else name
	end
	local Config = luau.load(fs.readFile(SERVER .. "PremiumConfig.luau"), {
		debugName = "PremiumConfig",
		environment = {
			game = {
				GetService = function(_, name: string): any
					assert(name == "ReplicatedStorage", "only ReplicatedStorage")
					return folder
				end,
			},
			require = function(name: any): any
				assert(name == "PremiumCatalog", "only the catalog")
				return Catalog
			end,
			math = math,
			table = table,
			type = type,
			string = string,
			pairs = pairs,
			ipairs = ipairs,
			next = next,
			error = error,
			assert = assert,
		},
	})()

	local DEV = Config.DevUniverseId
	local FAKE_PROD = 987654321 -- a test fixture: Prod has no universe yet

	local keys = {}
	for _, p in Catalog.List do
		table.insert(keys, p.key)
	end

	-- A fully enabled test config with fake ids (1000 + i in Dev, 2000 + i in Prod).
	local function enabled(): any
		local cfg = {
			enabled = true,
			categories = { cosmetic = true, xp_booster = true, resource_booster = true },
			approved = {},
			ids = { dev = {}, prod = {} },
		}
		for i, key in keys do
			cfg.approved[key] = true
			cfg.ids.dev[key] = 1000 + i
			cfg.ids.prod[key] = 2000 + i
		end
		return cfg
	end

	test("ot-414: the catalog is fixed, unique and has no FP booster, kit or random item", function()
		check(table.isfrozen(Catalog) and table.isfrozen(Catalog.List), "the catalog is frozen")
		local seen = {}
		for _, p in Catalog.List do
			check(table.isfrozen(p), p.key .. ": frozen")
			check(seen[p.key] == nil, p.key .. ": unique key")
			seen[p.key] = true
			check(table.find(Catalog.Categories, p.category) ~= nil, p.key .. ": a known category")
			check(table.find(Catalog.Kinds, p.kind) ~= nil, p.key .. ": a known kind")
			check(type(p.name) == "string" and #p.name > 0, p.key .. ": a name")
			eq(p.definitionVersion, 1, p.key .. ": definition version 1")
			eq(Catalog.get(p.key), p, p.key .. ": get by key")
			eq(p.price, nil, p.key .. ": no price in the catalog")
			local lower = string.lower(p.key .. " " .. p.name)
			for _, banned in { "fp", "faction", "kit", "random", "loot", "crate", "box", "mystery" } do
				check(string.find(lower, banned, 1, true) == nil, `{p.key}: not a {banned} product`)
			end
		end
		for _, key in
			{
				"cosmetic_glasswing_beam",
				"cosmetic_patched_wanderer_pack",
				"xp_booster_1",
				"xp_booster_2",
				"xp_booster_3",
				"resource_booster_1",
				"resource_booster_2",
				"resource_booster_3",
			}
		do
			check(seen[key], "in the catalog: " .. key)
		end
		eq(#Catalog.List, 8, "eight products")
		eq(Catalog.get("beam_amber"), nil, "earned faction beams are not premium products")
		eq(Catalog.get(nil), nil, "a nil key is unknown")
	end)

	test("ot-414: every shipped switch is off and every shipped id is nil", function()
		local d = Config.Default
		eq(d.enabled, false, "the global switch is off")
		for _, c in Catalog.Categories do
			eq(d.categories[c], false, "category off: " .. c)
		end
		for _, key in keys do
			eq(d.approved[key], false, "not approved: " .. key)
			eq(d.ids.dev[key], nil, "no Dev id: " .. key)
			eq(d.ids.prod[key], nil, "no Prod id: " .. key)
			eq(Config.isOfferEnabled(key, DEV), false, "off in Dev: " .. key)
		end
		eq(next(d.ids.dev), nil, "the Dev id table is empty")
		eq(next(d.ids.prod), nil, "the Prod id table is empty")
		eq(Config.ProdUniverseId, 0, "no Prod universe yet")
		local placeIds = fs.readFile(SHARED .. "PlaceIds.luau")
		check(
			string.find(placeIds, "DEV_UNIVERSE_ID = " .. tostring(DEV), 1, true) ~= nil,
			"the Dev universe id matches PlaceIds"
		)
		check(string.find(placeIds, "PROD_UNIVERSE_ID = 0", 1, true) ~= nil, "the Prod universe id matches PlaceIds")
		local src = fs.readFile(SERVER .. "PremiumConfig.luau") .. fs.readFile(SHARED .. "PremiumCatalog.luau")
		check(not string.find(src, 'GetService("MarketplaceService")', 1, true), "no MarketplaceService call")
	end)

	test("ot-414: the environment comes from the universe id, never a fallback to Dev", function()
		eq(Config.environment(DEV), "dev", "Dev")
		eq(Config.environment(0), nil, "offline (0)")
		eq(Config.environment(nil), nil, "offline (nil)")
		eq(Config.environment(12345), nil, "an unknown experience")
		eq(Config.environment(-DEV), nil, "a negative id")
		eq(Config.environment(tostring(DEV)), nil, "a string id")
		local cfg = enabled()
		for _, key in keys do
			check(Config.isOfferEnabled(key, DEV, cfg), "enabled in Dev with a full config: " .. key)
			for _, u in { 0, nil, 12345, FAKE_PROD } :: { any } do
				eq(Config.isOfferEnabled(key, u, cfg), false, `{key}: off for universe {tostring(u)}`)
			end
		end
	end)

	test("ot-414: every switch must be on", function()
		local key = "xp_booster_1"
		local cfg = enabled()
		cfg.enabled = false
		eq(Config.isOfferEnabled(key, DEV, cfg), false, "global switch off")
		cfg = enabled()
		cfg.categories.xp_booster = false
		eq(Config.isOfferEnabled(key, DEV, cfg), false, "category off")
		check(Config.isOfferEnabled("cosmetic_glasswing_beam", DEV, cfg), "another category stays on")
		cfg = enabled()
		cfg.approved[key] = nil
		eq(Config.isOfferEnabled(key, DEV, cfg), false, "not approved")
		check(Config.isOfferEnabled("xp_booster_2", DEV, cfg), "another product stays on")
		eq(Config.isOfferEnabled("fp_booster_1", DEV, enabled()), false, "an unknown key")
	end)

	test("ot-414: a bad id disables the offer", function()
		for _, bad in { nil, 0, -5, 1.5, 0 / 0, math.huge, -math.huge, "1001" } :: { any } do
			local cfg = enabled()
			cfg.ids.dev.xp_booster_1 = bad
			eq(Config.isOfferEnabled("xp_booster_1", DEV, cfg), false, "bad id: " .. tostring(bad))
			eq(Config.productKeyForId(bad, DEV, "product", cfg), nil, "no key for bad id " .. tostring(bad))
			check(Config.isOfferEnabled("xp_booster_2", DEV, cfg), "the others stay on: " .. tostring(bad))
		end
	end)

	test("ot-414: duplicated and copied ids disable every conflicting offer", function()
		local cfg = enabled()
		cfg.ids.dev.xp_booster_2 = cfg.ids.dev.xp_booster_1
		eq(Config.isOfferEnabled("xp_booster_1", DEV, cfg), false, "duplicate: the first")
		eq(Config.isOfferEnabled("xp_booster_2", DEV, cfg), false, "duplicate: the second")
		eq(Config.productKeyForId(cfg.ids.dev.xp_booster_1, DEV, "product", cfg), nil, "no key for a duplicate")
		check(Config.isOfferEnabled("xp_booster_3", DEV, cfg), "an unrelated product stays on")
		-- a pass and a product are separate id spaces on Roblox: the same number is no conflict
		cfg = enabled()
		cfg.ids.dev.cosmetic_glasswing_beam = cfg.ids.dev.xp_booster_1
		check(Config.isOfferEnabled("cosmetic_glasswing_beam", DEV, cfg), "a pass with a product's number")
		check(Config.isOfferEnabled("xp_booster_1", DEV, cfg), "the product with a pass's number")
		-- an id copied between Dev and Prod for the same key
		cfg = enabled()
		cfg.ids.prod.resource_booster_1 = cfg.ids.dev.resource_booster_1
		eq(Config.isOfferEnabled("resource_booster_1", DEV, cfg), false, "an id copied from Dev to Prod")
		check(Config.isOfferEnabled("resource_booster_2", DEV, cfg), "the others stay on")
	end)

	test("ot-414: a receipt's id maps back to its key", function()
		local cfg = enabled()
		for i, key in keys do
			local kind = Catalog.get(key).kind
			eq(Config.productKeyForId(1000 + i, DEV, kind, cfg), key, "Dev id -> " .. key)
			eq(Config.productKeyForId(2000 + i, DEV, kind, cfg), nil, "a Prod id is not a Dev product: " .. key)
			eq(
				Config.productKeyForId(1000 + i, DEV, if kind == "pass" then "product" else "pass", cfg),
				nil,
				"wrong kind: " .. key
			)
			eq(Config.productKeyForId(1000 + i, 0, kind, cfg), nil, "offline: " .. key)
			eq(Config.productKeyForId(1000 + i, 12345, kind, cfg), nil, "unknown experience: " .. key)
		end
		eq(Config.productKeyForId(1001, DEV, "pass"), nil, "the shipped config maps no id")
		eq(Config.productKeyForId(999999, DEV, "product", cfg), nil, "an id that is no product")
	end)
end
