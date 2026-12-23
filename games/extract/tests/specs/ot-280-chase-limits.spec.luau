--!strict
-- OT-280 chase limits: an enemy's optional `chaseLimit = { distance?, seconds?, cooldown? }`.
-- Past the limit it finishes its attack, drops the target, walks home and does not re-acquire
-- that target until it is home or the cooldown has passed. Unset limits keep today's leash.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx)
	local Config = ctx.Config
	local KillerBrain = ctx.KillerBrain
	local KillerSchema = ctx.KillerSchema
	local SHARED = ctx.SHARED
	local Sounds = ctx.Sounds
	local abilityIds = ctx.abilityIds
	local archetypes = ctx.archetypes
	local buildEnv = ctx.buildEnv
	local check = ctx.check
	local eq = ctx.eq
	local fs = ctx.fs
	local loadModule = ctx.loadModule
	local test = ctx.test
	local V = ctx.roblox.Vector3.new

	local MobBrain = loadModule(SHARED .. "MobBrain.luau", buildEnv)
	local MobSchema = loadModule(SHARED .. "MobSchema.luau")
	local mobs: { [string]: any } = {}
	for _, file in fs.readDir(SHARED .. "Mobs/") do
		if string.sub(file, -5) == ".luau" then
			local m = loadModule(SHARED .. "Mobs/" .. file)
			mobs[m.id] = m
		end
	end

	local function constant(): number
		return 0.5
	end

	-- A killer that chases straight away (no stalk) and never attacks (the survivor stays out
	-- of reach), with the given chase limit; a wide territory so the leash never decides.
	local function chaser(limit: any?): any
		local k = table.clone(archetypes.masked_slasher)
		k.behavior = table.clone(k.behavior)
		k.behavior.stalk = nil
		k.behavior.loseTargetAfter = 60
		k.territory = { radius = 1000, leash = 2 }
		k.chaseLimit = limit
		return k
	end

	-- One killer tick at x (on the X axis), the survivor `ahead` studs further on.
	local function killerStep(b: any, now: number, x: number, ahead: number?, home: any?): any
		local visible = {}
		if ahead then
			table.insert(
				visible,
				{ id = "p1", pos = V(x + ahead, 0, 0), dist = ahead, watching = false, sprinting = true }
			)
		end
		return KillerBrain.step(b, {
			now = now,
			dt = 0.1,
			pos = V(x, 0, 0),
			home = home or V(0, 0, 0),
			radius = 1000,
			wanderPoints = {},
			visible = visible,
			heard = nil,
			stunned = false,
		})
	end

	test("OT-280 mirrors: the brains' cooldown and the schema ranges match Config.ChaseLimit", function()
		eq(KillerBrain.BreakOffCooldown, Config.ChaseLimit.Cooldown, "KillerBrain.BreakOffCooldown")
		eq(MobBrain.BreakOffCooldown, Config.ChaseLimit.Cooldown, "MobBrain.BreakOffCooldown")
		local r = KillerSchema.ChaseLimitRange
		eq(r.distance[1], Config.ChaseLimit.Distance[1], "distance min")
		eq(r.distance[2], Config.ChaseLimit.Distance[2], "distance max")
		eq(r.seconds[1], Config.ChaseLimit.Seconds[1], "seconds min")
		eq(r.seconds[2], Config.ChaseLimit.Seconds[2], "seconds max")
		eq(r.cooldown[1], Config.ChaseLimit.CooldownRange[1], "cooldown min")
		eq(r.cooldown[2], Config.ChaseLimit.CooldownRange[2], "cooldown max")
	end)

	test("OT-280 killer: a chase past its distance limit returns home and clears the target", function()
		local b = KillerBrain.new(chaser({ distance = 60 }), constant)
		local intent = killerStep(b, 0, 0, 40)
		eq(intent.state, "chase", "sees the survivor and chases")
		local x, now = 0, 0
		while x <= 60 do
			now += 0.1
			x += 1.7
			intent = killerStep(b, now, x, 40)
			if x <= 60 then
				eq(intent.state, "chase", `still chasing at {x}`)
			end
		end
		eq(intent.state, "return", "past 60 studs from where the chase began")
		eq(intent.targetId, nil, "the target is dropped")
		check(intent.moveTo ~= nil and intent.moveTo.X == 0 and intent.moveTo.Z == 0, "it walks home")
	end)

	test("OT-280 killer: no re-acquire at the boundary or at home until the cooldown has passed", function()
		local b = KillerBrain.new(chaser({ distance = 60, cooldown = 6 }), constant)
		killerStep(b, 0, 0, 40)
		local now, x = 0, 0
		while b.state ~= "return" do
			now += 0.1
			x += 1.7
			killerStep(b, now, x, 40)
			check(now < 10, "never broke off")
		end
		local brokeAt = now
		-- the survivor stands right there, in sight and in the territory, for the whole cooldown
		while now < brokeAt + 5.9 do
			now += 0.1
			local intent = killerStep(b, now, x, 20)
			eq(intent.state, "return", `re-acquired the broken-off survivor at +{now - brokeAt}s`)
			eq(intent.targetId, nil, "no target while ignoring")
		end
		-- another survivor may be chased at once
		local other = KillerBrain.new(chaser({ distance = 60 }), constant)
		killerStep(other, 0, 0, 40)
		-- after the cooldown, the same survivor may be noticed again
		now = brokeAt + 6.1
		local intent = killerStep(b, now, x, 20)
		eq(intent.state, "chase", "noticed again after the cooldown")
		-- home before the cooldown is over: still ignored until it is (no flicker at home)
		local c = KillerBrain.new(chaser({ distance = 60, cooldown = 60 }), constant)
		killerStep(c, 0, 0, 40)
		now, x = 0, 0
		while c.state ~= "return" do
			now += 0.1
			x += 1.7
			killerStep(c, now, x, 40)
		end
		killerStep(c, now + 0.1, 0, nil) -- home, nobody in sight: wander
		eq(c.state, "wander", "home again")
		eq(killerStep(c, now + 0.2, 0, 20).state, "wander", "home: still ignoring for the cooldown")
		eq(killerStep(c, now + 61, 0, 20).state, "chase", "after the cooldown: noticed again")
	end)

	test("OT-280 killer: a seconds limit; the current attack always finishes first", function()
		local b = KillerBrain.new(chaser({ seconds = 5 }), constant)
		killerStep(b, 0, 100, 40)
		local intent = killerStep(b, 4.9, 100, 40)
		eq(intent.state, "chase", "inside 5 s")
		intent = killerStep(b, 5.1, 100, 40)
		eq(intent.state, "return", "past 5 s")

		-- the limit passes during a windup: the windup, strike and recovery all play out
		local k = chaser({ seconds = 3 })
		local a = KillerBrain.new(k, constant)
		killerStep(a, 0, 100, 40)
		intent = killerStep(a, 2.9, 100, 1) -- in reach: wind up
		eq(intent.state, "windup", "winds up")
		local states: { [string]: boolean } = {}
		local now = 2.9
		while a.state ~= "return" and now < 20 do
			now += 0.05
			intent = killerStep(a, now, 100, 1)
			states[intent.state] = true
		end
		check(states.attack and states.recover, "the strike and recovery played out before breaking off")
		eq(a.state, "return", "then it breaks off")
		eq(a.attack, nil, "no attack left pending")
	end)

	test("OT-280 killer: no chase limit keeps today's leash behaviour", function()
		local plain = archetypes.masked_slasher
		check(plain.chaseLimit ~= nil, "the Masked Slasher has a tuned limit")
		local k = chaser(nil)
		k.territory = { radius = 100, leash = 1.5 } -- leash 150 studs from home
		local b = KillerBrain.new(k, constant)
		killerStep(b, 0, 0, 40)
		local now, x = 0, 0
		while x < 149 do
			now += 0.1
			x += 1.7
			local intent = KillerBrain.step(b, {
				now = now,
				dt = 0.1,
				pos = V(x, 0, 0),
				home = V(0, 0, 0),
				radius = 100,
				wanderPoints = {},
				visible = { { id = "p1", pos = V(x + 40, 0, 0), dist = 40, watching = false, sprinting = true } },
				heard = nil,
				stunned = false,
			})
			if x < 149 then
				eq(intent.state, "chase", `no limit: still chasing at {x}`)
			end
		end
		local intent = KillerBrain.step(b, {
			now = now + 0.1,
			dt = 0.1,
			pos = V(152, 0, 0),
			home = V(0, 0, 0),
			radius = 100,
			wanderPoints = {},
			visible = { { id = "p1", pos = V(192, 0, 0), dist = 40, watching = false, sprinting = true } },
			heard = nil,
			stunned = false,
		})
		eq(intent.state, "return", "the territory leash still applies")
	end)

	-- A mob tick at x; the player `ahead` studs further on (lit, in aggro).
	local function mobStep(b: any, now: number, x: number, ahead: number?): any
		local visible = {}
		if ahead then
			table.insert(visible, { id = "p1", pos = V(x + ahead, 0, 0), dist = ahead, lit = true })
		end
		return MobBrain.step(b, {
			now = now,
			pos = V(x, 0, 0),
			home = V(0, 0, 0),
			nearestPlayerDistance = ahead or 200,
			config = Config.Mobs,
			visible = visible,
		})
	end

	local function mobWith(limit: any?): any
		local m = table.clone(mobs.hollowed)
		m.senses = table.clone(m.senses)
		m.senses.leash = 500
		m.senses.aggroLit = 60
		m.chaseLimit = limit
		return m
	end

	test("OT-280 mob: past its limit it walks home, drops the target and does not re-acquire", function()
		local b = MobBrain.new(mobWith({ distance = 40 }), constant)
		local intent = mobStep(b, 0, 0, 20)
		eq(intent.state, "chase", "chases")
		local now, x = 0, 0
		while x <= 40 do
			now += 0.1
			x += 1.5
			intent = mobStep(b, now, x, 20)
		end
		eq(intent.state, "wander", "broke off")
		eq(intent.targetId, nil, "target dropped")
		check(intent.moveTo ~= nil and intent.moveTo.X == 0, "walks home")
		local brokeAt = now
		while now < brokeAt + 5.9 do
			now += 0.1
			intent = mobStep(b, now, x, 5)
			check(intent.state ~= "chase" and intent.state ~= "attack", "re-acquired at the boundary")
			eq(intent.targetId, nil, "no target while returning")
		end
		-- unset: today's behaviour, it keeps chasing well past 40 studs
		local plain = MobBrain.new(mobWith(nil), constant)
		mobStep(plain, 0, 0, 20)
		now, x = 0, 0
		while x <= 100 do
			now += 0.1
			x += 1.5
			intent = mobStep(plain, now, x, 20)
		end
		eq(intent.state, "chase", "no limit: still chasing at 100 studs")
	end)

	test("OT-280 schemas: valid limits pass; zero, negative, tiny or unknown keys fail", function()
		local function killerErrs(limit: any): { string }
			local k = table.clone(archetypes.masked_slasher)
			k.chaseLimit = limit
			local _, errs = KillerSchema.validate(k, abilityIds, Sounds)
			local out = {}
			for _, e in errs do
				if string.find(e, "chaseLimit", 1, true) then
					table.insert(out, e)
				end
			end
			return out
		end
		local function mobErrs(limit: any): { string }
			local m = table.clone(mobs.hollowed)
			m.chaseLimit = limit
			local _, errs = MobSchema.validate(m, ctx.ItemDb, Sounds, ctx.Weapons, Config, MobSchema.BehaviorTypes)
			local out = {}
			for _, e in errs do
				if string.find(e, "chaseLimit", 1, true) then
					table.insert(out, e)
				end
			end
			return out
		end
		for _, errs in { killerErrs, mobErrs } do
			eq(#errs(nil), 0, "unset is valid")
			eq(#errs({ distance = 120 }), 0, "a distance")
			eq(#errs({ seconds = 20, cooldown = 8 }), 0, "seconds and a cooldown")
			check(#errs({ distance = 0 }) > 0, "zero distance")
			check(#errs({ distance = -50 }) > 0, "negative distance")
			check(#errs({ seconds = 0 }) > 0, "zero seconds")
			check(#errs({ seconds = -3 }) > 0, "negative seconds")
			check(#errs({ distance = 5 }) > 0, "a few studs is no chase")
			check(#errs({ distance = 100, cooldown = 0 }) > 0, "zero cooldown")
			check(#errs({ cooldown = 5 }) > 0, "a cooldown alone")
			check(#errs({ distance = 100, range = 3 }) > 0, "unknown key")
			check(#errs(5) > 0, "not a table")
		end
	end)

	test("OT-280 tuning: every killer has a limit below its old reach; long-leash mobs too", function()
		-- old reach: territory radius (the map marker's, where one overrides) x leash
		local reach = {
			thornmother = 200 * 1.8,
			masked_slasher = 200 * 1.8,
			trapper = 125 * 1.6,
			butcher = 80 * 1.5,
			carnival_clown = 60 * 1.6,
			killer_doll = 40 * 1.5,
			phantom_bride = 43 * 1.6,
			shade = 58 * 1.6,
			jack_in_the_box = 52 * 1.35,
			windup_mayor = 88 * 1.45,
		}
		for id, old in reach do
			local k = archetypes[id]
			check(k ~= nil, id .. " exists")
			if k then
				local ok, errs = KillerSchema.validate(k, abilityIds, Sounds)
				check(ok, id .. ": " .. table.concat(errs, "; "))
				local d = k.chaseLimit and k.chaseLimit.distance
				check(type(d) == "number" and d < old, `{id}: limit {d} not below old reach {old}`)
				-- a real chase: a few seconds at its run speed at least
				check(type(d) == "number" and d >= 3 * k.movement.runSpeed, `{id}: limit {d} is trivial`)
			end
		end
		check(archetypes.thornmother.chaseLimit.distance >= 150, "roaming bosses still give a real chase")
		check(
			archetypes.killer_doll.chaseLimit.distance < archetypes.butcher.chaseLimit.distance,
			"small territories break off sooner"
		)
		for _, id in { "hollowed", "dust_coyote", "gremlin" } do
			local m = mobs[id]
			check(
				m.chaseLimit ~= nil and m.chaseLimit.distance < m.senses.leash,
				id .. ": a chase limit inside its leash"
			)
			local ok, errs = MobSchema.validate(m, ctx.ItemDb, Sounds, ctx.Weapons, Config, MobSchema.BehaviorTypes)
			check(ok, id .. ": " .. table.concat(errs, "; "))
		end
	end)
end
