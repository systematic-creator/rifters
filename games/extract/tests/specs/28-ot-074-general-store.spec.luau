-- Tests: OT-074 general store
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local HubLayout = _ExtractTestCtx.HubLayout
	local ItemDb = _ExtractTestCtx.ItemDb
	local SHARED = _ExtractTestCtx.SHARED
	local Shop = _ExtractTestCtx.Shop
	local Stash = _ExtractTestCtx.Stash
	local Weapons = _ExtractTestCtx.Weapons
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local stashDeps = _ExtractTestCtx.stashDeps
	local test = _ExtractTestCtx.test

	-- OT-074: General Store ---------------------------------------------------------------
	test("General Store: sections, prices and level-1 weapon instances", function()
		local expected = {
			buy_battery = 40,
			buy_bandage = 30,
			buy_canned_food = 30,
			buy_medkit = 120,
			buy_crowbar = 110,
			buy_nail_bat = 180,
			buy_machete = 240,
			buy_fire_axe = 460,
			backpack_upgrade = 2000,
		}
		local offerIds = {}
		local sections = { supplies = true, gear = true, bags = true }
		local profile = Stash.defaultProfile(Config)
		local offerCount = 0
		for _, offer in Shop do
			offerCount += 1
			check(string.match(offer.id, "^[a-z][a-z0-9_]*$") ~= nil, offer.id .. ": snake_case")
			check(not offerIds[offer.id], offer.id .. ": duplicate id")
			offerIds[offer.id] = true
			eq(expected[offer.id], offer.price, offer.id .. ": price")
			check(sections[offer.section], offer.id .. ": section")
			check(offer.cpPrice == nil, offer.id .. ": no CP price")
			if offer.kind == "item" then
				local item = ItemDb.get(offer.itemId)
				check(item ~= nil and item.exclusiveTo == nil, offer.id .. ": general item")
				check(offer.price > item.value, offer.id .. ": above trader value")
				if item.category == "weapon" then
					check(offer.tier == 1, offer.id .. ": level-1 tier")
					check(offer.price >= item.value * 2, offer.id .. ": weapon price premium")
					eq(Stash.shopPrice(offer.price, 1, Config), offer.price, offer.id .. ": level-1 price")
					local gear, charged = Stash.shopGear(profile, offer.itemId, offer.price, 1, Config)
					eq(charged, offer.price, offer.id .. ": charged price")
					eq(gear.rarity, item.rarity, offer.id .. ": catalog rarity")
					eq(gear.level, 1, offer.id .. ": level")
					eq(#gear.prefixes, 0, offer.id .. ": no prefixes")
					local stats = stashDeps.WeaponAffix.stats(gear, Weapons, Config.WeaponAffix)
					eq(gear.durability, stats.maxDurability, offer.id .. ": full durability")
				else
					-- Every supply can be bought and sold back, but never for a profit.
					check(offer.price - item.value > 0, offer.id .. ": buying then selling loses coins")
				end
			else
				eq(offer.kind, "backpack", offer.id .. ": bag kind")
			end
		end
		for id in expected do
			check(offerIds[id], id .. ": missing offer")
		end
		eq(offerCount, 9, "exact offer count")
	end)

	test("OT-075 General Store: neutral storefront, Hollis clerk and prompt counter", function()
		local FactionBooths = loadModule(GAME .. "/places/hub/src/server/FactionBooths.luau", buildEnv)
		local GeneralStore = loadModule(GAME .. "/places/hub/src/server/GeneralStore.luau", {
			Instance = roblox.Instance,
			Vector3 = roblox.Vector3,
			CFrame = roblox.CFrame,
			Color3 = roblox.Color3,
			Enum = roblox.Enum,
			UDim = roblox.UDim,
			UDim2 = roblox.UDim2,
			math = math,
			table = table,
			type = type,
			script = {
				Parent = {
					WaitForChild = function(_, _name: string)
						return FactionBooths
					end,
				},
			},
			require = function(_module: any)
				return FactionBooths
			end,
		})
		local root = roblox.Instance.new("Folder")
		local counter = GeneralStore.build(root)
		check(counter:IsA("BasePart"), "world.shop is a BasePart")
		eq(counter.Name, "Counter", "prompt counter name")
		local signLabel = root:FindFirstChild("GeneralStoreSign", true):FindFirstChildWhichIsA("TextLabel", true)
		check(signLabel ~= nil, "general store sign exists")
		eq(signLabel.Text, "GENERAL STORE", "sign text")
		local clerk = root:FindFirstChild("NPC_Hollis (Store Clerk)", true)
		check(clerk ~= nil, "Hollis clerk exists")
		check(clerk:FindFirstChildWhichIsA("Light", true) == nil, "Hollis has no light")
		local parts = 0
		for _, descendant in root:GetDescendants() do
			if descendant:IsA("BasePart") then
				parts += 1
				check(descendant.Anchored, descendant.Name .. " anchored")
			end
		end
		check(parts <= 45, "storefront stays within the 45-part budget")
		local store = HubLayout.Structures[10]
		eq(store.name, "ShopStall", "shop structure name")
		eq(store.x, 0, "shop x")
		eq(store.z, -21, "shop z")
		eq(store.hx, 8, "shop half-width")
		eq(store.hz, 4, "shop half-depth")
		local beaconDistance = math.sqrt((store.x - HubLayout.Beacon.x) ^ 2 + (store.z - HubLayout.Beacon.z) ^ 2)
		check(beaconDistance > store.hx + HubLayout.Beacon.radius + HubLayout.Beacon.clearance, "Beacon clearance")
		check(
			store.z - store.hz > HubLayout.Beacon.z + HubLayout.Beacon.radius + HubLayout.Beacon.clearance,
			"store stays south of Beacon"
		)
		check(
			math.sqrt(store.x ^ 2 + store.z ^ 2) + math.max(store.hx, store.hz) < HubLayout.Plaza.radius,
			"store stays on plaza"
		)
		local hubWorld = fs.readFile(GAME .. "/places/hub/src/server/HubWorld.luau")
		check(string.find(hubWorld, "GeneralStore.build(root)", 1, true) ~= nil, "HubWorld builds GeneralStore")
		root:Destroy()
	end)

	test("OT-060 killer knockout analytics: stages are bounded and finishes are credited once", function()
		local Events = loadModule(SHARED .. "AnalyticsEvents.luau")
		local sample = { map = "dust_creek", killer = "trapper", stage = 1 }
		check(Events.catalogue.killer_knockout ~= nil, "knockout event is registered")
		check(Events.validate("killer_knockout", sample) ~= nil, "valid knockout sample")
		check(
			Events.validate("killer_knockout", { map = sample.map, killer = sample.killer, stage = 0 }) == nil,
			"stage zero rejected"
		)
		check(
			Events.validate("killer_knockout", { map = sample.map, killer = sample.killer, stage = 4 }) == nil,
			"stage four rejected"
		)
		check(
			Events.validate(
				"killer_knockout",
				{ map = sample.map, killer = sample.killer, stage = 1, note = "free text" }
			) == nil,
			"extra knockout field rejected"
		)
		check(
			Events.validate("killer_drive_off", { map = sample.map, killer = sample.killer, stage = 1 }) == nil,
			"extra finish field rejected"
		)
		local raid = fs.readFile(GAME .. "/shared/src/server/RaidManager.luau")
		local finish = string.find(raid, "swing.result.finished", 1, true)
		local retreat = string.find(raid, "swing.result.retreated", 1, true)
		local knockout = string.find(raid, "swing.result.knockedOut", 1, true)
		local driveOff = string.find(raid, 'Analytics.log(player, "killer_drive_off"', 1, true)
		local knockoutLog = string.find(raid, 'Analytics.log(player, "killer_knockout"', 1, true)
		check(
			finish and retreat and driveOff and finish < retreat and retreat < driveOff,
			"finish logs only a valid drive-off"
		)
		check(knockout and knockoutLog and knockout < knockoutLog, "knockout logs its stage")
		local _, bumps = string.gsub(raid, "driveOffs %+= 1", "")
		eq(bumps, 1, "one drive-off writer")
	end)
end
