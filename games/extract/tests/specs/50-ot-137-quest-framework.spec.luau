-- Tests: OT-137 quest framework
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local ECON_PLAYERS = _ExtractTestCtx.ECON_PLAYERS
	local EconomySim = _ExtractTestCtx.EconomySim
	local Faction = _ExtractTestCtx.Faction
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local MapList = _ExtractTestCtx.MapList
	local RemoteArgs = _ExtractTestCtx.RemoteArgs
	local SHARED = _ExtractTestCtx.SHARED
	local Stash = _ExtractTestCtx.Stash
	local Weapons = _ExtractTestCtx.Weapons
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local econData = _ExtractTestCtx.econData
	local econReport = _ExtractTestCtx.econReport
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	-- OT-137: the quest framework (pure rules, profile v7, QuestAction, QuestService) -----------
	local function ot137Rules(): (any, any)
		local Q = loadModule(SHARED .. "Quests/init.luau")
		local pool = loadModule(SHARED .. "Quests/contracts/example.luau")
		return Q, pool
	end

	local function ot137Deps(): any
		local known = {}
		for _, file in fs.readDir(SHARED .. "Factions") do
			if string.sub(file, -5) == ".luau" then
				local f = loadModule(SHARED .. "Factions/" .. file)
				known[f.id] = true
			end
		end
		return { itemDb = ItemDb, mapList = MapList, config = Config, factions = known }
	end

	test("OT-137 quests: pools validate, offers rotate like faction quests, test pools stay out of the game", function()
		local Q, pool = ot137Rules()
		local deps = ot137Deps()
		local live, liveErrs = Q.loadPools({ pool }, deps)
		eq(#live, 0, "a testOnly pool is never offered in the game")
		eq(#liveErrs, 0, "no errors for a skipped pool")
		local list, errs = Q.loadPools({ pool }, deps, true)
		eq(#errs, 0, "the example pool is valid: " .. table.concat(errs, "; "))
		eq(#list, 5, "five example contracts")
		-- every real pool in the folder validates (OT-139 and OT-140 add theirs here)
		for _, file in fs.readDir(SHARED .. "Quests/contracts") do
			local p = loadModule(SHARED .. "Quests/contracts/" .. file)
			local _, e = Q.loadPools({ p }, deps, true)
			eq(#e, 0, file .. " validates: " .. table.concat(e, "; "))
			check(
				string.sub(fs.readFile(SHARED .. "Quests/contracts/" .. file), 1, 12) == "--!nonstrict",
				file .. " is data"
			)
		end
		-- hostile or broken contracts are rejected with a reason
		local base = table.clone(pool.contracts[1])
		local function rejects(field: string, value: any, why: string)
			local c = table.clone(base)
			c[field] = value
			local ok, problems = Q.validate(c, deps, true)
			check(not ok and #problems > 0, why)
		end
		rejects("id", "Bad Id", "id pattern")
		rejects("kind", "pvp", "unknown kind")
		rejects("tier", "hourly", "unknown tier")
		rejects("target", { count = 0 }, "count at least 1")
		rejects("target", { count = Config.Quests.MaxTargetCount + 1 }, "count capped")
		rejects("scope", {}, "scope names maps or a genre")
		rejects("rank", 0, "faction contracts need a rank")
		rejects("reward", { coins = Config.Quests.MaxRewardCoins + 1 }, "reward coins capped")
		rejects("reward", { cp = Config.Quests.MaxRewardCp + 1 }, "reward CP capped")
		rejects("story", string.rep("x", Q.MaxStory + 1), "story length")
		rejects("warn", "gore", "unknown warning")
		rejects("faction", "nobody", "unknown faction")
		local freelance = table.clone(pool.contracts[3])
		freelance.reward = { coins = 10, cp = 5 }
		check(not Q.validate(freelance, deps, true), "freelance jobs pay no CP")
		local real = table.clone(base)
		check(not Q.validate(real, deps, false), "the fake test kind only in testOnly pools")
		-- availability: an unknown reward item or a map that does not exist is not offered
		local gone = table.clone(base)
		gone.reward = { coins = 10, items = { { id = "no_such_item", count = 1 } } }
		check(not Q.available(gone, deps), "unknown reward item")
		local nowhere = table.clone(base)
		nowhere.scope = { maps = { "atlantis" } }
		check(not Q.available(nowhere, deps), "no map counts")
		check(Q.mapCounts(list[2], "dust_creek", MapList) or Q.mapCounts(list[1], "dust_creek", MapList), "map scope")
		-- offers: deterministic, the same for everyone, current plus the previous period
		local t0 = 20000 * 86400 + 3600
		local a = Q.offers(list, "western", t0, Config.Quests.Offers)
		local b = Q.offers(list, "western", t0, Config.Quests.Offers)
		eq(#a, #b, "same offer count")
		for i, o in a do
			eq(o.key, b[i].key, "deterministic offer " .. i)
			check(string.match(o.key, Q.KeyPattern) ~= nil, "offer key " .. o.key)
		end
		local current = 0
		for _, o in a do
			current += if o.current then 1 else 0
			eq(o.contract.faction, "western", "only the group's contracts")
		end
		eq(current, 1, "one current western daily (the example pool has no western weekly)")
		eq(#Q.offers(list, "freelance", t0, { daily = 1, weekly = 0 }), 2, "freelance today and yesterday")
		eq(#Q.offers(list, "freelance", t0, { daily = 0, weekly = 0 }), 0, "no freelance jobs yet (phase 2)")
		eq(Config.Quests.FreelanceOffers, 0, "freelance stays off in phase 1")
		local id, tag, n = Q.parseKey("example_daily@d20000")
		check(id == "example_daily" and tag == "d" and n == 20000, "parseKey")
		eq(Q.parseKey("bad key"), nil, "malformed key")
		-- the swap: each open faction gives one daily and one weekly slot to contracts
		for _, file in fs.readDir(SHARED .. "Factions") do
			local f = loadModule(SHARED .. "Factions/" .. file)
			if f.status == "open" then
				local swapped = Q.swappedRotation(f, Config)
				eq(swapped.daily, math.max(0, f.rotation.daily - 1), f.id .. " daily slots after the swap")
				eq(swapped.weekly, math.max(0, f.rotation.weekly - 1), f.id .. " weekly slots after the swap")
			end
		end
	end)

	test("OT-137 quests: accept, extraction commit, a claim pays exactly once and the caps hold", function()
		local Q, pool = ot137Rules()
		local list = Q.loadPools({ pool }, ot137Deps(), true)
		local byId = {}
		for _, c in list do
			byId[c.id] = c
		end
		local now = 20000 * 86400 + 3600
		local profile = Stash.defaultProfile(Config)
		local block = Q.block(profile)
		local daily = byId.example_daily
		local key = Q.offerKey(daily, Q.period("daily", now))
		local offer = { contract = daily, key = key, current = true }
		check(not Q.accept(block, { contract = daily, key = key, current = false }, now, Config, 1), "an old offer")
		check(not Q.accept(block, offer, now, Config, 0), "rank too low")
		check(Q.accept(block, offer, now, Config, 1), "accept")
		check(not Q.accept(block, offer, now, Config, 1), "the same offer twice")
		-- progress only through a registered objective, only at extraction, only on a map that counts
		local objectives = {
			test = function(_c: any, event: any): number
				return if event.kind == "test" then event.amount or 1 else 0
			end,
		}
		eq(Q.progressFor(daily, { kind = "test", amount = 2 }, objectives), 2, "fake objective counts")
		eq(Q.progressFor(daily, { kind = "test", amount = 0 / 0 }, objectives), 0, "NaN progress is ignored")
		eq(Q.progressFor(daily, { kind = "other" }, {}), 0, "unknown objective adds nothing")
		local byKey = { [key] = daily }
		eq(#Q.commitRaid(block, { [key] = 5 }, byKey, "slasher_town", MapList), 0, "a map outside the scope")
		eq(block.active[key].progress, 0, "nothing counted outside the scope")
		check(not Q.claim(profile, key, daily, now, Config, ItemDb, Config.StashItemCap), "not finished")
		eq(#Q.commitRaid(block, { [key] = 2 }, byKey, "dust_creek", MapList), 0, "2 of 3")
		eq(#Q.commitRaid(block, { [key] = 9 }, byKey, "dust_creek", MapList), 1, "ready at extraction")
		eq(block.active[key].progress, 3, "progress clamps to the count")
		eq(block.active[key].state, "ready", "ready")
		local coins, bandages = profile.coins, profile.stash.bandage or 0
		local ok, _, paid = Q.claim(profile, key, daily, now, Config, ItemDb, Config.StashItemCap)
		check(ok, "claim")
		eq(profile.coins, coins + 90, "coins paid")
		eq(profile.factions.western.cpTotal, 25, "faction CP paid")
		eq(profile.stash.bandage, bandages + 2, "items paid")
		eq(paid.coins, 90, "paid record")
		for _ = 1, 3 do
			check(not Q.claim(profile, key, daily, now, Config, ItemDb, Config.StashItemCap), "a claim pays once")
		end
		eq(profile.coins, coins + 90, "still paid once")
		check(not Q.accept(block, offer, now, Config, 1), "a claimed offer cannot be taken again")
		check(Q.abandon(block, key) == false, "nothing to abandon once claimed")
		-- the caps: three payouts a day, coins and CP a day, freelance a day, gear a week
		local function readyContract(id: string, reward: any, faction: string?): (string, any)
			local c = table.clone(daily)
			c.id, c.reward, c.faction = id, reward, faction
			c.rank = if faction then 1 else nil
			local k = Q.offerKey(c, Q.period("daily", now))
			block.active[k] = { acceptedAt = now, progress = 3, state = "ready", shared = false }
			return k, c
		end
		local k2, c2 = readyContract("cap_two", { coins = 100 }, "western")
		local k3, c3 = readyContract("cap_three", { coins = 100 }, "western")
		local k4, c4 = readyContract("cap_four", { coins = 1 }, "western")
		check(Q.claim(profile, k2, c2, now, Config, ItemDb, Config.StashItemCap), "second payout")
		check(Q.claim(profile, k3, c3, now, Config, ItemDb, Config.StashItemCap), "third payout")
		local refused, why = Q.claim(profile, k4, c4, now, Config, ItemDb, Config.StashItemCap)
		check(not refused and why ~= nil, "a fourth payout in a day is refused")
		eq(block.active[k4].state, "ready", "a capped contract stays ready to claim later")
		check(Q.claim(profile, k4, c4, now + 86400, Config, ItemDb, Config.StashItemCap), "claimable the next day")
		eq(block.caps.dayPaid, 1, "the day cap reset by comparing the day")
		local tomorrow = now + 86400
		local big, bigC = readyContract("cap_big", { coins = Config.Quests.DayCoins }, "western")
		check(not Q.claim(profile, big, bigC, tomorrow, Config, ItemDb, Config.StashItemCap), "coin cap per day")
		local cp, cpC = readyContract("cap_cp", { cp = Config.Quests.DayCp + 1 }, "western")
		check(not Q.claim(profile, cp, cpC, tomorrow + 86400, Config, ItemDb, Config.StashItemCap), "CP cap per day")
		-- gear: one weapon reward a week
		local weaponIds = {}
		for id in Weapons do
			local item = ItemDb.get(id)
			if item and item.category == "weapon" then
				table.insert(weaponIds, id)
			end
		end
		table.sort(weaponIds)
		local weapon = weaponIds[1]
		check(weapon ~= nil, "a weapon exists to test the gear cap")
		if weapon then
			local g1, gc1 = readyContract("gear_one", { items = { { id = weapon, count = 1 } } }, "western")
			local g2, gc2 = readyContract("gear_two", { items = { { id = weapon, count = 1 } } }, "western")
			local day3 = tomorrow + 2 * 86400
			check(Q.claim(profile, g1, gc1, day3, Config, ItemDb, Config.StashItemCap), "first gear reward")
			check(not Q.claim(profile, g2, gc2, day3 + 86400, Config, ItemDb, Config.StashItemCap), "one gear a week")
		end
		-- freelance: at most DayFreelance a day
		local fresh = Stash.defaultProfile(Config)
		block = Q.block(fresh)
		local later = now + 30 * 86400
		for i = 1, Config.Quests.DayFreelance + 1 do
			local fk, fc = readyContract("odd_job_" .. i, { coins = 5 }, nil)
			local got = Q.claim(fresh, fk, fc, later, Config, ItemDb, Config.StashItemCap)
			eq(got, i <= Config.Quests.DayFreelance, "freelance payout " .. i)
		end
		-- three open contracts at most; abandon frees a slot; prune drops expired offers
		local slots = Q.emptyBlock()
		for i = 1, Config.Quests.MaxActive do
			local c = table.clone(daily)
			c.id = "slot_" .. i
			check(
				Q.accept(slots, { contract = c, key = Q.offerKey(c, 20000), current = true }, now, Config, 1),
				"slot " .. i
			)
		end
		local extra = table.clone(daily)
		extra.id = "slot_extra"
		local extraOffer = { contract = extra, key = Q.offerKey(extra, 20000), current = true }
		check(not Q.accept(slots, extraOffer, now, Config, 1), "a fourth open contract is refused")
		check(Q.abandon(slots, "slot_1@d20000"), "abandon is free")
		check(Q.accept(slots, extraOffer, now, Config, 1), "the slot is free again")
		Q.prune(slots, 20002 * 86400)
		eq(next(slots.active), nil, "expired daily offers are pruned")
		-- questlines: one step at a time; the finale pays once per profile
		local lp = Stash.defaultProfile(Config)
		local lb = Q.block(lp)
		local steps = Q.lineOffers(list, lb, "western")
		eq(#steps, 1, "one line step offered")
		eq(steps[1].contract.step, 1, "step one first")
		lb.active[steps[1].key] = { acceptedAt = now, progress = 2, state = "ready", shared = false }
		check(Q.claim(lp, steps[1].key, steps[1].contract, now, Config, ItemDb, Config.StashItemCap), "step one")
		local nextStep = Q.lineOffers(list, lb, "western")
		eq(nextStep[1].contract.step, 2, "step two unlocks")
		lb.active[nextStep[1].key] = { acceptedAt = now, progress = 2, state = "ready", shared = false }
		check(Q.claim(lp, nextStep[1].key, nextStep[1].contract, now, Config, ItemDb, Config.StashItemCap), "finale")
		eq(lb.lines.example_line.claimed, true, "finale recorded")
		eq(#Q.lineOffers(list, lb, "western"), 0, "the line is done")
		lb.active[nextStep[1].key] = { acceptedAt = now, progress = 2, state = "ready", shared = false }
		check(not Q.claim(lp, nextStep[1].key, nextStep[1].contract, now + 86400, Config, ItemDb, 999), "finale once")
	end)

	test("OT-137 profile v7: v6 records migrate and sanitize clamps every quests field", function()
		local v6 = Stash.defaultProfile(Config)
		v6.version = 6
		v6.quests = nil
		v6.coins = 1234
		local p = Stash.sanitize(v6, ItemDb, Config)
		eq(p.version, 10, "v6 -> v10")
		eq(p.coins, 1234, "nothing else changes")
		check(type(p.quests) == "table" and next(p.quests.active) == nil, "an empty quests block")
		eq(p.quests.caps.dayPaid, 0, "empty caps")
		local hostile = {
			active = {
				["a@d1"] = { acceptedAt = -5, progress = 1e99, state = "ready", shared = true, evil = "x" },
				["b@d1"] = { acceptedAt = 0 / 0, progress = { kills = 3, ["Bad Key"] = 1, x = -4 }, state = "nope" },
				["c@w2"] = { progress = "7", state = "claimed", shared = true },
				["d@l1"] = { state = "active" },
				["e@d1"] = { state = "active" },
				["bad key"] = { state = "active" },
				[5] = { state = "active" },
				["f@x1"] = "not a table",
			},
			lines = {
				good_line = { step = 99, doneSteps = { 1, 1, 2, -3, 50, "x" }, claimed = 1 },
				["Bad Line"] = { step = 1 },
			},
			hidden = { torn_letter = { step = -1, found = "yes" } },
			caps = { day = -1, dayPaid = 1e9, dayCoins = 0 / 0, week = 3.7, weekGear = "x", rogue = 1 },
			rogue = { 1, 2, 3 },
		}
		local raw = Stash.defaultProfile(Config)
		raw.quests = hostile
		local q = Stash.sanitize(raw, ItemDb, Config).quests
		local open, claimed = 0, 0
		for key, e in q.active do
			check(string.match(key, "^[a-z0-9_]+@[dwl]%d+$") ~= nil, "kept key " .. key)
			if e.state == "claimed" then
				claimed += 1
			else
				open += 1
			end
			check(e.state == "active" or e.state == "ready" or e.state == "claimed", "state enum")
			check(e.acceptedAt >= 0 and e.acceptedAt == math.floor(e.acceptedAt), "acceptedAt clamped")
			check(e.shared == false or e.state == "active", "only an active contract is shared")
			for k in e do
				check(
					k == "acceptedAt" or k == "progress" or k == "state" or k == "shared",
					"unknown entry key dropped"
				)
			end
		end
		eq(open, 3, "at most 3 open contracts")
		eq(claimed, 1, "a claimed marker is kept")
		eq(q.active["a@d1"].progress, 1e6, "progress clamped")
		eq(q.active["b@d1"].state, "active", "a bad state falls back to active")
		eq(q.active["b@d1"].progress.kills, 3, "named counts kept")
		eq(q.active["b@d1"].progress.x, 0, "negative counts clamp to 0")
		eq(q.active["b@d1"].progress["Bad Key"], nil, "bad count names dropped")
		eq(q.active["c@w2"].progress, 0, "a string progress becomes 0")
		eq(q.lines.good_line.step, Stash.QuestLimits.steps, "line step clamped")
		eq(table.concat(q.lines.good_line.doneSteps, ","), "1,2,9", "done steps clamped, cleaned and unique")
		eq(q.lines.good_line.claimed, false, "claimed must be true")
		eq(q.lines["Bad Line"], nil, "bad line id dropped")
		eq(q.hidden.torn_letter.step, 0, "hidden step clamped")
		eq(q.hidden.torn_letter.found, false, "found must be true")
		eq(q.caps.day, 0, "day clamped")
		eq(q.caps.dayPaid, 100, "dayPaid clamped")
		eq(q.caps.dayCoins, 0, "NaN coins")
		eq(q.caps.week, 3, "week floored")
		eq(q.caps.weekGear, 0, "a string count")
		eq(q.caps.rogue, nil, "unknown cap dropped")
		eq(q.rogue, nil, "unknown block key dropped")
		-- many claimed markers: only Quests.MaxClaimed are kept
		local many = Stash.defaultProfile(Config)
		many.quests = { active = {} }
		for i = 1, 40 do
			many.quests.active[`m{i}@d1`] = { state = "claimed" }
		end
		local kept = 0
		for _ in Stash.sanitize(many, ItemDb, Config).quests.active do
			kept += 1
		end
		eq(kept, Stash.QuestLimits.claimed, "claimed markers bounded")
		eq(Stash.sanitize({ quests = "junk" }, ItemDb, Config).quests.caps.week, 0, "junk quests block")
	end)

	test("OT-137 QuestAction: hostile tables are rejected, and Net lists one request and one snapshot", function()
		local good = RemoteArgs.questAction({ action = "accept", id = "example_daily@d20000" })
		check(good ~= nil and good.action == "accept" and good.id == "example_daily@d20000", "a valid request")
		for _, action in { "accept", "abandon", "claim", "share" } do
			check(RemoteArgs.questAction({ action = action, id = "x@l1" }) ~= nil, action .. " is allowed")
		end
		local hostile: { any } = {
			nil,
			"accept",
			42,
			{},
			{ action = "accept" },
			{ id = "x@d1" },
			{ action = "steal", id = "x@d1" },
			{ action = "accept", id = "x" },
			{ action = "accept", id = "X@d1" },
			{ action = "accept", id = "x@d1; drop" },
			{ action = "accept", id = "x@q1" },
			{ action = "accept", id = string.rep("a", 64) .. "@d1" },
			{ action = "accept", id = 5 },
			{ action = { "accept" }, id = "x@d1" },
			{ action = "accept", id = "x@d1", coins = 999 },
			{ action = "accept", id = "x@d1", [1] = "extra" },
			setmetatable({ action = "accept", id = "x@d1" }, {}),
		}
		for i, v in hostile do
			eq(RemoteArgs.questAction(v), nil, "hostile request " .. i)
		end
		local netSrc = fs.readFile(SHARED .. "Net.luau")
		local _, actions = string.gsub(netSrc, '"QuestAction"', "")
		local _, states = string.gsub(netSrc, '"QuestState"', "")
		eq(actions + states, 2, "one QuestAction and one QuestState")
		local s2c = string.match(netSrc, "%-%- server %-> client(.-)%-%- client %-> server") or ""
		check(string.find(s2c, '"QuestState"', 1, true) ~= nil, "QuestState is server -> client")
		local service = fs.readFile(GAME .. "/shared/src/server/QuestService.luau")
		local _, handlers = string.gsub(service, "Remotes%.on%(", "")
		eq(handlers, 1, "QuestService binds one request")
		check(string.find(service, "RemoteArgs.questAction(raw)", 1, true) ~= nil, "validated first")
		check(string.find(service, "ActionInterval", 1, true) ~= nil, "rate limited")
	end)

	test("OT-137 QuestService: accept, shared raid progress, extraction, one claim in one save", function()
		local Q, pool = ot137Rules()
		local list = Q.loadPools({ pool }, ot137Deps(), true)
		local factionList = {}
		local factionById = {}
		for _, file in fs.readDir(SHARED .. "Factions") do
			local f = loadModule(SHARED .. "Factions/" .. file)
			table.insert(factionList, f)
			factionById[f.id] = f
		end
		local profiles: { [any]: any } = {}
		local saves, flags, fired = 0, {}, {}
		local players = {}
		local function player(name: string): any
			local attrs = {}
			local p = {
				Name = name,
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
			AntiCheat = {
				flag = function(_, kind, remote)
					table.insert(flags, kind .. ":" .. remote)
				end,
			},
			ProfileStore = {
				get = function(p)
					return profiles[p]
				end,
				save = function()
					saves += 1
					return true
				end,
			},
			Remotes = {
				on = function(name, interval, fn)
					eq(name, "QuestAction", "the one request")
					eq(interval, Config.Quests.ActionInterval, "rate limit")
					handler = fn
				end,
				fire = function(name, p, payload)
					table.insert(fired, { name = name, player = p, payload = payload })
				end,
			},
		}
		local env = table.clone(buildEnv)
		env.game = {
			GetService = function(_, name)
				if name == "Players" then
					return {
						GetPlayers = function()
							return table.clone(players)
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
		env.script = { Parent = { AntiCheat = "AntiCheat", ProfileStore = "ProfileStore", Remotes = "Remotes" } }
		env.require = function(key: any): any
			return assert(deps[key], "unexpected require " .. tostring(key))
		end
		local Service = loadModule(GAME .. "/shared/src/server/QuestService.luau", env)
		Service.setContracts(list)
		Service.registerObjective("test", function(_c: any, event: any): number
			return if event.kind == "test" then 1 else 0
		end)
		Service.start()
		check(handler ~= nil, "QuestAction bound")
		local lead, mate, other = player("lead"), player("mate"), player("other")
		-- hostile input never reaches the rules
		handler(lead, { action = "accept", id = "x@d1", coins = 5 })
		eq(flags[1], "bad_args:QuestAction", "a bad request is flagged")
		eq(saves, 0, "and never saved")
		-- both squad members accept today's western daily; the third player does not
		local now = os.time()
		local offers = Service.offersFor(profiles[lead], now)
		local key
		for _, o in offers do
			if o.current and o.contract.id == "example_daily" then
				key = o.key
			end
		end
		check(key ~= nil, "today's example daily is offered")
		handler(lead, { action = "accept", id = key })
		handler(mate, { action = "accept", id = key })
		eq(saves, 2, "each accept saves once")
		check(profiles[lead].quests.active[key] ~= nil and profiles[mate].quests.active[key] ~= nil, "both hold it")
		local state = fired[#fired]
		eq(state.name, "QuestState", "a snapshot follows")
		eq(#state.payload.active, 1, "the snapshot lists the contract")
		-- a raid: events by either member count for both holders; the bystander gets nothing
		Service.setSquadProvider(function()
			return { lead, mate }
		end)
		eq(Service.report(mate, { kind = "test" }), 2, "the mate's event counts for both holders")
		Service.report(lead, { kind = "test" })
		Service.report(lead, { kind = "nothing" })
		eq(lead:GetAttribute("ex_quest"), key .. "=2/3", "the HUD attribute shows raid progress")
		eq(other:GetAttribute("ex_quest"), nil, "a bystander has no tracker")
		-- the lead dies: their raid progress is lost; the mate extracts and keeps theirs
		Service.clearRaid(lead)
		Service.report(lead, { kind = "test" })
		eq(#Service.onExtract(lead, profiles[lead], "dust_creek"), 0, "1 of 3 after the death")
		eq(#Service.onExtract(mate, profiles[mate], "dust_creek"), 1, "the mate's contract is ready at extraction")
		-- claim once, in one save; repeats pay nothing
		local coins = profiles[mate].coins
		local before = saves
		handler(mate, { action = "claim", id = key })
		eq(saves, before + 1, "the claim is one save")
		eq(profiles[mate].coins, coins + 90, "paid")
		handler(mate, { action = "claim", id = key })
		handler(mate, { action = "claim", id = key })
		eq(profiles[mate].coins, coins + 90, "a claim pays exactly once")
		eq(saves, before + 1, "a refused claim does not save")
		eq(profiles[mate].quests.active[key].state, "claimed", "kept as a claimed marker")
		local view = Service.view(profiles[mate], now)
		eq(view.caps.payoutsLeft, Config.Quests.DayPayouts - 1, "the snapshot shows the payouts left")
		-- abandon and share
		handler(lead, { action = "share", id = key })
		eq(profiles[lead].quests.active[key].shared, true, "shared")
		handler(lead, { action = "abandon", id = key })
		eq(profiles[lead].quests.active[key], nil, "abandoned")
	end)

	test(
		"OT-137 economy: the contracts swap replaces income (coins within +3%, no faction CP rise, no tier earlier)",
		function()
			-- the default runs stay the baseline: the contracts model is opt in
			for _, a in econReport.archetypes do
				eq(a.totals.coinsContracts + a.totals.cpContracts, 0, a.id .. ": baseline pays no contracts")
			end
			local removed = EconomySim.run(EconomySim.withContracts(econData), ECON_PLAYERS, 30)
			local prices = EconomySim.contractPrices(econData, econReport, removed)
			local cfg = econData.Config.Quests
			for _, f in econData.open do
				eq(
					EconomySim.withContracts(econData).factionById[f.id].rotation.daily,
					f.rotation.daily - cfg.Offers.daily,
					f.id .. ": daily slot swapped"
				)
				for _, tier in { "daily", "weekly" } do
					local pr = prices[`{f.id}:{tier}`]
					check(
						pr.coins >= 0 and pr.coins <= cfg.MaxRewardCoins,
						`{f.id} {tier}: coins within the per-contract limit`
					)
					check(pr.cp >= 0 and pr.cp <= cfg.MaxRewardCp, `{f.id} {tier}: CP within the per-contract limit`)
				end
				eq(prices[`{f.id}:weekly`].cp, 0, f.id .. ": weekly contracts pay no CP lump")
			end
			local swapped = EconomySim.run(EconomySim.withContracts(econData, prices), ECON_PLAYERS, 30)
			for _, r in EconomySim.compareContracts(econReport, swapped) do
				check(r.contractCoins > 0, r.id .. ": contracts are claimed in the model")
				check(r.coinsChange <= 0.03, `{r.id}: coins/day {r.coinsChange} within +3%`)
				check(r.cpAfter <= r.cpBefore, r.id .. ": total CP/day not above the baseline")
				check(r.cpRise <= 0, `{r.id}: no faction's CP/day rises ({r.cpRiseFaction} {r.cpRise})`)
				eq(r.earlierDays, 0, r.id .. ": no tier reached earlier")
				check(r.shareAfter <= 0.5, r.id .. ": quests at most half of coin income (B8)")
			end
		end
	)

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.ot137Deps = ot137Deps
	_ExtractTestCtx.ot137Rules = ot137Rules
end
