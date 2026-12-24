--!strict
return function(ctx: any)
	local label = ctx.loadModule(ctx.SHARED .. "BossLevelLabel.luau")
	local eq = ctx.eq
	local test = ctx.test

	print("boss level labels")

	test("the boss name and level occupy separate lines", function()
		eq(label.text("The Trapper", 7), "The Trapper\nBoss · Lv 7")
	end)

	test("missing or invalid levels leave the boss title intact", function()
		eq(label.text("Watcher", nil), "Watcher\nBoss")
		for _, value in { "7", false, {}, 0, -1, 2.5, math.huge, 0 / 0 } do
			eq(label.text("Watcher", value), "Watcher\nBoss")
		end
	end)

	test("nearby bosses show through the distance boundary", function()
		eq(label.visible(72, false, "wander"), true)
		eq(label.visible(72.1, false, "wander"), false)
	end)

	test("either knockout signal and final death hide the label", function()
		eq(label.visible(10, true, "wander"), false)
		eq(label.visible(10, false, "knockout"), false)
		eq(label.visible(10, false, "dead"), false)
		eq(label.visible(10, false, "chase"), true)
	end)

	test("only the raid screen starts boss tracking and the client sends nothing", function()
		local source = ctx.fs.readFile(ctx.GAME .. "/shared/src/client/BossLevelLabels.client.luau")
		local guard = source:find('gui.Name ~= "RaidHud" or not gui:IsA("ScreenGui")', 1, true)
		local tracking = source:find('GetInstanceAddedSignal("EX_Killer")', 1, true)
		ctx.check(guard and tracking and guard < tracking, "guard before tracking")
		for _, token in
			{
				'FindFirstChild("RaidHud")',
				"ChildAdded:Connect(boot)",
				'GetInstanceRemovedSignal("EX_Killer")',
				'GetTagged("EX_Killer")',
			}
		do
			ctx.check(source:find(token, 1, true) ~= nil, token)
		end
		eq(source:find("FireServer"), nil)
		eq(source:find("InvokeServer"), nil)
	end)
end
