-- Tests: OT-458 tag registry T5, inventory filter chips (spec 01 section 5.6) and faction
-- healing and battery items filed under Consumables (spec 01 section 8.2).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local shared = ctx.GAME .. "/shared/src/shared/"
	local client = ctx.GAME .. "/shared/src/client/"

	local ItemDb = ctx.loadModule(shared .. "ItemDb.luau")
	local TagData = ctx.loadModule(shared .. "TagData.luau")
	local TagRegistry = ctx.loadModule(shared .. "TagRegistry.luau")
	local Filter = ctx.loadModule(shared .. "TagFilterModel.luau")
	-- the client view: public TagData over the item catalog, as CharacterSheet builds it
	local registry = TagRegistry.build(TagData, { item = ItemDb.ById })

	local deps: { [string]: any } = { ItemDb = ItemDb }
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
		deps[name] = ctx.loadModule(shared .. name .. ".luau", {
			script = { Parent = deps },
			require = function(module: any)
				return module
			end,
		})
	end
	local Menu = deps.CharacterMenuModel

	local function tagsOfChoices(choices: { any }): { [string]: number }
		local out: { [string]: number } = {}
		for _, c in choices do
			out[c.tag] = c.count
		end
		return out
	end
	local function everything(): { [string]: number }
		local stash: { [string]: number } = {}
		for id in ItemDb.ById do
			stash[id] = 1
		end
		return stash
	end
	local function pageNamed(pages: { any }, name: string): { string }
		local rows: { string } = {}
		for _, page in pages do
			if page.name == name then
				for _, row in page.rows do
					table.insert(rows, row)
				end
			end
		end
		return rows
	end
	local function serialize(v: any): string
		if type(v) ~= "table" then
			return tostring(v)
		end
		local keys = {}
		for k in v do
			table.insert(keys, tostring(k))
		end
		table.sort(keys)
		local parts = {}
		for _, k in keys do
			local raw = v[k]
			if raw == nil then
				raw = v[tonumber(k)]
			end
			table.insert(parts, k .. "=" .. serialize(raw))
		end
		return "{" .. table.concat(parts, ",") .. "}"
	end

	test("OT-458 chips: only active public filter tags carried by the current list", function()
		local all = Filter.choices(registry, Filter.entries({ stash = everything() }))
		check(#all > 0, "the whole catalog offers chips")
		for _, c in all do
			local def = registry.get(c.tag)
			check(def ~= nil and def.status == "active", `{c.tag} is active`)
			check(table.find(def.consumers, "inventory_filter") ~= nil, `{c.tag} is an inventory filter tag`)
			check(string.sub(c.tag, 1, 5) ~= "swap.", `{c.tag}: no swap chips`)
			check(string.sub(c.tag, 1, 6) ~= "genre.", `{c.tag}: no genre chips`)
			check(string.sub(c.tag, 1, 9) ~= "internal.", `{c.tag}: no internal chips`)
			check(c.count >= 1, `{c.tag} is carried`)
		end
		-- the families in display order, rarity in rarity order
		local rarities = {}
		for _, c in all do
			if c.family == "rarity" then
				table.insert(rarities, c.tag)
			end
		end
		eq(
			table.concat(rarities, ","),
			"rarity.common,rarity.uncommon,rarity.rare,rarity.epic,rarity.legendary",
			"rarity order"
		)
		local lastRank = 0
		for _, c in all do
			local rank = table.find(Filter.Families, c.family) or 99
			check(rank >= lastRank, `{c.tag} is in family order`)
			lastRank = rank
		end
		-- only what the current list carries
		local small = tagsOfChoices(Filter.choices(registry, Filter.entries({ stash = { lumber = 3, bandage = 2 } })))
		eq(small["material.wood"], 1, "lumber offers Wood")
		eq(small["use.consumable"], 1, "bandage offers Consumable")
		eq(small["rarity.common"], 2, "both are common")
		eq(small["material.metal"], nil, "nothing carries Metal")
		eq(small["swap.wood"], nil, "swap.wood is never a chip")
		eq(small["genre.all"], nil, "genre.all is never a chip")
		eq(#Filter.choices(registry, Filter.entries({ stash = {}, gear = {} })), 0, "an empty list offers nothing")
		eq(#Filter.choices(registry, Filter.entries(nil)), 0, "no snapshot offers nothing")
		-- planned tags never show
		check(not Filter.isOffered(registry, "material.stone"), "a planned tag is not offered")
		check(not Filter.isOffered(registry, "swap.metal"), "swap is not offered")
		check(Filter.isOffered(registry, "realm.rust_lands"), "an active Realm tag is offered")
		check(not Filter.isOffered(registry, nil), "nil")
	end)

	test("OT-458 packed gear is not in the list; gear instances carry their own rarity", function()
		local snapshot = {
			stash = {},
			gear = {
				{ uid = "g1", id = "crowbar", rarity = "epic" },
				{ uid = "g2", id = "crowbar", rarity = "common", packed = true },
				{ uid = "g3", id = "crowbar", rarity = "rare" },
			},
			loadoutGear = { "g3" },
		}
		local entries = Filter.entries(snapshot)
		eq(#entries, 1, "only the stashed instance")
		local chips = tagsOfChoices(Filter.choices(registry, entries))
		eq(chips["rarity.epic"], 1, "the instance rarity")
		eq(chips["rarity.common"], nil, "not the base rarity")
		eq(chips["rarity.rare"], nil, "packed gear is out")
	end)

	test("OT-458 at most 4 selected; Clear all; prune", function()
		local state = Filter.new()
		eq(#state.selected, 0, "starts empty")
		for _, tagId in { "rarity.common", "material.wood", "use.material", "source.common" } do
			local ok = Filter.toggle(state, tagId)
			check(ok, `select {tagId}`)
		end
		local ok, note = Filter.toggle(state, "realm.rust_lands")
		check(not ok, "a fifth chip is refused")
		eq(note, Filter.LimitText, "with a message")
		eq(#state.selected, 4, "still 4")
		check(Filter.toggle(state, "material.wood"), "toggling a selected chip clears it")
		eq(#state.selected, 3, "3 left")
		check(not Filter.isSelected(state, "material.wood"), "Wood cleared")
		Filter.clear(state)
		eq(#state.selected, 0, "Clear all")
		Filter.toggle(state, "material.wood")
		Filter.toggle(state, "material.metal")
		Filter.prune(state, Filter.choices(registry, Filter.entries({ stash = { lumber = 1 } })))
		eq(table.concat(state.selected, ","), "material.wood", "a chip the list no longer offers drops")
	end)

	test("OT-458 OR within a family, AND across families; Realm keeps genre.all items", function()
		local state = Filter.new()
		local function shows(id: string): boolean
			return Filter.matches(registry, { id = id }, state)
		end
		check(shows("lumber") and shows("scrap_metal"), "no filter shows everything")
		Filter.toggle(state, "material.wood")
		Filter.toggle(state, "material.metal")
		check(shows("lumber") and shows("scrap_metal"), "Wood or Metal")
		check(not shows("bandage"), "neither")
		Filter.toggle(state, "rarity.uncommon")
		check(not shows("lumber"), "and Uncommon: common Wood is out")
		Filter.clear(state)
		Filter.toggle(state, "realm.rust_lands")
		check(shows("scrap_metal"), "a Rust Lands item")
		check(shows("lumber"), "a genre.all item stays under a Realm filter")
		check(registry.has("item", "lumber", "genre.all"), "lumber is genre.all")
		local other = nil
		for id in ItemDb.ById do
			if not registry.has("item", id, "genre.all") and not registry.has("item", id, "realm.rust_lands") then
				if #registry.tagsOf("item", id) > 0 then
					other = id
					break
				end
			end
		end
		check(other ~= nil and not shows(other :: any), "an item of another Realm is out")
		Filter.toggle(state, "use.consumable")
		check(shows("bandage"), "genre.all consumable under Realm and Consumable")
		check(not shows("lumber"), "AND across families")
	end)

	test("OT-458 filters change display only; saves stay byte-identical (criterion 12)", function()
		local snapshot = {
			stash = { lumber = 4, scrap_metal = 2, bandage = 3, old_coin = 5 },
			gear = { { uid = "g1", id = "crowbar", rarity = "rare" } },
			loadout = { bandage = 1 },
		}
		local before = serialize(snapshot)
		local state = Filter.new()
		eq(Filter.apply(registry, snapshot, state), snapshot, "no filter: the same snapshot")
		Filter.toggle(state, "use.material")
		local shown = Filter.apply(registry, snapshot, state)
		eq(serialize(snapshot), before, "the snapshot is unchanged")
		check(shown ~= snapshot, "a copy")
		eq(serialize(shown.stash), "{lumber=4,scrap_metal=2}", "only materials")
		eq(#shown.gear, 0, "the crowbar is gear")
		eq(shown.loadout, snapshot.loadout, "other fields pass through")
		-- the model and the chip row never save or call the server
		local model = ctx.fs.readFile(shared .. "TagFilterModel.luau")
		check(string.find(model, "require%(") == nil, "the model has no requires")
		local sheet = ctx.fs.readFile(client .. "CharacterSheet.luau")
		for _, word in { "DataStore", "FireServer", "InvokeServer", "SetAttribute", "Net%.", "TextBox" } do
			check(string.find(sheet, word) == nil, `the Character Menu has no {word}`)
		end
	end)

	test("OT-458 no internal tag reaches a client (criterion 9)", function()
		for tagId in TagData.tags do
			check(string.sub(tagId, 1, 9) ~= "internal.", `{tagId} is public`)
		end
		local all = Filter.choices(registry, Filter.entries({ stash = everything() }))
		for _, c in all do
			check(string.sub(c.tag, 1, 9) ~= "internal.", "no internal chip")
		end
		-- even a server view handed to the model never surfaces internal tags
		local server = registry.withInternal(ctx.loadModule(ctx.GAME .. "/shared/src/server/InternalTagData.luau"))
		local fake = { "internal.noncounting", "rarity.common", "material.wood" }
		eq(#Filter.details(server, fake), 2, "details skip internal tags")
		eq(table.concat(Filter.cardChips(server, fake), ","), "● Common,Wood", "cards skip internal tags")
		local sheet = ctx.fs.readFile(client .. "CharacterSheet.luau")
		check(string.find(sheet, "InternalTagData") == nil, "the client never loads internal data")
		check(string.find(sheet, "withInternal") == nil, "the client never builds the server view")
	end)

	test("OT-458 cards show at most 2 chips; details list every public tag; rarity markers", function()
		local tags = registry.tagsOf("item", "scrap_metal")
		local chips = Filter.cardChips(registry, tags)
		eq(#chips, 2, "two chips")
		eq(chips[1], "● Common", "rarity first with its marker and plain name")
		eq(chips[2], "Metal", "then the material")
		local details = Filter.details(registry, tags)
		eq(#details, #tags, "every public tag")
		eq(details[1], "Rarity: ● Common", "family and label")
		check(table.find(details, "Interchangeable: Metal") ~= nil, "swap shows in details")
		check(table.find(details, "Realm: Rust Lands") ~= nil, "realm in details")
		check(table.find(details, "Genre: Western") ~= nil, "genre in details")
		for id, label in
			{ common = "Common", uncommon = "Uncommon", rare = "Rare", epic = "Epic", legendary = "Legendary" }
		do
			local text = Filter.label(registry, "rarity." .. id)
			check(string.find(text, label, 1, true) ~= nil, `{id} keeps its plain name (D95)`)
			check(text ~= label, `{id} has a marker beyond colour (D280)`)
		end
		local markers = {}
		for _, m in Filter.RarityMarkers do
			check(markers[m] == nil, "markers differ")
			eq(utf8.len(m), 1, "one compact glyph per rarity")
			markers[m] = true
		end
		-- the approved markers (spec 09 section 9, D280, D365), the same as the item panels
		local approved = { common = "●", uncommon = "◆", rare = "▲", epic = "★", legendary = "⬡" }
		local ItemPanelFormat = ctx.loadModule(shared .. "ItemPanelFormat.luau")
		for id, glyph in approved do
			eq(Filter.RarityMarkers["rarity." .. id], glyph, `{id} uses the approved marker`)
			local panel = ItemPanelFormat.format(id)
			eq(string.sub(panel.text, 1, #glyph), glyph, `{id} matches the item panel marker`)
		end
		eq(#Filter.cardChips(registry, {}), 0, "no tags, no chips")
		-- every family label matches TagData
		for name, fam in TagData.families do
			eq(Filter.FamilyLabels[name], fam.label, `family {name} label`)
		end
		for _, name in Filter.Families do
			check(TagData.families[name] ~= nil, `{name} is a family`)
		end
	end)

	test("OT-458 suggestions: up to 3, selected first, then the most common", function()
		local choices = Filter.choices(registry, Filter.entries({ stash = everything() }))
		local state = Filter.new()
		local row = Filter.suggested(state, choices)
		eq(#row, 3, "three suggestions")
		check(row[1].count >= row[2].count and row[2].count >= row[3].count, "most common first")
		Filter.toggle(state, "material.wood")
		row = Filter.suggested(state, choices)
		eq(row[1].tag, "material.wood", "a selected chip stays in the row")
		eq(#row, 3, "still three")
		local few = Filter.choices(registry, Filter.entries({ stash = { lumber = 1 } }))
		check(#Filter.suggested(Filter.new(), few) <= 3, "never more than 3")
		eq(#Filter.suggested(Filter.new(), {}), 0, "nothing to suggest")
	end)

	test("OT-458 result count, paging and No matching items", function()
		local snapshot = { stash = { lumber = 4, scrap_metal = 2, bandage = 3, old_coin = 5 }, gear = {} }
		local state = Filter.new()
		local pages = Menu.build("inventory", snapshot)
		eq(Filter.resultCount(pages), 4, "four rows")
		eq(Filter.countText(4), "4 items", "count text")
		eq(Filter.countText(1), "1 item", "singular")
		local view = Filter.view(pages, 4, false)
		eq(#view, 4, "every category keeps a page without filters")
		Filter.toggle(state, "use.material")
		local shown = Menu.build("inventory", Filter.apply(registry, snapshot, state))
		eq(Filter.resultCount(shown), 2, "two materials")
		local filtered = Filter.view(shown, 4, true)
		eq(#filtered, 1, "empty categories drop while filtering")
		eq(filtered[1].name, "Materials", "the Materials page")
		Filter.clear(state)
		Filter.toggle(state, "rarity.legendary")
		local none = Filter.view(Menu.build("inventory", Filter.apply(registry, snapshot, state)), 4, true)
		eq(#none, 1, "one page")
		eq(none[1].rows[1], "No matching items.", "the empty text")
		-- re-chunking keeps category names and fits the rows that fit
		local long = { stash = {} }
		for _, id in { "old_coin", "gold_watch", "data_drive", "gemstone", "strange_idol", "gold_bar", "cassette_tape" } do
			long.stash[id] = 1
		end
		local loot = Filter.repage(Menu.build("inventory", long), 3)
		local lootPages = 0
		for _, page in loot do
			check(#page.rows <= 3, "at most 3 rows")
			if page.name == "Loot" then
				lootPages += 1
			end
		end
		eq(lootPages, 3, "7 loot rows in pages of 3")
		eq(#Filter.repage({ { name = "Gear", rows = { "—" } } }, 0), 1, "at least one row per page")
	end)

	test("OT-458 rows map back to their item tags for card chips", function()
		local seen: { [string]: string } = {}
		for id, def in ItemDb.ById do
			check(seen[def.name] == nil, `item name {def.name} is unique`)
			seen[def.name] = id
		end
		local function nameOf(id: string): string
			return ItemDb.ById[id] and ItemDb.ById[id].name or id
		end
		local snapshot = {
			stash = { lumber = 4 },
			gear = { { uid = "g1", id = "crowbar", rarity = "rare", name = "Rare Crowbar" } },
		}
		local map = Filter.rowTags(registry, snapshot, nameOf)
		local row = `{nameOf("lumber")} x4`
		eq(Filter.rowName(row), nameOf("lumber"), "the count suffix drops")
		eq(Filter.rowName("Rare Crowbar"), "Rare Crowbar", "gear rows keep their name")
		check(type(map[nameOf("lumber")]) == "table", "a stack maps to its tags")
		check(table.find(map["Rare Crowbar"], "rarity.rare") ~= nil, "gear maps with its instance rarity")
		local clash = Filter.rowTags(registry, {
			gear = {
				{ uid = "a", id = "crowbar", rarity = "rare", name = "Twin" },
				{ uid = "b", id = "crowbar", rarity = "epic", name = "Twin" },
			},
		}, nameOf)
		eq(clash.Twin, false, "a shared name with different tags shows no chips")
		-- every row the menu prints for the whole catalog maps to tags
		local pages = Menu.build("inventory", { stash = everything(), gear = {} })
		local full = Filter.rowTags(registry, { stash = everything() }, nameOf)
		for _, page in pages do
			for _, line in page.rows do
				if line ~= "—" then
					check(full[Filter.rowName(line)] ~= nil, `{line} maps to tags`)
				end
			end
		end
	end)

	test("OT-458 faction healing and battery items count as consumables (section 8.2)", function()
		local fieldUse = {}
		for id, def in ItemDb.ById do
			if def.use == "heal" or def.use == "battery" then
				table.insert(fieldUse, id)
			end
		end
		table.sort(fieldUse)
		check(#fieldUse >= 8, "the heal and battery items")
		local stash = {}
		for _, id in fieldUse do
			stash[id] = 2
		end
		local pages = Menu.build("inventory", { stash = stash, gear = {} })
		local consumables = pageNamed(pages, "Consumables")
		eq(#consumables, #fieldUse, "all of them under Consumables")
		for _, id in fieldUse do
			check(table.find(consumables, `{ItemDb.ById[id].name} x2`) ~= nil, `{id} is a consumable`)
		end
		eq(pageNamed(pages, "Loot")[1], "—", "none under Loot")
		-- everything else keeps its category
		local others = Menu.build("inventory", { stash = { old_coin = 1, lumber = 1, canned_food = 1 }, gear = {} })
		eq(pageNamed(others, "Loot")[1], `{ItemDb.ById.old_coin.name} x1`, "loot stays loot")
		eq(pageNamed(others, "Materials")[1], `{ItemDb.ById.lumber.name} x1`, "materials stay")
	end)

	test("OT-458 phone and controller layout (criterion 13)", function()
		local sheet = ctx.fs.readFile(client .. "CharacterSheet.luau")
		-- 44 px targets: every chip, card and button is at least touch tall
		local UiTheme = ctx.loadModule(shared .. "UiTheme.luau")
		local touch = UiTheme.Touch
		check(touch >= 44, "touch targets are at least 44 px")
		check(string.find(sheet, "UDim2.new(1 / 3, -4, 1, 0)", 1, true) ~= nil, "row chips fill the touch-tall row")
		check(
			string.find(sheet, 'Ui.button(body, "", UDim2.new(1, 0, 0, fit.cardHeight)', 1, true) ~= nil,
			"cards use the layout height"
		)
		for _, minText in { 0, 18 } do
			check(Filter.layout(356, minText, touch).cardHeight >= touch, "cards are at least touch tall")
		end
		-- at 1024 x 473 the panel is min(460, 473 - 16) tall; the two filter rows leave room for cards
		local contentTop = 2 * touch + 6
		local function rowsAt(panelHeight: number, minText: number): number
			local listHeight = panelHeight - (contentTop + 12 + 2 * (touch + 4)) - touch - 6
			local cardHeight = Filter.layout(356, minText, touch).cardHeight
			return math.floor((listHeight + 4) / (cardHeight + 4))
		end
		check(rowsAt(math.min(460, 473 - 16), 0) >= 3, `at least 3 cards fit at 1024 x 473 ({rowsAt(457, 0)})`)
		check(rowsAt(460, 18) >= 3, `at least 3 cards fit on a TV panel ({rowsAt(460, 18)})`)
		-- controller: B leaves More filters (a Nav entry over the list), focus returns to the button
		check(string.find(sheet, 'Nav.open("character_filters"', 1, true) ~= nil, "More filters is a Nav entry")
		check(string.find(sheet, 'Nav.open("character_details"', 1, true) ~= nil, "details is a Nav entry")
		check(
			string.find(sheet, "focus(firstResult or clearButton)", 1, true) ~= nil,
			"lost focus goes to a result or Clear all"
		)
		-- no new bindings: the only bound action is still the LB / RB tab switch
		local binds = 0
		for _ in string.gmatch(sheet, "BindAction") do
			binds += 1
		end
		eq(binds, 1, "one bound action: the tab switch")
		check(string.find(sheet, "EX_CharacterTabs", 1, true) ~= nil, "LB and RB still switch tabs")
		check(string.find(sheet, "TextWrapped = true", 1, true) ~= nil, "larger text wraps")
		-- selection is a check mark and an outline, not colour alone
		check(string.find(sheet, "TagFilter.Check ..", 1, true) ~= nil, "check mark")
		check(string.find(sheet, '"ChipOutline"', 1, true) ~= nil, "outline")
		eq(Filter.Check, "✓ ", "the check mark")
	end)

	test("OT-458 every caption fits its box at the real panel widths (Bible 9: never clipped)", function()
		local UiTheme = ctx.loadModule(shared .. "UiTheme.luau")
		local InputMode = ctx.loadModule(shared .. "InputMode.luau")
		local touch = UiTheme.Touch
		local pad = 2 * UiTheme.Components.PanelPadding
		-- the estimate is conservative: "Uncommon" at 11 px is about 66 px
		local uncommon = Filter.textWidth("Uncommon", 11)
		check(uncommon >= 64 and uncommon <= 70, `width estimate ({uncommon})`)
		check(Filter.fits("Precious Metal", 80, 44, 11), "wraps onto a second line")
		check(not Filter.fits("Precious Metal", 40, 44, 11), "a word wider than the box does not fit")
		check(not Filter.fits("one two three four five", 60, 30, 18), "too many lines do not fit")
		-- the panels: phone at 1024 x 473 (right- and left-handed) and the 500 px TV dock
		local panels: { { name: string, width: number, minText: number } } = {}
		for _, left in { false, true } do
			local rect = InputMode.panelRect({}, 1024, 473, "touch", 1, left)
			table.insert(
				panels,
				{ name = `phone{if left then " left-handed" else ""}`, width = rect.w - pad, minText = 0 }
			)
		end
		table.insert(panels, { name = "Xbox", width = 500 - pad, minText = InputMode.minText(true) })
		table.insert(panels, { name = "PC", width = 500 - pad, minText = InputMode.minText(false) })
		check(panels[1].width >= 300, `the phone panel is usable ({panels[1].width})`)
		eq(panels[3].minText, 18, "the console text floor")
		local choices = Filter.choices(registry, Filter.entries({ stash = everything() }))
		check(#choices > 20, "every chip the catalog can offer")
		local all = {}
		for _, c in choices do
			table.insert(all, c.tag)
		end
		for _, panel in panels do
			local L = Filter.layout(panel.width, panel.minText, touch)
			local size = L.textSize
			local w = panel.width
			local function fits(text: string, bw: number, bh: number, what: string)
				check(
					Filter.fits(text, bw, bh, size),
					`{panel.name}: "{text}" fits {what} ({math.floor(bw)} x {bh} at {size} px)`
				)
			end
			-- row 1 controls
			local c = L.controls
			eq(c.all + c.more + c.count + c.clear, 1, "the controls fill the row")
			fits(Filter.Check .. Filter.AllText, c.all * w - 4, touch, "All")
			fits(Filter.MoreText, c.more * w - 4, touch, "More filters")
			fits(Filter.countText(999), c.count * w - 4, touch, "the count")
			fits(Filter.ClearText, c.clear * w - 2, touch, "Clear all")
			-- every chip, selected, in the suggested row and in More filters
			for _, choice in choices do
				fits(Filter.Check .. choice.label, L.chipBox.w, L.chipBox.h, "a suggested chip")
				fits(Filter.Check .. choice.label, L.moreBox.w, L.moreBox.h, "a More filters chip")
			end
			-- every card chip on one line, and every item name on its card line
			check(L.cardChipBox.h >= size * Filter.LineEm, `{panel.name}: the card strip holds a line`)
			for _, tagId in all do
				fits(Filter.label(registry, tagId), L.cardChipBox.w, L.cardChipBox.h, "a card chip")
			end
			for _, def in ItemDb.ById do
				fits(`{def.name} x999`, w - 16, L.nameHeight, "a card name")
			end
			-- messages
			fits(Filter.LimitText, w - touch - 8, touch, "the heading")
			fits(Filter.EmptyText, w, touch, "the list")
		end
	end)
end
