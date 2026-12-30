# Classes: roster, growth, trees, affinity and the genre matrix

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](DECISIONS.md). Building waits for signed-off specs.
>
> - **D289 Level cap 100 with prestige.** The character level cap **rises from 50 to 100 with the prestige update**, so the D203 gates at 70 and 100 can be reached. From that update this supersedes D60's tier-stepped cap; until then D60 holds. *Design note:* region tiers 8 to 11 still have no maps, so the progression and prestige specs must show how levels 51 to 100 are earned and paced.
> - **D290 Prestige resets all Realm upgrades.** Prestige resets **all Personal Realm upgrades, the Craft and Stash stations included**, and **refunds half their cost**. Higher recipes (D197) and storage upgrades (D231) wait until those stations are rebuilt. *Lead interpretation, pending owner change:* items stored in the Stash are **never lost**; while the Stash is unbuilt they are **withdraw-only** until it is rebuilt. Decorations and themes still stay (D203). *Design note:* the prestige spec must handle beginner protection (D190), the class-change price (D103), stat points and level-gated passive slots (D175) explicitly, say whether skills, trees and region unlocks survive, and define how the half refund is counted and rounded.
> - **D299 Class strikes and the magic ban.** *Lead interpretation, pending owner change:* class strikes hit **elites only** among boss tiers (D242), and D86's ban on damage spells against bosses still holds. Because elites are a boss tier (D67), only **non-spell strikes** hit them; magic stays utility against every boss tier. *(2026-12-29: see D303. The owner corrected this: class strikes, including spells, can hit elites; the D86 spell ban still applies to bosses, quest bosses and region bosses.)*
> - **D303 Class strikes, including spells, hit elites** (rev 53, 2026-12-29). Class strikes, **including spells**, can hit **elites**. D86's ban on damage spells against bosses still applies to **bosses, quest bosses and region bosses**.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D202 Class change resets the theme only.** A class change resets **only the Personal Realm theme**. Replaces the full base reset and 50% refund in D43 and D103; the rest of those rules stays.
> - **D203 One general prestige.** **One general prestige**, tied to the character, replaces Realm (base) prestige and its base tier 5 plus level 20 rule. Prestiges 1 to 5 open at character levels **15, 35, 50, 70 and 100**. Prestige **resets character level and Personal Realm upgrades**. *Lead interpretation, pending owner change:* decorations and themes stay. *Design note:* the live level cap is 50 under D60, so the level 70 and 100 gates wait until that cap rises; see the open items in research 24. *(2026-12-29: see D289.)* *(2026-12-29: see D290.)*
> - **D210 Genre FP multipliers.** The D41 genre FP multipliers go live **after the FP cap and a simulation**.
> - **D219 Class pick waits for the new hub.** The required class pick (D65) **waits for the new hub** (Hub V2).
> - **D233 Ambush limit.** Ambush damage has a **separate limit of up to 1.75x**, outside the combined damage cap. Replaces Bible 3.2's placement of ambush inside the combined caps.
> - **D242 Class strikes and elites.** Class strikes can hit **elites**, but not higher bosses. *Design note:* D86 still bars damage spells against bosses; see research 24. *(2026-12-29: see D299.)*
> - **D243 Vanish slot.** Vanish becomes a **replaceable skill** that takes a skill slot, instead of a separate control.
> - **D266 Class explanation.** The class pick explains each class by **plain role and skills, with stats hidden by default**. A **toggle shows advanced stat summaries**.
> - **D267 Skill previews.** Inspecting or hovering a skill shows a **looping preview animation** in the style of Warframe. *Lead interpretation, pending owner change:* previews arrive with finished skill animations, with a text-and-icon fallback until then.

> **Rev 50 update (2026-12-29):** eight classes launch (D129). Class kits, resource pools, trees and the Movement slot follow D169, D171 and D175 in [Bible 3.19](../../../docs/bible/03-9-research-crafting-classes.md), which wins over older text here.


> **Status:** partly built (approved by the owner Dec 13 to 16, 2026). **Code today:** `ClassKits.luau`, `ClassProfile.luau`, `ClassResources.luau`, `ClassSkills.luau`, `GenreMatrix.luau` and the `progress` profile block; class trees, Rift Shards and class change are not built. **Decisions:** D39 to D45, D65, D129, D169 to D171, D175. **Checked against:** Bible rev 50.
> Levels, XP, stat effects and combined caps are in [`progression.md`](progression.md). Controls are in [`controls.md`](controls.md).

## 1. Picking a class

