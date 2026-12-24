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
			"CharacterMenuModel",
		}
	do
		deps[name] = ctx.loadModule(ctx.SHARED .. name .. ".luau", {
			script = { Parent = deps },
			require = function(module: any)
				return module
			end,
		})
	end
	local menu = deps.CharacterMenuModel
	local eq = ctx.eq
	ctx.test("OT-305 tab order, captions and bumper wrap", function()
		local labels = { "Character", "Loadout", "Inventory", "Skills" }
		eq(#menu.Tabs, 4, "tab count")
		for i, label in labels do
			local id = string.lower(label)
			eq(menu.Tabs[i], id, "order")
			eq(menu.Labels[id], label, "caption")
			eq(menu.step(id, 1), string.lower(labels[i % 4 + 1]), "RB")
			eq(menu.step(id, -1), string.lower(labels[(i - 2) % 4 + 1]), "LB")
		end
	end)
	ctx.test("OT-305 Character keeps the sheet and other tabs are placeholders", function()
		local pages, progress = menu.build("character", { xp = 25 }, "drover")
		eq(progress, deps.LevelCurve.progress(25), "progress")
		for i, name in { "Overview", "Stats", "Gear power", "Kit", "Skill levels", "Titles" } do
			eq(string.sub(pages[i].name, 1, #name), name, "page")
		end
		for _, id in { "loadout", "inventory", "skills" } do
			local stub, bar = menu.build(id, { xp = 25 })
			ctx.check(#stub >= 1, "pages")
			for _, page in stub do
				for _, row in page.rows do
					ctx.check(row ~= "Coming soon", "body")
				end
			end
			eq(bar, nil, "no XP bar")
		end
	end)
	ctx.test("OT-305 absent or malformed snapshots leave blanks", function()
		local function check(snapshot: any)
			local pages, progress = menu.build("character", snapshot)
			eq(progress, nil, "no progress")
			for _, page in pages do
				for _, row in page.rows do
					ctx.check(string.find(row, "—", 1, true) ~= nil, page.name)
				end
			end
		end
		check(nil)
		check(false)
		check({
			xp = -1,
			level = "bad",
			stats = true,
			equipped = { weapon = false },
			skills = { combat = -1 },
			titles = false,
		})
	end)
end
