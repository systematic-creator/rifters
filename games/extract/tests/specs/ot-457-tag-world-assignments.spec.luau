-- Tests: OT-457 tag registry T4, enemy, region, Realm, faction, class, contract and skill
-- assignments, plus the regional preference, prestige target and defeat goal validators
-- (spec 01 sections 3.4 to 3.6 and 6.2 to 6.4).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local fs = ctx.fs
	local luau = require("@lune/luau")
	local shared = ctx.GAME .. "/shared/src/shared/"
	local serverDir = ctx.GAME .. "/shared/src/server/"

	local TagRegistry = ctx.loadModule(shared .. "TagRegistry.luau")
	local InternalTagData = ctx.loadModule(serverDir .. "InternalTagData.luau")
	local function freshData(): any
		return ctx.loadModule(shared .. "TagData.luau")
	end
	local toolPath = ctx.GAME .. "/tools/tag_check.luau"
	local Check = luau.load(fs.readFile(toolPath), { debugName = toolPath })("module")
	local catalogs = Check.catalogs()
	local data = freshData()
	local registry = TagRegistry.build(data, catalogs)
	local server = registry.withInternal(InternalTagData)

	local function joined(list: { string }): string
		return table.concat(list, ",")
	end
	local function count(map: { [string]: any }): number
		local n = 0
		for _ in map do
			n += 1
		end
		return n
	end
	local function only(list: { string }, prefix: string): string
		local out = {}
		for _, tagId in list do
			if string.sub(tagId, 1, #prefix) == prefix then
				table.insert(out, tagId)
			end
		end
		return table.concat(out, ",")
	end

	test("OT-457 every enemy, region and non-test contract resolves to valid tags (criterion 2)", function()
		local problems = TagRegistry.validate(
			data,
			catalogs,
			{ internalData = InternalTagData, checkCoverage = true, checkCarriers = true }
		)
		eq(#problems, 0, `no problems: {table.concat(problems, " | ")}`)
		eq(count(catalogs.enemy), 19, "19 enemies")
		eq(count(catalogs.region), 4, "4 regions")
		local nonTest = 0
		for _, c in catalogs.quest do
			if not c.testOnly then
				nonTest += 1
			end
		end
		eq(count(data.assign.quest), nonTest, "one entry per non-test contract")
		check(nonTest >= 70, "the live contract pools are covered")
		for id, c in catalogs.quest do
			if c.testOnly then
				check(data.assign.quest[id] == nil, `test contract {id} is not assigned`)
			end
		end
		for _, typeName in { "enemy", "region", "realm", "quest", "faction", "class", "skill" } do
			for id in catalogs[typeName] do
				local list = registry.tagsOf(typeName, id)
				for _, tagId in list do
					local def = registry.get(tagId)
					check(def ~= nil and def.status == "active", `{typeName} {id}: {tagId} is active`)
					check(table.find(def.types, typeName) ~= nil, `{typeName} {id}: {tagId} is allowed`)
				end
				check(#list <= 12, `{typeName} {id}: at most 12 tags`)
			end
		end
		local problemsCli = Check.run()
		eq(#problemsCli, 0, `tag_check is clean: {table.concat(problemsCli, " | ")}`)
	end)

	test("OT-457 creatures and tiers follow section 3.5; horror spirits are undead (criterion 7)", function()
		local want: { [string]: string } = {
			phantom_bride = "creature.spirit,creature.undead|tier.elite",
			glimmer = "creature.spirit,creature.undead|tier.mob",
			shade = "creature.monster|tier.elite",
			dust_coyote = "creature.animal|tier.mob",
			thornling = "creature.plant|tier.mob",
			thornmother = "creature.plant|tier.region_boss",
			clockwork_chick = "creature.construct|tier.mob",
			killer_doll = "creature.construct|tier.elite",
			jack_in_the_box = "creature.construct|tier.elite",
			windup_mayor = "creature.construct|tier.boss",
			gremlin = "creature.monster|tier.mob",
			jelly_heckler = "creature.monster|tier.mob",
			hollowed = "creature.humanoid|tier.mob",
			prospector_husk = "creature.humanoid|tier.mob",
			butcher = "creature.humanoid|tier.elite",
			carnival_clown = "creature.humanoid|tier.elite",
			masked_slasher = "creature.humanoid|tier.region_boss",
			trapper = "creature.humanoid|tier.region_boss",
			training_dummy = "|tier.mob",
		}
		eq(count(want), 19, "the table lists 19 enemies")
		for id, expected in want do
			local list = registry.tagsOf("enemy", id)
			eq(`{only(list, "creature.")}|{only(list, "tier.")}`, expected, `{id} creature and tier`)
			check(only(list, "genre.") ~= "", `{id} has a genre`)
		end
		check(registry.has("enemy", "phantom_bride", "creature.undead"), "the Phantom Bride is undead")
		check(registry.has("enemy", "glimmer", "creature.undead"), "the Glimmer is undead (Q1 A)")
		check(not registry.has("enemy", "hollowed", "creature.undead"), "the Hollowed are not undead")
		check(not registry.has("enemy", "shade", "creature.undead"), "the Shade is not undead")
		eq(
			joined(registry.select({ type = "enemy", all = { "creature.undead" } })),
			"glimmer,phantom_bride",
			"exactly the two horror spirits"
		)
		-- the undead rule: a horror spirit without creature.undead fails validation
		local broken = freshData()
		broken.assign.enemy.glimmer = { tags = { "creature.spirit" } }
		local problems = TagRegistry.validate(broken, catalogs, {})
		local found = false
		for _, p in problems do
			found = found or string.find(p, "undead: enemy glimmer", 1, true) ~= nil
		end
		check(found, "dropping undead from the Glimmer is caught")
	end)

	test("OT-457 training_dummy is noncounting on the server only (criterion 9)", function()
		check(server.has("enemy", "training_dummy", "internal.noncounting"), "server view: noncounting")
		check(not registry.has("enemy", "training_dummy", "internal.noncounting"), "public view: no internal tag")
		eq(only(registry.tagsOf("enemy", "training_dummy"), "creature."), "", "no creature tag")
		for tagId in data.tags do
			check(string.sub(tagId, 1, 9) ~= "internal.", `{tagId}: no internal tag in shared data`)
		end
		for typeName, byType in data.assign do
			for id, entry in byType do
				for _, tagId in entry.tags do
					check(
						string.sub(tagId, 1, 9) ~= "internal.",
						`{typeName} {id}: no internal assignment in shared data`
					)
				end
			end
		end
	end)

	test("OT-457 regions, Realms, factions and classes carry genre and Realm (section 3.4)", function()
		local regions: { [string]: string } = {
			slasher_town = "genre.horror|realm.lanterns_rest",
			forest_cabin = "genre.horror|realm.lanterns_rest",
			dust_creek = "genre.western|realm.rust_lands",
			rust_junction = "genre.postapoc|realm.rust_lands",
		}
		for id, expected in regions do
			local list = registry.tagsOf("region", id)
			eq(`{only(list, "genre.")}|{only(list, "realm.")}`, expected, `region {id}`)
		end
		eq(#Check.regionGenreProblems(data), 0, "the mirror matches every map manifest")
		local wrong = freshData()
		wrong.regionGenre.rust_junction = "western"
		local problems = Check.regionGenreProblems(wrong)
		eq(#problems, 1, "a wrong mirror is caught")
		check(string.find(problems[1], "rust_junction", 1, true) ~= nil, "naming the region")
		wrong.regionGenre.ghost_town = "horror"
		eq(#Check.regionGenreProblems(wrong), 2, "a mirror for a region no map has is caught")
		local realms: { [string]: string } = {
			lanterns_rest = "genre.horror",
			rust_lands = "genre.postapoc,genre.western",
			sundered = "genre.fantasy",
			wacky_world = "genre.cartoon",
			neon_spire = "genre.cyberpunk,genre.scifi",
		}
		for id, genres in realms do
			local list = registry.tagsOf("realm", id)
			eq(only(list, "genre."), genres, `Realm {id} carries all its genres`)
			eq(only(list, "realm."), "realm." .. id, `Realm {id} carries its own tag`)
		end
		for id, faction in catalogs.faction do
			eq(only(registry.tagsOf("faction", id), "genre."), "genre." .. faction.genre, `faction {id}`)
		end
		check(registry.has("faction", "cyberpunk", "realm.neon_spire"), "the cyberpunk faction is Neon Spire")
		for id, class in catalogs.class do
			eq(only(registry.tagsOf("class", id), "genre."), "genre." .. class.genre, `class {id}`)
		end
		eq(count(catalogs.class), 8, "the 8 launch classes")
	end)

	test("OT-457 contracts and skills follow section 3.6", function()
		local tierTag = { daily = "quest.daily", weekly = "quest.weekly", line = "quest.side" }
		local kindTag = {
			eliminate = "quest.fight",
			capture = "quest.hold",
			survive = "quest.survive",
			defend = "quest.defend",
			escort = "quest.escort",
			scavenge = "quest.gather",
		}
		local factions = catalogs.faction
		for id, c in catalogs.quest do
			if c.testOnly then
				continue
			end
			local list = registry.tagsOf("quest", id)
			local quests = only(list, "quest.")
			check(string.find(quests, tierTag[c.tier], 1, true) ~= nil, `{id}: tier {c.tier}`)
			check(string.find(quests, kindTag[c.kind], 1, true) ~= nil, `{id}: kind {c.kind}`)
			check(string.find(quests, "quest.main", 1, true) == nil, `{id}: not a main quest`)
			check(string.find(quests, "quest.guide", 1, true) == nil, `{id}: not a guide quest`)
			check(c.genre ~= nil and factions[c.genre] ~= nil, `{id}: genre from its faction`)
			eq(only(list, "genre."), "genre." .. c.genre, `{id}: one genre`)
		end
		eq(
			only(registry.tagsOf("quest", "scifi_static_in_the_undercity_1"), "genre."),
			"genre.cyberpunk",
			"a cyberpunk contract in the sci-fi pool takes its faction's genre"
		)
		local roles: { [string]: string } = {
			combat = "role.combat",
			stealth = "role.stealth",
			foraging = "role.gathering",
			salvaging = "role.gathering",
			smithing = "role.crafting",
			alchemy = "role.crafting",
		}
		eq(count(catalogs.skill), 6, "every skill")
		for id, role in roles do
			eq(joined(registry.tagsOf("skill", id)), role, `skill {id}`)
		end
	end)

	test("OT-457 regional preference validator (section 6.2)", function()
		eq(count(data.regionalPreferences), 0, "no preferences until the crafting spec sets weights")
		local regions = catalogs.region
		local good = {
			forest_cabin = {
				{ query = { type = "item", all = { "swap.wood" } }, weight = 3 },
				{ query = { type = "item", any = { "swap.wood", "swap.cloth" } }, weight = 1 },
			},
		}
		local problems, pools = Check.regionalPreferences(registry, data, good, regions)
		eq(#problems, 0, `a valid pool: {table.concat(problems, " | ")}`)
		eq(#pools.forest_cabin, 2, "expanded into exact rows")
		eq(pools.forest_cabin[1].id, "cloth", "rows in ID order")
		eq(pools.forest_cabin[2].id, "lumber", "rows in ID order")
		eq(pools.forest_cabin[2].weight, 4, "weights add up per item")
		local function fails(prefs: any, needle: string)
			local p = Check.regionalPreferences(registry, data, prefs, regions)
			local hit = false
			for _, line in p do
				hit = hit or string.find(line, needle, 1, true) ~= nil
			end
			check(hit, `rejects: {needle}`)
		end
		fails({ moon_base = {} }, "unknown region")
		fails({ dust_creek = { { query = { type = "item", all = { "swap.wood" } }, weight = 0 } } }, "positive weight")
		fails(
			{ dust_creek = { { query = { type = "item", all = { "material.nothing" } }, weight = 1 } } },
			"invalid query"
		)
		fails({ dust_creek = { { query = { type = "item" }, weight = 1 } } }, "invalid query")
		fails({ dust_creek = { { query = { type = "enemy", all = { "tier.mob" } }, weight = 1 } } }, "item query")
		fails(
			{ dust_creek = { { query = { type = "item", all = { "swap.essence", "swap.wood" } }, weight = 1 } } },
			"matches no item"
		)
		fails({ dust_creek = "lumber" }, "must be a list")
		eq(#Check.regionalPreferences(registry, data, "x", regions), 1, "a non-table is rejected")
		-- place-bound materials: source.region only in its own region; source.mob never in a region pool
		local placed = freshData()
		placed.tags["source.region"].status = "active"
		placed.tags["source.mob"].status = "active"
		placed.assign.item.lumber = {
			tags = { "material.wood", "swap.wood", "source.region" },
			sourceRef = { type = "region", id = "forest_cabin" },
		}
		placed.assign.item.cloth = { tags = { "material.cloth", "swap.cloth", "source.mob" } }
		local placedRegistry = TagRegistry.build(placed, catalogs)
		local wood = { query = { type = "item", all = { "swap.wood" } }, weight = 1 }
		local cloth = { query = { type = "item", all = { "swap.cloth" } }, weight = 1 }
		eq(
			#Check.regionalPreferences(placedRegistry, placed, { forest_cabin = { wood } }, regions),
			0,
			"its own region"
		)
		eq(#Check.regionalPreferences(placedRegistry, placed, { dust_creek = { wood } }, regions), 1, "another region")
		eq(
			#Check.regionalPreferences(placedRegistry, placed, { forest_cabin = { cloth } }, regions),
			1,
			"a mob material"
		)
	end)

	test("OT-457 prestige target validator (section 6.4): no FP effect", function()
		local woodYield = { type = "item", all = { "material.wood" } }
		local gathering = { type = "skill", all = { "role.gathering" } }
		local yieldBonus = { id = "lumber_yield", effect = "material_yield", target = woodYield }
		local skillBonus = { id = "gatherer", effect = "skill_xp", target = gathering }
		eq(#Check.prestigeTarget(registry, yieldBonus), 0, "a material yield bonus")
		eq(#Check.prestigeTarget(registry, skillBonus), 0, "a skill XP bonus for gathering skills")
		eq(#Check.prestigeTarget(registry, { id = "plain_xp", effect = "xp" }), 0, "no target is fine")
		for _, effect in Check.PrestigeEffects do
			eq(#Check.prestigeTarget(registry, { id = "e", effect = effect }), 0, `{effect} is allowed`)
		end
		check(table.find(Check.PrestigeEffects, "fp") == nil, "FP is not in the list")
		eq(#Check.prestigeTarget(registry, { id = "fp_up", effect = "fp" }), 1, "an FP effect fails")
		eq(#Check.prestigeTarget(registry, { id = "faction_fp", effect = "fp_gain" }), 1, "any FP-like effect fails")
		eq(#Check.prestigeTarget(registry, { effect = "xp" }), 1, "a bonus needs an id")
		eq(
			#Check.prestigeTarget(registry, { id = "bad", effect = "xp", target = { type = "item" } }),
			1,
			"an empty target"
		)
		eq(#Check.prestigeTarget(
			registry,
			{ id = "f", effect = "credits", target = {
				type = "faction",
				all = { "genre.horror" },
			} }
		), 1, "a faction target would touch FP")
		eq(#Check.prestigeTarget(registry, nil), 1, "not a table")
	end)

	test("OT-457 tagged defeat goals that match mobs fail while D284 is off (criterion 8)", function()
		local undead = { query = { type = "enemy", all = { "creature.undead" } }, count = 5 }
		local problems = Check.defeatGoal(server, undead)
		eq(#problems, 1, "the Glimmer is a mob")
		check(string.find(problems[1], "glimmer", 1, true) ~= nil, "names the mob")
		check(string.find(problems[1], "D284", 1, true) ~= nil, "cites the switch")
		eq(#Check.defeatGoal(server, undead, { mobKillsCount = true }), 0, "allowed once the switch is on")
		local elites = { query = { type = "enemy", all = { "creature.undead" }, none = { "tier.mob" } }, count = 1 }
		eq(#Check.defeatGoal(server, elites), 0, "the Phantom Bride alone is fine now")
		eq(#Check.defeatGoal(server, { query = { type = "enemy", all = { "tier.elite" } }, count = 3 }), 0, "elites")
		-- the training dummy never counts
		local dummyOnly = { query = { type = "enemy", all = { "genre.all" } }, count = 1 }
		local dummy = Check.defeatGoal(server, dummyOnly, { mobKillsCount = true })
		eq(joined(dummy), "defeat goal: matches no countable enemy", "noncounting enemies never count")
		check(
			#Check.defeatGoal(server, { query = { type = "enemy", all = { "tier.boss" } }, count = 0 }) > 0,
			"count 0"
		)
		check(
			#Check.defeatGoal(server, { query = { type = "enemy", all = { "tier.boss" } }, count = 1.5 }) > 0,
			"fractions"
		)
		check(
			#Check.defeatGoal(server, { query = { type = "item", all = { "swap.wood" } }, count = 1 }) > 0,
			"not enemies"
		)
		check(
			#Check.defeatGoal(server, { query = { type = "enemy", all = { "tier.quest_boss" } }, count = 1 }) > 0,
			"a planned tag"
		)
		check(#Check.defeatGoal(server, { query = { type = "enemy" }, count = 1 }) > 0, "an empty query")
		check(#Check.defeatGoal(server, nil) > 0, "no goal")
	end)
end
