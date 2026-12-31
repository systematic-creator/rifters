-- Tests: OT-515 Convergence unlock from the player's own FP (D382, spec 07 section 7.1)
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local Config = _ExtractTestCtx.Config
	local Evolution = _ExtractTestCtx.Evolution
	local EvolutionConfig = _ExtractTestCtx.EvolutionConfig
	local FACTIONS_DIR = _ExtractTestCtx.FACTIONS_DIR
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local MapList = _ExtractTestCtx.MapList
	local SHARED = _ExtractTestCtx.SHARED
	local Stash = _ExtractTestCtx.Stash
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-515 convergence any-three personal unlock")

	local noop = function() end

	local function tiers(): { any }
		return {
			{ name = "Rank 1", cp = 0 },
			{ name = "Rank 2", cp = 100 },
			{ name = "Rank 3", cp = 300 },
			{ name = "Rank 4", cp = 800 },
			{ name = "Rank 5", cp = 2000 },
		}
	end

	local horror = loadModule(FACTIONS_DIR .. "/horror.luau")
	local fantasy = loadModule(FACTIONS_DIR .. "/fantasy.luau")
	local cartoon = loadModule(FACTIONS_DIR .. "/cartoon.luau")
	local western = loadModule(FACTIONS_DIR .. "/western.luau")
	local postapoc = loadModule(FACTIONS_DIR .. "/postapoc.luau")
	local factions: { any } = {
		horror,
		fantasy,
		cartoon,
		western,
		postapoc,
		{ id = "fusion", status = "open", hidden = true, tiers = tiers() },
		{ id = "secret", status = "hidden", tiers = tiers() },
	}

	local function profileWith(totals: { [string]: number }): any
		local p = Stash.defaultProfile(EvolutionConfig)
		for id, total in totals do
			p.factions[id] = { cp = 0, cpTotal = total, quests = {} }
		end
		return p
	end

	test("OT-515 two visible factions at rank 4 are not enough; three are enough", function()
		local two = profileWith({ horror = 800, fantasy = 800, cartoon = 799 })
		eq(Evolution.qualifyingCount(two, factions, EvolutionConfig), 2, "799 FP is below rank 4")
		eq(Evolution.unlockReady(two, factions, EvolutionConfig), false, "two do not unlock")
		local three = profileWith({ horror = 800, fantasy = 800, cartoon = 800 })
		eq(Evolution.qualifyingCount(three, factions, EvolutionConfig), 3, "three at rank 4")
		eq(Evolution.unlockReady(three, factions, EvolutionConfig), true, "three unlock")
	end)

	test("OT-515 the Ashfall Union counts once on its combined lifetime FP", function()
		local split = profileWith({ western = 400, postapoc = 400 })
		eq(Evolution.qualifyingCount(split, factions, EvolutionConfig), 1, "400 + 400 combined reaches rank 4 once")
		local both = profileWith({ western = 2000, postapoc = 2000, horror = 800 })
		eq(Evolution.qualifyingCount(both, factions, EvolutionConfig), 2, "both Ashfall ledgers still count once")
		eq(Evolution.unlockReady(both, factions, EvolutionConfig), false, "Ashfall plus one other is not three")
	end)

	test("OT-515 hidden factions never count toward the Convergence unlock", function()
		local p = profileWith({ horror = 800, fantasy = 800, fusion = 99999, secret = 99999 })
		eq(Evolution.qualifyingCount(p, factions, EvolutionConfig), 2, "hidden FP is ignored")
		eq(Evolution.unlockReady(p, factions, EvolutionConfig), false, "hidden factions cannot unlock")
	end)

	-- HubEvolution with a stub world, as the OT-097 spec loads it.
	local function loadHub(): any
		local attrs: { [string]: any } = {}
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
		local deps = {
			Config = Config,
			Evolution = Evolution,
			FactionRegistry = {
				all = function()
					return factions
				end,
			},
			ItemDb = ItemDb,
			MapList = MapList,
			RemoteArgs = loadModule(SHARED .. "RemoteArgs.luau"),
			AntiCheat = {
				cooldown = function()
					return true
				end,
				flag = noop,
			},
			HubServer = {},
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
			GameId = Config.Hub.Evolution.DevGameId,
			GetService = function(_, name: string)
				if name == "Players" then
					return {
						GetPlayers = function()
							return h.players
						end,
					}
				end
				return folder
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

	local function ritualOpenProfile(totals: { [string]: number }): any
		local p = profileWith(totals)
		Evolution.start(p, true, 10)
		for _, map in MapList do
			p.hub.evolution.chapters.three_fronts[map.id] = true
		end
		p.hub.evolution.chapters.hold_the_line = 8
		p.hub.evolution.chapters.tribute = true
		return p
	end

	test("OT-515 two players see different Convergence views from their own FP", function()
		local h = loadHub()
		local low = profileWith({ horror = 800, fantasy = 800 })
		local high = profileWith({ horror = 800, fantasy = 800, cartoon = 800 })
		local lowView = h.module.view(low)
		local highView = h.module.view(high)
		eq(lowView.ready, false, "two own factions at rank 4: not ready")
		eq(lowView.qualifying, 2, "the low player sees their own count")
		check(string.find(lowView.missing, "cartoon", 1, true) ~= nil, "the low player is missing cartoon")
		eq(highView.ready, true, "three own factions at rank 4: ready")
		eq(highView.qualifying, 3, "the high player sees their own count")
		eq(h.module.personalReady(low, factions), false, "personalReady: low")
		eq(h.module.personalReady(high, factions), true, "personalReady: high")
	end)

	test("OT-515 a player below the requirement cannot start because another player qualifies", function()
		local h = loadHub()
		local lowPlayer = h.player("Low")
		local highPlayer = h.player("High")
		h.profiles[lowPlayer] = profileWith({ horror = 800, fantasy = 800 })
		h.profiles[highPlayer] = profileWith({ horror = 800, fantasy = 800, cartoon = 800 })
		h.handlers.EvolutionAction(lowPlayer, "start")
		eq(h.profiles[lowPlayer].hub.evolution.state, "locked", "the low player stays locked")
		h.handlers.EvolutionAction(highPlayer, "start")
		eq(h.profiles[highPlayer].hub.evolution.state, "active", "the qualifying player starts")
	end)

	test("OT-515 a player below the requirement gets no ritual reward while another qualifies", function()
		local h = loadHub()
		local lowPlayer = h.player("Low")
		local highPlayer = h.player("High")
		h.profiles[lowPlayer] = ritualOpenProfile({})
		h.profiles[highPlayer] = ritualOpenProfile({ horror = 800, fantasy = 800, cartoon = 800 })
		h.inRing.Low = true
		h.inRing.High = true
		h.tick(110)
		eq(h.profiles[highPlayer].hub.evolution.state, "done", "the qualifying player completes")
		eq(h.profiles[highPlayer].factions.horror.cpTotal, 950, "the qualifying player is paid 150 FP once")
		eq(h.profiles[lowPlayer].hub.evolution.state, "active", "the low player does not complete")
		eq(h.profiles[lowPlayer].factions.horror, nil, "the low player receives no FP reward")
	end)

	test("OT-515 the ritual does not charge when nobody in the ring personally qualifies", function()
		local h = loadHub()
		local lowPlayer = h.player("Low")
		h.profiles[lowPlayer] = ritualOpenProfile({})
		h.inRing.Low = true
		h.tick(110)
		eq(h.profiles[lowPlayer].hub.evolution.state, "active", "no completion without a qualifying player")
		eq(h.root:GetAttribute("RitualProgress"), 0, "the charge never starts")
	end)
end
