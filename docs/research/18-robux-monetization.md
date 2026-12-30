# 18 — Robux monetization: cosmetics, boosters, later kits and open pricing questions

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](../../games/extract/docs/DECISIONS.md). Building waits for signed-off specs.
>
> - **D296 Purchase recovery scope.** *Lead interpretation, pending owner change:* D276 means **keeping receipt IDs, preventing duplicate grants and restoring purchases** paid for but not received. Roblox does send a refund webhook, which corrects D276's note that games are not told; using it **needs an external endpoint later** and separate owner approval. Until then the owner reviews refunds. Rifters still cannot issue Robux refunds.

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D236 First paid set.** The first paid set is **cosmetics and emotes**. Every product stays off until sys_owner approves it (D181).
> - **D237 Prices.** Boosters cost **49 / 99 / 149 Robux** by tier. Cosmetics keep the proposed **49 to 99 Robux**.
> - **D238 Later boosters.** Later boosters are **Tier I only, with daily caps**. The cap values are set in the Robux spec.
> - **D239 Storage and squad boosters later.** **Extra storage and squad boosters** may both be sold later. Replaces Bible 14's "selling stash space is not approved". *Lead interpretation, pending owner change:* keep paid storage modest so it is not pay-to-win; squad boosters cover XP and resources only, never FP.
> - **D240 Free boosters and cosmetics.** Every player gets **one free tier I XP booster and one free tier I resource booster each week**, plus **one free cosmetic each month**.
> - **D241 Private servers.** Whether to offer private servers is **decided after launch**.
> - **D276 Automated purchase recovery.** The owner chose to **automate refunds first**. *Lead interpretation, pending owner change:* Roblox handles Robux refunds and does not tell games, so this means keeping receipt IDs, automatically preventing duplicate grants, and letting players restore purchases they paid for but did not receive. *Design note:* Rifters cannot issue Robux refunds itself, but `monetization-tech.md` records that Roblox sends a Transaction Refunded webhook, which would need an external endpoint and separate approval. Whether that counts as the automation wanted is an open item (research 24). *(2026-12-29: see D296.)*

