-- Tests: OT-090 wired director
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local Inventory = _ExtractTestCtx.Inventory
	local ItemDb = _ExtractTestCtx.ItemDb
	local MobCredit = _ExtractTestCtx.MobCredit
	local SHARED = _ExtractTestCtx.SHARED
	local Weighted = _ExtractTestCtx.Weighted
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	-- OT-090: the wired director. The real MobDirector, MobBrain, behavior modules, MobRuntime
	-- (think, act, windup, attack), MobEffects, MobSteering and MobLoot; fake spawn rigs,
	-- players, Noise, Flashlight, PathfindingService and workspace raycasts.
	local function ot090Harness(data: any)
		local v = roblox.Vector3
		local log = { acts = 0, stepEffects = 0, rays = 0, paths = 0, damage = {}, slows = {}, steals = 0 }
		local occluded: { [any]: boolean } = {} -- player -> a wall between every mob and them
		local lit: { [any]: boolean } = {}
		local state = { blockedSteer = false }
		local pureEnv = table.clone(buildEnv)
		pureEnv.script = { Parent = { Weighted = "Weighted" } }
		pureEnv.require = function()
			return Weighted
		end
		local Rules = loadModule(SHARED .. "MobRules.luau", pureEnv)
		local deps: { [any]: any } = {
			Config = Config,
			Inventory = Inventory,
			ItemDb = ItemDb,
			MobRules = Rules,
			MobCredit = MobCredit,
			Weighted = Weighted,
			MobBrain = loadModule(SHARED .. "MobBrain.luau", buildEnv),
			MobRegistry = {
				get = function(id: any)
					return if id == data.id then data else nil
				end,
			},
			Zones = {
				rootOf = function(p: any)
					return p.root
				end,
				humanoidOf = function(p: any)
					return p.fakeHum
				end,
			},
			AntiCheat = { allowTeleport = function() end, flag = function() end },
			Movement = {
				slow = function(p: any, factor: number, seconds: number)
					table.insert(log.slows, { p = p, factor = factor, seconds = seconds })
				end,
			},
			Flashlight = {
				isOn = function(p: any): boolean
					return lit[p] == true
				end,
				drain = function() end,
			},
			Noise = {
				emit = function() end,
				heardAt = function()
					return nil
				end,
			},
			LootSpawner = { createPickup = function() end },
			Remotes = { fire = function() end },
		}
		for _, id in { "pack_thief", "shambler", "ambusher", "drifter", "guard", "circler" } do
			deps["MobBehaviors/" .. id] = loadModule(SHARED .. "MobBehaviors/" .. id .. ".luau", buildEnv)
		end
		local pathService = {
			CreatePath = function()
				return {
					Status = roblox.Enum.PathStatus.Success,
					ComputeAsync = function()
						log.paths += 1
					end,
					GetWaypoints = function()
						return {}
					end,
				}
			end,
		}
		local shared = {
			WaitForChild = function(_, key: string)
				if key == "MobBehaviors" then
					return {
						WaitForChild = function(_, id: string)
							return "MobBehaviors/" .. id
						end,
					}
				end
				return key
			end,
		}
		local env = table.clone(buildEnv)
		env.game = {
			GetService = function(_, name: string)
				if name == "PathfindingService" then
					return pathService
				end
				return {
					WaitForChild = function()
						return shared
					end,
				}
			end,
		}
		env.workspace = {
			Raycast = function(_, origin: any, direction: any)
				log.rays += 1
				if state.blockedSteer then
					return {
						Instance = {
							IsDescendantOf = function()
								return false
							end,
						},
						Normal = -direction.Unit,
						Position = origin + direction,
					}
				end
				return nil
			end,
		}
		env.script = {
			Parent = {
				AntiCheat = "AntiCheat",
				Flashlight = "Flashlight",
				Movement = "Movement",
				Zones = "Zones",
				Noise = "Noise",
				MobEffects = "MobEffects",
				MobRuntime = "MobRuntime",
				MobSteering = "MobSteering",
				LootSpawner = "LootSpawner",
				Remotes = "Remotes",
			},
		}
		env.require = function(key: any)
			return deps[key] or error("unexpected require " .. tostring(key))
		end
		env.setmetatable = setmetatable
		env.pcall = pcall
		env.os = os
		env.RaycastParams = {
			new = function()
				return {}
			end,
		}
		env.Random = {
			new = function()
				return {
					NextNumber = function()
						return 0.5
					end,
				}
			end,
		}
		deps.MobEffects = loadModule(GAME .. "/shared/src/server/MobEffects.luau", env)
		local Runtime = loadModule(GAME .. "/shared/src/server/MobRuntime.luau", env)
		deps.MobSteering = loadModule(GAME .. "/shared/src/server/MobSteering.luau", env)
		local MobLoot = loadModule(GAME .. "/shared/src/server/MobLoot.luau", env)
		local made: { any } = {}
		local function spawn(o: any): any
			local model = roblox.Instance.new("Model")
			local rp = roblox.Instance.new("Part")
			rp.Name, rp.Position, rp.Parent = "HumanoidRootPart", o.position, model
			for _, x in { -1, 1 } do
				local eye = roblox.Instance.new("Part")
				eye.Name, eye.Parent = "Eye" .. x, model
			end
			model.Parent = o.worldFolder
			local uid = #made + 1
			model:SetAttribute("MobUid", uid)
			local mob: { [string]: any } = {
				uid = uid,
				id = o.data.id,
				data = o.data,
				model = model,
				root = rp,
				home = o.position,
				humanoid = { WalkSpeed = 0 },
				dormant = false,
				staggerUntil = -math.huge,
				carrying = false,
				carriedItem = nil,
				damageByUserId = {},
				spawnedAt = 0,
				dead = false,
			}
			mob.humanoid.MoveTo = function(_, goal: any)
				mob.goal = goal
			end
			mob.isAlive = function()
				return not mob.dead and model.Parent ~= nil
			end
			mob.despawn = function()
				model.Parent = nil
			end
			table.insert(made, mob)
			return mob
		end
		deps.MobRuntime = setmetatable({
			spawn = spawn,
			act = function(...)
				log.acts += 1
				return Runtime.act(...)
			end,
			stepEffects = function(now: number)
				log.stepEffects += 1
				Runtime.stepEffects(now)
			end,
		}, { __index = Runtime })
		local Director = loadModule(GAME .. "/shared/src/server/MobDirector.luau", env)
		local players: { any } = {}
		local function player(userId: number, pos: any): any
			local character = roblox.Instance.new("Model")
			local root = roblox.Instance.new("Part")
			root.Name, root.Position, root.Parent = "HumanoidRootPart", pos, character
			local hum = roblox.Instance.new("Humanoid")
			hum.Health, hum.Parent = 100, character
			local fakeHum = { Health = 100, Died = {} }
			function fakeHum.Died.Once(_, _fn) end
			local p = { UserId = userId, Character = character, root = root, fakeHum = fakeHum }
			table.insert(players, p)
			return p
		end
		local clock = 0
		local space = roblox.Instance.new("Folder")
		local marker = roblox.Instance.new("Part")
		marker.Position = v.new(66, 0, 0)
		local function start(cap: number, extra: { [string]: any }?): any
			local context: { [string]: any } = {
				manifest = {
					mobs = {
						cap = cap,
						raidTotalCap = cap,
						respawnSeconds = { 20, 20 },
						spawns = { { mob = data.id, weight = 1 } },
					},
				},
				markers = { mobs = { marker } },
				alivePlayers = function()
					return players
				end,
				worldFolder = space,
				isActive = function()
					return true
				end,
				damagePlayerByMob = function(p: any, amount: number, name: string)
					table.insert(log.damage, { p = p, amount = amount, name = name })
				end,
			}
			for k, value in extra or {} do
				context[k] = value
			end
			return Director.start(context, {
				manual = true,
				now = function()
					return clock
				end,
				random = function()
					return 0.5
				end,
				visible = function(_from: any, to: any): boolean
					for _, p in players do
						if (p.root.Position - to).Magnitude < 0.01 then
							return not occluded[p]
						end
					end
					return false -- spawn rays: the marker is out of sight
				end,
			})
		end
		return {
			Runtime = Runtime,
			MobEffects = deps.MobEffects,
			MobLoot = MobLoot,
			log = log,
			made = made,
			player = player,
			occluded = occluded,
			lit = lit,
			state = state,
			start = start,
			setClock = function(t: number)
				clock = t
			end,
			near = function(p: any, mob: any, offset: number)
				p.root.Position = mob.root.Position + v.new(offset, 0, 0)
			end,
			cleanup = function()
				space:Destroy()
				marker:Destroy()
			end,
		}
	end

	test(
		"OT-090: a lit player inside aggroLit turns a Hollowed from idle to chase; out of range or occluded is not seen",
		function()
			local hollowed = loadModule(SHARED .. "Mobs/hollowed.luau")
			local h = ot090Harness(hollowed)
			local p = h.player(1, roblox.Vector3.zero)
			local director = h.start(1)
			director.step()
			eq(director.stats().alive, 1, "the Hollowed spawned")
			local mob = h.made[1]
			-- 28 studs: beyond aggro (22), inside aggroLit (33)
			h.near(p, mob, -28)
			h.setClock(0.2)
			director.step()
			eq(director.stats().losRays, 0, "unlit and outside aggro: no line-of-sight ray")
			check(mob.model:GetAttribute("MobState") ~= "chase", "an unlit player at 28 studs is ignored")
			h.lit[p] = true
			h.setClock(0.4)
			director.step()
			eq(director.stats().losRays, 1, "lit and inside aggroLit: one ray")
			eq(mob.model:GetAttribute("MobState"), "chase", "the lit player is chased")
			check(mob.goal ~= nil and (mob.goal - p.root.Position).Magnitude < 0.01, "steering heads for the player")
			eq(mob.humanoid.WalkSpeed, hollowed.stats.chaseSpeed, "at chase speed")
			h.cleanup()

			-- a lit player beyond aggroLit, and an occluded lit player inside it
			local h2 = ot090Harness(hollowed)
			local far = h2.player(2, roblox.Vector3.zero)
			local d2 = h2.start(1)
			d2.step()
			local m2 = h2.made[1]
			h2.lit[far] = true
			h2.near(far, m2, -40)
			h2.setClock(0.2)
			d2.step()
			eq(d2.stats().losRays, 0, "beyond aggroLit: no ray")
			check(m2.model:GetAttribute("MobState") ~= "chase", "a lit player at 40 studs is ignored")
			h2.near(far, m2, -10)
			h2.occluded[far] = true
			h2.setClock(0.4)
			d2.step()
			eq(d2.stats().losRays, 1, "inside aggro: one ray")
			check(m2.model:GetAttribute("MobState") ~= "chase", "an occluded player is not seen")
			h2.cleanup()
		end
	)

	test("OT-090: one windup, then one hit through damagePlayerByMob; act and stepEffects once per tick", function()
		local hollowed = loadModule(SHARED .. "Mobs/hollowed.luau")
		local h = ot090Harness(hollowed)
		local p = h.player(1, roblox.Vector3.zero)
		local director = h.start(1)
		director.step()
		local mob = h.made[1]
		h.near(p, mob, 2)
		local ticks = 1
		for i = 1, 4 do
			h.setClock(i * 0.2)
			director.step()
			ticks += 1
			eq(director.stats().acts, 1, `tick {i}: act once for the one mob`)
			eq(h.log.acts, i, `tick {i}: act calls so far`)
			eq(h.log.stepEffects, ticks, `tick {i}: stepEffects once per tick`)
			if i == 1 then
				eq(mob.model:GetAttribute("MobTell"), "grab", "the windup tell shows")
			end
			eq(#h.log.damage, 0, `tick {i}: no hit during the 0.8 s windup`)
		end
		h.setClock(1.0)
		director.step()
		eq(#h.log.damage, 1, "the hit lands when the windup ends")
		eq(h.log.damage[1].amount, 6, "grab damage")
		eq(h.log.damage[1].p, p, "on the player in range")
		eq(mob.model:GetAttribute("MobTell"), nil, "tell cleared after the hit")
		eq(#h.log.slows, 1, "the grab slows through Movement")
		check(h.MobEffects.slowedUntil(p) ~= nil, "the slow is tracked")
		for i = 6, 15 do
			h.setClock(i * 0.2)
			director.step()
		end
		eq(#h.log.damage, 1, "recovery and cooldown: no second hit within 2 s")
		director.stop()
		eq(h.MobEffects.slowedUntil(p), nil, "stop (raid end) forgets every mob slow")
		h.cleanup()
	end)

	test("OT-090: a dormant mob casts no ray, computes no path and is not acted on", function()
		local hollowed = loadModule(SHARED .. "Mobs/hollowed.luau")
		local h = ot090Harness(hollowed)
		local p = h.player(1, roblox.Vector3.zero)
		local director = h.start(1)
		director.step()
		local mob = h.made[1]
		h.state.blockedSteer = true
		h.near(p, mob, -(Config.Mobs.DormantRadius + 5))
		h.setClock(0.2)
		h.log.rays, h.log.paths, h.log.acts, h.log.stepEffects = 0, 0, 0, 0
		for i = 1, 10 do
			h.setClock(0.2 + i * 0.2)
			director.step()
			eq(director.stats().losRays, 0, "no line of sight")
		end
		check(mob.dormant, "the mob is dormant")
		eq(h.log.rays, 0, "no steering ray")
		eq(h.log.paths, 0, "no path")
		eq(h.log.acts, 0, "no act")
		eq(h.log.stepEffects, 10, "stepEffects still runs once per tick")
		director.stop()
		h.cleanup()
	end)

	test("OT-090: stop and clearPlayer release windups, slows and attacker slots", function()
		local hollowed = loadModule(SHARED .. "Mobs/hollowed.luau")
		local h = ot090Harness(hollowed)
		local p = h.player(1, roblox.Vector3.zero)
		local director = h.start(1)
		director.step()
		local first = h.made[1]
		-- three more attackers: copies of the first with their own uids
		local grab = hollowed.attacks[1]
		local mobs = { first }
		h.near(p, first, 2)
		check(h.Runtime.windup(first, grab, 1, 0), "the first windup")
		for i = 2, 4 do
			local extra = table.clone(first)
			extra.uid = 100 + i
			extra.isAlive = function()
				return true
			end
			mobs[i] = extra
		end
		check(h.Runtime.windup(mobs[2], grab, 1, 0), "a second attacker")
		check(h.Runtime.windup(mobs[3], grab, 1, 0), "a third attacker")
		check(not h.Runtime.windup(mobs[4], grab, 1, 0), "a fourth attacker is refused (cap 3)")
		h.Runtime.clearPlayer(p)
		check(h.Runtime.windup(mobs[4], grab, 1, 0), "clearPlayer freed the player's attacker slots")
		h.MobEffects.slow(p, 0.4, 1.2)
		check(h.MobEffects.slowedUntil(p) ~= nil, "a slow is active")
		h.Runtime.clearPlayer(p)
		eq(h.MobEffects.slowedUntil(p), nil, "clearPlayer forgets the slow")
		check(h.Runtime.windup(first, grab, 1, 0.1), "the first mob winds up again")
		eq(first.model:GetAttribute("MobTell"), "grab", "its tell shows")
		director.stop()
		eq(first.model:GetAttribute("MobTell"), nil, "stop clears every tell")
		-- the player's WalkSpeed itself is Movement's: RaidManager resets it next to clearPlayer
		local raid = fs.readFile(GAME .. "/shared/src/server/RaidManager.luau")
		check(
			string.find(raid, "Movement.reset(player)\n\t\tMobRuntime.clearPlayer(player)", 1, true) ~= nil,
			"death and extract: Movement.reset then MobRuntime.clearPlayer"
		)
		local _, leaves = string.gsub(raid, "MobRuntime%.clearPlayer%(player%)", "")
		eq(leaves, 2, "finish (death, extract, MIA) and leaving both clear the player")
		h.cleanup()
	end)

	test("OT-090: a Gremlin's steal goes through MobLoot.noteSteal and the cap of 2 holds", function()
		local gremlin = table.clone(loadModule(SHARED .. "Mobs/gremlin.luau"))
		gremlin.pack = { min = 1, max = 1, tether = 25 } -- one thief keeps the fixture simple
		local h = ot090Harness(gremlin)
		local p = h.player(1, roblox.Vector3.zero)
		local inv = Inventory.fromCounts({ canned_food = 4 }, { slots = 20, maxWeight = 100 }, ItemDb)
		local sent = 0
		h.MobLoot.start({
			players = function()
				return { p }
			end,
			onPickup = function() end,
			onSteal = function()
				h.log.steals += 1
			end,
		})
		h.MobLoot.beginRaid(p)
		local director = h.start(1, {
			inventoryOf = function(player: any)
				return if player == p then inv else nil
			end,
			equippedOf = function()
				return nil
			end,
			stealsSoFar = h.MobLoot.stealsSoFar,
			sendInventory = function()
				sent += 1
			end,
			noteSteal = h.MobLoot.noteSteal,
		})
		director.step()
		local thief = h.made[1]
		h.near(p, thief, 2)
		for i = 1, 4 do
			h.setClock(i * 0.2)
			director.step()
		end
		eq(h.log.steals, 1, "one steal, booked by MobLoot.noteSteal")
		eq(h.MobLoot.stealsSoFar(p), 1, "stealsSoFar reads the raid book")
		eq(inv.items.canned_food, 3, "one item left the raid inventory")
		check(thief.carrying and thief.carriedItem == "canned_food", "the thief carries it")
		check(sent >= 1, "the victim's inventory was re-sent")
		h.setClock(1.0)
		director.step()
		eq(thief.model:GetAttribute("MobState"), "flee", "a carrying thief flees")
		-- two more thieves, driven through the runtime: the second steal lands, the third is capped
		local steal = gremlin.attacks[1]
		for i = 2, 3 do
			local extra = table.clone(thief)
			extra.uid, extra.carrying, extra.carriedItem = 200 + i, false, nil
			extra.isAlive = function()
				return true
			end
			local brain = { mob = gremlin, targetId = 1, carrying = false }
			check(h.Runtime.windup(extra, steal, 1, 10 * i), `thief {i} winds up`)
			check(h.Runtime.attack(extra, brain, steal, 1, 10 * i + 0.5), `thief {i} lands`)
			eq(extra.carrying, i == 2, `thief {i} carries an item only under the cap`)
		end
		eq(h.log.steals, 2, "two steals booked")
		eq(h.MobLoot.stealsSoFar(p), 2, "the cap of 2 is reached")
		eq(inv.items.canned_food, 2, "exactly two items were taken")
		director.stop()
		h.MobLoot.stop()
		h.cleanup()
	end)

	test("OT-090: 14 mobs never compute more than 3 paths a second", function()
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
		-- every player 20 studs away (awake, outside aggro), every line blocked: each mob wants a path
		for i, p in players do
			p.root.Position = roblox.Vector3.new(66 - 20, 0, i)
		end
		h.state.blockedSteer = true
		local perWindow: { [number]: number } = {}
		local rays, steps, ms = 0, 0, 0
		for tick = 1, 25 do
			local t = tick * 0.2
			h.setClock(t)
			local before, raysBefore = h.log.paths, h.log.rays
			local started = os.clock()
			director.step()
			ms += (os.clock() - started) * 1000
			local window = math.floor(t + 1e-9)
			perWindow[window] = (perWindow[window] or 0) + h.log.paths - before
			rays += h.log.rays - raysBefore
			steps += director.stats().steps
		end
		local total = 0
		for window, n in perWindow do
			check(n <= Config.Mobs.PathBudgetPerSecond, `second {window}: {n} paths exceeds the budget`)
			total += n
		end
		check(total > 0, "blocked mobs did compute paths")
		eq(steps, 14 * 25, "every mob stepped every tick")
		print(
			`       measured: {string.format("%.2f", rays / steps)} steering rays per mob per tick, {total} paths in 5 s, `
				.. `{string.format("%.3f", ms / 25)} ms per wired tick (14 mobs, 4 players, Lune)`
		)
		director.stop()
		h.cleanup()
	end)

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.ot090Harness = ot090Harness
end
