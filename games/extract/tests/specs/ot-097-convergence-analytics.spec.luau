-- Tests: OT-097 analytics for the Convergence quest and cosmetic equips (docs/analytics.md):
-- the three events' schemas, their dimensions, and one call per server site (HubEvolution's
-- tribute and ritual, the CosmeticEquip handler), none for a rejected request.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local Config = _ExtractTestCtx.Config
	local Cosmetics = _ExtractTestCtx.Cosmetics
	local Evolution = _ExtractTestCtx.Evolution
	local EvolutionConfig = _ExtractTestCtx.EvolutionConfig
	local FACTIONS_DIR = _ExtractTestCtx.FACTIONS_DIR
	local Faction = _ExtractTestCtx.Faction
	local GAME = _ExtractTestCtx.GAME
	local Inventory = _ExtractTestCtx.Inventory
	local ItemDb = _ExtractTestCtx.ItemDb
	local MapList = _ExtractTestCtx.MapList
	local PlaceIds = _ExtractTestCtx.PlaceIds
	local RemoteArgs = _ExtractTestCtx.RemoteArgs
	local SHARED = _ExtractTestCtx.SHARED
	local Shop = _ExtractTestCtx.Shop
	local Stash = _ExtractTestCtx.Stash
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	print("ot-097 convergence and cosmetic analytics")

	local Events = loadModule(SHARED .. "AnalyticsEvents.luau")
	local noop = function() end

	test("ot-097: the three events validate good fields and reject bad ones", function()
		local good = {
			convergence_chapter = { { chapter = 1 }, { chapter = 2 }, { chapter = 3 } },
			convergence_ritual = { { result = "joined" }, { result = "completed" }, { result = "failed" } },
			cosmetic_equip = { { cosmetic = "beam_amber" }, { cosmetic = "beam_magenta" }, { cosmetic = "default" } },
		}
		for name, list in good do
			check(Events.validate(name, Events.catalogue[name].sample) ~= nil, name .. ": the sample validates")
			for _, fields in list do
				check(Events.validate(name, fields) ~= nil, `{name}: a good field set`)
			end
		end
		local long = string.rep("x", Events.maxString + 1)
		local bad = {
			convergence_chapter = {
				{},
				{ chapter = 0 },
				{ chapter = 4 },
				{ chapter = 2.5 },
				{ chapter = "3" },
				{ chapter = long },
				{ chapter = 3, extra = 1 },
				{ chapter = 3, userId = 12345 },
			},
			convergence_ritual = {
				{},
				{ result = "won" },
				{ result = long },
				{ result = "joined", extra = "x" },
				{ result = 1 },
			},
			cosmetic_equip = {
				{},
				{ cosmetic = "beam_unknown" },
				{ cosmetic = "Lantern Amber" },
				{ cosmetic = long },
				{ cosmetic = "beam_amber", name = "Player1" },
				{ cosmetic = "" },
			},
		}
		for name, list in bad do
			for i, fields in list do
				eq(Events.validate(name, fields), nil, `{name}: bad field set {i}`)
			end
		end
	end)

	test("ot-097: the cosmetic enum is exactly the Cosmetics beams plus default", function()
		local rule = Events.catalogue.cosmetic_equip.fields.cosmetic
		local want = { default = true }
		for _, c in Cosmetics.List or Cosmetics.list or {} do
			want[c.id] = true
		end
		local count = 0
		for id in want do
			count += 1
			eq(rule.values[id], true, id .. " is allowed")
		end
		check(count >= 8, "seven beams and default")
		for id in rule.values do
			eq(want[id], true, id .. " is a Cosmetics id or default")
		end
	end)

	test("ot-097: each event goes out with one breakdown and no player data", function()
		local calls: { any } = {}
		local service = {
			LogCustomEvent = function(_, ...)
				table.insert(calls, table.pack(...))
			end,
		}
		local Analytics = loadModule(GAME .. "/shared/src/server/Analytics.luau", {
			game = {
				GetService = function(_, name)
					if name == "AnalyticsService" then
						return service
					elseif name == "RunService" then
						return {
							IsStudio = function()
								return false
							end,
						}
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
			},
			require = function()
				return Events
			end,
			Enum = roblox.Enum,
			os = os,
			task = {
				defer = function(fn)
					fn()
				end,
			},
		})
		local player = { Parent = true }
		Analytics.log(player, "convergence_chapter", { chapter = 3 })
		Analytics.log(player, "convergence_ritual", { result = "failed" })
		Analytics.log(player, "cosmetic_equip", { cosmetic = "default" })
		Analytics.log(player, "cosmetic_equip", { cosmetic = "not_a_beam" })
		eq(#calls, 3, "three valid events; the bad one is dropped")
		local want = {
			{ "convergence_chapter", "chapter_3" },
			{ "convergence_ritual", "failed" },
			{ "cosmetic_equip", "default" },
		}
		for i, w in want do
			eq(calls[i][2], w[1], "event name " .. i)
			eq(calls[i][4].CustomField01, w[2], "breakdown " .. i)
			eq(calls[i][4].CustomField02, nil, "nothing else " .. i)
			eq(calls[i][4].CustomField03, nil, "nothing else either " .. i)
		end
	end)

	test("ot-097: CosmeticEquip logs once per equip, never for a rejected request", function()
		local p = Stash.defaultProfile(Config)
		local f = loadModule(FACTIONS_DIR .. "/horror.luau")
		local handlers, analytics = {}, {}
		local event = { Connect = noop }
		local fakeShared = {
			WaitForChild = function(_, name)
				return name
			end,
		}
		local modules = {
			Config = Config,
			Cosmetics = Cosmetics,
			Faction = Faction,
			Inventory = Inventory,
			ItemDb = ItemDb,
			MapList = MapList,
			PlaceIds = PlaceIds,
			Shop = Shop,
			Stash = Stash,
			RemoteArgs = RemoteArgs,
			FactionRegistry = {
				all = function()
					return { f }
				end,
				get = function(id)
					return if id == f.id then f else nil
				end,
			},
			AntiCheat = { start = noop, flag = noop },
			Analytics = {
				log = function(_, name, fields)
					analytics[#analytics + 1] = { name, fields }
				end,
				sale = noop,
			},
			Atmosphere = { apply = noop },
			Onboarding = { start = noop },
			ProfileStore = {
				onLoaded = noop,
				beforeRelease = noop,
				start = noop,
				get = function()
					return p
				end,
			},
			Remotes = {
				init = noop,
				on = function(name, _, handler)
					handlers[name] = handler
				end,
				fire = noop,
			},
			Teleport = {
				available = function()
					return false
				end,
			},
		}
		local services = {
			Players = { PlayerRemoving = event },
			ReplicatedStorage = {
				WaitForChild = function()
					return fakeShared
				end,
			},
			ServerScriptService = {
				FindFirstChild = function()
					return nil
				end,
			},
			TeleportService = { TeleportInitFailed = event },
			HttpService = {},
		}
		local hub = loadModule(GAME .. "/shared/src/server/HubServer.luau", {
			game = {
				GetService = function(_, name)
					return assert(services[name], name)
				end,
			},
			script = {
				Parent = setmetatable({}, {
					__index = function(_, name)
						return name
					end,
				}),
			},
			require = function(name)
				return assert(modules[name], name)
			end,
			task = { spawn = noop },
			Instance = {
				new = function()
					return { Triggered = event }
				end,
			},
			Enum = { KeyCode = { ButtonX = "ButtonX" } },
		})
		hub.start({ deployBoards = {}, trader = {}, shop = {}, stash = {} })
		local player = {}
		local function equips(): { any }
			local out = {}
			for _, a in analytics do
				if a[1] == "cosmetic_equip" then
					table.insert(out, a[2])
				end
			end
			return out
		end
		handlers.CosmeticEquip(player, "beam_amber")
		eq(#equips(), 0, "an unowned beam: rejected, nothing logged")
		handlers.CosmeticEquip(player, "beam_amber", "extra")
		eq(#equips(), 0, "extra arguments: rejected, nothing logged")
		handlers.CosmeticEquip(player, 42)
		eq(#equips(), 0, "a bad argument: rejected, nothing logged")
		p.cosmetics.owned.beam_amber = true
		handlers.CosmeticEquip(player, "beam_amber")
		local list = equips()
		eq(#list, 1, "one equip, one event")
		eq(list[1] and list[1].cosmetic, "beam_amber", "the equipped beam")
		check(Events.validate("cosmetic_equip", list[1]) ~= nil, "the fields validate")
		handlers.CosmeticEquip(player, "")
		list = equips()
		eq(#list, 2, "clearing logs once")
		eq(list[2] and list[2].cosmetic, "default", "clearing is the default beam")
		-- HubEvolution's events go out through HubServer.logConvergence, the two names only.
		table.clear(analytics)
		hub.logConvergence(player, "convergence_chapter", { chapter = 3 })
		hub.logConvergence(player, "convergence_ritual", { result = "joined" })
		hub.logConvergence(player, "cosmetic_equip", { cosmetic = "beam_amber" })
		eq(#analytics, 2, "the forwarder takes only the two Convergence events")
		eq(analytics[1][1], "convergence_chapter", "chapter forwarded")
		eq(analytics[1][2].chapter, 3, "with its field")
		eq(analytics[2][1], "convergence_ritual", "ritual forwarded")
	end)

	-- HubEvolution with a stub world: the Beacon, its ring, players, and a loop driven tick by tick.
	local function loadHub(log: { any }): any
		local attrs: { [string]: any } = { ConvergenceReady = true }
		local ring = {
			IsA = function()
				return true
			end,
		}
		local beacon = {
			FindFirstChild = function(_, name)
				return if name == "RitualRing" then ring else nil
			end,
		}
		local root: any = {
			Parent = true,
			GetAttribute = function(_, k)
				return attrs[k]
			end,
			SetAttribute = function(_, k, v)
				attrs[k] = v
			end,
			FindFirstChild = function(_, name)
				return if name == "Beacon" then beacon else nil
			end,
		}
		local h: any = { handlers = {}, profiles = {}, inRing = {}, players = {}, root = root }
		-- D382: the ritual needs the acting player's own FP, so the stub registry
		-- offers three visible factions and ritualReady below gives its own FP.
		local hubFactions = {
			loadModule(FACTIONS_DIR .. "/horror.luau"),
			loadModule(FACTIONS_DIR .. "/fantasy.luau"),
			loadModule(FACTIONS_DIR .. "/cartoon.luau"),
		}
		local deps = {
			Config = Config,
			Evolution = Evolution,
			FactionRegistry = {
				all = function()
					return hubFactions
				end,
			},
			ItemDb = ItemDb,
			MapList = MapList,
			RemoteArgs = RemoteArgs,
			AntiCheat = {
				cooldown = function()
					return true
				end,
				flag = noop,
			},
			HubServer = {
				logConvergence = function(player, name, fields)
					table.insert(log, { player = player, name = name, fields = fields })
				end,
			},
			ProfileStore = {
				get = function(player)
					return h.profiles[player]
				end,
				save = noop,
			},
			Remotes = {
				on = function(name, _, handler)
					h.handlers[name] = handler
				end,
				fire = noop,
			},
			Zones = {
				contains = function(_, pos)
					return h.inRing[pos] == true
				end,
			},
		}
		local folder = {}
		function folder.WaitForChild(_, name: string): any
			return if name == "Shared" then folder else name
		end
		local services = {
			Players = {
				GetPlayers = function()
					return h.players
				end,
			},
		}
		local env = table.clone(buildEnv)
		env.script = {
			Parent = {
				AntiCheat = "AntiCheat",
				HubServer = "HubServer",
				ProfileStore = "ProfileStore",
				Remotes = "Remotes",
				Zones = "Zones",
			},
		}
		env.game = {
			GameId = Config.Hub.Evolution.DevGameId, -- one player can run a ritual
			GetService = function(_, name: string)
				return services[name] or folder
			end,
		}
		env.workspace = {
			FindFirstChild = function(_, name)
				return if name == "HubWorld" then root else nil
			end,
		}
		env.Instance = {
			new = function()
				return { Triggered = { Connect = noop } }
			end,
		}
		env.task = {
			spawn = function(fn)
				h.loop = coroutine.create(fn)
			end,
			wait = function()
				coroutine.yield()
			end,
		}
		env.require = function(name: string): any
			return deps[name] or error("HubEvolution requires an unknown module " .. tostring(name))
		end
		h.module = loadModule(GAME .. "/shared/src/server/HubEvolution.luau", env)
		h.module.start()
		function h.tick(n: number)
			for _ = 1, n do
				local ok, err = coroutine.resume(h.loop)
				assert(ok, err)
			end
		end
		function h.player(name: string): any
			local hrp = {
				Position = name,
				IsA = function()
					return true
				end,
			}
			local player = {
				Name = name,
				Character = {
					FindFirstChild = function()
						return hrp
					end,
				},
			}
			table.insert(h.players, player)
			return player
		end
		return h
	end

	local function ritualReady(): any
		local p = Stash.defaultProfile(EvolutionConfig)
		-- D382: this player's own FP puts three visible factions at rank 4.
		for _, id in { "horror", "fantasy", "cartoon" } do
			p.factions[id] = { cp = 0, cpTotal = 800, quests = {} }
		end
		Evolution.start(p, true, 10)
		for _, map in MapList do
			p.hub.evolution.chapters.three_fronts[map.id] = true
		end
		p.hub.evolution.chapters.hold_the_line = 8
		p.hub.evolution.chapters.tribute = true
		return p
	end

	local function results(log: { any }, player: any): string
		local out = {}
		for _, e in log do
			if e.player == player then
				check(Events.validate(e.name, e.fields) ~= nil, e.name .. " validates")
				table.insert(out, if e.fields.result then e.fields.result else `{e.name}:{e.fields.chapter}`)
			end
		end
		return table.concat(out, ",")
	end

	test("ot-097: the tribute logs chapter 3 once; a refused tribute logs nothing", function()
		local log = {}
		local h = loadHub(log)
		local player = h.player("A")
		local p = Stash.defaultProfile(EvolutionConfig)
		h.profiles[player] = p
		Evolution.start(p, true, 10)
		p.coins = 0
		h.handlers.EvolutionAction(player, "tribute")
		eq(#log, 0, "not enough Credits: nothing logged")
		p.coins = 25000
		local rares = 0
		for _, item in ItemDb.List do
			if rares < 3 and (item.rarity == "rare" or item.rarity == "epic") then
				p.stash[item.id] = 1
				rares += 1
			end
		end
		h.handlers.EvolutionAction(player, "tribute")
		eq(p.hub.evolution.chapters.tribute, true, "the tribute was paid")
		eq(results(log, player), "convergence_chapter:3", "chapter 3, once")
		h.handlers.EvolutionAction(player, "tribute")
		eq(#log, 1, "a second tribute is refused and logs nothing")
		h.handlers.EvolutionAction(player, "bogus")
		eq(#log, 1, "bad arguments log nothing")
	end)

	test("ot-097: the ritual logs joined once per charge, then completed or failed", function()
		local Hub = loadHub({}).module
		local joined = {}
		eq(#Hub.ritualJoins(joined, { "a" }, "paused"), 0, "no join while paused")
		eq(#Hub.ritualJoins(joined, { "a" }, "charging"), 1, "the first charging second")
		eq(#Hub.ritualJoins(joined, { "a", "b" }, "charging"), 1, "only the newcomer")
		eq(#Hub.ritualJoins(joined, { "c" }, "complete"), 1, "a player there on the completing second")
		eq(Hub.ritualFailed(0.4, 0, false), true, "drained to nothing")
		eq(Hub.ritualFailed(0.4, 0.3, false), false, "still holding some charge")
		eq(Hub.ritualFailed(0, 0, false), false, "never started")
		eq(Hub.ritualFailed(0.99, 0, true), false, "a completion is not a failure")

		local log = {}
		local h = loadHub(log)
		local b = h.player("B")
		h.profiles[b] = ritualReady()
		h.inRing.B = true
		h.tick(20) -- 10 seconds of charge
		eq(results(log, b), "joined", "B joined once")
		h.inRing.B = false
		h.tick(60) -- the charge holds 10 s, then drains to nothing
		eq(results(log, b), "joined,failed", "B's charge drained: failed, once")
		h.tick(20)
		eq(results(log, b), "joined,failed", "nothing more while the ring is empty")

		local a = h.player("A")
		h.profiles[a] = ritualReady()
		h.inRing.A = true
		h.tick(100) -- 45 s of charge completes
		eq(h.profiles[a].hub.evolution.state, "done", "A finished the Convergence")
		eq(results(log, a), "joined,completed", "A joined once and completed once")
		eq(results(log, b), "joined,failed", "B, out of the ring, gets nothing more")
		h.tick(40)
		eq(results(log, a), "joined,completed", "a finished player standing in the ring logs nothing more")
		for _, e in log do
			eq(e.name, "convergence_ritual", "only ritual events from the loop")
		end
	end)
end
