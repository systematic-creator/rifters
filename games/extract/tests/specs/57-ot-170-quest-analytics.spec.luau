-- Tests: OT-170 quest analytics
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local Faction = _ExtractTestCtx.Faction
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local MapList = _ExtractTestCtx.MapList
	local RemoteArgs = _ExtractTestCtx.RemoteArgs
	local SHARED = _ExtractTestCtx.SHARED
	local Stash = _ExtractTestCtx.Stash
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local ot137Deps = _ExtractTestCtx.ot137Deps
	local ot137Rules = _ExtractTestCtx.ot137Rules
	local test = _ExtractTestCtx.test

	-- OT-170: quest analytics events (docs/analytics.md) -----------------------------------------
	local function ot170Tests()
		local QUEST_EVENTS = { "quest_accept", "quest_abandon", "quest_claim", "quest_complete", "quest_fail" }

		test("OT-170 quest analytics: each event validates, extra fields and quest ids are rejected", function()
			local Events = loadModule(SHARED .. "AnalyticsEvents.luau")
			local Q = loadModule(SHARED .. "Quests/init.luau")
			for _, name in QUEST_EVENTS do
				local event = Events.catalogue[name]
				check(event ~= nil and event.kind == "custom", name .. " is a custom event")
				check(Events.validate(name, table.clone(event.sample)) ~= nil, name .. " sample validates")
				for _, extra in { "id", "key", "coins", "userId", "map" } do
					local payload = table.clone(event.sample)
					payload[extra] = "example_daily@d20000"
					eq(Events.validate(name, payload), nil, name .. " rejects the extra field " .. extra)
				end
				if event.fields.kind then
					local payload = table.clone(event.sample)
					payload.kind = "example_daily"
					eq(Events.validate(name, payload), nil, name .. " rejects a contract id as the kind")
					-- every objective kind and "other" are known values
					for _, k in Q.Kinds do
						check(event.fields.kind.values[k] == true, `{name} knows the kind {k}`)
					end
					check(event.fields.kind.values.other == true, name .. " has an other bucket")
				end
			end
			-- the faction-rotation claim (HubServer) still validates; contracts add freelance and line
			check(Events.validate("quest_claim", { faction = "western", rotation = "weekly" }) ~= nil, "faction claim")
			check(Events.validate("quest_claim", { faction = "freelance", rotation = "line" }) ~= nil, "contract claim")
			eq(Events.validate("quest_claim", { faction = "western", rotation = "w20000" }), nil, "no period tags")
		end)

		test("OT-170 QuestService: accept, abandon, claim, complete and fail each log one coarse event", function()
			local Events = loadModule(SHARED .. "AnalyticsEvents.luau")
			local Q, pool = ot137Rules()
			local list = Q.loadPools({ pool }, ot137Deps(), true)
			local factionList, factionById = {}, {}
			for _, file in fs.readDir(SHARED .. "Factions") do
				local f = loadModule(SHARED .. "Factions/" .. file)
				table.insert(factionList, f)
				factionById[f.id] = f
			end
			local profiles: { [any]: any } = {}
			local logged: { any } = {}
			local function player(name: string): any
				local attrs = {}
				local p = {
					Name = name,
					Parent = true,
					SetAttribute = function(_, k, v)
						attrs[k] = v
					end,
					GetAttribute = function(_, k)
						return attrs[k]
					end,
				}
				profiles[p] = Stash.defaultProfile(Config)
				return p
			end
			local handler
			local deps: { [string]: any } = {
				Config = Config,
				Faction = Faction,
				FactionRegistry = {
					all = function()
						return factionList
					end,
					get = function(id: string)
						return factionById[id]
					end,
				},
				ItemDb = ItemDb,
				MapList = MapList,
				Quests = Q,
				RemoteArgs = RemoteArgs,
				Stash = Stash,
				AntiCheat = { flag = function() end },
				ProfileStore = {
					get = function(p)
						return profiles[p]
					end,
					save = function()
						return true
					end,
				},
				Remotes = {
					on = function(_, _, fn)
						handler = fn
					end,
					fire = function() end,
				},
				Analytics = {
					log = function(p, name, fields)
						table.insert(logged, { player = p, name = name, fields = fields })
					end,
				},
			}
			local env = table.clone(buildEnv)
			env.game = {
				GetService = function(_, name)
					if name == "Players" then
						return {
							GetPlayers = function()
								return {}
							end,
							PlayerRemoving = { Connect = function() end },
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
			}
			env.script = {
				Parent = {
					AntiCheat = "AntiCheat",
					ProfileStore = "ProfileStore",
					Remotes = "Remotes",
					Analytics = "Analytics",
				},
			}
			env.require = function(key: any): any
				return assert(deps[key], "unexpected require " .. tostring(key))
			end
			local Service = loadModule(GAME .. "/shared/src/server/QuestService.luau", env)
			Service.setContracts(list)
			Service.registerObjective("test", function(_c: any, event: any): number
				return if event.kind == "test" then 1 else 0
			end)
			Service.start()
			local lead = player("lead")
			local now = os.time()
			local daily, odd
			for _, o in Service.offersFor(profiles[lead], now) do
				if o.current and o.contract.id == "example_daily" then
					daily = o.key
				elseif o.current and o.contract.id == "example_line_1" then
					odd = o.key
				end
			end
			check(daily ~= nil and odd ~= nil, "the example daily and line step are offered")
			local function only(name: string, why: string, who: any?): any
				eq(#logged, 1, why .. ": exactly one event")
				local e = logged[1] or {}
				eq(e.name, name, why)
				eq(e.player, who or lead, why .. ": for the acting player")
				check(Events.validate(e.name, e.fields) ~= nil, why .. ": the payload validates")
				for _, v in e.fields or {} do
					check(not string.find(tostring(v), "example", 1, true), why .. ": no contract id in the payload")
					check(not string.find(tostring(v), "@", 1, true), why .. ": no offer key in the payload")
				end
				table.clear(logged)
				return e.fields
			end
			-- accept
			handler(lead, { action = "accept", id = daily })
			local f = only("quest_accept", "accept")
			eq(f.faction, "western", "the contract's faction")
			eq(f.rotation, "daily", "its tier")
			eq(f.kind, "other", "a test kind is bucketed as other")
			-- a refused request logs nothing
			handler(lead, { action = "accept", id = daily })
			eq(#logged, 0, "a refused accept logs nothing")
			-- a raid: progress lost on death is one fail per contract with progress
			Service.setSquadProvider(function()
				return { lead }
			end)
			Service.report(lead, { kind = "test" })
			Service.clearRaid(lead)
			eq(only("quest_fail", "raid lost").reason, "raid_lost", "the fail reason")
			Service.clearRaid(lead)
			eq(#logged, 0, "nothing to lose, nothing logged")
			-- complete at extraction
			for _ = 1, 3 do
				Service.report(lead, { kind = "test" })
			end
			eq(#Service.onExtract(lead, profiles[lead], "dust_creek"), 1, "ready at extraction")
			only("quest_complete", "complete")
			-- claim
			handler(lead, { action = "claim", id = daily })
			eq(only("quest_claim", "claim").rotation, "daily", "claim carries the tier")
			handler(lead, { action = "claim", id = daily })
			eq(#logged, 0, "a repeated claim logs nothing")
			-- abandon
			handler(lead, { action = "accept", id = odd })
			eq(only("quest_accept", "accept line").rotation, "line", "a questline step")
			handler(lead, { action = "abandon", id = odd })
			eq(only("quest_abandon", "abandon").rotation, "line", "abandon carries the tier")
			-- an active contract whose period ended expires on the next request: one fail
			local mate = player("mate")
			handler(mate, { action = "accept", id = daily })
			handler(mate, { action = "accept", id = odd })
			table.clear(logged)
			Service.act(profiles[mate], { action = "share", id = "nothing@d1" }, now + 15 * 86400, mate)
			eq(only("quest_fail", "expired", mate).reason, "expired", "an expired daily fails once; a line step stays")
			-- without a player (tools and tests), act logs nothing
			Service.act(profiles[lead], { action = "abandon", id = daily }, now)
			eq(#logged, 0, "no player, no analytics")
			-- every log call is a literal one-line call (the catalogue test reads QuestService)
			local src = fs.readFile(GAME .. "/shared/src/server/QuestService.luau")
			for _, name in QUEST_EVENTS do
				check(string.find(src, `Analytics.log(player, "{name}"`, 1, true) ~= nil, name .. " is wired")
			end
		end)
	end
	ot170Tests()
end
