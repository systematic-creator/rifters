-- Tests: weapon affixes
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local SHARED = _ExtractTestCtx.SHARED
	local Sounds = _ExtractTestCtx.Sounds
	local Weapons = _ExtractTestCtx.Weapons
	local archetypes = _ExtractTestCtx.archetypes
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local seeded = _ExtractTestCtx.seeded
	local test = _ExtractTestCtx.test

	print("weapon affixes")

	local WeaponAffix = loadModule(SHARED .. "WeaponAffix.luau", {
		math = math,
		table = table,
		type = type,
		string = string,
	})
	local affixConfig = Config.WeaponAffix

	local AFFIX_KEYS = {
		RarityMult = true,
		LevelBonusPerLevel = 0.02,
		MinLevel = 1,
		MaxLevel = 50,
		MaxWeaponDamage = 110,
		MinHitsPerBar = 5,
		MaxInstanceTotalDamage = 899,
		MinSwingTime = 0.55,
		PrefixChance = true,
		ShopLevelByTier = true,
		DefaultLootLevel = true,
		MobLevelExtra = 3,
		WorldLevelExtra = 8,
		KillerLevelPad = 10,
		KillerLevelExtra = 20,
		ConvergenceLevelMin = 40,
		ConvergenceLevelMax = 50,
		KeenSwingMult = 0.85,
		HeavyStunMult = 1.40,
		SturdyDurabilityMult = 1.25,
		NotchedDurabilityMult = 1.15,
		HexedKillerDamageMult = 1.12,
		SearingDamage = 8,
		SearingSeconds = 3,
		WardingSlowFactor = 0.80,
		WardingSeconds = 2,
		SilentNoise = 12,
		LuminousRadius = 10,
		SwiftWalk = 1.5,
		SwiftSprint = 1.5,
		SwiftWalkCap = 14,
		SwiftSprintCap = 22,
		AssayValueMult = 1.25,
		GildedValueMult = 1.20,
		WorldUpgradeStay = 0.80,
		WorldUpgradePlus1 = 0.18,
		KillerUpgradeStay = 0.50,
		KillerUpgradePlus1 = 0.35,
		ConvergenceEpicUpgrade = 0.50,
	}

	local function inst(overrides: { [string]: any }?): any
		local i = {
			uid = "g_test1",
			id = "fire_axe",
			rarity = "rare",
			level = 1,
			prefixes = {},
			seed = 0,
			durability = 8,
		}
		for k, v in overrides or {} do
			i[k] = v
		end
		return i
	end

	-- Hits to empty a bar, matching Combat: first hit has no regen, then regen over
	-- interval = max(swingTime, KillerHitInvulnerability) between hits.
	local function hitsToEmpty(damage: number, swingTime: number, health: number, regen: number, invuln: number): number
		local interval = math.max(swingTime, invuln)
		local hp = health
		for n = 1, 500 do
			hp -= damage
			if hp <= 0 then
				return n
			end
			hp += regen * interval
		end
		error("bar never emptied")
	end

	test("Config.WeaponAffix has the exact D33 keys", function()
		eq(affixConfig.MaxWeaponDamage, 110, "MaxWeaponDamage")
		eq(affixConfig.MinHitsPerBar, 5, "MinHitsPerBar")
		eq(affixConfig.MaxInstanceTotalDamage, 899, "MaxInstanceTotalDamage")
		eq(affixConfig.LevelBonusPerLevel, 0.02, "LevelBonusPerLevel")
		local expectedCount = 0
		for key, value in AFFIX_KEYS do
			expectedCount += 1
			check(affixConfig[key] ~= nil, "missing WeaponAffix key " .. key)
			if value ~= true then
				eq(affixConfig[key], value, key)
			end
		end
		local actualCount = 0
		for key in affixConfig do
			actualCount += 1
			check(AFFIX_KEYS[key] ~= nil, "unexpected WeaponAffix key " .. tostring(key))
		end
		eq(actualCount, expectedCount, "no missing or extra WeaponAffix keys")
		eq(affixConfig.RarityMult.common, 1.00, "common mult")
		eq(affixConfig.RarityMult.uncommon, 1.15, "uncommon mult")
		eq(affixConfig.RarityMult.rare, 1.30, "rare mult")
		eq(affixConfig.RarityMult.epic, 1.50, "epic mult")
		eq(affixConfig.RarityMult.legendary, 1.75, "legendary mult")
		eq(affixConfig.PrefixChance.common, 0, "common prefixes")
		eq(affixConfig.PrefixChance.uncommon, 0.20, "uncommon prefix chance")
		eq(affixConfig.PrefixChance.rare, 0.60, "rare prefix chance")
		eq(affixConfig.PrefixChance.epic, 1, "epic prefix count")
		eq(affixConfig.PrefixChance.legendary, 2, "legendary prefix count")
		eq(affixConfig.ShopLevelByTier[1], 1, "shop T1")
		eq(affixConfig.ShopLevelByTier[3], 12, "shop T3")
		eq(affixConfig.ShopLevelByTier[5], 24, "shop T5")
		eq(affixConfig.DefaultLootLevel.forest_cabin, 1, "cabin lootLevel")
		eq(affixConfig.DefaultLootLevel.slasher_town, 5, "town lootLevel")
		eq(affixConfig.DefaultLootLevel.dust_creek, 7, "creek lootLevel")
	end)

	test("rarity multipliers and the L1 / L50 level curve", function()
		eq(WeaponAffix.rarityMult("common", affixConfig), 1.00, "common")
		eq(WeaponAffix.rarityMult("uncommon", affixConfig), 1.15, "uncommon")
		eq(WeaponAffix.rarityMult("rare", affixConfig), 1.30, "rare")
		eq(WeaponAffix.rarityMult("epic", affixConfig), 1.50, "epic")
		eq(WeaponAffix.rarityMult("legendary", affixConfig), 1.75, "legendary")
		eq(WeaponAffix.levelMult(1, affixConfig), 1.00, "L1 is 1.00")
		eq(WeaponAffix.levelMult(50, affixConfig), 1.98, "L50 is 1.98")
		eq(WeaponAffix.levelMult(15, affixConfig), 1.28, "L15")
		eq(WeaponAffix.combinedMult("rare", 1, affixConfig), 1.30, "rare L1")
		eq(WeaponAffix.combinedMult("legendary", 50, affixConfig), 1.75 * 1.98, "legendary L50")
		eq(WeaponAffix.shopLevel(1, affixConfig), 1, "shop T1 level")
		eq(WeaponAffix.shopLevel(3, affixConfig), 12, "shop T3 level")
		eq(
			WeaponAffix.shopPrice(100, 3, affixConfig),
			math.round(100 * WeaponAffix.levelMult(12, affixConfig)),
			"shop T3 price"
		)
	end)

	test("a rare L1 Fire Axe uses the OT-070 retuned catalog stats", function()
		eq(Weapons.fire_axe.damage, 48, "catalog damage")
		local today = WeaponAffix.stats(inst(), Weapons, affixConfig)
		eq(today.damage, 62, "48 × 1.30 = 62.4, rounded to 62")
		eq(today.stun, 60, "stun does not scale with rarity or level")
		eq(today.swingTime, 1.15, "retuned swing time")
		eq(today.range, 7, "range is unchanged")
		eq(today.maxDurability, math.round(8 * 1.30), "durability scales (8 × 1.30)")
		eq(WeaponAffix.instanceValue(inst(), ItemDb, affixConfig), 182, "rare L1 axe value: 140 × 1.30")
		eq(WeaponAffix.instanceValue(inst({ level = 15 }), ItemDb, affixConfig), 233, "rare L15: 140 × 1.30 × 1.28")
	end)

	test("MaxWeaponDamage and the 899 total-damage clamp", function()
		-- A raw legendary L50 Hexed Fire Axe is 40 × 1.75 × 1.98 × 1.12 ≈ 155, then capped.
		local top = inst({ rarity = "legendary", level = 50, prefixes = { "hexed", "sturdy" }, durability = 8 })
		local st = WeaponAffix.stats(top, Weapons, affixConfig)
		eq(st.damage, affixConfig.MaxWeaponDamage, "damage clamps at 110")
		check(st.mobDamage < st.damage or st.mobDamage <= 110, "Hexed does not apply to mobs")
		eq(st.mobDamage, math.min(math.round(40 * 1.75 * 1.98), 110), "mob damage has no Hexed")
		check(st.maxDurability * st.damage <= affixConfig.MaxInstanceTotalDamage, "total damage stays under 900")
		eq(
			st.maxDurability,
			math.floor(affixConfig.MaxInstanceTotalDamage / st.damage),
			"durability is clamped to floor(899/110)"
		)
		eq(st.maxDurability, 8, "at 110 damage the instance has at most 8 hits")
	end)

	test("a 110-damage 1.15s swing takes 5 hits to empty a 500 HP / 4 regen bar", function()
		local n = hitsToEmpty(affixConfig.MaxWeaponDamage, 1.15, 500, 4, Config.KillerHitInvulnerability)
		eq(n, 5, "the Doll fixture takes 5 hits at the cap")
		check(n >= affixConfig.MinHitsPerBar, "min 5 hits per stage-0 bar")
		-- Four hits leave the bar standing: after hit 4, regen leaves residual health.
		local interval = math.max(1.15, Config.KillerHitInvulnerability)
		local hp = 500
		for _ = 1, 4 do
			hp -= 110
			if hp > 0 then
				hp += 4 * interval
			end
		end
		check(hp > 0, "four hits do not empty the fixture")
	end)

	test("OT-070 scaled instances stay inside the documented hit bands", function()
		local rare1 = WeaponAffix.stats(inst({ rarity = "rare", level = 1 }), Weapons, affixConfig)
		local rare15 = WeaponAffix.stats(inst({ rarity = "rare", level = 15 }), Weapons, affixConfig)
		local epic25 = WeaponAffix.stats(inst({ rarity = "epic", level = 25 }), Weapons, affixConfig)
		local legendary = WeaponAffix.stats(inst({ rarity = "legendary", level = 50 }), Weapons, affixConfig)
		eq(hitsToEmpty(rare1.damage, rare1.swingTime, 900, 12, Config.KillerHitInvulnerability), 19, "rare L1")
		eq(hitsToEmpty(rare15.damage, rare15.swingTime, 900, 12, Config.KillerHitInvulnerability), 14, "rare L15")
		eq(hitsToEmpty(epic25.damage, epic25.swingTime, 900, 12, Config.KillerHitInvulnerability), 10, "epic L25")
		eq(
			hitsToEmpty(legendary.damage, legendary.swingTime, 900, 12, Config.KillerHitInvulnerability),
			10,
			"legendary damage cap"
		)
		local crowbar =
			WeaponAffix.stats({ id = "crowbar", rarity = "common", level = 1, prefixes = {} }, Weapons, affixConfig)
		eq(
			hitsToEmpty(crowbar.damage, crowbar.swingTime, 900, 12, Config.KillerHitInvulnerability),
			72,
			"common Crowbar baseline"
		)
		eq(archetypes.killer_doll.toughness.health, 500, "Doll base health")
	end)

	test("Searing is a DoT that cannot empty a killer bar in stats", function()
		local plain = WeaponAffix.stats(inst(), Weapons, affixConfig)
		local searing = WeaponAffix.stats(inst({ prefixes = { "searing" } }), Weapons, affixConfig)
		eq(searing.damage, plain.damage, "Searing is not folded into hit damage")
		check(searing.dot ~= nil, "the DoT is a separate field")
		eq(searing.dot.damage, affixConfig.SearingDamage, "8 fire damage")
		eq(searing.dot.seconds, affixConfig.SearingSeconds, "over 3 s")
		eq(searing.dot.floorsKillerAt, 1, "the DoT floors a killer at 1 HP")
		check(plain.dot == nil, "no DoT without the prefix")
	end)

	test("a legendary never rolls Sturdy and Notched together", function()
		for seed = 1, 400 do
			local rolled = WeaponAffix.rollPrefixes(2, "western", seeded(seed), affixConfig)
			eq(#rolled, 2, "legendary count is 2")
			eq(rolled[1] ~= rolled[2], true, "unique ids")
			local groups = {}
			for _, id in rolled do
				local def = WeaponAffix.PrefixById[id]
				check(def ~= nil, "known prefix " .. tostring(id))
				check(groups[def.group] == nil, "conflict group " .. def.group .. " used twice")
				groups[def.group] = true
			end
			local set = { [rolled[1]] = true, [rolled[2]] = true }
			check(not (set.sturdy and set.notched), "Sturdy and Notched share durability")
		end
		eq(WeaponAffix.prefixCount("common", seeded(1), affixConfig), 0, "common has none")
		eq(WeaponAffix.prefixCount("epic", seeded(1), affixConfig), 1, "epic has one")
		eq(WeaponAffix.prefixCount("legendary", seeded(1), affixConfig), 2, "legendary has two")
	end)

	test("migrateCounts turns crowbar = 2 into two common L1 Crowbars and leaves batteries", function()
		local n = 0
		local function nextUid(): string
			n += 1
			return string.format("g_%04d", n)
		end
		local result = WeaponAffix.migrateCounts({ crowbar = 2, battery = 3 }, ItemDb, Weapons, nextUid)
		eq(#result.instances, 2, "two crowbars")
		eq(result.leftoverCounts.battery, 3, "batteries stay as counts")
		eq(result.leftoverCounts.crowbar, nil, "weapon ids leave the count bag")
		for i, g in result.instances do
			eq(g.id, "crowbar", "id " .. i)
			eq(g.rarity, "common", "catalog rarity")
			eq(g.level, 1, "level 1")
			eq(#g.prefixes, 0, "no prefixes")
			eq(g.seed, 0, "migrated seed is 0")
			eq(g.durability, Weapons.crowbar.durability, "full catalog durability")
			check(type(g.uid) == "string" and #g.uid >= 4, "fresh uid")
		end
		eq(result.instances[1].uid ~= result.instances[2].uid, true, "uids are unique")
	end)

	test("sanitizeInstance drops a spoofed legendary upgrade", function()
		local spoof = inst({
			id = "crowbar",
			rarity = "legendary",
			level = 99,
			prefixes = { "keen", "sturdy", "notched", "godly" },
			durability = 999,
			uid = "g_spoof",
			seed = 0,
		})
		local clean = WeaponAffix.sanitizeInstance(spoof, ItemDb, Weapons, affixConfig)
		check(clean ~= nil, "the instance is kept, weakened")
		check(clean.rarity ~= "legendary", "a Crowbar cannot be legendary")
		eq(clean.rarity, "rare", "clamped to catalog + 2 (the most any source can roll)")
		eq(clean.level, 50, "level 99 clamps to MaxLevel, never higher")
		eq(#clean.prefixes, 1, "rare is capped at one prefix (PrefixChance.rare is a chance of 1)")
		eq(clean.prefixes[1], "keen", "known prefixes kept in order; extras dropped")
		eq(#WeaponAffix.sanitizeInstance({
			id = "crowbar",
			rarity = "common",
			prefixes = { "keen" },
			durability = 1,
			uid = "g_common",
		}, ItemDb, Weapons, affixConfig).prefixes, 0, "common cannot keep a prefix")
		check(
			clean.durability <= WeaponAffix.stats(clean, Weapons, affixConfig).maxDurability,
			"durability clamped to max"
		)
		eq(
			WeaponAffix.sanitizeInstance({ id = "battery", rarity = "legendary" }, ItemDb, Weapons, affixConfig),
			nil,
			"non-weapons are dropped"
		)
		-- OT-443 (D46): a broken weapon is kept at durability 0 for repair, not removed
		local broken = WeaponAffix.sanitizeInstance(
			{ id = "crowbar", rarity = "common", durability = 0, uid = "g_dead" },
			ItemDb,
			Weapons,
			affixConfig
		)
		check(broken ~= nil, "broken weapons are kept")
		eq(broken and broken.durability, 0, "a broken weapon stays at durability 0")
		eq(broken and broken.uid, "g_dead", "a broken weapon keeps its uid")
		-- A legitimate legendary Fire Axe (catalog rare + 2) is kept.
		local legit = WeaponAffix.sanitizeInstance(
			inst({
				id = "fire_axe",
				rarity = "legendary",
				level = 40,
				prefixes = { "keen" },
				durability = 4,
				uid = "g_legit",
			}),
			ItemDb,
			Weapons,
			affixConfig
		)
		eq(legit.rarity, "legendary", "a Fire Axe may be legendary")
		eq(legit.level, 40, "level kept")
	end)

	test("display title is Keen Fire Axe", function()
		local view = WeaponAffix.display(
			inst({ prefixes = { "keen" }, level = 12, durability = 7 }),
			ItemDb,
			affixConfig,
			Weapons
		)
		eq(view.title, "Keen Fire Axe", "prefixes then the catalog name")
		eq(view.rarity, "rare", "instance rarity")
		eq(view.level, 12, "level")
		eq(view.short, "Keen Axe L12", "raid chip short name")
		eq(view.color[1], ItemDb.Rarities.rare.color[1], "rarity colour token")
		check(
			string.find(table.concat(view.lines, "\n"), "Keen: 15%% faster swings", 1, false) ~= nil
				or string.find(table.concat(view.lines, "\n"), "Keen: 15% faster swings", 1, true) ~= nil,
			"prefix line"
		)
		eq(
			WeaponAffix.display(inst({ prefixes = { "keen", "heavy" } }), ItemDb, affixConfig, Weapons).title,
			"Keen Heavy Fire Axe",
			"two prefixes are back-to-back"
		)
	end)

	test("seeded rollWeapon is deterministic", function()
		local a =
			WeaponAffix.rollWeapon("fire_axe", "world", "slasher_town", 5, seeded(42), affixConfig, ItemDb, Weapons)
		local b =
			WeaponAffix.rollWeapon("fire_axe", "world", "slasher_town", 5, seeded(42), affixConfig, ItemDb, Weapons)
		eq(a.id, "fire_axe", "catalog id")
		eq(a.rarity, b.rarity, "rarity")
		eq(a.level, b.level, "level")
		eq(#a.prefixes, #b.prefixes, "prefix count")
		for i, p in a.prefixes do
			eq(p, b.prefixes[i], "prefix " .. i)
		end
		eq(a.durability, b.durability, "durability")
		eq(a.seed, b.seed, "seed")
		-- World loot starts at catalog rarity (rare for an axe) and is in the map band.
		check(
			WeaponAffix.RarityOrder[a.rarity] >= WeaponAffix.RarityOrder.rare,
			"a Slasher Town world Fire Axe is at least rare"
		)
		check(a.level >= 5 and a.level <= 13, "world level is lootLevel .. lootLevel+8")
		local shop =
			WeaponAffix.rollWeapon("fire_axe", "shop", "slasher_town", 5, seeded(7), affixConfig, ItemDb, Weapons)
		eq(shop.rarity, "rare", "shop stays at catalog rarity")
		eq(#shop.prefixes, 0, "shop has no prefixes")
		local killer =
			WeaponAffix.rollWeapon("fire_axe", "killer", "slasher_town", 5, seeded(9), affixConfig, ItemDb, Weapons)
		check(killer.level >= 15 and killer.level <= 25, "killer band is lootLevel+10 .. +20")
		eq(
			WeaponAffix.rollWeapon("crowbar", "tutorial", nil, nil, seeded(1), affixConfig, ItemDb, Weapons).level,
			1,
			"starter is L1"
		)
	end)

	test("hub bridges and Beacon: seven linked bridges, clear plinth and exact pillar names", function()
		local layout = loadModule(SHARED .. "HubLayout.luau")
		local factionList, byId = {}, {}
		for _, entry in layout.Bridges do
			local f = loadModule(SHARED .. "Factions/" .. entry.faction .. ".luau")
			byId[f.id] = f
			table.insert(factionList, f)
		end
		local deps = {
			FactionRegistry = {
				all = function()
					return factionList
				end,
				get = function(id)
					return byId[id]
				end,
			},
			HubLayout = layout,
		}
		local world = roblox.Instance.new("Folder")
		local root = roblox.Instance.new("Folder")
		root.Name, root.Parent = "HubWorld", world
		local env = table.clone(buildEnv)
		env.workspace = world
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
		env.require = function(key)
			return deps[key]
		end
		local dir = GAME .. "/places/hub/src/server/"
		local Bridges = loadModule(dir .. "HubBridges.luau", env)
		local Beacon = loadModule(dir .. "HubBeacon.luau", env)
		local bridgeFolder, beacon = Bridges.build(), Beacon.build()
		eq(Bridges.build(), bridgeFolder, "bridge build is idempotent")
		eq(Beacon.build(), beacon, "Beacon build is idempotent")
		eq(#bridgeFolder:GetChildren(), 7, "one bridge per faction")
		local Vec3 = roblox.Vector3
		local function endpoint(part, direction)
			return part.CFrame.Position
				+ part.CFrame.UpVector * (part.Size.Y / 2)
				+ part.CFrame.LookVector * (direction * part.Size.Z / 2)
		end
		local function position(point)
			return Vec3.new(point.x, point.y, point.z)
		end
		for _, link in layout.Bridges do
			local bridge = bridgeFolder:FindFirstChild("Bridge_" .. link.faction)
			check(bridge and bridge:IsA("Model"), "bridge found for " .. link.faction)
			eq(bridge:GetAttribute("FactionId"), link.faction, "bridge id")
			eq(bridge:GetAttribute("Evolved"), false, "default state")
			check(#bridge:GetChildren() <= 40, "per-bridge clear part budget")
			local direction = (position(link.to) - position(link.from)).Unit
			local previous
			local length = 0
			for i = 1, 10 do
				local deck = bridge:FindFirstChild("Deck_" .. i)
				check(deck and deck.CanCollide and deck.Anchored and not deck.CanTouch, "continuous solid deck")
				eq(deck.Size.X, 8, "deck width")
				check(math.abs(deck.Size.Y - 0.6) < 0.01, "deck thickness")
				local pitch = math.deg(math.asin(math.abs(deck.CFrame.LookVector.Y)))
				check(pitch < 9, link.faction .. ": actual deck slope")
				local near, far = endpoint(deck, -1), endpoint(deck, 1)
				local ref = previous or position(link.from)
				local gap = near - ref
				check(
					gap.Magnitude < 1 and (not previous or gap:Dot(direction) <= 0.01),
					link.faction .. ": no gap or step at seam"
				)
				previous = far
				length += deck.Size.Z - 0.14
			end
			check((previous - position(link.to)).Magnitude < 0.1, "deck meets the exact faction landing")
			check(length >= 95 and length <= 110, link.faction .. ": path length " .. length)
			local rgb = byId[link.faction].booth.accent
			for _, side in { "L", "R" } do
				for i = 1, 5 do
					local rail = bridge:FindFirstChild("Rail_" .. side .. i)
					local post = bridge:FindFirstChild("Post_" .. side .. i)
					local glow = bridge:FindFirstChild("Glow_" .. side .. i)
					check(rail and post and rail.CanCollide and post.CanCollide, "both metal rails and their supports")
					check(
						glow and not glow.CanQuery and not glow.CanTouch and not glow.CanCollide,
						"decorative strip not physical"
					)
					eq(glow.Material, roblox.Enum.Material.Neon, "edge strip material")
					eq(glow.Color, roblox.Color3.fromRGB(rgb[1], rgb[2], rgb[3]), "live faction accent")
				end
			end
		end
		local ring = beacon:FindFirstChild("RitualRing")
		check(
			ring and ring.Shape == roblox.Enum.PartType.Cylinder and not ring.CanCollide,
			"flat and noncolliding ritual ring"
		)
		check(math.abs(ring.Transparency - 0.6) < 0.01, "ring translucency")
		eq(ring.Size.Y, 24, "12 stud radius")
		local step = beacon:FindFirstChild("BottomStep")
		eq(step.Size.Y, 14, "14 stud plinth")
		check(math.abs(step.Size.X - 0.6) < 0.01, "short stone step")
		for _, structure in layout.Structures do
			local dx = math.max(0, math.abs(structure.x - layout.Beacon.x) - structure.hx)
			local dz = math.max(0, math.abs(structure.z - layout.Beacon.z) - structure.hz)
			check(math.sqrt(dx * dx + dz * dz) >= layout.Beacon.clearance, structure.name .. ": Beacon clearance")
		end
		for _, f in factionList do
			local pillar = beacon:FindFirstChild("Pillar_" .. f.id)
			check(pillar and pillar.Material == roblox.Enum.Material.Neon, "named Beacon pillar")
			eq(pillar:GetAttribute("Lit"), false, "unlit by default")
			eq(pillar:GetAttribute("FactionId"), f.id, "pillar faction id")
			eq(pillar:FindFirstChild("SoonPlate") ~= nil, f.status == "stub", "stub-only plate")
		end
		check(beacon:FindFirstChild("TreeSocket") ~= nil, "tree socket remains empty for evolution")
		local total = 0
		for _, instance in root:GetDescendants() do
			if instance:IsA("BasePart") then
				eq(instance.ClassName, "Part", "only primitive parts, no meshes or unions")
				total += 1
			else
				check(
					instance:IsA("Folder")
						or instance:IsA("Model")
						or instance:IsA("SurfaceGui")
						or instance:IsA("TextLabel"),
					"no asset instances"
				)
			end
		end
		check(total <= 400, "combined part budget")
		world:Destroy()
	end)

	test("killer tells: three escalating aura states, collapse, revive and cleanup", function()
		local tells = loadModule(GAME .. "/shared/src/client/KillerTells.luau")
		local aura, down = tells.describe(0, false, "wander")
		eq(aura, nil, "no glow at base power")
		eq(down, false, "normal pose")
		local previousFill, previousOutline = 1, 1
		for stage = 1, 3 do
			local buff = tells.describe(stage, false, "chase")
			check(
				buff and buff.fill < previousFill and buff.outline < previousOutline,
				"stronger aura after each revive"
			)
			previousFill, previousOutline = buff.fill, buff.outline
		end
		aura, down = tells.describe(2, true, "knockout")
		check(aura ~= nil and down, "show a collapsed buffed killer")
		aura, down = tells.describe(3, false, "wander")
		check(aura ~= nil and not down, "revive clears the collapse and increases the buff stage")
		aura, down = tells.describe(3, true, "dead")
		check(aura == nil and not down, "final death clears both effects")
		eq(tells.describe(0, false, "wander"), nil, "new life resets Stage 0")
		eq(tells.describe(4, false, "wander"), nil, "reject unexpected stage")
	end)

	test("killer tells: raid-only bootstrap and existing positional stings", function()
		local source = fs.readFile(GAME .. "/shared/src/client/KillerTells.luau")
		for _, name in { "KnockoutStage", "KnockedOut", "State", "EX_Killer" } do
			check(string.find(source, name, 1, true), "client reads " .. name)
		end
		for _, forbidden in { "rbxassetid", "http", "Heartbeat", "RenderStepped" } do
			check(not string.find(source, forbidden, 1, true), "no unsupported asset/loop: " .. forbidden)
		end
		local raid = fs.readFile(GAME .. "/shared/src/client/RaidHud.luau")
		local hub = fs.readFile(GAME .. "/places/hub/src/client/Main.client.luau")
		check(string.find(raid, "require(script.Parent.KillerTells).start()", 1, true), "raid bootstrap")
		check(not string.find(hub, "KillerTells", 1, true), "not started from hub")
		local ai = fs.readFile(GAME .. "/shared/src/server/KillerAI.luau")
		local melee = fs.readFile(GAME .. "/shared/src/server/Melee.luau")
		check(Sounds.weapon_hit ~= nil and Sounds.chase_stinger ~= nil, "known stings")
		check(
			string.find(melee, 'SoundFx.play(if killer then hitSound else "mob_hit", target.root)', 1, true),
			"existing hit lands once at the killer"
		)
		check(string.find(ai, "SoundFx.play(k.sounds.chase, root)", 1, true), "revive sting is positional")
	end)

	test("UI glyphs: all 25 original SVGs and transparent 256px PNGs are registered", function()
		local UiIcons = loadModule(SHARED .. "UiIcons.luau")
		local expected = {
			"tab_stash",
			"tab_trader",
			"tab_shop",
			"tab_factions",
			"settings",
			"close",
			"back",
			"coin",
			"level",
			"weight",
			"slots",
			"battery",
			"stamina",
			"squad",
			"leave",
			"deploy",
			"extract",
			"timer",
			"hunted",
			"toggle_on",
			"toggle_off",
			"pack",
			"unpack",
			"sell",
			"buy",
		}
		local pngOnly = { "cp" }
		local dir = GAME .. "/art/ui-icons/"
		local count = 0
		for _ in UiIcons.icons do
			count += 1
		end
		eq(count, #expected + #pngOnly, "exact icon roster size")
		local function uint32(data, offset)
			local a, b, c, d = string.byte(data, offset, offset + 3)
			return ((a * 256 + b) * 256 + c) * 256 + d
		end
		for _, iconName in expected do
			local entry = UiIcons.icons[iconName]
			check(entry ~= nil, "missing icon " .. iconName)
			eq(entry.file, iconName .. ".png", "registered PNG file")
			local png = fs.readFile(dir .. entry.file)
			eq(string.sub(png, 1, 8), "\137PNG\r\n\26\n", "PNG signature")
			eq(string.sub(png, 13, 16), "IHDR", "PNG header")
			eq(uint32(png, 17), 256, "PNG width")
			eq(uint32(png, 21), 256, "PNG height")
			eq(string.byte(png, 26), 6, "RGBA with alpha channel")
			local svg = fs.readFile(dir .. iconName .. ".svg")
			check(string.find(svg, 'viewBox="0 0 24 24"', 1, true), "consistent 24-unit source grid")
			check(not string.find(svg, "<text", 1, true), "no embedded letters in the icon")
			local id = entry.id
			if id == nil then
				eq(UiIcons.imageFor(iconName), nil, "missing ID keeps the text fallback")
			else
				check(type(id) == "number" and id > 0 and id < math.huge and id % 1 == 0, "verified-format image ID")
				eq(UiIcons.imageFor(iconName), string.format("rbxassetid://%.0f", id), "image URL")
			end
		end
		for _, iconName in pngOnly do
			local entry = UiIcons.icons[iconName]
			check(entry ~= nil, "missing icon " .. iconName)
			eq(entry.file, iconName .. ".png", "registered PNG file")
			local png = fs.readFile(dir .. entry.file)
			eq(string.sub(png, 1, 8), "\137PNG\r\n\26\n", "PNG signature")
			eq(string.sub(png, 13, 16), "IHDR", "PNG header")
			eq(uint32(png, 17), 256, "PNG width")
			eq(uint32(png, 21), 256, "PNG height")
			eq(string.byte(png, 26), 6, "RGBA with alpha channel")
			local id = entry.id
			if id == nil then
				eq(UiIcons.imageFor(iconName), nil, "missing ID keeps the text fallback")
			else
				check(type(id) == "number" and id > 0 and id < math.huge and id % 1 == 0, "verified-format image ID")
				eq(UiIcons.imageFor(iconName), string.format("rbxassetid://%.0f", id), "image URL")
			end
		end
		eq(UiIcons.imageFor("unknown_icon"), nil, "not registered")
		local probe = UiIcons.icons.close
		local prev = probe.id
		for _, bad in { 0, -5, 0.5, math.huge } do
			probe.id = bad
			eq(UiIcons.imageFor("close"), nil, "invalid ID")
		end
		probe.id = prev
		check(fs.isFile(dir .. "preview.png"), "contact sheet")
	end)

	-- Weapon instances, profile v5 and migration (OT-068; docs/weapon-scaling.md sections 3 and 6)

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.WeaponAffix = WeaponAffix
	_ExtractTestCtx.affixConfig = affixConfig
end
