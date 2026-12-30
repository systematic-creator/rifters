# Loot layers, components and salvage

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](DECISIONS.md). Building waits for signed-off specs.
>
> - **D293 Reach of the 0.1% Legendary roll.** The 0.1% random Legendary roll (D227) covers **containers and elite or boss gear drops, not common mobs**. *Lead interpretation, pending owner change:* it rolls once per container and once per elite or boss gear drop, draws from a chosen pool of Legendary gear set in the loot spec, leaves named genre legendaries with region bosses (D71, D226), and excludes the tutorial.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D191 Stone.** Add **Stone** as a common material in every region. A narrow exception to D123's "no new material".
> - **D192 Phase 1 material total.** Personal Realm Phase 1 costs **285 material units** in total, with the same supply (the regional distribution proposed in research 06). This sets the total under D183 and replaces D182's 570 Scrap Metal; D182's Credit prices stay. The split per purchase is set in the crafting spec. *Design note:* 285 is about twice the 127 units the proposed supply was sized for, so pacing will be slower or drop rates need tuning.
> - **D193 Legendary essences.** Legendary crafting still needs an essence but accepts **any available essence**, so an unreleased Realm's essence (such as Rune Dust) cannot block it.
> - **D194 Hub material exchange.** A fixed, game-run **hub exchange at 2:1 value** is the fallback for missing materials: the player gives twice the value received. This is not player trading. *Design note:* bound booster Cloth, premium items and quest items stay excluded, as research 06 proposed and Bible 14 requires.
> - **D212 One tag registry.** Rifters gets **one general tag registry**, modelled on System Lands but **without gradual discovery**. It is researched and specified **before** the crafting and Personal Realm specs. Details in research 22 stay proposals except where D282 to D284 decide them.
> - **D225 Gear drops on top.** Gear drops are **added on top of current loot**. *Design note:* needs an economy simulation.
> - **D227 0.1% Legendary chance.** Some Legendary loot also has a **0.1% chance on loot generation or gear drops**. Which items and sources qualify is an open item (research 24). *(2026-12-29: see D293.)*
> - **D249 Materials tab.** Stored materials go in a **separate materials tab**.
> - **D282 Material substitution.** Materials substitute **one for one, only among materials tagged interchangeable**. **Precious Metal** stays separate.

> **Rev 50 update (2026-12-29):** builds cost matching materials (D183), and regions and Realms favour certain materials, with rarer genre, region, mob and boss materials (D184). There are **14 components and 5 essences**; "Scrap" means Scrap Metal (D123).


> **Now bosses (D67, D71):** the "killer" pool is the **boss** pool. Loot improves by tier (elite, boss, quest boss, region boss; shares in D105) within the D31 farm caps, and region bosses guard their genre's legendary. The western legendary is the Golden Railroad Spike, guarded by the Trapper (D101). [`bosses.md`](bosses.md) section 5.
> Design and phasing. **Built:** components and essences in `ItemDb`, `LootLayers.luau` and `Salvage.luau` (see [`status.md`](status.md)). The owner's direction (t77u, 2026-12-07): general loot that can be found on almost every map, genre loot tied to a world's genre, some map-specific loot, related loot pools for mobs and for killers, and loot made of **base components** (cloth, plastic, glass, scrap, lumber and so on) that it can be broken down into, as in ARC Raiders.
> Read [`GAME_BIBLE.md`](../../../docs/GAME_BIBLE.md) sections 3.5 (containers), 3.6 (loot), 3.7 (economy) and 10 (content rules) first. Bases, crafting and caps are in [`base_plots.md`](base_plots.md). Levels, stats and skills are in [`progression.md`](progression.md).

## 1. Loot layers: three world layers and two drop-source pools (D55)

The three **world layers** (general, genre, map) are the container part; **mob** and **killer** (the boss pool) are drop-source pools. Everything breaks down into base components. The shares and the planned `LootLayers` module below are unchanged.

Every loot roll on a raid map is drawn from up to five **layers**. A layer is a set of items, picked from the `genres` tags `ItemDb` already has (`OT-143`) and one new optional field, `maps`.

| Layer | What is in it | How an item joins it | Where it drops |
|---|---|---|---|
| **General** | Supplies, consumables, components and plain valuables that make sense anywhere: cloth, scrap, batteries, bandages, canned food, old coins | `genres = { "all" }` | Every map, every container type, most mobs |
| **Genre** | Items that belong to one world: horror keepsakes, western goods, post-apoc salvage, cartoon toys, high-fantasy relics | `genres = { "<genre>" }` (one or two genres) | Maps whose `MapList.genre` matches; rift-storm variants by their genre mix (`maps_genres.md` section 4) |
| **Map** | A few signature items per map or region (for example a sealed assay ledger in Dust Creek, a carnival ticket stub in Slasher Town) | new optional `maps = { "<mapId>" }` or `maps = { "<mapId>:<regionId>" }` | Only that map or region, low weight |
| **Mob** | Each mob family drops things that fit what it is (a Gremlin drops wire, buttons and batteries; a Prospector Husk drops scrap and an old coin) | the mob's own `loot` table in `Mobs/<id>.luau` (it already exists) | Mob kills (`MobLoot`) |
| **Killer** | Each killer has its own finish and knockout pool (the Trapper drops chain links and rusty trap parts; the Phantom Bride drops lace and a locket) | a new `loot` field on `Killers/<id>.luau`, replacing the per-map `killer_<map>` tables | Knockout pots and final-death loot (`KillerLoot`) |

