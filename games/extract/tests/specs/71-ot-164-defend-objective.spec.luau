-- Tests: OT-164 defend objective
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local MapList = _ExtractTestCtx.MapList
	local SHARED = _ExtractTestCtx.SHARED
	local Sounds = _ExtractTestCtx.Sounds
	local Stash = _ExtractTestCtx.Stash
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local ot137Deps = _ExtractTestCtx.ot137Deps
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	-- OT-164: the defend objective (a beacon, 3 telegraphed waves, repair, fail at 0) ----------
	-- (a function, not a do block: the main chunk is out of local registers)
	local function ot164Tests()
		local Q = loadModule(SHARED .. "Quests/init.luau")
		local pool = loadModule(SHARED .. "Quests/contracts/defend_fixture.luau")
		local D = Q.Defend
		local function input(over: { [string]: any }?): any
			local t = { near = 1, guarded = true, spawned = 0, alive = 0, atBeacon = 0 }
			for k, v in over or {} do
				t[k] = v
			end
			return t
		end
		local function kinds(actions: { any }): string
			local out = {}
			for _, a in actions do
				table.insert(out, a.kind .. (if a.count then tostring(a.count) else ""))
			end
			return table.concat(out, ",")
		end

		test("OT-164 defend: contracts validate, need a map, and count one held defense", function()
			local deps = ot137Deps()
			local list, errs = Q.loadPools({ pool }, deps, true)
			eq(#errs, 0, "fixtures valid: " .. table.concat(errs, "; "))
			eq(#list, 2, "two fixture contracts")
			eq(#Q.loadPools({ pool }, deps), 0, "a test-only pool is never offered (no payouts, economy sim unchanged)")
			local base = pool.contracts[1]
			local function rejects(field: string, value: any, why: string)
				local c = table.clone(base)
				c[field] = value
				check(not Q.validate(c, deps), why)
			end
			rejects("target", { count = D.MaxCount + 1 }, "at most three defenses")
			rejects("target", { count = 1, family = "gremlin" }, "no family")
			rejects("target", { count = 1, items = { "gold_bar" } }, "no items")
			rejects("scope", { genre = "western" }, "a defend contract names its maps")
			eq(Q.defendProgress(base, { kind = D.Event }), 1, "one held defense")
			eq(Q.defendProgress(base, { kind = "kill" }), 0, "other events add nothing")
		end)

		test("OT-164 defend: three telegraphed waves of 4, 5 and 6, then held", function()
			eq(table.concat(D.WaveSizes, ","), "4,5,6", "3 waves of 4 to 6 mobs")
			local d = Q.newDefense()
			eq(kinds(Q.defendStep(d, 0, input({ near = 0 }))), "", "nothing until a holder comes to the beacon")
			eq(kinds(Q.defendStep(d, 1, input())), "warn", "a holder at the beacon: wave 1 is telegraphed")
			eq(d.wave, 1, "wave 1")
			eq(kinds(Q.defendStep(d, 1 + D.WarnSeconds - 1, input())), "", "no mobs before the warning runs out")
			local t = 1 + D.WarnSeconds
			local log = {}
			for wave = 1, 3 do
				local a = Q.defendStep(d, t, input())
				eq(kinds(a), "spawn" .. D.WaveSizes[wave], `wave {wave} spawns its size`)
				table.insert(log, a[1].count)
				t += 5
				eq(kinds(Q.defendStep(d, t, input({ spawned = 2, alive = 2 }))), "", "a living wave goes on")
				t += 5
				local size = D.WaveSizes[wave]
				local cleared = Q.defendStep(d, t, input({ spawned = size, alive = 0 }))
				if wave < 3 then
					eq(kinds(cleared), "cleared", `wave {wave} cleared`)
					eq(kinds(Q.defendStep(d, t + D.GapSeconds - 1, input())), "", "a gap between waves")
					t += D.GapSeconds
					eq(kinds(Q.defendStep(d, t, input())), "warn", `wave {wave + 1} telegraphed`)
					t += D.WarnSeconds
				else
					eq(kinds(cleared), "cleared,held", "the last wave cleared: the beacon held")
				end
			end
			eq(table.concat(log, ","), "4,5,6", "the waves came in order")
			eq(d.phase, "held", "held")
			eq(kinds(Q.defendStep(d, t + 100, input({ atBeacon = 9 }))), "", "a held defense does nothing more")
			-- a wave that never fills is over after the spawn window; one that never dies at the time-out
			local w = Q.newDefense()
			Q.defendStep(w, 0, input())
			Q.defendStep(w, D.WarnSeconds, input())
			eq(kinds(Q.defendStep(w, D.WarnSeconds + 10, input({ spawned = 2, alive = 0 }))), "", "still spawning")
			eq(
				kinds(Q.defendStep(w, D.WarnSeconds + D.SpawnWindow, input({ spawned = 2, alive = 0 }))),
				"cleared",
				"nothing left after the spawn window: over"
			)
			local s = Q.newDefense()
			Q.defendStep(s, 0, input())
			Q.defendStep(s, D.WarnSeconds, input())
			for i = 1, D.WaveTimeout - 1 do
				eq(#Q.defendStep(s, D.WarnSeconds + i, input({ spawned = 4, alive = 1 })), 0, "a living wave")
			end
			eq(
				kinds(Q.defendStep(s, D.WarnSeconds + D.WaveTimeout, input({ spawned = 4, alive = 1 }))),
				"cleared",
				"the time-out: the line held"
			)
		end)

		test("OT-164 defend: mobs and an unguarded wave wear the beacon down, repair holds it, 0 fails", function()
			local d = Q.newDefense()
			check(not Q.defendRepair(d), "no repair before a defense")
			Q.defendStep(d, 0, input())
			Q.defendStep(d, D.WarnSeconds, input())
			Q.defendStep(d, D.WarnSeconds + 5, input({ spawned = 4, alive = 4, atBeacon = 2 }))
			Q.defendStep(d, D.WarnSeconds + 10, input({ spawned = 4, alive = 4, atBeacon = 2 }))
			eq(d.health, D.Health - 2 * D.MobDps * 10, "two mobs at the beacon for 10 s")
			check(Q.defendRepair(d), "a completed hold repairs")
			eq(d.health, D.Health - 2 * D.MobDps * 10 + D.RepairAmount, "plus the repair")
			check(Q.defendRepair(d), "again")
			eq(d.health, D.Health, "never above full")
			check(not Q.defendRepair(d), "nothing to repair at full")
			Q.defendStep(d, D.WarnSeconds + 15, input({ spawned = 4, alive = 4, guarded = false }))
			eq(d.health, D.Health - D.UnguardedDps * 5, "nobody guarding during a wave")
			Q.defendStep(d, D.WarnSeconds + 1000, input({ spawned = 4, alive = 4, atBeacon = 1 }))
			eq(d.health, D.Health - D.UnguardedDps * 5 - D.MobDps * 5, "a long stall counts at most 5 s")
			local fallen = Q.newDefense()
			Q.defendStep(fallen, 0, input())
			Q.defendStep(fallen, D.WarnSeconds, input())
			local t = D.WarnSeconds
			local last
			for _ = 1, 30 do
				t += 1
				last = Q.defendStep(fallen, t, input({ spawned = 6, alive = 6, atBeacon = 6 }))
				if fallen.phase == "failed" then
					break
				end
			end
			eq(kinds(last), "failed", "the beacon at 0 fails the defense")
			eq(fallen.health, 0, "health 0")
			eq(kinds(Q.defendStep(fallen, t + 30, input())), "", "a failed defense never pays")
			check(not Q.defendRepair(fallen), "and cannot be repaired")
		end)

		test("OT-164 defend: waves spawn on the squad's 40 to 110 ring, beyond the beacon", function()
			local seed = 7
			local function rng(): number
				seed = (seed * 1103515245 + 12345) % 2147483648
				return seed / 2147483648
			end
			local beacon = { x = 100, z = -50 }
			local squads = {
				{ { x = 90, z = -50 } },
				{ { x = 100, z = -30 }, { x = 115, z = -45 }, { x = 85, z = -60 } },
				{ { x = 100, z = -50 } },
			}
			for si, squad in squads do
				local pts = Q.defendSpawnPoints(beacon, squad, 6, rng)
				eq(#pts, 6, "one point per mob")
				local cx, cz = 0, 0
				for _, p in squad do
					cx += p.x / #squad
					cz += p.z / #squad
				end
				local bearing = math.atan2(beacon.z - cz, beacon.x - cx)
				for _, o in pts do
					local x, z = beacon.x + o.x, beacon.z + o.z
					local nearest = math.huge
					for _, p in squad do
						nearest = math.min(nearest, math.sqrt((p.x - x) ^ 2 + (p.z - z) ^ 2))
					end
					check(nearest >= D.RingMin and nearest <= D.RingMax, `squad {si}: {nearest} studs, on the ring`)
					if (beacon.x - cx) ^ 2 + (beacon.z - cz) ^ 2 >= 1 then
						local diff = math.abs((math.atan2(o.z, o.x) - bearing + math.pi) % (2 * math.pi) - math.pi)
						check(diff <= math.rad(D.ArcDegrees) / 2 + 1e-6, `squad {si}: beyond the beacon, never behind`)
					end
				end
			end
			eq(D.RingMin, Config.Mobs.SpawnClearRadius, "the ring is MobDirector's clear radius")
			eq(D.RingMax, Config.MobSpawning.RingMax, "and its ring")
		end)

		test("OT-164 defend: the server beacon, waves through MobDirector, squad credit at extraction", function()
			local src = fs.readFile(GAME .. "/shared/src/server/QuestObjectives/Defend.luau")
			check(string.find(src, "Remotes.on(", 1, true) == nil, "no new request remote")
			check(string.find(src, "KillerAI", 1, true) == nil, "no killer")
			check(string.find(src, "manual = true", 1, true) ~= nil, "a wave director is stepped by the objective")
			check(string.find(src, "director.stop", 1, true) == nil, "never stops (resets) the shared mob runtime")
			check(string.find(src, 'Remotes.fire("Message"', 1, true) ~= nil, "telegraphs on the Message remote")
			check(Sounds[D.WaveSound] ~= nil, "the wave sound is an existing key")
			local function chain(): any
				local node = {}
				function node.WaitForChild(_, key)
					return key
				end
				return node
			end
			local env = table.clone(buildEnv)
			env.game = {
				GetService = function()
					return {
						WaitForChild = function()
							return chain()
						end,
					}
				end,
			}
			env.script = { Parent = { Parent = chain() } }
			env.require = function(key: any): any
				return if key == "Quests" then Q else {}
			end
			local Defend = loadModule(GAME .. "/shared/src/server/QuestObjectives/Defend.luau", env)
			local site = roblox.Instance.new("Part")
			site.Position = roblox.Vector3.new(10, 2, 20)
			local model, prompt = Defend.buildBeacon(site, nil)
			local parts, lights = 0, 0
			for _, x in model:GetDescendants() do
				if x:IsA("BasePart") then
					parts += 1
					check(x.Material ~= roblox.Enum.Material.Neon, "no Neon")
				elseif x:IsA("Light") then
					lights += 1
				end
			end
			eq(parts, 3, "three primitive parts")
			eq(lights, 0, "no lights")
			eq(model:GetAttribute("Health"), D.Health, "a health attribute")
			eq(prompt.HoldDuration, D.RepairHold, "repair is a hold")
			eq(prompt.GamepadKeyCode, roblox.Enum.KeyCode.ButtonX, "X on a controller")
			check(not prompt.Enabled, "the prompt waits for a defense")
			-- squad credit: holders share the event, banked only at extraction on the contract's map
			local list = Q.loadPools({ pool }, ot137Deps(), true)
			local c
			for _, x in list do
				if x.id == "defend_freight_generator" then
					c = x
				end
			end
			local now = 20430 * 86400 + 100
			local key = Q.offerKey(c, Q.period("daily", now))
			local function holderProfile(): any
				local p = Stash.defaultProfile(Config)
				check(Q.accept(Q.block(p), { contract = c, key = key, current = true }, now, Config, 2), "accept")
				return p
			end
			local pa, pb = holderProfile(), holderProfile()
			local mate = Stash.defaultProfile(Config)
			eq(#Q.whoCounts({ [1] = Q.block(pa), [2] = Q.block(pb), [3] = Q.block(mate) }, key), 2, "holders share")
			local add = Q.defendProgress(c, { kind = D.Event })
			local byKey = { [key] = c }
			eq(#Q.commitRaid(Q.block(pa), { [key] = add }, byKey, "slasher_town", MapList), 0, "another map")
			eq(#Q.commitRaid(Q.block(pa), { [key] = add }, byKey, "dust_creek", MapList), 1, "extracted: ready")
			check(Q.claim(pa, key, c, now, Config, ItemDb, Config.StashItemCap), "claim")
			check(not Q.claim(pa, key, c, now, Config, ItemDb, Config.StashItemCap), "a claim pays once")
			eq(Q.block(pb).active[key].progress, 0, "a holder who did not extract banks nothing")
		end)
	end
	ot164Tests()
end
