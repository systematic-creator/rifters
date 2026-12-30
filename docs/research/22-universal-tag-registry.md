# 22 — Universal tag registry: one registry like System Lands, without gradual discovery

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D212 One tag registry.** Rifters gets **one general tag registry**, modelled on System Lands but **without gradual discovery**. It is researched and specified **before** the crafting and Personal Realm specs. Details in research 22 stay proposals except where D282 to D284 decide them.
> - **D282 Material substitution.** Materials substitute **one for one, only among materials tagged interchangeable**. **Precious Metal** stays separate.
> - **D283 Undead tag.** The **undead** tag covers creatures designed as undead **plus horror spirits**.
> - **D284 Mob kills in tagged quests.** Mob kills **count toward tagged quests after the quest rework**. Until then D143 holds.

**Target file:** `docs/research/22-universal-tag-registry.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `9519265`, Game Bible rev 50, decisions D1–D184, the owner answers of 2026-12-29, and Rifters research 01–21. All new tag names, limits and performance targets below are proposals.

## Summary

- Use **one registry** for every Rifters tag. Each tag is either **public** or **internal**. Players know every public tag from the start.
- A cost names the materials the build is visibly made of, such as "any Wood". A tag never changes an item, mob, map or DataStore ID.
- Start with materials, crafting and Personal Realm costs, which unblocks those two specs. Add prestige, quests, filters and affixes afterward.
- Keep definitions and amounts in their current files. Store no tags on saved items.

## 1. What ships today versus what the docs say

Current behavior below was checked against the Bible, decisions and repository [1, 2, 3]. Paths below are relative to `games/extract/` unless they start with `docs/GAME_BIBLE.md`, `docs/bible` or `docs/research`. Code filenames without a folder are in `shared/src/shared/`.

| Area | Built code | Documents and decisions |
| --- | --- | --- |
| Items | `ItemDb.luau` has 99 items, including 14 components and 5 essences under `category = "component"`. Items also have `rarity`, `genres`, `maps`, `bound` and `exclusiveTo`. No Stone | Other item categories mix use (weapon, consumable) with genre (horror, western). D183 and D184; Stone approved by sys_owner on 2026-12-29 |
| Personal Realm costs | `BaseRules.luau` stores one `scrap` number for each of ten purchases, 570 Scrap Metal in total. `BaseService.luau` reads and writes the Scrap Metal stash entry directly | D182 fixes Credit prices at 30,750 Credits in total; D183 requires matching materials |
| Crafting and salvage | `BlacksmithRules.luau` has fixed components by rarity in `CraftItems` and `Yield`, and fixed `RerollItems`. Legendary crafting requires `essence_rune_dust`. `Salvage.luau` maps each found item to exact yields | Reports 06 §4–§5 and 10 §4 and §6 propose matching materials. Legendary crafting now accepts any available essence |
| Loot | Exact item IDs in `LootTables.luau`, both registered maps' `Manifest.luau` files, `Mobs/` and `Factions/` | D55 layers in `LootLayers.luau` and `docs/loot_layers.md` §1–§2 |
| Quests and factions | `Quests/contracts/horror.luau` names mob families such as `gremlin`; several contract and faction files name exact items or materials | `Quests/objectives/eliminate.luau` supports a named mob, any mob, or a named boss knockout |
| Genre matching | `GenreTags.luau` is data-only. Its only callers found are tests | It knows five genres and treats an untagged entry as compatible with all of them |

## 2. Reference comparison: verified facts

| Source | Verified fact | Lesson for Rifters (opinion) |
| --- | --- | --- |
| System Lands first-loop spec §3.21 and report 45 | One master registry; 188 tags in 22 families, 149 of them active. Tags are public, discoverable or internal. Queries combine required, alternative and excluded tags, and recipes can accept a tag instead of one item. Every tag needs a named consumer, and retired IDs remain recorded [4, 5] | Reuse the single registry, recipe inputs by tag, review rules and retirement records |
| System Lands reports 46–50 | They survey game and fiction uses, warn that broad tags can consume rare materials or overlap, keep Roblox data in indexed tables, and define a separate approved set of 19 elements [6–10] | Keep the small, flat structure and indexed lookups |
| Minecraft Java Edition | Item tags group interchangeable items, including for crafting recipes. Recipe pages list groups such as any planks as one ingredient [11, 12] | Let one material input accept several approved materials |
| Diablo IV | Its loot filter changes how drops are displayed and can hide or highlight them [13] | Keep Rifters filters as display choices only; never delete drops |
| Roblox | CollectionService tags apply to instances and replicate to clients. Roblox recommends building for a lower-end baseline device and using events instead of per-frame work [14, 15] | Keep gameplay tags in plain data tables and refresh filters only when data or selections change |

**What Rifters should not copy from System Lands:** gradual discovery, unknown markers, per-player knowledge checks, saved per-item traits, multi-step resolution, its 22 families, its element system, and any of its content or names. None of those are needed for sys_owner's choice.

## 3. Registry design

Create one shared module, proposed as `shared/src/shared/TagRegistry.luau`. It holds tag definitions and a separate assignment table keyed by **content type and existing content ID**, for example item `lumber`. Keeping assignments in one place avoids changing every catalog schema at once. Each content item still has only one set of tags.

**Tag fields:** ID; family; definition; visibility; display label and short description (required for public tags); allowed content types; named consumers (a rule or a named screen filter); and lifecycle (active, planned, retired). Lifecycle only describes content availability to developers. It is not player discovery. A planned tag becomes active in the same change that first uses it and does not appear in filters before then.

**ID rules:** lowercase `family.name`, using letters, digits and underscores. Use plain, meaningful American English. One tag has one meaning; reject synonyms such as a second Wood tag. Display labels may change, but IDs never do. Tags are flat: a broader group is its own explicit tag, not an implied parent. Numbers such as weight, value, damage, level and duration stay as typed fields. A requirement for one exact object uses that object's existing ID. Offer players chips only: Bible 10 disallows text input fields without approval.

**Matching:** every query names its content type and has **all** (every tag), **any** (at least one) and **none** (none of these). All clauses must pass. An empty or unknown query fails; a query that truly means every entry of a type must say so explicitly. Count each entry once and return stable ID order. A current region or other location is a separate typed condition on the event, so a region does not need its own tag.

**Sources of tags:** derive rarity, genre and Realm tags from existing fields through one mapping, so they cannot disagree. Author material and use tags explicitly. Recipes and builds may take construction tags from their output once. Nothing else inherits, and no default tag is guessed for missing data.

**Visibility:** public tags and their descriptions appear immediately on item details and in filters. Internal tags are for developer rules only. Put truly internal data in a server-only module, because anything in shared modules reaches clients. Hidden quests and hidden factions keep their existing access rules: filters, counts and details never reveal a quest or faction the player cannot see. This protects existing content; it does not create hidden tags.

### Starter tags

All are public except **internal**, marked below. The filter or rule in the last column is the required consumer.

| Family | Starter tags | Consumers |
| --- | --- | --- |
| Inventory and use | `use.gear`, `use.consumable`, `use.material`, `use.loot`, `use.essence`, `use.decor`, `use.trophy`, `use.quest` | Character Menu Inventory categories (D177), Stash, Personal Realm |
| Material | `material.wood`, `material.metal`, `material.precious_metal`, `material.stone`, `material.cloth`, `material.leather`, `material.plastic`, `material.glass`, `material.rubber`, `material.paper`, `material.electronics`, `material.mechanical`, `material.chemical`, `material.adhesive` | Costs, repairs, salvage, prestige, Inventory and Personal Realm build filters |
| Rarity | `rarity.common`, `rarity.uncommon`, `rarity.rare`, `rarity.epic`, `rarity.legendary`, derived from existing values (D95) | Loot, recipe and affix filters |
| Realm | `realm.lanterns_rest`, `realm.rust_lands`, `realm.sundered`, `realm.wacky_world`, `realm.neon_spire` | Drop Select, quests, factions, themes, codex |
| Genre | `genre.horror`, `genre.western`, `genre.postapoc`, `genre.cartoon`, `genre.fantasy`, `genre.scifi`, `genre.cyberpunk`, `genre.all` | Loot eligibility, affixes, classes |
| Material source | `source.common`, `source.realm`, `source.region`, `source.mob`, `source.boss` | D184 loot rules, spending protection, Inventory filter |
| Creature | `creature.undead` (planned), `creature.spirit`, `creature.animal`, `creature.plant`, `creature.construct`, `creature.monster` | Quest goals, affixes, bestiary filters |
| Threat | `tier.mob`, `tier.elite`, `tier.boss`, `tier.quest_boss`, `tier.region_boss` | Quest goals and encounter filters |
| Quest | `quest.main`, `quest.side`, `quest.daily`, `quest.weekly`, `quest.deliver`, `quest.explore`, `quest.survive`, `quest.fight` | Quest board |
| Role | `role.combat`, `role.stealth`, `role.support`, `role.gathering`, `role.crafting`, `role.movement`, `role.healing` | Classes, skills, affix filters, skill XP prestige |
| Station | `station.crafting`, `station.storage`, `station.display`, `station.research` | Station and recipe filters, Personal Realm |
| Status | `status.harmful`, `status.helpful`, `status.control`, `status.reveal` | Status display and affix conditions |
| Internal | `internal.noncounting`: excludes training content from quests and rewards; `internal.reward_restricted`: excludes restricted items from exchange | Server rules only |

Premium status should not become a tag that grants gameplay power. If a later cosmetic filter needs it, derive it from the existing premium catalog under Bible 14.

### Example assignments

| Existing content | Proposed tags |
| --- | --- |
| `lumber` Lumber | `use.material`, `material.wood`, `source.common`, `genre.all`, `rarity.common` |
| Proposed Stone `stone` | `use.material`, `material.stone`, `source.common`, `genre.all`, `rarity.common` |
| `scrap_metal`; `precious_metal` | `material.metal`; `material.precious_metal`. Keep these separate because their current values are 8 and 40 |
| `wire` and `electronics`; `duct_tape` | Both `material.electronics`; `material.adhesive`. Use an exact ID where Wire and Electronics are not interchangeable |
| Five essences, such as `essence_lantern_ash` | `use.material`, `use.essence`, `source.realm`, plus the matching Realm and genre. Prospector's Brass and Charged Cell both map to Rust Lands |
| `carnival_ticket_stub`; `bramble_knot` | The first stays `use.loot`. If approved as a regional ingredient, add `use.material` and `source.region`. The second is `use.loot`: salvaging it into Lumber does not make it a Wood crafting input |
| `bandage`; `quest_item`; gear `padded_coat` | `use.consumable`, `role.healing`; `use.quest`; `use.gear`, and `material.cloth` if its final model is cloth |
| Stash, Craft station, Trophy Pedestal; hub Blacksmith and Researcher | `station.storage`; `station.crafting`; `station.display`; `station.crafting` and `station.research`, plus visible construction materials |
| Region `forest_cabin`; region `rust_junction` | `realm.lanterns_rest`, `genre.horror`; `realm.rust_lands`, `genre.postapoc`. A Realm entry carries its own Realm tag and all of its genres |
| `dust_coyote`; `thornling`; `thornmother` | `tier.mob`, `creature.animal`; `tier.mob`, `creature.plant`; `tier.region_boss`, `creature.plant` |
| `phantom_bride`; `gremlin`; `killer_doll`; `training_dummy` | `tier.elite`, `creature.spirit`; `tier.mob`, `creature.monster`; `tier.elite`, `creature.construct`; `internal.noncounting` |
| Quests `horror_gremlin_cull`; `horror_trailhead_watch` | `quest.daily`, `quest.fight`; `quest.daily` |
| Factions `horror`, `western` and `postapoc`; classes `lamplighter` and `knight` | The Lantern Wake: Lantern's Rest; both Ashfall Union IDs, `western` and `postapoc`, remain separate and map to Rust Lands. Lamplighter: `role.combat`, `role.support`; Knight: `role.combat` |
| Skills `foraging`, `smithing`, `stealth`; Lamplighter skill `kindle` | `role.gathering`; `role.crafting`; `role.stealth`; `role.healing` |
| Statuses: the slowing effect of the Trapper's trap; the Runebound Sorcerer's revealing mark; Healing over time from `kindle` | `status.harmful`, `status.control`; `status.harmful`, `status.reveal`; `status.helpful` |

Existing quests illustrate the quest mapping without changing their IDs: `horror_gremlin_cull` is a daily fight for the Lantern Wake, and the capture contracts are holding or collecting objectives. Map existing daily and weekly fields to quest tags; add main or side tags from the content that defines each questline. The first region main questlines still have no faction-rank or random-loot requirement (D167 and report 13).

The Hollowed Townsfolk file says the game text never labels them as anything other than cursed locals. Do not assume any current creature is undead. Proposed undead membership is question 2.

## 4. Consumers

### Material-matched crafting costs (D183)

Each input is either an exact item ID or a tag query, with a whole-number quantity that the crafting or Personal Realm spec will set after owner approval. Every matched input must also require `use.material`. Record the visible construction materials on each build, and reject a recipe whose paid materials are not in that record.

- **Wooden trail bench** (report 10 §6): one input, all `use.material` + `material.wood`. It accepts Lumber, and any later Wood material explicitly approved as interchangeable. It never accepts Cloth or Scrap Metal.
- **Craft station:** all Wood, all Metal and all Mechanical inputs, as three separate lines. The player sees Wood, Metal and Mechanical Parts, matching the wooden bench, metal anvil and tools.
- **Trophy Pedestal:** Stone plus Precious Metal.
- **Legendary gear:** its normal material lines plus one line requiring `use.essence`, which accepts any available essence.
- **Repairs:** use the material tags of the damaged part, following D46.

Recipes also carry their tier as a number. The hub offers only beginner/tier 1 recipes; higher recipes require the Personal Realm Craft station. Combat skill limits gear, up to Legendary at 85. Tags only describe these entries; the tier, skill and station checks remain separate.

**Spending rules:** one matching item always counts as one unit. The player can choose stacks manually. Automatic payment uses the lowest-value common material first, then stable item ID. Never automatically spend rare regional, mob or boss materials, essences, equipped gear or quest items; essences are automatic only on an essence line. Exclude bound quest items everywhere, and keep the existing permissions for bound booster Cloth in decorations. Allocate exact inputs first, then queries with the fewest options, checking the whole list before the server removes anything. If any line is short, change nothing. Show the exact items before confirming. If materials are missing, point to the fixed **2:1 value** hub exchange; the registry does not set exchange bundles.

### Regional and Realm materials (D184)

Keep Rarity separate from source specificity. A Common Wood item and a rare regional material can both be Wood, but they are not automatically interchangeable in automatic payment.

- Each region or Realm has a preference list of queries with weights. For example, Forest Cabin can prefer Wood and Rust Junction can prefer Mechanical and Electronics, following report 06 §3. Stone carries `source.common` and `genre.all`, so every region includes it.
- A rarer Realm material carries `source.realm` and its Realm tag, such as Lantern Ash for Lantern's Rest.
- A rare regional, mob or boss material carries `source.region`, `source.mob` or `source.boss`, plus a **typed source reference** to the exact region, mob or boss ID. Example: if Wisp Glass becomes a Forest Cabin material, tag it `source.region` and point it to `forest_cabin`. Boss-only materials remain optional cosmetic ingredients, as report 06 proposes.

Apply preferences after the existing loot layers, as report 06 §3 describes. Expand a tagged loot pool into exact item rows at load time using sorted IDs, so the server still creates ordinary items. Preserve empty rolls and roll counts. Do not let a broad tag substitute a restricted regional material into another region. Amounts and distributions remain for sys_owner.

### Prestige bonuses

A prestige bonus stores its own bonus ID and names a target query. Examples: **material yield** for Wood (all `use.material` + `material.wood`); **skill XP** for gathering skills (all `role.gathering`); or a small combat bonus. Character XP and Credits need no material target.

The owner's general prestige rules remain: reset character level and Personal Realm upgrades; gates at levels 15, 35, 50, 70 and 100; after the fifth prestige, swap one earlier bonus without stacking. Apply each bonus once per event, even if the item matches several tags, and keep existing caps. Reject any prestige target that changes FP. Character XP still comes from loot value and raid actions. Faction FP stays capped at 600 per faction per week, and the Convergence still requires any three factions at rank 4.

### Quest goals

Example: **Defeat 5 undead** = enemy query all `creature.undead`, count 5. If the lead later approves two undead mobs, a defeat of either counts, and a creature matching the query appears in the quest details. Count final defeats once per enemy; keep existing knockout objectives separate. Validate that the player can find matching enemies in the quest's unlocked scope.

Because D143 gives no quest credit for mob kills at launch, the first tagged objective should be a collection goal that fits current rules, such as **extract with Wood materials**, or a named boss objective. Keep exact IDs for unique quests and the Marked Parcel. Commit progress under the existing extraction rules. Faction rewards remain FP.

### Loot filters and affixes

- **Inventory filter:** Materials + Wood + Lantern's Rest narrows the list. Rarity filtering uses the five plain names.
- **In-raid filter:** only changes the display. Always show quest items and materials for a tracked recipe, following report 05. Loot drop rolls and pickup validation are unchanged.
- **Affixes:** give each existing affix an eligibility query. For example, `quiet` remains allowed on all Weapon, Armor and Relic gear; a later repair-related or material bonus could require all `use.gear` + `material.wood`. Keep the existing affix IDs, saved rolls, slot checks and combined caps in `GearAffixes.luau`. An affix may add a public tag for filtering, such as `role.stealth` for `quiet`, `ambush` and `prowl`, derived from the saved affix ID rather than saved again.

## 5. Retrofit plan

| Stage | Change | Exit check |
| --- | --- | --- |
| 1. Registry, first | Add the registry and assignments for every item, gear base and Personal Realm build. Generate rarity, genre and Realm tags from existing fields. No gameplay change | Every required entry has tags; frozen ID snapshot recorded |
| 2. Costs | Let recipes accept either an exact item or a tag query. Convert existing exact costs into one-item rules first. Then replace Personal Realm and Blacksmith costs with the approved matching-material costs | Old conversions produce identical costs; new costs follow D183; existing purchases stay owned without refunds or extra charges |
| 3. Other systems | Tag mobs, bosses, regions, quests, factions, classes, skills and statuses. Add filters, then prestige and affix uses | Each quest preview lists the same enemies as before unless sys_owner approves a broader goal |
| 4. Loot and cleanup, later | Use tag pools for approved D184 distribution. Run the economy simulation. Remove unused legacy readers only after all consumers have moved | Same loot behavior for equivalent conversions; new distribution separately approved |

Each stage should be shippable on its own because merging to main publishes to Dev. Keep exact IDs wherever the design really means one item.

**GenreTags:** turn it into a compatibility adapter over the new registry, keeping its function names and module for current callers and tests. Map existing `all` to `genre.all` and each existing genre to its `genre.*` tag. During migration, preserve its old behavior for old inputs, including treating omitted genres as universal. New registry assignments must state `genre.all` explicitly. Add Sci-Fi and Cyberpunk only to the new registry first, because existing tests tie `GenreTags.Genres` to the five map genres in `ManifestSchema.luau`. Extending map genres later needs its own reviewed change. Never change Rust Lands' existing genres or theme IDs.

## 6. Validation and governance

ops_admin reviews ordinary tags within an approved family. A new family, a change in visibility, or a change to the meaning of a tag that affects spending needs sys_owner approval. Changing which items carry a material tag is also a gameplay change: the pull request lists every affected recipe, quest, bonus and filter.

| Check | Failure condition |
| --- | --- |
| Known tags | Any assignment, query, affix, prestige target or filter uses an undefined, retired or not-yet-active tag |
| Useful tags | An active tag has no existing rule or named filter, or no content carries it. A planned tag must name its intended future use |
| Permanent IDs | Compare an append-only ledger with the previous main. A tag or content ID disappears, changes meaning, or is reused. Retired IDs stay in the ledger forever |
| Aliases | An alias collides with an active ID or points nowhere. Preserve `ItemDb.Aliases` behavior; do not rename existing content |
| Structure | Duplicate tags, disallowed content type, missing public description, inheritance beyond one step, or internal tags exposed to a public filter |
| Consumption | A crafting input has no reachable source; a cost includes a material absent from the build; a required rare material is unavailable; salvage, crafting and exchange create value |
| Consistency | Derived tags differ from their source fields; a quest has no reachable target; a prestige bonus targets FP |

Run these locally before pushing and in the pull request's `pr-gate` workflow: a new automatically discovered Lune spec for registry and data checks, plus a separate CI comparison against the base branch for permanent IDs. Add new tests without editing existing ones, as Bible 11 requires. At server start, run the same registry checks once; if they fail, disable only the affected crafting or purchase actions and log the error rather than accepting a broad match. Run `economy_sim` whenever a tag change alters costs or drops.

## 7. Phone and Xbox filter chips

- **Layout:** keep the D177 Character Menu tabs and its Inventory categories: **Gear, Consumables, Materials, Loot**. Under the active category, show one row: **All**, up to **3** contextual chips, and **More filters** (proposed). More filters replaces the current view with a filter view through the existing navigation, rather than stacking boxes, which Bible 9 discourages.
- **Limits (proposed):** up to **4** selected chips in total, chosen from public tags only. Item cards show at most **2** chips; the detail view shows every public tag. Use words and simple shapes, never color alone, and keep rarity colors for loot UI.
- **Combining:** chips in the same family use **OR**; different families use **AND**. Wood or Stone, plus Lantern's Rest, shows materials that are Wood or Stone and belong to Lantern's Rest. For Realm item filters, also include `genre.all` materials, since those can appear there. Always provide **Clear all** and a result count. Empty results say "No matching items."
- **Phone:** design for 1024 × 473 landscape, with touch targets of at least 44 px, clear of movement and action controls. Allow larger text to wrap without clipping.
- **Xbox:** D-pad and stick move focus down from chips to results. Opening the panel focuses its first visible control; add filters after a predictable first entry, or focus **All**. A toggles, and B closes the filter view and returns focus to **More filters**. LB and RB still switch Character Menu tabs. If filtering removes the focused item, move focus to the first remaining item or to Clear all. Keep the 5% TV-safe margin and console text floor of 18. Add no new bindings for Start or Select.

## 8. Performance budget

All targets are proposals to measure on a lower-end Android phone.

| Measure | Proposed budget |
| --- | --- |
| Size | Up to 200 tags and 1,500 tagged definitions; at most 12 resolved tags per definition |
| Memory | At most 1 MB for the registry and both indexes, on the client and separately on the server |
| Load | Build indexes once at load, within 10 ms |
| Queries | Inventory or Stash filter refresh within 2 ms at the 95th percentile; combat checks only the tags of the entities involved |
| Saves | 0 bytes for definition tags |

Index definitions to their tags and tags to definitions, then freeze the tables. Refresh a list only when its contents or filters change. Do not attach registry tags to world instances. Profile v10 stays as it is for items: existing IDs, stacks and affixes remain unchanged. A later prestige bonus can save its bonus ID; if the player chooses a material family for that bonus, save only that chosen tag ID with the prestige record. Keep filter selections for the current session at first, so filters add nothing to saves either. If persistent filters are wanted later, ask sys_owner separately.

## 9. Handoff to crafting and Personal Realm specs

Both specs can refer to this report and need only the following:

1. **Crafting spec:** assign each material, essence and gear base its construction tags; write each recipe as exact or tagged inputs; state quantities after approval; set tier 1 versus Personal Realm Craft station; describe payment, essence, exchange and repair behavior; and list the validation cases above.
2. **Personal Realm spec:** record the visible materials of every station, upgrade and decoration; map existing purchase IDs in `BaseRules.luau` to cost lines; replace the single Scrap Metal payment with one server transaction; preserve D182 Credit prices and existing owned builds; tag decorations and trophies for build filters; and map the seven existing theme IDs to five Realms. Prestige resets should remove upgrades without changing saved decoration or catalog IDs, as the prestige spec defines.

Neither spec needs to wait for the later quest, affix or codex stages.

## 10. Conflicts found

1. **Costs:** `BaseRules.luau` and `BaseService.luau` still charge only Scrap Metal, unlike D183. D182 leaves replacement material amounts pending.
2. **Legendary essence:** `BlacksmithRules.luau` `CraftItems` requires Rune Dust; sys_owner's 2026-12-29 answer accepts any available essence.
3. **Stations:** Bible 3.18 and D174 make the Hub Blacksmith the single station for gear, and report 10 §4 says every personal recipe is also available at the hub. The latest owner answer limits the hub to beginner/tier 1 recipes. Follow the latest answer and flag the wording for correction.
4. **Quest kills:** D143 and Bible 3.13 give no quest credit for mob kills at launch, while `Quests/contracts/horror.luau` contains mob-kill contracts. No current file labels a creature undead.
5. **Genres:** `GenreTags.luau` covers five genres and treats untagged entries as universal; D167 also names Sci-Fi and Cyberpunk. Rust Junction is post-apocalyptic inside Rust Lands, so genre and Realm must remain separate.
6. **Materials:** `ItemDb.luau` has no Stone yet. Some existing keepsakes salvage into materials but are not themselves crafting materials.
7. **Skills:** `SkillLevels.luau` still caps skills at 50, below the Legendary requirement of 85. Tags do not change this cap.

## 11. Recommendations

| Order | Recommendation |
| --- | --- |
| First | Approve the registry, public/internal visibility and material tags; then write the crafting and Personal Realm specs against them |
| First | Add the registry, assignment ledger and validation before converting any costs |
| Later | Add inventory and Personal Realm filters when those conversions are stable |
| Later | Extend to prestige, quests, affixes and loot distribution |

## 12. Open questions for sys_owner

1. **How should other materials substitute within a family?**
   - A. One for one, only among materials explicitly tagged as interchangeable; keep Precious Metal separate (recommended).
   - B. Every recipe uses exact item IDs, and tags only drive filters.
   - C. Allow any material of the same family, including rare and precious ones, automatically.
   - D. Weight different materials by value within a recipe.
2. **Which creatures should count as undead?**
   - A. Introduce Undead only when a creature is explicitly designed as one; start tagged quests with Wood collection (recommended).
   - B. Label Hollowed Townsfolk and Prospector Husks as undead.
   - C. Label Phantom Bride and the Shade as undead spirits.
   - D. Do not add an Undead tag.
3. **Should mob kills count toward tagged quests?**
   - A. Keep D143 for now and use collection or boss objectives (recommended).
   - B. **Changes D143:** allow tagged mob-kill quests at launch.
   - C. Allow them only as optional weekly contracts.
   - D. Decide after the first playtest.

## Sources

1. Rifters Game Bible, rev 50. <https://github.com/systematic-creator/rifters/blob/9519265a6c6d3a4f38c56b2bd853cb9eb89b61ff/docs/GAME_BIBLE.md> (checked 2026-12-29).
2. Rifters decisions D1–D184. <https://github.com/systematic-creator/rifters/blob/9519265a6c6d3a4f38c56b2bd853cb9eb89b61ff/games/extract/docs/DECISIONS.md> (checked 2026-12-29).
3. Rifters research reports 01–21. <https://github.com/systematic-creator/rifters/tree/9519265a6c6d3a4f38c56b2bd853cb9eb89b61ff/docs/research> (checked 2026-12-29).
4. System Lands first-loop spec, section 3.21. <https://github.com/systematic-creator/system-lands-rbx/blob/8cdd4b7295794b3741f845dade84bf1f2e161d5b/docs/design/first-loop-spec.md> (checked 2026-12-29).
5. System Lands 45 — Universal tag registry. <https://github.com/systematic-creator/system-lands-rbx/blob/8cdd4b7295794b3741f845dade84bf1f2e161d5b/docs/research/45-universal-tag-registry.md> (checked 2026-12-29).
6. System Lands 46 — Tag systems in games. <https://github.com/systematic-creator/system-lands-rbx/blob/8cdd4b7295794b3741f845dade84bf1f2e161d5b/docs/research/46-tag-systems-in-games.md> (checked 2026-12-29).
7. System Lands 47 — Tag mechanics in LitRPG. <https://github.com/systematic-creator/system-lands-rbx/blob/8cdd4b7295794b3741f845dade84bf1f2e161d5b/docs/research/47-tag-mechanics-in-litrpg.md> (checked 2026-12-29).
8. System Lands 48 — Tag coverage and usage patterns. <https://github.com/systematic-creator/system-lands-rbx/blob/8cdd4b7295794b3741f845dade84bf1f2e161d5b/docs/research/48-tag-coverage-and-usage-patterns.md> (checked 2026-12-29).
9. System Lands 49 — Tag system technical design on Roblox. <https://github.com/systematic-creator/system-lands-rbx/blob/8cdd4b7295794b3741f845dade84bf1f2e161d5b/docs/research/49-tag-system-technical-design-roblox.md> (checked 2026-12-29).
10. System Lands 50 — Elemental taxonomy. <https://github.com/systematic-creator/system-lands-rbx/blob/8cdd4b7295794b3741f845dade84bf1f2e161d5b/docs/research/50-elemental-taxonomy.md> (checked 2026-12-29).
11. Item tag (Java Edition) — Minecraft Wiki. <https://minecraft.wiki/w/Item_tag_(Java_Edition)> (checked 2026-12-29).
12. Crafting/Materials — Minecraft Wiki. <https://minecraft.wiki/w/Crafting/Materials> (checked 2026-12-29).
13. Loot Filters — Diablo 4 Wiki, Fextralife (secondary guide). <https://diablo4.wiki.fextralife.com/Loot_Filters> (checked 2026-12-29).
14. CollectionService — Roblox Creator Hub. <https://create.roblox.com/docs/reference/engine/classes/CollectionService> (checked 2026-12-29).
15. Design for performance — Roblox Creator Hub. <https://create.roblox.com/docs/performance-optimization/design> (checked 2026-12-29).

Checks skipped: live play on Android and Xbox, performance measurements, running the game tests and economy simulation, and line-by-line inspection of every mob and faction reward table.
