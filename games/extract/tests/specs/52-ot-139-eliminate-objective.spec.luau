-- Tests: OT-139 eliminate objective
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
	local killerIds = _ExtractTestCtx.killerIds
	local loadModule = _ExtractTestCtx.loadModule
	local ot137Deps = _ExtractTestCtx.ot137Deps
	local ot137Rules = _ExtractTestCtx.ot137Rules
	local test = _ExtractTestCtx.test

	-- OT-139: the eliminate objective and the first horror and western contracts -----------------
	local function ot139Rules(): any
		return loadModule(SHARED .. "Quests/objectives/eliminate.luau")
	end

	local function ot139Pools(): { any }
		return {
			loadModule(SHARED .. "Quests/contracts/horror.luau"),
			loadModule(SHARED .. "Quests/contracts/western.luau"),
		}
	end

	local function ot139MobIds(): { string }
		local ids = {}
		for _, file in fs.readDir(SHARED .. "Mobs") do
			if string.sub(file, -5) == ".luau" then
				table.insert(ids, (string.gsub(file, "%.luau$", "")))
			end
		end
		return ids
	end

	-- The contract prices `lune run games/extract/tools/economy_sim.luau` printed for OT-137
	-- (300 players per archetype): no contract may pay more than its faction's slot.
	local OT139_PRICES = {
		horror = { daily = { coins = 56, cp = 23 }, weekly = { coins = 285, cp = 0 } },
		western = { daily = { coins = 82, cp = 42 }, weekly = { coins = 495, cp = 0 } },
	}

	test(
		"OT-139 contracts: horror and western pools validate, name real mobs and killers, and pay at most the swap",
		function()
			local Q = ot137Rules()
			local E = ot139Rules()
			local pools = ot139Pools()
			local list, errs = Q.loadPools(pools, ot137Deps(), false)
			eq(#errs, 0, "no pool errors: " .. table.concat(errs, "; "))
			-- OT-140 and later objectives add other kinds to the same pools; only eliminate is checked here
			local eliminate = {}
			for _, c in list do
				if c.kind == "eliminate" then
					table.insert(eliminate, c)
				end
			end
			eq(#eliminate, 10, "five eliminate contracts in each pool, all offerable")
			local mobIds = ot139MobIds()
			local counts = { horror = { daily = 0, weekly = 0 }, western = { daily = 0, weekly = 0 } }
			for _, c in eliminate do
				local ok, problems = E.validTarget(c, mobIds, killerIds)
				check(ok, c.id .. ": " .. table.concat(problems, "; "))
				eq(c.kind, "eliminate", c.id .. ": eliminate")
				local price = OT139_PRICES[c.faction][c.tier]
				check((c.reward.coins or 0) <= price.coins, `{c.id}: coins {c.reward.coins} <= {price.coins}`)
				check((c.reward.cp or 0) <= price.cp, `{c.id}: CP {c.reward.cp or 0} <= {price.cp}`)
				eq(c.reward.items, nil, c.id .. ": no item rewards in phase 1 (gear stays within WeekGear later)")
				counts[c.faction][c.tier] += 1
				-- every target can be met on a map in scope
				for _, m in MapList do
					if Q.mapCounts(c, m.id, MapList) then
						local manifest = loadModule(GAME .. "/places/maps/" .. m.id .. "/src/map/Manifest.luau")
						local found = false
						if c.variant == "killer_knockout" then
							for _, k in manifest.killers do
								found = found or k.archetype == c.target.killer
							end
						elseif c.variant == "mob_family" then
							for _, sp in (manifest.mobs and manifest.mobs.spawns or {}) :: { any } do
								found = found or sp.mob == c.target.family
							end
						else
							found = manifest.mobs ~= nil
						end
						check(found, `{c.id}: its target exists on {m.id}`)
					end
				end
			end
			for faction, byTier in counts do
				check(byTier.daily >= 2 and byTier.weekly >= 1, faction .. ": daily and weekly contracts")
			end
			-- broken targets are named
			local family = eliminate[1]
			for _, c in eliminate do
				if c.variant == "mob_family" then
					family = c
					break
				end
			end
			local function broken(edit: (any) -> ()): boolean
				local c = table.clone(family)
				c.target = table.clone(c.target)
				edit(c)
				return not (E.validTarget(c, mobIds, killerIds))
			end
			check(
				broken(function(c)
					c.target.family = "unicorn"
				end),
				"unknown family"
			)
			check(
				broken(function(c)
					c.target.count = 30
				end),
				"too many kills for a daily"
			)
			check(
				broken(function(c)
					c.target.count = 2
				end),
				"too few kills"
			)
			check(
				broken(function(c)
					c.variant = "killer_knockout"
				end),
				"a knockout needs a real killer"
			)
			check(
				broken(function(c)
					c.variant = "stomp"
				end),
				"unknown variant"
			)
		end
	)

	test("OT-139 eliminate: progress rules, and a kill or knockout counts once", function()
		local E = ot139Rules()
		local gremlins = { kind = "eliminate", variant = "mob_family", target = { family = "gremlin", count = 6 } }
		local anyMob = { kind = "eliminate", variant = "mob_any", target = { count = 8 } }
		local clown =
			{ kind = "eliminate", variant = "killer_knockout", target = { killer = "carnival_clown", count = 1 } }
		local kill = { kind = "mob_kill", family = "gremlin", uid = 1 }
		eq(E.progress(gremlins, kill), 1, "a gremlin kill")
		eq(E.progress(gremlins, { kind = "mob_kill", family = "hollowed", uid = 2 }), 0, "another family")
		eq(E.progress(anyMob, { kind = "mob_kill", family = "hollowed", uid = 2 }), 1, "any mob")
		eq(E.progress(anyMob, { kind = "killer_knockout", killer = "carnival_clown" }), 0, "a knockout is not a mob")
		eq(E.progress(clown, { kind = "killer_knockout", killer = "carnival_clown" }), 1, "the named killer")
		eq(E.progress(clown, { kind = "killer_knockout", killer = "killer_doll" }), 0, "another killer")
		eq(E.progress({ kind = "capture", variant = "mob_any" }, kill), 0, "not an eliminate contract")
		-- credit: the top damage dealer still in the raid; nobody present means no event
		local present = { [10] = true, [11] = true }
		local mob = { uid = 7, data = { id = "gremlin" }, damageByUserId = { [10] = 20, [11] = 35, [99] = 500 } }
		local event, key, who = E.mobKill(mob, present)
		eq(who, 11, "the top damager present (a player who left does not count)")
		eq(event.family, "gremlin", "the family is the mob id")
		eq(key, "mob:7", "keyed by the mob's uid")
		eq(
			(E.mobKill({ uid = 8, data = { id = "gremlin" }, damageByUserId = { [99] = 5 } }, present)),
			nil,
			"no damager present"
		)
		eq((E.mobKill({ uid = 8, data = { id = "gremlin" }, damageByUserId = {} }, present)), nil, "nobody hit it")
		-- the ledger: a second report of the same mob is dropped; its respawn is a new mob
		local ledger = E.newLedger()
		check(E.firstTime(ledger, key), "first kill counts")
		check(not E.firstTime(ledger, key), "the same mob again does not")
		local _, respawnKey = E.mobKill({ uid = 9, data = { id = "gremlin" }, damageByUserId = { [10] = 1 } }, present)
		check(
			respawnKey ~= key and E.firstTime(ledger, respawnKey :: string),
			"a respawned mob counts once it is killed"
		)
		-- knockouts: knockout and finished bars count, camped, revived and respawned do not
		local life = {
			kind = "knockout",
			killerUid = 3,
			killerId = "carnival_clown",
			barIndex = 1,
			camped = false,
			damageByUserId = { [10] = 40 },
		}
		local ko, koKey, koWho = E.knockout(life, present)
		eq(ko.killer, "carnival_clown", "a knockout event")
		eq(koWho, 10, "credited")
		check(E.firstTime(ledger, koKey :: string), "the knockout counts")
		check(not E.firstTime(ledger, koKey :: string), "the same knockout fired twice counts once")
		local nextBar = table.clone(life)
		nextBar.barIndex = 2
		local _, key2 = E.knockout(nextBar, present)
		check(key2 ~= koKey, "the next bar is a new knockout")
		for _, kind in { "revived", "respawned" } do
			local other = table.clone(life)
			other.kind = kind
			eq((E.knockout(other, present)), nil, kind .. " is not a knockout")
		end
		local camped = table.clone(life)
		camped.camped = true
		eq((E.knockout(camped, present)), nil, "a spawn-camped knockout earns nothing")
	end)

	test("OT-139 squad: a squad mate's kill credits the holder, only on the named map, and each mob once", function()
		local Q = ot137Rules()
		local E = ot139Rules()
		local list = Q.loadPools(ot139Pools(), ot137Deps(), false)
		local profiles: { [any]: any } = {}
		local players = {}
		local function player(name: string, userId: number): any
			local attrs = {}
			local p = {
				Name = name,
				UserId = userId,
				SetAttribute = function(_, k, v)
					attrs[k] = v
				end,
				GetAttribute = function(_, k)
					return attrs[k]
				end,
			}
			table.insert(players, p)
			profiles[p] = Stash.defaultProfile(Config)
			return p
		end
		local factionList, factionById = {}, {}
		for _, file in fs.readDir(SHARED .. "Factions") do
			local f = loadModule(SHARED .. "Factions/" .. file)
			table.insert(factionList, f)
			factionById[f.id] = f
		end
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
			Remotes = { on = function() end, fire = function() end },
		}
		local playersService = {
			GetPlayers = function()
				return table.clone(players)
			end,
			PlayerRemoving = { Connect = function() end },
		}
		local function chain(): any
			local node = {}
			function node.WaitForChild(_, key)
				return key
			end
			return node
		end
		local env = table.clone(buildEnv)
		env.game = {
			GetService = function(_, name)
				if name == "Players" then
					return playersService
				end
				return {
					WaitForChild = function()
						return chain()
					end,
				}
			end,
		}
		env.script = { Parent = { AntiCheat = "AntiCheat", ProfileStore = "ProfileStore", Remotes = "Remotes" } }
		env.require = function(key: any): any
			return assert(deps[key], "unexpected require " .. tostring(key))
		end
		local Service = loadModule(GAME .. "/shared/src/server/QuestService.luau", env)
		Service.setContracts(list)
		-- the server objective module, wired to this service and to stand-in director and killer tables
		local director, killers = {}, {}
		local objectiveDeps: { [string]: any } = {
			eliminate = E,
			KillerAI = killers,
			MobDirector = director,
			QuestService = Service,
		}
		local objEnv = table.clone(buildEnv)
		local quests = {
			WaitForChild = function(_, key)
				eq(key, "objectives", "Shared/Quests/objectives")
				return {
					WaitForChild = function(_, name)
						return name
					end,
				}
			end,
		}
		objEnv.game = {
			GetService = function(_, name)
				if name == "Players" then
					return playersService
				end
				return {
					WaitForChild = function()
						return {
							WaitForChild = function()
								return quests
							end,
						}
					end,
				}
			end,
		}
		objEnv.script = { Parent = { Parent = {
			WaitForChild = function(_, name)
				return name
			end,
		} } }
		objEnv.require = function(key: any): any
			return assert(objectiveDeps[key], "unexpected require " .. tostring(key))
		end
		local Objective = loadModule(GAME .. "/shared/src/server/QuestObjectives/Eliminate.luau", objEnv)
		Objective.start()
		check(type(director.onMobKilled) == "function", "MobDirector hook set")
		check(type(killers.onQuestEvent) == "function", "KillerAI hook set")
		-- the holder accepts a western daily eliminate contract; the squad mate holds nothing. The
		-- daily rotates (and since OT-140 can be a hold contract), so take the first day from
		-- today whose western daily is an eliminate contract, and use that day's time throughout.
		local holder, mate = player("holder", 101), player("mate", 102)
		local now = os.time()
		local key, contract
		for day = 0, 30 do
			local t = os.time() + day * 86400
			for _, o in Service.offersFor(profiles[holder], t) do
				if
					o.current
					and o.contract.faction == "western"
					and o.contract.tier == "daily"
					and o.contract.kind == "eliminate"
				then
					key, contract, now = o.key, o.contract, t
				end
			end
			if key then
				break
			end
		end
		check(key ~= nil, "a western daily eliminate contract is offered within a month")
		local ok, _, changed = Service.act(profiles[holder], { action = "accept", id = key }, now)
		check(ok and changed, "accepted")
		Service.setSquadProvider(function()
			return { holder, mate }
		end)
		local family = contract.target.family or "dust_coyote"
		-- the mate lands every kill: each credits the holder; the same mob twice counts once
		for uid = 1, contract.target.count do
			director.onMobKilled({ uid = uid, data = { id = family }, damageByUserId = { [102] = 30 } })
			director.onMobKilled({ uid = uid, data = { id = family }, damageByUserId = { [102] = 30 } })
		end
		check(
			string.find(
				holder:GetAttribute("ex_quest") or "",
				`={contract.target.count}/{contract.target.count}`,
				1,
				true
			) ~= nil,
			"the holder's tracker is full from the mate's kills: " .. tostring(holder:GetAttribute("ex_quest"))
		)
		-- extracting from a map outside the scope commits nothing
		eq(#Service.onExtract(holder, profiles[holder], "slasher_town"), 0, "not counted off the named map")
		-- the same kills on Dust Creek count
		for uid = 1, contract.target.count do
			director.onMobKilled({ uid = 100 + uid, data = { id = family }, damageByUserId = { [102] = 30 } })
		end
		eq(#Service.onExtract(holder, profiles[holder], "dust_creek"), 1, "ready at extraction on Dust Creek")
		eq(profiles[holder].quests.active[key].state, "ready", "ready to claim")
		-- knockouts: the weekly Trapper contract counts one knockout once
		local tkey
		for _, o in Service.offersFor(profiles[mate], now) do
			if o.contract.id == "western_trapper_knockout" and o.current then
				tkey = o.key
			end
		end
		if tkey then
			profiles[mate].factions.western = { cp = 0, cpTotal = 1e6, quests = {} }
			check((Service.act(profiles[mate], { action = "accept", id = tkey }, now)), "rank 2 accepts the Trapper")
			local life = {
				kind = "knockout",
				killerUid = 5,
				killerId = "trapper",
				barIndex = 1,
				camped = false,
				damageByUserId = { [101] = 50 },
			}
			killers.onQuestEvent(life)
			killers.onQuestEvent(life)
			eq(#Service.onExtract(mate, profiles[mate], "dust_creek"), 1, "the holder's knockout counts once")
		end
		-- the call sites: one hook each, guarded, with no behaviour of their own
		local directorSrc = fs.readFile(GAME .. "/shared/src/server/MobDirector.luau")
		local _, mobSites = string.gsub(directorSrc, "MobDirector%.onMobKilled", "")
		eq(mobSites, 2, "MobDirector declares and calls one hook")
		local killerSrc = fs.readFile(GAME .. "/shared/src/server/KillerAI.luau")
		local _, koSites = string.gsub(killerSrc, "KillerAI%.onQuestEvent", "")
		eq(koSites, 2, "KillerAI declares and calls one hook")
	end)
end
