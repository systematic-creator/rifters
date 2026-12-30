# 33 — Economy: expanding economy architecture

**Target file:** `docs/research/33-expanding-economy-architecture.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

## Summary

Give every Rifters reward, price, conversion and sink one entry in a central economy registry. New features should draw from a shared budget for their category, and an automated check should show their combined effect before release. Prefer visible limits and voluntary sinks. Keep extraction as the best source of valuable loot. Current rules, including no player trading, remain until sys_owner approves changes (D396).

## 1. Basis

Rifters main `1feef6d`, Game Bible rev 67 [1, 2, 3]. All new thresholds and allocations below are proposals. This report assumes that any future player trading would be approved separately, happen in the hub, and move existing goods without creating Credits or FP.

## 2. Game survey

**EVE Online.** Most items are manufactured by players from mined materials, while some NPC activity also supplies items [4]. ISK enters through activities such as NPC bounties; taxes and reprocessing costs remove currency. Reprocessing converts items back into minerals. Ship destruction removes items, but buying a replacement from another player mainly transfers ISK rather than destroying it [4, 5, 14]. EVE University describes an earlier problem: NPC mission loot competed with player manufacturing, lowering prices until later balance patches [4]. Developers publish reports separating currency faucets [5]. The lesson is to track items and currency separately and compare every new source with existing sources.

**Path of Exile.** Players trade using crafting currency items, which can also be consumed to modify equipment. Using those items removes them from circulation. Gold, added in patch 3.25, cannot be traded between players [6]. Challenge leagues start separate economies, and league content has added many currencies [6]. Vendor exchanges convert unwanted items into other items. The lesson is that useful, consumable materials stay desirable, but adding a new currency for each feature makes the economy harder to understand. Rifters should not copy seasonal wipes into its persistent progression.

**RuneScape and Old School RuneScape.** Coins come from activities such as monsters and selling goods; players convert resources through skills. Old School RuneScape's Grand Exchange currently charges a 2% tax, raised from 1% in May 2025. Most of that tax is removed, and some buys items that are then deleted [7]. RuneScape introduced its Grand Exchange in 2007 alongside strict trade limits aimed at real-world trading. Those limits reduced prices and also inconvenienced ordinary traders; free trade returned in 2011 [8]. The lesson is to tax or limit trades visibly and consider every route by which items move.

**Albion Online.** Players gather and craft equipment, and combat can destroy equipment. The NPC Black Market buys player-made gear and feeds drops; its wiki says it also destroys a portion of lower-tier gear [9]. This connects player production to NPC loot. Rifters can borrow the idea of linking supply and demand, while keeping its co-op PvE design and existing loss protection.

**World of Warcraft.** Quests, defeated enemies and vendor sales create gold. Repairs, travel, auction fees and expensive optional mounts or other goods consume it. Players trade through auction houses [10]. The 2015 WoW Token connected gold to paid game time [10]. Personal garrisons in Warlords of Draenor became a notable source of gold [11], and gold sellers affected item prices by flooding markets [10]. The lesson is to count passive or convenience rewards in the same budget and keep Robux separate from Credits.

**Diablo 3.** Gold and real-money auction houses let players buy and sell equipment. Crafting and vendors also existed, but trading dominated the search for upgrades. The auction house became nearly required for meaningful gear. Blizzard reduced valuable drops to slow farming for the auction house, making good drops harder for everyone to find. Both auction houses closed on March 18, 2014. Loot 2.0 increased useful drops, and legendary and set items became mostly account-bound [12].

Diablo 3 shows that making the best loot easy to buy can make finding loot feel less satisfying. Rifters should keep named Legendaries with region bosses, keep personal raid drops useful, and never connect trading to Robux or real money.

## 3. Current Rifters inventory

Spec numbers below refer to `docs/specs/` [3]. "Faucet" creates value; "sink" removes it; "converter" changes one form into another.

| Type | System | Definition |
|---|---|---|
| Faucet | Starting Credits and supplies | Bible 3.7 |
| Faucet | Extracted raid materials, supplies and personal container loot; region tiers 1 to 11 increase rewards | Spec 02 §10; spec 05 sections 3, 7, 11 |
| Faucet | Mob, elite, boss and Rift Challenge loot, including Legendary gear | Spec 05 sections 3–4; spec 06 §13 |
| Faucet | Quest boss rewards: contract reward, 1 Rift Shard and normal boss loot | Spec 08 §9 |
| Faucet | Rare events: Blood Moon changes loot; Rift Surge adds a value-matched cache | Spec 08 §12 |
| Faucet | Character XP and skill XP | Spec 04 sections 3, 5 |
| Faucet | Hub contract board, main quest routes, hidden quests, guide quests and tutorial replay | Spec 08 sections 5, 6, 8, 10, 11 |
| Faucet | Faction quests, other FP sources, faction rank Credits and gear | Spec 07 sections 2–5; spec 05 §9 |
| Faucet | Personal Realm resource generator, at most 6 materials a day | Spec 03 §6 |
| Faucet | Daily login rewards, Codex milestones, community cosmetics | Spec 08 sections 15–16; spec 09 §8 |
| Faucet | Robux products and free weekly or monthly rewards; paid products remain disabled | Spec 11 sections 4–7 |
| Faucet, planned | Dungeon Rifts, under research only | D395; research 29–32 |
| Converter or refund | Prestige refund of half the Personal Realm upgrade cost | Spec 03 §10 |
| Sink | Raid death, disconnect and collapse destroy unbanked loot, subject to beginner protection and Safe Pocket | Spec 06 §4 |
| Sink | Consumables, backpack upgrades and General Store purchases | Bible 3.7; spec 02 §6 |
| Sink | Repairs, item upgrades, affix rerolls and quality enhancement | Spec 02 sections 5–8; spec 05 sections 6, 8 |
| Sink | Personal Realm buildings, storage, decorations and storage upgrades | Spec 03 sections 2, 7–8 |
| Sink | Class changes | Spec 03 §3 and §10 |
| Sink | Convergence tribute of 20,000 Credits | Bible 3.7; spec 07 §7 |
| Converter | Faction shop purchases consume FP and give faction goods; FP-bought weapons are bound | Bible 3.7; spec 07 §2 |
| Converter | Trader sales turn items into Credits, with 5% fewer Credits | Bible 3.7; spec 05 §8; D386 |
| Converter | Hub material exchange, 2:1 value or worse for the player | Spec 02 §9 |
| Converter | Crafting at hub and Personal Realm stations; gear Credit costs are 10% higher | Spec 02 sections 2, 5–7; D386 |
| Converter | Salvage returns limited materials | Spec 02 §7.6 |
| Sink | Cosmetics and decorative purchases bought with Credits and essences | Spec 05 §8 |
| Transfer | Squadmates picking up dropped ordinary items; no general player trading | Spec 05 §7 |

**Duplicated definitions.** Personal Realm Phase 1's 30,750-Credit total appears in specs 02, 03 and 05 and several research documents. Blacksmith costs are restated from spec 02 in spec 05 §6. Contract limits appear in both §2 and §6 of spec 08. Item values also exist in `ItemDb.luau`, loot tables and shop data. Some copies are useful explanations, but there is no single executable definition that all of them read.

**Why changes spread.** D225 added gear on top of current loot, D247 gave each squad member personal loot, and D323 raised rewards by region tier. Each addition affected Credits, materials, XP or pacing. Spec 05 §15 records that combined concern. The economy document also notes that older quest income grew with the number of open factions [13]. D297 replaced an earlier preference for replacement income with joint simulation. Many later decisions were then appended to existing documents, leaving older and newer text side by side. The simulator also still lists gaps for several systems in Bible 3.7.

## 4. Central registry

Create one data module, proposed as `games/extract/shared/src/shared/EconomyRegistry.luau`, extending the approach of spec 01's tag registry. Keep `ItemDb` as the owner of item identity and base values, or migrate those values in one deliberate step; do not create a second editable copy.

| Field | Contents |
|---|---|
| Identifier | Permanent internal ID; never renamed (D15) |
| Feature and status | Owning feature, disabled or enabled, effective version, controlling decision |
| Kind | Faucet, sink, converter or transfer |
| Inputs and outputs | Existing Credits, FP, XP, skill XP, item IDs or material tags, with quantities or probability tables |
| Eligibility | Mode, Realm, region tier, success or failure conditions, recipient |
| Multipliers | Ordered list: tier, genre, taper, prestige, booster; explicit switches for each |
| Budget and caps | Shared budget ID and all applicable cap IDs |
| Exemptions | Named cap IDs and the owner decision allowing each exemption |
| Binding and transfer | Bound, premium, quest, or eligible for transfer under current rules |
| Persistence | Prestige behavior, one-time claim key, retention and rollback behavior |
| Forecast | Expected participation, rewards per hour, maximum per day and simulation reference |
| Player text | Short source label for the result screen and cap notice |

**Caps.** Define each cap once: resource, period, UTC reset, scope per profile or faction, amount, and whether it applies before or after multipliers. Register present caps without changing them, including FP at 600 per faction per week, contract limits and generator limits. Apply the most restrictive applicable cap. An exemption names only the caps it bypasses: Codex milestone rewards bypass daily and economy caps under D391, but remain one-time and give no FP. The Convergence reward bypasses the weekly FP cap only under D292.

Where several documents refer to a general "daily income cap", the first registry pass should identify the exact existing cap or report the missing definition. Do not invent a live cap during migration.

**Shared budgets.** Use four budget groups: extraction, side activities, scheduled and milestone rewards, and premium. A new side activity shares the side-activity budget instead of adding an unlimited allowance. Extraction keeps the largest share. Do not create FP budgets for new features.

**Declaring a feature.** The builder records a per-player forecast for casual, steady and maximum participation, including co-op duplication and boosted play. Report both substitution, where the feature replaces existing play time, and addition, where players spend extra time. Include the sale value of given items and secondary conversions.

**Builder checklist**

1. Reuse existing currencies, material tags and cap definitions.
2. Register every input and output, including failure, refunds and squad members.
3. State whether the feature replaces play time or adds play time.
4. Declare caps, exemptions, binding and prestige behavior.
5. Run static checks and the 30- and 90-day simulations.
6. Add player-facing explanations and a disabled rollout flag if more approval is needed.

**Automated check.** A later build can add a Lune checker to CI. It fails on unknown IDs, duplicate IDs, negative amounts, undeclared reward sources, exemptions without a decision, FP from an unapproved source, premium items becoming transferable, or conversion cycles that create Credits or FP. It runs the economy simulation from the registry and reports differences by archetype and resource.

Proposed pass rule: a feature fits automatically only if its rewards come from an existing shared budget, total Credits and material value per comparable hour rise by no more than 5%, no existing cap or fixed price changes, days to Personal Realm Phase 1 change by no more than 10%, and extraction remains at least as rewarding as side activities. Otherwise mark it for lead review; any change to an owner-fixed value goes to sys_owner. Before enforcing this check, import current values and confirm that the migrated simulation reproduces the baseline.

## 5. Inflation control

| Control | Benefit | Drawback | Proposed use |
|---|---|---|---|
| Fixed caps | Predictable and easy to explain | Hard stops can make continued play feel wasted | Keep existing caps; show remaining allowance |
| Diminishing returns | Allows continued play | Can feel hidden or unfair | Use only the existing tier taper unless a new rule is clearly displayed |
| Scaling taxes | Remove more when trading grows | Can discourage small or legitimate trades | Defer; if trading is approved, consider a small fixed fee |
| Voluntary sinks | Players choose repairs, storage, homes or cosmetics | Players may already own what they want | Add repeatable cosmetic sinks with Credits |
| Automatic adjustments | React quickly | Can change rewards unexpectedly and oscillate | Use automatically only for monitoring and emergency disabling within approved bounds |

Spec 05 §8 records that earlier research found sinks removing only about 11.4% of earned Credits. Its targets are at least 40% over 30 days and 50% over 90 days [3].

**Proposed weekly metrics**, compared with a measured baseline for similar player levels and prestige:

- Credits and material value created per active hour, split by source: investigate above +15% for two consecutive weeks.
- Credit sink ratio: investigate below 30% in the comparable live cohort before changing anything; retain the simulated 40% and 50% targets.
- Deflation: investigate if median Credits earned per hour fall more than 15%, or if casual players cannot afford basic supplies.
- Storage: investigate if more than 10% of active players have overflow.
- Extraction share: investigate if extraction supplies less than 60% of total economic value, or if a side mode exceeds extraction value per hour.
- Integrity: any duplicate grant or negative balance is an immediate incident.

**Automatic actions:** enforce existing caps, prevent duplicate grants, and disable a newly released feature if it creates invalid balances, restoring player assets through the existing recovery process. **Owner approval:** changing fixed prices, base raid rewards, FP rates, caps already approved by the owner, binding rules or trading availability. Announce approved balance changes before the next two-week update and do not remove items players already own.

## 6. Future feature walkthroughs

**New Realm.** Register its regional materials with new permanent IDs and existing material tags. Register raid loot under extraction, using spec 05's tier multiplier and the same loot rules. Do not add new FP sources. Register any new crafting recipes as converters using visible materials. Run the checker to confirm that the Realm does not multiply an existing reward twice. New Roblox places still need owner approval (D185).

**Seasonal event.** Register a time-limited event under scheduled rewards, with start and end versions. If it gives materials, spend from the shared scheduled budget. Prefer cosmetic milestones. On expiry, stop new grants and keep earned rewards. No seasonal reset removes existing progress.

**Guilds.** Register guild contributions as transfers or sinks, not as new income. A guild project could consume Credits or materials for a cosmetic hub decoration. Any shared storage would require a separate owner decision because it moves items between players. Disable out-of-budget rewards without changing individual faction progress.

**Crafting profession.** Register new recipes as converters, with material-matched inputs under D183 and D184. Register skill XP under the existing skill rules. Check that crafting followed by salvage or sale cannot produce profit, and preserve the current binding of crafted gear unless the owner changes it.

## 7. Conflicts found

- Bible 3.7 says "No trading between players, ever (scams and dupes)", with the D221 and D300 exceptions. Spec 11 also prohibits player trading, gifting and Robux transfers. This report does not require trading to be enabled. If the owner later approves trading, proposed wording for Bible 3.7 is: **"Player trading is unavailable unless sys_owner enables an approved hub trading system for eligible items. Robux, premium items, bound items, quest items and FP cannot be transferred. Squadmates may still pick up dropped ordinary items during a raid."** The corresponding spec 11 sentence should retain the prohibition on gifting and Robux transfers.
- If that wording is adopted, the owner must also decide whether Credits can be included in player trades.
- D297 allows new loot and income to be added on top of existing income when simulated together. A shared budget would default new side features toward sharing existing allowances; adopting that default for additive features needs owner approval.
- D392 added login streaks after spec 08 §16 recorded a preference for no login streaks. Preserve the newer owner decision.
- Bible 3.7 and spec 08 contain superseded text alongside later amendments.
- D182 fixes Personal Realm Credit prices, while D230 and D386 tune other income and crafting costs.

## 8. Recommendations

| Priority | Recommendation |
|---|---|
| 1 | Create one registry by importing current values without changing balances. |
| 2 | Require every new economic feature to register and pass automated checks. |
| 3 | Share budgets across side activities and keep extraction the main source of loot. |
| 4 | Use visible caps and voluntary sinks; reserve balance changes for owner approval. |
| 5 | Keep player trading disabled pending a separate decision. |

## 9. Open questions for the owner

1. **Registry rollout:** A (recommended): introduce it with no balance changes, then migrate systems gradually. B: migrate all systems at once. C: use a central document only. D: keep current distributed definitions and add checks only.
2. **New feature income:** A (recommended): new side features share existing category budgets by default. B: every new feature adds income and is simulated separately. C: every new feature replaces existing income. D: decide separately for each feature.
3. **Inflation response:** A (recommended): automatic monitoring and safety stops, with owner approval for balance changes. B: fully manual control. C: automatic adjustments within a narrow approved range. D: fixed caps only.
4. **Player trading:** A (recommended): keep the current prohibition while the remaining research is reviewed. B: approve the proposed conditional wording now, leaving trading disabled. C: approve limited material-only trading. D: keep a permanent prohibition and end trading research.

## Sources

1. Rifters Game Bible, rev 67. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/docs/GAME_BIBLE.md> (checked 2026-12-30).
2. Rifters decision log. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/games/extract/docs/DECISIONS.md> (checked 2026-12-30).
3. Rifters specifications. <https://github.com/systematic-creator/rifters/tree/1feef6db1eb630449bed3de71cce6d52411e8930/docs/specs> (checked 2026-12-30).
4. EVE University, Economics. <https://wiki.eveuniversity.org/Economics> (checked 2026-12-30).
5. EVE Online, Monthly Economic Report, December 2025. <https://www.eveonline.com/news/view/monthly-economic-report-december-2025> (checked 2026-12-30).
6. Wikipedia, Path of Exile. <https://en.wikipedia.org/wiki/Path_of_Exile> (checked 2026-12-30).
7. Old School RuneScape Wiki, Grand Exchange. <https://oldschool.runescape.wiki/w/Grand_Exchange> (checked 2026-12-30).
8. RuneScape Wiki, Grand Exchange history. <https://runescape.wiki/w/Grand_Exchange/History> (checked 2026-12-30).
9. Albion Online Wiki, Black Market. <https://wiki.albiononline.com/wiki/Black_Market> (checked 2026-12-30).
10. Polygon, World of Warcraft inflation and gold. <https://www.polygon.com/2018/8/22/17759824/world-of-warcraft-azeroth-economy-gold/> (checked 2026-12-30).
11. Eurogamer, World of Warcraft and black market gold. <https://www.eurogamer.net/world-of-warcraft-and-the-battle-against-black-market-gold> (checked 2026-12-30).
12. Ars Technica, Diablo 3 auction house closure. <https://arstechnica.com/gaming/2014/03/diablo-3-says-goodbye-and-good-riddance-to-the-auction-house/> (checked 2026-12-30).
13. Rifters hub economy. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/games/extract/docs/economy.md> (checked 2026-12-30).
14. Engadget, EVE Evolved: ISK sinks and faucets. <https://www.engadget.com/2010-10-24-eve-evolved-isk-sinks-and-faucets.html> (checked 2026-12-30).

Checks skipped: running the economy simulation; live telemetry analysis; detailed verification of every historical change in each surveyed game.