### 1.1 Layer shares in a container roll

A container or loot spot rolls its table once per `rolls` as today. The **target share of each layer** in a map's composed tables (weight, not value):

| Layer | Target share | Range the test allows |
|---|---|---|
| General (including components) | 55 % | 45 to 65 % |
| Genre | 30 % | 22 to 38 % |
| Map | 8 % | 4 to 12 % |
| Nothing (empty roll) | the table's existing empty weight | unchanged |

Mob and killer pools are separate tables, not shares of a container roll. A new **container affinity** row in `ContainerTypes` can tilt the mix: a toolbox favours scrap, wire and mechanical parts; a cabinet favours glass and chemicals; a fridge favours food; a safe or cash box favours valuables. Affinity changes **which** item a roll gives, never how many rolls a container gets (containers still add no loot, bible 3.5).

### 1.2 Composition: `LootLayers`

A pure module `shared/src/shared/LootLayers.luau` builds each map's tables at load from the layers, the map's genre and the container affinity: `LootLayers.compose(mapId, regionId, tableName) -> LootTable`. `LootTables.luau` keeps its named tables as the **base weights**, so a map that does nothing gets today's loot. Maps keep `defaultLootTable` and `lootTableOverrides`.

### 1.3 Level and tier (t80u)

Loot also scales with **region tier** and **enemy level** ([`enemy_levels.md`](enemy_levels.md) section 5): a container's expected value is `1 + 0.10 * (T - 1)` times tier 1's (at most 1.60); mob and killer pools use a loot tier `t = 1 + floor((level - 1) / 8)` (at most 6) with a value factor of `1 + 0.08 * (t - 1)` (at most 1.40). The extra value goes to the **general and component layers**, never the genre layer (the FP-bearing part, held at the tier-1 amount), and items' values and salvage yields never change. A player far above the region's band earns `taper(d)` of every roll (`enemy_levels.md` section 6.2).

## 2. Base components

