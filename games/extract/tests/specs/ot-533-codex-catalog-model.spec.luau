-- Tests: OT-533 pure codex catalog and compact save model (spec 09 sections
-- 4, 6 and 7, D212, D213, D283, D287, D363).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local shared = ctx.GAME .. "/shared/src/shared/"
	local serverDir = ctx.GAME .. "/shared/src/server/"

	local Catalog = ctx.loadModule(shared .. "CodexCatalog.luau")
	local Model = ctx.loadModule(shared .. "CodexModel.luau")
	local TagRegistry = ctx.loadModule(shared .. "TagRegistry.luau")
	local InternalTagData = ctx.loadModule(serverDir .. "InternalTagData.luau")

	local function joined(list: { string }): string
		return table.concat(list, ",")
	end

	local function has(list: { string }, value: string): boolean
		return table.find(list, value) ~= nil
	end

	local GENRE_BY_REGION = {
		slasher_town = "horror",
		forest_cabin = "horror",
		dust_creek = "western",
		rust_junction = "postapoc",
	}

	-- A public registry over the real TagData, with an enemy catalog built
	-- from the codex creatures (plus the Training Dummy) so derivation runs.
	local function publicRegistry(): any
		local data = ctx.loadModule(shared .. "TagData.luau")
		local enemies: { [string]: any } = {}
		for _, entry in Catalog.creatures() do
			enemies[entry.enemyId] = { genres = { GENRE_BY_REGION[entry.region] }, mob = entry.namespace == "mob" }
		end
		enemies.training_dummy = { genres = { "horror" }, mob = true }
		return TagRegistry.build(data, { enemy = enemies })
	end

	test("OT-533 bestiary holds the 14 released creatures and excludes the Training Dummy", function()
		eq(#Catalog.creatures(), 14, "14 released creatures")
		eq(#Catalog.entries("mob"), 6, "6 mobs")
		eq(#Catalog.entries("boss"), 8, "8 bosses and elites")
		eq(#Catalog.entries("glossary"), 30, "30 glossary terms")
		eq(#Catalog.entries("lore"), 15, "15 lore pages")
		eq(#Catalog.entries("nope"), 0, "unknown namespace is empty")
		eq(Catalog.get("mob:gremlin").name, "Gremlin", "mob key")
		eq(Catalog.get("boss:trapper").name, "The Trapper", "boss key")
		eq(Catalog.get("mob:gremlin").namespace, "mob", "mob namespace")
		eq(Catalog.get("boss:phantom_bride").namespace, "boss", "boss namespace")
		eq(Catalog.get("mob:nope"), nil, "unknown key")
		eq(Catalog.get(42), nil, "non-string key")
		-- Training Dummy: excluded by its internal.noncounting tag (D283, spec 09 section 4)
		check(Catalog.isExcluded("training_dummy"), "training dummy is excluded")
		eq(Catalog.byEnemyId("training_dummy"), nil, "training dummy has no entry")
		eq(Catalog.get("mob:training_dummy"), nil, "training dummy has no key")
		check(Catalog.isExcluded("internal.noncounting"), "internal ids are excluded")
		check(not Catalog.isExcluded("gremlin"), "a released mob is kept")
		-- Unreleased Realms stay hidden completely (spec 09 section 5)
		eq(Catalog.byEnemyId("windup_mayor"), nil, "Wacky World boss hidden")
		eq(Catalog.byEnemyId("jack_in_the_box"), nil, "Wacky World elite hidden")
		eq(Catalog.byEnemyId("jelly_heckler"), nil, "Wacky World mob hidden")
	end)

	test("OT-533 public tags come from the registry with no internal leakage", function()
		local registry = publicRegistry()
		local bride = Catalog.get("boss:phantom_bride")
		local tags = Catalog.publicTags(registry, bride)
		check(has(tags, "realm.lanterns_rest"), "bride realm tag from the registry")
		check(has(tags, "creature.spirit"), "bride spirit tag")
		check(has(tags, "tier.elite"), "bride tier tag")
		for _, tagId in tags do
			check(string.sub(tagId, 1, 9) ~= "internal.", `no internal tag leaks: {tagId}`)
			local family = string.match(tagId, "^([^%.]+)%.")
			check(
				family == "realm" or family == "creature" or family == "tier" or family == "material" or family == "use",
				`only public codex families show: {tagId}`
			)
		end
		eq(Catalog.realmTag(registry, bride), "realm.lanterns_rest", "realm tag lookup")
		eq(
			joined(Catalog.publicTags(registry, "mob:gremlin")),
			joined(Catalog.publicTags(registry, Catalog.get("mob:gremlin"))),
			"key and entry lookups agree"
		)
		-- Even a server view that can serve internal tags cannot leak one.
		local serverView = registry.withInternal(InternalTagData)
		check(serverView.has("enemy", "training_dummy", "internal.noncounting"), "server view serves the dummy tag")
		eq(#Catalog.publicTags(serverView, Catalog.get("mob:training_dummy")), 0, "dummy gives no public tags")
		for _, entry in Catalog.creatures() do
			for _, tagId in Catalog.publicTags(serverView, entry) do
				check(string.sub(tagId, 1, 9) ~= "internal.", `no internal tag on {entry.key}: {tagId}`)
			end
		end
		eq(#Catalog.publicTags(nil, bride), 0, "no registry, no tags")
		eq(#Catalog.publicTags(registry, nil), 0, "no entry, no tags")
	end)

	test("OT-533 Phantom Bride and Glimmer carry creature.undead (D283)", function()
		local registry = publicRegistry()
		check(registry.has("enemy", "phantom_bride", "creature.undead"), "registry: bride is undead")
		check(registry.has("enemy", "glimmer", "creature.undead"), "registry: glimmer is undead")
		check(
			has(Catalog.publicTags(registry, Catalog.get("boss:phantom_bride")), "creature.undead"),
			"codex: bride undead"
		)
		check(has(Catalog.publicTags(registry, Catalog.get("mob:glimmer")), "creature.undead"), "codex: glimmer undead")
		-- The Shade and the Hollowed are not undead (TagData owner answer).
		check(not registry.has("enemy", "shade", "creature.undead"), "shade is not undead")
		check(not registry.has("enemy", "hollowed", "creature.undead"), "hollowed is not undead")
	end)

	test("OT-533 every glossary term is readable from the start with core terms pinned", function()
		local glossary = Catalog.glossary()
		eq(#glossary, 30, "about 30 terms")
		local pinned: { string } = {}
		for _, entry in glossary do
			if entry.pinned then
				table.insert(pinned, entry.id)
			end
			check(Catalog.isReadable(entry), `readable from the start: {entry.key}`)
			eq(entry.namespace, "glossary", "glossary namespace")
			check(#entry.definition > 0, `definition present: {entry.key}`)
		end
		check(#pinned >= 6 and #pinned <= 8, "6 to 8 core terms pinned")
		eq(joined(pinned), "realm,rift,extraction,credits,fp,safe_pocket,camp_kit", "pinned core order")
		for index = 1, #pinned do
			eq(glossary[index].id, pinned[index], "pinned terms lead the list")
		end
		for index = #pinned + 2, #glossary do
			check(glossary[index - 1].term <= glossary[index].term, "remaining terms sort alphabetically")
		end
		-- Player-facing copy only: Realm, Credits (C) and FP wording, 13+ clean.
		local byId: { [string]: any } = {}
		for _, entry in glossary do
			byId[entry.id] = entry
		end
		eq(byId.credits.term, "Credits (C)", "credits wording")
		eq(byId.fp.term, "FP", "fp wording")
		check(string.find(byId.realm.definition, "Realm", 1, true) ~= nil, "realm wording")
		for _, entry in glossary do
			local copy = string.lower(entry.term .. " " .. entry.definition)
			for _, banned in { "whiskey", "beer", "alcohol", "saloon bar" } do
				check(string.find(copy, banned, 1, true) == nil, `no banned copy in {entry.key}`)
			end
			for _, related in entry.related do
				check(Catalog.get(related) ~= nil, `related entry exists: {related}`)
			end
		end
		-- Linked tags resolve against the public registry and stay public.
		local registry = publicRegistry()
		for _, entry in glossary do
			for _, tagId in Catalog.glossaryTags(registry, entry) do
				check(string.sub(tagId, 1, 9) ~= "internal.", `glossary tag is public: {tagId}`)
				check(registry.get(tagId) ~= nil, `glossary tag exists: {tagId}`)
			end
		end
		check(has(Catalog.glossaryTags(registry, byId.essence), "use.essence"), "essence links its use tag")
		check(has(Catalog.glossaryTags(registry, byId.mob), "tier.mob"), "mob links its tier tag")
	end)

	test("OT-533 lore journal follows the shared frame with the rift origin unknown", function()
		local lore = Catalog.lore()
		eq(lore[1].id, "hub_intro", "hub intro first")
		eq(lore[1].group, "hub", "hub group")
		check(lore[1].fromStart, "hub intro unlocked from the start")
		check(
			string.find(lore[1].body, "nobody knows where they came from", 1, true) ~= nil,
			"rift origin stays unknown (D279)"
		)
		local groups: { string } = {}
		for _, page in lore do
			table.insert(groups, page.group)
			eq(page.namespace, "lore", "lore namespace")
		end
		eq(groups[2], "realm", "realms follow the hub")
		eq(Catalog.get("lore:realm_lanterns_rest").group, "realm", "Lantern's Rest page")
		eq(Catalog.get("lore:realm_rust_lands").group, "realm", "Rust Lands page")
		eq(Catalog.get("lore:rust_junction").group, "region", "Rust Junction region page")
		-- Rust Junction has no region boss yet: no boss page counts for it.
		for _, page in lore do
			check(not (page.group == "boss" and page.region == "rust_junction"), "no Rust Junction boss page")
		end
		eq(Catalog.loreFor(Catalog.get("boss:phantom_bride")).id, "boss_phantom_bride", "boss lore link")
		eq(Catalog.loreFor(Catalog.get("mob:gremlin")), nil, "mobs have no lore page")
		eq(Catalog.get("lore:boss_windup_mayor"), nil, "unreleased boss lore hidden")
	end)

	test("OT-533 default codex is minimal and the sanitizer whitelists the catalog", function()
		local fresh = Model.default()
		eq(fresh.v, 1, "version")
		eq(next(fresh.b), nil, "no bestiary rows")
		eq(fresh.lore.hub_intro, 0, "hub intro unlocked, unread")
		eq(fresh.l, nil, "default writes no short lore key")
		eq(Model.unreadCount(fresh), 1, "one unread row")
		check(Model.jsonSize(fresh) < 700, "default under 700 bytes")

		local cleaned = Model.sanitize({
			b = {
				gremlin = "9:99:7",
				phantom_bride = { stage = 2, defeats = 1, read = true },
				training_dummy = "3:10:1",
				windup_mayor = "3:3:1",
				mystery_mob = "3:10:1",
				glimmer = "junk",
			},
			lore = {
				hub_intro = 1,
				boss_phantom_bride = 1,
				hidden_secret = 1,
				retired_page = 0,
				["Bad-Id"] = 1,
				["has space"] = 1,
				[42] = 1,
			},
		}, Catalog)
		eq(cleaned.b.gremlin, "3:10:0", "stage, defeats and read clamped to the mob cap")
		eq(cleaned.b.phantom_bride, "2:1:1", "table rows stored compactly")
		eq(cleaned.b.training_dummy, nil, "Training Dummy dropped")
		eq(cleaned.b.windup_mayor, nil, "unreleased creature dropped")
		eq(cleaned.b.mystery_mob, nil, "unknown creature dropped")
		eq(cleaned.b.glimmer, nil, "malformed row dropped")
		eq(cleaned.lore.hub_intro, 1, "read flag kept")
		eq(cleaned.lore.boss_phantom_bride, 1, "boss lore kept")
		eq(cleaned.lore.hidden_secret, 1, "hidden-quest lore absent from the catalog is kept")
		eq(cleaned.lore.retired_page, 0, "retired lore absent from the catalog is kept, unread")
		eq(cleaned.lore["Bad-Id"], nil, "malformed lore id dropped")
		eq(cleaned.lore["has space"], nil, "lore id with a space dropped")
		eq(cleaned.lore[42], nil, "non-string lore id dropped")
		eq(cleaned.l, nil, "sanitize writes no short lore key")
		eq(Model.stage(cleaned, "gremlin"), 3, "stage readback")
		eq(Model.defeats(cleaned, "gremlin"), 10, "defeat readback")
		check(not Model.isRead(cleaned, "gremlin"), "read readback")
		check(Model.hasLore(cleaned, "boss_phantom_bride"), "lore readback")
		check(Model.isLoreRead(cleaned, "boss_phantom_bride"), "lore read flag")
		check(Model.hasLore(cleaned, "hidden_secret"), "hidden lore readback")
		check(Model.isLoreRead(cleaned, "hidden_secret"), "hidden lore read flag")
		check(Model.hasLore(cleaned, "retired_page"), "retired lore readback")
		check(not Model.isLoreRead(cleaned, "retired_page"), "retired lore unread flag")
		-- Without a catalog, internal and excluded rows still never survive.
		local bare = Model.sanitize({ b = { training_dummy = "3:10:1" } })
		eq(bare.b.training_dummy, nil, "dummy dropped without a catalog")
		eq(Model.sanitize(nil, Catalog).lore.hub_intro, 0, "malformed save gets the hub page")
		eq(Model.sanitize("junk", Catalog).v, 1, "malformed save gets the default")
	end)

	test("OT-533 legacy short lore key migrates into lore and is never written back", function()
		local migrated = Model.sanitize({
			l = { hub_intro = 1, hidden_secret = 1, retired_page = 0 },
		}, Catalog)
		eq(migrated.lore.hub_intro, 1, "legacy hub intro migrated, read")
		eq(migrated.lore.hidden_secret, 1, "legacy hidden lore migrated")
		eq(migrated.lore.retired_page, 0, "legacy retired lore migrated, unread")
		eq(migrated.l, nil, "short lore key is not written back out")
		check(Model.hasLore(migrated, "hidden_secret"), "migrated lore is readable")
		eq(Model.unreadCount(migrated), 1, "migrated unread count uses lore")
		-- When both keys are present, lore wins and l is ignored.
		local both = Model.sanitize({
			lore = { hub_intro = 0 },
			l = { hidden_secret = 1 },
		}, Catalog)
		eq(both.lore.hub_intro, 0, "present lore key wins")
		eq(both.lore.hidden_secret, nil, "legacy rows not merged when lore is present")
		eq(both.l, nil, "short lore key dropped when lore is present")
	end)

	test("OT-533 a newer version and its extra data survive sanitize", function()
		local future = Model.sanitize({
			v = Model.Version + 1,
			b = { gremlin = "1:2:1" },
			lore = { hub_intro = 1, future_page = 1, hidden_secret = 0 },
			futureSection = { note = "keep me", count = 3, flags = { "a", "b" } },
			futureLabel = "from a newer version",
		}, Catalog)
		eq(future.v, Model.Version + 1, "newer version is not rewritten to 1")
		eq(future.lore.future_page, 1, "lore only a newer version knows is kept")
		eq(future.lore.hidden_secret, 0, "hidden lore kept in a newer save, unread")
		eq(future.futureLabel, "from a newer version", "extra top-level field kept")
		eq(future.futureSection.note, "keep me", "extra nested data kept")
		eq(future.futureSection.count, 3, "extra nested number kept")
		eq(future.futureSection.flags[2], "b", "extra nested list kept")
		eq(future.l, nil, "newer save writes no short lore key")
		eq(future.b.gremlin, "1:2:1", "known bestiary row still sanitized")
		-- A newer shape carrying only the legacy key still migrates, and the
		-- legacy key itself is not preserved as an unknown field.
		local futureLegacy = Model.sanitize({
			v = 99,
			l = { hidden_secret = 1 },
			anotherFuture = true,
		}, Catalog)
		eq(futureLegacy.v, 99, "far-newer version kept")
		eq(futureLegacy.lore.hidden_secret, 1, "legacy lore migrated in a newer save")
		eq(futureLegacy.anotherFuture, true, "extra field kept beside migrated lore")
		eq(futureLegacy.l, nil, "legacy key itself is never preserved")
		-- Current-version saves keep the strict whitelist: no stray fields.
		local current = Model.sanitize({ v = 1, lore = { hub_intro = 1 }, stray = "drop" }, Catalog)
		eq(current.v, 1, "current version stays 1")
		eq(current.stray, nil, "unknown field of a current save is dropped")
	end)

	test("OT-533 a full codex stays under 700 bytes as JSON", function()
		local raw: { [string]: any } = { b = {}, lore = {} }
		for _, entry in Catalog.creatures() do
			raw.b[entry.enemyId] = if entry.namespace == "boss" then "3:3:1" else "3:10:1"
		end
		for _, page in Catalog.lore() do
			raw.lore[page.id] = 1
		end
		local full = Model.sanitize(raw, Catalog)
		eq(Model.unreadCount(full), 0, "a full read codex has no unread rows")
		local serde = require("@lune/serde")
		local encoded = serde.encode("json", full)
		check(#encoded < 700, `full codex JSON is {#encoded} bytes, under 700`)
		eq(Model.jsonSize(full), #encoded, "model JSON size matches a real encoder")
		check(Model.jsonSize(full) < Model.MaxJsonBytes, "under the model cap")
		eq(Model.MaxJsonBytes, 700, "the cap is 700")
	end)

	test("OT-533 learned knowledge derives live with zero extra save bytes (D363)", function()
		local serde = require("@lune/serde")
		local profile: { [string]: any } = {
			recipes = { "rift_edge" },
			unlockedRecipes = { ironbound_club = true },
			progress = { discoveredAffixes = { "quiet" } },
			ownedGear = { { affixes = { { id = "crit", value = 2 }, { id = "quiet", value = 1 } } } },
			gear = { { prefixes = { "haste" } } },
			quests = {
				lines = {
					sheriff_line = { step = 2, doneSteps = { 1, 2 }, claimed = true },
					open_line = { step = 1, doneSteps = {}, claimed = false },
				},
			},
		}
		local before = serde.encode("json", profile)
		local learned = Model.deriveLearnedKnowledge(profile)
		eq(serde.encode("json", profile), before, "deriving changes no saved byte")
		eq(profile.codex, nil, "no codex block is written")
		local keys: { string } = {}
		for _, entry in learned do
			table.insert(keys, entry.kind .. ":" .. entry.id)
			check(#entry.text > 0, `learned text present: {entry.kind}:{entry.id}`)
		end
		eq(
			joined(keys),
			"affix:crit,affix:haste,affix:quiet,questline:sheriff_line,recipe:ironbound_club,recipe:rift_edge",
			"recipes, affixes and questline notes, deduped and sorted"
		)
		eq(#Model.deriveLearnedKnowledge(nil), 0, "no profile, no learned knowledge")
		eq(#Model.deriveLearnedKnowledge({}), 0, "an empty profile learns nothing")
		eq(#Model.deriveLearnedKnowledge({ quests = { lines = {} } }), 0, "unfinished lines teach nothing")
	end)

	test("OT-533 both modules are pure and unwired", function()
		for _, name in { "CodexCatalog.luau", "CodexModel.luau" } do
			local src = ctx.fs.readFile(shared .. name)
			check(string.find(src, "require%(") == nil, `no requires in {name}`)
			for _, word in { "DataStore", "MemoryStore", "MessagingService", "RemoteEvent", "game:GetService" } do
				check(string.find(src, word, 1, true) == nil, `no {word} in {name}`)
			end
			eq(string.sub(src, 1, 10), "--!strict\n", `strict header in {name}`)
		end
	end)
end
