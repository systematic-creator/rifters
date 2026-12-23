-- Tests: OT-265, time-specific quests (one at a time) and the raid time-of-day load override.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local LightingPresets = _ExtractTestCtx.LightingPresets
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local ot137Deps = _ExtractTestCtx.ot137Deps
	local test = _ExtractTestCtx.test

	local function ot265Tests()
		local Q = loadModule(SHARED .. "Quests/init.luau")
		local deps = ot137Deps()
		local pool = loadModule(SHARED .. "Quests/contracts/time_fixture.luau")
		local TimeOfDay = loadModule(SHARED .. "TimeOfDay.luau", {
			script = {
				Parent = {
					LightingPresets = LightingPresets,
					VisualPresets = loadModule(SHARED .. "VisualPresets.luau"),
				},
			},
			require = function(m: any)
				return m
			end,
		})
		local byId: { [string]: any } = {}
		for _, c in pool.contracts do
			byId[c.id] = c
		end
		local NOW = 1_800_000_000

		local function offer(id: string): any
			local c = byId[id]
			return { contract = c, key = Q.offerKey(c, Q.period(c.tier, NOW)), current = true }
		end
		local function heldOf(block: any): { [string]: any }
			local out = {}
			for key in block.active do
				local id = Q.parseKey(key)
				if id and byId[id] then
					out[key] = byId[id]
				end
			end
			return out
		end
		local function accept(block: any, id: string): (boolean, string?)
			return Q.accept(block, offer(id), NOW, Config, 5, heldOf(block))
		end

		test("OT-265 timeStage validates the four stages and rejects anything else", function()
			local list, errs = Q.loadPools({ pool }, deps, true)
			eq(#errs, 0, "fixture valid: " .. table.concat(errs, "; "))
			eq(#list, 3, "three fixture contracts")
			eq(#Q.loadPools({ pool }, deps), 0, "a test-only pool is never offered")
			eq(Config.Quests.MaxActiveTimeSpecific, 1, "one time-specific quest at a time")
			for _, stage in { "dawn", "day", "dusk", "night" } do
				local c = table.clone(byId.time_night_cull)
				c.timeStage = stage
				check((Q.validate(c, deps)), "accepts " .. stage)
			end
			for _, bad in { "noon", "Night", "", 3, true } do
				local c = table.clone(byId.time_night_cull)
				c.timeStage = bad :: any
				check(not Q.validate(c, deps), "rejects " .. tostring(bad))
			end
			check((Q.validate(byId.time_plain_cull, deps)), "no timeStage is fine")
			eq(
				table.concat(Q.TimeStages, ","),
				table.concat(TimeOfDay.Order, ","),
				"quest stages are the time-of-day names"
			)
		end)

		test("OT-265 a second time-specific quest is refused; abandon or claim frees the slot", function()
			local block = Q.emptyBlock()
			check((accept(block, "time_night_cull")), "first time-specific quest accepted")
			local ok, err = accept(block, "time_dawn_patrol")
			check(not ok, "second time-specific quest refused")
			eq(err, "You can hold only one time-specific quest at a time.", "clear refusal")
			check((accept(block, "time_plain_cull")), "a non-time quest is unaffected")
			eq(Q.activeTimeQuest(block, heldOf(block)), offer("time_night_cull").key, "the helper finds it")
			local _, stage = Q.activeTimeQuest(block, heldOf(block))
			eq(stage, "night", "its stage")

			-- abandon frees the slot
			check((Q.abandon(block, offer("time_night_cull").key)), "abandoned")
			eq(Q.activeTimeQuest(block, heldOf(block)), nil, "no time quest after abandon")
			check((accept(block, "time_dawn_patrol")), "the slot is free again")

			-- a ready (finished, unclaimed) one still holds the slot; claimed frees it
			local key = offer("time_dawn_patrol").key
			block.active[key].state = "ready"
			local reofferBlock = table.clone(block)
			reofferBlock.active = table.clone(block.active)
			reofferBlock.active[offer("time_night_cull").key] = nil
			check(not (accept(reofferBlock, "time_night_cull")), "a ready time quest still holds the slot")
			block.active[key].state = "claimed"
			eq(Q.activeTimeQuest(block, heldOf(block)), nil, "a claimed one does not count")
			check((accept(block, "time_night_cull")), "claimed frees the slot")
		end)

		test("OT-265 time-specific quests still count toward the 3-contract limit", function()
			local block = Q.emptyBlock()
			-- two other open contracts, then the time quest is the third
			block.active["other_a@d1"] = { acceptedAt = NOW, progress = 0, state = "active", shared = false }
			block.active["other_b@d1"] = { acceptedAt = NOW, progress = 0, state = "active", shared = false }
			check((accept(block, "time_night_cull")), "third slot")
			local ok, err = accept(block, "time_plain_cull")
			check(not ok, "a fourth contract is refused")
			eq(err, `You can hold {Config.Quests.MaxActive} contracts at once.`, "the normal limit message")
			-- an expired time quest no longer decides the raid's time
			eq(Q.activeTimeQuest(block, heldOf(block), NOW + 2 * Q.DaySeconds), nil, "expired: ignored")
			check(Q.activeTimeQuest(block, heldOf(block), NOW) ~= nil, "current: counts")
		end)

		test("OT-265 load override: solo, none, leader first, then join order", function()
			local a, b, c = { name = "a" }, { name = "b" }, { name = "c" }
			eq(TimeOfDay.resolveLoad("day", { a }, nil, { [a] = "night" }), "night", "solo: own quest")
			local stage, why = TimeOfDay.resolveLoad("dusk", { a, b }, nil, {})
			eq(stage, "dusk", "no quest: the seeded pick")
			eq(why, "seeded", "reason seeded")
			stage, why = TimeOfDay.resolveLoad("day", { a, b, c }, c, { [b] = "dawn", [c] = "night" })
			eq(stage, "night", "the leader's quest wins over another member's")
			eq(why, "leader", "reason leader")
			stage, why = TimeOfDay.resolveLoad("day", { a, b, c }, a, { [b] = "dawn", [c] = "night" })
			eq(stage, "dawn", "leader without one: the first member in join order holding one")
			eq(why, "member", "reason member")
			eq(TimeOfDay.resolveLoad("day", { c, b }, nil, { [b] = "dawn", [c] = "night" }), "night", "join order")
			eq(TimeOfDay.resolveLoad("dusk", { a }, nil, { [a] = "noon" }), "dusk", "a bad stage is ignored")
			eq(TimeOfDay.resolveLoad("dusk", { a }, b, { [b] = "night" }), "dusk", "a leader not in the raid")
			-- the seeded pick's odds are unchanged when nobody holds one
			for seed = 1, 200 do
				local picked = TimeOfDay.pick(seed)
				eq(TimeOfDay.resolveLoad(picked, { a, b }, nil, {}), picked, "seeded pick kept")
			end
		end)

		test("OT-265 horror maps start at the chosen stage's hour", function()
			for _, stage in TimeOfDay.Order do
				local r = TimeOfDay.resolve("night_fog", stage)
				check(r ~= nil, "horror resolves " .. stage)
				eq(r and r.ClockTime, TimeOfDay.Looks.night_fog[stage].ClockTime, "starting hour for " .. stage)
			end
		end)

		test("OT-265 the override reads server-loaded profiles, never teleport data", function()
			local raid = fs.readFile(GAME .. "/shared/src/server/RaidManager.luau")
			local quest = fs.readFile(GAME .. "/shared/src/server/QuestService.luau")
			local onLoaded =
				assert(string.find(raid, "ProfileStore.onLoaded(function(player: Player, profile: any)", 1, true))
			local readAt = assert(string.find(raid, "QuestService.timeStageOf(profile, os.time())", 1, true))
			local spawnAt = assert(string.find(raid, "spawnCharacter(player)", onLoaded, true))
			local joinAt = assert(string.find(raid, "player:GetJoinData()", onLoaded, true))
			check(readAt > onLoaded and readAt < spawnAt, "stage read from the loaded profile before spawning")
			check(readAt < joinAt, "read before (and apart from) the join data")
			check(
				string.find(raid, "TimeOfDay.resolveLoad(seededTimeOfDay, joinOrder, nil, questStages)", 1, true) ~= nil,
				"resolver"
			)
			check(
				string.find(raid, "Atmosphere.applyTimeOfDay(manifest.lighting, stage)", 1, true) ~= nil,
				"re-applied"
			)
			check(
				string.find(raid, 'phase == "waiting" or phase == "deploying"', 1, true) ~= nil,
				"settled at raid start"
			)
			local fn = assert(string.match(quest, "function QuestService%.timeStageOf.-\nend"))
			check(
				not string.find(fn, "JoinData", 1, true) and not string.find(fn, "TeleportData", 1, true),
				"no teleport data"
			)
			check(string.find(quest, "QuestService.byKey(block))", 1, true) ~= nil, "accept passes the held contracts")
		end)
	end
	ot265Tests()
end
