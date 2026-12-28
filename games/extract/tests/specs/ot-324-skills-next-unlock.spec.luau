--!strict
return function(ctx: any)
	local deps: { [string]: any } = {}
	for _, name in
		{
			"LevelCurve",
			"GearAffixes",
			"GearSlots",
			"ClassKits",
			"ClassProfile",
			"SkillLevels",
			"Titles",
			"CharacterSheetModel",
			"ItemDb",
		}
	do
		deps[name] = ctx.loadModule(ctx.SHARED .. name .. ".luau", {
			script = { Parent = deps },
			require = function(module: any)
				return module
			end,
		})
	end
	-- Include a future unlock on every skill without changing the shared catalog.
	local skills = table.clone(deps.SkillLevels)
	skills.Unlocks = table.clone(skills.Unlocks)
	for _, id in skills.Ids do
		local list = table.clone(skills.Unlocks[id])
		table.insert(list, { level = skills.Cap + 1, name = "Future unlock" })
		skills.Unlocks[id] = list
	end
	deps.SkillLevels = skills
	local menu = ctx.loadModule(ctx.SHARED .. "CharacterMenuModel.luau", {
		script = { Parent = deps },
		require = function(module: any)
			return module
		end,
	})

	local function rows(levels: any): { string }
		return menu.build("skills", {}, nil, { skillLevels = levels })[1].rows
	end

	ctx.test("Skills show the first unlock strictly above the displayed level", function()
		local shown = rows({ combat = 5, smithing = 15 })
		ctx.check(table.find(shown, "Combat  5 · Next: Wield Uncommon gear (Lv 15)") ~= nil)
		ctx.check(table.find(shown, "Smithing  15 · Next: Forge Rare gear (Lv 35)") ~= nil)
		local fromXp = menu.build("skills", { skills = { combat = skills.total(36) } }, nil)[1].rows
		ctx.check(table.find(fromXp, "Combat  36 · All unlocks earned") ~= nil)
	end)

	ctx.test("Missing and malformed skill levels stay blank", function()
		local shown = rows({ combat = {}, smithing = skills.Cap + 1, stealth = 0 })
		for _, id in skills.Ids do
			ctx.check(table.find(shown, `{skills.Names[id]}  —`) ~= nil, id)
		end
	end)

	ctx.test("Skills include the cap but never advertise later unlocks", function()
		local levels: { [string]: number } = {}
		for _, id in skills.Ids do
			levels[id] = skills.Cap
		end
		local shown = rows(levels)
		for _, id in skills.Ids do
			ctx.check(table.find(shown, `{skills.Names[id]}  {skills.Cap} · All unlocks earned`) ~= nil, id)
		end
		ctx.check(
			table.find(rows({ stealth = 49 }), "Stealth  49 · Next: Much faster silent container searches (Lv 50)")
				~= nil
		)
	end)
end
