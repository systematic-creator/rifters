-- Tests: tag registry core and validation (spec 01, registry T1).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local shared = ctx.GAME .. "/shared/src/shared/"
	local serverDir = ctx.GAME .. "/shared/src/server/"

	local function freshData(): any
		return ctx.loadModule(shared .. "TagData.luau")
	end
	local TagRegistry = ctx.loadModule(shared .. "TagRegistry.luau")
	local InternalTagData = ctx.loadModule(serverDir .. "InternalTagData.luau")
	local GenreTags = ctx.loadModule(shared .. "GenreTags.luau")

	local function joined(list: { string }): string
		return table.concat(list, ",")
	end
	local function hasProblem(problems: { string }, needle: string): boolean
		for _, problem in problems do
			if string.find(problem, needle, 1, true) then
				return true
			end
		end
		return false
	end

	test("tag registry: all 94 ids exist with spec family, visibility and lifecycle", function()
		local data = freshData()
		local publicCount, active, planned = 0, 0, 0
		local plannedIds: { string } = {}
		for id, def in data.tags do
			publicCount += 1
			check(string.sub(id, 1, 9) ~= "internal.", `shared tag is public: {id}`)
			check(data.families[string.match(id, "^[^.]+")] ~= nil, `family exists for {id}`)
			if def.status == "active" then
				active += 1
			elseif def.status == "planned" then
				planned += 1
				table.insert(plannedIds, id)
			else
				check(false, `unexpected status for {id}`)
			end
			check(#def.label >= 1 and #def.label <= 20, `label length {id}`)
			check(#def.description >= 1 and #def.description <= 80, `description length {id}`)
		end
		eq(publicCount, 92, "92 public tags in shared data")
		eq(active, 82, "82 public active tags")
		eq(planned, 10, "10 planned tags")
		table.sort(plannedIds)
		eq(
			joined(plannedIds),
			"material.stone,quest.guide,quest.main,source.boss,source.mob,source.region,swap.stone,tier.quest_boss,use.decor,use.trophy",
			"planned ids"
		)
		local internalCount = 0
		for id, def in InternalTagData.tags do
			internalCount += 1
			check(string.sub(id, 1, 9) == "internal.", `internal id: {id}`)
			eq(def.status, "active", `internal active: {id}`)
		end
		eq(internalCount, 2, "2 internal tags")
		eq(publicCount + internalCount, 94, "94 tags total")
		local familyCount = 0
		for _ in data.families do
			familyCount += 1
		end
		eq(familyCount, 12, "12 public families")
		local consumerCount = 0
		for _ in data.consumers do
			consumerCount += 1
		end
		eq(consumerCount, 10, "10 declared consumers")
		eq(data.realmOf.horror, "realm.lanterns_rest", "horror realm")
		eq(data.realmOf.western, "realm.rust_lands", "western realm")
		eq(data.realmOf.postapoc, "realm.rust_lands", "postapoc realm")
		eq(data.realmOf.fantasy, "realm.sundered", "fantasy realm")
		eq(data.realmOf.cartoon, "realm.wacky_world", "cartoon realm")
		eq(data.realmOf.scifi, "realm.neon_spire", "scifi realm")
		eq(data.realmOf.cyberpunk, "realm.neon_spire", "cyberpunk realm")
		eq(data.regionGenre.rust_junction, "postapoc", "rust_junction genre")
		eq(data.regionGenre.dust_creek, "western", "dust_creek genre")
	end)

	test("tag registry: ledger lists every issued id once, sorted", function()
		local raw = ctx.fs.readFile(ctx.GAME .. "/tests/fixtures/tag_ledger.txt")
		local lines: { string } = {}
		local seen: { [string]: boolean } = {}
		for line in string.gmatch(raw, "[^\n]+") do
			check(not seen[line], `ledger duplicate {line}`)
			seen[line] = true
			table.insert(lines, line)
		end
		eq(#lines, 94, "94 ledger lines")
		local sorted = table.clone(lines)
		table.sort(sorted)
		eq(joined(lines), joined(sorted), "ledger is sorted")
		local data = freshData()
		for id in data.tags do
			check(seen[id], `ledger has {id}`)
		end
		for id in InternalTagData.tags do
			check(seen[id], `ledger has {id}`)
		end
	end)

	test("tag registry: no internal tag in shared data or shared registry (acceptance 9)", function()
		local src = ctx.fs.readFile(shared .. "TagData.luau")
		check(string.find(src, "internal%.") == nil, "TagData source has no internal tag id")
		local data = freshData()
		local registry = TagRegistry.build(data, nil)
		eq(registry.get("internal.noncounting"), nil, "shared registry has no internal tag")
		eq(registry.get("internal.no_exchange"), nil, "shared registry has no exchange tag")
		local ok = registry.validateQuery({ type = "enemy", all = { "internal.noncounting" } })
		check(not ok, "shared query with an internal tag is invalid")
	end)

	test("tag registry: real data and internal data validate clean before assignments", function()
		local problems = TagRegistry.validate(freshData(), nil, { internalData = InternalTagData })
		eq(joined(problems), "", "no validation problems")
	end)

	test("tag registry: derivation, authored tags and effective order", function()
		local data = freshData()
		data.assign.item.lumber = { tags = { "material.wood", "swap.wood", "source.common" } }
		local catalogs = {
			item = {
				lumber = { category = "component", rarity = "common", genres = { "all" }, value = 6 },
			},
		}
		local registry = TagRegistry.build(data, catalogs)
		local tags = registry.tagsOf("item", "lumber")
		eq(
			joined(tags),
			"genre.all,material.wood,rarity.common,source.common,swap.wood,use.material",
			"lumber effective tags sorted"
		)
		check(table.isfrozen(tags), "tagsOf result is frozen")
		check(registry.has("item", "lumber", "swap.wood"), "has swap.wood")
		check(not registry.has("item", "lumber", "swap.metal"), "does not have swap.metal")
		eq(registry.get("material.wood").label, "Wood", "get returns the definition")
		eq(registry.get("material.nope"), nil, "get unknown is nil")
		eq(joined(registry.tagsOf("item", "missing")), "", "unknown content has no tags")
	end)

	test("tag registry: use, quest, tier and realm derivation", function()
		local data = freshData()
		data.assign.enemy.bride = { tags = { "creature.spirit", "creature.undead" } }
		local catalogs = {
			item = {
				sword = { category = "weapon", rarity = "rare", genres = { "fantasy" } },
				meal = { category = "supply", rarity = "common", genres = { "all" } },
			},
			enemy = { bride = { tier = "elite", genres = { "horror" } } },
			quest = { q1 = { tier = "daily", kind = "eliminate", genre = "western" } },
		}
		local registry = TagRegistry.build(data, catalogs)
		check(registry.has("item", "sword", "use.gear"), "weapon is gear")
		check(registry.has("item", "sword", "realm.sundered"), "fantasy maps to Sundered Realm")
		check(registry.has("item", "meal", "use.consumable"), "supply is consumable")
		check(registry.has("enemy", "bride", "tier.elite"), "boss tier field derives")
		check(registry.has("enemy", "bride", "realm.lanterns_rest"), "horror maps to Lantern's Rest")
		check(registry.has("enemy", "bride", "creature.undead"), "authored undead kept (acceptance 7 shape)")
		check(registry.has("quest", "q1", "quest.daily"), "quest tier derives")
		check(registry.has("quest", "q1", "quest.fight"), "quest kind derives")
		check(registry.has("quest", "q1", "realm.rust_lands"), "quest genre maps to Rust Lands")
	end)

	test("tag registry: queries match nothing when invalid or empty and are deterministic (acceptance 6)", function()
		local data = freshData()
		data.assign.item.lumber = { tags = { "material.wood", "swap.wood", "source.common" } }
		data.assign.item.scrap_metal = { tags = { "material.metal", "swap.metal", "source.common" } }
		data.assign.item.precious_metal =
			{ tags = { "material.precious_metal", "swap.precious_metal", "source.common" } }
		data.assign.item.plain_wood = { tags = { "material.wood", "source.common" } }
		local catalogs = {
			item = {
				lumber = { category = "component", rarity = "common", genres = { "all" }, value = 6 },
				scrap_metal = { category = "component", rarity = "common", genres = { "all" }, value = 8 },
				precious_metal = { category = "component", rarity = "uncommon", genres = { "all" }, value = 40 },
				plain_wood = { category = "component", rarity = "common", genres = { "all" }, value = 6 },
			},
		}
		local registry = TagRegistry.build(data, catalogs)
		eq(joined(registry.select({ type = "item", all = { "swap.wood" } })), "lumber", "swap.wood accepts lumber only")
		eq(
			joined(registry.select({ type = "item", all = { "swap.metal" } })),
			"scrap_metal",
			"swap.metal accepts scrap and rejects precious metal (acceptance 3 shape)"
		)
		check(
			not registry.matches("item", "plain_wood", { type = "item", all = { "swap.wood" } }),
			"material alone never pays"
		)
		check(
			registry.matches(
				"item",
				"lumber",
				{ type = "item", all = { "use.material" }, any = { "swap.wood", "swap.metal" } }
			),
			"all plus any"
		)
		check(
			not registry.matches("item", "lumber", { type = "item", all = { "use.material" }, none = { "swap.wood" } }),
			"none excludes"
		)
		for _, bad in
			{
				{ type = "item" },
				{ type = "item", all = {} },
				{ type = "item", all = { "material.nope" } },
				{ type = "item", all = { "material.stone" } },
				{ type = "item", all = { "creature.undead" } },
				{ type = "nope", all = { "use.material" } },
			}
		do
			local ok = registry.validateQuery(bad)
			check(not ok, "invalid query rejected")
			eq(joined(registry.select(bad)), "", "invalid query selects nothing")
			check(not registry.matches("item", "lumber", bad), "invalid query matches nothing")
		end
		eq(
			joined(registry.select({ type = "item", everything = true })),
			"lumber,plain_wood,precious_metal,scrap_metal",
			"everything selects the whole type in id order"
		)
		local again = TagRegistry.build(data, catalogs)
		eq(
			joined(again.select({ type = "item", everything = true })),
			joined(registry.select({ type = "item", everything = true })),
			"results are identical across builds"
		)
	end)

	test("tag registry: swap.essence accepts an authored essence and instance rarity replaces", function()
		local data = freshData()
		data.assign.item.essence_rune_dust = { tags = { "use.essence", "swap.essence", "source.realm" } }
		local catalogs = {
			item = {
				essence_rune_dust = { category = "component", rarity = "uncommon", genres = { "fantasy" }, value = 45 },
				sword = { category = "weapon", rarity = "common", genres = { "all" } },
			},
		}
		local registry = TagRegistry.build(data, catalogs)
		check(
			registry.matches("item", "essence_rune_dust", { type = "item", all = { "swap.essence" } }),
			"essence pays"
		)
		check(
			not registry.has("item", "essence_rune_dust", "use.material"),
			"authored essence use wins over derivation"
		)
		local inst = registry.forInstance("item", "sword", "epic")
		check(table.find(inst, "rarity.epic") ~= nil, "instance rarity applied")
		check(table.find(inst, "rarity.common") == nil, "definition rarity replaced")
		eq(
			joined(registry.forInstance("item", "sword", "bogus")),
			joined(registry.tagsOf("item", "sword")),
			"bad rarity keeps base"
		)
	end)

	test("tag registry: recipe inheritance is one step, material and rarity only", function()
		local data = freshData()
		data.assign.item.lumber = { tags = { "material.wood", "swap.wood", "source.common" } }
		local catalogs = {
			item = { lumber = { category = "component", rarity = "common", genres = { "all" }, value = 6 } },
			recipe = {
				crate = { output = { type = "item", id = "lumber" } },
				crate2 = { output = { type = "recipe", id = "crate" } },
			},
		}
		local registry = TagRegistry.build(data, catalogs)
		local tags = registry.tagsOf("recipe", "crate")
		check(table.find(tags, "material.wood") ~= nil, "recipe inherits material")
		check(table.find(tags, "rarity.common") ~= nil, "recipe inherits rarity")
		check(table.find(tags, "swap.wood") == nil, "recipe does not inherit swap")
		check(table.find(tags, "source.common") == nil, "recipe does not inherit source")
		eq(joined(registry.tagsOf("recipe", "crate2")), "", "a recipe is never an inheritance source")
	end)

	test("tag registry: genre adapter keeps legacy meaning and GenreTags parity (acceptance 11)", function()
		eq(joined(TagRegistry.fromLegacyGenres({})), "genre.all", "omitted genres are universal")
		eq(joined(TagRegistry.fromLegacyGenres({ genre = "horror" })), "genre.horror", "singular genre")
		eq(
			joined(TagRegistry.fromLegacyGenres({ genres = { "western", "postapoc" } })),
			"genre.postapoc,genre.western",
			"genre list sorted"
		)
		local data = freshData()
		local registry = TagRegistry.build(data, { item = ctx.ItemDb.ById })
		for id, entry in ctx.ItemDb.ById do
			local legacy = registry.toLegacyGenres("item", id)
			check(legacy ~= nil, `legacy genres for {id}`)
			local expected = table.clone(GenreTags.tags(entry))
			table.sort(expected)
			eq(joined(legacy :: { string }), joined(expected), `adapter parity for {id}`)
		end
		local sciData = freshData()
		local sci = TagRegistry.build(sciData, {
			item = { cell = { category = "component", rarity = "common", genres = { "scifi" } } },
		})
		eq(sci.toLegacyGenres("item", "cell"), nil, "scifi cannot be expressed by the legacy module")
		eq(sci.toLegacyGenres("item", "missing"), nil, "unknown content has no legacy genres")
		check(GenreTags.matches({ genres = { "horror" } }, { "horror" }), "GenreTags still works unedited")
	end)

	test("tag registry: withInternal merges server tags without touching the shared view", function()
		local catalogs = { enemy = { training_dummy = { tier = "mob" } } }
		local registry = TagRegistry.build(freshData(), catalogs)
		check(not registry.has("enemy", "training_dummy", "internal.noncounting"), "shared view excludes internal")
		check(registry.has("enemy", "training_dummy", "tier.mob"), "shared view still derives tier")
		local serverView = registry.withInternal(InternalTagData)
		check(serverView.has("enemy", "training_dummy", "internal.noncounting"), "server view has noncounting")
		eq(serverView.get("internal.no_exchange").label, "No Exchange", "server view serves internal definitions")
		local ok = serverView.validateQuery({ type = "enemy", all = { "internal.noncounting" } })
		check(ok, "server queries may use internal tags")
		check(not registry.has("enemy", "training_dummy", "internal.noncounting"), "original view is unchanged")
	end)

	test("tag registry: validation catches format, references, structure, swaps and undead", function()
		local function problemsFor(mutate: (any) -> (), catalogs: any): { string }
			local data = freshData()
			mutate(data)
			return TagRegistry.validate(data, catalogs, { internalData = InternalTagData })
		end
		check(
			hasProblem(
				problemsFor(function(d)
					d.tags["material.wood"].label = "Metal"
				end, nil),
				"duplicate label"
			),
			"duplicate label within a family"
		)
		check(
			hasProblem(
				problemsFor(function(d)
					d.tags["Bad Tag"] = {
						label = "Bad",
						description = "Bad.",
						types = { "item" },
						consumers = { "crafting_cost" },
						status = "active",
					}
				end, nil),
				"bad tag id"
			),
			"bad id format"
		)
		check(
			hasProblem(
				problemsFor(function(d)
					d.assign.item.lumber = { tags = { "material.stone" } }
				end, nil),
				"planned tag"
			),
			"planned tag in an assignment"
		)
		check(
			hasProblem(
				problemsFor(
					function(d)
						d.assign.item.lumber =
							{ tags = { "material.wood", "swap.wood", "source.common", "rarity.common" } }
					end,
					{ item = { lumber = { category = "component", rarity = "common", genres = { "all" }, value = 6 } } }
				),
				"also authored"
			),
			"authored derived tag"
		)
		check(
			hasProblem(
				problemsFor(function(d)
					d.assign.item.odd = { tags = { "material.metal", "swap.wood", "source.common" } }
				end, {
					item = { odd = { category = "component", rarity = "common", genres = { "all" }, value = 6 } },
				}),
				"swap.wood without"
			),
			"swap must match material"
		)
		check(
			hasProblem(
				problemsFor(function(d)
					d.assign.enemy.wisp = { tags = { "creature.spirit" } }
				end, { enemy = { wisp = { tier = "mob", genres = { "horror" } } } }),
				"horror spirit without"
			),
			"horror spirit needs undead"
		)
		check(
			hasProblem(
				problemsFor(function(d)
					d.assign.item.lumber = { tags = { "internal.no_exchange" } }
				end, nil),
				"privacy"
			),
			"internal tag in shared assignment"
		)
		check(
			hasProblem(
				problemsFor(function(d)
					d.assign.item.ghost = { tags = { "material.wood" } }
				end, { item = {} }),
				"missing item"
			),
			"assignment to missing content"
		)
	end)
end
