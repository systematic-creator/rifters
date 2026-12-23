-- Tests: OT-093 mob sounds
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Budget = _ExtractTestCtx.Budget
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local KillerBrain = _ExtractTestCtx.KillerBrain
	local LightingPresets = _ExtractTestCtx.LightingPresets
	local LootTables = _ExtractTestCtx.LootTables
	local MAPS_DIR = _ExtractTestCtx.MAPS_DIR
	local ManifestSchema = _ExtractTestCtx.ManifestSchema
	local MapList = _ExtractTestCtx.MapList
	local SHARED = _ExtractTestCtx.SHARED
	local Sounds = _ExtractTestCtx.Sounds
	local V = _ExtractTestCtx.V
	local Weighted = _ExtractTestCtx.Weighted
	local archetypes = _ExtractTestCtx.archetypes
	local buildEnv = _ExtractTestCtx.buildEnv
	local builtRoots = _ExtractTestCtx.builtRoots
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local killerIds = _ExtractTestCtx.killerIds
	local loadModule = _ExtractTestCtx.loadModule
	local luau = _ExtractTestCtx.luau
	local ot090Harness = _ExtractTestCtx.ot090Harness
	local roblox = _ExtractTestCtx.roblox
	local slasher = _ExtractTestCtx.slasher
	local test = _ExtractTestCtx.test

	-- OT-093: mob sound playback. The real MobSounds and MobRules with a fake `Sounds` table and
	-- fake Sound instances (Lune cannot play audio).
	local function mobSoundsHarness(soundsTable: any?)
		local v = roblox.Vector3
		local created: { any } = {}
		local fakeSounds = soundsTable
			or {
				fx_idle = { id = 1001, volume = 0.4, looped = true },
				fx_alert = { id = 1002, volume = 0.6, looped = false },
				fx_attack = { id = 1003, volume = 0.6, looped = false },
				fx_hurt = { id = 1004, volume = 0.5, looped = false },
				fx_death = { id = 1005, volume = 0.5, looped = false },
				fx_step = { id = 1006, volume = 0.3, looped = false },
				fx_silent = { id = nil, volume = 0.5, looped = false },
			}
		local pureEnv = table.clone(buildEnv)
		pureEnv.script = { Parent = { Weighted = "Weighted" } }
		pureEnv.require = function()
			return Weighted
		end
		local Rules = loadModule(SHARED .. "MobRules.luau", pureEnv)
		local env = table.clone(buildEnv)
		env.game = {
			GetService = function()
				return {
					WaitForChild = function()
						return {
							WaitForChild = function(_, key: string)
								return key
							end,
						}
					end,
				}
			end,
		}
		env.require = function(key: any)
			if key == "Sounds" then
				return fakeSounds
			elseif key == "MobRules" then
				return Rules
			end
			error("unexpected require " .. tostring(key))
		end
		env.Instance = {
			new = function(className: string)
				assert(className == "Sound", "MobSounds only creates Sounds")
				local s: { [string]: any } =
					{ ClassName = "Sound", IsPlaying = false, TimeLength = 0, destroyed = false }
				function s.Play(self: any)
					self.IsPlaying = true
				end
				function s.Stop(self: any)
					self.IsPlaying = false
				end
				function s.Destroy(self: any)
					self.destroyed, self.IsPlaying, self.Parent = true, false, nil
				end
				table.insert(created, s)
				return s
			end,
		}
		local MobSounds = loadModule(GAME .. "/shared/src/server/MobSounds.luau", env)
		local serial = 0
		local function mob(at: any, slots: { [string]: string }?): any
			serial += 1
			local m: { [string]: any } = {
				uid = serial,
				dormant = false,
				alive = true,
				root = { Position = at, Name = "HumanoidRootPart" },
				model = { Parent = true },
				data = {
					stats = { walkSpeed = 4 },
					sounds = slots or {
						idle = "fx_idle",
						alert = "fx_alert",
						attack = "fx_attack",
						hurt = "fx_hurt",
						death = "fx_death",
						step = "fx_step",
					},
				},
			}
			m.isAlive = function()
				return m.alive
			end
			return m
		end
		local function live(): { any }
			local out = {}
			for _, s in created do
				if not s.destroyed then
					table.insert(out, s)
				end
			end
			return out
		end
		return MobSounds, Rules, mob, created, live, v
	end

	test("OT-093: MobRules.soundsToMute mutes the farthest over the cap, newest first on a tie", function()
		local pureEnv = table.clone(buildEnv)
		pureEnv.script = { Parent = { Weighted = "Weighted" } }
		pureEnv.require = function()
			return Weighted
		end
		local Rules = loadModule(SHARED .. "MobRules.luau", pureEnv)
		eq(#Rules.soundsToMute({ 1, 2, 3 }, 12), 0, "under the cap: nothing")
		eq(#Rules.soundsToMute({}, 12), 0, "empty")
		local d = {}
		for i = 1, 13 do
			d[i] = i * 3
		end
		d[4] = 200
		local mute = Rules.soundsToMute(d, 12)
		eq(#mute, 1, "13 sounds, cap 12: one muted")
		eq(mute[1], 4, "the farthest")
		local tie = Rules.soundsToMute({ 5, 9, 9 }, 2)
		eq(tie[1], 3, "a tie mutes the newer sound")
		local many = Rules.soundsToMute({ 1, 50, 2, 40, 3 }, 3)
		table.sort(many)
		eq(table.concat(many, ","), "2,4", "two over the cap: the two farthest")
		eq(#Rules.soundsToMute({ 1, 2 }, 0), 2, "cap 0 mutes everything")
	end)

	test("OT-093: a nil sound id creates no Instance; an uploaded one is positional with a 60-stud roll-off", function()
		local MobSounds, _, mob, created, _, v = mobSoundsHarness()
		MobSounds.step(0, { v.zero })
		local quiet = mob(v.new(5, 0, 0), { hurt = "fx_silent", idle = "fx_silent", alert = "no_such_sound" })
		MobSounds.play(quiet, "hurt", 0)
		MobSounds.play(quiet, "alert", 0)
		MobSounds.play(quiet, "death", 0) -- no slot at all
		MobSounds.idle(quiet, 5, 0)
		eq(#created, 0, "nil id, unknown name or missing slot: no Instance at all")
		eq(MobSounds.count(), 0, "nothing playing")
		local m = mob(v.new(5, 0, 0))
		MobSounds.play(m, "hurt", 0)
		eq(#created, 1, "an uploaded id creates one Sound")
		local s = created[1]
		eq(s.Parent, m.root, "parented to the mob's root")
		eq(s.SoundId, "rbxassetid://1004", "the entry's id")
		eq(s.RollOffMaxDistance, 60, "60-stud roll-off")
		eq(s.RollOffMode, roblox.Enum.RollOffMode.InverseTapered, "inverse near, tapered to silence at 60")
		eq(s.Volume, 0.5, "volume from the Sounds entry")
		eq(s.Looped, false, "hurt is a one-shot")
		check(s.IsPlaying, "playing")
		-- a one-shot is removed once it has finished (its length, or 3 s at most)
		s.TimeLength = 0.4
		MobSounds.step(0.3, { v.zero })
		check(not s.destroyed, "still playing at 0.3 s")
		MobSounds.step(0.6, { v.zero })
		check(s.destroyed, "removed after its 0.4 s length")
		MobSounds.play(m, "death", 1)
		local death = created[2]
		MobSounds.step(3.9, { v.zero })
		check(not death.destroyed, "unknown length: kept up to 3 s")
		MobSounds.step(4.1, { v.zero })
		check(death.destroyed, "unknown length: removed after 3 s")
		eq(MobSounds.count(), 0, "nothing left")
	end)

	test("OT-093: never more than 12 mob sounds; the 13th mutes the farthest from any player", function()
		local MobSounds, _, mob, _, live, v = mobSoundsHarness()
		MobSounds.step(0, { v.zero, v.new(0, 0, 500) })
		local far = mob(v.new(55, 0, 0)) -- started first, but the farthest
		MobSounds.play(far, "alert", 0)
		local mobs = {}
		for i = 1, 11 do
			mobs[i] = mob(v.new(i * 3, 0, 0))
			MobSounds.play(mobs[i], "alert", 0)
		end
		eq(MobSounds.count(), 12, "twelve at the cap")
		local farSound = live()[1]
		eq(farSound.Parent, far.root, "the far mob's sound")
		local thirteenth = mob(v.new(10, 0, 3))
		MobSounds.play(thirteenth, "attack", 0)
		eq(MobSounds.count(), 12, "still twelve")
		check(farSound.destroyed, "the farthest was muted")
		local found = false
		for _, s in live() do
			if s.Parent == thirteenth.root then
				found = true
			end
		end
		check(found, "the nearer new sound plays")
		-- a new sound that is itself the farthest is the one muted
		local farther = mob(v.new(90, 0, 0))
		MobSounds.play(farther, "alert", 0)
		eq(MobSounds.count(), 12, "still twelve")
		for _, s in live() do
			check(s.Parent ~= farther.root, "the farthest new sound never plays")
		end
		MobSounds.reset()
	end)

	test("OT-093: the idle loop plays within 60 studs and stops beyond; dormant and dead mobs are silent", function()
		local MobSounds, _, mob, created, live, v = mobSoundsHarness()
		MobSounds.step(0, { v.zero })
		local m = mob(v.new(40, 0, 0))
		MobSounds.idle(m, 70, 0)
		eq(#created, 0, "no loop beyond 60 studs")
		MobSounds.idle(m, 40, 0.2)
		eq(#live(), 1, "the loop starts within 60 studs")
		eq(created[1].Looped, true, "idle is looped")
		MobSounds.idle(m, 45, 0.4)
		eq(#created, 1, "one loop per mob, not one per tick")
		MobSounds.idle(m, 61, 0.6)
		eq(#live(), 0, "beyond 60 studs the loop stops")
		MobSounds.idle(m, 30, 0.8)
		eq(#live(), 1, "back within range: it starts again")
		m.dormant = true
		MobSounds.step(1, { v.new(200, 0, 0) })
		eq(#live(), 0, "a dormant mob's loop stops")
		MobSounds.play(m, "hurt", 1.2)
		MobSounds.idle(m, 30, 1.2)
		MobSounds.footstep(m, 20, 1.2)
		eq(#live(), 0, "a dormant mob plays nothing")
		m.dormant = false
		MobSounds.idle(m, 30, 1.4)
		eq(#live(), 1, "awake again: the loop")
		m.alive = false
		MobSounds.step(1.6, { v.zero })
		eq(#live(), 0, "a dead mob's loop stops")
		MobSounds.reset()
	end)

	test("OT-093: footsteps only above walk speed, at most one per mob per 0.5 s, quiet", function()
		local MobSounds, _, mob, created, _, v = mobSoundsHarness()
		MobSounds.step(0, { v.zero })
		local m = mob(v.new(5, 0, 0))
		MobSounds.footstep(m, 4, 0)
		eq(#created, 0, "at walk speed: no step")
		MobSounds.footstep(m, 8, 0)
		eq(#created, 1, "faster than walking: a step")
		eq(created[1].Volume, 0.15, "half the entry's volume")
		MobSounds.footstep(m, 8, 0.2)
		MobSounds.footstep(m, 8, 0.4)
		eq(#created, 1, "not again within 0.5 s")
		MobSounds.footstep(m, 8, 0.5)
		eq(#created, 2, "again after 0.5 s")
		MobSounds.reset()
	end)

	test("OT-093: reset leaves no Sound behind and the module has no thread, connection or Debris", function()
		local MobSounds, _, mob, created, live, v = mobSoundsHarness()
		MobSounds.step(0, { v.zero })
		for i = 1, 6 do
			local m = mob(v.new(i * 4, 0, 0))
			MobSounds.idle(m, i * 4, 0)
			MobSounds.play(m, "alert", 0)
		end
		eq(MobSounds.count(), 12, "loops and one-shots playing")
		MobSounds.reset()
		eq(MobSounds.count(), 0, "nothing playing after reset")
		eq(#live(), 0, "every Sound destroyed")
		for _, s in created do
			check(s.destroyed and s.Parent == nil, "unparented and destroyed")
		end
		local src = fs.readFile(GAME .. "/shared/src/server/MobSounds.luau")
		for _, banned in { "task.spawn", "task.delay", "Heartbeat", ":Connect(", 'GetService("Debris")', ":AddItem(" } do
			check(string.find(src, banned, 1, true) == nil, `MobSounds: no {banned}`)
		end
		check(string.find(src, "rbxassetid://%d") == nil, "MobSounds: no hard-coded asset id")
		check(string.find(src, "--!strict", 1, true) == 1, "MobSounds is --!strict")
	end)

	test("OT-093: MobRuntime and MobDirector call MobSounds at the listed points", function()
		local runtime = fs.readFile(GAME .. "/shared/src/server/MobRuntime.luau")
		check(string.find(runtime, 'sound(mob, "alert", now)', 1, true) ~= nil, "alert where notice emits it")
		check(string.find(runtime, 'sound(mob, "attack", now)', 1, true) ~= nil, "attack at the windup start")
		check(
			string.find(runtime, 'sound(mob, if killed then "death" else "hurt", now())', 1, true) ~= nil,
			"hurt or death in takeHit"
		)
		local director = fs.readFile(GAME .. "/shared/src/server/MobDirector.luau")
		local _, steps = string.gsub(director, "MobSounds%.step%(", "")
		eq(steps, 1, "one MobSounds.step call per tick")
		check(string.find(director, "MobSounds.idle(mob, nearest, clock)", 1, true) ~= nil, "idle slot")
		check(string.find(director, "MobSounds.footstep(mob, speed, clock)", 1, true) ~= nil, "step slot")
		check(string.find(director, "MobSounds.reset()", 1, true) ~= nil, "reset at raid end")
	end)

	test("OT-093: with today's Sounds every mob sound is silent (no id is invented)", function()
		local realSounds = loadModule(SHARED .. "Sounds.luau")
		local MobSounds, _, mob, created, _, v = mobSoundsHarness(realSounds)
		MobSounds.step(0, { v.zero })
		local expected = 0
		for _, file in fs.readDir(SHARED .. "Mobs/") do
			if string.sub(file, -5) ~= ".luau" then
				continue
			end
			local data = loadModule(SHARED .. "Mobs/" .. file)
			for _, slot in { "idle", "alert", "attack", "hurt", "death", "step" } do
				local name = data.sounds and data.sounds[slot]
				local entry = name and realSounds[name]
				if entry and entry.id then
					expected += 1
				end
				local m = mob(v.new(5, 0, 0), data.sounds)
				if slot == "idle" then
					MobSounds.idle(m, 5, 0)
				elseif slot == "step" then
					MobSounds.footstep(m, 99, 0)
				else
					MobSounds.play(m, slot, 0)
				end
			end
		end
		eq(#created, expected, "Sound instances only for uploaded ids")
		if expected == 0 then
			print("       note: no mob sound has an id yet, so mobs stay silent until the lead uploads them")
		end
		MobSounds.reset()
	end)

	test("OT-090 follow-up: steering rays per active mob per tick stay within the section 11 budget", function()
		local data = table.clone(loadModule(SHARED .. "Mobs/training_dummy.luau"))
		data.id, data.spawn = "fixture", { weight = 1, respawn = { 20, 20 }, perMarkerMax = 5 }
		data.pack = { min = 14, max = 14, tether = 12 }
		local h = ot090Harness(data)
		local players = {}
		for i = 1, 4 do
			players[i] = h.player(i, roblox.Vector3.new(0, 0, i))
		end
		local director = h.start(14)
		director.step()
		eq(director.stats().alive, 14, "14 mobs at cap")
		for i, p in players do
			p.root.Position = roblox.Vector3.new(66 - 20, 0, i)
		end
		h.state.blockedSteer = true
		local rays, steps = 0, 0
		for tick = 1, 10 do
			h.setClock(tick * 0.2)
			local before = h.log.rays
			director.step()
			local stepped = director.stats().steps
			local tickRays = h.log.rays - before
			check(
				tickRays <= stepped * Budget.MaxSteeringRaysPerTickPerMob,
				`tick {tick}: {tickRays} steering rays for {stepped} mobs exceeds {Budget.MaxSteeringRaysPerTickPerMob} each`
			)
			rays += tickRays
			steps += stepped
		end
		check(steps > 0 and rays > 0, "mobs stepped and steered")
		director.stop()
		h.cleanup()
	end)

	-- t57u: mobs and killers were rarely seen (docs/mobs.md section 13, docs/killers.md "Pressure").
	local function mobMarker(x: number, z: number): any
		local part = roblox.Instance.new("Part")
		part.Position = roblox.Vector3.new(x, 0, z)
		return part
	end

	test("t57u: a far marker spawns nothing at raid start and spawns when the squad comes within the ring", function()
		local hollowed = loadModule(SHARED .. "Mobs/hollowed.luau")
		local h = ot090Harness(hollowed)
		local v = roblox.Vector3
		local p = h.player(1, v.zero)
		local far = mobMarker(300, 0)
		local director = h.start(1, { markers = { mobs = { far } } })
		for i = 0, 300 do
			h.setClock(i * 0.2)
			director.step()
		end
		eq(
			director.stats().total,
			0,
			"300 studs away: beyond the despawn radius, so no spawn (the old first wave spawned it and culled it)"
		)
		p.root.Position = v.new(230, 0, 0) -- 70 studs from the marker: inside the ring
		h.setClock(61)
		director.step()
		eq(director.stats().alive, 1, "inside the ring: it spawns")
		check(not h.made[1].dormant, "a fresh mob is awake (the ring is inside the dormant radius)")
		director.stop()
		h.cleanup()
		far:Destroy()
	end)

	test("t57u: mobs the squad leaves behind are culled, and new ones appear where it goes next", function()
		local hollowed = loadModule(SHARED .. "Mobs/hollowed.luau")
		local h = ot090Harness(hollowed)
		local v = roblox.Vector3
		local p = h.player(1, v.zero)
		local a, b = mobMarker(70, 0), mobMarker(1000, 0)
		local director = h.start(2, { markers = { mobs = { a, b } } })
		h.setClock(0)
		director.step()
		eq(director.stats().alive, 1, "the near marker spawned")
		p.root.Position = v.new(930, 0, 0) -- far from the first mob, 70 from the second marker
		h.setClock(0.2)
		director.step()
		h.setClock(5.2)
		director.step()
		eq(director.stats().alive, 2, "the squad's new surroundings fill within the spawn gap")
		h.setClock(40)
		director.step()
		eq(director.stats().alive, 1, "the first mob, 150+ studs behind for 20 s, is culled")
		eq(director.stats().total, 2, "culling never refunds the raid budget")
		director.stop()
		h.cleanup()
		a:Destroy()
		b:Destroy()
	end)

	test("t57u: at most one spawn event per gap, and the alive cap still holds", function()
		local hollowed = loadModule(SHARED .. "Mobs/hollowed.luau")
		local h = ot090Harness(hollowed)
		h.player(1, roblox.Vector3.zero)
		local markers = {}
		for i = 1, 6 do
			table.insert(markers, mobMarker(60 + i * 2, 0))
		end
		local director = h.start(3, { markers = { mobs = markers } })
		h.setClock(0)
		director.step()
		eq(director.stats().alive, 1, "one spawn event in the first tick")
		for i = 1, 24 do
			h.setClock(i * 0.2)
			director.step()
		end
		eq(director.stats().alive, 1, "4.8 s later: still inside the 5 s gap")
		h.setClock(5)
		director.step()
		eq(director.stats().alive, 2, "the gap is over")
		h.setClock(10)
		director.step()
		h.setClock(15)
		director.step()
		h.setClock(20)
		director.step()
		eq(director.stats().alive, 3, "never above the alive cap of 3")
		eq(director.stats().total, 3, "and the raid total cap of 3")
		director.stop()
		h.cleanup()
		for _, m in markers do
			m:Destroy()
		end
	end)

	test("t57u: an error in a director tick is counted and the loop's safeStep keeps going", function()
		local hollowed = loadModule(SHARED .. "Mobs/hollowed.luau")
		local h = ot090Harness(hollowed)
		local p = h.player(1, roblox.Vector3.zero)
		local failing = false
		local director = h.start(1, {
			alivePlayers = function()
				if failing then
					error("boom")
				end
				return { p }
			end,
		})
		director.step()
		eq(director.stats().alive, 1, "spawned before the failure")
		failing = true
		check(not pcall(director.step), "a bare step raises")
		local safe: any = director.safeStep
		check(type(safe) == "function", "the director exposes the guarded step the loop runs")
		h.setClock(0.2)
		safe()
		safe()
		eq(director.stats().errors, 2, "each failed tick is counted")
		failing = false
		h.setClock(0.4)
		safe()
		eq(director.stats().errors, 2, "and the next good tick runs normally")
		eq(director.stats().steps, 1, "the mob is stepped again")
		director.stop()
		h.cleanup()
		local directorSrc = fs.readFile(GAME .. "/shared/src/server/MobDirector.luau")
		check(
			string.find(directorSrc, "pcall(function(): any\n\t\t\tstep()", 1, true) ~= nil,
			"the 5 Hz loop calls step under pcall"
		)
		local killerSrc = fs.readFile(GAME .. "/shared/src/server/KillerAI.luau")
		check(
			string.find(killerSrc, "pcall(function(): any\n\t\t\t\ttick()", 1, true) ~= nil,
			"each killer loop runs its tick under pcall"
		)
	end)

	test("t57u: KillerBrain.lure sends a wandering killer to look at a spot, and busy killers ignore it", function()
		local goal = V(60, 3, 40)
		local spot0 = V(0, 3, 0)
		local function lurePercept(now: number): any
			return {
				now = now,
				dt = 0.1,
				pos = spot0,
				home = spot0,
				radius = 200,
				wanderPoints = {},
				visible = {},
				heard = nil,
				stunned = false,
			}
		end
		local b = KillerBrain.new(slasher, function()
			return 0.5
		end)
		KillerBrain.step(b, lurePercept(1))
		eq(b.state, "wander", "starts wandering")
		eq(KillerBrain.lure(b, goal, 2), true, "a wandering killer takes the lure")
		local intent = KillerBrain.step(b, lurePercept(2.1))
		eq(intent.state, "investigate", "it investigates")
		check(intent.moveTo ~= nil and (intent.moveTo - goal).Magnitude < 0.01, "toward the spot")
		eq(intent.speed, slasher.movement.investigateSpeed, "at investigate speed")
		eq(KillerBrain.lure(b, V(5, 3, 5), 3), true, "an investigating killer takes a new spot")
		for _, busy in { "stalk", "chase", "windup", "attack", "recover", "stunned", "knockout", "dead", "return" } do
			local other = KillerBrain.new(slasher, function()
				return 0.5
			end)
			other.state = busy
			eq(KillerBrain.lure(other, goal, 1), false, busy .. " ignores the lure")
			eq(other.state, busy, busy .. " is unchanged")
		end
	end)

	local function pressureModule(): any
		return loadModule(SHARED .. "KillerPressure.luau", { Vector3 = roblox.Vector3, math = math, table = table })
	end

	test("t57u: KillerPressure waits, picks a roaming killer in reach, follows the player and backs off", function()
		local Pressure = pressureModule()
		local cfg = Config.Pressure
		local rng = function()
			return 0
		end
		local state = Pressure.new(rng, cfg)
		eq(state.nextAt, cfg.FirstSeconds, "first lure after FirstSeconds (zero jitter)")
		local roamer =
			{ pos = V(0, 3, 150), home = V(0, 3, 150), radius = 200, reach = 360, state = "wander", present = true }
		local local_ =
			{ pos = V(-64, 3, -38), home = V(-64, 3, -38), radius = 40, reach = 60, state = "wander", present = true }
		local killers = { local_, roamer }
		local squad = { V(0, 3, -150) }
		eq(
			Pressure.step(state, cfg.FirstSeconds - 1, killers, squad, rng, cfg),
			nil,
			"nothing before the first lure time"
		)
		local order = Pressure.step(state, cfg.FirstSeconds, killers, squad, rng, cfg)
		check(
			order ~= nil and order.index == 2,
			"the roamer (territory >= MinRoamRadius), not the small-territory killer"
		)
		check((order.goal - squad[1]).Magnitude < 0.01, "toward the nearest player")
		eq(
			Pressure.step(state, cfg.FirstSeconds + 1, killers, squad, rng, cfg),
			nil,
			"no refresh before RefreshSeconds"
		)
		squad = { V(10, 3, -120) }
		local follow = Pressure.step(state, cfg.FirstSeconds + cfg.RefreshSeconds, killers, squad, rng, cfg)
		check(follow ~= nil and (follow.goal - squad[1]).Magnitude < 0.01, "the goal follows the player")
		roamer.state = "stalk"
		eq(
			Pressure.step(state, cfg.FirstSeconds + 10, killers, squad, rng, cfg),
			nil,
			"it found the player: the lure ends"
		)
		eq(state.lure, nil, "lure cleared")
		eq(state.nextAt, cfg.FirstSeconds + 10 + cfg.IntervalSeconds, "and the next lure waits an interval")
		eq(Pressure.step(state, state.nextAt, killers, squad, rng, cfg), nil, "no lure while a killer is hunting")
		eq(state.nextAt > cfg.FirstSeconds + 10 + cfg.IntervalSeconds, true, "it asks again after EngagedDelay")
	end)

	test("t57u: KillerPressure never lures out of reach, onto a killer already close, or for nobody", function()
		local Pressure = pressureModule()
		local cfg = Config.Pressure
		local rng = function()
			return 0
		end
		local roamer =
			{ pos = V(0, 3, 0), home = V(0, 3, 0), radius = 120, reach = 192, state = "wander", present = true }
		-- 192 x 0.9 = 172.8: a squad 300 studs from home is out of reach
		local state = Pressure.new(rng, cfg)
		eq(Pressure.step(state, 500, { roamer }, { V(300, 3, 0) }, rng, cfg), nil, "out of the killer's leash reach")
		eq(Pressure.step(state, 500, { roamer }, {}, rng, cfg), nil, "no players, no lure")
		state = Pressure.new(rng, cfg)
		eq(
			Pressure.step(state, 500, { roamer }, { V(cfg.CalmDistance - 5, 3, 0) }, rng, cfg),
			nil,
			"a killer already near a player"
		)
		state = Pressure.new(rng, cfg)
		local order = Pressure.step(state, 500, { roamer }, { V(150, 3, 0) }, rng, cfg)
		check(order ~= nil, "in reach and far enough: lured")
		eq(
			Pressure.step(state, 500 + cfg.LureSeconds, { roamer }, { V(150, 3, 0) }, rng, cfg),
			nil,
			"a lure ends after LureSeconds"
		)
		local small = { pos = V(0, 3, 0), home = V(0, 3, 0), radius = 60, reach = 96, state = "wander", present = true }
		state = Pressure.new(rng, cfg)
		eq(Pressure.step(state, 500, { small }, { V(80, 3, 0) }, rng, cfg), nil, "a small territory is never lured")
		local gone = { pos = V(0, 3, 0), home = V(0, 3, 0), radius = 200, reach = 300, state = "dead", present = false }
		state = Pressure.new(rng, cfg)
		eq(
			Pressure.step(state, 500, { gone }, { V(100, 3, 0) }, rng, cfg),
			nil,
			"a killer that is out of play is skipped"
		)
	end)

	test("t57u: every raid map has a roaming killer, mob markers near its loot, and no map streaming", function()
		local cfg = Config.Pressure
		local registeredMaps: { [string]: boolean } = {}
		for _, m in MapList do
			registeredMaps[m.id] = true
		end
		for id, root in builtRoots do
			local manifest = loadModule(GAME .. "/places/maps/" .. id .. "/src/map/Manifest.luau")
			-- OT-229: an unregistered stub place with no killers yet (Sundered Realm) has no roaming
			-- killer or mob encounters until its region listings add them. Every registered map is
			-- still checked in full below.
			if not registeredMaps[id] and #(manifest.killers or {}) == 0 then
				continue
			end
			-- OT-172: a map with several regions is checked region by region (each region carries
			-- its own roamer, loot and mobs, docs/maps_genres.md section 2.1); a map without regions
			-- (or with one) is checked whole, as before.
			local scopes: { { label: string, root: any } } = {}
			local regionsFolder = root:FindFirstChild("Regions")
			if type(manifest.regions) == "table" and #manifest.regions > 1 and regionsFolder then
				for _, region in manifest.regions do
					local folder = regionsFolder:FindFirstChild(region.id)
					-- OT-144: Dust Creek, the default region, still builds at the map root (its build is
					-- unchanged), so its scope is the whole map without the other regions' folders.
					if folder == nil and region.id == id then
						local own = root:Clone()
						local ownRegions = own:FindFirstChild("Regions")
						if ownRegions then
							ownRegions:Destroy()
						end
						folder = own
					end
					check(folder ~= nil, id .. ": region " .. tostring(region.id) .. " builds its folder")
					if folder then
						table.insert(scopes, { label = id .. "/" .. region.id, root = folder })
					end
				end
			else
				table.insert(scopes, { label = id, root = root })
			end
			for _, scope in scopes do
				local loot, mobs, kills = {}, {}, {}
				for _, part in scope.root:GetDescendants() do
					if part:IsA("BasePart") then
						if part:HasTag("EX_LootSpawn") then
							table.insert(loot, part.CFrame.Position)
						elseif part:HasTag("EX_MobSpawn") then
							table.insert(mobs, part.CFrame.Position)
						elseif part:HasTag("EX_KillerSpawn") then
							table.insert(kills, {
								pos = part.CFrame.Position,
								id = part:GetAttribute("Killer"),
								r = part:GetAttribute("TerritoryRadius"),
							})
						end
					end
				end
				local function flat(a: any, b: any): number
					return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
				end
				-- a roamer: a killer of this manifest whose territory reaches lure size
				local reach = 0
				local roamers = 0
				for _, k in kills do
					local data = archetypes[k.id]
					if data then
						local radius = if type(k.r) == "number" then k.r else data.territory.radius
						if radius >= cfg.MinRoamRadius then
							roamers += 1
							reach = math.max(reach, 0)
							local inReach = 0
							for _, spot in loot do
								if flat(spot, k.pos) <= radius * data.territory.leash * cfg.ReachFraction then
									inReach += 1
								end
							end
							reach = math.max(reach, inReach / math.max(1, #loot))
						end
					end
				end
				check(
					roamers >= 1,
					scope.label
						.. ": at least one killer with a territory of "
						.. cfg.MinRoamRadius
						.. "+ studs (the one pressure leads)"
				)
				check(
					reach >= 0.75,
					scope.label
						.. ": a roamer can be led to 75% of the loot spots ("
						.. string.format("%.2f", reach)
						.. ")"
				)
				local near = 0
				for _, spot in loot do
					for _, m in mobs do
						if flat(spot, m) <= 60 then
							near += 1
							break
						end
					end
				end
				check(
					near / math.max(1, #loot) >= 0.7,
					scope.label
						.. ": 70% of loot spots have a mob marker within 60 studs ("
						.. near
						.. "/"
						.. #loot
						.. ")"
				)
			end
			check(manifest.mobs ~= nil, id .. " has mobs")
			local project = fs.readFile(GAME .. "/places/maps/" .. id .. "/default.project.json")
			check(
				string.find(project, "StreamingEnabled", 1, true) == nil,
				id .. ": maps do not stream, so mobs and killers always replicate"
			)
		end
	end)

	test("t57u: the encounter simulation meets the docs/mobs.md pacing targets on every raid map", function()
		local Sim =
			luau.load(fs.readFile(GAME .. "/tools/encounter_sim.luau"), { debugName = "encounter_sim" })("module")
		for _, id in { "slasher_town", "forest_cabin", "dust_creek" } do
			local map = Sim.loadMap(id)
			local results = {}
			for seed = 1, 8 do
				table.insert(results, Sim.run(map, { seed = seed, lit = false, horizon = 200 }))
			end
			local summary = Sim.summarize(results, 200)
			local problems = Sim.meetsTargets(summary)
			check(#problems == 0, id .. ": " .. table.concat(problems, "; "))
			check(
				summary.aliveMean >= 2,
				id .. ": mobs stay alive through the raid (mean " .. string.format("%.1f", summary.aliveMean) .. ")"
			)
		end
	end)

	test("OT-107 ambient data covers each raid map within the particle limits", function()
		local ambient = loadModule(SHARED .. "AmbientFx.luau")
		local expected = {
			slasher_town = { "FogWisps", "DriftingLeaves" },
			forest_cabin = { "Fireflies", "GroundMist" },
			dust_creek = { "DustMotes", "SandTumble" },
		}
		for _, map in MapList do
			local layers = ambient[map.id]
			check(type(layers) == "table" and #layers > 0 and #layers <= 4, map.id .. " bounded layers")
			for i, layer in layers do
				eq(layer.name, expected[map.id][i], "map has its own layer")
				check(layer.rate > 0 and layer.rate <= 15, layer.name .. " rate")
				check(
					layer.lifetime[1] > 0 and layer.lifetime[1] <= layer.lifetime[2] and layer.lifetime[2] <= 4,
					layer.name .. " lifetime"
				)
				for _, axis in layer.box do
					check(axis > 0, layer.name .. " positive box size")
				end
				for _, curve in { layer.size, layer.alpha } do
					eq(curve[1][1], 0, layer.name .. " curve start")
					eq(curve[#curve][1], 1, layer.name .. " curve end")
					for idx = 2, #curve do
						check(curve[idx][1] > curve[idx - 1][1], layer.name .. " increasing key times")
					end
				end
				local main = fs.readFile(GAME .. "/places/maps/" .. map.id .. "/src/client/Main.client.luau")
				local boot = assert(string.find(main, "RaidHud.start()", 1, true), "starts the HUD")
				local guard = assert(string.find(main, "local ambientOk, ambientErr = pcall", 1, true), "guarded")
				check(boot < guard, "ambient starts after HUD")
				check(string.find(main, ':WaitForChild("AmbientFxClient")).start("' .. map.id .. '")', 1, true), map.id)
			end
		end
		eq(ambient.hub, nil, "hub keeps its existing sky effects")
		local src = string.lower(fs.readFile(GAME .. "/shared/src/client/AmbientFxClient.luau"))
		check(string.find(src, "visualquality.tier", 1, true), "uses shared quality rules")
		for _, forbidden in { "rbxassetid", "http", ".texture" } do
			check(not string.find(src, forbidden, 1, true), "uses the default particle sprite")
		end
	end)

	test("OT-107 ambient runner reuses one camera follow and is absent on minimal", function()
		local function signal()
			local callbacks = {}
			return {
				Connect = function(_, fn)
					callbacks[fn] = true
					return {
						Disconnect = function()
							callbacks[fn] = nil
						end,
					}
				end,
				fire = function(...)
					for fn in callbacks do
						fn(...)
					end
				end,
			}
		end
		local qualityChanges, playerLeaves, destroyed = signal(), signal(), signal()
		local config = {
			SavedQualityLevel = { Value = 1 },
			GetPropertyChangedSignal = function()
				return qualityChanges
			end,
		}
		local player = {}
		local render = nil
		local binds, unbinds = 0, 0
		local created = {}
		local service = {
			Players = { LocalPlayer = player, PlayerRemoving = playerLeaves },
			ReplicatedStorage = {
				WaitForChild = function()
					return {
						WaitForChild = function(_, key)
							return key
						end,
					}
				end,
			},
			UserInputService = { TouchEnabled = true, KeyboardEnabled = false },
			RunService = {
				BindToRenderStep = function(_, _key, _priority, fn)
					eq(render, nil, "no duplicate camera follow")
					binds += 1
					render = fn
				end,
				UnbindFromRenderStep = function()
					render = nil
					unbinds += 1
				end,
			},
		}
		local world = {
			CurrentCamera = {
				CFrame = roblox.CFrame.new(2, 19, 31),
				Focus = roblox.CFrame.new(2, 5, 10),
			},
		}
		local ambient = loadModule(SHARED .. "AmbientFx.luau")
		local quality = loadModule(SHARED .. "VisualQuality.luau")
		local ambientEnv = table.clone(buildEnv)
		ambientEnv.NumberSequenceKeypoint = roblox.NumberSequenceKeypoint
		ambientEnv.game = {
			GetService = function(_, name)
				return service[name]
			end,
		}
		ambientEnv.UserSettings = function()
			return {
				GetService = function()
					return config
				end,
			}
		end
		ambientEnv.require = function(key)
			return if key == "AmbientFx" then ambient else quality
		end
		ambientEnv.script = { Destroying = destroyed }
		ambientEnv.workspace = world
		ambientEnv.Instance = {
			new = function(class)
				local obj = {
					class = class,
					Destroy = function(self)
						self.removed = true
					end,
				}
				table.insert(created, obj)
				return obj
			end,
		}
		local client = loadModule(GAME .. "/shared/src/client/AmbientFxClient.luau", ambientEnv)
		local function graphics(value)
			config.SavedQualityLevel.Value = value
			qualityChanges.fire()
		end
		client.start("forest_cabin")
		eq(#created, 0, "minimal has no effects or allocated parts")
		eq(binds, 0, "minimal has no render callback")
		graphics(3)
		eq(binds, 1, "low binds once")
		eq(#created, 5, "one local folder plus two box/particle pairs")
		local folder, firstBox, firstEmitter, secondBox, secondEmitter = table.unpack(created)
		eq(folder.Parent, world, "effects stay under local workspace folder")
		eq(firstEmitter.Rate, ambient.forest_cabin[1].rate * 0.5, "low half rate")
		eq(secondEmitter.Rate, ambient.forest_cabin[2].rate * 0.5, "low half rate on ground mist")
		eq(firstBox.Position, roblox.Vector3.new(2, 5, 16), "box follows ahead of camera")
		check(math.abs(secondBox.Position.Y - 2.9) < 0.001, "mist below camera focus")
		world.CurrentCamera.CFrame = roblox.CFrame.new(22, 90, 41)
		render()
		eq(firstBox.Position, roblox.Vector3.new(22, 5, 26), "follow doesn't lift with camera height")
		graphics(0)
		eq(firstEmitter.Rate, ambient.forest_cabin[1].rate, "automatic phone uses full medium rate")
		eq(binds, 1, "changing rate doesn't rebind")
		client.start("forest_cabin")
		eq(#created, 5, "start is idempotent")
		graphics(2)
		eq(unbinds, 1, "minimal unbinds")
		check(folder.removed and render == nil, "all local effects removed")
		graphics(5)
		eq(binds, 2, "can re-enable after minimal")
		destroyed.fire()
		eq(unbinds, 2, "script destruction unbinds")
		graphics(3)
		eq(binds, 2, "settings disconnected on cleanup")
	end)

	test("forest_cabin: killer lineup, spawns and territories", function()
		local root = assert(builtRoots.forest_cabin, "Forest Cabin was built")
		local manifest = loadModule(MAPS_DIR .. "/forest_cabin/src/map/Manifest.luau")
		local valid, errors = ManifestSchema.validate(manifest, ItemDb, LootTables, LightingPresets, killerIds, Sounds)
		check(valid, table.concat(errors, "; "))
		eq(#manifest.killers, 2, "exactly two archetypes")
		-- OT-227 (D116): the Thornmother replaced the Masked Slasher as Forest Cabin's region boss
		eq(manifest.killers[1].archetype, "thornmother", "the region boss first")
		eq(manifest.killers[1].count, 1, "one region boss")
		eq(manifest.killers[2].archetype, "phantom_bride", "one Bride")
		eq(manifest.killers[2].count, 1, "exactly two killers total")

		local spawns, patrol, safeZones, hazards, solids = {}, {}, {}, {}, {}
		for _, part in root:GetDescendants() do
			if part:IsA("BasePart") then
				if part:HasTag("EX_KillerSpawn") then
					table.insert(spawns, part)
				elseif part:HasTag("EX_PatrolPoint") then
					table.insert(patrol, part)
				elseif part:HasTag("EX_RaidSpawn") or part:HasTag("EX_Extract") then
					table.insert(safeZones, part)
				elseif part:HasTag("EX_Hazard") then
					table.insert(hazards, part)
				elseif part.CanCollide then
					table.insert(solids, part)
				end
			end
		end
		eq(#spawns, 2, "one marker per killer")
		eq(#patrol, 13, "eight original waypoints plus five for the Bride")
		local slasherMarker, brideMarker
		for _, marker in spawns do
			local name = marker:GetAttribute("Killer")
			if name == "thornmother" then -- OT-227: the region boss took the Slasher's spawn
				slasherMarker = marker
			elseif name == "phantom_bride" then
				brideMarker = marker
			end
		end
		local slasherSpawn = assert(slasherMarker, "Slasher marker")
		local brideSpawn = assert(brideMarker, "Bride marker")
		local origin, brideRadius = brideSpawn.CFrame.Position, brideSpawn:GetAttribute("TerritoryRadius")
		local slasherOrigin, slasherRadius = slasherSpawn.CFrame.Position, slasherSpawn:GetAttribute("TerritoryRadius")
		eq(slasherOrigin, roblox.Vector3.new(60, 3, 60), "original Slasher spawn")
		eq(slasherRadius, 200, "preserve the legacy map-wide Slasher territory")
		check((origin - slasherOrigin).Magnitude >= 80, "killers start at least 80 studs apart")
		check(type(brideRadius) == "number" and brideRadius > 0 and brideRadius <= 90, "Bride bounded radius")
		check(
			math.abs(origin.X) + brideRadius <= manifest.size.x / 2
				and math.abs(origin.Z) + brideRadius <= manifest.size.z / 2,
			"Bride's full territory fits inside the map"
		)

		-- Marker footprints stay clear of protected zones, not just their centers.
		local function distanceToFootprint(part, point)
			local localPoint = part.CFrame:PointToObjectSpace(point)
			local x = math.max(0, math.abs(localPoint.X) - part.Size.X / 2)
			local z = math.max(0, math.abs(localPoint.Z) - part.Size.Z / 2)
			return math.sqrt(x * x + z * z)
		end
		local function checkClearance(marker)
			local point = marker.CFrame.Position
			local margin = math.max(marker.Size.X, marker.Size.Z) / 2
			check(
				math.abs(point.X) + margin <= manifest.size.x / 2 and math.abs(point.Z) + margin <= manifest.size.z / 2,
				"marker inside map bounds"
			)
			for _, zone in safeZones do
				local required = if zone:HasTag("EX_RaidSpawn") then 60 else 40
				check(distanceToFootprint(zone, point) - margin >= required, "marker outside protected clearance")
			end
			for _, hazard in hazards do
				check(distanceToFootprint(hazard, point) > margin, "marker not on or above a hazard")
			end
		end
		checkClearance(slasherSpawn)
		checkClearance(brideSpawn)

		local route = { brideSpawn.CFrame.Position }
		local slasherPoints = 0
		for _, point in patrol do
			if (point.CFrame.Position - origin).Magnitude <= brideRadius then
				checkClearance(point)
				check(
					(point.CFrame.Position - slasherOrigin).Magnitude > slasherRadius,
					"Bride marker excluded from Slasher patrol"
				)
				table.insert(route, point.CFrame.Position)
			elseif (point.CFrame.Position - slasherOrigin).Magnitude <= slasherRadius then
				slasherPoints += 1
			end
		end
		eq(#route - 1, 5, "five Bride patrol points")
		eq(slasherPoints, 8, "Slasher still selects the original eight")

		-- Static walkability: all straight connections between the Bride's road points
		-- stay on the road and clear of the solid parts at standing height.
		local road = root.World.Road
		for i, a in route do
			for j = i, #route do
				local b = route[j]
				local steps = math.max(1, math.ceil((b - a).Magnitude))
				for step = 0, steps do
					local point = a:Lerp(b, step / steps)
					eq(distanceToFootprint(road, point), 0, "route stays on the logging road")
					for _, solid in solids do
						local half = solid.Size / 2
						for _, height in { 1.6, 3.4 } do
							local localPoint =
								solid.CFrame:PointToObjectSpace(roblox.Vector3.new(point.X, height, point.Z))
							check(
								not (
										math.abs(localPoint.X) < half.X
										and math.abs(localPoint.Y) < half.Y
										and math.abs(localPoint.Z) < half.Z
									),
								"Bride route does not cross solid " .. solid.Name
							)
						end
					end
				end
			end
		end
	end)

	test("OT-105 nearest loot effects are ranked, bounded, and deterministic at ties", function()
		local lootFx = loadModule(GAME .. "/shared/src/client/LootFx.luau")
		local snapshot = {
			{ order = 30, distanceSquared = 1, rarity = "common" },
			{ order = 31, distanceSquared = 3610, rarity = "legendary" },
			{ order = 32, distanceSquared = 4, rarity = "epic" },
		}
		for order = 20, 1, -1 do
			table.insert(snapshot, { order = order, distanceSquared = 100, rarity = "rare" })
		end
		local selected = lootFx.nearest(snapshot, "medium")
		eq(#selected, 12, "shared budget")
		eq(selected[1].order, 32, "near epic takes one shared slot")
		eq(selected[2].order, 1, "ties use stable order")
		eq(selected[12].order, 11, "ties at budget cutoff")
		eq(snapshot[1].order, 30, "selector does not mutate input")
		eq(lootFx.nearest(snapshot, "low")[1].order, 1, "low skips beams but keeps glows")
		eq(#lootFx.nearest(snapshot, "minimal"), 0, "minimal skips all effects")
		eq(
			#lootFx.nearest({ { order = 1, distanceSquared = 3600, rarity = "rare" } }, "high"),
			1,
			"includes the 60-stud boundary"
		)
		eq(lootFx.effectFor("common", "high"), nil, "no common effects")
		eq(lootFx.effectFor("uncommon", "low"), "glow", "uncommon gets a glow")
		eq(lootFx.effectFor("rare", "medium"), "glow", "rare gets a glow")
		eq(lootFx.effectFor("epic", "medium"), "beam", "epic gets a beam")
		eq(lootFx.effectFor("legendary", "high"), "beam", "legendary gets a beam")

		local src = fs.readFile(GAME .. "/shared/src/client/LootFx.luau")
		for _, forbidden in { "rbxassetid", "PointLight", "Highlight", "Heartbeat", "RenderStepped" } do
			check(not string.find(src, forbidden, 1, true), "no " .. forbidden)
		end
		for _, map in MapList do
			local main = fs.readFile(GAME .. "/places/maps/" .. map.id .. "/src/client/Main.client.luau")
			local boot = assert(string.find(main, "RaidHud.start()", 1, true), "HUD starts")
			local guard = assert(string.find(main, "local lootFxOk, lootFxErr = pcall", 1, true), "guarded")
			local fx = assert(string.find(main, ':WaitForChild("LootFx")).start()', 1, true), "effect starts")
			check(boot < guard and guard < fx, "effect starts inside guard after HUD")
		end
	end)

	test("OT-105 loot runner uses instance rarity, falls back for stacks, and tears down", function()
		local function signal()
			local callbacks = {}
			return {
				Connect = function(_, fn)
					callbacks[fn] = true
					return {
						Disconnect = function()
							callbacks[fn] = nil
						end,
					}
				end,
				fire = function(...)
					for fn in callbacks do
						fn(...)
					end
				end,
			}
		end
		local settingChanged, removing, childRemoved, scriptDestroyed = signal(), signal(), signal(), signal()
		local settings = {
			SavedQualityLevel = { Value = 0 },
			GetPropertyChangedSignal = function()
				return settingChanged
			end,
		}
		local function pickup(name, x, rarity, item)
			return {
				Name = name,
				Position = roblox.Vector3.new(x, 0, 0),
				Size = roblox.Vector3.new(1.2, 1.2, 1.2),
				IsA = function(_, class)
					return class == "BasePart"
				end,
				GetAttribute = function(_, attr)
					return if attr == "Rarity" then rarity else item
				end,
			}
		end
		local stack = pickup("Pickup_gold_watch", 10, nil, "gold_watch")
		local weapon = pickup("Pickup_machete", 20, "legendary", "machete")
		local common = pickup("Pickup_cloth", 5, nil, "cloth")
		local distant = pickup("Pickup_axe", 61, "legendary", nil)
		local other = pickup("Unrelated", 3, "legendary", nil)
		local children = { stack, weapon, common, distant, other }
		local folder = {
			IsA = function(_, class)
				return class == "Folder"
			end,
			GetChildren = function()
				return children
			end,
			ChildRemoved = childRemoved,
		}
		local player = {
			Character = {
				FindFirstChild = function()
					return pickup("HumanoidRootPart", 0, nil, nil)
				end,
			},
		}
		local services = {
			Players = { LocalPlayer = player, PlayerRemoving = removing },
			UserInputService = { TouchEnabled = true, KeyboardEnabled = false },
			ReplicatedStorage = {
				WaitForChild = function()
					return {
						WaitForChild = function(_, key)
							return key
						end,
					}
				end,
			},
		}
		local vis = loadModule(SHARED .. "VisualQuality.luau")
		local queued, instances = nil, {}
		local lootEnv = table.clone(buildEnv)
		lootEnv.NumberSequenceKeypoint = roblox.NumberSequenceKeypoint
		lootEnv.game = {
			GetService = function(_, key)
				return services[key]
			end,
		}
		lootEnv.require = function(key)
			return if key == "ItemDb" then ItemDb else vis
		end
		lootEnv.UserSettings = function()
			return {
				GetService = function()
					return settings
				end,
			}
		end
		lootEnv.workspace = {
			FindFirstChild = function(_, name)
				eq(name, "Loot", "looks under the server's loot folder")
				return folder
			end,
		}
		lootEnv.script = { Destroying = scriptDestroyed }
		lootEnv.task = {
			delay = function(seconds, fn)
				eq(seconds, 1, "checks loot once a second")
				queued = fn
				return fn
			end,
			cancel = function()
				queued = nil
			end,
		}
		lootEnv.Instance = {
			new = function(class)
				local mock = {
					class = class,
					Destroy = function(self)
						self.destroyed = true
					end,
				}
				table.insert(instances, mock)
				return mock
			end,
		}
		local lootFx = loadModule(GAME .. "/shared/src/client/LootFx.luau", lootEnv)
		lootFx.start()
		local glow, beam
		for _, node in instances do
			if node.class == "ParticleEmitter" then
				eq(glow, nil, "one stack glow")
				glow = node
			elseif node.class == "Beam" then
				eq(beam, nil, "one rolled-weapon beam")
				beam = node
			end
		end
		check(glow and beam, "created glow and beam")
		eq(glow.Parent.Parent, stack, "rarity from item catalog for stack")
		eq(glow.Rate, 3, "bounded glow rate")
		eq(beam.Attachment0.Parent, weapon, "replicated legendary rarity overrides the item's catalog rarity")
		eq((beam.Attachment1.Position - beam.Attachment0.Position).Y, 14, "14-stud beam")
		eq(beam.LightEmission, 1, "beam is bright without a light")
		table.remove(children, 1)
		childRemoved.fire(stack)
		check(glow.Parent.destroyed, "removed pickups lose their attachments immediately")
		settings.SavedQualityLevel.Value = 3
		settingChanged.fire()
		check(beam.Attachment0.destroyed and beam.Attachment1.destroyed, "low removes beams immediately")
		queued()
		eq(#instances, 5, "low scan adds no common, distant, or high-tier effects")
		scriptDestroyed.fire()
		eq(queued, nil, "cleanup cancels the scheduled scan")
	end)

	test("OT-101 Forest Cabin dressing is deterministic and within the mobile budget", function()
		local manifest = loadModule(MAPS_DIR .. "/forest_cabin/src/map/Manifest.luau")
		local build = loadModule(MAPS_DIR .. "/forest_cabin/src/map/Build.luau", buildEnv)
		local function layout()
			local scene = roblox.Instance.new("Folder")
			build(scene, manifest)
			local all = {}
			local partCount, lights, neon = 0, 0, 0
			for _, child in scene:GetDescendants() do
				if child:IsA("BasePart") then
					partCount += 1
					check(child.Anchored, "no unanchored dressing")
					if child.Material == roblox.Enum.Material.Neon then
						neon += 1
					end
				elseif child:IsA("Light") then
					lights += 1
				end
			end
			for _, group in { scene.World.ForestDressing, scene.World.ForestLandmarks, scene.World.Trails } do
				for _, child in group:GetChildren() do
					table.insert(
						all,
						("%s/%s:%s%s"):format(group.Name, child.Name, tostring(child.CFrame), tostring(child.Size))
					)
				end
			end
			table.sort(all)
			return scene, all, partCount, lights, neon
		end
		local first, firstLayout, count, lights, neon = layout()
		local second, secondLayout, secondCount = layout()
		eq(secondCount, count, "two builds produce the same part count")
		check(count >= 1500 and count <= 2527, "within dressing target and static map cap")
		eq(
			table.concat(firstLayout, "\n"),
			table.concat(secondLayout, "\n"),
			"all dressing positions and rotations repeat"
		)
		eq(lights, 1, "no new lights")
		eq(neon, 2, "the original campfire and one warm cabin window")
		local foliage = first.World.ForestDressing
		for _, name in
			{ "PineTrunk", "PineBough", "BirchTrunk", "BirchCrown", "FernFrond", "Stump", "FallenLog", "Boulder" }
		do
			check(foliage:FindFirstChild(name), "dressing has " .. name)
		end
		local landmarks = first.World.ForestLandmarks
		for _, name in { "WarmCabinWindow", "WoodpileLog", "OuthouseRoof", "RowboatKeel" } do
			check(landmarks:FindFirstChild(name), "landmarks have " .. name)
		end
		local tallTrunks, noncollidingFoliage = 0, 0
		for _, child in foliage:GetChildren() do
			if string.match(child.Name, "Trunk$") then
				if child.Size.X > 6 then
					check(child.CastShadow, "tall canopies get their silhouette from trunk shadows")
					tallTrunks += 1
				else
					check(not child.CastShadow, "short trunk casts no shadow")
				end
				check(child.CanCollide, "trunks stay solid")
			else
				check(not child.CastShadow, "no shadows from other forest dressing")
				if child.Name == "Boulder" or child.Name == "RockFragment" or child.Name == "FallenLog" then
					check(child.CanCollide, "solid obstacles stay solid")
				else
					check(
						not child.CanCollide and not child.CanQuery and not child.CanTouch,
						"noncolliding small foliage"
					)
					noncollidingFoliage += 1
				end
			end
		end
		check(tallTrunks > 100 and noncollidingFoliage > 500, "dense woods with mostly noncolliding detail")
		first:Destroy()
		second:Destroy()
	end)

	test("OT-101 Forest Cabin protects markers and keeps the trail corridors walkable", function()
		local scene = assert(builtRoots.forest_cabin, "Forest Cabin was built")
		local world = scene.World
		local protect = {}
		for _, markerPart in scene.Markers:GetChildren() do
			if markerPart:IsA("BasePart") then
				table.insert(protect, { cf = markerPart.CFrame, half = markerPart.Size / 2, label = markerPart.Name })
			end
		end
		local function footprintRadius(body)
			local radius = 0
			local half = body.Size / 2
			for _, x in { -half.X, half.X } do
				for _, y in { -half.Y, half.Y } do
					for _, z in { -half.Z, half.Z } do
						local pt = body.CFrame:VectorToWorldSpace(roblox.Vector3.new(x, y, z))
						radius = math.max(radius, math.sqrt(pt.X * pt.X + pt.Z * pt.Z))
					end
				end
			end
			return radius
		end
		for _, group in { world.ForestDressing, world.ForestLandmarks } do
			for _, body in group:GetChildren() do
				local r = footprintRadius(body)
				for _, marker in protect do
					local off = marker.cf:PointToObjectSpace(body.CFrame.Position)
					local dx = math.max(0, math.abs(off.X) - marker.half.X)
					local dz = math.max(0, math.abs(off.Z) - marker.half.Z)
					check(math.sqrt(dx * dx + dz * dz) >= r + 4 - 0.01, body.Name .. " clears " .. marker.label)
				end
			end
		end

		local blockers = {}
		for _, body in world:GetDescendants() do
			if
				body:IsA("BasePart")
				and body.CanCollide
				and body.Name ~= "Ground"
				and body.Name ~= "Road"
				and body.Name ~= "Bridge"
			then
				table.insert(blockers, body)
			end
		end
		local function walkCorridor(a, b)
			local delta = b - a
			local normal = roblox.Vector3.new(-delta.Z, 0, delta.X).Unit
			local steps = math.ceil(delta.Magnitude / 2)
			for step = 0, steps do
				for _, offset in { -2.9, 0, 2.9 } do
					local p = a:Lerp(b, step / steps) + normal * offset
					for _, body in blockers do
						local h = body.Size / 2
						for _, y in { 1.1, 3.7 } do
							local point = body.CFrame:PointToObjectSpace(roblox.Vector3.new(p.X, y, p.Z))
							check(
								not (math.abs(point.X) < h.X and math.abs(point.Y) < h.Y and math.abs(point.Z) < h.Z),
								"blocked trail by " .. body.Name .. " at " .. tostring(p)
							)
						end
					end
				end
			end
		end
		local routes = {}
		for _, strip in world.Trails:GetChildren() do
			check(strip.Size.X >= 6 and not strip.CanCollide, "painted ground trail with at least six studs clearance")
			local a, b = strip:GetAttribute("TrailStart"), strip:GetAttribute("TrailEnd")
			check(typeof(a) == "Vector3" and typeof(b) == "Vector3", "trail has measurable endpoints")
			walkCorridor(a, b)
			routes[strip.Name] = true
		end
		for _, route in { "CabinTrail", "SpawnSpurTrail", "LoggingRoadTrail", "OldBridgeTrail" } do
			check(routes[route], "has " .. route)
		end
		walkCorridor(roblox.Vector3.new(107, 0, 24), roblox.Vector3.new(107, 0, 125))
	end)

	test("OT-102 Dust Creek dressing is deterministic, textured, and within budget", function()
		local src = MAPS_DIR .. "/dust_creek/src/map/"
		local build = loadModule(src .. "Build.luau", buildEnv)
		local manifest = loadModule(src .. "Manifest.luau")
		local function collect()
			local scene = roblox.Instance.new("Folder")
			build(scene, manifest)
			local layout = {}
			local parts, plastic, lights, neon = 0, 0, 0, 0
			-- OT-144: Dust Creek's own parts only; Rust Junction (Regions/rust_junction) is budgeted
			-- as its own region.
			local rustJunction = scene:FindFirstChild("Regions")
			rustJunction = rustJunction and rustJunction:FindFirstChild("rust_junction")
			for _, item in scene:GetDescendants() do
				if rustJunction and item:IsDescendantOf(rustJunction) then
					continue
				end
				if item:IsA("BasePart") then
					parts += 1
					check(item.Anchored, "no unanchored dressing")
					if item.Material == roblox.Enum.Material.SmoothPlastic then
						plastic += 1
					elseif item.Material == roblox.Enum.Material.Neon then
						neon += 1
					end
				elseif item:IsA("Light") then
					lights += 1
				end
			end
			local western = assert(scene:FindFirstChild("Western Dressing"), "dressing built")
			for _, item in western:GetDescendants() do
				if item:IsA("BasePart") then
					check(
						not item.CastShadow and not item.CanCollide and not item.CanQuery and not item.CanTouch,
						"new decor does not affect collisions, rays, or shadows"
					)
					table.insert(
						layout,
						item.Name .. ":" .. tostring(item.CFrame) .. tostring(item.Size) .. tostring(item.Material)
					)
				end
			end
			table.sort(layout)
			return scene, western, table.concat(layout, "\n"), parts, plastic, lights, neon
		end
		local first, western, layout, parts, plastic, lights, neon = collect()
		local second, _, secondLayout, secondParts = collect()
		eq(secondParts, parts, "repeat build keeps part count")
		eq(secondLayout, layout, "repeat build keeps prop positions and orientations")
		check(parts > 2054 and parts <= 3254, "dressing adds no more than 1,200 parts")
		check(plastic / parts < 0.2, "textured materials stay dominant")
		eq(lights, 10, "lighting count unchanged")
		eq(neon, 10, "no additional Neon")
		for _, name in
			{
				"Porch Roof",
				"Porch Post",
				"Window Frame",
				"Shutter",
				"Street Sign Board",
				"Dark Roof Trim",
				"Barrel Body",
				"Cargo Crate",
				"Hitching Post",
				"Trough Water",
				"Wagon Wheel",
				"Broken Drawbar",
				"Cactus Arm",
				"Tumbleweed Stem",
				"Wanted Poster",
				"Rail Fence Rail",
				"Mine Cart Bin",
				"Windmill Sail",
			}
		do
			check(western:FindFirstChild(name, true), "dressing includes " .. name)
		end
		local signs, wheels, sails = 0, 0, 0
		for _, item in western:GetDescendants() do
			if item.Name == "Cactus Stem" then
				eq(item.Material, roblox.Enum.Material.Grass, "cactus uses Grass")
			elseif item.Name == "Wanted Poster" then
				signs += 1
				check(item:FindFirstChildWhichIsA("SurfaceGui"), "wanted posters use stock text surfaces")
				check(not item:FindFirstChildWhichIsA("ImageLabel", true), "no images on posters")
			elseif item.Name == "Cart Wheel" then
				wheels += 1
			elseif item.Name == "Windmill Sail" then
				sails += 1
			end
		end
		eq(signs, 2, "two wanted posters")
		eq(wheels, 8, "both carts have four wheels")
		eq(sails, 10, "complete windmill rotor")
		first:Destroy()
		second:Destroy()
	end)

	test("OT-102 Dust Creek props leave the street and marker footprints clear", function()
		local scene = assert(builtRoots.dust_creek, "Dust Creek was built")
		local western = assert(scene:FindFirstChild("Western Dressing"), "dressing built")
		local function footprint(body)
			local cf, h = body.CFrame, body.Size / 2
			local maxX, maxZ = 0, 0
			for _, x in { -h.X, h.X } do
				for _, y in { -h.Y, h.Y } do
					for _, z in { -h.Z, h.Z } do
						local corner = cf:VectorToWorldSpace(roblox.Vector3.new(x, y, z))
						maxX, maxZ = math.max(maxX, math.abs(corner.X)), math.max(maxZ, math.abs(corner.Z))
					end
				end
			end
			return cf.Position, maxX, maxZ
		end
		local zones = {}
		local tags = {
			"EX_LootSpawn",
			"EX_Extract",
			"EX_KillerSpawn",
			"EX_MobSpawn",
			"EX_Hazard",
			"EX_RaidSpawn",
			"EX_PatrolPoint",
		}
		for _, item in scene:GetDescendants() do
			if item:IsA("BasePart") then
				for _, tag in tags do
					if item:HasTag(tag) then
						local at, x, z = footprint(item)
						table.insert(zones, { at = at, x = x, z = z, label = item.Name })
						break
					end
				end
			end
		end
		check(#zones >= 39, "all existing gameplay markers are protected")
		for _, item in western:GetDescendants() do
			if item:IsA("BasePart") then
				local at, px, pz = footprint(item)
				check(math.abs(at.Z) - pz >= 6 - 0.01, item.Name .. " leaves twelve studs of main street")
				for _, zone in zones do
					local dx = math.max(0, math.abs(at.X - zone.at.X) - px - zone.x)
					local dz = math.max(0, math.abs(at.Z - zone.at.Z) - pz - zone.z)
					check(math.sqrt(dx * dx + dz * dz) >= 4 - 0.01, item.Name .. " clears " .. zone.label)
				end
			end
		end
	end)
end
