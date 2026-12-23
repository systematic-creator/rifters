-- Tests: killer knockout
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Combat = _ExtractTestCtx.Combat
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local KillerKnockout = _ExtractTestCtx.KillerKnockout
	local LightingPresets = _ExtractTestCtx.LightingPresets
	local SHARED = _ExtractTestCtx.SHARED
	local Weapons = _ExtractTestCtx.Weapons
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local seeded = _ExtractTestCtx.seeded
	local slasher = _ExtractTestCtx.slasher
	local test = _ExtractTestCtx.test

	print("killer knockout")

	-- Runtime wiring (OT-057): KillerAI and Melee need Roblox, so these are source scans; the
	-- rules themselves are walked through Combat above.
	test("knockout runtime: KillerAI keeps a downed killer in the world and hides it only on death", function()
		local ai = fs.readFile(GAME .. "/shared/src/server/KillerAI.luau")
		local brainSrc = fs.readFile(SHARED .. "KillerBrain.luau")
		local combatSrc = fs.readFile(SHARED .. "Combat.luau")
		check(not string.find(ai, "isRetreating", 1, true), "no live retreat in KillerAI")
		check(not string.find(combatSrc, "retreatUntil", 1, true), "no retreat clock in Combat")
		local _, hides = string.gsub(ai, "setPresent%(false%)", "")
		eq(hides, 1, "the model is unparented in exactly one place")
		local finishedBranch = string.find(ai, "if r.finished then", 1, true)
		local hide = string.find(ai, "setPresent(false)", 1, true)
		local hook = string.find(ai, 'emit("finished"', 1, true)
		check(
			finishedBranch and hook and hide and finishedBranch < hook and hook < hide,
			"final death: record, hook, then hide"
		)
		for _, needle in
			{
				'"KnockedOut"',
				'"KnockoutStage"',
				'"MaxHealth"',
				'model:SetAttribute("State", "dead")',
				"KillerKnockout.recordDamage(",
				"KillerKnockout.isSpawnCamped(",
				"KillerKnockout.buffedStats(",
				"combat.enteredChaseThisLife = true",
				"onLifeEvent",
				"isTargetable",
				"knockedOut = Combat.isKnockedOut(combat, now)",
				"dead = Combat.isDead(combat, now)",
				'emit("revived"',
				'emit("respawned"',
			}
		do
			check(string.find(ai, needle, 1, true) ~= nil, "KillerAI has " .. needle)
		end
		local gate = string.find(ai, "if not harmless then", 1, true)
		local tickCall = string.find(ai, "hnd.tick(STEP, intent)", 1, true)
		check(gate and tickCall and gate < tickCall, "abilities do not tick while down")
		check(
			string.find(brainSrc, "p.knockedOut", 1, true) and string.find(brainSrc, "p.dead", 1, true),
			"brain percepts"
		)
	end)

	test("knockout runtime: Melee skips downed killers and uses the design-doc messages", function()
		local melee = fs.readFile(GAME .. "/shared/src/server/Melee.luau")
		check(string.find(melee, "k.isTargetable()", 1, true) ~= nil, "a downed killer is not a swing target")
		check(string.find(melee, "k.isPresent()", 1, true) == nil, "targeting no longer uses isPresent")
		check(string.find(melee, "{target.name} is down! It isn't finished.", 1, true) ~= nil, "knockout message")
		check(string.find(melee, "{target.name} is finished. Take what it dropped.", 1, true) ~= nil, "finish message")
		check(string.find(melee, "staggers away", 1, true) == nil, "the old retreat copy is gone")
		local _, wears = string.gsub(melee, "Combat%.wear%(", "")
		eq(wears, 1, "an ignored hit still never wears a weapon (Melee returns before the wear)")
	end)

	test("knockout runtime: only a valid final death keeps the drive-off alias", function()
		local s = Combat.newState(slasher.toughness)
		s.health = 1
		local r = Combat.hit(s, slasher.toughness, Weapons.fire_axe, 1)
		check(r.knockedOut and not r.retreated and not r.finished, "a knockout is no drive-off")
		local life = Combat.newState(slasher.toughness)
		life.knockouts = Config.Knockout.KnockoutsBeforeDeath
		life.health = 1
		local f = Combat.hit(life, slasher.toughness, Weapons.fire_axe, 1)
		check(f.finished and f.retreated and not f.knockedOut, "the fourth deplete is the drive-off")
		local raid = fs.readFile(GAME .. "/shared/src/server/RaidManager.luau")
		check(string.find(raid, "swing.result.retreated", 1, true) ~= nil, "RaidManager still reads the alias")
	end)

	local knockoutConfig = Config.Knockout
	local KNOCKOUT_KEYS = {
		KnockoutsBeforeDeath = 3,
		KnockoutSeconds = 20,
		RespawnSeconds = 300,
		SpeedBonusPerStage = 0.15,
		DamageBonusPerStage = 0.15,
		HealthBonusPerStage = 0.25,
		MaxRunSpeed = Config.SprintSpeed - 1,
		MaxBuffedDamage = 80,
		KnockoutCoins = 24,
		KnockoutCp = 4,
		PayoutCapPerPlayer = 6,
		FinalLootCapPerPlayer = 2,
		CoinCapPerPlayer = 144,
		CpCapPerPlayer = 24,
		OwnerReserveSeconds = 10,
		PickupLifetime = 60,
		SpawnCampSeconds = 15,
		SpawnCampRadius = 20,
		LegendaryChanceTop = 0.25,
		EpicChanceOther = 0.20,
		FarmFlagFinishes = 3,
	}
	local slasherBase = {
		toughness = {
			health = 900,
			regenPerSecond = 12,
			stunThreshold = 100,
			stunSeconds = 2.5,
			stunImmunitySeconds = 8,
			stunDecayPerSecond = 6,
			retreatSeconds = 40,
		},
		movement = {
			walkSpeed = 10,
			investigateSpeed = 12,
			stalkSpeed = 7,
			runSpeed = 17,
			windupSpeed = 3,
			recoverSpeed = 4,
		},
		attacks = { { id = "lunge", damage = 40 } },
		abilities = { { id = "burst", speed = 25 } },
	}
	local butcherBase = {
		toughness = {
			health = 1100,
			regenPerSecond = 12,
			stunThreshold = 100,
			stunSeconds = 2.5,
			stunImmunitySeconds = 8,
			stunDecayPerSecond = 6,
			retreatSeconds = 45,
		},
		movement = {
			walkSpeed = 7,
			investigateSpeed = 8,
			stalkSpeed = 0,
			runSpeed = 13,
			windupSpeed = 2,
			recoverSpeed = 2,
		},
		attacks = { { id = "heavy_charge", damage = 58 } },
		abilities = {},
	}
	local home = { x = 0, y = 0, z = 0 }
	local function farPos()
		return { x = 80, y = 0, z = 0 }
	end
	local function nearPos()
		return { x = 5, y = 0, z = 0 }
	end
	local function newSlasher(now: number)
		return KillerKnockout.newLife(
			slasherBase.toughness,
			slasherBase.movement,
			slasherBase.attacks,
			knockoutConfig,
			now
		)
	end
	local killerLoot = {
		epic = { "cracked_mask", "gold_bar" },
		legendary = { "cursed_film_reel", "strange_idol" },
		lesser = { "cursed_charm", "gold_watch" },
	}

	test("Config.Knockout has the exact D31 keys and derived MaxRunSpeed", function()
		eq(knockoutConfig.MaxRunSpeed, Config.SprintSpeed - 1, "MaxRunSpeed is SprintSpeed - 1")
		eq(knockoutConfig.MaxRunSpeed, 19, "SprintSpeed 20 yields a run cap of 19")
		local expectedCount = 0
		for key, value in KNOCKOUT_KEYS do
			expectedCount += 1
			eq(knockoutConfig[key], value, key)
		end
		local actualCount = 0
		for key in knockoutConfig do
			actualCount += 1
			check(KNOCKOUT_KEYS[key] ~= nil, "unexpected Knockout key " .. tostring(key))
		end
		eq(actualCount, expectedCount, "no missing or extra Knockout keys")
	end)

	test("three knockouts then a death on the fourth, respawn back at stage 0", function()
		local now = 100
		local life = newSlasher(now)
		life.killerUid = 7
		eq(life.stage, 0, "starts at stage 0")
		eq(life.health, 900, "base health")
		for i = 1, 3 do
			KillerKnockout.recordDamage(life, 11, 900, farPos(), home, true)
			eq(KillerKnockout.onBarEmpty(life, now, knockoutConfig), "knockout", "deplete " .. i)
			eq(life.knockouts, i, "knockouts after " .. i)
			eq(life.stage, i, "stage follows knockouts before the buff applies")
			check(KillerKnockout.isKnockedOut(life, now), "downed after " .. i)
			check(KillerKnockout.isHarmless(life, now), "harmless after " .. i)
			check(not KillerKnockout.isDead(life, now), "not dead after knockout " .. i)
			-- Buffs apply on revive, not on the knockout itself.
			eq(
				life.attacks[1].damage,
				if i == 1 then 40 elseif i == 2 then 46 else 52,
				"damage still pre-buff during down " .. i
			)
			now += knockoutConfig.KnockoutSeconds
			eq(KillerKnockout.tick(life, 0, now, knockoutConfig), "revived", "revive " .. i)
			check(not KillerKnockout.isHarmless(life, now), "up after revive " .. i)
			eq(life.health, life.maxHealth, "full buffed health on revive " .. i)
			eq(life.stun, 0, "stun cleared on revive " .. i)
			eq(next(life.damageByUserId), nil, "bar book cleared on revive " .. i)
		end
		eq(life.stage, 3, "last life is stage 3")
		eq(life.attacks[1].damage, 58, "slasher stage-3 damage")
		KillerKnockout.recordDamage(life, 11, 1575, farPos(), home, true)
		eq(KillerKnockout.onBarEmpty(life, now, knockoutConfig), "dead", "fourth deplete is a final death")
		check(KillerKnockout.isDead(life, now) and KillerKnockout.isHarmless(life, now), "dead and harmless")
		check(not KillerKnockout.isKnockedOut(life, now), "death is not a knockout")
		eq(life.knockouts, 3, "knockouts stay at 3")
		now += knockoutConfig.RespawnSeconds
		eq(KillerKnockout.tick(life, 0, now, knockoutConfig), "respawned", "respawn at 300 s")
		eq(life.stage, 0, "respawn is stage 0")
		eq(life.knockouts, 0, "knockouts reset")
		eq(life.health, 900, "base health again")
		eq(life.maxHealth, 900, "base max health")
		eq(life.attacks[1].damage, 40, "base damage again")
		eq(life.movement.runSpeed, 17, "base run speed again")
		eq(life.enteredChaseThisLife, false, "chase flag reset")
		eq(next(life.damageByUserId), nil, "bar book empty after respawn")
		eq(next(life.totalDamageByUserId), nil, "life book empty after respawn")
		eq(life.spawnedAt, now, "spawnedAt is the respawn time")
	end)

	test("revive applies slasher and butcher multipliers and both caps bite", function()
		-- Slasher: runSpeed 17 exceeds 19 from stage 1; damage stays under 80.
		local slasherStages = {
			[0] = { hp = 900, run = 17, damage = 40, regen = 12, walk = 10 },
			[1] = { hp = 1125, run = 19, damage = 46, regen = 15, walk = 11.5 },
			[2] = { hp = 1350, run = 19, damage = 52, regen = 18, walk = 13 },
			[3] = { hp = 1575, run = 19, damage = 58, regen = 21, walk = 14.5 },
		}
		for stage, expect in slasherStages do
			local stats = KillerKnockout.buffedStats(slasherBase, stage, knockoutConfig)
			eq(stats.maxHealth, expect.hp, "slasher hp stage " .. stage)
			eq(stats.toughness.regenPerSecond, expect.regen, "slasher regen stage " .. stage)
			eq(stats.movement.runSpeed, expect.run, "slasher run stage " .. stage)
			eq(stats.movement.walkSpeed, expect.walk, "slasher walk is not run-capped stage " .. stage)
			eq(stats.attacks[1].damage, expect.damage, "slasher damage stage " .. stage)
			if stage > 0 then
				eq(stats.abilities[1].speed, 25 * (1 + stage * 0.15), "slasher burst speed stage " .. stage)
			end
		end
		check(17 * 1.15 > knockoutConfig.MaxRunSpeed, "slasher cap actually bites")

		-- Butcher: runSpeed 13 stays under 19 even at stage 3 (18.85); damage caps at 80 at stage 3.
		local butcher = {
			[0] = { hp = 1100, run = 13, damage = 58, regen = 12 },
			[1] = { hp = 1375, run = 13 * 1.15, damage = 67, regen = 15 },
			[2] = { hp = 1650, run = 13 * 1.30, damage = 75, regen = 18 },
			[3] = { hp = 1925, run = 13 * 1.45, damage = 80, regen = 21 },
		}
		check(58 * 1.45 > knockoutConfig.MaxBuffedDamage, "butcher damage cap actually bites")
		check(13 * 1.45 < knockoutConfig.MaxRunSpeed, "butcher run stays under the cap")
		for stage, expect in butcher do
			local stats = KillerKnockout.buffedStats(butcherBase, stage, knockoutConfig)
			eq(stats.maxHealth, expect.hp, "butcher hp stage " .. stage)
			eq(stats.toughness.regenPerSecond, expect.regen, "butcher regen stage " .. stage)
			eq(stats.movement.runSpeed, expect.run, "butcher run stage " .. stage)
			eq(stats.attacks[1].damage, expect.damage, "butcher damage stage " .. stage)
		end
		eq(math.round(58 * 1.15), 67, "66.7 rounds to 67")
		eq(math.round(58 * 1.30), 75, "75.4 rounds to 75")
		eq(math.round(58 * 1.45), 84, "84.1 rounds to 84 before the cap")
	end)

	test("no regen or stun drain while downed, regen works while up", function()
		local now = 100
		local life = newSlasher(now)
		life.health = 800
		life.stun = 30
		KillerKnockout.tick(life, 2, now, knockoutConfig)
		eq(life.health, 824, "12 hp/s while up")
		eq(life.stun, 18, "6 stun/s drain while up")
		KillerKnockout.onBarEmpty(life, now, knockoutConfig)
		life.health = 0
		life.stun = 40
		KillerKnockout.tick(life, 5, now + 1, knockoutConfig)
		eq(life.health, 0, "no regen while downed")
		eq(life.stun, 40, "no stun drain while downed")
		local deadAt = now + knockoutConfig.KnockoutSeconds
		eq(KillerKnockout.tick(life, 0, deadAt, knockoutConfig), "revived", "get up")
		-- Finish the life so we can test the dead window too.
		for _ = 1, 2 do
			KillerKnockout.onBarEmpty(life, deadAt, knockoutConfig)
			deadAt += knockoutConfig.KnockoutSeconds
			eq(KillerKnockout.tick(life, 0, deadAt, knockoutConfig), "revived", "advance to last life")
		end
		KillerKnockout.onBarEmpty(life, deadAt, knockoutConfig)
		life.health = 0
		life.stun = 20
		KillerKnockout.tick(life, 10, deadAt + 1, knockoutConfig)
		eq(life.health, 0, "no regen while dead")
		eq(life.stun, 20, "no stun drain while dead")
	end)

	test("spawn-camp by age and by near-home damage without a chase", function()
		local life = newSlasher(0)
		KillerKnockout.recordDamage(life, 11, 10, farPos(), home, true)
		check(KillerKnockout.isSpawnCamped(life, home, 0, knockoutConfig), "age 0 is camped")
		check(
			KillerKnockout.isSpawnCamped(life, home, 14.99, knockoutConfig),
			"14.99 s is camped even after a far chase hit"
		)
		check(
			not KillerKnockout.isSpawnCamped(life, home, 15, knockoutConfig),
			"exactly 15 s is not camped when a chase hit was far"
		)

		local camped = newSlasher(0)
		KillerKnockout.recordDamage(camped, 11, 50, nearPos(), home, false)
		KillerKnockout.recordDamage(camped, 12, 50, { x = 20, y = 0, z = 0 }, home, false)
		check(
			KillerKnockout.isSpawnCamped(camped, home, 20, knockoutConfig),
			"all damage within 20 studs and no chase is camped"
		)

		local fought = newSlasher(0)
		KillerKnockout.recordDamage(fought, 11, 50, nearPos(), home, false)
		KillerKnockout.recordDamage(fought, 11, 50, { x = 20.01, y = 0, z = 0 }, home, false)
		check(
			not KillerKnockout.isSpawnCamped(fought, home, 20, knockoutConfig),
			"one hit just outside the radius is not camped"
		)

		local chasedHome = newSlasher(0)
		KillerKnockout.recordDamage(chasedHome, 11, 100, nearPos(), home, true)
		check(
			not KillerKnockout.isSpawnCamped(chasedHome, home, 20, knockoutConfig),
			"a near-home fight after chase is not camped"
		)
	end)

	test("splitPot remainder goes to the top damager and caps recompute the pot", function()
		local damage = { [10] = 7, [11] = 3, [12] = 2 }
		local eligible = { [10] = true, [11] = true, [12] = true }
		-- Total 12. floor(24*7/12)=14, floor(24*3/12)=6, floor(24*2/12)=4, sum 24, remainder 0.
		-- CP: floor(4*7/12)=2, floor(4*3/12)=1, floor(4*2/12)=0, sum 3, remainder 1 to top (10).
		local shares = KillerKnockout.splitPot(damage, eligible, 24, 4, {}, knockoutConfig)
		eq(shares[10].coins, 14, "top coins")
		eq(shares[11].coins, 6, "mid coins")
		eq(shares[12].coins, 4, "low coins")
		eq(shares[10].cp, 3, "remainder CP to top")
		eq(shares[11].cp, 1, "mid CP")
		eq(shares[12].cp, 0, "low CP")

		-- A remainder on coins: 7 vs 3, total 10. floor(24*7/10)=16, floor(24*3/10)=7, rem 1 to top.
		local rem = KillerKnockout.splitPot(
			{ [8] = 7, [9] = 3 },
			{ [8] = true, [9] = true },
			24,
			4,
			nil,
			knockoutConfig
		)
		eq(rem[8].coins, 17, "coin remainder to top")
		eq(rem[9].coins, 7, "other coins")
		eq(rem[8].cp, 3, "cp remainder to top")
		eq(rem[9].cp, 1, "other cp")

		-- Tie goes to the lowest user id (same rule as MobCredit.topDamager).
		eq(KillerKnockout.topDamager({ [20] = 10, [9] = 10 }), 9, "tie: lowest user id")
		local tied = KillerKnockout.splitPot(
			{ [20] = 5, [9] = 5 },
			{ [20] = true, [9] = true },
			24,
			4,
			nil,
			knockoutConfig
		)
		eq(tied[9].coins + tied[20].coins, 24, "tied coins sum")
		eq(tied[9].coins, 12 + (24 - 24), "floor is even")
		-- 24/2 = 12 each, remainder 0; CP 4/2 = 2 each.
		eq(tied[9].cp, 2, "tied cp")
		-- Force a coin remainder on a tie: pot 25, 5 and 5 -> floor 12 each, rem 1 to user 9.
		local tieRem = KillerKnockout.splitPot(
			{ [20] = 5, [9] = 5 },
			{ [20] = true, [9] = true },
			25,
			1,
			nil,
			knockoutConfig
		)
		eq(tieRem[9].coins, 13, "tied remainder to lowest user id")
		eq(tieRem[20].coins, 12, "other tied share")
		eq(tieRem[9].cp, 1, "tied cp remainder to lowest user id")
		eq(tieRem[20].cp, 0, "other tied cp")

		-- Drop a capped player and recompute among the rest (7 vs 3, not 7 vs 3 vs 2).
		local capped = KillerKnockout.splitPot(damage, eligible, 24, 4, { [12] = true }, knockoutConfig)
		eq(capped[12], nil, "capped player is dropped")
		eq(capped[8] == nil and capped[10].coins, 17, "recomputed top coins")
		eq(capped[11].coins, 7, "recomputed other coins")
		eq(capped[10].cp, 3, "recomputed top cp")
		eq(capped[11].cp, 1, "recomputed other cp")
		local nobody =
			KillerKnockout.splitPot(damage, eligible, 24, 4, { [10] = true, [11] = true, [12] = true }, knockoutConfig)
		eq(next(nobody), nil, "a fully capped pot is discarded")
		local left = KillerKnockout.splitPot(damage, { [11] = true }, 24, 4, nil, knockoutConfig)
		eq(left[10], nil, "a player who left is not paid")
		eq(left[11].coins, 24, "remaining contributor gets the pot")
	end)

	test("leave and rejoin cannot be paid the same receipt twice", function()
		local life = newSlasher(100)
		life.killerUid = 3
		local book = KillerKnockout.newBook()
		check(KillerKnockout.mayPayKnockout(book, life, 11, knockoutConfig), "first payout is allowed")
		KillerKnockout.notePayout(book, life, 11, 24, 4, knockoutConfig)
		check(not KillerKnockout.mayPayKnockout(book, life, 11, knockoutConfig), "same bar cannot pay twice")
		check(KillerKnockout.mayPayKnockout(book, life, 12, knockoutConfig), "another player is still eligible")
		-- A leave and rejoin does not replay the missed-or-already-paid receipt.
		check(not KillerKnockout.mayPayKnockout(book, life, 11, knockoutConfig), "rejoin does not replay the payout")
		-- A later bar (after a revive) is a new receipt.
		KillerKnockout.onBarEmpty(life, 100, knockoutConfig)
		eq(KillerKnockout.tick(life, 0, 120, knockoutConfig), "revived", "next bar")
		check(KillerKnockout.mayPayKnockout(book, life, 11, knockoutConfig), "a new bar can pay the same player")
		-- Caps: six payouts, then no more, even on a new bar.
		local cappedLife = newSlasher(100)
		cappedLife.killerUid = 4
		local capBook = KillerKnockout.newBook()
		for i = 1, knockoutConfig.PayoutCapPerPlayer do
			cappedLife.barIndex = i
			check(KillerKnockout.mayPayKnockout(capBook, cappedLife, 11, knockoutConfig), "payout " .. i)
			KillerKnockout.notePayout(capBook, cappedLife, 11, 24, 4, knockoutConfig)
		end
		cappedLife.barIndex = 7
		check(not KillerKnockout.mayPayKnockout(capBook, cappedLife, 11, knockoutConfig), "seventh payout is capped")
		eq(capBook.coins[11], knockoutConfig.CoinCapPerPlayer, "six pots hit the coin cap")
		eq(capBook.cp[11], knockoutConfig.CpCapPerPlayer, "six pots hit the CP cap")

		local lootLife = newSlasher(100)
		lootLife.killerUid = 5
		local lootBook = KillerKnockout.newBook()
		check(KillerKnockout.mayGrantFinalLoot(lootBook, lootLife, 11, knockoutConfig), "first final loot")
		KillerKnockout.noteFinalLoot(lootBook, lootLife, 11)
		check(
			not KillerKnockout.mayGrantFinalLoot(lootBook, lootLife, 11, knockoutConfig),
			"same death cannot grant twice"
		)
		lootLife.barIndex = 8
		check(KillerKnockout.mayGrantFinalLoot(lootBook, lootLife, 11, knockoutConfig), "second finish can still grant")
		KillerKnockout.noteFinalLoot(lootBook, lootLife, 11)
		lootLife.barIndex = 12
		check(
			not KillerKnockout.mayGrantFinalLoot(lootBook, lootLife, 11, knockoutConfig),
			"third finish is loot-capped"
		)

		eq(KillerKnockout.shouldFlagFarm(lootBook, 11, knockoutConfig), false, "first finish is not flagged")
		eq(KillerKnockout.shouldFlagFarm(lootBook, 11, knockoutConfig), false, "second finish is not flagged")
		eq(
			KillerKnockout.shouldFlagFarm(lootBook, 11, knockoutConfig),
			true,
			"third valid last-hit finish raises killer_farm"
		)
		eq(KillerKnockout.shouldFlagFarm(lootBook, 11, knockoutConfig), false, "the flag is raised only once")
	end)

	test("top vs lesser final-loot rolls are seeded and never give a non-top legendary", function()
		local function const(values: { number }): () -> number
			local i = 0
			return function()
				i += 1
				return values[math.min(i, #values)]
			end
		end
		eq(
			KillerKnockout.rollFinalLoot(killerLoot, true, const({ 0, 0 }), knockoutConfig),
			"cursed_film_reel",
			"rng 0 is under 0.25, top takes the first legendary"
		)
		eq(
			KillerKnockout.rollFinalLoot(killerLoot, true, const({ 0.25, 0 }), knockoutConfig),
			"cracked_mask",
			"rng 0.25 is not under 0.25, top takes a guaranteed epic"
		)
		eq(
			KillerKnockout.rollFinalLoot(killerLoot, false, const({ 0, 0 }), knockoutConfig),
			"cracked_mask",
			"rng 0 is under 0.20, a lesser roll upgrades to the first epic"
		)
		eq(
			KillerKnockout.rollFinalLoot(killerLoot, false, const({ 0.20, 0 }), knockoutConfig),
			"cursed_charm",
			"rng 0.20 is not under 0.20, a lesser roll stays a rare"
		)
		-- Even a roll that would be a legendary for the top player stays non-legendary for others.
		local onlyLegendary = { epic = { "gold_bar" }, legendary = { "strange_idol" }, lesser = { "gold_watch" } }
		eq(
			KillerKnockout.rollFinalLoot(onlyLegendary, false, const({ 0, 0 }), knockoutConfig),
			"gold_bar",
			"a non-top upgrade is an epic, never a legendary"
		)
		local a = KillerKnockout.rollFinalLoot(killerLoot, true, seeded(42), knockoutConfig)
		local b = KillerKnockout.rollFinalLoot(killerLoot, true, seeded(42), knockoutConfig)
		eq(a, b, "the same seed produces the same roll")
		-- One continuous stream, not a fresh seed per roll: the first LCG value of a
		-- small seed is always near 0 and would always upgrade.
		local stream = seeded(42)
		local seenLoot = {}
		for _ = 1, 200 do
			seenLoot[KillerKnockout.rollFinalLoot(killerLoot, false, stream, knockoutConfig)] = true
		end
		check(
			seenLoot.strange_idol == nil and seenLoot.cursed_film_reel == nil,
			"200 lesser rolls never produced a legendary"
		)
		check(seenLoot.cracked_mask or seenLoot.gold_bar, "lesser rolls can upgrade to an epic")
		check(seenLoot.cursed_charm or seenLoot.gold_watch, "lesser rolls can stay a rare")
	end)

	test("hub void: moonlit preset matches the design and changes no map default", function()
		local p = LightingPresets.hub_void
		eq(p.ClockTime, 0.5, "moonlight time")
		eq(p.Brightness, 1.6, "brightness")
		-- Rev 12 (owner t103u): the fill was retuned for the celestial bodies; the time, the
		-- brightness and the fog are unchanged. Was 0.25, 70,78,120 and 95,110,160.
		eq(p.ExposureCompensation, 0.3, "exposure")
		eq(p.FogStart, 600, "fog start")
		eq(p.FogEnd, 3500, "fog end")
		eq(table.concat(p.Ambient, ","), "80,80,126", "ambient")
		eq(table.concat(p.OutdoorAmbient, ","), "108,110,170", "outdoor ambient")
		eq(table.concat(p.FogColor, ","), "6,8,20", "fog color")
	end)

	test("hub void: a second apply reuses the sky and atmosphere without external assets", function()
		local dir = GAME .. "/places/hub/src/"
		local lighting = roblox.Instance.new("Folder")
		-- Like the live engine: a game script cannot write FallenPartsDestroyHeight (live bug, Dec 4).
		local world = setmetatable({}, {
			__newindex = function(_, k)
				if k == "FallenPartsDestroyHeight" then
					error(
						"The current thread cannot write 'FallenPartsDestroyHeight' (lacking capability PluginOrOpenCloud)"
					)
				end
			end,
		})
		local env = table.clone(buildEnv)
		env.game = {
			GetService = function()
				return lighting
			end,
		}
		env.workspace = world
		local sky = loadModule(dir .. "server/HubSky.luau", env)
		sky.apply()
		local s = lighting:FindFirstChildOfClass("Sky")
		local air = lighting:FindFirstChildOfClass("Atmosphere")
		sky.apply()
		eq(#lighting:GetChildren(), 2, "exactly one sky and one atmosphere")
		eq(lighting:FindFirstChildOfClass("Sky"), s, "sky reused")
		eq(lighting:FindFirstChildOfClass("Atmosphere"), air, "atmosphere reused")
		for _, k in { "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp" } do
			eq(s[k], "", k)
		end
		eq(s.StarCount, 5000, "Roblox stars")
		eq(s.SunAngularSize, 0, "sun hidden, moon still shown")
		check(s.CelestialBodiesShown, "moon remains enabled")
		check(math.abs(air.Density - 0.18) < 0.0001, "density")
		eq(air.Haze, 0, "no haze")
		for _, path in { "server/HubSky.luau", "server/HubSafety.luau", "client/HubSkyFx.luau" } do
			local src = fs.readFile(dir .. path)
			check(not string.find(src, "rbxassetid", 1, true), path .. ": external Roblox ID")
			check(not string.find(src, "http", 1, true), path .. ": external URL")
		end
		lighting:Destroy()
	end)

	test("hub void: below deck and outside radius are unsafe; landing is not", function()
		local dir = GAME .. "/places/hub/src/server/"
		local layout = loadModule(SHARED .. "HubLayout.luau")
		local env = table.clone(buildEnv)
		env.game = {
			GetService = function()
				local registry = {
					WaitForChild = function(_, key)
						return key
					end,
					FindFirstChild = function()
						return nil
					end,
				}
				return {
					WaitForChild = function()
						return registry
					end,
				}
			end,
		}
		env.require = function(n)
			return if n == "HubLayout" then layout else {}
		end
		local Safety = loadModule(dir .. "HubSafety.luau", env)
		local v = roblox.Vector3
		check(Safety.inVoid(v.new(0, -140.5, 0)), "fall below -140")
		check(not Safety.inVoid(v.new(0, -140, 0)), "on floor threshold")
		for _, p in { v.new(901, 10, 0), v.new(-901, 10, 0), v.new(0, 10, 901), v.new(0, 10, -901) } do
			check(Safety.inVoid(p), "horizontal escape")
		end
		check(not Safety.inVoid(v.new(900, 14, -900)), "horizontal boundary")
		check(not Safety.inVoid(v.new(0, -142, 0), -150), "supports layout threshold")
		eq(layout.VoidY, Config.Hub.VoidY, "layout and config agree")
		local function safe(point)
			check(not Safety.inVoid(v.new(point.x, point.y, point.z)), "known hub point above the void")
		end
		safe(layout.Spawn)
		for _, bridge in layout.Bridges do
			safe(bridge.from)
			safe(bridge.to)
		end
		for _, island in layout.Islands do
			safe(island)
		end
	end)

	test("hub void: configured fall moves a living player with teleport grace first", function()
		local v = roblox.Vector3
		local checks, order = 0, {}
		local root = {
			Position = v.new(0, -160, 0),
			AssemblyLinearVelocity = v.new(0, -100, 0),
			AssemblyAngularVelocity = v.new(1, 0, 0),
		}
		local character = {
			PivotTo = function(_, cf)
				table.insert(order, "pivot")
				eq(cf.Position, v.new(0, 5, 30), "safe destination")
			end,
		}
		local player = { Character = character }
		local f = {
			WaitForChild = function(_, n)
				return n
			end,
			FindFirstChild = function()
				return nil
			end,
		}
		local services = {
			Players = {
				GetPlayers = function()
					return { player }
				end,
			},
			ServerScriptService = {
				WaitForChild = function()
					return f
				end,
			},
			ReplicatedStorage = {
				WaitForChild = function()
					return f
				end,
			},
		}
		local deps = {
			HubLayout = loadModule(SHARED .. "HubLayout.luau"),
			AntiCheat = {
				allowTeleport = function(p)
					eq(p, player, "same player")
					table.insert(order, "grace")
				end,
			},
			Remotes = {
				fire = function(event, p, msg)
					table.insert(order, "message")
					eq(event, "Message", "existing remote")
					eq(p, player, "recipient")
					eq(msg, "The void gave you back.", "return notice")
				end,
			},
			Zones = {
				rootOf = function()
					return root
				end,
				humanoidOf = function()
					return { Health = 50 }
				end,
			},
		}
		local env = table.clone(buildEnv)
		env.game = {
			GetService = function(_, name)
				return services[name]
			end,
		}
		env.workspace = {
			FindFirstChild = function()
				return nil
			end,
		}
		env.require = function(n)
			return deps[n]
		end
		env.task = {
			spawn = function(fn)
				checks += 1
				local co = coroutine.create(fn)
				local ok, problem = coroutine.resume(co)
				check(ok, tostring(problem))
			end,
			wait = function(seconds)
				eq(seconds, 0.25, "one safety check per quarter-second")
				coroutine.yield()
			end,
		}
		local safety = loadModule(GAME .. "/places/hub/src/server/HubSafety.luau", env)
		safety.start()
		safety.start()
		eq(checks, 1, "idempotent loop")
		eq(table.concat(order, ","), "grace,pivot,message", "grace before the move")
		eq(root.AssemblyLinearVelocity, v.zero, "fall velocity cleared")
		eq(root.AssemblyAngularVelocity, v.zero, "spin cleared")
	end)

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.farPos = farPos
	_ExtractTestCtx.home = home
	_ExtractTestCtx.killerLoot = killerLoot
	_ExtractTestCtx.knockoutConfig = knockoutConfig
	_ExtractTestCtx.newSlasher = newSlasher
end