*Status (OT-176): in code.* The 10 new components and 5 essences are in `ItemDb` (category `component`, stack 20) with `LootModels` entries; the four old materials changed category (and stack to 20) only. To fit the existing rarity value bands, `plastic` and `paper` are worth **5** (not 4 and 3), `leather`, `mech_parts` and `chemicals` are **common**, and `precious_metal` and the essences are **uncommon** (values as listed). Components have low-weight rows in `common_room`, `storage`, `valuables` and `western_room` (each table's expected value within 3 %); essences are weight-0 reference rows in the boss tables. The table below now shows the values in `ItemDb` (rev 50); the earlier draft had plastic 4, paper 3, leather, mech_parts and chemicals uncommon, and precious_metal and essences rare.

Components are ordinary stackable items (`category = "component"`) that are **found, salvaged, generated at a base and spent on building and crafting**. They have a small trader value (so they are never worthless), a low weight and a stack of 20. **Components cannot be bought anywhere**, not in the General Store and not in faction shops. Four of them already exist as `material` items; their ids are permanent and they change category only.

| Component | Id | Exists? | Rarity | Trader value | Weight | Typical sources |
|---|---|---|---|---|---|---|
| Cloth | `cloth` | yes | common | 5 | 1 | general loot, curtains, plush, lace |
| Scrap metal | `scrap_metal` | yes | common | 8 | 2 | general loot, tools, weapons, cans |
| Electronics | `electronics` | yes | uncommon | 30 | 2 | radios, cassettes, data drives |
| Duct tape | `duct_tape` | yes | common | 9 | 0.5 | general loot |
| Plastic | `plastic` | yes | common | 5 | 1 | toys, tapes, cans, bottles of water or soda (never alcohol) |
| Glass | `glass` | yes | common | 5 | 1 | lanterns, mirrors, photos, lenses |
| Lumber | `lumber` | yes | common | 6 | 2 | crates, furniture, handles, signs |
| Wire | `wire` | yes | common | 6 | 1 | electronics, fences, lamps |
| Rubber | `rubber` | yes | common | 5 | 1 | tyres, boots, toys |
| Leather | `leather` | yes | common | 10 | 1 | belts, holsters, saddles, book covers |
| Paper | `paper` | yes | common | 5 | 1 | letters, playbills, ledgers, film sleeves |
| Mechanical parts | `mech_parts` | yes | common | 14 | 2 | clocks, watches, music boxes, traps |
| Chemicals | `chemicals` | yes | common | 12 | 1 | cleaning supplies, film, lantern oil (**never alcohol**: no spirits, wine or beer anywhere, in item names, icons or yields) |
| Precious metal | `precious_metal` | yes | uncommon | 40 | 1 | gold watches, Credits, lockets, jewellery |

**Genre essences** (uncommon, one per genre, for advanced recipes; by design they come from salvaging genre items and from that genre's bosses). *In code today* the only source is salvaging some found items (`Salvage.luau`): essence rows in boss tables have weight 0, and boss finish loot uses separate lists. Neon Spire has no essence.

| Genre | Essence | Id | Rarity | Value |
|---|---|---|---|---|
| horror | Lantern Ash | `essence_lantern_ash` | uncommon | 45 |
| western | Prospector's Brass | `essence_brass` | uncommon | 45 |
| post-apoc | Charged Cell | `essence_cell` | uncommon | 45 |
| cartoon | Toon Putty | `essence_putty` | uncommon | 45 |
| high fantasy | Rune Dust | `essence_rune_dust` | uncommon | 45 |

All of them have part-built models like every item (`LootModels`, at most 6 parts, no Neon) and generated icons.

## 3. Salvage

At a **salvage bench** (one in the hub plaza in phase 1, and one on every player base in phase 2) a player breaks an item from the stash into components. The server owns the yield table and does the work; the client only asks.

### 3.1 Yields

Each non-component item gets a `salvage` entry in a pure data module `shared/src/shared/Salvage.luau` (not in `ItemDb`, so a yield change never touches item data):

```
crowbar = { scrap_metal = 3, rubber = 1 },
music_box = { mech_parts = 1, lumber = 1, glass = 1 },
gold_watch = { precious_metal = 1, mech_parts = 1, glass = 1 },
porcelain_doll = { cloth = 2, glass = 1 },
mine_lantern = { scrap_metal = 1, glass = 1, chemicals = 1 },
```

Every yield is fixed (no random rolls in phase 1), shown before the player confirms, and grouped by what a player would expect the thing to be made of.

### 3.2 Rules that stop salvage loops

These are tested invariants, not guidelines:

1. **Salvage is worth less than selling.** For every item, the trader value of its yield is **at most 60 %** of the item's own `value`. Salvage is for crafting and building, not a better way to sell.
2. **No buy-and-salvage loop.** For every item the General Store or a faction shop sells, the yield's trader value is at most **50 % of the lowest Credit price** it can be bought for, and FP-bought items (bound) **cannot be salvaged**.
3. **Bound and crafted items cannot be salvaged** (template weapons, questline finales, crafted gear and anything with `exclusiveTo`), **except broken crafted gear, which returns 50 % of the components it was crafted from** (D50, [`gear.md`](gear.md) section 4).
4. **Components cannot be salvaged** and cannot be bought.
5. **Weapon instances:** salvaging an instanced weapon (D33) consumes that instance; its affixes give nothing extra.
6. Salvage is a **hub or base action only**, never in a raid; it is rate-limited and checked like a sell.

### 3.3 Economy check

`tools/economy_sim.luau` gets a salvage model (a share of each archetype's extracted items is salvaged instead of sold). Because of rule 1 a player who salvages earns **fewer** Credits; components only matter because bases and crafting turn them into progress. The phase-1 PR must show Credits per day **not above** the baseline in `economy.md` for any archetype.

## 4. Migration from today's data

| Today | After | Notes |
|---|---|---|
| `ItemDb` items with `genres` tags (OT-143) | Unchanged; the genre layer reads `genres`. New optional `maps` field for map-specific items. Category `material` becomes `component` (ids permanent). | No id changes. `ItemDb.Aliases` stays the only rename path. |
| `LootTables` named tables | Kept as base weights. `LootLayers.compose` adds the genre and map layers and the container affinity. | A test checks every map's **expected value per loot spot** stays within ±3 % of today, so the economy is neutral at launch. |
| `ContainerTypes` | Each type gains an optional `affinity` row. | Containers still add no loot. |
| Mob `loot` tables | Kept, reviewed so each mob drops "related" items and components (section 1). | Mob credit and `MobLoot` unchanged. |
| `killer_<map>` tables in `LootTables` (read by `KillerLoot.lootTableFor`) | A `loot` field per killer in `Killers/<id>.luau`; `KillerLoot` reads it and falls back to the map table if absent. | The knockout pot size (24 Credits) and finish rules are unchanged. |
| Genre loot for post-apoc, cartoon and high fantasy | Today only one or two items each. A genre pack of 6 to 8 items per genre, valued in the existing rarity bands, with models and salvage yields. | Content must pass the 13+ and alcohol rules (no wine, ale, spirits, flasks, kegs or tankards; fantasy "potions" are tonics and draughts as today). |

## 5. Phasing

Phase 1 of the base-and-progression plan is this page: **components, salvage at the hub bench, the five layers and the migration**, with the economy sim. Listings OT-176 to OT-182. Phase 2 and later are in [`base_plots.md`](base_plots.md) section 12.
