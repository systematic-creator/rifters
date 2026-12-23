-- Tests: flashlight on phones
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local process = _ExtractTestCtx.process
	local test = _ExtractTestCtx.test

	-- Flashlight on phones ----------------------------------------------------------------------
	-- Live report (Dec 4, Android): "Light doesn't work". Roblox does not draw SpotLights at graphics
	-- level 4 and below, and phones start on low or automatic quality, so the server's SpotLight
	-- showed nothing. The client now adds a beam and an ambient lift (FlashlightRules/FlashlightFx).
	test("flashlight fallback: always on touch, and on known low graphics levels", function()
		local R = loadModule(SHARED .. "FlashlightRules.luau")
		check(R.needsFallback(true, nil), "touch with unknown quality")
		check(R.needsFallback(true, 10), "touch even on high quality (automatic level is not readable)")
		check(R.needsFallback(false, 1) and R.needsFallback(false, 4), "keyboard on levels 1-4")
		check(not R.needsFallback(false, 5) and not R.needsFallback(false, 10), "keyboard on level 5+")
		check(
			not R.needsFallback(false, 0) and not R.needsFallback(false, nil),
			"automatic or unknown quality off touch"
		)
		eq(R.liftChannel(8, 46), 46, "dark ambient is lifted")
		eq(R.liftChannel(90, 46), 90, "bright ambient is never darkened")
		check(R.Beam.length > 0 and R.Beam.endWidth > R.Beam.startWidth, "the beam widens away from the head")
	end)

	test("flashlight fallback: consoles use it when quality is automatic or low", function()
		local R = loadModule(SHARED .. "FlashlightRules.luau")
		check(R.needsFallback(false, 0, true), "console automatic quality")
		check(R.needsFallback(false, nil, true), "console unknown quality")
		check(R.needsFallback(false, 4, true), "console low quality")
		check(not R.needsFallback(false, 5, true), "console high quality still uses the SpotLight")
		check(not R.needsFallback(false, 0), "two-argument form unchanged for automatic on desktop")
		local fx = fs.readFile(GAME .. "/shared/src/client/FlashlightFx.luau")
		check(string.find(fx, "Device.tenFoot", 1, true) ~= nil, "FlashlightFx passes the console flag")
	end)

	test("flashlight: server keeps the SpotLight, the raid HUD starts the local effects inside a pcall", function()
		local hud = fs.readFile(GAME .. "/shared/src/client/RaidHud.luau")
		check(string.find(hud, "FlashlightFx", 1, true) ~= nil, "RaidHud starts FlashlightFx")
		check(
			string.find(hud, "pcall%(function%(%)%s*require%(script%.Parent%.FlashlightFx%)") ~= nil,
			"FlashlightFx is guarded so it cannot take the HUD down"
		)
		local fx = fs.readFile(GAME .. "/shared/src/client/FlashlightFx.luau")
		check(
			string.find(fx, 'GetAttributeChangedSignal("FlashlightOn")', 1, true) ~= nil,
			"follows the server attribute"
		)
		check(
			string.find(fx, "Lighting.Ambient = savedAmbient", 1, true) ~= nil,
			"ambient is restored when the light goes off"
		)
		local server = fs.readFile(GAME .. "/shared/src/server/Flashlight.luau")
		check(string.find(server, 'Instance.new("SpotLight")', 1, true) ~= nil, "server SpotLight stays")
	end)

	test("hub mobile budgets and streaming properties", function()
		local project = require("@lune/serde").decode("json", fs.readFile(GAME .. "/places/hub/default.project.json"))
		local properties = project.tree.Workspace["$properties"]
		eq(properties.StreamingEnabled, true, "hub streaming enabled in Rojo, not from a script")
		eq(properties.StreamingTargetRadius, 400, "streaming target")
		eq(properties.StreamingMinRadius, 96, "streaming minimum")
		local budget = process.exec("lune", { "run", GAME .. "/tools/hub_budget.luau" })
		check(budget.ok, "hub budget failed:\n" .. budget.stdout .. budget.stderr)
		check(string.find(budget.stdout, "Hub peak steady total", 1, true), "measures a combined steady budget")
		check(string.find(budget.stdout, "hub budget OK", 1, true), "budget result")
	end)
end
