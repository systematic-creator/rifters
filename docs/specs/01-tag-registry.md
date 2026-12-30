# Rifters spec 01: Universal tag registry

**Status:** Approved by owner 2026-12-29
**Approved:** 2026-12-29, 6:04 PM AKST, with the answers to Q1 to Q3 below (spec 1 sign-off card). Build listings follow the split in §7.2.
**Date:** 2026-12-29 · **Checked against:** Game Bible rev 53, decisions D1 to D303
**Scope:** One shared tag registry for Rifters, its first assignments, and the contracts the first five consuming systems use.

*Sources: D15, D52, D55, D67, D68, D95, D143, D167, D177, D182 to D184, D191 to D197, D203, D204, D212, D213, D216, D248, D249, D262, D271, D280, D282 to D288, D290, D293, D297, D298, D300; [Bible 3.20](../bible/03-10-tags-and-codex.md); [research 22](../research/22-universal-tag-registry.md); [research 23](../research/23-codex-bestiary-glossary-lore.md).*

## Reading guide

- **What it is:** one list of labels such as Wood, Undead or Rust Lands that every system reads, so a cost can say "any Wood" instead of naming one item.
- **What players see:** every public tag from the start, on item details and as filter chips. Nothing about tags is discovered or hidden.
- **What it does not do:** it sets no prices, amounts or drop rates, saves nothing, and renames no existing ID.
- **Order:** crafting costs first, then regional materials, quests, prestige bonuses and the codex.
- The three questions in [§9](#9-open-questions) were answered by the owner at sign-off.

## 0. How to read this spec

- **[fixed]** marks a rule that comes straight from an owner decision. Everything else is this spec's proposal and becomes binding at sign-off.
- Where this spec and research 22 differ, this spec wins once signed off. Differences are listed in §8.2.
- Code paths are relative to `games/extract/`. `shared/` means `shared/src/shared/` and `server/` means `shared/src/server/`.
- The owner signed off on 2026-12-29. Building follows the listings in §7.2.

## 1. Goals and scope

**In scope:** the registry, the tag list, assignments for existing content, matching, validation, the genre adapter, the payment planner, filter chips, and the interface each first consumer uses.

**Out of scope:** cost amounts and the 285-unit split (D192), drop weights, the exchange bundles (D194), which recipes are tier 1 (D197, D298), new quests, prestige values and codex text. Those belong to their own specs. Affix eligibility, status tags, class role tags and in-raid loot filters are deferred.

## 2. Core rules

- **One registry.** Every tag ID used anywhere exists in the registry. No rule or definition invents its own [fixed, D212].
- **No discovery.** A tag is `public` or `internal`. There is no discoverable state, no Unknown marker and no per-player tag knowledge [fixed, D212].
- **Purpose.** Each tag names at least one consumer.
- **Permanent IDs.** Tag IDs and existing content IDs are never renamed or reused [fixed for content, D15, D167]. Display labels may change.
- **Flat tags.** There are no parent tags. A broader group is its own explicit tag.
- **Numbers stay numbers.** Value, weight, damage, level, quality (D248), recipe tier and duration remain typed fields. A requirement for one exact object uses its ID.
- **Tags grant nothing by themselves.** No tag gives power, access or premium benefits.

### 2.1 IDs

Format `family.name`, matching `^[a-z][a-z0-9_]*%.[a-z][a-z0-9_]*$` in Luau, at most 40 characters. Plain American English. One meaning per tag; a synonym of an existing tag is rejected in review.

### 2.2 Visibility

- **Public** tags have a label (at most 20 characters) and a description (at most 80). They show immediately wherever the content itself is visible.
- **Internal** tags drive server rules only. Their definitions and assignments live in a server-only module, because shared modules reach every client. They never appear in UI, filters, counts or remote payloads.
- **Hidden content keeps its own rules.** Filters and counts never reveal a hidden quest or hidden faction (D52) the player cannot see. Hidden factions get no assignments in the shared module. This protects content; it does not hide tags.
- The codex reveals creatures and stories over time (D213). That is codex progress, not tag discovery: the Undead tag is public even before a player meets an undead creature.

### 2.3 Lifecycle

`active`, `planned` or `retired`. Lifecycle is developer bookkeeping only.

- A tag is `active` when at least one definition carries it and it names a declared consumer.
- A `planned` tag has its ID reserved. Live queries and filters cannot use it. It becomes active in the change that first assigns it.
- A `retired` tag stays in the ledger forever and cannot be used.

## 3. Families and IDs

13 families, 94 tags: 84 active once the listings in §7 are built and 10 planned.

| Family | Visibility | Allowed content | How assigned | Active | Planned | Consumers |
| --- | --- | --- | --- | --- | --- | --- |
| `use` (Use) | public | item, gear, build | Derived from `category` and `use`; `essence`, `decor`, `trophy` authored | `use.gear`, `use.consumable`, `use.material`, `use.loot`, `use.essence`, `use.quest` | `use.decor`, `use.trophy` | `inventory_filter`, `crafting_cost`, `quest_goal` |
| `material` (Material) | public | item, gear, build, recipe | Authored | `material.wood`, `material.metal`, `material.precious_metal`, `material.cloth`, `material.leather`, `material.plastic`, `material.glass`, `material.rubber`, `material.paper`, `material.wire`, `material.electronics`, `material.mechanical`, `material.chemical`, `material.adhesive` | `material.stone` | `crafting_cost`, `regional_supply`, `prestige_bonus`, `inventory_filter` |
| `swap` (Interchangeable) | public | item | Authored | `swap.wood`, `swap.metal`, `swap.precious_metal`, `swap.cloth`, `swap.leather`, `swap.plastic`, `swap.glass`, `swap.rubber`, `swap.paper`, `swap.wire`, `swap.electronics`, `swap.mechanical`, `swap.chemical`, `swap.adhesive`, `swap.essence` | `swap.stone` | `crafting_cost` |
| `source` (Source) | public | item | Authored | `source.common`, `source.realm` | `source.region`, `source.mob`, `source.boss` | `crafting_cost`, `regional_supply`, `inventory_filter` |
| `rarity` (Rarity) | public | item, gear, recipe | Derived | `rarity.common`, `rarity.uncommon`, `rarity.rare`, `rarity.epic`, `rarity.legendary` | none | `inventory_filter` |
| `genre` (Genre) | public | item, enemy, region, realm, quest, faction, class | Derived | `genre.horror`, `genre.western`, `genre.postapoc`, `genre.cartoon`, `genre.fantasy`, `genre.scifi`, `genre.cyberpunk`, `genre.all` | none | `regional_supply`, `genre_adapter` |
| `realm` (Realm) | public | item, enemy, region, realm, quest, faction, class, lore | Derived from genre | `realm.lanterns_rest`, `realm.rust_lands`, `realm.sundered`, `realm.wacky_world`, `realm.neon_spire` | none | `regional_supply`, `quest_goal`, `codex`, `inventory_filter` |
| `creature` (Creature) | public | enemy | Authored | `creature.undead`, `creature.spirit`, `creature.animal`, `creature.plant`, `creature.construct`, `creature.monster`, `creature.humanoid` | none | `quest_goal`, `codex` |
| `tier` (Threat) | public | enemy | `mob` derived; others authored until bosses carry a tier field | `tier.mob`, `tier.elite`, `tier.boss`, `tier.region_boss` | `tier.quest_boss` | `quest_goal`, `codex` |
| `quest` (Quest) | public | quest | Derived from `tier` and `kind`; `main` and `guide` authored | `quest.side`, `quest.daily`, `quest.weekly`, `quest.fight`, `quest.hold`, `quest.survive`, `quest.defend`, `quest.escort`, `quest.gather` | `quest.main`, `quest.guide` | `quest_filter` |
| `role` (Role) | public | skill | Authored | `role.combat`, `role.stealth`, `role.gathering`, `role.crafting` | none | `prestige_bonus` |
| `station` (Station) | public | build | Authored | `station.crafting`, `station.storage`, `station.display` | none | `build_filter` |
| `internal` (Internal) | internal | enemy, item | Authored | `internal.noncounting`, `internal.no_exchange` | none | `quest_goal`, `codex`, `exchange` |

Declared consumers: `crafting_cost`, `regional_supply`, `quest_goal`, `prestige_bonus`, `codex`, `inventory_filter`, `quest_filter`, `build_filter`, `genre_adapter`, `exchange`. Each has a `live` flag that turns on when its system ships.

### 3.1 Content types and keys

| Type | Key | Source |
| --- | --- | --- |
| `item` | `ItemDb` id | `ItemDb.luau` |
| `gear` | gear base id | `GearSlots.Bases` |
| `build` | `<action>:<id>`, such as `station:stash` or `pedestal:3` | `BaseRules.Upgrades` (its ids repeat across actions) |
| `recipe` | recipe id | Defined by the crafting spec |
| `enemy` | mob or boss id | `Mobs/`, `Killers/` |
| `region` | region id | `MapList` `regions` |
| `realm` | the name part of the Realm tag, such as `rust_lands` | Registry |
| `quest` | contract id | `Quests/contracts/`, skipping `testOnly` pools |
| `faction` | faction id | `Factions/` |
| `class` | class id | `ClassKits.luau` |
| `skill` | skill id | `SkillLevels.Ids` |
| `lore` | lore page key | Defined by the codex spec |

### 3.2 Materials and interchangeability

Materials substitute **one for one, only among materials tagged interchangeable** [fixed, D282]. `material.*` says what something is. `swap.*` says it may pay a general cost line for that group. Carrying `material.wood` alone never makes an item payable.

| Item | Value today | Material | Interchangeable | Source |
| --- | --- | --- | --- | --- |
| `lumber` | 6 | `material.wood` | `swap.wood` | `source.common` |
| `scrap_metal` | 8 | `material.metal` | `swap.metal` | `source.common` |
| `precious_metal` | 40 | `material.precious_metal` | `swap.precious_metal` | `source.common` |
| `cloth` | 5 | `material.cloth` | `swap.cloth` | `source.common` |
| `leather` | 10 | `material.leather` | `swap.leather` | `source.common` |
| `plastic` | 5 | `material.plastic` | `swap.plastic` | `source.common` |
| `glass` | 5 | `material.glass` | `swap.glass` | `source.common` |
| `rubber` | 5 | `material.rubber` | `swap.rubber` | `source.common` |
| `paper` | 5 | `material.paper` | `swap.paper` | `source.common` |
| `wire` | 6 | `material.wire` | `swap.wire` | `source.common` |
| `electronics` | 30 | `material.electronics` | `swap.electronics` | `source.common` |
| `mech_parts` | 14 | `material.mechanical` | `swap.mechanical` | `source.common` |
| `chemicals` | 12 | `material.chemical` | `swap.chemical` | `source.common` |
| `duct_tape` | 9 | `material.adhesive` | `swap.adhesive` | `source.common` |
| `stone` (planned, D191) | set by crafting spec | `material.stone` | `swap.stone` | `source.common` |
| `essence_lantern_ash`, `essence_brass`, `essence_cell`, `essence_putty`, `essence_rune_dust` | 45 each | none (`use.essence`) | `swap.essence` | `source.realm` |

- **Precious Metal** is separate [fixed, D282]. No item may carry both `material.metal` and `material.precious_metal`, or both swap groups.
- An item carries at most one `swap.*` tag, and it must match the item's own `material.*` tag (or `use.essence`).
- `swap.*` is allowed only with `source.common`, except `swap.essence`, which implements D193's "any available essence" [fixed].
- Members of one swap group must have the same rarity, and the dearest may be worth at most 1.5 times the cheapest. This guard keeps one-for-one swaps from creating value.
- Today every material group has one member, so the first build changes no cost. Substitution starts to matter when a later material joins a group.
- Wire (value 6) and Electronics (value 30) get separate material tags, because one group for both would be misleading.
- Loot that salvages into a material, such as `bramble_knot`, stays `use.loot`.

### 3.3 Other items, gear and builds

| Content | Tags |
| --- | --- |
| `category = "weapon"` | `use.gear` |
| `consumable`, `supply`, or any item with `use` of `heal`, `battery` or `stamina` | `use.consumable` |
| `component` | `use.material` |
| `quest_item` | `use.quest`, `internal.no_exchange` |
| Every other item | `use.loot` |
| All 9 gear bases | `use.gear` |
| `station:stash` / `station:craft` / `pedestal:1` to `pedestal:6` | `station.storage` / `station.crafting` / `station.display` |
| `pocket:2`, `pocket:3` | Registered with no station tag |

Construction `material.*` tags on gear and builds are added by the crafting and Personal Realm specs. Until then those entries are valid without them. Gear bases have no genre field and get no genre tag.

### 3.4 Genre and Realm

| `genre.*` | `realm.*` | Label | Existing `PlotState.RealmOf` id (unchanged) |
| --- | --- | --- | --- |
| `horror` | `lanterns_rest` | Lantern's Rest | `hollow_lane` |
| `western`, `postapoc` | `rust_lands` | Rust Lands | `rustline` |
| `fantasy` | `sundered` | Sundered Realm | `lumenwild` |
| `cartoon` | `wacky_world` | Wacky World | `toonfield` |
| `scifi`, `cyberpunk` | `neon_spire` | Neon Spire | `neon_spire` |
| `all` | none | Any Realm | none |

Genre and Realm stay separate: `rust_junction` is `genre.postapoc` and `realm.rust_lands`. The factions `western` and `postapoc` keep separate IDs. A Realm entry carries its own Realm tag and all its genres. `MapList` holds only region ids, so region genres are mirrored in the registry and a test compares them with each map's `Manifest.luau`: `slasher_town` and `forest_cabin` horror, `dust_creek` western, `rust_junction` postapoc.

### 3.5 Creatures

`creature.undead` covers creatures designed as undead **plus horror spirits** [fixed, D283]. No current creature is designed as undead. Every enemy with both `creature.spirit` and `genre.horror` must also carry `creature.undead`.

| Enemy | Tier | Creature |
| --- | --- | --- |
| `phantom_bride` | elite | `spirit`, `undead` |
| `glimmer` | mob | `spirit`, `undead` (Q1 A) |
| `shade` | elite | `monster` (Q1 A: not a horror spirit) |
| `dust_coyote` | mob | `animal` |
| `thornling` / `thornmother` | mob / region_boss | `plant` |
| `clockwork_chick` / `killer_doll`, `jack_in_the_box` / `windup_mayor` | mob / elite / boss | `construct` |
| `gremlin`, `jelly_heckler` | mob | `monster` |
| `hollowed`, `prospector_husk` / `butcher`, `carnival_clown` / `masked_slasher`, `trapper` | mob / elite / region_boss | `humanoid` |
| `training_dummy` | mob | none; `internal.noncounting` |

Hollowed Townsfolk are cursed locals and stay that way. Boss tiers follow D68 and D116. A later undead creature gets `creature.undead` authored when it is designed.

### 3.6 Quests and skills

- Contract `tier`: `daily` gives `quest.daily`, `weekly` gives `quest.weekly`, `line` gives `quest.side`. `quest.main` is reserved for the new main questline (D216) and `quest.guide` for guide quests (D271).
- Contract `kind`: `eliminate` fight, `capture` hold, `survive` survive, `defend` defend, `escort` escort, `scavenge` gather.
- A contract takes its genre from its faction pool.
- Skills: `combat` combat; `stealth` stealth; `foraging` and `salvaging` gathering; `smithing` and `alchemy` crafting.

## 4. Effective tags, inheritance and queries

### 4.1 Effective tags

Resolved once at load, in this order:

1. **Authored** tags from the assignment table.
2. **Derived** tags from typed fields: rarity, genre, use, `tier.mob`, quest tier and kind, then Realm from genre. Derived tags may not also be authored.
3. **Inherited** tags (§4.2).

The result is a sorted, de-duplicated, frozen list of at most 12 tags. There are no stored instance tags and no guessed defaults: missing data means no tag.

**Instance rarity.** A weapon or gear instance has its own rarity. `TagRegistry.forInstance` replaces the definition's `rarity.*` tag with the instance's, computed on demand and never saved.

### 4.2 Inheritance

- Only a `recipe` inherits, and only from its single output. It takes the output's authored `material.*` tags and its `rarity.*` tag, nothing else.
- Inheritance is one step. An inherited tag is never passed on, and a recipe cannot be a source.
- A recipe's inherited material tags are its construction record. Every paid material line must match that record (D183). `swap.essence` lines are exempt, as D193 requires an essence for Legendary gear.
- Related creatures (D124) do not inherit from each other.

### 4.3 Queries

```lua
{ type = "item", all = { "use.material", "swap.wood" }, any = {}, none = {} }
```

- Every clause must pass: all of `all`, at least one of `any` when given, none of `none`. No nesting.
- An empty query, an unknown or inactive tag, or a tag not allowed on that type is invalid and **matches nothing**. `{ type = "item", everything = true }` is the only way to select a whole type.
- Each entry counts once. Results are in ascending byte order of ID.
- Location is a separate typed condition, such as `region = "forest_cabin"`, never a tag.

## 5. Implementation

### 5.1 Files

| File | Holds |
| --- | --- |
| `shared/TagData.luau` | Pure data, no requires: families, public tags, consumers, genre-to-Realm map, assignments |
| `shared/TagRegistry.luau` | Indexing, derivation, queries, genre adapter |
| `server/InternalTagData.luau` | Internal tags and assignments, merged into a server-side view |
| `shared/TagCosts.luau` | Pure cost matching and payment planning |
| `shared/TagFilterModel.luau` | Pure filter state |
| `tools/tag_check.luau` | Offline validator |
| `tests/fixtures/tag_ledger.txt` | Append-only list of every tag ID ever issued |

```lua
-- shared/TagData.luau (shape)
return {
	families = { material = { label = "Material", order = 2 } },
	consumers = { crafting_cost = { live = false } },
	tags = {
		["material.wood"] = {
			label = "Wood",
			description = "Timber and other wooden materials.",
			types = { "item", "gear", "build", "recipe" },
			consumers = { "crafting_cost", "inventory_filter" },
			status = "active",
		},
	},
	realmOf = { horror = "realm.lanterns_rest" },
	assign = {
		item = {
			lumber = { tags = { "material.wood", "swap.wood", "source.common" } },
			-- later: { tags = { "source.region" }, sourceRef = { type = "region", id = "forest_cabin" } }
		},
	},
	regionGenre = { rust_junction = "postapoc" },
}
```

The family is the ID prefix and visibility follows from the file, so neither is repeated. `TagRegistry.build(data, catalogs)` takes catalogs as arguments so tests can load it; a thin default call supplies the real ones.

**API:** `get(tag)`, `tagsOf(type, id)`, `has(type, id, tag)`, `matches(type, id, query)`, `select(query)`, `validateQuery(query)`, `forInstance(type, id, rarity)`, `withInternal(internalData)`.

### 5.2 Validation and tests

`lune run games/extract/tools/tag_check.luau` prints every problem and exits non-zero on any. The same checks run in a new Lune spec, so `pr-gate` covers them. New tests go in new `*.spec.luau` files; existing tests are not edited.

| Check | Fails when |
| --- | --- |
| Format | Bad ID, unknown family, duplicate label within a family, missing or long public text |
| References | Unknown, planned or retired tag in an assignment or live query; assignment to missing content |
| Coverage | An item, gear base, build, enemy, region or non-test contract in a covered type has no entry |
| Structure | Disallowed type, more than 12 tags, authored derived tag, inheritance beyond one step |
| Usefulness | Active tag with no consumer or no carrier |
| Swaps | Any breach of §3.2 |
| Sources | More than one `source.*` on a material, a material with none, or `region`/`mob`/`boss` without a valid `sourceRef` |
| Undead | A horror spirit without `creature.undead` |
| Privacy | An `internal.*` tag in shared data or a filter |
| Consumers | A cost line nothing can pay, a paid material outside the construction record, a quest with no reachable target, a prestige target touching FP |

- **Permanent IDs:** a small guard compares `tag_ledger.txt` with the base commit in `pr-gate` and fails if a line was removed or changed. Wiring it into CI is a lead change.
- **At server start** the registry validates once. On failure it logs the error and disables only the actions that depend on tags. It never falls back to a broader match.
- **Governance:** ops_admin approves new tags in an existing family. A new family, a visibility change, or a change to swap membership needs sys_owner. Any PR that changes assignments lists the affected costs, quests and bonuses, and runs `economy_sim` if costs or drops change.

### 5.3 GenreTags adapter

`GenreTags.luau` stays as it is. Existing tests load it with no `script` environment, so it cannot require the registry, and one test ties its five genres to `ManifestSchema.Genres`.

- The adapter lives in `TagRegistry`: `fromLegacyGenres(entry)` and `toLegacyGenres(type, id)`. `all` maps to `genre.all` and each genre to `genre.*`.
- `fromLegacyGenres` keeps the old meaning of omitted genres as universal. `toLegacyGenres` returns nil for content with `genre.scifi` or `genre.cyberpunk`, since the old module cannot express them.
- A parity test checks that both agree for every item, mob and boss whose genres are among the old five.
- New code uses the registry. Extending map genres is a separate change.

### 5.4 Staged retrofit

| Stage | Change | Exit check |
| --- | --- | --- |
| 1 | Registry, validation, item, gear and build assignments | No gameplay change; ledger recorded |
| 2 | Cost planner; enemy, region, quest and skill assignments; filter chips | Old costs expressed as exact lines are identical |
| 3 | Crafting and Personal Realm specs switch live costs to matched materials | Owned builds stay owned, with no refund or extra charge |
| 4 | Regional supply, tagged quests, prestige and codex, each with its own signed-off spec | Existing quests match the same targets as before |

Each stage ships on its own. Internal IDs, `ItemDb.Aliases`, `MapList` legacy ids and DataStore keys never change.

### 5.5 Saves and performance

**Save impact: 0 bytes.** Profile v10 is unchanged. Tags are always derived from IDs. Filter choices last for the session only. A later prestige bonus saves its own bonus ID, so its target query stays in data.

| Measure | Budget |
| --- | --- |
| Size | 200 tags, 1,500 definitions, 12 tags per definition |
| Memory | 1 MB each on client and server |
| Load | Index build within 10 ms |
| Filter refresh | 2 ms at the 95th percentile |
| Per frame | No tag work |

Both directions are indexed and frozen. Lists refresh only when contents or filters change. Registry tags are never put on world instances or in CollectionService. Budgets are measured on a lower-end Android phone.

### 5.6 Filter chips

- **Where:** under the Inventory categories Gear, Consumables, Materials and Loot (D177), and later the materials tab (D249), quest board and codex.
- **Row:** **All**, up to 3 suggested chips, and **More filters**. More filters replaces the list in place; it does not stack a new window.
- **Choices:** only active public tags carried by something in the current list. `swap.*` and `genre.*` are not offered as filters. At most 4 chips selected.
- **Logic:** OR within a family, AND across families. A Realm filter on items also includes `genre.all` items. Always show **Clear all** and a result count; empty results say "No matching items."
- **Display:** at most 2 chips on a card, all public tags in details. Selection is shown by a check mark and outline, not colour alone. Rarity chips keep the plain names (D95) and markers (D280). No text search (Bible 10).
- **Phone:** laid out at 1024 x 473, targets at least 44 px, clear of movement controls. Larger text (D262) wraps.
- **Xbox:** D-pad and stick move between chips and results. A toggles. B leaves More filters and returns focus to that button. LB and RB still switch tabs. If the focused item disappears, focus moves to the first result or Clear all. 5% safe margin and text floor 18. No new bindings.
- Filters change display only.

## 6. First consumers

| Order | Consumer | Owning spec | Tags used |
| --- | --- | --- | --- |
| 1 | Crafting costs | 2 Crafting, 3 Personal Realm | `use`, `material`, `swap`, `source`, `station` |
| 2 | Regional materials | 2 Crafting | `material`, `source`, `realm`, `genre` |
| 3 | Quests | 8 Quests | `creature`, `tier`, `realm`, `material`, `quest` |
| 4 | Prestige bonuses | 3 Personal Realm and prestige | `material`, `role` |
| 5 | Codex | 9 Readout and codex | `creature`, `tier`, `realm` |

### 6.1 Crafting costs

A cost line is `{ item = "wire", n = 4 }` or `{ swap = "swap.wood", n = 6 }`. General lines accept only a `swap.*` tag, so a broad query can never spend a rare material.

- One item pays one unit [fixed, D282].
- Exact lines are allocated first, then swap lines in ID order. The whole plan is checked before anything is removed; if any line is short, nothing changes.
- Automatic order: lowest value, then item ID [fixed, Q3 A]. The preview lists exact items before confirming.
- Quest items and equipped gear are never spent. Bound booster Cloth keeps its existing limits in Bible 14 and is never used for the exchange (D194).
- The server recomputes the plan; the client only proposes it.
- Tier, skill and station checks (D197, D199) stay outside tags. After a prestige reset (D290), refunds are computed by the prestige spec from recorded costs.

### 6.2 Regional materials

A region's preferences are a list of `{ query, weight }`, applied after the existing loot layers (D55). Pools expand into exact item rows at load, in ID order. `source.region`, `source.mob` and `source.boss` materials can enter only the pool named by their `sourceRef`. Stone carries `source.common` and `genre.all` (D191). Weights come from the crafting spec.

### 6.3 Quests

A tagged goal is `{ query, count }`, for example defeat 5 with `all = { "creature.undead" }`.

- **Mob kills count only after the quest rework** [fixed, D284]. Until then D143 holds, and validation rejects any new tagged defeat goal that matches `tier.mob`. Existing contracts are untouched.
- Collection goals, such as extracting with Wood, may come first.
- Each enemy counts once, on final defeat. `internal.noncounting` is always excluded. Progress commits at extraction as today.
- The goal must have a reachable target inside the quest's regions.

### 6.4 Prestige bonuses

A bonus definition holds its ID, an effect from the D204 list (XP, skill XP, material yield, Credits, small combat stats) and an optional target query. It applies once per event however many tags match. FP is not an allowed effect [fixed, D204]. Values and caps come from the prestige spec.

### 6.5 Codex

Bestiary entries are keyed by enemy ID and read tags from the registry instead of copying them. Glossary terms may link to public tags. Lore pages carry one Realm tag. `internal.noncounting` enemies get no entry. Codex filters list only tags of entries the player has unlocked, so a filter cannot spoil a locked creature; the tags themselves remain public elsewhere.

## 7. Acceptance criteria and build split

### 7.1 Acceptance criteria

1. All 94 tag IDs in §3 exist with the stated family, visibility and lifecycle.
2. Every one of the 99 items, 9 gear bases, 10 builds, 19 enemies, 4 regions and all non-test contracts resolves to valid tags.
3. A `swap.metal` line accepts `scrap_metal` and rejects `precious_metal`. A test item with `material.wood` but no `swap.wood` is rejected by a `swap.wood` line.
4. A `swap.essence` line accepts each of the five essences.
5. Today's `BaseRules` and `BlacksmithRules` costs, written as exact lines, produce identical payments. A short plan removes nothing.
6. Invalid and empty queries match nothing; results are identical across runs.
7. `phantom_bride` is undead and `hollowed` is not.
8. A new tagged defeat goal matching mobs fails validation while the D284 switch is off.
9. No internal tag exists in any shared module or reaches a client.
10. Removing a ledger line fails CI.
11. All existing `GenreTags` tests pass unedited.
12. Saved profiles are byte-identical before and after.
13. Filter chips work by touch at 1024 x 473 and by controller alone.
14. Performance budgets in §5.5 are met.

### 7.2 Proposed listings

Each is Size M. The owner approved this split at sign-off; T1 opens first, and T2 to T5 follow once their dependency merges. T5 ships right after the registry is built, before the crafting changes (Q2 A).

| # | Listing | Size | Scope | Depends on |
| --- | --- | --- | --- | --- |
| T1 | Registry core and validation | M | `TagData.luau`, `TagRegistry.luau`, `InternalTagData.luau`, the tag ledger, `tools/tag_check.luau` and the ledger guard. Queries, derivation, inheritance, the genre adapter functions and their tests. | Sign-off |
| T2 | Item, gear and build assignments | M | Assign every `ItemDb` item, the 9 gear bases and the 10 Personal Realm builds. Coverage tests. No gameplay change. | T1 |
| T3 | Cost matching and payment planner | M | Pure `TagCosts.luau`: exact and tagged cost lines, allocation, preview and atomic plan. Equivalence tests against today's `BaseRules` and `BlacksmithRules` costs. Not wired into live purchases. | T2 |
| T4 | Enemy, region, quest and skill assignments | M | Assign enemies, regions, Realms, factions, classes, contracts and skills, plus the regional preference and prestige target validators. | T2 |
| T5 | Filter model and chips | M | Pure `TagFilterModel.luau` and the chip row in the Character Menu Inventory, with phone and Xbox focus handling. | T2 |

T2 and T4 both edit `TagData.luau`; T4 follows T2 to avoid conflicts. Wiring live costs, supply, quests, prestige and the codex belongs to those systems' own listings.

## 8. Cross-check

### 8.1 Decisions

| Decision | Where handled |
| --- | --- |
| D212 one registry, no discovery | §2, §2.2 |
| D282 one-for-one swaps, Precious Metal separate | §3.2, §6.1 |
| D283 undead plus horror spirits | §3.5, Q1 |
| D284, D143 mob kills after the rework | §6.3 |
| D15, D167 permanent IDs | §2, §5.4 |
| D183, D184, D191 to D194 materials | §3.2, §4.2, §6.1, §6.2 |
| D204 prestige limits | §6.4 |
| D213, D285 to D288 codex | §6.5 |
| D177, D262, D280 UI | §5.6 |
| D52 hidden factions | §2.2 |
| D293 Legendary roll | Unaffected; `tier.*` could express it later |
| D300 bound items | Unaffected; binding stays a typed field |

No conflict with D1 to D302 was found. At sign-off the owner also corrected D299 (class strikes, including spells, hit elites; D303), which this spec does not touch.

### 8.2 Changes from research 22

- Added the `swap` family to carry out D282, and `material.wire`.
- `creature.undead` is active; added `creature.humanoid`.
- Quest tags follow the real contract kinds; added `quest.guide`.
- Dropped `status.*`, `station.research` and unused role tags until something uses them.
- The genre adapter sits in the registry, because `GenreTags` cannot take a require.
- Faction healing and battery items count as consumables. Today `CharacterMenuModel` files them under Loot; T5 moves them.

## 9. Open questions (resolved at sign-off, 2026-12-29)

The owner chose option A for all three on 2026-12-29 at 6:04 PM AKST. The spec text follows those answers.

**Sign-off record:** the owner approved this spec with these answers, and confirmed that class strikes, including spells, can hit elites (D303).

### Q1. Which current creatures count as horror spirits?

The Phantom Bride is the only creature the files call a ghost. The Glimmer is a drifting lantern-light whose sounds are named "wisp". The Shade is a western dusk stalker. Without the Glimmer, no mob is undead.

- A. Phantom Bride and Glimmer (recommended). Gives undead quests one mob to hunt. **Chosen.**
- B. Phantom Bride only.
- C. Phantom Bride, Glimmer and the Shade.

### Q2. When should inventory filter chips appear?

- A. As soon as the registry is built, before the crafting changes (recommended). Players get a visible benefit early. **Chosen.**
- B. Together with the new crafting costs.
- C. Only after the codex ships.

### Q3. How should automatic payment pick materials?

This matters once a group has more than one interchangeable material.

- A. Cheapest first, with a preview the player can change before confirming (recommended). **Chosen.**
- B. Largest stack first, with the same preview.
- C. The player always picks by hand when more than one material fits.