- **Revised (owner, Dec 16, D65):** every player picks a **genre-based class after a guided, semi-scripted tutorial raid**, at the class dais by the rift ([`hub.md`](hub.md) section 4). Order: the hub tour, the tutorial raid, the class pick, then regular raids. The pick is **mandatory** before the first regular raid: one screen, two taps. The hub tour can still be skipped, but not the class pick (hub D5, timing revised by D65). This replaces the earlier "picked on first start". The tutorial raid uses a **small, dedicated tutorial map** (D83), **Rift Crossroads**, with one small corner per launch genre (D87). It lasts about 5 minutes and is skippable from the start; skipping goes straight to the mandatory class pick (D94).
- **Existing players (D102):** players who already raided before the pick moved get the class pick **at the dais on their next hub visit**. The tutorial raid is **optional** for them. They get **one free class change**.
- **Launch classes (D65):** **horror, western and fantasy**. Fantasy reads as **epic high fantasy**, in the sense of LitRPG novels and popular fantasy games. **Fantasy launches with 2 classes, the Knight and the Runecaller; the Herbwarden comes in the first update (D86).** The launch lineup is **Lamplighter and Sexton** (horror), **Drover and Prospector** (western) and **Knight and Runecaller** (fantasy). **Post-apocalyptic and cartoon classes open only when their maps exist**, so launch classes are horror, western and fantasy only (D84). The draft rows below stay as they are until that pass. **Rust Lands merge (D120):** the western and post-apoc classes (Drover, Prospector, Scrapper, Wayfarer) are now classes of one genre. What follows from D65 and D84: the merged genre is at launch through Dust Creek, so it has classes at launch, and at least the Drover and the Prospector launch as before. Whether the Scrapper and the Wayfarer also launch is open for the owner. *Settled, D129:* all four Rust Lands classes launch: Drover, Prospector, Scrapper and Wayfarer, so the launch lineup is eight classes.
- **Sci-fi and cyberpunk classes are shown locked** ("Opens with its map") until that genre has a map, a base template and an essence (G14). Sci-fi and cyberpunk share one unified post-launch world, Neon Spire (D163, named D165); their classes stay as they are until the owner decides. The lock is for **classes and hub wedges only**: those factions' shops stay open at their fog-line counters, and the arc cutter and neon baton stay findable.
- The class's genre sets the **base template**; the class adds decor variables (section 7).
- **Any class can use, and gain proficiency with, gear of any genre.** A class is only **most effective** with its own genre (section 5).

## 2. Starter roster (draft for the owner to edit)

Points per level: 1 free point for every class, the rest auto-placed by weights (Might/Agility/Vigor/Wits/Craft/Arcana, summing to 25).

| Class (genre) | Points per level | Auto weights | Affinities away from average |
|---|---|---|---|
| Lamplighter (horror) | 3 | 3/4/5/6/3/4 | Defense good, magic decent, ranged bad |
| Sexton (horror) | 2 | 7/3/6/3/3/3 | Melee good, defense decent, magic poor |
| Drover (western) | 2 | 5/6/5/3/3/3 | Melee decent, defense good, magic poor |
| Prospector (western) | 3 | 3/3/4/5/7/3 | Ranged decent, defense poor, magic bad |
| Scrapper (post-apoc) | 2 | 5/3/4/4/7/2 | Melee good, magic terrible, defense decent |
| Wayfarer (post-apoc) | 2 | 3/7/6/4/3/2 | Ranged good, melee poor, magic bad |
| Prankster (cartoon) | 3 | 3/7/3/4/4/4 | Melee poor, defense decent |
| Gizmo Tinker (cartoon) | 3 | 2/4/3/5/8/3 | Ranged decent, melee bad, defense poor |
| Knight (fantasy) | 2 | 6/3/6/2/3/5 | Melee decent, magic bad, ranged poor, defense good |
| Runecaller (fantasy) | 2 | 1/3/4/4/4/9 | Magic great, melee terrible, defense poor |
| Herbwarden (fantasy) | 3 | 2/3/6/5/6/3 | Defense decent, magic decent, melee poor |

Fantasy launch roster (D86): **Knight** and **Runecaller**. **Herbwarden:** first update after launch. The three fantasy rows are the earlier draft.
| Void Salvager (sci-fi), locked | 3 | 3/5/4/5/6/2 | Ranged good, melee poor, magic bad |
| Circuit Adept (cyberpunk), locked | 3 | 2/5/3/6/4/5 | Magic decent, ranged good, melee bad |

Every class is 13+, alcohol-free and gore-free. **Slapstick only in cartoon; fantasy is high fantasy**, serious and mythic. Signature skill names are drafts (for example Lantern Ward, Assay Eye, Banana Skid, Shield Wall, Rune Mark).

