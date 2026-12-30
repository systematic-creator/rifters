# 38 — Economy: simulation and telemetry

**Target file:** `docs/research/38-economy-simulation-and-telemetry.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

## Summary

Keep the current economy simulator's baseline output, then add a shared registry and optional scenarios around it. Model trading as a transfer between players, add longer runs for prestige and region tiers, and use deterministic checks in CI. For live monitoring, extend existing server analytics with aggregated economy events while keeping the separate, durable trade records needed to investigate errors. Player trading remains disabled unless sys_owner approves it (D396).

## 1. Basis

Rifters main `7bf804b`, Game Bible rev 68 [1, 2, 3]. Research 33 was not present on rifters main when checked. This report assumes its proposed central economy registry and the optional material-barter Trade Post. A later Credit-trading phase is modeled separately. New thresholds, populations and runtime targets below are proposals.

## 2. Current simulation audit

**What it models.** `games/extract/tools/economy_sim.luau` is a deterministic, seeded simulator. It loads item, loot, map, shop and faction data and uses existing inventory and faction rules [4]. It simulates solo raids, looting, extraction, death losses, selling, weapons, faction quests and Credits. Optional comparisons cover mob loot, salvage, contracts, region tiers, class genres and focused faction play [4].

**Archetypes and assumptions.** Cautious players raid for 6 minutes and extract 90% of the time; steady players raid for 10 minutes and extract 75%; greedy players stay for the whole raid and extract 60% [4, 5]. Each plays 60 minutes a day with 2 hub minutes between raids. The default is 300 players per archetype for 30 days; `--full` uses a 1,000-player legacy pooled cohort. The documented seed is 20261204 [4].

**Outputs.** Markdown tables report income by source, Credit spending, loss, FP, time to faction ranks, affordability of faction offers, shop round trips and comparisons between scenarios [4, 5].

| Area | Simulation today | Game and design status |
|---|---|---|
| Raids, sales, faction quests, backpack upgrades | Modeled in the main run | Existing core systems; documentation retains some older assumptions |
| Region tiers | Separate comparison runs set existing maps to a chosen tier | Approved scaling in spec 05 §11; higher-tier regions do not yet have maps |
| Contracts | Separate contract model uses faction quest rotations as a stand-in for the board | D385 approved the 10-listing hub contract board |
| Salvage | Separate comparison; 25% of trader-bound items salvaged | Spec 02 §7.6 defines salvage |
| Personal Realm | End-of-run spending of remaining Credits on upgrades, assuming materials are available | Approved phase 1 and later realm rules; not a day-by-day spending model |
| Blacksmith, repairs, storage, class changes | No dedicated model found | Blacksmith server code exists; approved expansion remains in specs 02, 03 and 05 |
| Convergence, Rift Escalation, Rift Challenges | No dedicated model found | Escalation and Rift Challenge code exists; approved rules are in specs 06 and 07 |
| Login rewards, Codex rewards, generators, prestige | No dedicated model found | Approved in specs 03, 08 and 09 and decisions D391 and D392 |
| Player trading and Dungeon Rifts | No dedicated model found | Both are research proposals; trading is not enabled |

This confirms the gaps listed in Bible 3.7 [1]. The simulator calls some shared game rules, so a change inside those shared rules can affect it without naming the decision. Conversely, an approved decision is not necessarily present in either the game or the simulator. Check D386's sale reduction and crafting cost increase explicitly when establishing a new baseline; the simulator itself does not name D386.

**Other limitations.** The economy document's section 1 says 1,000 players per archetype, while the script defaults to 300. Its main recorded results date from December 19, 2026 [5]. The documented model does not buy faction shop offers, so FP accumulates without being spent. It sells almost all surplus loot and does not model squad sharing. The older sink target of 25% in economy document §5 differs from spec 05 §8's later targets of 40% over 30 days and 50% over 90 days.

## 3. Plug-in design

Use one shared data registry read by the game and simulator. Keep behavioral assumptions, such as how often a simulated player crafts, in separate scenario files.

| Registry element | Fields |
|---|---|
| Entry | Permanent ID, feature ID, status, kind: faucet, sink, converter or transfer |
| Trigger | raid extraction, raid failure, dungeon completion, hub action, daily claim or milestone |
| Inputs and outputs | Currency or item IDs, amounts, probability tables and provenance |
| Multipliers | Ordered tier, genre, taper, prestige and booster rules |
| Caps | Cap ID, resource, limit, scope and UTC reset period |
| Exemptions | Specific cap IDs and the approving decision, such as D391 for Codex milestones |
| Simulation behavior | Expected frequency or a reference to a scenario behavior |

The simulator should expose four stages: start of day, activity settlement, hub actions and end of day. At each stage, process registered entries in a stable order and write every change to a ledger. Record transfers separately from creation and destruction. For example, selling an item to an NPC removes the item and creates Credits; trading between players moves existing items; a trade fee destroys only the fee.

Some systems, such as raid inventory limits, will still need custom simulation logic. Those adapters should read the same prices and caps and declare any approximation in the report.

## 4. Trading and long-term scenarios

**Trading model.** Divide players into nontraders, occasional traders and frequent traders. Give each player a material need and surplus based on recipes and region. Once per simulated hub visit, post or match compatible barter offers. Use an index by requested material so matching does not compare every player with every other player.

- Model barter first. Later, add Credit sales with a proposed 5% completed-trade fee.
- Expire listings after 48 hours and return escrow, matching the proposal for a future Trade Post.
- Track listing fill rate, waiting time, cancellations, price or barter ratios, and distribution of gains.
- Mark traded goods so they do not generate extraction XP or FP on later sale.
- Include a deliberately uneven test population to see whether wealth concentrates; report the result without changing player data.

**Populations.** Run populations of 14 players, matching one hub server's capacity, plus 50, 150 and 1,000 players. Compare isolated small servers with one shared market.

**Player lifecycle.** Add new players who start on staggered days, and returning players who leave for 7 or 30 days. Model daily login streak resets. Include squads of two to four to capture personal container loot.

**Progression.** Simulate movement through region tiers 1 to 11, with optional prestige at eligible levels. Include prestige refunds, loss of Personal Realm upgrades and preserved gear and Credits. Mark scenarios involving unbuilt higher-tier maps as hypothetical.

**Dungeon Rifts.** Replace part of some players' raid time with dungeons, and run a separate added-time scenario. Read dungeon rewards from the same registry. Keep the proposed amounts from research 31 separate from approved values.

**Horizons and runtime.** Use 30 days for quick checks, 90 days for normal review and 180 to 365 days for long-term progression. To control runtime:

1. Run a small deterministic smoke test on every relevant pull request.
2. Run the full default comparison before merging economy changes.
3. Run 180- and 365-day scenarios nightly or before release.
4. Cache map construction within a run, store aggregated daily totals, and give each module its own random stream.
5. Allow independent scenarios to run in parallel, combining results in a fixed order.

Set proposed runtime targets of under 30 seconds for smoke tests and under 3 minutes for the normal comparison; measure on the actual CI environment before making these hard limits. The existing documentation estimates about a minute for a full run [5].

## 5. CI and acceptance

**Phased adoption**

1. Save reference outputs from the current simulator with its fixed seed.
2. Add the registry behind an option and verify that legacy output remains byte-for-byte identical when new scenarios are disabled.
3. Move existing systems into the registry one at a time, comparing legacy and new results.
4. Add new scenarios and structured output. Retire the legacy path only after the lead reviews the differences.

**Fail a pull request when:**

- An economy-changing change has no registry entry or no simulation report.
- The same seed and inputs produce different outputs.
- Credits, items or FP become negative, or a ledger does not balance.
- A buy, sell, craft, salvage, exchange or trade cycle creates Credits or FP.
- A cap or exemption is violated, or a bound or premium item becomes transferable.
- An owner-fixed price changes without approval.
- A previously passing required target band fails.

**Target bands**

- Personal Realm Phase 1 remains about 10 days for a steady tier 1 player, with about 27 direct components per successful steady raid (spec 02 §10).
- Credit sinks remove at least 40% of steady income over 30 days and 50% over 90 days, as spec 05 §8 proposes [3].
- FP remains within 600 per faction per week, subject to existing multiplier rules and the Convergence exception.
- Extraction remains more rewarding per hour than side modes.
- A new feature within an existing budget changes total Credits or material value per comparable hour by no more than 5%, unless reviewed.

Do not make every existing known shortfall fail immediately. Mark inherited shortfalls as recorded findings, and fail if a change makes them worse. When an approved change intentionally alters results, update the reference output in the same pull request and explain the difference. Add new tests as new spec files, following Bible 11.

## 6. Live telemetry

Roblox limits AnalyticsService request rates [11] and provides server-side economy events with source and sink flows, currency, amount, ending balance, transaction type and optional item identifier. Its dashboard supports up to three custom fields [6]. Rifters already sends allowlisted analytics events and limits them to 20 per player per 60 seconds; rejected or excess events are not retried [4]. Aggregate routine rewards by completed run so important events are not dropped.

| Metric | Event definition | Dimensions and aggregation | Proposed alert and response |
|---|---|---|---|
| Credits created | Settled grant of Credits; separate NPC sale, contract and milestone sources | Sum daily by source, Realm, tier, mode and player cohort; normalize per active hour | More than 15% above comparable baseline for two weeks: lead reviews sources |
| Credits destroyed | Saved purchase, repair, crafting cost or trade fee | Sum daily by sink and cohort; divide by Credits created | Sink ratio below 30% for two weeks: review voluntary sinks; no automatic price change |
| Credit balances | One balance snapshot at end of a UTC play day | Median, 10th, 90th and 99th percentiles by account progression | Median changes more than 25% in a week for a comparable cohort: investigate |
| Material supply | Materials banked, consumed, salvaged or exchanged | Daily units and base value by material and source; overflow count | A material's supply rises or falls more than 30% weekly, or over 10% of players have overflow: review recipes and drops |
| Faction pace | FP gained and faction rank reached | Weekly FP and days to rank by faction and cohort | Any cap violation: investigate immediately. Faster-than-baseline ranks: lead review; do not add FP |
| Trade volume and prices | Completed trade, with offered and received items | Daily trades per active player, material pair, median barter ratio or Credit price | Volume or median price changes more than 30% in a week: review market activity |
| Stalled or cancelled trades | Listing posted, cancelled, expired or delivery pending | Share cancelled or expired; age of pending delivery | Over 60% expire in a week: review market design. Any accepted delivery pending over 10 minutes while the player is online: investigate recovery |
| Possible duplication | Saved transaction conflicts with ledger or settlement repeats | Count of integrity errors by build and transaction type | Any confirmed error: pause affected feature if needed and investigate private records |
| Possible real-money trading | Player report or repeated highly uneven transfers | Aggregated count of flagged patterns and report category | Repeated patterns across several trades: restricted moderator review; no automatic accusation |
| Mode balance | Time and rewards from raids and side modes | Weekly share by mode and cohort | Extraction provides less than 60% of economic value: review side-mode rewards |

Use low-cardinality dimensions such as Realm, tier band, mode and progression band. Analytics events are suitable for trends; they are not a complete accounting ledger because they can be dropped. Keep exact trade and settlement records in the restricted server records proposed for trading safety.

For 13+ players, collect only game-economy data needed for balancing. Do not collect chat, real names, contact details or advertising identifiers. Do not export individual player records. Keep Roblox's normal analytics handling separate from restricted trade logs, follow deletion requests, and suppress dashboard breakdowns for very small groups where practical. Preserve the existing analytics disable switch.

## 7. Examples from other games

- **EVE Online** publishes monthly economic reports separating currency faucets and describing production and price trends, with downloadable data [7]. Rifters can use a smaller weekly report with the same separation of sources.
- **Path of Exile** uses consumable crafting currencies and separate league economies [8]. A former Path of Exile co-creator has also discussed the importance of economic integrity and giving support teams tools to investigate improper gains [9]. This supports keeping durable investigation records alongside aggregate analytics.
- **World of Warcraft** reporting has shown how outside gold selling and trading affected item prices [10]. Monitor player trades separately from NPC income.
- **Roblox** recommends comparing total sources and sinks and watching wallet balances by user segment [6]. Rifters should compare similar progression cohorts so new players do not hide changes among veterans.

## 8. Conflicts found

- Economy document §1 and the simulator differ on default player count.
- Economy document §5 proposes a 25% sink band, while spec 05 §8 sets 40% and 50% targets. Use the later approved specification for future acceptance, while recording the existing shortfall.
- Economy document §12 contains older planned base costs and Credit generators superseded by later decisions.
- D396 keeps current economy rules until owner approval. Trading scenarios must remain simulations only.
- The current analytics service is best-effort. Using it alone to detect duplication would miss events; durable settlement records are separate.
- No Bible wording change is needed for simulation or telemetry. If trading is later approved, Bible 3.7 would still need the separate owner-approved change described in the trading research.

## 9. Recommendations

| Priority | Recommendation |
|---|---|
| 1 | Preserve the current baseline and establish a documented current reference run. |
| 2 | Add a shared registry and ledger incrementally. |
| 3 | Add missing approved systems before modeling optional trading. |
| 4 | Use small CI checks and longer scheduled simulations. |
| 5 | Extend existing analytics with aggregated events and keep separate durable trade records. |

## 10. Open questions for the owner

1. **Adoption:** A (recommended): run legacy and registry simulations together, then switch gradually. B: replace the simulator at once. C: build a separate new simulator. D: keep the current simulator and add scenarios only.
2. **CI strictness:** A (recommended): fail on integrity errors and regressions, while recording existing shortfalls. B: fail on every target-band shortfall immediately. C: report warnings only during the first month. D: require manual review without automated economy checks.
3. **Long simulations:** A (recommended): 30-day checks, 90-day review and scheduled 365-day runs. B: 90 days for every economy change. C: 180 days maximum. D: keep 30 days only.
4. **Telemetry:** A (recommended): aggregated server events plus restricted durable trade logs. B: Roblox analytics only. C: minimal aggregate daily counts only. D: collect detailed telemetry for a limited pilot only.

## Sources

1. Rifters Game Bible, rev 68. <https://github.com/systematic-creator/rifters/blob/7bf804bcf81c450a8cc33e732581bcb0b79a3589/docs/GAME_BIBLE.md> (checked 2026-12-30).
2. Rifters decision log. <https://github.com/systematic-creator/rifters/blob/7bf804bcf81c450a8cc33e732581bcb0b79a3589/games/extract/docs/DECISIONS.md> (checked 2026-12-30).
3. Rifters specifications. <https://github.com/systematic-creator/rifters/tree/7bf804bcf81c450a8cc33e732581bcb0b79a3589/docs/specs> (checked 2026-12-30).
4. Rifters economy simulation and server analytics. <https://github.com/systematic-creator/rifters/tree/7bf804bcf81c450a8cc33e732581bcb0b79a3589/games/extract> (checked 2026-12-30).
5. Rifters hub economy document. <https://github.com/systematic-creator/rifters/blob/7bf804bcf81c450a8cc33e732581bcb0b79a3589/games/extract/docs/economy.md> (checked 2026-12-30).
6. Roblox Creator Hub, economy events. <https://create.roblox.com/docs/production/analytics/economy-events> (checked 2026-12-30).
7. EVE Online, Monthly Economic Report, December 2025. <https://www.eveonline.com/news/view/monthly-economic-report-december-2025> (checked 2026-12-30).
8. Wikipedia, Path of Exile. <https://en.wikipedia.org/wiki/Path_of_Exile> (checked 2026-12-30).
9. Massively Overpowered, Chris Wilson on economic integrity. <https://www.massivelyop.com/2026/01/07/path-of-exile-co-creator-chris-wilson-discusses-his-mistakes-on-economic-integrity-in-online-rpgs/> (checked 2026-12-30).
10. Polygon, World of Warcraft inflation and gold. <https://www.polygon.com/2018/8/22/17759824/world-of-warcraft-azeroth-economy-gold/> (checked 2026-12-30).
11. Roblox Creator Hub, event tracking limitations. <https://create.roblox.com/docs/production/analytics/event-types> (checked 2026-12-30).

Checks skipped: executing the economy simulation; measuring CI runtime; inspecting live analytics data.
