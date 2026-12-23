-- Tests: OT-163 survive while hunted
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local MapList = _ExtractTestCtx.MapList
	local SHARED = _ExtractTestCtx.SHARED
	local V = _ExtractTestCtx.V
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local loadModule = _ExtractTestCtx.loadModule
	local ot137Deps = _ExtractTestCtx.ot137Deps
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	-- KillerPressure with a Lune Vector3 (as in 42-ot-093-mob-sounds.spec.luau)
	local function pressureModule(): any
		return loadModule(SHARED .. "KillerPressure.luau", { Vector3 = roblox.Vector3, math = math, table = table })
	end

	-- OT-163: survive while hunted -------------------------------------------------------------
	-- (a function, not a do block: the main chunk is short of local registers)
	local function ot163Tests()
		local Q = loadModule(SHARED .. "Quests/init.luau")
		local deps = ot137Deps()
		local pool = loadModule(SHARED .. "Quests/contracts/hunted_fixture.luau")
		local cfg = Config.Pressure
		local H = Q.Hunt

		local function holder(userId: number, needs: number?): any
			return { userId = userId, need = needs or 3, alive = true, atExtract = false, straggling = false }
		end
		-- Runs a raid second by second; every window is lured at once unless `lure` says no.
		local function huntRaid(raidSeconds: number, holders: { any }, lure: boolean?): (any, { any }, { any })
			local state = Q.newHunt()
			local windows, reports = {}, {}
			local current: any = nil
			for now = 0, raidSeconds do
				local r, who = Q.huntStep(state, now, raidSeconds, holders, false, cfg)
				for _, x in r do
					table.insert(reports, x)
				end
				if who and not current then
					current = { userId = who, startAt = now }
					table.insert(windows, current)
					if lure ~= false then
						Q.huntLured(state)
					end
				elseif not who and current then
					current.endAt = now
					current = nil
				end
			end
			return state, windows, reports
		end

		test("OT-163 survive: the hunted contract validates and counts one survived window", function()
			local list, errs = Q.loadPools({ pool }, deps, true)
			eq(#errs, 0, "fixture valid: " .. table.concat(errs, "; "))
			eq(#list, 2, "two fixture contracts")
			local live = Q.loadPools({ pool }, deps)
			eq(#live, 0, "a test-only pool is never offered (no payouts, economy sim unchanged)")
			local base = pool.contracts[1]
			local function rejects(field: string, value: any, why: string)
				local c = table.clone(base)
				c[field] = value
				check(not Q.validate(c, deps), why)
			end
			rejects("warn", nil, "a hunted contract must carry the warning")
			rejects("variant", "chase", "variant hunted")
			rejects("target", { count = H.Windows + 1 }, "a daily asks for at most three windows")
			rejects("target", { count = 1, zone = "water_tower" }, "no zone")
			local weekly = table.clone(pool.contracts[2])
			weekly.target = { count = H.MaxWeekly + 1 }
			check(not Q.validate(weekly, deps), "a weekly is capped too")
			eq(Q.huntProgress(base, { kind = "hunt_survived" }), 1, "one window")
			eq(Q.huntProgress(base, { kind = "kill" }), 0, "other events")
			eq(Q.huntProgress({ kind = "eliminate" }, { kind = "hunt_survived" }), 0, "other kinds")
		end)

		test("OT-163 survive: hunt windows are 45 s, 60 s apart, three at most and 35 % of the raid", function()
			for _, length in { 900, 600, 300 } do
				local _, windows, reports = huntRaid(length, { holder(1) })
				check(#windows <= H.Windows, "three windows at most")
				local total = 0
				for i, w in windows do
					eq(w.endAt - w.startAt, cfg.LureSeconds, "a window lasts LureSeconds")
					check(w.startAt >= cfg.FirstSeconds, "not before the first pressure time")
					check(w.startAt < length - H.NoStartLast, "never starts in the last 90 s")
					if i > 1 then
						check(w.startAt - windows[i - 1].endAt >= H.Gap, "at least 60 s apart")
					end
					total += w.endAt - w.startAt
				end
				check(total <= length * H.MaxShare, `hunted at most 35 % of a {length} s raid`)
				eq(#reports, #windows, "each survived, lured window reports once")
			end
			local _, full = huntRaid(900, { holder(1) })
			eq(#full, 3, "a 15-minute raid fits all three")
			local _, short = huntRaid(300, { holder(1) })
			eq(#short, 2, "a 5-minute raid only has room for two")
			local _, needOne = huntRaid(900, { holder(1, 1) })
			eq(#needOne, 1, "no more windows than the contract still needs")
			local busy = Q.newHunt()
			local _, who = Q.huntStep(busy, 200, 900, { holder(1) }, true, cfg)
			eq(who, nil, "no window starts while another killer is hunting")
		end)

		test("OT-163 survive: the lure locks onto the holder and follows only them", function()
			local Pressure = pressureModule()
			local rng = function()
				return 0
			end
			local state = Pressure.new(rng, cfg)
			local roamer =
				{ pos = V(0, 3, 150), home = V(0, 3, 150), radius = 200, reach = 360, state = "wander", present = true }
			local holderPos = V(40, 3, 60)
			local mate = V(0, 3, 140) -- right next to the killer: ordinary pressure would pick this one
			local luredIndex: number? = nil
			local hunting = true
			Pressure.setHunt({
				target = function(): any
					return if hunting then holderPos else nil
				end,
				lured = function(index: number)
					luredIndex = index
				end,
			})
			local order = Pressure.step(state, 10, { roamer }, { mate, holderPos }, rng, cfg)
			check(order ~= nil and order.index == 1, "a hunt window locks a roamer at once")
			check(order ~= nil and (order.goal - holderPos).Magnitude < 0.01, "toward the holder, not the nearer mate")
			eq(luredIndex, 1, "the objective is told a killer was lured")
			eq(
				Pressure.step(state, 11, { roamer }, { mate, holderPos }, rng, cfg),
				nil,
				"no refresh before RefreshSeconds"
			)
			holderPos = V(60, 3, 40)
			local follow = Pressure.step(state, 10 + cfg.RefreshSeconds, { roamer }, { mate, holderPos }, rng, cfg)
			check(follow ~= nil and (follow.goal - holderPos).Magnitude < 0.01, "the goal follows the holder")
			roamer.state = "chase"
			eq(Pressure.step(state, 30, { roamer }, { mate, holderPos }, rng, cfg), nil, "chasing: left alone")
			check(state.lure ~= nil and state.lure.hunt, "the lock stays while it hunts")
			eq(Pressure.HuntBusy, true, "a chasing killer is reported busy")
			roamer.state = "wander"
			hunting = false
			eq(Pressure.step(state, 60, { roamer }, { mate, holderPos }, rng, cfg), nil, "window over")
			eq(state.lure, nil, "the lock is released")
			eq(state.nextAt, 60 + cfg.IntervalSeconds, "ordinary pressure waits an interval")
			Pressure.setHunt(nil)
			local plain = Pressure.new(rng, cfg)
			local far = V(0, 3, 80) -- nearest raider, beyond CalmDistance
			local normal = Pressure.step(plain, cfg.FirstSeconds, { roamer }, { far, holderPos }, rng, cfg)
			check(normal ~= nil and (normal.goal - far).Magnitude < 0.01, "without a hunt, pressure is unchanged")
		end)

		test(
			"OT-163 survive: a declined share is never hunted; death or leaving fails; no pay without the windows",
			function()
				-- the leader accepts and shares; the mate declines (never accepts their own copy)
				local leader, mateBlock = Q.emptyBlock(), Q.emptyBlock()
				local c = pool.contracts[1]
				local key = Q.offerKey(c, Q.period("daily", 86400 * 20000))
				leader.active[key] = { acceptedAt = 0, progress = 0, state = "active", shared = false }
				check(Q.share(leader, key), "the leader shares it")
				eq(#Q.whoCounts({ [1] = leader, [2] = mateBlock }, key), 1, "only the leader holds it")
				local _, windows = huntRaid(900, { holder(1) })
				for _, w in windows do
					eq(w.userId, 1, "only the holder is ever hunted")
				end
				-- two holders who both accepted take turns
				local _, both = huntRaid(900, { holder(5), holder(3) })
				eq(both[1].userId, 3, "lowest user id first")
				eq(both[2].userId, 5, "then the one with fewer windows")
				-- downed during a window: no report, and no more windows this raid
				local state = Q.newHunt()
				local h = holder(1)
				local _, who = Q.huntStep(state, 100, 900, { h }, false, cfg)
				eq(who, 1, "window starts")
				Q.huntLured(state)
				h.alive = false
				local reports, after = Q.huntStep(state, 120, 900, { h }, false, cfg)
				eq(#reports, 0, "downed: no credit")
				eq(after, nil, "the window ends")
				check(state.failed[1], "the holder failed")
				h.alive = true
				local _, again = Q.huntStep(state, 400, 900, { h }, false, cfg)
				eq(again, nil, "no window after failing")
				-- leaving (disconnect) during a window fails too
				local gone = Q.newHunt()
				Q.huntStep(gone, 100, 900, { holder(2) }, false, cfg)
				Q.huntLured(gone)
				local r2 = Q.huntStep(gone, 110, 900, {}, false, cfg)
				eq(#r2, 0, "left: no credit")
				check(gone.failed[2], "left: failed")
				-- a window with no killer lured, or ended by straggling, pays nothing; an extract counts
				local _, _, unlured = huntRaid(900, { holder(1) }, false)
				eq(#unlured, 0, "no killer came: nothing counts")
				local s3 = Q.newHunt()
				local h3 = holder(1)
				Q.huntStep(s3, 100, 900, { h3 }, false, cfg)
				Q.huntLured(s3)
				h3.straggling = true
				eq(#(Q.huntStep(s3, 110, 900, { h3 }, false, cfg)), 0, "a straggler ends the window without credit")
				local s4 = Q.newHunt()
				local h4 = holder(1)
				Q.huntStep(s4, 100, 900, { h4 }, false, cfg)
				Q.huntLured(s4)
				h4.atExtract = true
				eq(#(Q.huntStep(s4, 110, 900, { h4 }, false, cfg)), 1, "reaching an extract mid-window counts")
				check(Q.straggling(V(0, 0, 0), { V(200, 0, 0) }, 150), "far from everyone is straggling")
				check(not Q.straggling(V(0, 0, 0), {}, 150), "alone in the raid is not straggling")
				-- extracting with one of two windows: committed, but not ready, so nothing pays yet
				local block = Q.emptyBlock()
				block.active[key] = { acceptedAt = 0, progress = 0, state = "active", shared = false }
				local ready = Q.commitRaid(block, { [key] = 1 }, { [key] = c }, "slasher_town", MapList)
				eq(#ready, 0, "one window of two is not done")
				eq(block.active[key].state, "active", "still active")
				local done = Q.commitRaid(block, { [key] = 1 }, { [key] = c }, "slasher_town", MapList)
				eq(#done, 1, "the second window in a later raid finishes it")
			end
		)
	end
	ot163Tests()
end