## 3. Stat growth (D39)

- Levels 2 to 100 give 99 grants: a 2-point class earns 198 raw points by level 100, a 3-point class 297. With today's live cap of 50 ([`progression.md`](progression.md) section 2) a player has 98 or 147.
- Raw points are stored per stat and turned into a **0 to 10 rating**: `rating = 10 x points / (points + 15)` (5 points = 2.5, 15 = 5.0, 30 = 6.7, 60 = 8.0, 150 = 9.1). Every per-point effect and the combined caps in progression.md section 3 use the rating, so stats cannot run away.

## 4. Class trees, slots and Rift Shards (D42, D45)

| Tier | Opens at level | Base cost per rank |
|---|---|---|
| I | 1 | 1 |
| II | 15 | 2 |
| III | 35 | 3 |
| IV | 60 | 4 |
| V | 85 | 6 |

- Each tier has a pool: 2 general actives, 2 class actives, 2 general passives, 2 class passives, 3 upgrades (ranks 1 to 3; rank n costs base x n).
- **Slots: 4 active and 4 passive** (D45 raised actives from 2 to 4 with the hold-LB menu, [`controls.md`](controls.md)). Passive slots open at levels 5, 15, 25 and 35. **Active slots 1 to 3 start filled at level 1 and slot 4 is the Movement slot** (D175, replacing D62's unlock levels 1, 5, 15 and 25).
- **Rift Shards** pay for tree ranks: 1 per level, plus rare quest and event rewards (draft about 15). A full tree costs about 416, so a maxed player buys about 28 % of one tree; a tool test fails if that share leaves 25 to 35 %. "Rift points" stays the name for map exits.
- **Skill potency** uses stat weights: `W = sum(weight x rating)`, `potency = base x (0.85 + 0.03 x W)`, then the combined caps. Magic stays utility (wards, marks, light); no damage spells against killers.
- **Base-template skills (C13, settled by D104):** unlocking a base-template skill (Ward, Bounce Back, Jury-Rig, Steady Light, Trail Grit) adds it to the player's general pool for free.

## 5. Affinity and the genre matrix (D41, D44)

- One **7-step scale**: terrible, bad, poor, average, decent, good, great. It is also the item quality scale.
- **Category affinity** (melee, ranged, magic, defense) changes proficiency gain: 0.50 / 0.65 / 0.80 / 1.00 / 1.15 / 1.30 / 1.50. Proficiency rank 0 to 20 per category, +0.5 % per rank inside that effect's combined cap. **Ranged and defense are stored but dormant** until ranged weapons and armor exist.
- **Genre matrix** (symmetric, editable):

| Class genre \ content genre | Horror | Western | Post-apoc | Cartoon | Fantasy | Sci-fi | Cyberpunk |
|---|---|---|---|---|---|---|---|
| **Horror** | 1.10 | 1.00 | 1.05 | 0.70 | 1.00 | 1.05 | 1.00 |
| **Western** | 1.00 | 1.10 | 1.10 | 1.00 | 0.85 | 0.85 | 0.70 |
| **Post-apoc** | 1.05 | 1.10 | 1.10 | 0.85 | 0.70 | 1.05 | 1.10 |
| **Cartoon** | 0.70 | 1.00 | 0.85 | 1.10 | 1.05 | 1.00 | 0.60 |
| **Fantasy** | 1.00 | 0.85 | 0.70 | 1.05 | 1.10 | 0.70 | 0.60 |
| **Sci-fi** | 1.05 | 0.85 | 1.05 | 1.00 | 0.70 | 1.10 | 1.10 |
| **Cyberpunk** | 1.00 | 0.70 | 1.10 | 0.60 | 0.60 | 1.10 | 1.10 |

**Rust Lands merge (D145, owner Dec 16):** the Rust Lands values are the **average of the old western and post-apoc rows and columns**. Rounding rule: exact averages, kept to three decimals (each is a multiple of 0.025). The table above stays as the old values until the code merge; ids `western` and `postapoc` stay unchanged.

| Rust Lands class or content against | Horror | Rust Lands | Cartoon | Fantasy | Sci-fi | Cyberpunk |
|---|---|---|---|---|---|---|
| Multiplier | 1.025 | 1.10 | 0.925 | 0.775 | 0.95 | 0.90 |

Working: Horror (1.00 + 1.05) / 2; Rust Lands 1.10 (all four old same-side values are 1.10); Cartoon (1.00 + 0.85) / 2; Fantasy (0.85 + 0.70) / 2; Sci-fi (0.85 + 1.05) / 2; Cyberpunk (0.70 + 1.10) / 2. The matrix is symmetric, so the same values apply in both directions.

- **Daily caps apply BEFORE the multiplier** (owner, Dec 13): for example contract FP per day = `min(raw, 120) x multiplier`, so an own-genre class gets 132 and a 0.60 pairing gets 72.
- **What it multiplies (owner answer Q6, Dec 16): faction contribution, Credits and XP** earned from that genre's content. **Scope (owner, Dec 16, D59):** **Credits and XP** from that genre's **contracts** and from **raids on that genre's maps** only; trader prices are unchanged. FP: faction contribution, as before. Fusion FP is never multiplied.
- **Gear of any genre** can be used and levelled by any class; the matrix and affinity only make your own genre the most effective (proficiency gain and the crafting quality shift).
- **Economy flag:** applying the multiplier to Credits and XP changes faucets. `tools/economy_sim.luau` must be re-run with a 1.10 and a 0.60 class (Credits per day in tier 1 within +3 %, tier 5 no earlier than today) **before any of these numbers are final.** This docs pass changes no code.

## 6. Changing class (D43)

- Once every **30 days**, for Credits: **500 x level, capped at 25,000**; the **first change is free within 7 days** of the first pick (D103).
- Level and XP stay. Stats are recalculated from the new class's auto growth; free points are refunded. All Rift Shards spent in the tree come back.
- **The base fully resets** (built pieces, upgrades, stations, generators, placed decor) and **half its value is refunded** (50 % of the Credits and components spent). Stash and vault contents, banked generator output and template unlocks are not part of base value and stay.
- The plot then uses the new class's template. This replaces base_plots.md's free 7-day template swap and the old respec formula.

## 7. Base template by class

| Genre | Template | Class variables (draft) |
|---|---|---|
| Horror | Lantern Wake Safehouse | Lamplighter: lamp colour. Sexton: churchyard fence. |
| Western | Frontier Homestead | Drover: corral. Prospector: assay shed trim. |
| Post-apoc | Scrapyard Bunker | Scrapper: scrap art. Wayfarer: road signs. |
| Cartoon | Toon Clubhouse | Prankster: slide colours. Tinker: gizmo shed. |
| Fantasy | Warden's Bastion | Knight: banners. Runecaller: rune circle. Herbwarden: garden. |
| Sci-fi, cyberpunk | none yet | needs a template, map and essence first |

Each variant must pass `plot_budget` (300 parts) and stay equal in economy.

## 8. LitRPG feel for every class (D81)

The LitRPG feel is **game-wide**, not only fantasy. Every class and genre gets the visible level-up moment, level-up stat gains, damage and XP popups where they fit, and boss tier and level labels. Rarity names stay the plain Common, Uncommon, Rare, Epic and Legendary in every genre (D95, superseding D93); genre flavour stays in item names only. 13+ rules and slow faction progression stay. `design.md` section 6, `progression.md` section 2.2.

## 9. Class resource pools (D171, Bible rev 41)

Each base class has **one primary class resource bar** that its skills spend, beside Stamina (sprint and dodge) and skill cooldowns. Loot affixes, consumables and cross-genre items use **one shared Resource stat** (Max Resource, Resource Regen / Gain). Three families, with class-flavored display names (internal ids unchanged): **Steady Regen** (`steady_regen`): Runecaller Mana, Lamplighter Lumens, Herbwarden Verdance, Circuit Adept Volt. **Build & Spend** (`build_spend`): Knight Valor, Sexton Resolve, Scrapper Torque, Drover Grit. **Discrete Charges / Pips** (`charges`): Wayfarer Focus, Prospector Charges, Gizmo Tinker Cells, Prankster Gags, Void Salvager Pulse. Future prestige or hybrid classes may unlock a second specialized pool or twist a base pool's rules (such as Rift Overcharge).

## 10. Class trees, Rift Shards and the Movement slot (D175, Bible rev 42)

Classes keep **4 active slots and 4 passive slots**; passive slots open at levels 5, 15, 25 and 35 (section 4). **Slots 1 to 3** start filled at level 1 with each class's 3 signature kit skills (OT-286). **Slot 4 is dedicated to Movement skills** and is bound to the Dodge input, so mobile and controller layouts stay unchanged. **Dodge** is the built-in default whenever no other viable movement skill (for example blink, dash, vault or shadowstep) is equipped. **Class trees and Rift Shards** (section 4) unlock swappable active skills, both standard and movement, raise skill ranks and morph skills (including how a skill uses its D171 resource pool, section 9), and fill the 4 passive slots with class passives and general / base-template passives. Enemy pings on the minimap scale with **Wits**; there is no separate Perception stat (D172).
