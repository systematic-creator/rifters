-- OT-175: the Masked Slasher's head must sit against its torso.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx)
	local test = ctx.test
	local check = ctx.check
	local loadModule = ctx.loadModule
	local archetypes = ctx.archetypes
	local buildEnv = ctx.buildEnv
	local roblox = ctx.roblox
	local SHARED = ctx.SHARED

	test("OT-175 Masked Slasher head sits against the torso", function()
		local rig = loadModule(SHARED .. "KillerRigs/masked_slasher.luau", buildEnv)
		local model = rig.build(archetypes.masked_slasher, roblox.Vector3.new(0, 3, 0))
		local head = model:FindFirstChild("Head") :: BasePart
		local body = model:FindFirstChild("Body") :: BasePart
		local headBottom = head.CFrame.Position.Y - head.Size.Y / 2
		local bodyTop = body.CFrame.Position.Y + body.Size.Y / 2
		check(
			headBottom <= bodyTop + 0.05,
			`head bottom ({headBottom}) is no more than 0.05 studs above body top ({bodyTop})`
		)
		model:Destroy()
	end)
end
