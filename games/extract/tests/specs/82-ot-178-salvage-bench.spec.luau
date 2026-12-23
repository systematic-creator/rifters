-- Tests: OT-178 the hub salvage bench, the BaseAction remote and the salvage panel
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local Cosmetics = _ExtractTestCtx.Cosmetics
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
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	local function ot178Tests()
		local function salvageModule(): any
			local env = table.clone(buildEnv)
			env.script = { Parent = { ItemDb = "ItemDb" } }
			env.require = function(name: string): any
				return if name == "ItemDb" then ItemDb else error("unexpected require " .. tostring(name))
			end
			return loadModule(SHARED .. "Salvage.luau", env)
		end
		local Salvage = salvageModule()
		local CAP = Config.StashItemCap

		test("OT-178 BaseAction: one flat table, salvage only, hostile tables rejected", function()
			local ok = RemoteArgs.baseAction({ action = "salvage", id = "gold_watch", count = 2 }, CAP)
			check(ok ~= nil and ok.action == "salvage" and ok.id == "gold_watch" and ok.count == 2, "a plain request")
			local defaulted = RemoteArgs.baseAction({ action = "salvage", id = "g_abc123" }, CAP)
			eq(defaulted and defaulted.count, 1, "count defaults to 1 (a gear uid)")
			local hostile: { any } = {
				nil,
				"salvage",
				42,
				{},
				{ action = "salvage" },
				{ id = "gold_watch", count = 1 },
				{ action = "build", id = "gold_watch", count = 1 }, -- a later base action, not yet
				{ action = "choose", id = "western" },
				{ action = "SALVAGE", id = "gold_watch" },
				{ action = "salvage", id = "Gold Watch" },
				{ action = "salvage", id = "" },
				{ action = "salvage", id = string.rep("a", 65) },
				{ action = "salvage", id = 7 },
				{ action = "salvage", id = "gold_watch", count = 0 },
				{ action = "salvage", id = "gold_watch", count = -3 },
				{ action = "salvage", id = "gold_watch", count = 1.5 },
				{ action = "salvage", id = "gold_watch", count = 0 / 0 },
				{ action = "salvage", id = "gold_watch", count = math.huge },
				{ action = "salvage", id = "gold_watch", count = CAP + 1 },
				{ action = "salvage", id = "gold_watch", count = "2" },
				{ action = "salvage", id = "gold_watch", extra = true },
				{ action = "salvage", id = { "gold_watch" } },
				{ action = "salvage", id = "gold_watch", [1] = "x" },
				setmetatable({ action = "salvage", id = "gold_watch" }, {}),
			}
			for i = 1, 24 do
				eq(RemoteArgs.baseAction(hostile[i], CAP), nil, `hostile request {i} rejected`)
			end
			-- Net lists it as a client -> server request
			local net = fs.readFile(SHARED .. "Net.luau")
			check(string.find(net, '"BaseAction", --', 1, true) ~= nil, "Net.Events has BaseAction")
		end)

		-- The real HubServer handlers, with the services faked (as spec 32 does).
		local function hub(p: any)
			local handlers, intervals, messages, flags = {}, {}, {}, {}
			local saves, states = 0, 0
			local noop = function() end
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
				Salvage = Salvage,
				FactionRegistry = {
					all = function()
						return {}
					end,
					get = function()
						return nil
					end,
				},
				AntiCheat = {
					start = noop,
					flag = function(_, kind, remote)
						table.insert(flags, `{kind}:{remote}`)
					end,
				},
				Analytics = { log = noop, sale = noop },
				Atmosphere = { apply = noop },
				Onboarding = { start = noop },
				ProfileStore = {
					onLoaded = noop,
					beforeRelease = noop,
					start = noop,
					get = function()
						return p
					end,
					save = function()
						saves += 1
						return true
					end,
				},
				Remotes = {
					init = noop,
					on = function(name, interval, handler)
						handlers[name], intervals[name] = handler, interval
					end,
					fire = function(name, _, payload)
						if name == "Message" then
							table.insert(messages, payload)
						elseif name == "HubState" then
							states += 1
						end
					end,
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
			local module = loadModule(GAME .. "/shared/src/server/HubServer.luau", {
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
			module.start({ deployBoards = {}, trader = {}, shop = {}, stash = {} })
			return {
				call = handlers.BaseAction,
				interval = intervals.BaseAction,
				messages = messages,
				flags = flags,
				saves = function()
					return saves
				end,
				states = function()
					return states
				end,
			}
		end

		local function profile(): any
			local p = Stash.defaultProfile(Config)
			p.stash = { gold_watch = 2, carnival_token = 3, scrap_metal = 5 }
			local free = Stash.newGear(p, "crowbar", 1, 1, Config)
			table.insert(p.gear, free)
			local bound = Stash.newGear(p, "crowbar", 1, 2, Config)
			bound.bound = true
			table.insert(p.gear, bound)
			return p, free, bound
		end

		test("OT-178 salvage: more than you own fails, the yield is added and the item removed in one save", function()
			local p = profile()
			local h = hub(p)
			eq(h.interval, 0.2, "rate limited like Sell")
			local before = table.clone(p.stash)
			h.call({}, { action = "salvage", id = "gold_watch", count = 3 })
			eq(h.messages[#h.messages], "You do not have that many.", "three of two")
			eq(p.stash.gold_watch, 2, "nothing removed")
			eq(p.stash.precious_metal, nil, "nothing added")
			eq(h.saves(), 0, "no save for a refusal")
			h.call({}, { action = "salvage", id = "gold_watch", count = 2 })
			eq(p.stash.gold_watch, nil, "both watches gone")
			local gives = Salvage.yield("gold_watch")
			for component, n in gives do
				eq(p.stash[component], (before[component] or 0) + 2 * n, component .. " added twice over")
			end
			eq(h.saves(), 1, "exactly one save")
			check(string.find(h.messages[#h.messages], "Salvaged into", 1, true) ~= nil, "a receipt")
			check(h.states() >= 2, "the panel gets the new stash")
			-- pairs break down in pairs
			h.call({}, { action = "salvage", id = "carnival_token", count = 1 })
			eq(p.stash.carnival_token, 3, "one token cannot be salvaged alone")
			h.call({}, { action = "salvage", id = "carnival_token", count = 2 })
			eq(p.stash.carnival_token, 1, "two tokens break down together")
			eq(h.saves(), 2, "one more save")
			-- components cannot be salvaged; unknown ids neither
			h.call({}, { action = "salvage", id = "scrap_metal", count = 1 })
			eq(h.messages[#h.messages], "That cannot be salvaged.", "a component")
			h.call({}, { action = "salvage", id = "no_such_item", count = 1 })
			eq(h.messages[#h.messages], "That cannot be salvaged.", "an unknown id")
			eq(h.saves(), 2, "no save for either")
			eq(#h.flags, 0, "well-formed requests are not flagged")
		end)

		test("OT-178 salvage: a bound item cannot be salvaged; an unbound instance is consumed", function()
			local p, free, bound = profile()
			local h = hub(p)
			h.call({}, { action = "salvage", id = bound.uid })
			eq(h.messages[#h.messages], "Bound to you.", "bound gear refused")
			check(Stash.findGear(p.gear, bound.uid) ~= nil, "the bound crowbar is still there")
			-- by catalog id only unbound copies count: one free crowbar, so two fail
			h.call({}, { action = "salvage", id = "crowbar", count = 2 })
			eq(h.messages[#h.messages], "You do not have that many.", "the bound copy is not counted")
			eq(#p.gear, 2, "nothing consumed")
			local scrap = p.stash.scrap_metal
			h.call({}, { action = "salvage", id = free.uid })
			eq(Stash.findGear(p.gear, free.uid), nil, "the instance is consumed")
			check(Stash.findGear(p.gear, bound.uid) ~= nil, "the bound one stays")
			eq(p.stash.scrap_metal, scrap + Salvage.yield("crowbar").scrap_metal, "its fixed yield, no affix bonus")
			eq(h.saves(), 1, "one save")
			-- faction-exclusive and crafted things are refused by the same rule
			check(not Salvage.canSalvage({ id = "crowbar", crafted = true }), "crafted")
			h.call({}, { action = "salvage", id = "g_zzzz9" })
			eq(h.messages[#h.messages], "You do not have that.", "an unowned uid is a message")
			eq(h.saves(), 1, "and not a change")
		end)

		test("OT-178 hostile BaseAction calls are flagged and change nothing", function()
			local p = profile()
			local h = hub(p)
			local stash = table.clone(p.stash)
			h.call({}, { action = "build", id = "gold_watch", count = 1 })
			h.call({}, { action = "salvage", id = "gold_watch", count = 1 }, "extra")
			h.call({}, "gold_watch", 1)
			h.call({}, { action = "salvage", id = "g_BAD!" })
			h.call({}, setmetatable({ action = "salvage", id = "gold_watch" }, {}))
			eq(#h.flags, 5, "each counted as bad_args")
			eq(h.flags[1], "bad_args:BaseAction", "against BaseAction")
			for id, n in stash do
				eq(p.stash[id], n, id .. " unchanged")
			end
			eq(h.saves(), 0, "no save")
		end)

		test("OT-178 salvage panel: rows, the yield shown before confirming, counts and docking", function()
			local env = table.clone(buildEnv)
			local SafeArea = loadModule(SHARED .. "SafeArea.luau")
			local mods: { [string]: any } = {
				Controls = loadModule(SHARED .. "Controls.luau"),
				SafeArea = SafeArea,
				UiTheme = loadModule(SHARED .. "UiTheme.luau"),
			}
			env.game = {
				GetService = function()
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
			}
			env.require = function(name: string): any
				return mods[name] or error("unexpected require " .. tostring(name))
			end
			local Panel = loadModule(GAME .. "/shared/src/client/SalvagePanel.luau", env)
			local state = {
				stash = { gold_watch = 3, carnival_token = 1, wisp_glass = 4, scrap_metal = 9, crowbar = 2 },
				gear = {
					{ id = "crowbar", uid = "g_a1", bound = false },
					{ id = "crowbar", uid = "g_a2", bound = true },
				},
			}
			local rows = Panel.rows(state, Salvage, ItemDb)
			local byId: { [string]: any } = {}
			for _, r in rows do
				byId[r.id] = r
			end
			check(byId.gold_watch ~= nil and byId.gold_watch.have == 3, "plain stash items")
			eq(byId.scrap_metal, nil, "components are not listed")
			eq(byId.carnival_token, nil, "one token is fewer than it breaks down in")
			eq(byId.wisp_glass and byId.wisp_glass.per, 2, "pairs")
			eq(byId.crowbar and byId.crowbar.have, 1, "only the unbound crowbar")
			for i = 2, #rows do
				check(rows[i - 1].name <= rows[i].name, "sorted by name")
			end
			-- the yield text is exactly what the server adds
			local text = Panel.yieldText(byId.gold_watch.gives, 2, ItemDb)
			for component, n in Salvage.yield("gold_watch") do
				check(string.find(text, `{2 * n} {ItemDb.get(component).name}`, 1, true) ~= nil, component)
			end
			-- counts: whole multiples of `per`, within what you have
			eq(Panel.clampCount(byId.wisp_glass, 3), 2, "rounded down to a pair")
			eq(Panel.clampCount(byId.wisp_glass, 9), 4, "at most what you have")
			eq(Panel.clampCount(byId.wisp_glass, 0), 2, "at least one pair")
			local req = Panel.request(byId.gold_watch, 5)
			eq(req.action, "salvage", "one BaseAction")
			eq(req.count, 3, "clamped")
			check(RemoteArgs.baseAction(req, CAP) ~= nil, "the request passes the server's check")
			eq(#Panel.rows(nil, Salvage, ItemDb), 0, "no state yet")
			-- docks inside the TV-safe area, phone and TV
			for _, c in { { 844, 390, 1, 0, false }, { 1920, 1080, 1.5, 0.05, true } } do
				local w, h, scale, margin = c[1], c[2], c[3], c[4]
				local r = Panel.rect(w, h, scale, margin, c[5])
				local safe = SafeArea.area(w, h, margin)
				check(r.x >= safe.x - 0.5 and r.y >= safe.y - 0.5, `{w}x{h}: inside the top left`)
				check(r.x + r.w <= safe.x + safe.w + 0.5 and r.y + r.h <= safe.y + safe.h + 0.5, `{w}x{h}: inside`)
			end
		end)

		test("OT-178 wiring: the bench, the prompt, the panel hook and the budget", function()
			local benchSrc = fs.readFile(GAME .. "/places/hub/src/server/HubSalvageBench.luau")
			check(string.find(benchSrc, "parts = 20, lights = 0", 1, true) ~= nil, "budget: 20 parts, 0 lights")
			for _, banned in { "PointLight", "SpotLight", "SurfaceLight", "Enum.Material.Neon", "rbxassetid" } do
				check(string.find(benchSrc, banned, 1, true) == nil, "the bench uses no " .. banned)
			end
			check(
				string.find(benchSrc, 'Remotes.fire("OpenPanel", player, "salvage")', 1, true) ~= nil,
				"opens the panel"
			)
			check(string.find(benchSrc, "Enum.KeyCode.ButtonX", 1, true) ~= nil, "X on a controller")
			check(string.find(benchSrc, "AntiCheat.cooldown(", 1, true) ~= nil, "prompt cooldown")
			local world = fs.readFile(GAME .. "/places/hub/src/server/HubWorld.luau")
			check(string.find(world, '"HubSalvageBench"', 1, true) ~= nil, "HubWorld builds the bench")
			local hud = fs.readFile(GAME .. "/shared/src/client/HubHud.luau")
			check(
				string.find(hud, "SalvagePanel).mount(gui, panel, closePanel)", 1, true) ~= nil,
				"the hub mounts the panel"
			)
			local panel = fs.readFile(GAME .. "/shared/src/client/SalvagePanel.luau")
			check(string.find(panel, "trap = true", 1, true) ~= nil, "focus trapped")
			check(string.find(panel, "SafeArea.dockRight(", 1, true) ~= nil, "docked in the safe area")
			check(string.find(panel, 'Net.get("BaseAction"):FireServer(', 1, true) ~= nil, "confirm sends BaseAction")
			local budget = fs.readFile(GAME .. "/tools/hub_budget.luau")
			check(string.find(budget, "Salvage bench exceeds 20 parts", 1, true) ~= nil, "hub_budget caps it")
		end)
	end
	ot178Tests()
end
