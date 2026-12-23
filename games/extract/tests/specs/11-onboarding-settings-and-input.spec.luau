-- Tests: onboarding, settings and input
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local ItemDb = _ExtractTestCtx.ItemDb
	local SHARED = _ExtractTestCtx.SHARED
	local Stash = _ExtractTestCtx.Stash
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("onboarding, settings and input")

	local Tutorial = loadModule(SHARED .. "Tutorial.luau")
	local Settings = loadModule(SHARED .. "Settings.luau")
	local InputMode = loadModule(SHARED .. "InputMode.luau")

	local function newPlayer(): any
		local p = Stash.defaultProfile(Config)
		p.tutorial = Tutorial.sanitize(nil, nil)
		p.settings = Settings.sanitize(nil)
		return p
	end

	local function kitCount(p: any): number
		local n = 0
		for id in Tutorial.StarterKit do
			n += p.stash[id] or 0
		end
		return n
	end

	test("tutorial: steps run in order, only on the expected event", function()
		local p = newPlayer()
		eq(p.tutorial.step, "welcome", "new players start at welcome")
		local changed = Tutorial.handle(p, "open_stash", Config.StashItemCap)
		check(not changed, "out-of-order event ignored")
		eq(p.tutorial.step, "welcome", "still welcome")
		local order = { "next", "open_stash", "talk_vesper", "near_deploy", "next", "deployed" }
		for i, ev in order do
			eq(p.tutorial.step, Tutorial.Steps[i], "step " .. i)
			check((Tutorial.handle(p, ev, Config.StashItemCap)), "event " .. ev .. " advances")
		end
		eq(p.tutorial.step, "done", "finished")
		check(not p.tutorial.skipped, "not skipped")
		check(not (Tutorial.handle(p, "next", Config.StashItemCap)), "done ignores events")
		-- every step except done has copy, and a completing event
		for _, step in Tutorial.Steps do
			if step ~= "done" then
				check(Tutorial.Copy[step] and #Tutorial.Copy[step].body <= 140, "short copy for " .. step)
				check(Tutorial.Completes[step] ~= nil, "completing event for " .. step)
			end
		end
		for _, tip in Tutorial.RaidTips do
			check(#tip.body <= 140, "short raid tip " .. tip.title)
		end
	end)

	test("tutorial: clients cannot send server-only events", function()
		check(Tutorial.ClientEvents.next and Tutorial.ClientEvents.skip, "harmless events allowed")
		check(not Tutorial.ClientEvents.talk_vesper, "kit step is server-only")
		check(not Tutorial.ClientEvents.near_deploy and not Tutorial.ClientEvents.deployed, "server-only")
	end)

	test("tutorial: skip, resume and restart", function()
		local p = newPlayer()
		Tutorial.handle(p, "next", Config.StashItemCap)
		-- resume: the step survives a save/load round trip
		local stored = { tutorial = p.tutorial, stats = p.stats }
		local again = Tutorial.sanitize(stored.tutorial, stored)
		eq(again.step, "stash", "resumes at the saved step")
		local changed, granted = Tutorial.handle(p, "skip", Config.StashItemCap)
		check(changed and granted, "skip ends the tour and still gives the kit")
		eq(p.tutorial.step, "done", "done")
		check(p.tutorial.skipped, "marked skipped")
		Tutorial.handle(p, "restart", Config.StashItemCap)
		eq(p.tutorial.step, "welcome", "restart from settings")
		check(not p.tutorial.skipped, "no longer skipped")
		-- deploying ends the tour from any step
		Tutorial.handle(p, "next", Config.StashItemCap)
		Tutorial.handle(p, "deployed", Config.StashItemCap)
		eq(p.tutorial.step, "done", "deployed ends it")
	end)

	test("starter kit is granted once (repeat, restart, skip, reload)", function()
		for id in Tutorial.StarterKit do
			check(ItemDb.get(id) ~= nil, "starter kit item exists: " .. id)
		end
		local p = newPlayer()
		p.stash = {}
		Tutorial.handle(p, "next", Config.StashItemCap)
		Tutorial.handle(p, "open_stash", Config.StashItemCap)
		local _, granted = Tutorial.handle(p, "talk_vesper", Config.StashItemCap)
		check(granted, "granted at Vesper")
		local once = kitCount(p)
		check(once > 0 and p.stash.crowbar == 1, "crowbar in the stash")
		check(not (Tutorial.handle(p, "talk_vesper", Config.StashItemCap)), "talking again does nothing")
		-- restart the tour and go through Vesper again
		Tutorial.handle(p, "restart", Config.StashItemCap)
		Tutorial.handle(p, "next", Config.StashItemCap)
		Tutorial.handle(p, "open_stash", Config.StashItemCap)
		local _, again = Tutorial.handle(p, "talk_vesper", Config.StashItemCap)
		check(not again, "no second kit after a restart")
		Tutorial.handle(p, "skip", Config.StashItemCap)
		eq(kitCount(p), once, "skip after the kit adds nothing")
		-- the flag survives a save/load, so a rejoin cannot claim it again
		local reloaded = Stash.sanitize(p, ItemDb, Config)
		reloaded.tutorial = Tutorial.sanitize(p.tutorial, p)
		check(not Tutorial.grantStarterKit(reloaded, Config.StashItemCap), "not after reload")
		eq(Stash.gearCounts(reloaded.gear).crowbar, 1, "still one crowbar (as gear, v5)")
		-- respects the stash cap
		local full = newPlayer()
		full.stash = { bandage = Config.StashItemCap }
		Tutorial.grantStarterKit(full, Config.StashItemCap)
		eq(full.stash.bandage, Config.StashItemCap, "capped")
	end)

	test("profile v2 -> v3 migration: tutorial and settings defaults", function()
		local v2new = { version = 2, coins = 100, stats = { raids = 0, extracts = 0, deaths = 0 } }
		local t = Tutorial.sanitize(v2new.tutorial, v2new)
		eq(t.step, "welcome", "a v2 player who never raided gets the tour")
		check(not t.starterKit and not t.raidTips, "nothing granted or seen yet")
		local v2vet = { version = 2, coins = 900, stats = { raids = 4, extracts = 2, deaths = 2 } }
		local tv = Tutorial.sanitize(v2vet.tutorial, v2vet)
		eq(tv.step, "done", "veterans skip the tour")
		check(tv.raidTips, "veterans skip the raid tips")
		check(not tv.starterKit, "kit flag is still unset (a restart can grant it once)")
		local bad = Tutorial.sanitize({ step = "hack", starterKit = "yes", raidTips = 1 }, nil)
		eq(bad.step, "welcome", "unknown step resets")
		check(bad.starterKit == false and bad.raidTips == false, "non-boolean flags are false")
		local st = Settings.sanitize(nil)
		eq(st.buttonScale, 1, "default button scale")
		eq(st.hudScale, 1, "default HUD scale")
		eq(st.leftHanded, false, "right-handed by default")
		eq(st.haptics, true, "haptics on by default")
	end)

	test("settings are clamped and snapped", function()
		local s = Settings.sanitize({ buttonScale = 9, hudScale = 0.1, leftHanded = "yes", haptics = false })
		eq(s.buttonScale, 1.5, "button scale max")
		eq(s.hudScale, 0.75, "HUD scale min")
		eq(s.leftHanded, false, "non-boolean ignored")
		eq(s.haptics, false, "haptics off kept")
		eq(Settings.sanitize({ buttonScale = 1.123 }).buttonScale, 1.1, "snapped to 0.05")
		eq(Settings.sanitize({ hudScale = 0 / 0 }).hudScale, 1, "NaN falls back")
		local again = Settings.sanitize(Settings.sanitize({ buttonScale = 1.25, leftHanded = true }))
		eq(again.buttonScale, 1.25, "round trip")
		eq(again.leftHanded, true, "round trip")
	end)

	test("input mode: switching follows the last input", function()
		eq(InputMode.fromPreferred("Touch"), "touch", "touch")
		eq(InputMode.fromPreferred("KeyboardAndMouse"), "keyboard", "keyboard")
		eq(InputMode.fromPreferred("Gamepad"), "gamepad", "gamepad")
		check(InputMode.fromPreferred("Nope") == nil, "unknown")
		local m = "keyboard"
		m = InputMode.fromInputType("Touch", m)
		eq(m, "touch", "tap switches to touch")
		m = InputMode.fromInputType("MouseMovement", m)
		eq(m, "touch", "synthetic mouse movement after a tap keeps touch")
		m = InputMode.fromInputType("Focus", m)
		eq(m, "touch", "focus keeps the mode")
		m = InputMode.fromInputType("Gamepad1", m)
		eq(m, "gamepad", "controller")
		m = InputMode.fromInputType("MouseMovement", m)
		eq(m, "keyboard", "mouse moves leave gamepad")
		m = InputMode.fromInputType("Keyboard", "touch")
		eq(m, "keyboard", "keyboard")
		m = InputMode.fromInputType("MouseButton1", "gamepad")
		eq(m, "keyboard", "click")
		check(InputMode.showTouchButtons("touch"), "buttons on touch")
		check(
			not InputMode.showTouchButtons("keyboard") and not InputMode.showTouchButtons("gamepad"),
			"hidden otherwise"
		)
	end)

	test("touch buttons fit every screen and avoid jump, the stick and each other", function()
		local names = { "Hit", "Run", "Light", "Use", "Drop", "Bag" }
		local screens = { { 568, 320 }, { 667, 375 }, { 844, 390 }, { 932, 430 }, { 1024, 768 }, { 1366, 1024 } }
		for _, scr in screens do
			local w, h = scr[1], scr[2]
			for _, scale in { 0.75, 1, 1.25, 1.5 } do
				for _, left in { false, true } do
					local tag = `{w}x{h} scale {scale}{if left then " left" else ""}`
					local lay = InputMode.layout(names, w, h, 58, scale, left)
					local rects = {}
					for _, name in names do
						local b = lay[name]
						check(b ~= nil, tag .. " has " .. name)
						check(b.size >= InputMode.MinButton, tag .. " big enough for a thumb")
						local r = InputMode.rectOf(b)
						check(
							r.x >= 0 and r.y >= 58 and r.x + r.w <= w and r.y + r.h <= h,
							tag .. " on screen: " .. name
						)
						check(not InputMode.overlaps(r, InputMode.jumpRect(w, h)), tag .. " clear of jump: " .. name)
						if not left then
							check(
								not InputMode.overlaps(r, InputMode.thumbZone(w, h)),
								tag .. " clear of stick: " .. name
							)
						end
						for other, o in rects do
							check(not InputMode.overlaps(r, o), tag .. " " .. name .. " overlaps " .. other)
						end
						rects[name] = r
					end
					if left then
						-- the stick keeps a free strip of its zone to the right of the grid
						local edge = 0
						for _, r in rects do
							edge = math.max(edge, r.x + r.w)
						end
						check(
							InputMode.thumbZone(w, h).w - edge >= InputMode.StickStrip,
							tag .. " leaves the stick room"
						)
					end
				end
			end
		end
		check(InputMode.hudScale(667, 375, 1) < 1, "phones get a smaller HUD")
		check(InputMode.hudScale(1920, 1080, 1) >= 1, "big screens are not shrunk")
		check(InputMode.hudScale(667, 375, 1.25) > InputMode.hudScale(667, 375, 1), "player HUD scale applies")
	end)

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.InputMode = InputMode
	_ExtractTestCtx.Settings = Settings
	_ExtractTestCtx.Tutorial = Tutorial
end
