--!strict
return function(ctx: any)
	local shared = ctx.GAME .. "/shared/src/shared/"
	local rules = ctx.loadModule(shared .. "CameraRules.luau")
	local controls = ctx.loadModule(shared .. "Controls.luau")

	ctx.test("OT-301 panels block only entry into first person", function()
		for _, modal in { false, true } do
			local state = rules.new()
			local expected = if modal then "third" else "first"
			ctx.eq(rules.toggle(state, modal), expected, "toggle from third person")
			state.mode = "first"
			ctx.eq(rules.toggle(state, modal), "third", "toggle exits first person")
			ctx.eq(state.mode, "third", "exit persists")
		end
	end)

	ctx.test("OT-301 wheel out always exits and wheel in respects panels", function()
		for _, modal in { false, true } do
			local state = rules.new()
			ctx.eq(rules.wheel(state, -1, rules.ThirdMinZoom, modal), "third", "out stays third")
			ctx.eq(rules.wheel(state, 1, rules.ThirdMinZoom, modal), if modal then "third" else "first", "in at limit")
			state.mode = "first"
			ctx.eq(rules.wheel(state, 1, rules.FirstZoom, modal), "first", "in stays first")
			ctx.eq(rules.wheel(state, -1, rules.FirstZoom, modal), "third", "out exits first")
			ctx.eq(state.mode, "third", "wheel exit persists")
		end
	end)

	ctx.test("OT-301 raid start, death and respawn default to third person", function()
		local state = rules.new()
		ctx.eq(state.mode, "third", "raid start")
		rules.toggle(state, false)
		rules.reset(state)
		ctx.eq(state.mode, "third", "death or respawn")
	end)

	ctx.test("OT-301 raid hints show the camera button on both controller styles", function()
		local index = table.find(controls.RaidHints, "view")
		ctx.check(index ~= nil, "raid view hint")
		local item = controls.hintItems(controls.RaidHints)[index]
		ctx.eq(item.keys[1], rules.GamepadKey, "matches camera binding")
		for _, style in { "xbox", "playstation" } do
			ctx.eq(controls.hintText(item, style), "D-Pad Down View", style)
		end
	end)
end
