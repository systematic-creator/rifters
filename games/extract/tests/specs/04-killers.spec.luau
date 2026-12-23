-- Tests: killers
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local KILLERS_DIR = _ExtractTestCtx.KILLERS_DIR
	local KillerBrain = _ExtractTestCtx.KillerBrain
	local KillerSchema = _ExtractTestCtx.KillerSchema
	local LightingPresets = _ExtractTestCtx.LightingPresets
	local LootTables = _ExtractTestCtx.LootTables
	local ManifestSchema = _ExtractTestCtx.ManifestSchema
	local MapList = _ExtractTestCtx.MapList
	local Sounds = _ExtractTestCtx.Sounds
	local abilityIds = _ExtractTestCtx.abilityIds
	local abilityMods = _ExtractTestCtx.abilityMods
	local archetypeFiles = _ExtractTestCtx.archetypeFiles
	local archetypes = _ExtractTestCtx.archetypes
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local killerIds = _ExtractTestCtx.killerIds
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local seeded = _ExtractTestCtx.seeded
	local slasher = _ExtractTestCtx.slasher
	local test = _ExtractTestCtx.test

	print("killers")

	test("every killer archetype validates and its file is named after its id", function()
		check(#killerIds >= 1, "at least one archetype")
		for id, k in archetypes do
			local ok, errs = KillerSchema.validate(k, abilityIds, Sounds)
			check(ok, id .. ": " .. table.concat(errs, "; "))
			eq(archetypeFiles[id], id .. ".luau", "file name")
		end
		for id, mod in abilityMods do
			check(type(mod.new) == "function", "ability " .. id .. " needs new(ctx, params)")
		end
	end)

	test("killer schema rejects broken archetypes", function()
		local function broken(edit: (any) -> ()): boolean
			local k = loadModule(KILLERS_DIR .. "/masked_slasher.luau")
			edit(k)
			return (KillerSchema.validate(k, abilityIds, Sounds))
		end
		check(not broken(function(k)
			k.attacks = {}
		end), "no attacks")
		check(not broken(function(k)
			k.abilities = { { id = "does_not_exist" } }
		end), "unknown ability")
		check(not broken(function(k)
			k.movement.mode = "blink"
		end), "blink without the blink ability")
		check(not broken(function(k)
			k.sounds.chase = "made_up_sound"
		end), "unknown sound")
		check(not broken(function(k)
			k.toughness.health = 10
		end), "too fragile")
		check(not broken(function(k)
			k.toughness.stunImmunitySeconds = 0
		end), "stun-lockable")
		check(not broken(function(k)
			k.attacks[1].damage = 100
		end), "one-hit kill")
		check(not broken(function(k)
			k.movement.runSpeed = 22
		end), "faster than a sprinting survivor")
	end)

	local V = roblox.Vector3.new
	local HOME = V(0, 3, 0)

	local function brainWith(): any
		return KillerBrain.new(slasher, seeded(7))
	end

	local function percept(now: number, pos: any, visible: { any }?, extra: { [string]: any }?): any
		local p = {
			now = now,
			dt = 0.1,
			pos = pos,
			home = HOME,
			radius = 100,
			wanderPoints = { V(20, 3, 0), V(-20, 3, 30) },
			visible = visible or {},
			heard = nil,
			stunned = false,
			knockedOut = false,
			dead = false,
		}
		for k, v in extra or {} do
			p[k] = v
		end
		return p
	end

	local function seen(dist: number, opts: { [string]: any }?): any
		local s = { id = 1, pos = V(dist, 3, 0), dist = dist, watching = false, sprinting = false }
		for k, v in opts or {} do
			s[k] = v
		end
		return s
	end

	test("brain: wanders inside its territory", function()
		local b = brainWith()
		local i = KillerBrain.step(b, percept(0, HOME))
		eq(i.state, "wander", "state")
		eq(i.speed, slasher.movement.walkSpeed, "walk speed")
		check(i.moveTo ~= nil, "has a wander goal")
	end)

	test("brain: hearing a noise -> investigate", function()
		local b = brainWith()
		local i = KillerBrain.step(b, percept(0, HOME, {}, { heard = V(40, 3, 40) }))
		eq(i.state, "investigate", "state")
		check(i.moveTo and (i.moveTo - V(40, 3, 40)).Magnitude < 0.01, "goes to the noise")
	end)

	test("brain: first sight -> stalk; holds in the band, approaches from afar", function()
		local b = brainWith()
		local i = KillerBrain.step(b, percept(0, HOME, { seen(25) }))
		eq(i.state, "stalk", "stalks first")
		eq(i.speed, 0, "holds inside the comfort band")
		i = KillerBrain.step(b, percept(0.1, HOME, { seen(45) }))
		eq(i.state, "stalk", "still stalking")
		eq(i.speed, slasher.movement.stalkSpeed, "creeps closer when far")
	end)

	test("brain: stalk breaks into a chase (close, sprint, stare, timeout)", function()
		local b = brainWith()
		KillerBrain.step(b, percept(0, HOME, { seen(25) }))
		eq(KillerBrain.step(b, percept(0.1, HOME, { seen(10) })).state, "chase", "too close")

		b = brainWith()
		KillerBrain.step(b, percept(0, HOME, { seen(25) }))
		eq(KillerBrain.step(b, percept(0.1, HOME, { seen(25, { sprinting = true }) })).state, "chase", "sprinting")

		b = brainWith()
		KillerBrain.step(b, percept(0, HOME, { seen(25) }))
		local t = 0
		local i = KillerBrain.step(b, percept(0.1, HOME, { seen(25, { watching = true }) }))
		eq(i.speed, 0, "freezes while watched")
		while i.state == "stalk" and t < 10 do
			t += 0.1
			i = KillerBrain.step(b, percept(0.1 + t, HOME, { seen(25, { watching = true }) }))
		end
		eq(i.state, "chase", "stared at too long")
		check(t >= slasher.behavior.stalk.watchedBreakSeconds - 0.2, "only after watchedBreakSeconds")

		b = brainWith()
		KillerBrain.step(b, percept(0, HOME, { seen(25) }))
		i = KillerBrain.step(b, percept(slasher.behavior.stalk.maxSeconds + 0.1, HOME, { seen(25) }))
		eq(i.state, "chase", "stalk timeout")
	end)

	test("brain: chase -> windup -> lunge -> recover -> chase", function()
		local b = brainWith()
		local lunge = slasher.attacks[1]
		KillerBrain.provoke(b, 1, V(20, 3, 0), 0)
		local i = KillerBrain.step(b, percept(0, HOME, { seen(20) }))
		eq(i.state, "chase", "provoked")
		eq(i.speed, slasher.movement.runSpeed, "run speed")
		i = KillerBrain.step(b, percept(0.1, HOME, { seen(8) }))
		eq(i.state, "windup", "in trigger range")
		eq(i.speed, slasher.movement.windupSpeed, "slows to telegraph")
		i = KillerBrain.step(b, percept(0.1 + lunge.windup + 0.01, HOME, { seen(8) }))
		eq(i.state, "attack", "lunges")
		eq(i.speed, lunge.lungeSpeed, "lunge speed")
		local reach = (i.moveTo - HOME).Magnitude
		check(math.abs(reach - lunge.lungeSpeed * lunge.lungeTime) < 0.01, "lunge distance")
		local t = 0.1 + lunge.windup + 0.01 + lunge.lungeTime + 0.01
		i = KillerBrain.step(b, percept(t, HOME, { seen(8) }))
		eq(i.state, "recover", "recovers after the lunge")
		eq(i.speed, slasher.movement.recoverSpeed, "slow while recovering")
		i = KillerBrain.step(b, percept(t + lunge.recovery + 0.01, HOME, { seen(8) }))
		eq(i.state, "chase", "back to chase")
		check(i.state ~= "windup", "cooldown blocks an instant second lunge")
		i = KillerBrain.step(b, percept(t + lunge.cooldown + 0.01, HOME, { seen(8) }))
		eq(i.state, "windup", "attacks again after the cooldown")
	end)

	test("brain: loses the target -> investigate -> wander", function()
		local b = brainWith()
		KillerBrain.provoke(b, 1, V(30, 3, 0), 0)
		KillerBrain.step(b, percept(0, HOME, { seen(30) }))
		local i = KillerBrain.step(b, percept(slasher.behavior.loseTargetAfter + 0.5, HOME))
		eq(i.state, "investigate", "searches the last seen spot")
		check(i.moveTo and (i.moveTo - V(30, 3, 0)).Magnitude < 0.01, "goes to last seen position")
		local at = V(30, 3, 0)
		local t = slasher.behavior.loseTargetAfter + 1
		i = KillerBrain.step(b, percept(t, at))
		eq(i.state, "investigate", "lingers")
		i = KillerBrain.step(b, percept(t + slasher.behavior.investigateLinger + 0.1, at))
		eq(i.state, "wander", "gives up")
	end)

	test("brain: territory leash -> return -> wander", function()
		local b = brainWith()
		KillerBrain.provoke(b, 1, V(300, 3, 0), 0)
		local far = V(100 * slasher.territory.leash + 5, 3, 0)
		local i = KillerBrain.step(
			b,
			percept(0.1, far, { { id = 1, pos = V(300, 3, 0), dist = 10, watching = false, sprinting = false } })
		)
		eq(i.state, "return", "leashed")
		check(i.moveTo and (i.moveTo - HOME).Magnitude < 0.01, "heads home")
		i = KillerBrain.step(b, percept(1, V(10, 3, 0)))
		eq(i.state, "wander", "home again")
	end)

	test("brain: stunned, knockout and dead override everything", function()
		local b = brainWith()
		KillerBrain.provoke(b, 1, V(10, 3, 0), 0)
		local i = KillerBrain.step(b, percept(0.1, HOME, { seen(10) }, { stunned = true }))
		eq(i.state, "stunned", "stunned")
		eq(i.speed, 0, "cannot move")
		i = KillerBrain.step(b, percept(0.2, HOME, { seen(10) }))
		eq(i.state, "chase", "resumes the chase")
		i = KillerBrain.step(b, percept(0.3, HOME, {}, { knockedOut = true }))
		eq(i.state, "knockout", "knockout")
		check(i.moveTo == nil and i.speed == 0 and i.attack == nil, "a downed killer neither moves nor attacks")
		i = KillerBrain.step(b, percept(5, HOME, { seen(5) }, { knockedOut = true, stunned = true }))
		eq(i.state, "knockout", "knockout beats stunned, and a survivor in sight changes nothing")
		i = KillerBrain.step(b, percept(20.3, HOME, { seen(10) }))
		eq(i.state, "chase", "up again: straight into the chase when a survivor is in sight")
		local quiet = brainWith()
		KillerBrain.step(quiet, percept(0.1, HOME, {}, { knockedOut = true }))
		eq(KillerBrain.step(quiet, percept(50, HOME)).state, "wander", "up again with nobody around: wander")
		local dead = brainWith()
		i = KillerBrain.step(dead, percept(0.1, HOME, {}, { dead = true, knockedOut = true }))
		eq(i.state, "dead", "dead beats knockout")
		check(i.moveTo == nil and i.speed == 0, "dead does nothing")
		eq(KillerBrain.step(dead, percept(300, HOME)).state, "wander", "a respawned brain wanders")
		local old = brainWith()
		eq(
			KillerBrain.step(old, percept(0.1, HOME, {}, { retreating = true })).state,
			"knockout",
			"old percept = knockout"
		)
	end)

	test("brain: a knockout drops an attack in progress and never resumes it", function()
		local b = brainWith()
		KillerBrain.provoke(b, 1, V(5, 3, 0), 0)
		local i = KillerBrain.step(b, percept(0.1, HOME, { seen(5) }))
		eq(i.state, "windup", "winding up")
		i = KillerBrain.step(b, percept(0.2, HOME, { seen(5) }, { knockedOut = true }))
		eq(i.state, "knockout", "down")
		eq(b.attack, nil, "the attack is forgotten")
		i = KillerBrain.step(b, percept(20.3, HOME, { seen(30) }))
		eq(i.state, "chase", "it gets up chasing, not mid-attack")
		eq(i.attack, nil, "no half-finished attack on getting up")
	end)

	test("ability burst: speeds up mid-chase, respects cooldown", function()
		local params = slasher.abilities[1]
		local now, dist = 0, 20
		local overrides, cleared = 0, 0
		local ctx = {
			now = function()
				return now
			end,
			targetDistance = function()
				return dist
			end,
			setSpeedOverride = function(speed: number, seconds: number)
				eq(speed, params.speed, "burst speed")
				eq(seconds, params.duration, "burst duration")
				overrides += 1
			end,
			clearSpeedOverride = function()
				cleared += 1
			end,
			setAttribute = function() end,
			after = function() end,
		}
		local h = abilityMods.burst.new(ctx, params)
		h.tick(0.1, { state = "chase" })
		eq(overrides, 1, "bursts at mid range")
		now = 1
		h.tick(0.1, { state = "chase" })
		eq(overrides, 1, "cooldown")
		now = params.cooldown + 0.1
		dist = 5
		h.tick(0.1, { state = "chase" })
		eq(overrides, 1, "not when already close")
		dist = 20
		h.tick(0.1, { state = "stalk" })
		eq(overrides, 1, "only while chasing")
		h.tick(0.1, { state = "chase" })
		eq(overrides, 2, "bursts again after the cooldown")
		h.onState("chase", "recover")
		eq(cleared, 1, "leaving the chase ends the burst")
	end)

	local function abilityParams(killerId: string, abilityId: string): any
		for _, a in archetypes[killerId].abilities do
			if a.id == abilityId then
				return a
			end
		end
		error(`{killerId} has no ability {abilityId}`)
	end

	test("ability laugh: reveals nearby survivors with an audible tell, on a cooldown", function()
		local params = abilityParams("carnival_clown", "laugh")
		local now = 0
		local near, far, gone = {}, {}, {}
		local positions = {
			[near] = V(20, 3, 0),
			[far] = V(params.radius + 20, 3, 0),
			-- `gone` has no character: positionOf returns nil
		}
		local sounds, noises, reveals = {}, {}, {}
		local ctx = {
			now = function()
				return now
			end,
			position = function()
				return V(0, 3, 0)
			end,
			players = function()
				return { near, far, gone }
			end,
			positionOf = function(p: any)
				return positions[p]
			end,
			playSound = function(name: string)
				table.insert(sounds, name)
			end,
			noise = function(_pos: any, r: number)
				table.insert(noises, r)
			end,
			reveal = function(p: any)
				table.insert(reveals, p)
			end,
			setAttribute = function() end,
			after = function() end,
		}
		local h = abilityMods.laugh.new(ctx, params)
		h.tick(0.1, { state = "wander" })
		eq(#sounds, 0, "no laugh right after spawning")
		now = params.firstDelay + 0.1
		h.tick(0.1, { state = "chase" })
		eq(#sounds, 1, "laughs when a survivor is in range")
		eq(sounds[1], "clown_laugh", "laugh sound")
		eq(noises[1], params.noiseRadius, "laugh is a noise ping")
		eq(#reveals, 1, "reveals at once")
		eq(reveals[1], near, "reveals the survivor in range, not the far one")
		now += params.revealInterval + 0.01
		positions[near] = V(params.radius + 40, 3, 0) -- ran out of range: still revealed
		h.tick(0.1, { state = "chase" })
		eq(#reveals, 2, "keeps revealing during the window")
		eq(reveals[2], near, "same survivor")
		now = params.firstDelay + params.revealSeconds + 0.5
		h.tick(0.1, { state = "chase" })
		eq(#reveals, 2, "reveal window ends")
		eq(#sounds, 1, "cooldown")
		now = params.firstDelay + params.cooldown + 0.5
		h.tick(0.1, { state = "chase" })
		eq(#sounds, 1, "no laugh with nobody in range")
		positions[near] = V(10, 3, 0)
		h.tick(0.1, { state = "windup" })
		eq(#sounds, 1, "no laugh mid-attack")
		h.tick(0.1, { state = "investigate" })
		eq(#sounds, 2, "laughs again after the cooldown")
		h.onState("investigate", "retreat")
		now += params.revealInterval + 0.01
		h.tick(0.1, { state = "wander" })
		eq(#reveals, 3, "driven off: the reveal stops")
	end)

	test("ability erratic: lurch, stumble, steady while chasing", function()
		local params = abilityParams("carnival_clown", "erratic")
		local now, dist = 0, 20
		local speeds: { number } = {}
		local cleared = 0
		local ctx = {
			now = function()
				return now
			end,
			targetDistance = function()
				return dist
			end,
			setSpeedOverride = function(speed: number, seconds: number)
				check(seconds > 0, "override needs a duration")
				table.insert(speeds, speed)
			end,
			clearSpeedOverride = function()
				cleared += 1
			end,
			setAttribute = function() end,
		}
		local h = abilityMods.erratic.new(ctx, params)
		h.tick(0.1, { state = "stalk" })
		eq(#speeds, 0, "only while chasing")
		h.tick(0.1, { state = "chase" })
		eq(speeds[1], params.lurchSpeed, "starts with a lurch")
		check(params.lurchSpeed < 25, "lurch is no faster than a burst")
		h.tick(0.1, { state = "chase" })
		eq(#speeds, 1, "a lurch lasts")
		now += params.lurchSeconds[2] + 0.01
		h.tick(0.1, { state = "chase" })
		eq(speeds[2], params.stumbleSpeed, "then a stumble")
		now += params.stumbleSeconds[2] + 0.01
		h.tick(0.1, { state = "chase" })
		eq(#speeds, 2, "then a steady stretch (no override)")
		now += params.steadySeconds[2] + 0.01
		dist = params.minDistance - 1
		h.tick(0.1, { state = "chase" })
		eq(#speeds, 2, "no lurch in swipe range")
		dist = params.maxDistance + 1
		h.tick(0.1, { state = "chase" })
		eq(#speeds, 2, "no lurch when the target is far")
		dist = 20
		h.tick(0.1, { state = "chase" })
		eq(speeds[3], params.lurchSpeed, "lurches again")
		h.onState("chase", "windup")
		eq(cleared, 1, "leaving the chase ends the weave")
		h.tick(0.1, { state = "chase" })
		eq(speeds[4], params.lurchSpeed, "a new chase starts fresh")
	end)

	test("ability still_when_watched: freezes mid-chase while looked at", function()
		local params = abilityParams("killer_doll", "still_when_watched")
		local watched = false
		local overrides: { number } = {}
		local cleared = 0
		local ctx = {
			isWatched = function()
				return watched
			end,
			setSpeedOverride = function(speed: number, seconds: number)
				eq(seconds, params.freezeSeconds, "short freeze, renewed every tick")
				table.insert(overrides, speed)
			end,
			clearSpeedOverride = function()
				cleared += 1
			end,
			setAttribute = function() end,
		}
		local h = abilityMods.still_when_watched.new(ctx, params)
		h.tick(0.1, { state = "chase" })
		eq(#overrides, 0, "moves while nobody looks")
		watched = true
		h.tick(0.1, { state = "stalk" })
		eq(#overrides, 0, "the stalk freeze is the brain's (freezeWhenWatched)")
		h.tick(0.1, { state = "chase" })
		h.tick(0.1, { state = "chase" })
		eq(#overrides, 2, "stays frozen while watched")
		eq(overrides[1], 0, "freeze is speed 0")
		watched = false
		h.tick(0.1, { state = "chase" })
		eq(cleared, 1, "moves again as soon as nobody looks")
		h.tick(0.1, { state = "chase" })
		eq(cleared, 1, "clears once")
		watched = true
		h.tick(0.1, { state = "chase" })
		h.onState("chase", "windup")
		eq(cleared, 2, "leaving the chase ends the freeze")
		check(archetypes.killer_doll.behavior.stalk.freezeWhenWatched, "the doll also freezes while stalking")
	end)

	test("ability music_box: plays near survivors or while stalking, on a cooldown", function()
		local params = abilityParams("killer_doll", "music_box")
		local now = 0
		local survivor = {}
		local pos: any = V(params.radius + 10, 3, 0)
		local sounds: { string } = {}
		local ctx = {
			now = function()
				return now
			end,
			position = function()
				return V(0, 3, 0)
			end,
			players = function()
				return { survivor }
			end,
			positionOf = function()
				return pos
			end,
			playSound = function(name: string)
				table.insert(sounds, name)
			end,
		}
		local h = abilityMods.music_box.new(ctx, params)
		pos = V(10, 3, 0)
		h.tick(0.1, { state = "wander" })
		eq(#sounds, 0, "not right after spawning")
		now = params.firstDelay + 0.1
		pos = V(params.radius + 10, 3, 0)
		h.tick(0.1, { state = "wander" })
		eq(#sounds, 0, "silent with nobody near")
		pos = V(10, 3, 0)
		h.tick(0.1, { state = "wander" })
		eq(#sounds, 1, "plays when a survivor is near")
		eq(sounds[1], "doll_music_box", "music box sound")
		h.tick(0.1, { state = "wander" })
		eq(#sounds, 1, "cooldown")
		now += params.cooldown + 0.1
		pos = nil -- no character
		h.tick(0.1, { state = "stalk" })
		eq(#sounds, 2, "plays while stalking")
		now += params.cooldown + 0.1
		pos = V(10, 3, 0)
		h.tick(0.1, { state = "stunned" })
		h.tick(0.1, { state = "retreat" })
		eq(#sounds, 2, "silent while stunned or driven off")
	end)

	test("ability traps: sets armed traps while wandering that slow and hurt, never kill", function()
		local params = abilityParams("trapper", "traps")
		check(params.damage <= 20, "a trap never deals more than 20")
		local now = 0
		local here = V(0, 3, 0)
		local survivor = {}
		local spos: any = V(500, 3, 0)
		local folder = roblox.Instance.new("Folder")
		local pending: { { at: number, fn: () -> () } } = {}
		local sounds, noises, damage, slows = {}, {}, {}, {}
		local ctx = {
			worldFolder = folder,
			now = function()
				return now
			end,
			position = function()
				return here
			end,
			players = function()
				return { survivor }
			end,
			positionOf = function()
				return spos
			end,
			after = function(seconds: number, fn: () -> ())
				table.insert(pending, { at = now + seconds, fn = fn })
			end,
			playSound = function(name: string)
				table.insert(sounds, name)
			end,
			noise = function(_pos: any, r: number)
				table.insert(noises, r)
			end,
			damagePlayer = function(_p: any, amount: number)
				table.insert(damage, amount)
			end,
			slowPlayer = function(_p: any, factor: number, seconds: number)
				table.insert(slows, { factor, seconds })
			end,
		}
		local function advance(seconds: number)
			now += seconds
			for i = #pending, 1, -1 do
				local job = pending[i]
				if job.at <= now then
					table.remove(pending, i)
					job.fn()
				end
			end
		end
		local h = abilityMods.traps.new(ctx, params)
		local function count(): number
			return #folder:GetChildren()
		end

		h.tick(0.1, { state = "wander" })
		eq(count(), 0, "not right after spawning")
		advance(params.firstDelay + 0.1)
		h.tick(0.1, { state = "chase" })
		eq(count(), 0, "not while chasing")
		h.tick(0.1, { state = "wander" })
		eq(count(), 1, "sets a trap while wandering")
		local part = folder:GetChildren()[1] :: any
		check(part.Anchored and not part.CanCollide, "anchored, no collision")
		check(math.abs(part.CFrame.Position.Y - (3 - params.groundOffset) - part.Size.Y / 2) < 1e-3, "on the ground")
		eq(part:GetAttribute("Armed"), false, "not armed at once")

		-- an unarmed trap does nothing
		spos = V(0, 3, 0)
		h.tick(0.1, { state = "recover" })
		eq(#damage, 0, "unarmed")
		spos = V(500, 3, 0)
		advance(params.armSeconds + 0.01)
		eq(part:GetAttribute("Armed"), true, "arms")
		eq(sounds[1], "trap_arm", "clicks when armed")

		-- spacing and interval
		advance(params.interval[2] + 0.1)
		h.tick(0.1, { state = "wander" })
		eq(count(), 1, "no second trap on top of the first")
		here = V(params.minSpacing + 1, 3, 0)
		h.tick(0.1, { state = "wander" })
		eq(count(), 2, "a second trap further along")
		h.tick(0.1, { state = "wander" })
		eq(count(), 2, "interval between traps")

		-- stepping on the armed trap
		spos = V(1, 3, 1)
		h.tick(0.1, { state = "chase" })
		eq(#damage, 1, "the trap snaps")
		eq(damage[1], params.damage, "trap damage")
		eq(slows[1][1], params.slowFactor, "slow factor")
		eq(slows[1][2], params.slowSeconds, "slow time")
		eq(noises[1], params.noiseRadius, "the snap is a noise")
		eq(count(), 1, "spent and removed")
		h.tick(0.1, { state = "chase" })
		eq(#damage, 1, "one snap per trap")

		-- at most maxTraps, the oldest goes first
		spos = V(500, 3, 0)
		for i = 2, params.maxTraps + 2 do
			advance(params.interval[2] + 0.1)
			here = V(params.minSpacing * 2 * i, 3, 0)
			h.tick(0.1, { state = "wander" })
		end
		eq(count(), params.maxTraps, "capped")
		eq(#h.traps(), params.maxTraps, "tracked list matches the parts")

		-- traps rust away
		advance(params.lifetime + 1)
		eq(count(), 0, "removed after their lifetime")
		eq(#h.traps(), 0, "and forgotten")
	end)

	test("ability stealth: fades while stalking, visible again before a chase", function()
		local params = abilityParams("phantom_bride", "stealth")
		local model = roblox.Instance.new("Model")
		local function newPart(name: string, transparency: number): any
			local p = roblox.Instance.new("Part")
			p.Name = name
			p.Transparency = transparency
			p.Parent = model
			return p
		end
		local root = newPart("HumanoidRootPart", 1)
		local body = newPart("Body", 0)
		local eye = newPart("Eye", 0)
		local ctx = { model = model, setAttribute = function() end }
		local h = abilityMods.stealth.new(ctx, params)
		h.tick(0.1, { state = "wander" })
		eq(body.Transparency, 0, "visible while wandering")
		h.onState("wander", "stalk")
		h.tick(0.1, { state = "stalk" })
		check(body.Transparency > 0 and body.Transparency < params.stalkTransparency, "fades gradually")
		for _ = 1, math.ceil(params.fadeSeconds / 0.1) + 2 do
			h.tick(0.1, { state = "stalk" })
		end
		check(math.abs(body.Transparency - params.stalkTransparency) < 1e-6, "faded to stalkTransparency")
		check(math.abs(eye.Transparency - params.eyeTransparency) < 1e-6, "the eyes stay faintly visible")
		eq(root.Transparency, 1, "the root stays invisible and untouched")
		h.onState("stalk", "chase")
		eq(body.Transparency, 0, "visible at once when the chase starts (the tell)")
		eq(eye.Transparency, 0, "eyes too")
		h.tick(0.1, { state = "chase" })
		eq(h.fade(), 0, "stays visible while chasing")
	end)

	test("ability blink: telegraphed short hop toward the last known spot, on a cooldown", function()
		local params = abilityParams("phantom_bride", "blink")
		check(Sounds[params.tellSound] ~= nil, "the blink tell is a known sound")
		local now = 0
		local here = V(0, 3, 0)
		local lastSeen: any = V(30, 3, 0)
		local wall = math.huge
		local pending: { { at: number, fn: () -> () } } = {}
		local sounds: { string } = {}
		local teleports: { any } = {}
		local ctx = {
			brain = { lastSeenPos = nil },
			now = function()
				return now
			end,
			position = function()
				return here
			end,
			target = function()
				return nil
			end,
			positionOf = function()
				return nil
			end,
			clearDistance = function(_from: any, _dir: any, dist: number)
				return math.min(dist, wall)
			end,
			teleportTo = function(pos: any)
				table.insert(teleports, pos)
				here = pos + V(0, params.groundOffset, 0)
			end,
			setAttribute = function() end,
			playSound = function(name: string)
				table.insert(sounds, name)
			end,
			after = function(seconds: number, fn: () -> ())
				table.insert(pending, { at = now + seconds, fn = fn })
			end,
		}
		ctx.brain.lastSeenPos = lastSeen
		local function advance(seconds: number)
			now += seconds
			for i = #pending, 1, -1 do
				local job = pending[i]
				if job.at <= now then
					table.remove(pending, i)
					job.fn()
				end
			end
		end
		local h = abilityMods.blink.new(ctx, params)
		h.onState("stalk", "chase")
		h.tick(0.1, { state = "chase" })
		eq(#sounds, 0, "not the instant a chase starts")
		advance(params.firstDelay + 0.1)
		h.tick(0.1, { state = "stalk" })
		eq(#sounds, 0, "only while chasing")
		h.tick(0.1, { state = "chase" })
		eq(sounds[1], params.tellSound, "tell first")
		eq(#teleports, 0, "no teleport during the tell")
		advance(params.tellSeconds + 0.01)
		eq(#teleports, 1, "blinks after the tell")
		local moved = teleports[1]
		check(math.abs(moved.X - params.blinkDistance) < 1e-6, "a short blink, at most blinkDistance")
		check(math.abs(moved.Y - (3 - params.groundOffset)) < 1e-6, "lands on the ground")

		h.tick(0.1, { state = "chase" })
		eq(#sounds, 1, "cooldown")

		-- never lands on top of the survivor
		advance(params.cooldown + 0.1)
		h.tick(0.1, { state = "chase" })
		advance(params.tellSeconds + 0.01)
		eq(#teleports, 2, "second blink")
		check(30 - teleports[2].X >= params.keepDistance - 1e-6, "keeps its distance")

		-- too close: no blink
		advance(params.cooldown + 0.1)
		h.tick(0.1, { state = "chase" })
		eq(#sounds, 2, "no blink when already close")

		-- a wall in the way: it stops short or does not blink at all
		here = V(0, 3, 0)
		wall = 1
		h.tick(0.1, { state = "chase" })
		advance(params.tellSeconds + 0.01)
		eq(#teleports, 2, "no phasing through walls")

		-- leaving the chase during the tell cancels the blink
		wall = math.huge
		advance(params.cooldown + 0.1)
		h.tick(0.1, { state = "chase" })
		h.onState("chase", "stunned")
		advance(params.tellSeconds + 0.01)
		eq(#teleports, 2, "cancelled by leaving the chase")
	end)

	test("manifest schema: killers and ambience are checked", function()
		local base = loadModule(GAME .. "/places/maps/forest_cabin/src/map/Manifest.luau")
		local function with(edit: (any) -> ()): boolean
			local m = table.clone(base)
			edit(m)
			return (ManifestSchema.validate(m, ItemDb, LootTables, LightingPresets, killerIds, Sounds))
		end
		check(with(function() end), "base manifest is valid")
		check(not with(function(m)
			m.killers = { { archetype = "nobody", count = 1 } }
		end), "unknown archetype")
		check(not with(function(m)
			m.threats = {}
		end), "old threats field")
		check(not with(function(m)
			m.ambience = { "made_up" }
		end), "unknown ambience sound")
		check(not with(function(m)
			m.killers = { { archetype = "masked_slasher", count = 9 } }
		end), "too many killers")
	end)

	-- Maps --------------------------------------------------------------------------------

	local MAPS_DIR = GAME .. "/places/maps"
	local mapDirs = {}
	for _, name in fs.readDir(MAPS_DIR) do
		if fs.isDir(MAPS_DIR .. "/" .. name) then
			table.insert(mapDirs, name)
		end
	end
	table.sort(mapDirs)

	local registered = {}
	for _, m in MapList do
		registered[m.id] = m
	end

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.MAPS_DIR = MAPS_DIR
	_ExtractTestCtx.V = V
	_ExtractTestCtx.mapDirs = mapDirs
	_ExtractTestCtx.registered = registered
end
