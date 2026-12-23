-- Tests: weapons
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Combat = _ExtractTestCtx.Combat
	local Config = _ExtractTestCtx.Config
	local ItemDb = _ExtractTestCtx.ItemDb
	local KillerKnockout = _ExtractTestCtx.KillerKnockout
	local LootTables = _ExtractTestCtx.LootTables
	local Weapons = _ExtractTestCtx.Weapons
	local archetypes = _ExtractTestCtx.archetypes
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local test = _ExtractTestCtx.test

	print("weapons")

	test("weapons table matches ItemDb weapons", function()
		local n = 0
		for id, item in ItemDb.ById do
			if item.category == "weapon" then
				n += 1
				local w = Weapons[id]
				check(w ~= nil, "no Weapons entry for " .. id)
				eq(item.use, "equip", id .. ".use")
				eq(item.stack, 1, id .. ".stack")
			end
		end
		for id, w in Weapons do
			local item = ItemDb.get(id)
			check(item and item.category == "weapon", id .. " must be an ItemDb weapon")
			check(
				w.damage > 0 and w.stun > 0 and w.swingTime >= 0.4 and w.range >= 4 and w.durability >= 1,
				id .. " stats"
			)
			check(type(w.grip) == "table" and #w.grip.size == 3 and #w.grip.color == 3, id .. ".grip")
		end
		check(n >= 5, "at least 5 weapons")
	end)

	test("every weapon can be found in a default loot table", function()
		local found = {}
		for _, t in LootTables do
			for _, e in t.entries do
				if e.item then
					found[e.item] = true
				end
			end
		end
		local lootableExclusive = { ritual_dagger = true }
		for id in Weapons do
			local item = ItemDb.get(id)
			if item and item.exclusiveTo and not lootableExclusive[id] then
				check(not found[id], id .. " is faction-exclusive and must not appear in loot")
			else
				check(found[id], id .. " is in no loot table")
			end
		end
	end)

	local slasher = archetypes.masked_slasher

	test("weapon hits damage and fill the stun meter", function()
		local t = slasher.toughness
		local s = Combat.newState(t)
		local r = Combat.hit(s, t, Weapons.nail_bat, 0)
		eq(r.damage, Weapons.nail_bat.damage, "nail bat damage")
		eq(s.health, t.health - Weapons.nail_bat.damage, "health after nail bat")
		eq(r.stunAdded, Weapons.nail_bat.stun, "stun added")
		check(not r.stunned and not Combat.isStunned(s, 0), "one nail bat hit does not stun")
		r = Combat.hit(s, t, Weapons.fire_axe, 1)
		check(r.stunned and Combat.isStunned(s, 1), "nail bat + fire axe reach the stun threshold")
		check(not Combat.isStunned(s, 1 + t.stunSeconds + 0.01), "stun wears off")
	end)

	test("stun immunity prevents stun-locks", function()
		local t = slasher.toughness
		local s = Combat.newState(t)
		check(Combat.hit(s, t, Weapons.ritual_dagger, 0).stunned, "ritual dagger stuns in one hit")
		local during = Combat.hit(s, t, Weapons.ritual_dagger, 1)
		check(not during.stunned and during.stunAdded == 0, "no stun build-up while stunned")
		local immune = Combat.hit(s, t, Weapons.ritual_dagger, t.stunSeconds + 1)
		check(not immune.stunned and immune.stunAdded == 0, "immune after a stun")
		local later = Combat.hit(s, t, Weapons.ritual_dagger, t.stunSeconds + t.stunImmunitySeconds + 0.5)
		check(later.stunned, "can be stunned again after immunity")
	end)

	test("stun decays and health regenerates", function()
		local t = slasher.toughness
		local s = Combat.newState(t)
		Combat.hit(s, t, Weapons.nail_bat, 0)
		local stun0, hp0 = s.stun, s.health
		Combat.tick(s, t, 1, 1)
		check(s.stun < stun0, "stun meter decays")
		check(s.health > hp0, "health regenerates")
		check(s.health <= t.health, "regen caps at max")
	end)

	test("killers are knocked out three times, then finished, and respawn at base power", function()
		local k = slasher
		local t = k.toughness
		local kc = Config.Knockout
		local s = Combat.newState(t, { movement = k.movement, attacks = k.attacks, abilities = k.abilities, now = 0 })
		local axe = Weapons.fire_axe
		local now = 0
		local function hitUntilEmpty(): any
			for _ = 1, 500 do
				now += axe.swingTime
				Combat.tick(s, t, axe.swingTime, now)
				local r = Combat.hit(s, t, axe, now)
				check(not r.ignored, "an upright killer can be hit")
				if r.knockedOut or r.finished then
					return r
				end
			end
			error("the bar never emptied")
		end
		local hits = 0
		for n = 1, 3 do
			local r = hitUntilEmpty()
			hits += 1
			check(r.knockedOut and not r.finished, `deplete {n} is a knockout`)
			check(not r.retreated, "a knockout is not a drive-off")
			eq(r.stage, n, "the post-knockout stage")
			check(Combat.isKnockedOut(s, now) and Combat.isHarmless(s, now) and not Combat.isDead(s, now), "down")
			-- harmless: nothing to hit, no damage, no stun, no regeneration
			local again = Combat.hit(s, t, axe, now + 1)
			check(
				again.ignored and again.damage == 0 and again.stunAdded == 0 and not again.stunned,
				"ignored while down"
			)
			eq(Combat.tick(s, t, 5, now + 5), nil, "nothing happens while down")
			eq(s.health, 0, "no regeneration while down")
			eq(Combat.tick(s, t, 0.1, now + kc.KnockoutSeconds - 0.1), nil, "still down just before 20 s")
			eq(Combat.tick(s, t, 0.1, now + kc.KnockoutSeconds), "revived", "up after 20 s")
			now += kc.KnockoutSeconds
			check(not Combat.isHarmless(s, now), "upright again")
			local buffed = KillerKnockout.buffedStats(
				{ toughness = t, movement = k.movement, attacks = k.attacks, abilities = k.abilities },
				n,
				kc
			)
			eq(s.maxHealth, t.health * (1 + n * kc.HealthBonusPerStage), "buffed max health")
			eq(s.health, s.maxHealth, "full buffed health on revive")
			eq(s.attacks[1].damage, buffed.attacks[1].damage, "buffed damage")
			check(s.movement.runSpeed <= kc.MaxRunSpeed, "run speed stays under the cap")
			eq(s.stun, 0, "stun cleared")
		end
		local last = hitUntilEmpty()
		check(last.finished and last.retreated and not last.knockedOut, "the fourth deplete is the final death")
		eq(last.stage, 3, "final death at stage 3")
		check(Combat.isDead(s, now) and Combat.hit(s, t, axe, now + 1).ignored, "cannot be hit when dead")
		eq(Combat.tick(s, t, 1, now + kc.RespawnSeconds - 1), nil, "still dead before 300 s")
		eq(Combat.tick(s, t, 1, now + kc.RespawnSeconds), "respawned", "respawns at 300 s")
		now += kc.RespawnSeconds
		eq(s.stage, 0, "base stage")
		eq(s.knockouts, 0, "knockouts reset")
		eq(s.maxHealth, t.health, "base max health")
		eq(s.health, t.health, "full base health")
		eq(s.attacks[1].damage, k.attacks[1].damage, "base damage")
		eq(s.movement.runSpeed, k.movement.runSpeed, "base run speed")
		eq(next(s.damageByUserId), nil, "bar book empty")
		eq(next(s.totalDamageByUserId), nil, "life book empty")
		check(not Combat.hit(s, t, axe, now + 1).ignored, "can be hit again")
		check(hits == 3, "three knockouts first")
	end)

	test("a knockout clears the stun meter and a revive clears the stun clocks", function()
		local t = slasher.toughness
		local s = Combat.newState(t)
		check(Combat.hit(s, t, Weapons.ritual_dagger, 0).stunned, "stunned")
		s.health = 1
		local r = Combat.hit(s, t, Weapons.fire_axe, 1)
		check(r.knockedOut, "knocked out while stunned")
		check(not Combat.isStunned(s, 1.1), "no stun while down")
		Combat.tick(s, t, 0, 1 + Config.Knockout.KnockoutSeconds)
		eq(s.stun, 0, "stun meter empty on revive")
		check(
			not Combat.isStunned(s, 1 + Config.Knockout.KnockoutSeconds) and s.immuneUntil == 0,
			"stun clocks cleared"
		)
	end)

	test("balance: no weapon alone can beat a killer, and stun uptime is capped", function()
		for kid, k in archetypes do
			local t = k.toughness
			for wid, w in Weapons do
				check(w.damage * w.durability < t.health, `{wid} could drive {kid} off by itself`)
			end
			check(t.stunImmunitySeconds >= t.stunSeconds, kid .. ": stun immunity at least the stun")
			check(k.movement.runSpeed < Config.SprintSpeed, kid .. ": slower than a sprinting survivor")
			for _, a in k.attacks do
				check(a.damage <= 60 and a.windup >= 0.1, `{kid}.{a.id}: telegraphed, no one-hit kills`)
				check(a.hitRange <= a.triggerRange, `{kid}.{a.id}: hitRange within triggerRange`)
			end
		end
	end)

	test("weapons wear out", function()
		eq(Combat.wear(3), 2, "one hit wears one point")
		eq(Combat.wear(1), 0, "breaks at zero")
		eq(Combat.wear(0), 0, "never negative")
	end)

	-- Killers --------------------------------------------------------------------------------

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.slasher = slasher
end
