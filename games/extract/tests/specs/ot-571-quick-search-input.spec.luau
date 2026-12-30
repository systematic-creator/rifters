--!strict
return function(ctx: any)
	local QuickSearchInput = ctx.loadModule(ctx.SHARED .. "QuickSearchInput.luau")
	local test, eq = ctx.test, ctx.eq

	test("Quick Search holds Left Alt or RB + X, leaving flashlight and tracker alone", function()
		local keyboard = QuickSearchInput.default("keyboard")
		eq(keyboard.key, "LeftAlt")
		eq(keyboard.modifier, nil)
		eq(keyboard.key == "F", false)
		local pad = QuickSearchInput.default("gamepad")
		eq(pad.modifier, "ButtonR1")
		eq(pad.key, "ButtonX")
		eq(pad.key == "DPadLeft", false)
	end)

	test("Quick Search checks complete bindings only against concurrent actions", function()
		local conflict = QuickSearchInput.rebindConflict
		local light = { key = "F" }
		local tracker = { key = "DPadLeft" }
		eq(conflict(light, { tracker, light }), "clash")
		eq(conflict(tracker, { tracker }), "clash")
		eq(conflict(light, {}), nil)
		local pad = QuickSearchInput.default("gamepad")
		eq(conflict(pad, { { key = "ButtonX" }, { modifier = "ButtonR1", key = "ButtonY" } }), nil)
		eq(conflict(pad, { { modifier = "ButtonR1", key = "ButtonX" } }), "clash")
	end)

	test("Quick Search refuses menu buttons even in chords", function()
		for _, key in { "ButtonStart", "ButtonSelect" } do
			eq(QuickSearchInput.rebindConflict({ key = key }, {}), "reserved")
			eq(QuickSearchInput.rebindConflict({ modifier = key, key = "ButtonX" }, {}), "reserved")
		end
	end)

	test("Quick Search occupies Use on touch only beside a searchable container", function()
		local touch = QuickSearchInput.default("touch")
		eq(touch.contextual, true)
		eq(touch.slot, "use")
		local show = QuickSearchInput.showPhoneButton
		eq(show(true, true), true)
		eq(show(true, false), false)
		eq(show(false, true), false)
		eq(show(false, false), false)
	end)
end