**Target file:** `docs/research/18-robux-monetization.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `1538e3d`, Game Bible rev 49, published reports 01–12, reports 13–17 and the two earlier monetization reports. This report responds to sys_owner's request for a full research pass and sys_owner's question about optional Robux purchases that do not unbalance play for others. New features remain on hold until the pass ends and sys_owner signs off. All new prices, names, effects and limits below are proposals.

## Summary

- Start with three permanent cosmetic offers, reusing the two existing catalog items and adding one backpack appearance. Open the shop only in the hub after the player's first session.
- Keep every product disabled until sys_owner approves it. Only sys_owner creates product IDs.
- Add one small XP booster and one fixed bound-Cloth booster later, after economy simulation. Keep D181's Cloth-only rule and show exactly what the Cloth can make.
- Keep faction cosmetics, housing and Personal Realm progression, the Camp Kit and the Safe Pocket outside paid offers.
- Consider premium kits only after cosmetics have shipped and sys_owner asks for them.

## 1. What ships today versus what the docs say

| Area | Current main | Docs and decisions |
| --- | --- | --- |
| Catalog | Eight definitions: two cosmetics, three XP boosters and three resource boosters. The catalog contains no prices or platform IDs and says nothing live reads it yet [1] | Bible 14 says prices, product names and tiers remain undecided [2] |
| Approval | Global, category and individual approval switches are all false. Dev and Prod ID maps are empty [3] | Every product stays disabled until sys_owner approves it [4, 2] |
| Delivery | Receipt handling exists only as test helpers; no live receipt or purchase-prompt code was found | Bible 14 requires one receipt handler in every hub and map place and an atomic purchase inbox [2, 5] |
| Earned cosmetics | Seven earned faction beam colors already have distinct names and colors [6] | Faction cosmetics stay earned with FP; premium cosmetics are separate items [2] |
| Resource boosters | The catalog defines resource-booster names without quantities [1] | D181 allows fixed bound Cloth only [4]. Report 06 makes Cloth useful for fewer builds because costs must match visible materials [7] |

## 2. Reference comparison: verified facts

| Reference | Verified fact | Use for Rifters (opinion) |
| --- | --- | --- |
| Deep Rock Galactic | Steam's Deluxe Edition adds three cosmetic packs to the base game, and higher editions add more. Players can also unlock thousands of cosmetics, weapons and upgrades [8] | Keep earning cosmetics through play central. Sell separate decorative choices |
| Warframe | Some color palettes and other cosmetics require its premium currency. Most purchasable color palettes cost 75 Platinum. The same currency buys boosters that double resource drops, and players can trade it [9, 10] | Copy clear, direct cosmetic purchases only. Do not copy doubled drops or trading |
| Pressure | Its official wiki lists purchases starting at 49 and 99 Robux for currency packs [11] | Use 49 and 99 Robux as recognizable price anchors, without selling currency |
| Roblox passes | Passes are one-time purchases; repeatable consumables use developer products. Permanent pass ownership should be checked with the platform's permanent-ownership check [12] | Sell cosmetics as passes and boosters as developer products |
| Roblox pricing | Regional pricing is enabled by default for passes through Managed Pricing; developer products need separate setup. Regional prices do not exceed the default price [13] | Ask sys_owner to review the setting when creating IDs, and display the price returned for the current player |
| Roblox policy | Enhanced resource drops are listed among paid random items [14] | Keep resource bonuses fixed and independent of loot rolls |

## 3. Launch cosmetics — proposal

| Phase | Offer and key | Fixed contents | Proposed Robux | Free alternatives |
| --- | --- | --- | ---: | --- |
| First cosmetics | **Glasswing Beam**, existing `cosmetic_glasswing_beam` | One permanent flashlight color | 49 | Default beam and seven earned faction beams |
| First cosmetics | **Patched Wanderer Pack**, existing `cosmetic_patched_wanderer_pack` | One permanent primitive backpack appearance | 99 | Default backpack and earned decorations |
| First cosmetics | **Folded Star Pack**, proposed key `cosmetic_folded_star_pack` | One permanent backpack appearance with three small flat block ornaments | 99 | Default backpack and earned decorations |
| Later boosters | **XP Booster I**, existing `xp_booster_1` | +10% character XP for 15 active raid minutes | 25 | Normal XP from every extraction |
| Later boosters | **XP Booster II**, existing `xp_booster_2` | +20% character XP for 30 active raid minutes | 49 | Normal XP |
| Later boosters | **XP Booster III**, existing `xp_booster_3` | +25% character XP for 60 active raid minutes | 89 | Normal XP |
| Later boosters | **Resource Booster I**, existing `resource_booster_1` | +2 bound Cloth on eligible successful extractions, 15 active raid minutes | 25 | Found Cloth and salvage |
| Later boosters | **Resource Booster II**, existing `resource_booster_2` | +3 bound Cloth on eligible successful extractions, 30 active raid minutes | 49 | Found Cloth and salvage |
| Later boosters | **Resource Booster III**, existing `resource_booster_3` | +4 bound Cloth on eligible successful extractions, 60 active raid minutes | 89 | Found Cloth and salvage |

Keep all offers in the hub, with no purchase prompts during the first session, in line with report 16. Every row stays disabled until separately approved. The later booster phase can begin with **only tier I of each kind**; enable higher tiers after reviewing results. Boosters to character progression and resources are allowed by D181, but they are not required for the first cosmetic release.

**Keep earned and paid items distinct.**
- Reserve faction colors, faction emblems, quest keepsakes, titles showing achievements and boss trophies for earned rewards.
- Use decorative travel and geometric themes for paid items. Label shop tabs **Premium** and **Earned**, and show how each earned item is obtained.
- Do not sell the seven faction beams, other faction cosmetics, Personal Realm upgrades or Personal Realm decor.
- Allow a local preview in the hub before purchase. Previewing never grants the item.
- Give the Glasswing Beam a color distinct from the seven earned beams, after a phone readability check. Build everything from primitive parts within existing art budgets. A cosmetic must not change flashlight brightness, range, enemy detection, hit size, sound cues or visibility. Do not imitate enemy warning colors or rarity markers.
- Let players hide other players' premium cosmetics locally if phone performance suffers; this is a later accessibility option.
- Keep paid cosmetics available rather than rotating them out. Do not use countdown sales.

## 4. Boosters — proposal

Start only after cosmetics have been available for at least **two weeks** and the receipt flow works across all places. Hide boosters until the player reaches **level 5** and finishes **one regular raid**, matching the level previously proposed for gameplay purchases [15]. Never activate a booster automatically at purchase, in the tutorial, or during a raid.

| Rule | Proposed setting |
| --- | --- |
| Time | Manual activation in the hub. Count only active raid time. Pause in hub, teleports and offline, as Bible 14 requires [2] |
| XP | Apply only to character XP from successful extraction, proportional to the covered share of the raid. Maximum **+25%** and **+500 bonus XP per UTC day** |
| Resources | Fixed Cloth only, awarded on successful extraction if the booster covered at least half the raid. Maximum **12 bonus Cloth per UTC day** |
| Purchases | At most **2 boosters per UTC day**, counting both kinds; hold at most **60 minutes** active plus queued time per kind |
| Stacking | One XP and one resource booster may run together. Overlapping same-kind effects use only the highest; the same tier queues time, and a different tier waits in the inbox |
| Storage | Keep bonus Cloth in separate premium storage. Carry unused stored Cloth forward without expiry |
| Exclusions | No FP, skill XP, Rift Shards, Credits, quest credit, changed loot chances or effect on enemy scaling |

**Meaning of the XP cap.** Report 08 assumes 4,800 XP per day for a steady player and 2,400 for a casual player [16]. A 500 XP maximum is about **10.4%** of the steady baseline and **20.8%** of the casual baseline. Apply the booster after the existing genre multiplier and reward taper, preserving D142. Do not boost the additional non-raid XP proposed in report 08.

**Does Cloth-only still fit?** Yes, with a narrower purpose. Report 06 keeps Cloth for Padded Coats, whose smallest proposed recipe uses 6 Cloth and 2 Leather, and for cloth decorations such as rugs [7, 17]. Most Personal Realm construction uses other materials. Twelve bonus Cloth could cover the Cloth portion of two such smallest coats, but the player would still need Leather.

Keep Cloth-only under D181. Before purchase, show **three current compatible recipes** and state that this Cloth cannot build most housing pieces, be exchanged, sold or used for quests. If the player already holds **36 bonus Cloth**, block new resource-booster purchases and explain why; still deliver any purchase already completed. This threshold is three days of the daily cap.

Do not let boosting change regional material preferences: every region still drops some of each common material, and rarer Realm, region, mob and boss materials remain earned through exploration and play. Binding must persist into crafted outputs. Merging paid and free items must preserve binding. Block bonus Cloth and anything made with it from the hub exchange, salvage loops, faction sales, quests and Convergence tribute. Prevent other players from picking up these items if dropped, closing the transfer path found in report 15 [2, 7, 18, 19].

**Simulation gate.** Run the economy simulation for casual, steady and heavily boosted players. Proposed acceptance: no direct Credits or FP from bonus Cloth, no sale or exchange of premium outputs, and no bought item replacing access to rarer materials. Measure indirect effects on Credits and FP against report 07's economy rules [18]. If a recipe needs a check that the current simulation cannot perform, leave that booster off.

## 5. Prices — proposal

Keep the prices already proposed in the earlier Rifters strategy: Glasswing Beam **49**, Patched Wanderer Pack **99**, and booster tiers **25 / 49 / 89 Robux** [15]. Price the proposed third cosmetic, Folded Star Pack, like the other backpack at **99 Robux**. All figures in the offer table are default prices.

- **49 and 99 Robux:** Pressure's smallest currency packs use these prices [11]. They are anchors only; Rifters does not sell currency.
- **25 and 89 Robux:** the earlier Rifters proposals for the smallest and longest boosters. The lowest price gives players a small trial; the highest keeps even the longest booster below the price of a permanent backpack cosmetic.

Nothing found in this pass gives an evidence-based reason to change those prices before there is player data. These comparisons do not establish what Rifters players will pay. Warframe's palette prices are in **Platinum**, not Robux, so they are not converted into Rifters prices [10].

Roblox enables regional pricing by default for passes [13]. Keep that default for cosmetic passes and leave booster developer products at default prices initially. Display exact contents and the current player's Robux price on phone and Xbox; if the price cannot load, disable purchase until it does. If sys_owner reduces a price later, do not charge existing owners again. A cosmetic price reduction in another extraction game was followed by refunds of the difference [20], so review any reduction before announcing it.

## 6. Open items in Bible 14 — proposals

| Open item | Recommendation |
| --- | --- |
| Prices, product names and tiers | Adopt the offer table. Keep existing catalog keys and display names for all eight current products. Show tier I boosters first |
| Emotes | Do not include paid emotes in the first release. Later, add free hub emotes first. If sold, reuse the earlier **Lantern Salute** proposal: one fixed hub-only emote as a permanent pass at a proposed **39 Robux**, with no effect in raids [15] |
| Extra stash space | **Do not sell.** Keep stash capacity earned through the free progression and housing systems. Revisit only after storage caps are live and free storage proves insufficient |
| Private servers | Later, offer **free** private servers on the existing experience, subject to Roblox and parental settings [21]. Keep rewards identical to public play and verify return routes from raids |
| Squad-wide boosters | Do not sell at first. They create pressure within squads and complicate caps. If reconsidered, require a recipient to accept, apply the same daily caps and ensure solo players are not disadvantaged |
| Daily caps | Adopt two booster purchases per UTC day, +500 bonus XP and +12 bonus Cloth, shared across free and paid boosters |
| Free weekly rewards | Give every player one free tier I XP booster after the first successful regular extraction of each UTC week, as in the earlier strategy. Use no streak and the same daily caps; if the holding limit is full, keep the free booster in the inbox |
| Receipt-history retention | Keep every purchase identifier permanently with the profile. Compact nonessential details after **90 days**, following the earlier technical report. Warn at 1 MB and stop new prompts at 2 MB, while delivering completed purchases [5] |
| Refund handling | Start with owner-reviewed corrections. Recheck permanent pass ownership through Roblox. For developer products, remove only the unused refunded benefit, once. Never take free items or create negative balances. Delay any automated webhook until separately approved [5] |

D53 remains on hold: no paid research speed-ups and no premium research slot [4]. Do not add subscriptions or ads. Keep gifting, trading and paid random items prohibited.

## 7. Later kits: guardrails only

Do not define or enable kits now. After cosmetics ship, sys_owner may separately request a kit proposal. Any such proposal must meet these guardrails:
- fixed contents shown before purchase, using existing common weapons that free players can also obtain;
- lasts **1 or 2 raids**, or until the weapon breaks; no repair, sale, salvage, research, trading or conversion [2];
- no faction-exclusive, rare or legendary gear, no changed boss scaling and no advantage that free players cannot match;
- count a raid only when the player actually arrives; failed teleports must not consume a kit;
- bind all kit contents and prevent other players from picking them up;
- store unused kits permanently in the purchase inbox;
- keep the free Camp Kit and Safe Pocket unchanged;
- no purchase prompt after death or during a raid;
- release only to players at **level 5** or above; proposed limits of **2 purchases per UTC day** and **3 unused kits**, following the earlier strategy report [15];
- pass the same economy and faction simulation, and receive separate approval from sys_owner.

## 8. Conflicts found

1. The earlier premium purchase strategy names boosters Bright Hours and Mender's Stores, while PremiumCatalog uses generic names such as XP Booster I; Bible 14 still lists names and tiers as undecided.
2. Bible 14 allows fixed bound Cloth boosters, but under report 06's material-matched costs Cloth helps with fewer builds, which can make the offer less useful than players expect.
3. The earlier premium purchase strategy makes paid emotes part of the first launch, whereas this report starts with three visual cosmetics; that strategy also proposes paid extra stash space, which Bible 14 has not approved.
4. The earlier technical report describes squad boosters for players who join mid-raid, while report 15 recommends keeping raids closed once they launch.
5. Older design and progression documents contain broader restrictions on Robux than Bible 14; Bible 14 already states that it takes precedence, but those older passages remain.
6. Report 15 found that manually dropped raid items can be picked up by a squadmate; items made from bound bonus Cloth or supplied by premium kits would need protection from this transfer.
7. The release checklist republishes the last good release on rollback, while the premium technical report requires every rollback to preserve premium save data; an older release could erase that data.

## 9. Recommendations

| Order | Change |
| --- | --- |
| **First** | Have sys_owner decide names, tiers and prices, and record them in Bible 14 |
| **First** | Finish receipt handling, ownership checks, migrations and refund procedures with all switches off |
| **First** | Build the three cosmetic previews and offers; sys_owner creates IDs separately for Dev and Prod and approves each product |
| **Later** | Simulate and, if approved, introduce tier I XP and Cloth boosters at least two weeks after cosmetics |
| **Later** | Review outcomes before adding higher booster tiers, emotes or free private servers |
| **Later** | Consider kit guardrails only if sys_owner asks for kits |

## 10. Open questions for the owner

1. **First cosmetics:** A. Three cosmetics: Glasswing Beam, Patched Wanderer Pack and Folded Star Pack (recommended). B. Only the two existing catalog cosmetics. C. Backpacks only. D. No paid cosmetics yet.
2. **Booster assortment:** A. Introduce tier I of each kind first and keep higher tiers off until review (recommended). B. Introduce all six booster tiers after simulation. C. Introduce XP boosters only. D. Introduce no boosters.
3. **Resource material:** A. Keep fixed bound Cloth and show its recipes (recommended). B. Keep Cloth and add more free-to-use Cloth decoration recipes. **Option that changes D181:** C. Offer a fixed choice between several bound common materials. D. Disable resource boosters.
4. **Prices:** A. Use 49 and 99 Robux for cosmetics and 25 / 49 / 89 for booster tiers, retaining earlier proposed prices (recommended). B. Raise booster tiers to 49 / 99 / 149 Robux and retain cosmetic prices. C. Set every cosmetic to 49 Robux. D. Set prices only after a further owner review.
5. **Extra storage and squad boosters:** A. Sell neither (recommended). B. Sell only extra storage later, if sys_owner separately approves this change. C. Sell only squad boosters later. D. Sell both later, if sys_owner separately approves paid storage.
6. **Private servers:** A. Free private servers later (recommended). B. Never offer them. C. **Option requiring separate approval:** paid private servers at a proposed 99 Robux per month. D. Decide after launch data.
7. **Free weekly rewards:** A. One free tier I XP booster per week after a successful regular extraction, without a streak (recommended). B. No recurring free booster; keep normal free equipment and earned cosmetics. C. One free earned cosmetic per month without attendance requirements. D. One free resource booster per week.
8. **Receipts and refunds:** A. Keep receipt identifiers permanently, compact details after 90 days, and use owner-reviewed refunds (recommended). B. Keep complete receipt details permanently. C. Build automated refund handling before any sale. D. Delay all sales until a separate receipt system is approved.

## Sources

1. games/extract/shared/src/shared/PremiumCatalog.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/shared/PremiumCatalog.luau> (checked 2026-12-29).
2. docs/bible/14-premium-purchases.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/bible/14-premium-purchases.md> (checked 2026-12-29).
3. games/extract/shared/src/server/PremiumConfig.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/server/PremiumConfig.luau> (checked 2026-12-29).
4. games/extract/docs/DECISIONS.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/docs/DECISIONS.md> (checked 2026-12-29).
5. docs/research/monetization-tech.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/research/monetization-tech.md> (checked 2026-12-29).
6. games/extract/shared/src/shared/Cosmetics.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/shared/Cosmetics.luau> (checked 2026-12-29).
7. docs/research/06-crafting-and-materials-economy.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/research/06-crafting-and-materials-economy.md> (checked 2026-12-29).
8. Deep Rock Galactic — Steam / Ghost Ship Publishing. <https://store.steampowered.com/app/548430/Deep_Rock_Galactic/> (checked 2026-12-29).
9. Platinum — WARFRAME Wiki contributors. <https://wiki.warframe.com/w/Platinum> (checked 2026-12-29).
10. Color Palettes — WARFRAME Wiki contributors. <https://wiki.warframe.com/w/Color_Palettes> (checked 2026-12-29).
11. Shops — Official Pressure Wiki. <https://urbanshade.org/wiki/Shops> (checked 2026-12-29).
12. Passes — Roblox. <https://create.roblox.com/docs/production/monetization/passes> (checked 2026-12-29).
13. Regional pricing — Roblox. <https://create.roblox.com/docs/production/monetization/regional-pricing> (checked 2026-12-29).
14. Paid random items policy guidelines — Roblox. <https://create.roblox.com/docs/production/monetization/paid-random-items> (checked 2026-12-29).
15. docs/research/monetization.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/research/monetization.md> (checked 2026-12-29).
16. docs/research/08-progression-levels-and-skills.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/research/08-progression-levels-and-skills.md> (checked 2026-12-29).
17. docs/research/10-personal-realm-housing-decoration.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/research/10-personal-realm-housing-decoration.md> (checked 2026-12-29).
18. docs/research/07-credits-economy-and-shops.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/research/07-credits-economy-and-shops.md> (checked 2026-12-29).
19. docs/research/09-factions-and-fp-pacing.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/research/09-factions-and-fp-pacing.md> (checked 2026-12-29).
20. Arc Raiders' Cosmetics Just Got Cheaper After Community Backlash — TheGamer. <https://www.thegamer.com/arc-raiders-price-reduction-cosmetics-duo-queue/> (checked 2026-12-29). Published 2025-11-13; older.
21. Private servers — Roblox. <https://create.roblox.com/docs/production/monetization/private-servers> (checked 2026-12-29).

Checks skipped: live Creator Hub pricing, player willingness to pay, phone and Xbox cosmetic previews, receipt behavior in Roblox, and a new economy simulation.
