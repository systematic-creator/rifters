-- Tests: OT-069 weapon rolls
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local LootTables = _ExtractTestCtx.LootTables
	local SHARED = _ExtractTestCtx.SHARED
	local Weapons = _ExtractTestCtx.Weapons
	local Weighted = _ExtractTestCtx.Weighted
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local stashDeps = _ExtractTestCtx.stashDeps
	local test = _ExtractTestCtx.test
	local validManifest = _ExtractTestCtx.validManifest
	local validateManifest = _ExtractTestCtx.validateManifest

	-- OT-069: weapon rolls in loot pickups -----------------------------------------------------

	-- LootSpawner with a fake prompt (Lune has no ProximityPrompt events) and a seeded Random.
	local function loadLootSpawner(): (any, any)
		local world = roblox.Instance.new("Folder")
		local shared = {
			Config = Config,
			ItemDb = ItemDb,
			LootModels = loadModule(SHARED .. "LootModels.luau"),
			LootTables = LootTables,
			PropBuilder = loadModule(SHARED .. "PropBuilder.luau", buildEnv),
			WeaponAffix = stashDeps.WeaponAffix,
			Weapons = Weapons,
			Weighted = Weighted,
		}
		local env = table.clone(buildEnv)
		env.workspace = world
		env.os = os
		env.setmetatable = setmetatable
		env.warn = function() end
		env.game = {
			GetService = function(_, name: string)
				if name == "Debris" then
					return { AddItem = function() end }
				end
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
		env.require = function(name: string)
			return shared[name] or error("LootSpawner requires an unknown module " .. tostring(name))
		end
		env.Random = {
			new = function()
				local state = 12345
				local function nextUnit(): number
					state = (state * 48271) % 2147483647
					return state / 2147483647
				end
				return {
					NextNumber = function()
						return nextUnit()
					end,
					NextInteger = function(_, lo: number, hi: number)
						return lo + math.floor(nextUnit() * (hi - lo + 1))
					end,
				}
			end,
		}
		local realInstance = roblox.Instance
		env.Instance = {
			new = function(class: string)
				if class == "ProximityPrompt" then
					return { Triggered = { Connect = function() end } }
				end
				return realInstance.new(class)
			end,
		}
		return loadModule(GAME .. "/shared/src/server/LootSpawner.luau", env), world
	end

	test("weapon rolls: a seeded Slasher Town world Fire Axe is rare or better at level 5-13", function()
		local Affix = stashDeps.WeaponAffix
		local order = { common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5 }
		for seed = 1, 400 do
			local axe =
				Affix.rollWeapon("fire_axe", "world", "slasher_town", nil, seed, Config.WeaponAffix, ItemDb, Weapons)
			check(order[axe.rarity] >= order.rare, `seed {seed}: {axe.rarity} is at least rare`)
			check(axe.level >= 5 and axe.level <= 13, `seed {seed}: level {axe.level} in 5-13`)
			check(axe.seed == seed, "the seed is kept")
		end
	end)

	test("weapon rolls: killer loot is level 15-25 and mob loot at most uncommon in the low band", function()
		local Affix = stashDeps.WeaponAffix
		local order = { common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5 }
		for seed = 1, 400 do
			local k =
				Affix.rollWeapon("machete", "killer", "slasher_town", 5, seed, Config.WeaponAffix, ItemDb, Weapons)
			check(k.level >= 15 and k.level <= 25, `killer seed {seed}: level {k.level} in 15-25`)
			local m = Affix.rollWeapon("machete", "mob", "slasher_town", 5, seed, Config.WeaponAffix, ItemDb, Weapons)
			check(order[m.rarity] <= order.uncommon, `mob seed {seed}: {m.rarity} at most uncommon`)
			check(m.level >= 5 and m.level <= 8, `mob seed {seed}: level {m.level} in 5-8`)
		end
	end)

	test("weapon rolls: the same seed gives the same weapon", function()
		local LootSpawner, world = loadLootSpawner()
		for _, seed in { 1, 77, 123456, 2147483646 } do
			local a = LootSpawner.rollWeapon("fire_axe", "world", "dust_creek", nil, seed)
			local b = LootSpawner.rollWeapon("fire_axe", "world", "dust_creek", nil, seed)
			eq(a.rarity, b.rarity, "rarity")
			eq(a.level, b.level, "level")
			eq(table.concat(a.prefixes, ","), table.concat(b.prefixes, ","), "prefixes")
			eq(a.durability, b.durability, "durability")
		end
		world:Destroy()
	end)

	test("weapon rolls: map loot rolls each weapon into its own pickup; stackables stay counts", function()
		local LootSpawner, world = loadLootSpawner()
		local markers = {}
		for i = 1, 3 do
			-- Lune parts have no Position: a marker is only read for Position and LootTable
			table.insert(markers, {
				Position = roblox.Vector3.new(i * 10, 0, 0),
				GetAttribute = function()
					return nil
				end,
			})
		end
		local manifest = {
			id = "slasher_town",
			lootLevel = 5,
			defaultLootTable = "fixture",
			lootTableOverrides = {
				fixture = {
					rolls = 2,
					entries = {
						{ item = "fire_axe", weight = 1, min = 1, max = 1 },
						{ item = "battery", weight = 1, min = 3, max = 3 },
					},
				},
			},
		}
		local made = LootSpawner.spawnAll(markers, manifest, function() end)
		check(made > 0, "pickups made")
		local axes, batteries = 0, 0
		local order = { common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5 }
		for _, p in (world :: any).Loot:GetChildren() do
			local id = p:GetAttribute("ItemId")
			if id == "fire_axe" then
				axes += 1
				eq(p:GetAttribute("Count"), 1, "one weapon per pickup")
				eq(LootSpawner.weaponCount(p), 1, "the pickup holds its instance")
				local level = p:GetAttribute("Level")
				check(level >= 5 and level <= 13, "display level in the world band")
				check(order[p:GetAttribute("Rarity")] >= order.rare, "display rarity at least the catalog's")
				local taken = LootSpawner.takeWeapons(p, 5)
				eq(#taken, 1, "only what it holds")
				eq(taken[1].uid, nil, "no uid until a profile issues one")
				eq(taken[1].level, level, "the shown level is the instance's")
				eq(#LootSpawner.takeWeapons(p, 1), 0, "taken once")
			elseif id == "battery" then
				batteries += 1
				eq(LootSpawner.weaponCount(p), 0, "a battery holds no instance")
				eq(p:GetAttribute("Rarity"), nil, "no weapon attributes on a battery")
				check(p:GetAttribute("Count") >= 1, "still a count")
			end
		end
		check(axes + batteries == made, "every pickup is an axe or batteries")
		check(axes > 0 and batteries > 0, "the seeded fixture makes both")
		world:Destroy()
	end)

	test("weapon rolls: a pickup without an instance never rolls; a dropped instance is kept", function()
		local LootSpawner, world = loadLootSpawner()
		local plain = LootSpawner.createPickup("fire_axe", 2, roblox.Vector3.new(0, 0, 0), function() end)
		eq(plain:GetAttribute("Count"), 2, "two plain weapons")
		for _, weapon in LootSpawner.takeWeapons(plain, 2) do
			eq(weapon.rarity, "rare", "catalog rarity")
			eq(weapon.level, 1, "level 1")
			eq(#weapon.prefixes, 0, "no prefixes")
			eq(weapon.seed, 0, "not a roll")
		end
		local rolled = LootSpawner.rollWeapon("fire_axe", "killer", "slasher_town", nil, 99)
		rolled.uid = "g_00ab"
		local p = LootSpawner.createPickup(
			"fire_axe",
			1,
			roblox.Vector3.new(0, 0, 0),
			function() end,
			{ weapons = { rolled } }
		)
		local back = LootSpawner.takeWeapons(p, 1)[1]
		eq(back.level, rolled.level, "same level")
		eq(back.rarity, rolled.rarity, "same rarity")
		eq(table.concat(back.prefixes, ","), table.concat(rolled.prefixes, ","), "same prefixes")
		eq(back.uid, nil, "the old uid does not travel")
		eq(
			LootSpawner.createPickup(
				"fire_axe",
				1,
				roblox.Vector3.new(),
				function() end,
				{ weapons = { { id = "machete" } } }
			),
			nil,
			"a mismatched instance makes no pickup"
		)
		world:Destroy()
	end)

	test("weapon rolls: RaidManager moves instances between pickups and raid gear", function()
		local raid = fs.readFile(GAME .. "/shared/src/server/RaidManager.luau")
		check(
			string.find(raid, "LootSpawner.takeWeapons(pickup, added)", 1, true) ~= nil,
			"takes exactly what was added"
		)
		check(string.find(raid, "inst.uid = Stash.newUid(profile)", 1, true) ~= nil, "a fresh uid from the profile")
		check(string.find(raid, "table.insert(raid.gear, inst)", 1, true) ~= nil, "into the raid's gear")
		check(string.find(raid, "{ weapons = dropped }", 1, true) ~= nil, "a drop carries its instance")
		check(string.find(raid, "gear = {},", 1, true) ~= nil, "a direct-join raid has gear")
	end)

	test("weapon rolls: manifest lootLevel is optional and a whole number 1-50", function()
		for _, row in
			{ { nil, true }, { 1, true }, { 50, true }, { 0, false }, { 51, false }, { 2.5, false }, { "5", false } }
		do
			local m = validManifest()
			m.lootLevel = row[1]
			local _, problems = validateManifest(m)
			local mentions = string.find(table.concat(problems or {}, ";"), "lootLevel", 1, true) ~= nil
			eq(not mentions, row[2], `lootLevel {row[1]}`)
		end
	end)

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.loadLootSpawner = loadLootSpawner
end
