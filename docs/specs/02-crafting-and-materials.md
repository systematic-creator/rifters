# Rifters spec 02: Crafting and materials

**Status:** Approved by owner 2026-12-29
**Approved:** 2026-12-29, 6:17 PM AKST, with the answers to Q1 to Q5 below (spec 2 sign-off card). Build listings follow the split in §14.
**Date:** 2026-12-29 · **Checked against:** Game Bible rev 54, decisions D1 to D308
**Scope:** Material-matched costs for Personal Realm Phase 1, Blacksmith gear, upgrades, repairs, enhancement and Alchemy; where each crafting service happens; Stone and regional material supply; the hub exchange; pacing for the 285-unit Phase 1.

*Sources: D46, D50, D55, D61, D123, D174, D179, D181, D182 to D184, D191 to D197, D228 to D231, D248, D249, D282, D290, D297, D298; [spec 01](01-tag-registry.md) (approved); [research 06](../research/06-crafting-and-materials-economy.md); [research 07](../research/07-credits-economy-and-shops.md); [research 22](../research/22-universal-tag-registry.md); [research 24](../research/24-owner-decisions-consistency-check.md).*

## Reading guide

- **What changes for players:** Personal Realm builds and gear cost the materials they are made of, not Scrap Metal for everything. Stone is a new common material. The hub crafts beginner recipes; higher recipes need the home Craft station. Gear can be enhanced in quality, with a risk of degrading or breaking.
- **Numbers:** every amount below is a proposal unless marked **[fixed]**. Amounts marked **[sim]** must be checked by the economy simulation before release (D297).
- **Depends on:** spec 01 jobs T1 to T3 (registry, item assignments, cost planner). The owner signed off on 2026-12-29.
- The five questions in [§12](#12-open-questions) were answered by the owner at sign-off.

## 0. How to read this spec

- **[fixed]** marks a rule that comes straight from an owner decision. Everything else becomes binding at sign-off.
- Code paths are relative to `games/extract/`. `shared/` means `shared/src/shared/`.
- Cost lines use spec 01's form: `{ item = "lumber", n = 18 }` or `{ swap = "swap.essence", n = 1 }`.
- No asset IDs are introduced. Stone uses primitives or an icon chosen later by the lead.

## 1. Goals and scope

**In scope:** the matching rule, Stone, the Phase 1 cost split, gear recipes and services, tier 1 hub recipes, service locations, quality enhancement, salvage, the exchange, regional supply and pacing, the materials tab, and recorded costs for refunds.

**Out of scope:** Personal Realm Phase 2 wings (D250) and decorations, storage upgrade prices, prestige bonus values (spec 3), gear drops, conversion and Credit sinks beyond crafting (spec 5), and the codex.

## 2. Matching rules

1. A build, station, gear piece or recipe costs **only materials it is visibly made of** [fixed, D183]. A wooden item never costs Cloth or Scrap Metal.
2. Mixed objects split their cost roughly by the visible share of each material. Small hidden fasteners add nothing.
3. Higher rarity raises the amount of the same materials. Precious Metal or an essence is added only for a visible trim or inlay.
4. Upgrades and repairs charge only for the parts added or repaired, in the item's own materials (D46).
5. Materials substitute one for one only within a `swap.*` group. Precious Metal is separate [fixed, D282]. Today each group has one member, so every line below names one item.
6. Automatic payment picks the cheapest materials first, with an editable preview [fixed, spec 01 Q3 A]. The server recomputes the plan and removes everything in one transaction, or nothing.
7. At most three materials per ordinary recipe, for phone and Xbox screens.
8. Bound booster Cloth pays only Cloth lines and is never exchanged (D181, D194). Quest items and equipped gear are never spent.

## 3. Materials

### 3.1 Stone

Add **Stone** (`stone`): common in every region, value **5**, stack 20, tags `material.stone`, `swap.stone`, `source.common`, `genre.all` [fixed as a material, D191]. It is not the existing `gemstone`, which is an Epic valuable worth 400 and stays as it is. Stone becomes active in the registry when this spec's first job adds the item.

### 3.2 Catalog

The 14 existing components and 5 essences stay, with permanent IDs. Values used for the exchange: Lumber 6, Scrap Metal 8, Precious Metal 40, Cloth 5, Leather 10, Plastic 5, Glass 5, Rubber 5, Paper 5, Wire 6, Electronics 30, Mechanical Parts 14, Chemicals 12, Duct Tape 9, Stone 5, each essence 45.

## 4. Personal Realm Phase 1 costs

Credits stay exactly as in D182 [fixed]. Pocket Clearing tier 1 stays free. The ten purchases total **285 material units** [fixed, D192].

The split scales research 06's 127-unit proposal (about 2.24 times) and rounds to whole units, keeping each purchase's material mix.

| Purchase | Credits [fixed] | Materials | Units |
| --- | --- | --- | --- |
| Stash (framed chest, metal lid) | 1,500 | 18 Lumber + 5 Scrap Metal | 23 |
| Craft station (wooden bench, metal anvil and tools) | 3,000 | 26 Lumber + 9 Scrap Metal + 5 Mechanical Parts | 40 |
| Pocket Clearing tier 2 (wooden cabin, slate roof and foundations) | 6,000 | 32 Lumber + 22 Stone | 54 |
| Pocket Clearing tier 3 (larger cabin, slate roof and foundations) | 12,000 | 60 Lumber + 42 Stone | 102 |
| Trophy Pedestal 1 (marble, gold trophy) | 500 | 9 Stone + 2 Precious Metal | 11 |
| Trophy Pedestal 2 | 750 | 9 Stone + 2 Precious Metal | 11 |
| Trophy Pedestal 3 | 1,000 | 9 Stone + 2 Precious Metal | 11 |
| Trophy Pedestal 4 | 1,500 | 9 Stone + 2 Precious Metal | 11 |
| Trophy Pedestal 5 | 2,000 | 9 Stone + 2 Precious Metal | 11 |
| Trophy Pedestal 6 | 2,500 | 9 Stone + 2 Precious Metal | 11 |
| **Total** | **30,750** | **136 Lumber, 118 Stone, 14 Scrap Metal, 12 Precious Metal, 5 Mechanical Parts** | **285** |

Check: 23 + 40 + 54 + 102 + 66 = 285. By material: 136 + 118 + 14 + 12 + 5 = 285.

- **Already bought builds stay owned**, with no refund and no extra charge, when the new costs go live.
- **Prestige refund (D290):** each purchase records the Credits and the exact materials paid. A prestige reset refunds **half of each recorded amount**, rounded down per material and per Credit price [sim for rounding]. Items stored in the Stash are never lost; while the Stash is unbuilt they are withdraw-only.
- Builds cannot be dismantled for materials.
- Phase 2 wings (8,000 / 12,000 / 18,000 Credits, D250) get matching materials in spec 3, using these rules.

## 5. Stations and where services happen

| Service | Where | Rule |
| --- | --- | --- |
| Gear crafting, Common | Hub Blacksmith | Tier 1 (§6) |
| Gear crafting, Uncommon and higher | Personal Realm Craft station | Needs the Craft station built (D197); after a prestige reset it waits until the station is rebuilt (D290) |
| Alchemy, Common recipes | Hub Alchemy table (new, small) | Tier 1 |
| Alchemy, Uncommon and higher | Personal Realm Craft station | As above |
| Salvage (found items and gear) | Hub salvage bench and Hub Blacksmith | Stays at the hub [fixed, D298] |
| Repair | Hub Blacksmith | Stays at the hub [fixed, D298] |
| Item-level upgrades | Hub Blacksmith, every rarity | [fixed, D305, Q2 A] |
| Quality enhancement | Hub Blacksmith, every rarity | [fixed, D305, Q2 A]; D229 names the Blacksmith |
| Affix rerolls | Hub Blacksmith, every rarity | [fixed, D305, Q2 A], with level upgrades |
| Material exchange | Hub salvage bench | §9 |
| Research (blueprints, affix discovery) | Hub Researcher | Unchanged (D174) |

The Base Forge, when designed, takes the same gear role at home (D174). Until the Craft station exists, a player can still craft every tier 1 recipe at the hub.

## 6. Tier 1 hub recipes

Tier 1 means **Common** recipes: the nine Common gear bases and three Common Alchemy recipes [fixed, D304, Q1 A] [sim for pacing]:

| Recipe | Station | Materials | Credits |
| --- | --- | --- | --- |
| Common Rift Edge | Hub Blacksmith | 6 Scrap Metal + 2 Leather | 600 × level factor |
| Common Ironbound Club | Hub Blacksmith | 5 Lumber + 3 Scrap Metal | 600 × level factor |
| Common Lantern Hook | Hub Blacksmith | 5 Scrap Metal + 3 Glass | 600 × level factor |
| Common Padded Coat | Hub Blacksmith | 6 Cloth + 2 Leather | 600 × level factor |
| Common Scrap Plate | Hub Blacksmith | 6 Scrap Metal + 2 Duct Tape | 600 × level factor |
| Common Warden Mail | Hub Blacksmith | 4 Wire + 2 Scrap Metal + 2 Leather | 600 × level factor |
| Common Rift Charm | Hub Blacksmith | 4 Glass + 4 Wire | 600 × level factor |
| Common Old Compass | Hub Blacksmith | 4 Mechanical Parts + 2 Glass + 2 Scrap Metal | 600 × level factor |
| Common Rune Stone | Hub Blacksmith | 6 Stone + 2 Paper | 600 × level factor |
| Herbal wrap (Common heal) | Hub Alchemy table | 2 Chemicals + 1 Cloth | 0 |
| Glass tonic (Common heal) | Hub Alchemy table | 2 Chemicals + 1 Glass | 0 |
| Paper ward (Common ward) | Hub Alchemy table | 2 Paper + 1 Chemicals | 0 |

Uncommon and higher versions of the same gear and Alchemy recipes are crafted at the home Craft station. Decorations are Phase 2 or later and belong to spec 3.

## 7. Blacksmith gear

### 7.1 Chosen piece

The player **chooses the base piece before paying** [fixed, D195]. The panel lists the three bases of the chosen slot with their materials, then the rarity. Smithing still gates rarity: Common 1, Uncommon 15, Rare 35, Epic 60, Legendary 85 (D174), with the skill cap at 100 (D196).

### 7.2 Crafting costs

Material counts are 8, 12, 16, 20 and 24 from Common to Legendary, split by the piece's visible materials. Credits stay at 600 / 1,500 / 4,000 / 10,000 / 25,000 times the level factor [sim, D230 may raise prices modestly].

| Base piece | Materials | Common | Uncommon | Rare | Epic | Legendary |
| --- | --- | --- | --- | --- | --- | --- |
| Rift Edge | Scrap Metal / Leather | 6 / 2 | 9 / 3 | 12 / 4 | 15 / 5 | 18 / 6 |
| Ironbound Club | Lumber / Scrap Metal | 5 / 3 | 7 / 5 | 10 / 6 | 12 / 8 | 14 / 10 |
| Lantern Hook | Scrap Metal / Glass | 5 / 3 | 7 / 5 | 10 / 6 | 12 / 8 | 14 / 10 |
| Padded Coat | Cloth / Leather | 6 / 2 | 9 / 3 | 12 / 4 | 15 / 5 | 18 / 6 |
| Scrap Plate | Scrap Metal / Duct Tape | 6 / 2 | 9 / 3 | 12 / 4 | 15 / 5 | 18 / 6 |
| Warden Mail | Wire / Scrap Metal / Leather | 4 / 2 / 2 | 6 / 4 / 2 | 8 / 5 / 3 | 10 / 6 / 4 | 12 / 7 / 5 |
| Rift Charm | Glass / Wire | 4 / 4 | 6 / 6 | 8 / 8 | 10 / 10 | 12 / 12 |
| Old Compass | Mechanical Parts / Glass / Scrap Metal | 4 / 2 / 2 | 6 / 4 / 2 | 8 / 5 / 3 | 10 / 6 / 4 | 12 / 7 / 5 |
| Rune Stone | Stone / Paper | 6 / 2 | 9 / 3 | 12 / 4 | 15 / 5 | 18 / 6 |

- **Legendary** also costs **1 essence of any kind** (`swap.essence`) [fixed, D193, D306, Q3 A], on top of the 24 units. Rune Dust is no longer required.
- Each crafted or upgraded piece records the materials paid, for salvage and refunds.
- Crafted gear stays bound with no trader value until the economy simulation is done.

### 7.3 Item-level upgrades

Each item-level upgrade costs **10% of the crafting price** [fixed, D228]: 10% of the Credit price for that rarity at the piece's current item level, rounded up, and 10% of each crafting material, rounded up, at least 1 of the main material.

| Rarity | Credits at item level 1 | Materials (example: Rift Edge) |
| --- | --- | --- |
| Common | 60 | 1 Scrap Metal + 1 Leather |
| Uncommon | 150 | 1 Scrap Metal + 1 Leather |
| Rare | 400 | 2 Scrap Metal + 1 Leather |
| Epic | 1,000 | 2 Scrap Metal + 1 Leather |
| Legendary | 2,500 | 2 Scrap Metal + 1 Leather |

This replaces the current formula (40 to 640 Credits times the destination level). Legendary upgrades need no essence.

### 7.4 Rerolls

2 units of the piece's main material + 1 of its second material, with current Credits.

### 7.5 Repair

- Full repair: **25% of the piece's crafting materials**, rounded up per material, and **5% of its crafting Credit price**, rounded up [sim].
- A broken piece costs **1.5 times** the full repair (D46). Partial repairs are proportional to missing durability.
- Catalog weapons repair with their salvage materials as a guide; for example the Fire Axe uses Lumber and Scrap Metal.
- Repair is also how a piece broken by enhancement returns to use (§8).

### 7.6 Salvage

- Found items keep fixed salvage yields worth at most 60% of the item's value, and at most 50% of the lowest shop price for shop items.
- Broken crafted gear returns **50% of its recorded materials**, rounded down (D50). Unbroken crafted or bound gear cannot be salvaged.
- Found gear salvages into its own base piece's materials, never more than 50% of that recipe.
- Pieces crafted before the change use their old recipe as the salvage basis.

## 8. Quality enhancement

Quality is the 7-step scale: terrible, bad, poor, average, decent, good, great (D248). A piece with no quality counts as average. Enhancement tries to raise quality by one step; great cannot be enhanced.

Outcomes: **success** (one step up), **no change**, **degrade** (one step down, not below terrible) or **break**. Break means **broken but repairable** (D46, D229), never deleted; the quality stays as it was. Failure protection is never sold for Robux [fixed, D229].

| Current quality | Success | No change | Degrade | Break |
| --- | --- | --- | --- | --- |
| Terrible | 95% | 5% | 0% | 0% |
| Bad | 85% | 12% | 3% | 0% |
| Poor | 75% | 17% | 8% | 0% |
| Average | 65% | 20% | 15% | 0% |
| Decent | 50% | 25% | 25% | 0% |
| Good | 35% | 15% | 32% | 18% |

All rows are **[sim]**. Success falls and the degrade and break chances rise with quality [fixed, D229].

**Safer table (D308, Q5 B):** items below good quality can never break. The drafted break chances for poor (2%), average (5%) and decent (10%) move to **no change**, so success and degrade rates stay as drafted. From good quality up, the row is unchanged (18% break). A break still leaves the item broken but repairable (D46, D229).

Cost per attempt depends on current quality [fixed, D229]: **25% / 30% / 35% / 40% / 50% / 60%** of the piece's crafting materials from terrible to good, rounded up per material, plus the same share of its crafting Credit price [sim]. Enhancement uses the piece's own materials. The result is rolled on the server and shown before confirming as chances, not as a promise.

Quality changes the weapon level cap by -3 to +3 (D49). After conversion (D302), the cap applies only to new upgrades.

## 9. Hub material exchange

A fixed, game-run exchange at the hub salvage bench, at **2:1 value**: the bundle given is worth at least twice the bundle received [fixed, D194]. It is not player trading. Preset buttons show exact amounts before confirming.

| Give | Receive | Input value → output value |
| --- | --- | --- |
| 2 Scrap Metal | 1 Lumber | 16 → 6 |
| 3 Lumber | 1 Stone | 18 → 5 |
| 3 Plastic | 1 Lumber | 15 → 6 |
| 4 Lumber | 1 Scrap Metal | 24 → 8 |
| 4 Scrap Metal | 1 Mechanical Part | 32 → 14 |
| 10 Scrap Metal | 1 Precious Metal | 80 → 40 |
| 2 of one available essence | 1 chosen other essence | 90 → 45 |

Bound booster Cloth, premium items and quest items are excluded. Essences are exchanged only as a fallback.

## 10. Regional supply and pacing

### 10.1 Regional weighting

Regions and Realms favour certain materials [fixed, D184]. Shares are of direct component units from containers, applied after the D55 loot layers. Each row totals 100%. This is the research 06 distribution that D192 keeps.

| Realm / region | Main 25% | Second 15% | Third 12% | Precious Metal / Electronics | Rarer Realm items |
| --- | --- | --- | --- | --- | --- |
| Lantern's Rest: Slasher Town | Lumber | Cloth | Paper | 4% / 4% | Lantern Ash; Carnival Ticket Stub |
| Lantern's Rest: Forest Cabin | Lumber | Stone | Leather | 4% / 4% | Lantern Ash; Wisp Glass |
| Rust Lands: Dust Creek | Stone | Scrap Metal | Leather | 6% / 2% | Prospector's Brass; Prospector Pan |
| Rust Lands: Rust Junction | Scrap Metal | Mechanical Parts | Wire | 2% / 6% | Charged Cell |
| Sundered Realm (planned): Ashgrove Keep | Stone | Mechanical Parts | Lumber | 6% / 2% | Rune Dust; Wayfarer Runestone |
| Sundered Realm (planned): Whisperwood | Lumber | Chemicals | Leather | 4% / 4% | Rune Dust; Moonleaf Resin |
| Wacky World (held): Sprinkle Square | Plastic | Rubber | Cloth | 4% / 4% | Toon Putty; Patchwork Plushie |
| Neon Spire (post-launch) | Wire | Glass | Plastic | 2% / 6% | Prism Filament (later) |

Every other ordinary material gets a 4% floor, so every region still gives every common material, Stone included. The drop-select screen shows each region's three favourites.

### 10.2 Rarer materials

- **Realm essences:** 25% chance of 1 local essence per player on a boss's final defeat, at most 1 per player per raid, plus existing salvage sources [sim].
- **Region materials:** 2% chance on a non-empty container roll in that region [sim].
- **Mob materials:** 1% of eligible drops from selected mobs, inside mob loot caps [sim].
- **Boss materials:** boss trophies for display; any craftable boss material is only for optional cosmetic finishes. Never required for stations, expansions or normal gear.
- Rarer materials are never needed for Phase 1.

### 10.3 Pacing for 285 units

Research 06 sized a target of **12 direct components per successful steady raid** for 127 units, which gave about 36 successful raids, or about 10 days at 3.75 successful raids a day. D192 notes that 285 is about twice that.

Expected direct units per successful raid at 12 components, averaged over the four live regions, against the Phase 1 need:

| Material | Phase 1 need | Per successful raid at 12 | Raids at 12 | Per successful raid at 27 [sim] | Raids at 27 [sim] |
| --- | --- | --- | --- | --- | --- |
| Lumber | 136 | 1.74 | 78 | 3.9 | 35 |
| Stone | 118 | 1.44 | 82 | 3.2 | 37 |
| Scrap Metal | 14 | 1.44 | 10 | 3.2 | 4 |
| Precious Metal | 12 | 0.48 | 25 | 1.1 | 11 |
| Mechanical Parts | 5 | 0.81 | 6 | 1.8 | 3 |

**Approved [sim] (D307, Q4 A):** raise the direct-component target from 12 to **about 27 per successful steady raid**, by converting some non-component rolls rather than adding rolls, keeping the regional shares. Full Phase 1 then takes about **37 successful raids**, about 10 days for a steady player, the same pace research 06 aimed for. Salvage and mob drops shorten this; spending materials on gear lengthens it. The extra components carry trader value, so the simulation checks Credits and FP (D297). If it fails, lower the Phase 1 split only with owner approval, since 285 is fixed.

## 11. Materials tab and saves

- Stored materials appear in a **separate materials tab** [fixed, D249], with filter chips from spec 01.
- Saves: recording materials paid per build or piece adds a small optional field. Existing profiles load unchanged, and owned builds stay owned. The save format change is reviewed by the lead.

## 12. Open questions (resolved at sign-off, 2026-12-29)

The owner answered on 2026-12-29 at 6:17 PM AKST: Q1 to Q4 option A, Q5 option B. The spec text follows those answers.

**Sign-off record:** the owner approved this spec with these answers (D304 to D308).

### Q1. Which recipes are tier 1 at the hub?

- A. Common recipes only: the nine Common gear bases and three Common Alchemy recipes (recommended). Matches "beginner". **Chosen.**
- B. Common and Uncommon recipes.
- C. Common gear only; all Alchemy moves to the home Craft station.

### Q2. Where do item-level upgrades, rerolls and quality enhancement happen?

- A. At the Hub Blacksmith for every rarity, with salvage and repair (recommended). Only crafting higher rarities needs the home Craft station. **Chosen.**
- B. At the Hub Blacksmith for Common gear; Uncommon and higher move to the home Craft station.
- C. All three move to the home Craft station.

### Q3. How should Legendary crafting charge its essence?

- A. 1 essence of any kind on top of the 24 materials (recommended). Keeps D193's requirement without blocking on one Realm. **Chosen.**
- B. 1 essence of any kind, counted inside the 24 materials.
- C. 2 essences of any kind on top of the 24 materials.

### Q4. How should Phase 1 pacing be kept near 10 days?

- A. Raise direct components to about 27 per successful raid and keep 285 units (recommended). Keeps D192's total. **Chosen.**
- B. Keep about 12 to 15 components per raid and accept about 20 days for Phase 1.
- C. Raise components to about 20 per raid and accept about 14 days.

### Q5. Should the enhancement risk table in §8 be the starting point?

- A. Use the §8 table and tune it after simulation and playtests (recommended).
- B. Make enhancement safer: no break below good quality. **Chosen.**
- C. Make enhancement harsher: break possible from poor quality.

## 13. Cross-check

| Decision | Where handled |
| --- | --- |
| D183 matching materials | §2, §4, §7 |
| D191 Stone | §3.1 |
| D192 285 units, Credits 30,750 | §4 |
| D193 any essence for Legendary | §7.2, Q3 |
| D194 hub exchange 2:1 | §9 |
| D195 chosen Blacksmith piece | §7.1 |
| D197, D298 tier 1 hub crafting; salvage and repair at the hub | §5, §6, Q1, Q2 |
| D228 upgrades cost 10% of crafting price | §7.3 |
| D229 quality enhancement, repairable break | §8 |
| D230 mixed Credit sinks | §7.2, §7.5 (modest changes, simulation) |
| D249 materials tab | §11 |
| D282 one-for-one swaps | §2 |
| D290 prestige refunds half | §4 |
| D297 simulation balances income | [sim] marks |
| D184 regional and rarer materials | §10 |

No conflict with D1 to D303 was found. At sign-off the owner settled Q1 to Q5 as D304 to D308; the safer enhancement table (D308) is applied in §8. Spec 01's payment planner rules are followed in §2.

## 14. Build listings

Each is Size M. The owner approved this split at sign-off. Listings that need the tag registry's item assignments or cost planner wait until those merge.

| # | Listing | Size | Scope | Depends on | Auto-merge |
| --- | --- | --- | --- | --- | --- |
| C1 | Stone item and regional supply step | M | Add `stone` to `ItemDb`, activate its tags, add the regional weighting after loot layers, with tests. | Spec 01 T2, T4 | no (drops, economy) |
| C2 | Phase 1 material costs | M | Replace `BaseRules` Scrap Metal costs with §4, record paid materials, keep owned builds, with tests. | Spec 01 T3 | no (economy, saves) |
| C3 | Blacksmith chosen piece and matching gear costs | M | Piece choice, §7.2 recipes, Legendary essence, recorded materials. | C2 | no (economy) |
| C4 | Upgrades, rerolls, repair and salvage | M | §7.3 to §7.6 costs and the hub locations. | C3 | no (economy) |
| C5 | Quality enhancement | M | §8 tables, outcomes and costs, saved quality. | C4 | no (economy, saves, combat outcomes) |
| C6 | Tier 1 hub recipes, home Craft station gate and Alchemy | M | §5 and §6 station rules and Common Alchemy recipes. | C3 | no (economy) |
| C7 | Hub material exchange | M | §9 bundles and exclusions. | C1 | no (economy) |
| C8 | Economy simulation for materials pacing | M | Extend `economy_sim` for 285 units, 27 components, enhancement and repairs. | C1 to C7 | yes (tool only) |

Checks skipped: economy simulation; phone and Xbox playtests.
