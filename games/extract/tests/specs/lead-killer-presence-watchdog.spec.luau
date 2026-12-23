-- Tests: killer presence watchdog (owner report t100u: killers have trouble spawning or are invisible)
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local KillerPressure = _ExtractTestCtx.loadModule(_ExtractTestCtx.SHARED .. "KillerPressure.luau", {
		Vector3 = _ExtractTestCtx.roblox.Vector3,
		math = math,
		table = table,
	})
	local MapList = _ExtractTestCtx.MapList
	local SHARED = _ExtractTestCtx.SHARED
	local buildMapWithManifest = _ExtractTestCtx.buildMapWithManifest
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test
	local V = roblox.Vector3

	local Watch = loadModule(SHARED .. "KillerWatch.luau", { Vector3 = V, math = math })

	test("killer watchdog: a lost killer is one outside the world or at a broken position", function()
		local home = V.new(60, 6, 60)
		eq(Watch.isLost(V.new(60, 6, 60), home), false, "at home")
		eq(Watch.isLost(V.new(300, 40, -200), home), false, "far from home on a hill is fine")
		eq(Watch.isLost(V.new(60, -80, 60), home), true, "fell out of the map")
		eq(Watch.isLost(V.new(60, 400, 60), home), true, "flung into the sky")
		eq(Watch.isLost(V.new(0 / 0, 6, 0), home), true, "NaN position")
		eq(Watch.isLost(V.new(math.huge, 6, 0), home), true, "infinite position")
		eq(Watch.isLost(V.new(9000, 6, 0), home), true, "far outside any map")
		local w = Watch.new()
		eq(Watch.step(w, 1, V.new(60, -100, 60), home, false, 0), "lost", "reported even when idle")
	end)

	test("killer watchdog: stuck means walking at a real speed and going nowhere for a while", function()
		local home = V.new(0, 3, 0)
		local at = V.new(10, 3, 10)
		local w = Watch.new()
		eq(Watch.step(w, 0, at, home, true, 9), nil, "the attempt starts")
		eq(Watch.step(w, Watch.StuckSeconds - 1, at, home, true, 9), nil, "not yet")
		eq(Watch.step(w, Watch.StuckSeconds + 1, at, home, true, 9), "stuck", "stuck after the window")
		eq(w.strikes, 1, "one strike")
		eq(Watch.step(w, Watch.StuckSeconds + 2, at, home, true, 9), nil, "a fresh window starts")
		eq(Watch.step(w, 2 * Watch.StuckSeconds + 3, at, home, true, 9), "stuck", "stuck again")
		eq(w.strikes, 2, "two strikes in a row")

		local mover = Watch.new()
		Watch.step(mover, 0, at, home, true, 9)
		Watch.step(mover, 10, V.new(10, 3, 14), home, true, 9)
		eq(Watch.step(mover, 20, V.new(10, 3, 14), home, true, 9), nil, "it moved 4 studs at t=10: window restarted")
		eq(mover.strikes, 0, "moving clears the strikes")

		local lingering = Watch.new()
		Watch.step(lingering, 0, at, home, false, 0)
		eq(Watch.step(lingering, 100, at, home, false, 0), nil, "a killer that has nowhere to go is not stuck")
		local winding = Watch.new()
		Watch.step(winding, 0, at, home, true, Watch.MinWalkSpeed - 1)
		eq(Watch.step(winding, 100, at, home, true, Watch.MinWalkSpeed - 1), nil, "a wind-up or recovery is not stuck")
	end)

	test("killer watchdog: KillerAI locks the engine states and runs the watchdog before it moves", function()
		local ai = fs.readFile(GAME .. "/shared/src/server/KillerAI.luau")
		local lockedAt = assert(string.find(ai, "KillerAI.lockedStates = {", 1, true), "state list")
		local block = string.sub(ai, lockedAt, lockedAt + 700)
		for _, state in
			{ "Jumping", "Climbing", "Swimming", "FallingDown", "Ragdoll", "Seated", "PlatformStanding", "Dead" }
		do
			check(string.find(block, "Enum.HumanoidStateType." .. state, 1, true), "locks " .. state)
		end
		local lock =
			assert(string.find(ai, "humanoid:SetStateEnabled(state, false)", 1, true), "states are switched off")
		local parent =
			assert(string.find(ai, "model.Parent = workspace", lock, true), "then the model enters the world")
		check(lock < parent, "states are locked before the killer enters the world")
		local watch = assert(string.find(ai, "KillerWatch.step(", 1, true), "watchdog runs in the tick")
		local move = assert(string.find(ai, "humanoid:MoveTo(intent.moveTo)", watch, true), "the move comes after")
		check(watch < move, "the watchdog runs before the killer is told to move")
		-- the working mob rigs already turn the same states off: killers must not be less careful
		local mobs = fs.readFile(GAME .. "/shared/src/server/MobRuntime.luau")
		for state in string.gmatch(mobs, "Enum%.HumanoidStateType%.(%w+),") do
			check(
				string.find(block, "Enum.HumanoidStateType." .. state, 1, true),
				"mobs lock " .. state .. "; so do killers"
			)
		end
	end)

	test("killer presence: every raid map places every killer its manifest asks for", function()
		for _, map in MapList do
			local root, manifest = buildMapWithManifest(map.id)
			local spawns = {}
			for _, part in root:GetDescendants() do
				if part:IsA("BasePart") and part:HasTag("EX_KillerSpawn") then
					table.insert(spawns, part)
				end
			end
			for _, entry in manifest.killers do
				local allowed = 0
				for _, part in spawns do
					local a = part:GetAttribute("Killer")
					if a == nil or a == entry.archetype then
						allowed += 1
					end
				end
				check(allowed >= 1, `{map.id}: a spawn marker for {entry.archetype}`)
				check(entry.count >= 1, `{map.id}: {entry.archetype} count`)
			end
			for _, part in spawns do
				local p = part.CFrame.Position
				check(
					math.abs(p.X) <= manifest.size.x and math.abs(p.Z) <= manifest.size.z,
					`{map.id}: killer spawn {part.Name} is inside the map`
				)
			end
			root:Destroy()
		end
	end)

	test(
		"killer presence: no shipped map has rift data, so the arrival hush and rift locks never touch its killers",
		function()
			-- OT-210 revisit: a shipped map may now have rifts; the hush and the rift locks stay clear
			-- of its killers as long as every rift is at least 60 studs from every killer spawn
			-- (docs/rift_points.md section 3.2; tools/rift_check.luau checks the same distance).
			for _, map in MapList do
				local root, manifest = buildMapWithManifest(map.id)
				local rifts, killers = {}, {}
				for _, d in root:GetDescendants() do
					if d:IsA("BasePart") and d:HasTag("EX_RiftPoint") then
						table.insert(rifts, d)
					elseif d:IsA("BasePart") and d:HasTag("EX_KillerSpawn") then
						table.insert(killers, d)
					end
				end
				local declared = 0
				for _, region in manifest.regions or {} do
					declared += if type(region.rifts) == "table" then #region.rifts else 0
				end
				eq(#rifts, declared, `{map.id}: one marker per declared rift`)
				for _, rift in rifts do
					local a = rift.CFrame.Position
					for _, k in killers do
						local b = k.CFrame.Position
						local d = math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
						check(
							d >= 60,
							`{map.id}: rift {rift:GetAttribute("RiftId")} is {math.floor(d)} studs from {k.Name}; revisit the hush against killers`
						)
					end
				end
				root:Destroy()
			end
			-- and the hush only ever removes a player from the lure list; nobody else's lure changes
			local cfg = Config.Pressure
			local state = KillerPressure.new(function()
				return 0
			end, cfg)
			local views = {
				{
					pos = V.new(0, 3, 0),
					home = V.new(0, 3, 0),
					radius = 200,
					reach = 360,
					state = "wander",
					present = true,
				},
			}
			local players = { V.new(120, 3, 0), V.new(100, 3, 0) }
			local order = KillerPressure.step(state, 1000, views, players, function()
				return 0
			end, cfg, { true, false })
			check(order ~= nil and order.goal.X == 100, "the unhushed player is still led to")
			local all = KillerPressure.step(
				KillerPressure.new(function()
					return 0
				end, cfg),
				1000,
				views,
				players,
				function()
					return 0
				end,
				cfg,
				{ true, true }
			)
			eq(all, nil, "everyone hushed: nobody is led to")
		end
	)

	test("killer presence: a faint outline shows a dark killer in the dark, never a stealthy or downed one", function()
		local fx = loadModule(GAME .. "/shared/src/client/KillerFx.luau")
		check(fx.rim("high", "wander", false, 0, 40) ~= nil, "a roaming killer 40 studs away has an outline")
		check(fx.rim("medium", "chase", false, 0, 70) ~= nil, "70 studs inclusive")
		eq(fx.rim("medium", "wander", false, 0, 71), nil, "out of range")
		eq(fx.rim("minimal", "wander", false, 0, 10), nil, "minimal graphics: off")
		eq(fx.rim("high", "wander", true, 0, 10), nil, "a downed killer is KillerTells'")
		eq(fx.rim("high", "dead", false, 0, 10), nil, "dead")
		eq(fx.rim("high", "stalk", false, 0.85, 10), nil, "the Phantom Bride keeps her stealth")
		check(fx.rim("high", "chase", false, 0, 10) ~= nil, "she is outlined again once she chases (stealth 0)")
		check(
			(fx.rim("low", "wander", false, 0, 10) :: number) > (fx.rim("high", "wander", false, 0, 10) :: number),
			"fainter on low"
		)
		local source = fs.readFile(GAME .. "/shared/src/client/KillerFx.luau")
		check(string.find(source, "HighlightDepthMode.Occluded", 1, true), "the outline never shows through walls")
	end)
end
