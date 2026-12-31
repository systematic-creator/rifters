-- Tests: OT-553 mob and elite hits can kill players (spec 06, D384).
-- The 15-health floor no longer applies to mob hits. Dodge immunity, damage amounts,
-- cooldowns and the 3-attacker limit stay as they were. RaidManager needs live Roblox
-- services, so its mob damage path is checked in source; MobRules runs offline.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local fs = ctx.fs
	local GAME = ctx.GAME
	local SHARED = ctx.SHARED
	local Config = ctx.Config
	local Weighted = ctx.loadModule(SHARED .. "Weighted.luau", ctx.buildEnv)
	local env = table.clone(ctx.buildEnv)
	env.script = { Parent = { Config = Config, Weighted = Weighted } }
	env.require = function(m: any): any
		return m
	end
	local MobRules = ctx.loadModule(SHARED .. "MobRules.luau", env)

	local raid = fs.readFile(GAME .. "/shared/src/server/RaidManager.luau")
	local function mobPath(): string
		local startAt = raid:find("local function damagePlayerByMob(player", 1, true)
		check(startAt ~= nil, "the mob damage path exists")
		local rest = raid:sub(startAt :: number)
		local stop = rest:find("\n\tend\n", 1, true)
		return if stop then rest:sub(1, stop) else rest
	end

	test("OT-553 a mob hit can kill a player at low health", function()
		eq(MobRules.lethalDamage(10, 14), 10, "a 14 hit on 10 health deals 10")
		eq(MobRules.lethalDamage(10, 14) - 10, 0, "and leaves the player at 0")
		eq(MobRules.lethalDamage(15, 15), 15, "the old floor value no longer stops a hit")
		eq(MobRules.lethalDamage(1, 8), 1, "the last point of health goes")
		local health = 100
		local hits = 0
		while health > 0 and hits < 100 do
			health -= MobRules.lethalDamage(health, 8)
			hits += 1
		end
		eq(health, 0, "repeated 8 damage hits take 100 health to 0")
		eq(hits, 13, "in 13 hits")
	end)

	test("OT-553 damage amounts are unchanged and never overshoot", function()
		eq(MobRules.lethalDamage(100, 8), 8, "a hit below health deals its full amount")
		eq(MobRules.lethalDamage(100, 0), 0, "a zero hit deals nothing")
		eq(MobRules.lethalDamage(100, -5), 0, "a negative hit never heals")
		eq(MobRules.lethalDamage(0, 10), 0, "nothing more once at 0")
		eq(MobRules.lethalDamage(100, 0 / 0), 0, "NaN deals nothing")
		eq(MobRules.lethalDamage(5, math.huge), 5, "never more than the health left")
		-- clampDamage still behaves as before for any caller that passes a floor
		eq(MobRules.clampDamage(100, 8, 15), 8, "clampDamage unchanged above the floor")
		eq(MobRules.clampDamage(20, 8, 15), 5, "clampDamage unchanged at the floor")
		eq(Config.Mobs.MaxAttackersPerTarget, 3, "still at most 3 mobs attack one player")
		check(
			MobRules.attackersAllowed(2, 3) and not MobRules.attackersAllowed(3, 3),
			"the attacker limit is unchanged"
		)
		local runtime = fs.readFile(GAME .. "/shared/src/server/MobRuntime.luau")
		check(
			runtime:find("runtimeContext.damagePlayerByMob(player, attack.damage or 0, mob.data.name)", 1, true) ~= nil,
			"mobs and elites still pass their attack's damage amount unchanged"
		)
	end)

	test("OT-553 RaidManager mob hits use the lethal rule with no floor", function()
		local path = mobPath()
		check(path:find("MobRules.lethalDamage(humanoid.Health, amount)", 1, true) ~= nil, "lethal rule")
		check(path:find("PlayerHealthFloor", 1, true) == nil, "no health floor on the mob path")
		check(path:find("clampDamage", 1, true) == nil, "no floor clamp on the mob path")
		check(path:find("humanoid:TakeDamage(damage)", 1, true) ~= nil, "deals the computed damage")
		check(raid:find("Config.Mobs.PlayerHealthFloor", 1, true) == nil, "nothing in RaidManager reads the floor")
	end)

	test("OT-553 dodge still blocks the hit", function()
		local path = mobPath()
		local guardAt = path:find('player:GetAttribute("Dodging") == true', 1, true)
		local damageAt = path:find("MobRules.lethalDamage", 1, true)
		local takeAt = path:find("humanoid:TakeDamage", 1, true)
		check(guardAt ~= nil, "the Dodging guard is still there")
		check(guardAt and damageAt and guardAt < damageAt, "the guard comes before the damage")
		check(guardAt and takeAt and guardAt < takeAt, "the guard comes before TakeDamage")
		local afterGuard = path:sub(guardAt :: number, (guardAt :: number) + 80)
		check(afterGuard:find("return", 1, true) ~= nil, "a dodging player returns early, taking no damage")
	end)

	test("OT-553 every region and escalation share the one mob damage path", function()
		local _, count = raid:gsub("local function damagePlayerByMob%(", "")
		eq(count, 1, "one mob damage function")
		check(raid:find("damagePlayerByMob = damagePlayerByMob", 1, true) ~= nil, "MobDirector gets it")
		-- level and escalation scaling only change attack numbers before the hit; the hit
		-- itself is lethal at any level
		local EnemyLevel = ctx.loadModule(SHARED .. "EnemyLevel.luau", env)
		local fake = {
			id = "fake",
			stats = { health = 90 },
			senses = { aggro = 30, aggroLit = 40, hearing = 20, leash = 60 },
			attacks = { { id = "swipe", damage = 14, cooldown = 1.3, windup = 0.4 } },
		}
		for _, level in { 1, 30, 65 } do
			local lm = MobRules.levelled(fake, EnemyLevel.mobScale(level))
			local health = 100
			for _ = 1, 50 do
				health -= MobRules.lethalDamage(health, lm.attacks[1].damage)
			end
			eq(health, 0, `level {level} hits can kill`)
		end
	end)
end
