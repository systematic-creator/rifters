# 06 — Crafting and materials economy: material sources, material-matched costs, stations and recipes

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](../../games/extract/docs/DECISIONS.md). Building waits for signed-off specs.
>
> - **D298 Hub crafting services.** *Lead interpretation, pending owner change:* which recipes are **"tier 1" is defined in the crafting spec**. **Salvage and repair stay at the hub.** The crafting spec also settles where Alchemy, level upgrades and quality enhancement happen; until then they stay where they are today.

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D191 Stone.** Add **Stone** as a common material in every region. A narrow exception to D123's "no new material".
> - **D192 Phase 1 material total.** Personal Realm Phase 1 costs **285 material units** in total, with the same supply (the regional distribution proposed in research 06). This sets the total under D183 and replaces D182's 570 Scrap Metal; D182's Credit prices stay. The split per purchase is set in the crafting spec. *Design note:* 285 is about twice the 127 units the proposed supply was sized for, so pacing will be slower or drop rates need tuning.
> - **D193 Legendary essences.** Legendary crafting still needs an essence but accepts **any available essence**, so an unreleased Realm's essence (such as Rune Dust) cannot block it.
> - **D196 Skill cap 100.** The skill cap is **100**, replacing 50. Epic stays at 60 and Legendary at 85 (D174).
> - **D197 Hub crafting is for beginners.** Hub crafting is limited to **beginner / tier 1 recipes**. Higher recipes need the **Personal Realm Craft station**. This replaces the card answer (hub recipes plus small perks later) and narrows D61 and D174's Hub Blacksmith as the station for all gear crafting. Which recipes count as tier 1 is set in the crafting spec. *(2026-12-29: see D298.)*

