-- Tests: tag registry item, gear and build assignments (spec 01, registry T2).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local shared = ctx.GAME .. "/shared/src/shared/"
	local serverDir = ctx.GAME .. "/shared/src/server/"

	local TagRegistry = ctx.loadModule(shared .. "TagRegistry.luau")
	local InternalTagData = ctx.loadModule(serverDir .. "InternalTagData.luau")
	local function freshData(): any
		return ctx.loadModule(shared .. "TagData.luau")
	end
	local function loadWith(path: string, deps: { [string]: any }): any
		local names: { [string]: string } = {}
		for name in deps do
			names[name] = name
		end
		return ctx.loadModule(path, {
			script = { Parent = names },
			require = function(name: string): any
				return deps[name] or error(`unexpected require {tostring(name)}`)
			end,
		})
	end

	-- The real catalogs, keyed as spec 01 section 3.1 says.
	local GearSlots =
		loadWith(shared .. "GearSlots.luau", { GearAffixes = ctx.loadModule(shared .. "GearAffixes.luau") })
	local BaseRules = loadWith(shared .. "BaseRules.luau", { PlotState = ctx.loadModule(shared .. "PlotState.luau") })
	local gearBases: { [string]: any } = {}
	for _, bases in GearSlots.Bases do
		for _, base in bases do
			gearBases[base.id] = base
		end
	end
	local builds: { [string]: any } = {}
	for _, upgrade in BaseRules.Upgrades do
		builds[`{upgrade.action}:{upgrade.id}`] = upgrade
	end
	local function catalogs(): any
		return { item = ctx.ItemDb.ById, gear = gearBases, build = builds }
	end
	local function count(map: { [string]: any }): number
		local n = 0
		for _ in map do
			n += 1
		end
		return n
	end
	local function joined(list: { string }): string
		return table.concat(list, ",")
	end
	-- genre.* and realm.* are derived from each item's genres (covered by the OT-454 adapter
	-- parity test); these assertions are about the use, material, swap, source and rarity tags.
	local function withoutGenre(list: { string }): string
		local out = {}
		for _, tagId in list do
			if string.sub(tagId, 1, 6) ~= "genre." and string.sub(tagId, 1, 6) ~= "realm." then
				table.insert(out, tagId)
			end
		end
		return table.concat(out, ",")
	end

	local data = freshData()
	local registry = TagRegistry.build(data, catalogs())

	test("OT-455 tags: every item, gear base and build has an entry and resolves to valid tags", function()
		eq(count(ctx.ItemDb.ById), 99, "99 items")
		eq(count(gearBases), 9, "9 gear bases")
		eq(count(builds), 10, "10 builds")
		local problems =
			TagRegistry.validate(freshData(), catalogs(), { internalData = InternalTagData, checkCoverage = true })
		eq(joined(problems), "", "no validation or coverage problems")
		for _, typeName in { "item", "gear", "build" } do
			local catalog = catalogs()[typeName]
			eq(count(data.assign[typeName]), count(catalog), `one entry per {typeName}`)
			for id in catalog do
				local tags = registry.tagsOf(typeName, id)
				check(#tags <= 12, `{typeName} {id} has at most 12 tags`)
				if typeName ~= "build" then
					check(#tags >= 1, `{typeName} {id} has at least one tag`)
				end
				for _, tagId in tags do
					local def = registry.get(tagId)
					check(def ~= nil and def.status == "active", `{typeName} {id}: {tagId} is an active tag`)
					check(def ~= nil and table.find(def.types, typeName) ~= nil, `{tagId} is allowed on {typeName}`)
				end
			end
		end
		-- coverage fails when an entry is missing
		local missing = freshData()
		missing.assign.item.lumber = nil
		missing.assign.gear.rift_edge = nil
		missing.assign.build["pedestal:6"] = nil
		local found = joined(TagRegistry.validate(missing, catalogs(), { checkCoverage = true }))
		check(string.find(found, "coverage: item lumber has no entry", 1, true) ~= nil, "a missing item fails")
		check(string.find(found, "coverage: gear rift_edge has no entry", 1, true) ~= nil, "a missing gear base fails")
		check(string.find(found, "coverage: build pedestal:6 has no entry", 1, true) ~= nil, "a missing build fails")
	end)

	test("OT-455 tags: the section 3.2 materials and essences", function()
		local materials = {
			lumber = "wood",
			scrap_metal = "metal",
			precious_metal = "precious_metal",
			cloth = "cloth",
			leather = "leather",
			plastic = "plastic",
			glass = "glass",
			rubber = "rubber",
			paper = "paper",
			wire = "wire",
			electronics = "electronics",
			mech_parts = "mechanical",
			chemicals = "chemical",
			duct_tape = "adhesive",
		}
		for id, name in materials do
			local rarity = ctx.ItemDb.ById[id].rarity
			local expected = { `material.{name}`, `rarity.{rarity}`, "source.common", `swap.{name}`, "use.material" }
			table.sort(expected)
			eq(withoutGenre(registry.tagsOf("item", id)), joined(expected), `{id} tags`)
		end
		check(not registry.has("item", "precious_metal", "material.metal"), "precious metal is not metal")
		check(not registry.has("item", "scrap_metal", "material.precious_metal"), "scrap is not precious metal")
		check(registry.has("item", "wire", "material.wire"), "wire is wire")
		check(not registry.has("item", "wire", "material.electronics"), "wire is not electronics")
		for _, id in { "essence_lantern_ash", "essence_brass", "essence_cell", "essence_putty", "essence_rune_dust" } do
			eq(
				withoutGenre(registry.tagsOf("item", id)),
				"rarity.uncommon,source.realm,swap.essence,use.essence",
				`{id} is a Realm essence`
			)
		end
		-- loot that salvages into a material stays loot
		check(registry.has("item", "bramble_knot", "use.loot"), "bramble_knot stays loot")
		check(not registry.has("item", "bramble_knot", "use.material"), "bramble_knot is not a material")
	end)

	test("OT-455 tags: section 3.3 use tags, gear bases and builds", function()
		for id, entry in ctx.ItemDb.ById do
			local expected
			if entry.category == "weapon" then
				expected = "use.gear"
			elseif
				entry.category == "consumable"
				or entry.category == "supply"
				or entry.use == "heal"
				or entry.use == "battery"
				or entry.use == "stamina"
			then
				expected = "use.consumable"
			elseif string.sub(id, 1, 8) == "essence_" then
				expected = "use.essence"
			elseif entry.category == "component" then
				expected = "use.material"
			elseif entry.category == "quest" then
				expected = "use.quest"
			else
				expected = "use.loot"
			end
			local uses = {}
			for _, tagId in registry.tagsOf("item", id) do
				if string.sub(tagId, 1, 4) == "use." then
					table.insert(uses, tagId)
				end
			end
			eq(joined(uses), expected, `{id} has one use tag`)
			check(registry.has("item", id, `rarity.{entry.rarity}`), `{id} has its rarity`)
		end
		eq(withoutGenre(registry.tagsOf("item", "crowbar")), "rarity.common,use.gear", "a weapon")
		check(registry.has("item", "battery", "use.consumable"), "battery is consumable")
		check(registry.has("item", "canned_food", "use.consumable"), "supply is consumable")
		check(registry.has("item", "zip_soda", "use.consumable"), "a stamina item is consumable")
		check(registry.has("item", "gold_bar", "use.loot"), "a valuable is loot")
		-- quest items: use.quest everywhere, internal.no_exchange only on the server
		check(registry.has("item", "quest_item", "use.quest"), "quest_item is a quest item")
		check(not registry.has("item", "quest_item", "internal.no_exchange"), "the shared view has no internal tag")
		local serverView = registry.withInternal(InternalTagData)
		check(serverView.has("item", "quest_item", "internal.no_exchange"), "the server view keeps it off the exchange")
		check(not serverView.has("item", "lumber", "internal.no_exchange"), "materials can be exchanged")
		for id in gearBases do
			eq(joined(registry.tagsOf("gear", id)), "use.gear", `gear base {id}`)
		end
		eq(joined(registry.tagsOf("build", "station:stash")), "station.storage", "the Stash stores")
		eq(joined(registry.tagsOf("build", "station:craft")), "station.crafting", "the Craft station crafts")
		for i = 1, 6 do
			eq(joined(registry.tagsOf("build", `pedestal:{i}`)), "station.display", `pedestal {i} displays`)
		end
		eq(#registry.tagsOf("build", "pocket:2"), 0, "pocket 2 is registered with no station tag")
		eq(#registry.tagsOf("build", "pocket:3"), 0, "pocket 3 is registered with no station tag")
		check(
			data.assign.build["pocket:2"] ~= nil and data.assign.build["pocket:3"] ~= nil,
			"both pockets have entries"
		)
		eq(
			joined(registry.select({ type = "build", all = { "station.display" } })),
			"pedestal:1,pedestal:2,pedestal:3,pedestal:4,pedestal:5,pedestal:6",
			"the display builds"
		)
	end)

	test("OT-455 tags: swap lines accept only their interchangeable group", function()
		local metalLine = { type = "item", all = { "swap.metal" } }
		check(registry.matches("item", "scrap_metal", metalLine), "a swap.metal line accepts scrap_metal")
		check(not registry.matches("item", "precious_metal", metalLine), "and rejects precious_metal")
		eq(joined(registry.select(metalLine)), "scrap_metal", "scrap_metal is the only metal today")
		eq(joined(registry.select({ type = "item", all = { "swap.precious_metal" } })), "precious_metal", "precious")
		-- a wooden item that is not interchangeable cannot pay a general Wood line
		local withPlank = freshData()
		withPlank.assign.item.test_plank = { tags = { "material.wood", "source.common" } }
		local items = table.clone(ctx.ItemDb.ById)
		items.test_plank = { id = "test_plank", category = "component", rarity = "common", value = 6 }
		local planks = TagRegistry.build(withPlank, { item = items, gear = gearBases, build = builds })
		local woodLine = { type = "item", all = { "swap.wood" } }
		check(planks.has("item", "test_plank", "material.wood"), "the test plank is wood")
		check(not planks.matches("item", "test_plank", woodLine), "a swap.wood line rejects it")
		check(planks.matches("item", "lumber", woodLine), "a swap.wood line accepts lumber")
		eq(joined(planks.select(woodLine)), "lumber", "only lumber pays a Wood line")
		-- a swap.essence line accepts each of the five essences, and nothing else
		local essenceLine = { type = "item", all = { "swap.essence" } }
		for _, id in { "essence_lantern_ash", "essence_brass", "essence_cell", "essence_putty", "essence_rune_dust" } do
			check(registry.matches("item", id, essenceLine), `a swap.essence line accepts {id}`)
		end
		eq(
			joined(registry.select(essenceLine)),
			"essence_brass,essence_cell,essence_lantern_ash,essence_putty,essence_rune_dust",
			"exactly the five essences"
		)
		-- breaching section 3.2 fails validation
		local breach = freshData()
		breach.assign.item.precious_metal = { tags = { "material.precious_metal", "swap.metal", "source.common" } }
		local found = joined(TagRegistry.validate(breach, catalogs(), { checkCoverage = true }))
		check(
			string.find(found, "swaps: item precious_metal has swap.metal without material.metal", 1, true) ~= nil,
			"breach"
		)
	end)

	test("OT-455 tags: no gameplay or save change", function()
		-- assignments are pure data: TagData still has no requires, and nothing saved reads it
		local src = ctx.fs.readFile(shared .. "TagData.luau")
		check(string.find(src, "require(", 1, true) == nil, "TagData has no requires")
		for _, path in { shared .. "Stash.luau", serverDir .. "ProfileStore.luau", shared .. "ItemDb.luau" } do
			local ok, body = pcall(ctx.fs.readFile, path)
			if ok then
				check(string.find(body, "TagData", 1, true) == nil, `{path} does not read TagData`)
				check(string.find(body, "TagRegistry", 1, true) == nil, `{path} does not read TagRegistry`)
			end
		end
		-- every live consumer is still off, so no cost, drop, price or UI reads these tags yet
		for name, consumer in data.consumers do
			eq(consumer.live, false, `consumer {name} is not live`)
		end
		-- the internal tag lives only in the server module
		check(string.find(src, "internal.no_exchange", 1, true) == nil, "no internal tag in shared data")
	end)

	test("OT-455 tags: a supplied catalog limits the index and missing content still fails validation", function()
		local d = freshData()
		local c = catalogs()
		c.item = table.clone(c.item)
		c.item.quest_item = nil
		local limited = TagRegistry.build(d, { item = c.item })
		local selected = limited.select({ type = "item", everything = true })
		eq(#selected, 98, "only supplied catalog items are selected")
		eq(joined(limited.tagsOf("item", "quest_item")), "", "missing content has no tags")
		local serverView = limited.withInternal(InternalTagData)
		check(
			not serverView.has("item", "quest_item", "internal.no_exchange"),
			"server view also excludes missing content"
		)
		local found = joined(TagRegistry.validate(d, c, { internalData = InternalTagData }))
		check(
			string.find(found, "references: assignment to missing item quest_item", 1, true) ~= nil,
			"missing content is still a validation problem"
		)
		eq(
			#limited.select({ type = "build", everything = true }),
			10,
			"an unsupplied type still indexes its assignments"
		)
		local empty = TagRegistry.build(d, { item = {} })
		eq(#empty.select({ type = "item", everything = true }), 0, "an empty supplied catalog indexes nothing")
		local unsupplied = TagRegistry.build(d, nil)
		eq(#unsupplied.select({ type = "item", everything = true }), 99, "no catalogs indexes every assignment")
	end)
end
