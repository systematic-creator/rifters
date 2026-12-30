-- Tests: OT-071 prefix effects
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local Weapons = _ExtractTestCtx.Weapons
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local stashDeps = _ExtractTestCtx.stashDeps
	local test = _ExtractTestCtx.test

	-- OT-071: prefix runtime effects (WeaponEffects, Movement bonus, Melee held effects) ---------

	local function loadWeaponEffects(): any
		return loadModule(GAME .. "/shared/src/server/WeaponEffects.luau")
	end

	local function fakeKiller(uid: number, health: number, speed: number?): any
		local attrs = {}
		local handlers = {}
		local hum = {
			WalkSpeed = speed or 16,
			GetPropertyChangedSignal = function(_, _prop: string)
				return {
					Connect = function(_, fn)
						table.insert(handlers, fn)
						return {
							Disconnect = function()
								local i = table.find(handlers, fn)
								if i then
									table.remove(handlers, i)
								end
							end,
						}
					end,
				}
			end,
		}
		local life = { health = health }
		local k = {
			uid = uid,
			targetable = true,
			hum = hum,
			attrs = attrs,
			handlers = handlers,
			life = function()
				return life
			end,
			model = {
				SetAttribute = function(_, key, value)
					attrs[key] = value
				end,
				FindFirstChildOfClass = function(_, class: string)
					return if class == "Humanoid" then hum else nil
				end,
			},
		}
		k.isTargetable = function()
			return k.targetable
		end
		-- the killer's own loop writing a WalkSpeed (fires the changed signal like Roblox)
		k.setSpeed = function(v: number)
			if hum.WalkSpeed ~= v then
				hum.WalkSpeed = v
				for _, fn in table.clone(handlers) do
					fn()
				end
			end
		end
		return k
	end

	local SEARING = { damage = 8, seconds = 3, floorsKillerAt = 1 }
	local WARDING = { factor = 0.8, seconds = 2 }
	local attacker: any = { UserId = 1 }

	test("prefix effects: Searing burns 8 over 3 s, refreshes without stacking ticks", function()
		local FX = loadWeaponEffects()
		local k = fakeKiller(1, 100)
		FX.onHit(attacker, k, nil, { dot = SEARING }, 0)
		FX.onHit(attacker, k, nil, { dot = SEARING }, 0) -- same instant: still one burn
		eq((FX.counts()), 1, "one burn per target")
		FX.step(0.5)
		eq(k.life().health, 100, "no tick before a second")
		FX.step(1)
		FX.step(2)
		check(math.abs(k.life().health - (100 - 16 / 3)) < 1e-6, "two ticks of 8/3")
		FX.onHit(attacker, k, nil, { dot = SEARING }, 2.5) -- refresh: three more ticks from here
		for t = 3, 10 do
			FX.step(t)
		end
		check(math.abs(k.life().health - (100 - 5 * 8 / 3)) < 1e-6, "2 + 3 ticks, never stacked: " .. k.life().health)
		eq((FX.counts()), 0, "the burn ends")
		eq(k.attrs.Health, k.life().health, "the health attribute follows")
	end)

	test("prefix effects: Searing floors a killer at 1 HP and stops while it is down", function()
		local FX = loadWeaponEffects()
		local k = fakeKiller(2, 4)
		FX.addDot(attacker, k, nil, SEARING, 0)
		for t = 1, 5 do
			FX.step(t)
		end
		eq(k.life().health, 1, "floored at 1: no knockout or finish from a burn")
		local down = fakeKiller(3, 50)
		FX.addDot(attacker, down, nil, SEARING, 0)
		down.targetable = false
		FX.step(1)
		eq(down.life().health, 50, "no burn on a downed killer")
		eq((FX.counts()), 0, "and the burn is dropped")
	end)

	test("prefix effects: Searing may kill a mob", function()
		local FX = loadWeaponEffects()
		local health = 5
		local mob = {
			uid = 9,
			isAlive = function()
				return health > 0
			end,
			takeHit = function(w)
				health -= w.damage
				eq(w.stun, 0, "a burn does not stun")
				return { killed = health <= 0 }
			end,
		}
		FX.onHit(attacker, nil, mob, { dot = SEARING }, 0)
		for t = 1, 3 do
			FX.step(t)
		end
		check(health <= 0, "the mob burned down: " .. health)
		eq((FX.counts()), 0, "nothing left")
	end)

	test("prefix effects: Warding slows a killer 20% for 2 s, refreshes, never stacks", function()
		local FX = loadWeaponEffects()
		local k = fakeKiller(4, 100, 16)
		FX.onHit(attacker, k, nil, { slow = WARDING }, 0)
		check(math.abs(k.hum.WalkSpeed - 12.8) < 1e-9, "slowed at once")
		k.setSpeed(18) -- the killer loop sets a new speed
		check(math.abs(k.hum.WalkSpeed - 14.4) < 1e-9, "a new speed is slowed too")
		FX.onHit(attacker, k, nil, { slow = WARDING }, 1.5) -- refresh to 3.5
		check(math.abs(k.hum.WalkSpeed - 14.4) < 1e-9, "the factor does not stack")
		local _, slows = FX.counts()
		eq(slows, 1, "one slow")
		FX.step(2.5)
		check(math.abs(k.hum.WalkSpeed - 14.4) < 1e-9, "still slowed after the first 2 s (refreshed)")
		FX.step(3.6)
		check(math.abs(k.hum.WalkSpeed - 18) < 1e-9, "speed restored when it ends: " .. k.hum.WalkSpeed)
		eq(#k.handlers, 0, "the speed listener is disconnected")
		_, slows = FX.counts()
		eq(slows, 0, "no slow left")
		FX.onHit(attacker, nil, { uid = 1 }, { slow = WARDING }, 4)
		_, slows = FX.counts()
		eq(slows, 0, "Warding is for killers only")
		FX.onHit(attacker, k, nil, { slow = WARDING }, 5)
		FX.clear()
		eq(#k.handlers, 0, "clear disconnects")
	end)

	test("prefix effects: Warding scales each KillerAI write exactly once with a float32 WalkSpeed", function()
		local FX = loadWeaponEffects()
		local function f32(v: number): number
			return (string.unpack("f", string.pack("f", v)))
		end
		-- like Roblox: WalkSpeed is stored as float32 and every change fires the signal, our own
		-- writes included (synchronously here, the strictest case)
		local handlers = {}
		local stored = f32(16)
		local writes = 0
		local hum = setmetatable({
			GetPropertyChangedSignal = function(_, _prop: string)
				return {
					Connect = function(_, fn)
						table.insert(handlers, fn)
						return {
							Disconnect = function()
								local i = table.find(handlers, fn)
								if i then
									table.remove(handlers, i)
								end
							end,
						}
					end,
				}
			end,
		}, {
			__index = function(_, key)
				return if key == "WalkSpeed" then stored else nil
			end,
			__newindex = function(_, key, v)
				assert(key == "WalkSpeed", key)
				writes += 1
				assert(writes < 50, "runaway WalkSpeed writes")
				local new = f32(v)
				if new ~= stored then
					stored = new
					for _, fn in table.clone(handlers) do
						fn()
					end
				end
			end,
		})
		local k = fakeKiller(7, 100)
		k.model.FindFirstChildOfClass = function()
			return hum
		end
		FX.onHit(attacker, k, nil, { slow = WARDING }, 0)
		check(math.abs(hum.WalkSpeed - 12.8) < 1e-4, "one 0.8 scale on hit: " .. hum.WalkSpeed)
		-- (a write equal to the current slowed value fires no signal in Roblox, so it is not
		-- slowed: a documented limit of slowing from outside KillerAI; avoided in this sequence)
		for _, speed in { 18, 16, 21, 15 } do
			hum.WalkSpeed = speed -- one KillerAI write
			check(math.abs(hum.WalkSpeed - speed * 0.8) < 1e-4, `{speed} -> {hum.WalkSpeed}, exactly one 0.8 scale`)
		end
		FX.onHit(attacker, k, nil, { slow = WARDING }, 1)
		check(math.abs(hum.WalkSpeed - 12) < 1e-4, "a refresh does not scale again: " .. hum.WalkSpeed)
		FX.step(3.5)
		check(math.abs(hum.WalkSpeed - 15) < 1e-4, "the last KillerAI speed is restored: " .. hum.WalkSpeed)
		eq(#handlers, 0, "listener disconnected")
		hum.WalkSpeed = 18
		eq(hum.WalkSpeed, f32(18), "no scaling once it ended")
	end)

	test("prefix effects: Swift adds 1.5 walk / sprint on the server, capped at 14 / 22", function()
		local Movement = loadModule(GAME .. "/shared/src/server/Movement.luau", {
			game = {
				GetService = function()
					return {
						WaitForChild = function()
							return {
								WaitForChild = function()
									return Config
								end,
							}
						end,
					}
				end,
			},
			script = { Parent = { Zones = "Zones" } },
			require = function(x)
				return if x == "Zones" then {} else Config
			end,
			setmetatable = setmetatable,
			math = math,
			table = table,
			os = os,
		})
		local swift = {
			walk = Config.WeaponAffix.SwiftWalk,
			sprint = Config.WeaponAffix.SwiftSprint,
			walkCap = Config.WeaponAffix.SwiftWalkCap,
			sprintCap = Config.WeaponAffix.SwiftSprintCap,
		}
		eq(Movement.baseSpeed(false, nil), Config.WalkSpeed, "no bonus: walk")
		eq(Movement.baseSpeed(true, nil), Config.SprintSpeed, "no bonus: sprint")
		eq(Movement.baseSpeed(false, swift), math.min(Config.WalkSpeed + 1.5, 14), "Swift walk")
		eq(Movement.baseSpeed(true, swift), math.min(Config.SprintSpeed + 1.5, 22), "Swift sprint")
		local big = { walk = 50, sprint = 50, walkCap = 14, sprintCap = 22 }
		eq(Movement.baseSpeed(false, big), 14, "walk cap")
		eq(Movement.baseSpeed(true, big), 22, "sprint cap")
		local low = { walk = 1.5, sprint = 1.5, walkCap = 1, sprintCap = 1 }
		eq(Movement.baseSpeed(false, low), Config.WalkSpeed, "a cap never slows below base")
		local player: any = {}
		Movement.setBonus(player, swift)
		eq(Movement.bonusOf(player), swift, "set")
		Movement.reset(player) -- death or extract
		eq(Movement.bonusOf(player), nil, "reset clears it")
		Movement.setBonus(player, swift)
		Movement.setBonus(player, nil)
		eq(Movement.bonusOf(player), nil, "unequip clears it")
	end)

	test("prefix effects: Melee wires held effects and cleans them up", function()
		local melee = fs.readFile(GAME .. "/shared/src/server/Melee.luau")
		local unequip = string.match(melee, "function Melee%.unequip.-\nend")
		check(unequip ~= nil, "unequip found")
		check(string.find(unequip, "s.grip:Destroy()", 1, true) ~= nil, "the grip (and its light) is destroyed")
		check(string.find(unequip, "Movement.setBonus(player, nil)", 1, true) ~= nil, "Swift is cleared on unequip")
		check(string.find(melee, "light.Parent = grip", 1, true) ~= nil, "the Luminous light lives on the grip")
		local _, lights = string.gsub(melee, 'Instance.new%("PointLight"%)', "")
		eq(lights, 1, "one light")
		check(string.find(melee, "light.Range = stats.lightRadius", 1, true) ~= nil, "radius from stats")
		-- OT-443 (D46): a break keeps the weapon (durability 0) and unequips it, without deleting
		-- it from raid.gear or calling onBroken
		local breakBranch = string.match(melee, "if broke then(.-)\n\telse\n\t\tpublish%(player, s%)") or ""
		check(string.find(breakBranch, "Melee.unequip(player)", 1, true) ~= nil, "a break unequips")
		check(string.find(breakBranch, "gear.durability = 0", 1, true) ~= nil, "a break keeps the weapon at 0")
		check(string.find(breakBranch, "table.remove(raid.gear", 1, true) == nil, "a break does not delete it")
		check(string.find(breakBranch, "onBroken(", 1, true) == nil, "a break does not call onBroken")
		check(
			string.find(melee, "function Melee.reset(player: Player)\n\tMelee.unequip(player)", 1, true) ~= nil,
			"reset unequips"
		)
		check(
			string.find(melee, "WeaponEffects.onHit(player, killer, mob, stats, now)", 1, true) ~= nil,
			"hits feed the effects"
		)
		check(
			string.find(melee, "Noise.emit(root.Position, stats.noiseRadius", 1, true) ~= nil,
			"Silent uses the stats radius"
		)
		eq(
			stashDeps.WeaponAffix.stats(
				{ id = "machete", rarity = "rare", level = 1, prefixes = { "silent" }, seed = 0, durability = 1 },
				Weapons,
				Config.WeaponAffix
			).noiseRadius,
			12,
			"Silent is 12"
		)
		-- the killer's "lit" sense reads the flashlight only, never a light in the world
		local ai = fs.readFile(GAME .. "/shared/src/server/KillerAI.luau")
		check(
			string.find(ai, "if opts.isLit(player) then k.senses.sightLit", 1, true) ~= nil,
			"sightLit comes from isLit"
		)
		check(string.find(ai, "PointLight", 1, true) == nil, "KillerAI never looks for lights")
	end)
end