**Target file:** `docs/research/06-crafting-and-materials-economy.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `02fbffc`, Game Bible rev 49, the open Personal Realm progression change, and reports 01–04 of this research pass. Report 05 on loot had not yet been submitted when this report was written. This report responds to sys_owner's request for a full research pass and follows sys_owner's 2026-12-29 rules on materials. New features remain on hold until the pass ends and sys_owner signs off. All new numbers and names below are proposals.

## Summary

- Every station, upgrade, decoration and gear piece should cost **only the materials it is visibly made of**. Keep all existing Personal Realm Credit prices.
- Keep the existing 14 components and 5 essences. Add one common material, **Stone**, because the built pedestals are marble, and the cabin roof and foundations are slate.
- Give every region all common building materials, with three favorites that differ by region. Apply this distribution **after** the existing loot-layer step, which currently greatly reduces Lumber.
- Reduce the ten Phase 1 Personal Realm purchases from **570** units to **127** units, because the player now needs several different materials instead of one abundant material.
- Add a fixed hub exchange as a fallback while some Realms are unavailable. Do not require any unavailable Realm's essence for core crafting.

## 1. What ships today versus what the docs say

Paths are relative to `games/extract/` unless noted.

| Area | Built code | Documents |
| --- | --- | --- |
| Materials | 14 components and 5 essences in `ItemDb.luau`, each stacking to 20. No Stone. Neon Spire has no essence | `docs/loot_layers.md` lists the same 19; some documented rarities and values differ from code |
| Personal Realm | Open change `BaseRules.luau`: all ten purchases use Scrap Metal, 570 in total, plus 30,750 Credits. Not on main | D179: Personal Realm stations, clearing tiers and pedestals paid with Credits and materials |
| Appearance | Stash is a framed chest with a metal lid; Craft station is a bench and tabletop defaulting to wood with a metal anvil; Pocket Clearing expands a cabin with slate roof and foundations; pedestals are marble with a gold trophy (`PersonalRealmTemplates.luau`) | Owner 2026-12-29: costs must match construction |
| Blacksmith | `BlacksmithRules.luau` prices every slot by rarity. Crafting chooses a random base within the selected slot | D46 repairs use matching components; D174 unifies gear crafting |
| Essences | All essence entries in boss tables have weight 0. Boss finish loot uses separate lists. Some found items salvage into essences | Essences should come from salvaging genre items and from that genre's bosses |
| Skills | `SkillLevels.Cap` is 50 | D174: Common 1, Uncommon 15, Rare 35, Epic 60, Legendary 85 |
| Research and Alchemy | No modular D48 crafting found; no Alchemy station found | D47, D48, D61, D174, D179 |

## 2. Reference comparison — verified facts

| Game | Verified mechanics | Lesson for Rifters (proposal) |
| --- | --- | --- |
| **Valheim** | Each biome has its own enemies, items and bosses. The Forge is built from Stone, Coal, Wood and Copper, crafts and repairs items, and improves through nearby additions [1, 2] | Tie favorite materials to places, and upgrade stations with materials visible on them |
| **Terraria** | Some resources occur only in certain areas, in containers or from enemies. Crafting stations unlock different groups of recipes [3, 4] | Keep basic materials everywhere and make rare ones regional; give each station a distinct job |
| **Old School RuneScape** | Higher Woodcutting levels allow players to cut more types of trees. Crafting makes jewellery, pottery and armour [5, 6] | Let skill levels unlock recipes, while keeping the first recipes easy to find materials for |
| **Escape from Tarkov** | Between raids, players use scavenged or purchased materials to build hideout facilities that provide bonuses and crafting [7] | Keep Personal Realm building as a lasting use for extracted materials |
| **ARC Raiders** | Each workshop station requires different materials to build and upgrade, unlocking more craftable items [8] | Show on the region-selection screen where each upgrade's materials are most common |
| **Animal Crossing: New Horizons** | Players learn DIY recipes and bring the specified materials to a workbench. Most recipes use natural resources such as wood, iron nuggets and stone [9] | Use short, understandable recipes of two or three materials |

## 3. Material catalog and regional distribution — proposal

### Catalog

| Material | ID | Decision | Proposed Lantern's Rest favorite | Proposed Rust Lands favorite |
| --- | --- | --- | --- | --- |
| Scrap Metal | `scrap_metal` | Keep | Floor in both regions | Dust Creek, Rust Junction |
| Cloth | `cloth` | Keep | Slasher Town | Floor in both regions |
| Electronics | `electronics` | Keep | Floor | Rust Junction |
| Duct Tape | `duct_tape` | Keep | Floor | Floor |
| Plastic | `plastic` | Keep | Floor | Floor |
| Glass | `glass` | Keep | Floor | Floor |
| Lumber | `lumber` | Keep | Slasher Town, Forest Cabin | Floor |
| Wire | `wire` | Keep | Floor; Gremlin drops | Rust Junction |
| Rubber | `rubber` | Keep | Floor | Floor |
| Leather | `leather` | Keep | Forest Cabin | Dust Creek |
| Paper | `paper` | Keep | Slasher Town | Floor |
| Mechanical Parts | `mech_parts` | Keep | Floor; Gremlin drops | Rust Junction |
| Chemicals | `chemicals` | Keep | Floor; Thornling drops | Floor |
| Precious Metal | `precious_metal` | Keep | Floor | Dust Creek |
| **Stone** | `stone` (new) | **Add**: common, value 5, weight 2, stack 20 | Forest Cabin | Dust Creek |
| Herbs | `herbs` (new) | Defer until Personal Realm Phase 3 | — | — |

"Floor" means the material is still present, at the lower share defined below. Merge nothing now: existing IDs remain permanent under D15, and "Scrap" in reward lines continues to mean `scrap_metal` under D123. D123 also said no new material was added at that time, so adding Stone needs owner approval.

Stone is worth adding because neither draft pedestal recipe matches marble. Without Stone, the only consistent option would be to redesign the marble, slate and cobblestone builds as other materials. Defer Herbs: Alchemy can initially use Chemicals and the existing Moonleaf Resin (`moonleaf_resin`). Revisit Herbs when D179's herb and crop patches are built.

### Regional distribution

Percentages are shares of **direct component units** from containers. Every material not listed as a favorite, and not Precious Metal or Electronics, gets **4%**. Each row totals 100%.

| Realm / region | Main favorite 25% | Second 15% | Third 12% | Precious Metal / Electronics | Realm essence and special items |
| --- | --- | --- | --- | --- | --- |
| Lantern's Rest: **Slasher Town** | Lumber | Cloth | Paper | 4% / 4% | Lantern Ash; Carnival Ticket Stub |
| Lantern's Rest: **Forest Cabin** | Lumber | Stone | Leather | 4% / 4% | Lantern Ash; Wisp Glass |
| Rust Lands: **Dust Creek** | Stone | Scrap Metal | Leather | 6% / 2% | Prospector's Brass; Prospector Pan |
| Rust Lands: **Rust Junction** | Scrap Metal | Mechanical Parts | Wire | 2% / 6% | Charged Cell; proposed Junction Coil |
| Sundered Realm (planned): **Ashgrove Keep** | Stone | Mechanical Parts | Lumber | 6% / 2% | Rune Dust; Wayfarer Runestone |
| Sundered Realm (planned): **Whisperwood** | Lumber | Chemicals | Leather | 4% / 4% | Rune Dust; Moonleaf Resin |
| Wacky World (planned): **Sprinkle Square** | Plastic | Rubber | Cloth | 4% / 4% | Toon Putty; Patchwork Plushie |
| Neon Spire (planned): **Neon Spire** | Wire | Glass | Plastic | 2% / 6% | Proposed Prism Filament |

Use the planned rows when those regions open. If Stone is not approved, redistribute its share proportionally among the other ordinary materials and use the alternative in question 1.

**Implementation:** add the regional step at the end of `LootLayers.compose`. The current value-matching step reduces cheap components: in Slasher Town's default storage table, Lumber falls from weight 3 to about 0.29. Preserve container roll counts and empty-roll weights. Raise direct components gradually by converting some non-component rolls, starting with general supplies and leaving some faction valuables untouched; then run `economy_sim` to check Credits and faction FP. Show the three favorites for each region on the drop-select screen.

Keep the D55 layers. Regional preferences only change which components appear within the component share, so the layer shares can stay within their existing ranges.

### Rarer materials

1. **Realm essences:** Lantern Ash (`essence_lantern_ash`, Lantern's Rest), Prospector's Brass (`essence_brass`, Dust Creek), Charged Cell (`essence_cell`, Rust Junction), Rune Dust (`essence_rune_dust`, Sundered Realm) and Toon Putty (`essence_putty`, Wacky World). Give each eligible player a **25%** chance of **1** local essence on a boss's final defeat, at most **1** per player per raid, without changing D105's guaranteed rarities. Keep existing salvage sources. Because finish loot ignores the zero-weight entries, implement this in the actual boss payout. When Neon Spire opens, add **Prism Filament** (`essence_prism_filament`), with the same value of 45 as the existing essences.
2. **Region materials, rarer:** reuse Carnival Ticket Stub (`carnival_ticket_stub`), Wisp Glass (`wisp_glass`), Prospector Pan (`prospector_pan`), Wayfarer Runestone (`wayfarer_runestone`) and Moonleaf Resin as optional cosmetic ingredients. Add **Junction Coil** (`junction_coil`) for Rust Junction only when that recipe is needed. Proposed: a **2%** chance on a non-empty container roll in its region for a dedicated rare regional material.
3. **Mob materials, rarer still:** first reuse items already dropped by that mob. Later, selected mobs can drop one distinct material at **1%** of eligible drops, within existing mob loot caps. No blood or body parts.
4. **Boss materials, rarest:** reuse the boss trophies provided by D179 for display. If a craftable boss material is added, use it **only for optional cosmetic finishes**. Never require boss-only materials for Personal Realm expansions, working stations or normal gear.

Essences are Realm materials, not boss-only materials. Use them mainly for optional themed finishes, upgrades to cosmetic appearance, and decorations of the matching Realm.

### Fallback while only some Realms are available

- Keep salvage as the first fallback: found items break into their matching components.
- Add a **fixed exchange** at the existing hub salvage bench, using preset buttons. Proposed rule: the bundle given must be worth **at least twice** the bundle received, at trader values. Show exact amounts before confirming. Examples:

| Give | Receive | Input value → output value |
| --- | --- | --- |
| 3 Plastic | 1 Lumber | 15 → 6 |
| 2 Scrap Metal | 1 Lumber | 16 → 6 |
| 4 Lumber | 1 Scrap Metal | 24 → 8 |
| 4 Scrap Metal | 1 Mechanical Part | 32 → 14 |
| 10 Scrap Metal | 1 Precious Metal | 80 → 40 |
| 2 of one available essence | 1 chosen other essence | 90 → 45 |

- Exclude bound booster Cloth, premium items and quest items. Do not add player-to-player trading, which Bible 14 prohibits. Let players exchange essences only as a fallback; core recipes should not require an unavailable essence.

## 4. Matching rules — proposal

1. **Look first.** List the two or three main materials visible in the model. Charge only those materials. A plain wooden bench costs Lumber only.
2. **Mixed objects.** Split the cost roughly by the visible amount of each material. A small metal latch can be omitted or charged as a small amount; it must not become the main material.
3. **Functional parts count if present.** A lantern can cost Scrap Metal and Glass; a mechanical station can cost Mechanical Parts if gears or tools are part of it. Function alone never adds an unrelated material.
4. **Invisible fasteners.** Do not add Duct Tape, Wire or Scrap Metal merely as assumed fasteners unless the model shows them.
5. **Higher rarity.** Increase the amount of the same materials. Add Precious Metal or an essence only for a visible decorative trim or a magical inlay that the model actually shows.
6. **Upgrades and repairs.** Charge only for the parts being added or repaired. A cabin expansion costs the new walls, foundation and windows. A repair uses the same materials as the original item (D46).
7. **Themes.** If changing a Personal Realm theme changes the materials shown, either charge the current theme's visible materials or make the theme change free and visual only. Keep the first version fixed-cost: the cabin deck and walls default to wood in the template, so use one wooden-and-stone recipe. Revisit if a theme makes the whole cabin metal or plastic.
8. **Decorations for the decoration catalog.** Apply the same rules: wooden chair — Lumber; rug — Cloth; lantern — Scrap Metal and Glass; stone fountain — Stone; picture frame — Lumber, Paper and Glass; soft toy — Cloth; toy figure — Plastic. Essences are optional finishes matching the decoration's Realm.
9. **Preview.** Show every required material, the amount owned, and the region where it is most common. Use at most three materials per ordinary recipe for phone and Xbox screens.

Starter decoration costs (proposed): small wall decoration **3** units, chair or lamp **6** units, large furniture **12** units, split among matching materials. The decoration catalog can adjust these after simulation.

## 5. Cost tables — proposal

### Personal Realm Phase 1

Credits remain exactly as in `BaseRules.luau`. Pocket Clearing tier 1 stays free.

| Purchase | Credits (unchanged) | Current Scrap Metal | Draft reviewed | Proposed materials | Proposed units |
| --- | --- | --- | --- | --- | --- |
| Stash | 1,500 | 30 | 20 Lumber + 10 Scrap Metal | **8 Lumber + 2 Scrap Metal** | 10 |
| Craft station | 3,000 | 60 | 40 Lumber + 20 Mechanical Parts | **12 Lumber + 4 Scrap Metal + 2 Mechanical Parts** | 18 |
| Pocket Clearing tier 2 | 6,000 | 120 | 120 Lumber | **14 Lumber + 10 Stone** | 24 |
| Pocket Clearing tier 3 | 12,000 | 300 | 300 Lumber | **27 Lumber + 18 Stone** | 45 |
| Each of 6 Trophy Pedestals | 500 / 750 / 1,000 / 1,500 / 2,000 / 2,500 | 10 | 10 Precious Metal, or 6 Lumber + 4 Precious Metal | **4 Stone + 1 Precious Metal** | 5 |
| **Total** | **30,750** | **570** | **570** | **61 Lumber, 52 Stone, 6 Scrap Metal, 6 Precious Metal, 2 Mechanical Parts** | **127** |

The draft correctly moves away from charging Scrap Metal for everything. Its Stash and Craft station recipes match their models, but their quantities are high. The clearing upgrades cover the wooden cabin but not its slate roof and slate foundations. Neither pedestal option matches marble. Keep already purchased builds as owned, without refunds or extra charges. Update the purchase request so the server checks and removes several materials in one transaction.

### Blacksmith

Let the player **choose the base piece before paying**, so the materials match the result. The construction of these nine pieces is not defined in `GearSlots.luau`; the material assignments below are proposals to confirm when their models are made. Quantities follow the order of materials named in the first column.

| Base piece (proposed construction) | Common | Uncommon | Rare | Epic | Legendary |
| --- | --- | --- | --- | --- | --- |
| Rift Edge — Scrap Metal / Leather | 6 / 2 | 10 / 2 | 13 / 3 | 16 / 4 | 19 / 5 |
| Ironbound Club — Lumber / Scrap Metal | 5 / 3 | 7 / 5 | 10 / 6 | 12 / 8 | 14 / 10 |
| Lantern Hook — Scrap Metal / Glass | 5 / 3 | 7 / 5 | 10 / 6 | 12 / 8 | 14 / 10 |
| Padded Coat — Cloth / Leather | 6 / 2 | 10 / 2 | 13 / 3 | 16 / 4 | 19 / 5 |
| Scrap Plate — Scrap Metal / Duct Tape | 6 / 2 | 10 / 2 | 13 / 3 | 16 / 4 | 19 / 5 |
| Warden Mail — Wire / Scrap Metal / Leather | 4 / 2 / 2 | 6 / 4 / 2 | 8 / 5 / 3 | 10 / 6 / 4 | 12 / 7 / 5 |
| Rift Charm — Glass / Wire | 4 / 4 | 6 / 6 | 8 / 8 | 10 / 10 | 12 / 12 |
| Old Compass — Mechanical Parts / Glass / Scrap Metal | 4 / 2 / 2 | 6 / 4 / 2 | 8 / 5 / 3 | 10 / 6 / 4 | 12 / 7 / 5 |
| Rune Stone — Stone / Paper | 6 / 2 | 10 / 2 | 13 / 3 | 16 / 4 | 19 / 5 |

Credits stay at the current Blacksmith prices: 600 / 1,500 / 4,000 / 10,000 / 25,000, multiplied by the existing item-level factor. Current material counts are 10, 18, 25, 22 and 21 by rarity. The proposed counts are **8, 12, 16, 20 and 24**, rising steadily with rarity while keeping quantities moderate. A Legendary no longer requires Rune Dust. Offer **1 matching Realm essence** as an optional cosmetic finish on any rarity, without changing stats.

- **Upgrades:** use the piece's main material in place of Scrap Metal, and its second material in place of Mechanical Parts. Keep current quantities and Credits.
- **Rerolls:** proposed **2 units of the main material + 1 unit of the second material**, with current Credits.
- **Repairs:** proposed **25%** of the crafting materials for a full repair, rounded up per material, and **1.5×** if broken, following D46. Keep a small Credit fee. Charge proportionally for a partial repair.
- **Catalog weapons:** repair using their existing salvage materials as a guide; for example, the Fire Axe uses Lumber and Scrap Metal. Extend the same recipe rules to catalog weapons if they become craftable.

## 6. Supply and demand — proposal

### Current estimate

Calculated from the actual composed loot tables and each destination's loot spots, for 14 searched spots, the steady player's assumed searches per raid. These figures exclude backpack limits, deaths, mobs and bosses.

| Destination | Direct components | Lumber | Scrap Metal | Components if all other eligible finds were salvaged |
| --- | --- | --- | --- | --- |
| Slasher Town | 3.13 | 0.03 | 1.42 | 26.71 |
| Forest Cabin | 6.73 | 0.06 | 4.13 | 27.52 |
| Dust Creek, including Rust Junction | 2.86 | 0 | 1.56 | 19.55 |

The last column is an upper bound: salvaging everything would give up the Credits and FP from selling those items.

The older planning figure in `docs/base_plots.md` is about **10 components per raid**. The economy simulation models salvaging 25% of eligible items.

### Proposed target

Aim for **12 direct components** per successful steady raid across containers, with regional shares as above. This is a target to test: convert existing rolls rather than adding rolls. The estimate below assumes the player divides raids equally among the four Lantern's Rest and Rust Lands regions and keeps all components.

| Material | Full Phase 1 cost | Current Slasher Town direct | Expected proposed direct per successful raid | Successful raids for this material alone |
| --- | --- | --- | --- | --- |
| Lumber | 61 | 0.03 | 1.74 | 35.1 |
| Scrap Metal | 6 | 1.42 | 1.44 | 4.2 |
| Mechanical Parts | 2 | 0.01 | 0.81 | 2.5 |
| Stone | 52 | 0 | 1.44 | 36.1 |
| Precious Metal | 6 | 0.09 | 0.48 | 12.5 |

The limiting material is Stone, at about **36 successful raids**. Lumber needs about 35. At the documented steady pace of 5 raids a day and 75% extraction, there are 3.75 successful raids a day, so 36 successful raids is about **10 days**. Salvage and mob drops would shorten this; spending materials on gear would lengthen it. The earlier Personal Realm review aimed for clearing tier 3 around days 7–10.

If the full draft quantities remained, the 480 Lumber in that draft would take about **276 successful raids** at the same proposed supply. Even with better distribution, reducing the counts is necessary. At today's supply, a Slasher Town player gets only about 0.03 direct Lumber per 14 spots.

Direct components would carry more trader value: about **114 Credits** per proposed 12-unit raid. Run the economy simulation before release and reduce the component share or the build costs together if Credits, FP or pacing move outside existing limits. Keep generator caps unchanged.

### Salvage and stacks

- Keep fixed salvage yields from `Salvage.luau`, worth at most **60%** of the item's value, and at most **50%** of the lowest shop price for shop items.
- Record the materials and quantities paid when crafting or upgrading a piece. Broken crafted gear returns **50%** of those recorded materials, rounded down (D50).
- Found newer gear should salvage into the materials of its own base piece. Keep unbound found gear salvageable; do not return more than 50% of its recipe.
- Existing saved pieces keep their identity. For pieces crafted before the change, record the old recipe as their salvage basis or use a conservative fixed yield.
- Leave existing salvage yields unchanged at first; players get Stone directly from containers. Later, a stone keepsake can salvage into Stone under the same value limits.
- Keep backpack stacks at **20** initially. The stash limit is 9,999 per item. If phone inventories feel crowded, consider backpack stacks of **30** for common building materials only, retaining weight limits.
- Personal Realm buildings remain owned; do not allow dismantling them into materials in the first version.

## 7. Stations and research — proposal

| Station | Location | Job |
| --- | --- | --- |
| **Researcher** | Hub | Unlocks permanent blueprints and discovers affixes. Does not craft (D47, D174) |
| **Blacksmith** | Hub | Crafts, upgrades, repairs and salvages Weapon, Armor and Relic gear (D174) |
| **Salvage bench** | Hub plaza | Salvages ordinary found items; add the fixed exchange here |
| **Alchemy table** | Hub, later Personal Realm | Makes heals, wards and Resource tonics using the D174 ladder |
| **Personal Craft station** | Personal Realm | Crafts approved consumables and decorations; acts as the tied crafter under D61 |
| **Base Forge** | Personal Realm, later | Same gear recipes as the hub Blacksmith; no exclusive higher tiers |
| **Stash** | Personal Realm | Storage; keep the free Camp Kit |

- **Research:** use D174 as the newer unified design. Keep D47's permanent blueprints, research slots and offline timer. Also accept schematics and rare drops as D174 describes. Start each player with **one Common recipe per slot** so crafting is available immediately (proposed). Where a blueprint and a D174 unlock both apply, show one combined recipe list.
- **Modular crafting:** keep D48's 2–3 material slots, but restrict each slot to materials matching that physical part of the object. Remove incompatible choices rather than charging unrelated materials. Use material choices only for quality and cosmetic detail unless a granted affix fits the gear caps.
- **Rarity:** D48 says crafted gear has no rarity cap; D174 limits which rarities a player's skill can make. Apply the D174 skill limits.
- **Crafted gear:** keep it bound with no trader value until the economy simulation is complete.
- **Alchemy:** build one hub Alchemy table from Scrap Metal and Glass, or Stone and Glass, depending on its model; proposed **6 Stone + 4 Glass**. Heals: **2 Chemicals + 1 Cloth** for a herbal wrap, or **2 Chemicals + 1 Glass** for a tonic in a glass container (proposed). Wards: **2 Paper + 1 Chemicals**. Resource tonics: **2 Chemicals + 1 Glass + 1 Moonleaf Resin**. These are non-alcoholic preparations. No alcohol anywhere.
- **Skill cap:** raise the cap for all three ladder skills to **100**, preserving existing XP, and leave the D174 thresholds unchanged. The skill-pacing report should set the XP curve. Until the cap changes, do not present Epic and Legendary crafting as available.
- **Cloth booster:** keep D181 unchanged: fixed bound Cloth only. After this change, Cloth remains useful for Padded Coats and cloth decorations, but no longer helps with most Personal Realm builds. Show clearly which recipes use Cloth. Keep booster Cloth separate, spend it only on matching Cloth recipes, and prevent exchange or resale.

## 8. Conflicts found

1. The open Personal Realm purchase rules charge Scrap Metal for all ten builds, contrary to the owner's 2026-12-29 material-matching rule.
2. Blacksmith recipes ignore what each piece is made of, choose the base piece randomly, and require Rune Dust for Legendary gear while no fantasy map is registered.
3. There is no Stone, although Personal Realm pedestals are marble and roofs and foundations are slate. Adding Stone requires an exception to the earlier D123 statement that no new material is added.
4. Both lead draft options for Trophy Pedestals use materials that do not match a marble pedestal.
5. Current composed loot gives very little direct Lumber; Dust Creek's current loot gave none in this calculation.
6. The loot-layer composition reduces already small component weights, so editing only the base tables may not produce the intended regional distribution.
7. Essence entries in boss tables have weight 0, and boss finish loot uses separate lists.
8. `docs/loot_layers.md` lists different values or rarities from `ItemDb.luau` for several components, including Leather, Precious Metal and essences. It also says no gameplay code exists.
9. The Blacksmith salvage path checked does not require a crafted piece to be broken, while D50 allows salvaging broken crafted gear only.
10. D47 limits blueprints to research; D174 also allows salvaged gear, schematics and rare drops. D48 places crafting at a temporary workbench; D174 makes the Blacksmith the single gear station.
11. D48 says no rarity cap; D174 gates crafting by skill. The skill cap of 50 makes the D174 Epic and Legendary thresholds unreachable.
12. D179 allows upgraded personal stations to unlock higher-tier recipes; the Personal Realm review warns this could draw players away from the hub.
13. The Bible's current priority says Rust Lands is not yet live, whereas this research brief treats Lantern's Rest and Rust Lands as live.
14. The lead guidance on fallback mentions trading; Bible 14 prohibits trading between players. The proposed exchange is therefore a hub service.
15. A Cloth-only booster becomes narrower once builds no longer use generic materials.

## 9. Recommendations

| Change | When |
| --- | --- |
| Approve Stone and the matching rules | First, before releasing Personal Realm purchases |
| Add regional distribution after loot-layer composition and enable essences | First |
| Replace Personal Realm and Blacksmith costs, allowing players to choose gear pieces | First |
| Record materials paid for future salvage and repairs | First |
| Run economy simulation for Credits, FP and material pacing | First |
| Add the fixed hub exchange | Next |
| Raise skill caps and add Alchemy | Next |
| Add optional essence finishes and reuse regional items in cosmetic recipes | Later |
| Add new region, mob and boss cosmetic materials | Later, with each new region |
| Add Herbs with Phase 3 garden patches | Later |

## 10. Open questions for the owner

1. **Stone:** A. Add Stone as a common material in every region (recommended). B. Add Stone only to certain regions. C. Keep no Stone and redesign marble and slate builds as wood, changing their costs to Lumber. D. Reuse an existing item as Stone under a different display name.
2. **Personal Realm quantities:** A. Use the proposed 127 total units and 12 direct components per successful raid (recommended). B. Use half the draft counts, 285 units, with the same regional distribution. C. Keep 570 units and greatly increase material supply. D. Reduce to about 100 units and keep material supply closer to today's.
3. **Missing Realm essences:** A. Make all essences optional cosmetic finishes and allow a fixed hub exchange (recommended). B. Keep essences required for Legendary gear but accept any available essence. C. Delay Legendary crafting until the Sundered Realm opens. D. Require the Legendary player's choice of an available essence.
4. **Skill cap:** A. Raise the cap to 100 and keep D174 thresholds (recommended). B. Raise the cap to 85. C. Remap Epic and Legendary to levels at or below 50. D. Raise only Smithing and Alchemy now.
5. **Booster:** A. Keep fixed bound Cloth and show its matching recipes (recommended). B. Keep Cloth and add more Cloth decoration recipes. C. Change the booster to another fixed bound material. D. Disable resource boosters until the new economy has been tested.

## Sources

1. Valheim — Wikipedia contributors. <https://en.wikipedia.org/wiki/Valheim> (checked 2026-12-29).
2. Forge — Valheim crafting station — ValheimDB. <https://valheimdb.com/building/forge> (checked 2026-12-29). Secondary database.
3. Terraria — Wikipedia contributors. <https://en.wikipedia.org/wiki/Terraria> (checked 2026-12-29).
4. Crafting stations — Official Terraria Wiki. <https://terraria.wiki.gg/wiki/Crafting_stations> (checked 2026-12-29).
5. Woodcutting — Old School RuneScape Wiki. <https://oldschool.runescape.wiki/w/Woodcutting> (checked 2026-12-29).
6. Crafting — Old School RuneScape Wiki. <https://oldschool.runescape.wiki/w/Crafting> (checked 2026-12-29).
7. Escape from Tarkov — Wikipedia contributors. <https://en.wikipedia.org/wiki/Escape_from_Tarkov> (checked 2026-12-29).
8. Workshop — ARC Raiders Wiki. <https://arcraiders.wiki/wiki/Workshop> (checked 2026-12-29).
9. DIY recipes — Nookipedia. <https://nookipedia.com/wiki/DIY_recipes> (checked 2026-12-29).

Checks skipped: full economy simulation; phone and Xbox playtests; separate regional calculation for Rust Junction (included with Dust Creek in the simulation data); enemy and boss material totals per raid.
