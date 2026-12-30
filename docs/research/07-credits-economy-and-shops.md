# 07 — Credits economy, shops and stash: sources, sinks, prices and storage

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](../../games/extract/docs/DECISIONS.md). Building waits for signed-off specs.
>
> - **D297 Income balanced by simulation.** *Lead interpretation, pending owner change:* all new loot, material and Credit sources and the D230 sinks are **simulated together and balanced by the economy simulation**. The lead may scale amounts inside the existing caps; D182's Credit prices stay final. Older "added rewards replace income" rules give way where a later decision adds income on top, such as D225.

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D228 Blacksmith level upgrade cost.** Each Blacksmith item-level upgrade costs **10% of the crafting price**.
> - **D230 Mixed Credit sinks.** Surplus Credits leave through a **mix of all options**: home builds, repairs, storage and cosmetics, plus lower Credit income and higher crafting prices. *Lead interpretation, pending owner change:* keep the income trim and price rise modest and tune all of it with the economy simulation. D182's Personal Realm Credit prices stay final. *(2026-12-29: see D297.)*
> - **D231 Storage upgrades need the home Stash.** **Storage upgrades require the Personal Realm Stash.**
> - **D249 Materials tab.** Stored materials go in a **separate materials tab**.

**Target file:** `docs/research/07-credits-economy-and-shops.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `0926c82`, Game Bible rev 49, and reports 01–06 and 08 of this research pass. Report 08 was submitted before this report. This report responds to sys_owner's request for a full research pass. New features remain on hold until the pass ends and sys_owner signs off. All new numbers and names below are proposals.

## Summary

- Credits still accumulate much faster than players can spend them. A fresh simulation leaves a steady player with about **127,600 Credits** after 30 days.
- Keep existing supply, General Store, backpack and approved Personal Realm prices. Add Personal Realm purchases, repairs, storage and repeatable cosmetic decorations as useful sinks.
- Lower Blacksmith item-level upgrade costs, which currently rise much faster than crafting costs.
- Give materials their own storage tab, and keep overflow available instead of selling it automatically.
- Extend `economy_sim` before changing prices. Do not add trading between players or sell Credits.

## 1. What ships today versus what the docs say

| Area | Ships today | Docs and decisions |
| --- | --- | --- |
| Currency | Internal `coins` fields, which D111 keeps. Start with 100 Credits | Display as Credits, for example 200C (D111) |
| Selling | Neutral trader and faction vendors pay item value; faction vendors also give FP for eligible items | D34, D59; trader prices are not changed by the genre multiplier |
| Shops | Nine General Store offer types, including backpack upgrades; seven faction shop data sets remain | D34: generic goods for Credits; faction goods only for that faction's FP |
| Blacksmith | Crafting, upgrading, rerolling and salvaging with Credit and material costs | Builder-set prices of 600–25,000 Credits. D46 repairs are not yet a Blacksmith action |
| Personal Realm | Phase 1 purchases are not on `main` | Approved total **30,750 Credits**; D179 decorations and expansions are long-term sinks |
| Storage | 9,999 of each item; 400 catalog weapons and 400 newer gear pieces are technical bounds | Planned stash of 400–1,600 weight and equipment rack of 8–24 slots; overflow crate never deletes items |
| Taper | Raid and contract code applies the taper | D64 and D142: no taper on the highest live tier, permanently; lower tiers taper once higher ones exist |
| Simulation | Default run is 30 days; Blacksmith, escalation and Rift Challenges are absent | `economy.md` results are from Dec 19 and flag inflation |

## 2. Reference comparison: verified facts

| Reference | Verified fact | Use for Rifters |
| --- | --- | --- |
| **Old School RuneScape** | The game removes currency through construction, repairs to degrading equipment and purchases from NPC shops [1] | Combine one-time building purchases with recurring repairs and supplies |
| **EVE Online** | The developer publishes monthly economic reports that separate currency creation from currency removal [2] | Track each Credit source and sink separately in simulation and live analytics |
| **Path of Exile** | Many currency items are consumed to change equipment, which itself limits inflation. Gold added later can be used only with NPCs [3] | Keep rerolls optional and keep crafted and bound gear out of resale |
| **Escape from Tarkov** | Stash upgrades require currency, tools and prerequisite hideout stations [4]. Different traders specialize in different goods [5] | Give each hub vendor a clear role; charge storage upgrades in matching materials |
| **GDC** | A talk by Edward Castronova covers inflation, resource allocation and pricing, and using data to maintain an economy during live operation [6] | Review economy data after release as well as before it |

## 3. Sources and sinks

I reran `economy_sim` on `0926c82` with 300 players per archetype over 30 days. The main and contract sections completed; the run reached its time limit during later sections. The baseline below excludes the separate simulation with mob loot. Daily figures are 30-day averages; per-raid figures divide steady daily figures by 5 raids.

### Current sources — steady player

| Source | Credits over 30 days | Per day | Per raid, averaged over all raids |
| --- | --- | --- | --- |
| Neutral trader | 30,984 | 1,032.8 | 206.6 |
| Faction sales | 48,508 | 1,616.9 | 323.4 |
| Quests | 64,378 | 2,145.9 | 429.2 |
| **Total** | **143,870** | **4,795.7** | **959.1** |
| Starting Credits | 100 once | Once | — |

Quests provide **44.7%** of steady income. Focused play earns less because fewer faction quests are claimed: about **3,466 Credits a day** for the steady focused player, derived from 104,080 starting and earned Credits. Cautious and greedy pooled players earn **4,136** and **4,361** Credits a day. In the separate mob comparison, steady income rises by about **25 Credits per raid**, to 984.

The simulation includes knockout and boss-finish rewards in its income; do not add them again. Knockouts pay 24 Credits each when extracted. The simulator reports average boss-finish loot of 39 Credits per steady raid. Keep D105's guaranteed boss rarities.

### Other and planned sources

| Source | Estimate | Proposal |
| --- | --- | --- |
| Contracts | Current caps: 3 payouts and 600 Credits per day, 12 payouts per week. Genre multiplier can raise 600 to 660 (D59). Simulated replacement gave 464 contract Credits a day and lowered total steady income by 1.9% | Keep contracts as replacements for quest slots |
| Freelance jobs | Planned; none available now | Keep within their existing budget |
| Personal Realm generators | At most 300 Credits and 40 components a day, activity-gated | Retain caps. Credit output replaces freelance-job Credits. Decide generator materials with the regional model; do not let generators replace regional exploration |
| Rift Escalation and Rift Challenges | Not included in current simulation; no measured Credit estimate | Measure separately. D173 challenge loot stays unbanked until extraction. No new FP |
| Salvage and hub exchange | No direct Credits. Salvage returns at most 60% of item value | Materials may later be sold at the trader only if unbound. Check every route for profit |
| Class change refund | Half of the Credits and components spent on the Personal Realm (D43) | Record as a refund offsetting the class-change fee |
| Premium purchases | Disabled pending owner approval | Under D181, sell no Credits. Bound Cloth gives no Credits |

Report 06 proposes **12 direct components** per successful steady raid, worth about **114 Credits**, or about **428 Credits a day** at 3.75 successful raids. Keeping materials for building postpones or removes those sales. If those materials replace more valuable loot, Credit income falls; the exact change needs the simulation.

### Current sinks — steady player

| Sink or loss | Credits over 30 days | Per day | Per raid |
| --- | --- | --- | --- |
| Supplies | 4,495 | 149.8 | 30.0 |
| Backpack upgrades | 11,850 | 395.0 | 79.0 |
| **Actual Credit sinks** | **16,345** | **544.8** | **109.0** |
| Loot lost on death, not a Credit sink | 29,803 value | 993.4 | 198.7 |
| Items handed to quests, not a Credit sink | 15,900 value | 530.0 | 106.0 |

Actual sinks remove only **11.4%** of earned Credits. The remaining balance is **127,625 Credits**.

Blacksmith actions and the Convergence tribute already exist in code but are not represented in this simulation. Planned sinks are Personal Realm construction, repairs, storage upgrades, research-related repairs, class changes and decorations.

### Illustrative 30-day spending — proposal

| Purchase | Assumed use over 30 days | Credits |
| --- | --- | --- |
| Supplies and backpacks | Same as today's simulation | 16,345 |
| Personal Realm Phase 1 | All ten approved purchases | 30,750 |
| Blacksmith crafting | 1 Common, 2 Uncommon, 1 Rare at base prices | 7,600 |
| Upgrades and repairs | 10 of each, assumed 100 Credits each | 2,000 |
| Storage | First upgrade | 1,500 |
| Convergence | One tribute, only if unlocked | 20,000 |
| Decorations | Four medium decorations | 3,000 |
| **Total** | | **81,195** |

This is a scenario, not a simulated result. It would spend **56.4%** of today's steady income and leave about **62,775 Credits**. Without the Convergence tribute, spending is **42.5%**. Most of these purchases happen only once, so recurring decorations, repairs and cosmetic finishes are needed after day 30.

## 4. Price ladder — proposal

| Purchase | Price in Credits unless noted | Days of steady income | Change |
| --- | --- | --- | --- |
| Supplies | Bandage 30; canned food 30; battery 40; medkit 120 | Under 0.1 | Keep |
| General Store weapons | Crowbar 110; nail bat 180; machete 240; Fire Axe 460, at tier 1 | 0.02–0.10 | Keep |
| Backpack | 2,000 / 3,950 / 5,900; total 11,850 | 0.4 / 0.8 / 1.2 | Keep approved prices |
| Crafted gear, item level 1 | Common 600; Uncommon 1,500; Rare 4,000; Epic 10,000; Legendary 25,000 | 0.1 / 0.3 / 0.8 / 2.1 / 5.2 | Keep, as report 06 does |
| Crafted gear, item level 50 | 1,200 / 3,000 / 8,000 / 20,000 / 50,000 | Up to 10.4 | Keep current level factor initially |
| Item-level upgrade | **5% of crafting price** for that rarity at the destination level, rounded up | See below | Replace current formula |
| Full repair | **5% of crafting price**, rounded up; **1.5×** if broken; partial repairs proportional | Small | Add |
| Affix reroll | Uncommon 400; Rare 900; Epic 2,000; Legendary 4,500, times level factor | 0.1–0.9 at level 1 | Keep for now |
| Alchemy | **0 / 25 / 50 / 100 / 200** from Common to Legendary | Under 0.1 | Add small fee; basic healing recipe stays free of Credits |
| Personal Realm Phase 1 | Stash 1,500; craft station 3,000; clearing tiers 6,000 and 12,000; six pedestals 500 / 750 / 1,000 / 1,500 / 2,000 / 2,500. Total **30,750** | 6.4 for all | Keep exactly |
| Storage upgrades | **1,500 / 4,000 / 9,000 / 16,000** | 0.3–3.3 | Use existing draft prices |
| Decorations | **250 / 750 / 1,500** for small, medium and large | 0.05–0.3 | Add |
| Cosmetic gear finish | **500**, plus 1 matching Realm essence | 0.1 | Add; no stat change |
| Convergence tribute | 20,000 plus 3 rare-or-better items | 4.2 | Keep |
| Class change | 500 × level, at most 25,000; first change free within 7 days | 2.6 at level 25 | Keep D43 |

Casual players at half an hour a day need roughly twice as long. The free Camp Kit remains available so a player with no Credits can start another raid.

**Why change upgrades:** the current upgrade cost is 40, 80, 160, 320 or 640 Credits by rarity, **multiplied by the destination item level**. Raising a Rare piece to level 25 costs **4,000 Credits for that one level**, equal to crafting a new Rare at level 1. Raising it to level 50 costs 8,000. New crafted pieces already start at the character's level, so players are encouraged to replace favorite pieces. Under the proposal, a Rare upgrade would cost **298 Credits** to level 25 and **400** to level 50. Keep material requirements and switch them to report 06's matching materials.

**Catalog weapon repairs:** proposed full repair fee of **25% of the item's trader value**, minimum **10 Credits**, with the same 1.5× broken surcharge. Camp Kit items remain worth 0 and cannot be sold or salvaged.

All material costs follow report 06: builds and gear use the materials they are made of. Use its 127-unit Personal Realm plan. Keep the Golden Railroad Spike at **1,250 Credits** (D126). Do not sell common components directly for Credits in shops, except for the Bible 14 bound Cloth booster; otherwise shop materials can undermine regional exploration and report 06's exchange.

## 5. Shops — proposal

| Vendor | Role | Payment |
| --- | --- | --- |
| **Neutral trader** | Buys any eligible unbound loot. Does not need to sell items | Pays Credits only |
| **General Store** | Sells generic supplies, basic weapons, backpack upgrades and, later, general vendor decorations | Credits |
| **Faction vendors** | Buy that faction's genre items and sell genre-exclusive goods gated by rank | Pay Credits plus FP for eligible sales; faction offers cost only that faction's FP (D34) |
| **Blacksmith, Researcher and Alchemy** | Use, craft, repair and research items | Credits and matching materials; Researcher rules remain separate |

- Keep all major vendors in the Hub Plaza (D179). No player-to-player trading, auctions or transfers.
- On the selling screen, show both the trader price and the best faction destination, including FP. Add a bulk-sell preview that excludes locked items, materials needed for a pinned build, quest items and bound items.
- Add player locks or favorites to stop accidental sales. Exclude common building materials from default bulk selling once report 06's regional system ships.
- Faction purchases and crafting rewards give no resale Credits. Keep faction-rank decorations earned through FP; paid vendor decorations must not replace or bypass faction rewards.
- The fixed hub exchange from report 06 remains a separate material service. The input bundle is worth at least twice the received bundle.
- Refuse any purchase that would exceed a storage limit, before taking Credits.
- Every purchase must lose value if resold. Test crafting, salvage, exchange, repair and selling together, because combinations can create loops that a simple shop test misses.

## 6. Stash capacity and overflow — proposal

With 45 direct components a day, materials can fill the planned starting stash quickly. For example, if 45 units included only Lumber at weight 2, they would weigh 90 and fill 400 weight in about **5 days**, without salvage or other loot. Fifteen common materials also mean players save several different stacks at once.

| Storage | Proposed capacity | Progression |
| --- | --- | --- |
| General items | **400 / 700 / 1,000 / 1,300 / 1,600 weight** | Keep planned tiers |
| Materials tab | **300 units of each common material** initially; later **450 / 600 / 750 / 900** | Separate from general weight. Each material remains one saved count |
| Essences and rare materials | **50 of each** initially; later **75 / 100 / 125 / 150** | Stored in the materials tab |
| Equipment rack | **12 / 16 / 20 / 24 / 32 pieces** | One view for catalog weapons and newer gear, as report 05 recommends. Equipped pieces do not count |
| Premium storage | Existing separate premium storage | Unchanged |

Give every player the starting capacities at the **hub stash**, without requiring a Personal Realm purchase. The paid Personal Realm stash can share the same inventory and provide access there; it should not create a second inventory. Storage upgrades cost Credits and materials matching the visible upgrade, such as Lumber and Scrap Metal for a wooden, metal-braced cabinet.

- **Overflow:** follow Bible 3.11 and never delete or automatically sell extracted loot. Put excess in an overflow tab. Warn at **80%** and **100%** capacity. Players can sell, salvage or move overflow items themselves.
- Never prevent an extraction from banking loot. If a player still has overflow after returning, allow them to play; if the overflow itself reaches a proposed **200 additional units of weight or 12 equipment pieces**, show a clear prompt to clear it before the next raid. This protects saved-profile size.
- Remove the planned 72-hour automatic sale. A player who misses a few days should not lose materials or a faction sale.
- **Migration:** preserve all existing items. Put excess existing items into a usable archive and let the player move them back when space opens. Archive items remain usable for crafting.
- **Limits today:** at the current hard limits, `Stash.add` clamps counts and `addGear` skips extra weapons without reporting a loss. Add a warning and overflow handling before introducing new limits.
- **Anti-hoarding:** use capacity limits, bulk actions and useful material recipes. Do not charge recurring storage fees or tax balances.
- Show Materials, Supplies, Gear, Favorites and Overflow tabs, with controller and touch controls. Keep backpack stacks at 20 initially.

## 7. Simulation requirements and target bands — proposal

Extend `economy_sim` with the following, reporting days **1, 7, 30, 60 and 90**:

1. Personal Realm purchases with approved Credits and report 06's regional materials, including Stone if approved.
2. Blacksmith crafting, upgrades, rerolls, repairs and salvage; Alchemy; the fixed hub exchange; class changes and refunds.
3. Player progression across runs with the D64/D142 taper, report 08's proposed XP, and stat effects on searching and carrying.
4. Rift Escalation, Rift Challenges and D105 boss loot, within farming caps.
5. Stash capacity, materials actually kept or sold, overflow and storage upgrades.
6. Generators, contracts, genre multipliers of **1.10 and 0.60**, focused and pooled factions, and the Rust Lands faction merge.
7. A casual archetype playing **30 minutes a day**, plus the existing three archetypes.
8. A full ledger: starting Credits + sources − sinks = ending Credits, for each player. Keep item losses separate.

| Band | Proposed target |
| --- | --- |
| Steady income | **4,300–5,300 Credits a day** at tier 1 before genre multipliers. New passive systems keep each archetype within **+3%** of baseline |
| Tier income | Keep existing maximum increases over tier 1: **0%, 12%, 24%, 36%** for tiers 1–4 |
| Quest income | At most **50%** of steady Credit income |
| Credit sinks | At least **40%** of steady income over the first 30 days; at least **50%** over 90 days with recurring cosmetic and repair spending |
| Late accumulation | Median balance growth over days 61–90 at most **50%** of income during that period |
| Beginner access | A broke player can always start with the free Camp Kit. A steady player can buy the first backpack or the 1,500-Credit Personal Realm stash within **2 days** |
| Long-term goal | At least one desirable Credit purchase costs **3 or more days** of steady income |
| Materials | About **12 direct components** per successful steady raid; every region supplies every common material. Personal Realm Phase 1 completes in about **7–14 steady days** through direct drops and salvage |
| Loops | No combination of buying, selling, crafting, salvaging or exchanging creates Credits or FP |
| Risk | Greedy play earns at least as many Credits per hour as cautious play, while losing more loot to deaths |
| Storage | Fewer than **10%** of steady players overflow during the first 14 days; **zero** extracted items deleted |
| Factions | No faction rank reached earlier than the corresponding current baseline without lead and owner approval. Manual overflow sales follow existing faction rules |

## 8. Conflicts found

1. `economy_sim` includes neither Blacksmith spending nor several planned and built systems. Bible 3.7 says the economy document and simulator model all sinks.
2. `base_plots.md` and `economy.md` say overflow is sold automatically after 72 hours; Bible 3.11 says overflow goes to a crate and is never deleted.
3. `base_plots.md` says nothing is ever deleted, but current storage code silently clamps item counts and skips weapons beyond technical limits.
4. Older base and economy plans describe a 45,000-Credit, 900-component template and separate vault upgrades; D179 and the approved Personal Realm Phase 1 use a different set costing 30,750 Credits.
5. Blacksmith upgrades cost much more at higher item levels than crafting new gear, discouraging players from keeping a piece.
6. Bible 3.7 still describes the old square-root XP formula as today's formula; the code uses D38.
7. D142 permanently keeps the highest live tier free of taper. Several Bible and game documents still describe only D64's temporary exception.
8. The General Store supply-buying path charges before adding items and does not check whether the 9,999-item limit will discard part of the purchase.

## 9. Recommendations

| Change | When |
| --- | --- |
| Add overflow protection and reject purchases that do not fit | First |
| Extend the simulation and run report 06's material changes | First |
| Implement D64/D142 taper exception | First |
| Release Personal Realm Phase 1 at approved Credit prices with matching materials | First after sign-off |
| Add repairs and lower upgrade costs before enabling gear drops | First, before gear drops |
| Add material storage, bulk-sale safeguards and storage upgrades | Next |
| Add cosmetic decorations and finishes | Next |
| Add generators and later Personal Realm expansion costs | Later |
| Review live source and sink data after release | Later |

## 10. Open questions for the owner

1. **Main sinks:** A. Use Personal Realm purchases, repairs, storage and optional cosmetics at the proposed prices (recommended). B. Use Personal Realm purchases only and review after 30 days. C. Reduce Credit income while adding fewer sinks. D. Raise Blacksmith crafting prices.
2. **Blacksmith upgrades:** A. Set each upgrade to 5% of the corresponding crafting price (recommended). B. Keep current upgrade costs. C. Set each upgrade to 10% of the corresponding crafting price. D. Remove item-level upgrades and keep crafting new pieces.
3. **Material storage:** A. Add a separate materials tab with per-material limits (recommended). B. Count all materials against the planned general weight limit. C. Count stored materials at one quarter of their carrying weight. D. Keep current storage without a total limit.
4. **Overflow:** A. Keep overflow until the player chooses what to do (recommended). B. Automatically sell only eligible general loot after 72 hours. C. Automatically sell only after seven days. D. Allow the player to opt into automatic selling.
5. **Storage access:** A. Give basic storage at the hub to everyone and use the Personal Realm stash as another access point (recommended). B. Unlock planned storage tiers only after buying the Personal Realm stash. C. Give every player maximum starting storage. D. Delay all storage limits until Personal Realm Phase 2.

## Sources

1. Sink (economy) — Old School RuneScape Wiki. <https://oldschool.runescape.wiki/w/Sink_(economy)> (checked 2026-12-29).
2. Monthly Economic Report - March 2026 — EVE Online. <https://www.eveonline.com/news/view/monthly-economic-report-march-2026> (checked 2026-12-29).
3. Path of Exile — Wikipedia. <https://en.wikipedia.org/wiki/Path_of_Exile> (checked 2026-12-29).
4. EFT Stash Management Guide: Containers and Cases — Tarkov Kit. <https://tarkovkit.com/en/guides/stash-management-guide/containers-and-stash-organization> (checked 2026-12-29). Secondary guide.
5. Trading — Escape from Tarkov Wiki. <https://escapefromtarkov.fandom.com/wiki/Trading> (checked 2026-12-29).
6. Building Sustainable Game Economies: The Three Design Pillars — GDC Vault, Edward Castronova. <https://gdcvault.com/play/1028982/Building-Sustainable-Game-Economies-The> (checked 2026-12-29).

Checks skipped: full completion of the economy simulation, which timed out after 120 seconds during its later sections (including tiers); live player economy data; phone and Xbox playtests; open Personal Realm branch beyond the figures recorded in report 06.
