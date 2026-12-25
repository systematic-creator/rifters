--!strict
return function(ctx: any)
	local Strings = ctx.loadModule(ctx.SHARED .. "Strings.luau")

	ctx.test("Convergence ritual shows the qualifying Rifter count", function()
		local key = "hub.evolution.ritual"
		ctx.eq(Strings.en[key], "Ritual: {players} qualifying Rifters present")
		ctx.eq(Strings.get(key, { players = 2 }), "Ritual: 2 qualifying Rifters present")
	end)
end
