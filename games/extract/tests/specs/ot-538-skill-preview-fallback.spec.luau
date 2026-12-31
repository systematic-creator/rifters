--!strict
return function(ctx: any)
	local kits = ctx.loadModule(ctx.SHARED .. "ClassKits.luau")
	local resources = ctx.loadModule(ctx.SHARED .. "ClassResources.luau")
	local path = ctx.SHARED .. "SkillPreviewModel.luau"
	local model = ctx.loadModule(path, {
		script = { Parent = { ClassKits = kits, ClassResources = resources } },
		require = function(module: any)
			return module
		end,
	})

	local function verify(kit: any)
		local family, resource = resources.forClass(kit.id)
		for slot, skill in kit.skills do
			local preview = model.build(kit, slot, 1)
			ctx.eq(preview.id, skill.id)
			ctx.eq(preview.name, skill.name)
			ctx.eq(preview.description, skill.description)
			ctx.check(#preview.description > 0 and #preview.description <= 72, skill.id)
			ctx.eq(preview.resourceCost, `{resources.costOf(family, skill)} {resource}`)
			ctx.eq(preview.cooldown, `{skill.cooldown}s`)
			local effect = skill.effect
			if effect.kind == "strike" then
				ctx.eq(preview.range, `{effect.radius} stud radius`)
			elseif effect.kind == "decoy" then
				ctx.eq(preview.range, `{effect.distance} studs ahead`)
			else
				ctx.eq(preview.range, "Self")
			end
			ctx.eq(preview.nextUnlock, "All kit skills unlocked")
			ctx.eq(preview.icon.kind, "badge")
			ctx.eq(preview.icon.text, string.sub(skill.name, 1, 1))
		end
	end

	ctx.test("OT-538 previews every kit and default skill without animations", function()
		for _, id in kits.Ids do
			verify(kits.forClass(id))
		end
		verify(kits.Default)
	end)

	ctx.test("OT-538 previews locked skills and handles empty slots", function()
		local kit = kits.Default
		ctx.eq(model.build(kit, 2, 0).nextUnlock, `Lv 1 · {kit.skills[1].name}`)
		ctx.eq(model.build(kit, 4, 1), nil)
	end)

	ctx.test("OT-538 fallback has no asset IDs", function()
		ctx.check(not string.find(ctx.fs.readFile(path), "rbxassetid://", 1, true), "primitive badges only")
	end)
end
