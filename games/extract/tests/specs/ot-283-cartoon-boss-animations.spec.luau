--!strict
return function(ctx: any)
	local poses = ctx.loadModule(ctx.SHARED .. "AttackPoses.luau")

	ctx.test("OT-283: both cartoon attacks have distinct three-phase poses on their actual rigs", function()
		local seen: { [string]: boolean } = {}
		for id, attackId in { windup_mayor = "toy_lunge", jack_in_the_box = "pop_swipe" } do
			local killer = ctx.loadModule(ctx.SHARED .. "Killers/" .. id .. ".luau")
			local attack = killer.attacks[1]
			ctx.eq(attack.id, attackId, id)
			local set = poses.sets[id][attackId]
			ctx.eq(poses.get(id, attackId, attack.kind), set, id)
			local rig = ctx.loadModule(ctx.SHARED .. "KillerRigs/" .. id .. ".luau", ctx.buildEnv)
			local model = rig.build(killer, ctx.roblox.Vector3.new(0, 3, 0))
			for _, phase in { "windup", "strike", "recovery" } do
				local entries = {}
				for joint, offset in set[phase] do
					if joint ~= "*" then
						local part = model:FindFirstChild(string.sub(joint, 1, -6))
						ctx.check(part ~= nil and part:IsA("Part"), id .. " has " .. joint)
					end
					table.insert(entries, joint .. ":" .. table.concat(offset, ","))
				end
				ctx.check(#entries > 1, id .. " " .. phase .. " moves individual parts")
				table.sort(entries)
				local fingerprint = table.concat(entries, "/")
				ctx.check(not seen[fingerprint], id .. " " .. phase .. " is distinct")
				seen[fingerprint] = true
			end
			model:Destroy()
		end
	end)

	ctx.test("OT-283: key components turn together while Jack's box stays planted", function()
		local mayor = poses.sets.windup_mayor.toy_lunge
		ctx.eq(mayor.windup.WeaponJoint, mayor.windup.KeyLoopLJoint, "left key loop")
		ctx.eq(mayor.windup.WeaponJoint, mayor.windup.KeyLoopRJoint, "right key loop")
		ctx.check(mayor.windup.WeaponJoint[5] ~= mayor.strike.WeaponJoint[5], "key turns")

		local jack = poses.sets.jack_in_the_box.pop_swipe
		for _, phase in { "windup", "strike", "recovery" } do
			ctx.eq(table.concat(jack[phase].BoxJoint, ","), "0,0,0,0,0", "the base stays still")
		end
		ctx.check(jack.windup.BellowsHighJoint[7] < 1, "spring compresses")
		ctx.check(jack.strike.BellowsHighJoint[7] > 1, "spring extends")
		ctx.check(jack.windup.HeadJoint[2] < 0 and jack.strike.HeadJoint[2] > 0, "head pops out of the box")
		ctx.check(jack.windup.WeaponJoint[4] ~= jack.strike.WeaponJoint[4], "lid hinges during the pop")
	end)
end
