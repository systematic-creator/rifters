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
		}
	do
		deps[name] = ctx.loadModule(ctx.SHARED .. name .. ".luau", {
			script = { Parent = deps },
			require = function(module: any)
				return module
			end,
		})
	end
	local build = deps.CharacterSheetModel.build
	local gear = deps.GearSlots
	local eq = ctx.eq
	local function contains(page: any, value: string)
		ctx.check(string.find(table.concat(page.rows, " "), value, 1, true) ~= nil, value)
	end
	ctx.test("OT-290 full sheet uses curve, equipped slots, class and skill XP", function()
		local equipped: any = {}
		for i, slot in gear.Slots do
			equipped[slot] = gear.roll(i, 10, slot, "rare")
		end
		local xp = deps.LevelCurve.total(15) + 25
		local sheet = build(table.freeze({
			xp = xp,
			level = 1,
			equipped = equipped,
			class = "drover",
			stats = { raids = 8, extracts = 4, deaths = 2, might = 9 },
			skills = { combat = deps.SkillLevels.total(5) },
			titles = { "seasoned_rifter" },
		}))
		eq(sheet.level, 15, "XP takes priority")
		eq(sheet.progress, deps.LevelCurve.progress(xp), "progress")
		eq(sheet.gearPower, gear.loadoutPower(equipped), "total")
		local pages = sheet.pages
		contains(pages[1], "XP  25 /")
		contains(pages[1], "earned  14")
		contains(pages[1], "Raids  8")
		contains(pages[2], "Might  9")
		for i, slot in gear.Slots do
			eq(
				pages[3].rows[i],
				`{gear.SlotNames[slot]}  {gear.displayName(equipped[slot])} · {gear.power(equipped[slot])} power`,
				slot
			)
		end
		for _, skill in deps.ClassKits.forClass("drover").skills do
			contains(pages[4], skill.name)
		end
		contains(pages[5], "Combat  5")
		contains(pages[6], "Seasoned Rifter")
	end)
	ctx.test("OT-290 partial snapshot, class attribute and explicit titles", function()
		local relic = gear.roll(45, 2, "relic", "common")
		local s = build(
			{ level = 2, equipped = { weapon = relic, relic = relic }, titles = { seasoned_rifter = true } },
			"knight"
		)
		eq(s.gearPower, gear.power(relic), "wrong slot ignored")
		eq(s.progress, nil, "no invented XP")
		contains(s.pages[3], "Weapon  —")
		contains(s.pages[4], deps.ClassKits.forClass("knight").skills[1].name)
		contains(s.pages[6], "Seasoned Rifter")
		eq(build({ xp = 0 }).progress, 0, "start")
		local capped = build({ xp = 999999 })
		eq(capped.progress, 1, "cap")
		contains(capped.pages[1], "Max level")
	end)
	ctx.test("OT-290 missing and malformed input keeps plain placeholders", function()
		local function missing(raw: any)
			local s = build(raw)
			eq(s.level, nil, "level")
			eq(s.gearPower, nil, "power")
			for _, page in s.pages do
				contains(page, "—")
			end
		end
		missing(nil)
		missing(false)
		missing({})
		missing({
			level = 51,
			xp = 0 / 0,
			stats = false,
			class = "bogus",
			skills = { combat = -2 },
			equipped = { weapon = {}, armor = 1 },
			titles = { "unknown" },
		})
		missing({
			xp = math.huge,
			level = 1.5,
			equipped = "bad",
			skills = true,
			titles = false,
			gear = { { uid = "packed" } },
			loadoutGear = { "packed" },
		})
	end)
end
