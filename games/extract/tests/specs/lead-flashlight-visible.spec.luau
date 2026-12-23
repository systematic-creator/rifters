-- Tests: the flashlight is visible on phones and Xbox (owner t102u: "flashlight still doesn't work")
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local LightingPresets = _ExtractTestCtx.LightingPresets
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	local Rules = loadModule(SHARED .. "FlashlightRules.luau", { math = math, type = type })

	-- Root cause (Dec 7): the #198 brightness pass raised the night ambient to 36-56, while the
	-- phone fallback only lifted the ambient to 46-58 and drew a faint 34-stud beam. Pressing
	-- Light changed almost nothing on screen.
	test("flashlight lift is clearly brighter than every night and dusk ambient", function()
		for name, preset in LightingPresets do
			if preset.genre == "horror" then
				for _, field in { "Ambient", "OutdoorAmbient" } do
					for i = 1, 3 do
						check(
							Rules.AmbientLift[i] >= preset[field][i] + 14,
							`{name} {field}[{i}] leaves at least 14 levels of visible lift`
						)
					end
				end
			end
		end
	end)

	test("flashlight reach: the beam and the lit patch cover 40 to 60 studs", function()
		check(Rules.Reach >= 40 and Rules.Reach <= 60, "reach in 40-60 studs")
		eq(Rules.Beam.length, Rules.Reach, "own beam as long as the reach")
		check(Rules.OtherBeam.length >= 40, "other players' beams at least 40 studs")
		check(Rules.Beam.transparency0 < 0.6, "own beam is visible at the head")
		check(Rules.Beam.endWidth >= 20, "own beam spreads wide")
		eq(Rules.patchDistance(nil), Rules.Reach, "no hit: patch at the full reach")
		eq(Rules.patchDistance(12), 12, "a near wall: patch there")
		eq(Rules.patchDistance(500), Rules.Reach, "never past the reach")
		eq(Rules.patchDistance(0.2), 3, "never inside the head")
		check(Rules.patchDiameter(50) > Rules.patchDiameter(10), "the patch widens with distance")
		check(Rules.patchDiameter(1) >= 8 and Rules.patchDiameter(1000) <= 36, "patch size stays in 8-36 studs")
	end)

	test("flashlight: server SpotLight still reaches 60 studs and matches the cone", function()
		local server = fs.readFile(GAME .. "/shared/src/server/Flashlight.luau")
		check(string.find(server, "light.Range = 60", 1, true) ~= nil, "server range 60")
		check(string.find(server, "light.Angle = 55", 1, true) ~= nil, "server angle 55")
		eq(Rules.ConeAngle, 55, "client cone angle matches the server SpotLight")
		check(string.find(server, "light.Face = Enum.NormalId.Front", 1, true) ~= nil, "points forward")
	end)

	test("flashlight: a press that lands before setup still lights, and the toggle is server state", function()
		local server = fs.readFile(GAME .. "/shared/src/server/Flashlight.luau")
		check(string.find(server, "local function ensureLight", 1, true) ~= nil, "ensureLight exists")
		local set = assert(string.match(server, "function Flashlight%.set%(.-\nend\n"), "set found")
		check(string.find(set, "ensureLight(player)", 1, true) ~= nil, "set creates the light when it is missing")
		check(string.find(set, 'player:SetAttribute("FlashlightOn", on)', 1, true) ~= nil, "state replicates")
		local raid = fs.readFile(GAME .. "/shared/src/server/RaidManager.luau")
		check(string.find(raid, 'Remotes.on("ToggleFlashlight"', 1, true) ~= nil, "toggle remote handled by the server")
	end)

	test("flashlight patch: own lit patch and other players' beams, started from the HUD in a pcall", function()
		local patch = fs.readFile(GAME .. "/shared/src/client/FlashlightPatch.luau")
		for _, needle in
			{
				"FlashlightRules.needsFallback",
				'me:GetAttribute("FlashlightOn")',
				'player:GetAttribute("FlashlightOn")',
				'Instance.new("PointLight")',
				"workspace:Raycast",
				"FlashlightRules.patchDiameter",
				"EX_OtherBeam",
				"Players.PlayerRemoving",
			}
		do
			check(string.find(patch, needle, 1, true) ~= nil, "FlashlightPatch uses " .. needle)
		end
		check(string.find(patch, "CanQuery = false", 1, true) ~= nil, "the patch never blocks rays")
		check(string.find(patch, "CanCollide = false", 1, true) ~= nil, "the patch never blocks movement")
		local hud = fs.readFile(GAME .. "/shared/src/client/RaidHud.luau")
		check(
			string.find(hud, "pcall%(function%(%)%s*require%(script%.Parent%.FlashlightPatch%)") ~= nil,
			"RaidHud starts FlashlightPatch inside its own pcall"
		)
		check(string.find(hud, "FlashlightFx", 1, true) ~= nil, "RaidHud still starts FlashlightFx")
	end)
end
