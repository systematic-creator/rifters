-- Tests: a killer stuck while chasing, and when the chase warning may show (owner report t100u:
-- "the chase warning shows but the killer is nowhere around")
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local KillerBrain = _ExtractTestCtx.KillerBrain
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local seeded = _ExtractTestCtx.seeded
	local test = _ExtractTestCtx.test
	local V = roblox.Vector3

	local Watch = loadModule(SHARED .. "KillerWatch.luau", { Vector3 = V, math = math })

	test("chase stuck: a chaser that gets nowhere is stuck after 5 s, after 3 s when its paths fail", function()
		local home = V.new(0, 3, 0)
		local at = V.new(40, 3, 0)
		local w = Watch.new()
		eq(Watch.step(w, 0, at, home, true, 14, true, 0), nil, "the attempt starts")
		eq(Watch.step(w, 4.5, at, home, true, 14, true, 0), nil, "not yet at 4.5 s")
		eq(Watch.step(w, 5.1, at, home, true, 14, true, 0), "stuck", "stuck at 5 s")
		-- the same killer walking (not chasing) still gets the long window
		local walker = Watch.new()
		Watch.step(walker, 0, at, home, true, 9, false, 0)
		eq(Watch.step(walker, 6, at, home, true, 9, false, 0), nil, "a wanderer is not stuck after 6 s")
		-- failed paths shorten it
		local failing = Watch.new()
		Watch.step(failing, 0, at, home, true, 14, true, 2)
		eq(Watch.step(failing, 3.1, at, home, true, 14, true, 2), "stuck", "stuck at 3 s when paths fail")
		-- progress clears it
		local moving = Watch.new()
		Watch.step(moving, 0, at, home, true, 14, true, 0)
		Watch.step(moving, 4, V.new(46, 3, 0), home, true, 14, true, 0)
		eq(
			Watch.step(moving, 8, V.new(46, 3, 0), home, true, 14, true, 0),
			nil,
			"moved 6 studs at 4 s: window restarted"
		)
	end)

	test("chase stuck: strikes escalate repath, reposition, then give the chase up", function()
		eq(Watch.chaseAction(1), "repath", "first: a fresh path")
		eq(Watch.chaseAction(2), "reposition", "second: put back near the target")
		eq(Watch.chaseAction(3), "abandon", "third: the chase is over")
		eq(Watch.chaseAction(7), "abandon", "and after")
		local w = Watch.new()
		local home, at = V.new(0, 3, 0), V.new(40, 3, 0)
		Watch.step(w, 0, at, home, true, 14, true, 0)
		eq(Watch.step(w, 5.1, at, home, true, 14, true, 0), "stuck", "one")
		eq(w.strikes, 1, "strike 1")
		eq(Watch.step(w, 10.2, at, home, true, 14, true, 0), "stuck", "two")
		eq(w.strikes, 2, "strike 2")
		eq(Watch.step(w, 15.3, at, home, true, 14, true, 0), "stuck", "three")
		eq(Watch.chaseAction(w.strikes), "abandon", "the third verdict gives up")
	end)

	test("chase stuck: a put-back point is unseen, near the target, out of the way of survivors and clear", function()
		local home = V.new(0, 3, 0)
		local target = V.new(100, 3, 0)
		local survivors = { target }
		local yes = function(_: any): boolean
			return true
		end
		local no = function(_: any): boolean
			return false
		end
		local candidates = {
			V.new(110, 3, 0), -- 10 from the target: too close
			V.new(100, 3, 25), -- 25: too close
			V.new(100, 3, 60), -- 60 from the target: in range
			V.new(145, 3, 0), -- 45: the ideal distance
			V.new(300, 3, 0), -- 200: too far
		}
		local pick = Watch.pickReposition(candidates, target, survivors, home, 400, yes, no)
		check(pick ~= nil and pick.X == 145, "the ideal-distance point wins")
		-- not seen: a point a survivor can see is skipped
		local seenAt145 = function(p: any): boolean
			return p.X == 145
		end
		local second = Watch.pickReposition(candidates, target, survivors, home, 400, yes, seenAt145)
		check(second ~= nil and second.Z == 60, "an unseen point is chosen instead")
		-- the hush clearance: a point that is not clear is skipped
		local noRift = function(p: any): boolean
			return p.X ~= 145
		end
		local third = Watch.pickReposition(candidates, target, survivors, home, 400, noRift, no)
		check(third ~= nil and third.Z == 60, "a point inside a hush clearance is skipped")
		-- the territory leash: nothing beyond reach
		eq(
			Watch.pickReposition(candidates, target, survivors, home, 50, yes, no),
			nil,
			"everything is beyond a 50 stud reach"
		)
		-- a second survivor too close to the best point
		local other = { target, V.new(150, 3, 0) }
		local fourth = Watch.pickReposition(candidates, target, other, home, 400, yes, no)
		check(fourth ~= nil and fourth.Z == 60, "never within 30 studs of another survivor")
		eq(Watch.pickReposition({}, target, survivors, home, 400, yes, no), nil, "no candidates: nil")
		eq(Watch.pickReposition(candidates, target, survivors, home, 400, yes, yes), nil, "all seen: nil")
	end)

	test("chase warning: only while a killer really pursues, can reach, is near enough and is not stuck", function()
		local w = Watch.newWarn()
		local function ask(
			now: number,
			hunting: boolean,
			distance: number?,
			reachable: boolean,
			stuck: boolean
		): boolean
			return Watch.warn(w, now, { hunting = hunting, distance = distance, reachable = reachable, stuck = stuck })
		end
		eq(ask(0, true, 100, true, false), false, "a chase 100 studs away: no warning")
		eq(ask(1, true, 61, true, false), false, "not yet at 61")
		eq(ask(2, true, 59, true, false), true, "starts inside 60")
		eq(ask(3, true, 75, true, false), true, "stays up to 80 (no flicker)")
		eq(ask(4, true, 81, true, false), false, "ends beyond 80")
		eq(ask(5, true, 75, true, false), false, "and does not restart at 75")
		eq(ask(6, true, 30, true, false), true, "starts again when it closes in")
		eq(ask(7, false, 30, true, false), false, "ends the moment it is not hunting")
		eq(ask(8, true, nil, true, false), false, "no target position: no warning")
		ask(9, true, 30, true, false)
		eq(ask(10, true, 30, true, true), false, "a stuck killer is not chasing")
		eq(ask(11, true, 30, true, false), true, "back on when it moves again")
	end)

	test("chase warning: a path that stays bad ends it after 1.5 s, a good one brings it back", function()
		local w = Watch.newWarn()
		local function ask(now: number, reachable: boolean): boolean
			return Watch.warn(w, now, { hunting = true, distance = 30, reachable = reachable, stuck = false })
		end
		eq(ask(0, true), true, "on")
		eq(ask(1, false), true, "a bad path for 0 s: still on")
		eq(ask(2, false), true, "1 s bad: still on")
		eq(ask(2.6, false), false, "1.6 s bad: off")
		eq(ask(3, false), false, "stays off")
		eq(ask(4, true), true, "a valid path brings it back")
		-- a blip does not end it
		eq(ask(5, false), true, "blip")
		eq(ask(5.5, true), true, "recovered inside the grace")
		eq(ask(6.5, false), true, "a new blip starts a new grace")
	end)

	test("chase abandon: the brain forgets the target, ignores survivors briefly, then notices them again", function()
		local slasher = _ExtractTestCtx.archetypes.masked_slasher
		local b = KillerBrain.new(slasher, seeded(3))
		local home = V.new(0, 3, 0)
		local function percept(now: number, visible: { any }): any
			return {
				now = now,
				dt = 0.1,
				pos = home,
				home = home,
				radius = 100,
				wanderPoints = {},
				visible = visible,
				stunned = false,
				knockedOut = false,
				dead = false,
			}
		end
		local sighting = { { id = 1, pos = V.new(20, 3, 0), dist = 20, watching = false, sprinting = false } }
		KillerBrain.provoke(b, 1, V.new(20, 3, 0), 0)
		eq(KillerBrain.step(b, percept(0.1, sighting)).state, "chase", "chasing")
		KillerBrain.abandon(b, 1, 10)
		eq(b.targetId, nil, "no target")
		eq(b.lastSeenPos, nil, "no last seen position")
		local i = KillerBrain.step(b, percept(2, sighting))
		eq(i.state, "wander", "wandering, survivors in plain sight are ignored")
		eq(b.targetId, nil, "still no target")
		local later = KillerBrain.step(b, percept(12, sighting))
		check(later.state == "stalk" or later.state == "chase", "after 10 s it notices them again: " .. later.state)
	end)

	test("chase stuck: KillerAI paths round walls, reports an unreachable target and gates the warning", function()
		local ai = fs.readFile(GAME .. "/shared/src/server/KillerAI.luau")
		check(
			not string.find(ai, "setChasing(if hunting", 1, true),
			"the warning is no longer 'the brain says hunting'"
		)
		local warn =
			assert(string.find(ai, "KillerWatch.warn(warnState", 1, true), "the warning goes through KillerWatch.warn")
		local set =
			assert(string.find(ai, "setChasing(if warned then target else nil)", warn, true), "and drives the event")
		check(warn < set, "gated first")
		check(string.find(ai, "distance = if troot then", 1, true), "the warning reads the real distance")
		check(string.find(ai, "reachable = reachable", 1, true), "the warning reads reachability")
		check(string.find(ai, "stuck = now < stuckHoldUntil", 1, true), "the warning reads the stuck state")
		check(
			string.find(ai, "clearTo(intent.moveTo)", 1, true),
			"a chase walks straight only where it can see its goal"
		)
		check(not string.find(ai, "local direct = hunting or", 1, true), "a chase no longer ignores the path")
		check(
			string.find(ai, "pathOk = false", 1, true) and string.find(ai, "pathFails += 1", 1, true),
			"failed paths are counted"
		)
		check(string.find(ai, "KillerBrain.abandon(brain", 1, true), "a hopeless chase is given up")
		check(string.find(ai, "KillerWatch.pickReposition(", 1, true), "a stuck chaser is put back")
		check(string.find(ai, "opts.repositionOk", 1, true), "through the hush clearance")
		local raid = fs.readFile(GAME .. "/shared/src/server/RaidManager.luau")
		check(string.find(raid, "repositionPoints = repositionPoints", 1, true), "RaidManager hands the points over")
		check(string.find(raid, "Rifts.killerMayAppear(", 1, true), "and the rift clearance")
		local rifts = fs.readFile(GAME .. "/shared/src/server/Rifts.luau")
		local mobs = fs.readFile(GAME .. "/shared/src/server/MobDirector.luau")
		check(string.find(rifts, "Rifts.HushClearance = 40", 1, true), "the killer clearance is 40 studs")
		check(string.find(mobs, "local HUSH_CLEARANCE = 40", 1, true), "the same as the mob ring spawner's")
	end)
end
