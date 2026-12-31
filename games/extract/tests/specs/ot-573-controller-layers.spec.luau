--!strict
-- Tests: controller flashlight on L3 and skills on hold LB (D45, D58).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local Controls = ctx.loadModule(ctx.SHARED .. "Controls.luau")
	local test, eq, check = ctx.test, ctx.eq, ctx.check
	local CLIENT = ctx.GAME .. "/shared/src/client/"

	local function noComments(src: string): string
		return (src:gsub("%-%-[^\n]*", ""))
	end

	test("OT-573 light pad is L3 and L3 no longer runs", function()
		eq(Controls.padKeys("light")[1], "ButtonL3", "light pad is L3")
		eq(#Controls.padKeys("light"), 1, "exactly one controller button for the light")
		eq(table.concat(Controls.padKeys("run"), ","), "ButtonL2", "LT alone runs")
		check(table.find(Controls.padKeys("run"), "ButtonL3") == nil, "L3 is not a Run alternative")
	end)

	test("OT-573 skills pad is L1, held as the LB layer", function()
		eq(Controls.padKeys("skills")[1], "ButtonL1", "skills pad is L1")
		eq(#Controls.padKeys("skills"), 1, "exactly one controller button for the skill layer")
		eq(table.concat(Controls.SkillPad, ","), "ButtonA,ButtonX,ButtonB,ButtonY", "the layer's face buttons")
		check(table.find(Controls.RaidActions, "skills") == nil, "skills stay a layer, not a world action")
		for _, id in Controls.RaidActions do
			check(table.find(Controls.padKeys(id), "ButtonL1") == nil, id .. " does not use LB")
			check(table.find(Controls.padKeys(id), "ButtonR1") == nil, id .. " does not use RB")
		end
	end)

	test("OT-573 raid binds the light through Controls and the skill layer reads LB", function()
		local raid = noComments(ctx.fs.readFile(CLIENT .. "RaidHud.luau"))
		check(raid:find('"Light", "light", Enum.KeyCode.F', 1, true) ~= nil, "flashlight binds the Controls light key")
		local kit = noComments(ctx.fs.readFile(CLIENT .. "ClassKitClient.luau"))
		check(
			kit:find(
				"UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonL1)",
				1,
				true
			) ~= nil,
			"the skill layer is held with LB"
		)
		check(kit:find("ClassKitClient.SwapPad = Enum.KeyCode.ButtonR1", 1, true) ~= nil, "LB + RB moves Vanish")
	end)

	test("OT-573 hold RB stays the utility layer for crouch, Vanish and the map", function()
		local stealth = noComments(ctx.fs.readFile(CLIENT .. "StealthClient.luau"))
		check(
			stealth:find(
				"UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonR1)",
				1,
				true
			) ~= nil,
			"crouch and Vanish still read RB"
		)
		check(stealth:find("Enum.KeyCode.ButtonL3", 1, true) ~= nil, "RB + L3 is crouch")
		check(stealth:find("Enum.KeyCode.ButtonY", 1, true) ~= nil, "RB + Y is Vanish")
		local map = noComments(ctx.fs.readFile(CLIENT .. "MapClient.luau"))
		check(
			map:find(
				"UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonR1)",
				1,
				true
			) ~= nil,
			"the map still reads RB"
		)
		check(map:find("Enum.KeyCode.ButtonR3", 1, true) ~= nil, "RB + R3 is the map")
	end)
end
