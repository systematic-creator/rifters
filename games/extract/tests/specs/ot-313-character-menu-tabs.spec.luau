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

	local function allRows(pages: any): string
		local parts: { string } = {}
		for _, page in pages do
			for _, row in page.rows do
				table.insert(parts, row)
			end
		end
		return table.concat(parts, "\n")
	end
	local function has(pages: any, text: string)
		ctx.check(string.find(allRows(pages), text, 1, true) ~= nil, text)
	end
	local function lacks(pages: any, text: string)
		ctx.check(string.find(allRows(pages), text, 1, true) == nil, "lacks " .. text)
	end
	local function pageNamed(pages: any, name: string): any
		for _, page in pages do
			if page.name == name then
				return page
			end
		end
		return nil
	end
	local function countOf(pages: any, text: string): number
		local n, at = 0, 1
		local rows = allRows(pages)
		while true do
			local found = string.find(rows, text, at, true)
			if not found then
				return n
			end
			n += 1
			at = found + #text
		end
	end

	local snapshot: any = {
		loadout = { bandage = 2, fire_axe = 1 },
		loadoutGear = { "g1" },
		gear = {
			{ uid = "g1", id = "fire_axe", rarity = "rare", level = 3, packed = true },
			{ uid = "g2", id = "crowbar", rarity = "common", level = 1, packed = false },
		},
		loadoutSlots = 3,
		loadoutWeight = 7,
		capacity = { slots = 10, maxWeight = 50 },
		stash = {
			crowbar = 1,
			bandage = 2,
			canned_food = 3,
			scrap_metal = 4,
			old_coin = 5,
			cassette_tape = 1,
		},
	}

	ctx.test("OT-313 Loadout shows packed items, packed gear, slots and weight", function()
		local pages, bar = menu.build("loadout", snapshot)
		eq(bar, nil, "no XP bar")
		has(pages, "Bandage x2")
		eq(countOf(pages, "Fire Axe"), 1, "packed gear shown once")
		has(pages, "Slots 3 / 10")
		has(pages, "Weight 7 / 50")
		lacks(pages, "Coming soon")
		lacks(pages, "Crowbar")
	end)

	ctx.test("OT-313 Loadout equipped slots without a Blacksmith view", function()
		local pages = menu.build("loadout", snapshot)
		has(pages, "Weapon  —")
		has(pages, "Armor  —")
		has(pages, "Relic  —")
		has(pages, "Equipped gear: see the Blacksmith")
	end)

	ctx.test("OT-313 Loadout equipped slots from the latest Blacksmith view", function()
		local view = {
			pieces = {
				{ slot = "weapon", name = "Rare Rift Edge (Lv 10)", rarity = "rare", itemLevel = 10, equipped = true },
				{
					slot = "armor",
					name = "Common Padded Coat (Lv 2)",
					rarity = "common",
					itemLevel = 2,
					equipped = false,
				},
			},
		}
		local pages = menu.build("loadout", snapshot, nil, { blacksmith = view })
		has(pages, "Weapon  Rare Rift Edge (Lv 10)")
		has(pages, "Armor  —")
		has(pages, "Relic  —")
		lacks(pages, "Equipped gear: see the Blacksmith")
		-- The bare view as the fifth argument works the same way.
		local again = menu.build("loadout", snapshot, nil, nil, view)
		has(again, "Weapon  Rare Rift Edge (Lv 10)")
	end)

	ctx.test("OT-313 Loadout falls back to loadoutGear uids without gear entries", function()
		local pages = menu.build("loadout", { loadout = {}, loadoutGear = { "g9" }, gear = {} })
		has(pages, "—")
		lacks(pages, "Coming soon")
	end)

	ctx.test("OT-313 Inventory groups the stash by category", function()
		local pages = menu.build("inventory", snapshot)
		local gear = pageNamed(pages, "Gear")
		local consumables = pageNamed(pages, "Consumables")
		local materials = pageNamed(pages, "Materials")
		local loot = pageNamed(pages, "Loot")
		ctx.check(gear ~= nil, "Gear page")
		ctx.check(consumables ~= nil, "Consumables page")
		ctx.check(materials ~= nil, "Materials page")
		ctx.check(loot ~= nil, "Loot page")
		has({ gear }, "Crowbar")
		has({ consumables }, "Bandage x2")
		has({ consumables }, "Canned Food x3")
		has({ materials }, "Scrap Metal x4")
		has({ loot }, "Old Coin x5")
		has({ loot }, "Cassette Tape x1")
		lacks(pages, "Coming soon")
	end)

	ctx.test("OT-313 Inventory keeps packed gear out and stashed gear in", function()
		local pages = menu.build("inventory", snapshot)
		local gear = pageNamed(pages, "Gear")
		has({ gear }, "Crowbar")
		lacks({ gear }, "Fire Axe")
		local loadout = menu.build("loadout", snapshot)
		has(loadout, "Fire Axe")
	end)

	ctx.test("OT-313 Inventory empty categories and long category paging", function()
		local empty = menu.build("inventory", { stash = {}, gear = {} })
		eq(#empty, 4, "one page per category")
		for _, page in empty do
			eq(page.rows[1], "—", "empty category")
		end
		local long = menu.build("inventory", {
			stash = {
				old_coin = 1,
				gold_watch = 1,
				data_drive = 1,
				gemstone = 1,
				strange_idol = 1,
				gold_bar = 1,
				cassette_tape = 1,
			},
		})
		local lootPages = 0
		for _, page in long do
			if page.name == "Loot" then
				lootPages += 1
			end
		end
		eq(lootPages, 2, "long Loot pages")
	end)

	ctx.test("OT-313 Skills show attribute levels and the class kit", function()
		local pages = menu.build("skills", {}, "drover", { skillLevels = { combat = 5, smithing = 12 } })
		has(pages, "Combat  5")
		has(pages, "Smithing  12")
		has(pages, "Salvaging  —")
		has(pages, "Foraging  —")
		has(pages, "Alchemy  —")
		has(pages, "Stealth  —")
		local kit = deps.ClassKits.forClass("drover")
		for i, skill in kit.skills do
			has(pages, `{skill.name} · Level {deps.ClassKits.SlotLevels[i]}`)
		end
		lacks(pages, "Coming soon")
	end)

	ctx.test("OT-313 Skills missing attributes, no class and bare level map", function()
		local pages = menu.build("skills", {}, nil, { skillLevels = {} })
		eq(#pages, 1, "no kit page without a class")
		for _, id in deps.SkillLevels.Ids do
			has(pages, `{deps.SkillLevels.Names[id]}  —`)
		end
		local bare = menu.build("skills", {}, "knight", { combat = 3 })
		has(bare, "Combat  3")
		has(bare, deps.ClassKits.forClass("knight").skills[1].name)
	end)

	ctx.test("OT-313 malformed data shows blanks and never errors", function()
		local bad: any = {
			loadout = "bad",
			stash = true,
			gear = "bad",
			loadoutGear = { 12, false },
			loadoutSlots = "x",
			loadoutWeight = -1,
			capacity = "bad",
			skills = true,
		}
		for _, id in { "loadout", "inventory", "skills" } do
			local pages = menu.build(id, bad, "bogus", { skillLevels = "bad", blacksmith = "bad" })
			ctx.check(#pages >= 1, id)
			has(pages, "—")
			lacks(pages, "Coming soon")
		end
		for _, raw in { nil, false, 0, "bad" } do
			for _, id in { "loadout", "inventory", "skills" } do
				local pages = menu.build(id, raw, nil, { skillLevels = { combat = "x", stealth = 999 } })
				has(pages, "—")
			end
		end
		local skills = menu.build("skills", {}, nil, {
			skillLevels = {
				combat = "x",
				salvaging = -1,
				foraging = 1.5,
				smithing = math.huge,
				alchemy = 0 / 0,
				stealth = 0,
			},
		})
		for _, id in deps.SkillLevels.Ids do
			has(skills, `{deps.SkillLevels.Names[id]}  —`)
		end
		local unknown = menu.build("inventory", { stash = { unknown_item = 2 } })
		has(unknown, "unknown_item x2")
	end)
end
