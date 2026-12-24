--!strict
return function(ctx: any)
	local curve = ctx.loadModule(ctx.SHARED .. "LevelCurve.luau")
	local card = ctx.loadModule(ctx.SHARED .. "HubLevelCard.luau", {
		script = { Parent = { LevelCurve = curve } },
		require = function(module: any)
			return module
		end,
	})

	ctx.test("Hub card records the first snapshot and ignores unchanged or lower levels", function()
		local level, first = card.step(nil, { level = 4 }, "Full")
		ctx.eq(level, 4)
		ctx.eq(first, nil)
		for _, nextLevel in { 4, 3 } do
			local _, lines = card.step(level, { level = nextLevel }, "Full")
			ctx.eq(lines, nil)
		end
	end)

	ctx.test("Hub card shows one free point and progress within the new level once", function()
		local state = { level = 2, xp = (curve.total(2) + curve.total(3)) / 2 }
		local level, lines = card.step(1, state, "Full")
		ctx.eq(lines[1], "Level up! LV 2")
		ctx.eq(lines[2], "+1 free stat point")
		ctx.eq(lines[3], "XP: 50% toward LV 3")
		local _, repeatCard = card.step(level, state, "Full")
		ctx.eq(repeatCard, nil)
	end)

	ctx.test("Hub card totals a multi-level jump in Reduced mode", function()
		local _, lines = card.step(4, { level = 6, xp = curve.total(6) }, "Reduced")
		ctx.eq(lines[1], "Level up! LV 4 to LV 6")
		ctx.eq(lines[2], "+2 free stat points")
		ctx.eq(lines[3], "XP: 0% toward LV 7")
	end)

	ctx.test("Hub card shows max level even with excess XP", function()
		local _, lines = card.step(curve.Cap - 1, { level = curve.Cap, xp = curve.total(curve.Cap) + 10 }, "Full")
		ctx.eq(lines[3], "Max level")
	end)

	ctx.test("Hub card ignores malformed snapshots without losing the baseline", function()
		for _, state in
			{
				false,
				"bad",
				{},
				{ level = "5" },
				{ level = 0 },
				{ level = 4.5 },
				{ level = curve.Cap + 1 },
				{ level = 0 / 0 },
			}
		do
			local level, lines = card.step(4, state, "Full")
			ctx.eq(level, 4)
			ctx.eq(lines, nil)
		end
		local _, lines = card.step(4, { level = 5, xp = "bad" }, "Full")
		ctx.eq(lines[3], nil)
	end)

	ctx.test("Hub card tracks gains while Off without replaying them in Full", function()
		local level, muted = card.step(2, { level = 3 }, "Off")
		ctx.eq(level, 3)
		ctx.eq(muted, nil)
		local _, replay = card.step(level, { level = 3 }, "Full")
		ctx.eq(replay, nil)
	end)
end
