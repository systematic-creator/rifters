--!strict
return function(ctx: any)
	local panel = ctx.loadModule(ctx.GAME .. "/shared/src/client/EvolutionPanel.luau")
	local notice = panel.soloNotice

	ctx.test("A lone eligible Rifter learns the ritual takes longer solo", function()
		local message = notice(true, true, true, 1)
		ctx.check(message and message:find("alone") and message:find("longer") ~= nil, "Explain solo charging")
	end)

	ctx.test("A second charger hides the solo notice", function()
		ctx.eq(notice(true, true, true, 2), nil, "Joined ritual")
	end)

	ctx.test("The viewer needs personal eligibility and must be the lone charger", function()
		ctx.eq(notice(false, true, true, 1), nil, "Another player's FP cannot qualify the viewer")
		ctx.eq(notice(true, false, true, 1), nil, "Ritual still locked")
		ctx.eq(notice(true, true, false, 1), nil, "Someone else in the ring")
		ctx.eq(notice(true, true, true, 0), nil, "Empty ring")
	end)
end
