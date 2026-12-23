-- Tests: OT-165 escort objective
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local MapList = _ExtractTestCtx.MapList
	local SHARED = _ExtractTestCtx.SHARED
	local Stash = _ExtractTestCtx.Stash
	local UiTheme = _ExtractTestCtx.UiTheme
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local ot137Deps = _ExtractTestCtx.ot137Deps
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	-- OT-165: the escort objective (a slow ward follows the holder; waits; hides; delivered) ---
	-- (a function, not a do block: the main chunk is out of local registers)
	local function ot165Tests()
		local Q = loadModule(SHARED .. "Quests/init.luau")
		local pool = loadModule(SHARED .. "Quests/contracts/escort_fixture.luau")
		local E = Q.Escort
		local function P(x: number, z: number): any
			return roblox.Vector3.new(x, 3, z)
		end
		local ORIGIN = P(0, 0)

		test("OT-165 escort: contracts validate, name a goal and a map, and count one delivery", function()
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
			rejects("target", { count = 1 }, "a goal is required")
			rejects("target", { count = 1, to = "hub" }, "the goal is a marker or an extract")
			rejects("target", { count = E.MaxCount + 1, to = "marker" }, "at most two escorts")
			rejects("target", { count = 1, to = "marker", zone = "chapel" }, "no zone")
			rejects("scope", { genre = "horror" }, "an escort contract names its maps")
			eq(Q.escortProgress(base, { kind = E.Event }), 1, "one delivery")
			eq(Q.escortProgress(base, { kind = "kill" }), 0, "other events add nothing")
		end)

		test("OT-165 escort: the ward follows the nearest holder at walking pace and waits when left", function()
			check(E.WalkSpeed < Config.WalkSpeed, "slower than a walking player")
			local e = Q.newEscort()
			local move, ev = Q.escortStep(e, 0, ORIGIN, { P(20, 0) }, {})
			check(move == nil and ev == nil, "idle until a holder comes close")
			move, ev = Q.escortStep(e, 1, ORIGIN, { P(10, 0) }, {})
			eq(ev, "started", "a holder at 10 studs starts it")
			eq(e.phase, "follow", "following")
			move = Q.escortStep(e, 2, ORIGIN, { P(25, 0), P(0, -30) }, {})
			check(move ~= nil and (move - P(25, 0)).Magnitude < 0.01, "it walks to the nearest holder")
			move = Q.escortStep(e, 3, ORIGIN, { P(E.FollowStop - 1, 0) }, {})
			eq(move, nil, "it stops short of the holder (never crowds a doorway)")
			move, ev = Q.escortStep(e, 4, ORIGIN, { P(E.Leash + 1, 0) }, {})
			check(move == nil and ev == "waiting", "left behind: it waits, and says so once")
			move, ev = Q.escortStep(e, 5, ORIGIN, { P(E.Leash + 5, 0) }, {})
			check(move == nil and ev == nil, "still waiting, no repeat message")
			move, ev = Q.escortStep(e, 6, ORIGIN, { P(30, 0) }, {})
			check(move ~= nil and ev == nil, "the holder came back: it follows again")
			eq(e.waitingSince, nil, "the wait is reset")
		end)

		test("OT-165 escort: delivered at the goal; nobody leading for 90 s hides it (soft fail)", function()
			local e = Q.newEscort()
			Q.escortStep(e, 0, ORIGIN, { P(5, 0) }, {})
			local _, ev = Q.escortStep(e, 1, ORIGIN, { P(20, 0) }, { P(E.ArriveRadius - 1, 0) })
			eq(ev, "delivered", "at the goal: delivered")
			local move, again = Q.escortStep(e, 2, ORIGIN, { P(20, 0) }, { P(0, 0) })
			check(move == nil and again == nil, "delivered once, then it stands")
			local h = Q.newEscort()
			Q.escortStep(h, 0, ORIGIN, { P(5, 0) }, {})
			local _, w = Q.escortStep(h, 10, ORIGIN, {}, { P(500, 0) })
			eq(w, "waiting", "every holder downed or gone: it waits")
			local _, early = Q.escortStep(h, 10 + E.HideSeconds - 1, ORIGIN, {}, {})
			eq(early, nil, "not yet")
			local _, hid = Q.escortStep(h, 10 + E.HideSeconds, ORIGIN, {}, {})
			eq(hid, "hidden", "it hides: the escort fails softly")
			local _, after = Q.escortStep(h, 500, P(499, 0), { P(499, 0) }, { P(500, 0) })
			eq(after, nil, "a hidden ward is never delivered")
		end)

		test("OT-165 escort: the ward is small, readable, unhurtable and ignored by killers and mobs", function()
			local Ward = loadModule(GAME .. "/shared/src/server/QuestObjectives/EscortWard.luau", buildEnv)
			local model = Ward.build(roblox.Vector3.new(0, 0, 0), nil)
			local parts, minX, maxX, minY, maxY = 0, math.huge, -math.huge, math.huge, -math.huge
			for _, x in model:GetDescendants() do
				check(not x:IsA("Light") and not x:IsA("SpecialMesh") and not x:IsA("MeshPart"), "no lights or meshes")
				if x:IsA("BasePart") then
					parts += 1
					local lower = string.lower(x.Name)
					for _, word in { "tankard", "flagon", "bottle", "mug", "ale", "wine", "beer" } do
						check(string.find(lower, word, 1, true) == nil, "no drink props: " .. x.Name)
					end
					local p, half = x.CFrame.Position, x.Size / 2
					minX, maxX = math.min(minX, p.X - half.X), math.max(maxX, p.X + half.X)
					minY, maxY = math.min(minY, p.Y - half.Y), math.max(maxY, p.Y + half.Y)
					local c = x.Color
					local d = UiTheme.Palette.Danger
					check(
						not (math.floor(c.R * 255 + 0.5) == d[1] and math.floor(c.G * 255 + 0.5) == d[2]),
						"never the danger red"
					)
				end
			end
			eq(parts, 6, "five pieces and the root")
			check(maxX - minX <= Ward.Width + 0.01 and maxX - minX < 4, `{maxX - minX} studs wide: fits a 4 stud door`)
			check(maxY - minY >= 5, "tall enough to read at 20 studs")
			check(model:FindFirstChildOfClass("ForceField") ~= nil, "a ForceField: it cannot be hurt")
			check(model:FindFirstChildOfClass("Humanoid") ~= nil, "a Humanoid for MobSteering")
			eq(model:GetAttribute("MobId"), nil, "not a mob")
			-- the server side: no remote, steered by MobSteering at the ward's walk speed
			local src = fs.readFile(GAME .. "/shared/src/server/QuestObjectives/Escort.luau")
			check(string.find(src, "Remotes.on(", 1, true) == nil, "no new request remote")
			check(string.find(src, "MobSteering.step(mob, move, E.WalkSpeed", 1, true) ~= nil, "MobSteering moves it")
			check(
				string.find(src, "KillerAI", 1, true) == nil and string.find(src, "MobDirector", 1, true) == nil,
				"no threat"
			)
			-- killers and mobs choose only players; melee hits only killers and mobs
			local killer = fs.readFile(GAME .. "/shared/src/server/KillerAI.luau")
			check(string.find(killer, "targets: () -> { Player }", 1, true) ~= nil, "killers target players")
			local runtime = fs.readFile(GAME .. "/shared/src/server/MobRuntime.luau")
			check(string.find(runtime, "runtimeContext.alivePlayers()", 1, true) ~= nil, "mobs target living players")
			for _, file in { "KillerAI", "MobDirector", "MobRuntime", "Melee" } do
				local body = fs.readFile(GAME .. "/shared/src/server/" .. file .. ".luau")
				check(string.find(body, "EscortWard", 1, true) == nil, file .. " never looks for the ward")
			end
		end)

		test("OT-165 escort: holders share the delivery, banked only at extraction", function()
			local c
			for _, x in Q.loadPools({ pool }, ot137Deps(), true) do
				if x.id == "escort_lamplighter" then
					c = x
				end
			end
			local now = 20430 * 86400 + 100
			local key = Q.offerKey(c, Q.period("daily", now))
			local function holder(): any
				local p = Stash.defaultProfile(Config)
				check(Q.accept(Q.block(p), { contract = c, key = key, current = true }, now, Config, 2), "accept")
				return p
			end
			local pa, pb, mate = holder(), holder(), Stash.defaultProfile(Config)
			eq(#Q.whoCounts({ [1] = Q.block(pa), [2] = Q.block(pb), [3] = Q.block(mate) }, key), 2, "holders share")
			local add = Q.escortProgress(c, { kind = E.Event })
			local byKey = { [key] = c }
			eq(#Q.commitRaid(Q.block(pa), { [key] = add }, byKey, "dust_creek", MapList), 0, "another map")
			eq(#Q.commitRaid(Q.block(pa), { [key] = add }, byKey, "slasher_town", MapList), 1, "extracted: ready")
			check(Q.claim(pa, key, c, now, Config, ItemDb, Config.StashItemCap), "claim")
			check(not Q.claim(pa, key, c, now, Config, ItemDb, Config.StashItemCap), "a claim pays once")
			eq(Q.block(pb).active[key].progress, 0, "a holder who did not extract banks nothing")
		end)
	end
	ot165Tests()
end
