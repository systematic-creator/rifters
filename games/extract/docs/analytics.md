# Rifters gameplay analytics

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D275 Retention goals.** Set **no retention goals until measured**.

> Players see the faction currency as **FP** (**Faction Points**); the internal field is still `cp`. Roblox economy events keep the internal currency identifier `"CP"` so existing analytics series stay continuous.

Use first-party [Roblox AnalyticsService](https://create.roblox.com/docs/reference/engine/classes/AnalyticsService) to answer gameplay questions, not to monitor individual players. Studio sends nothing. The local `ENABLED` constant in `shared/src/server/Analytics.luau` is the kill switch; no credentials or external sinks are used. The lead owns enablement through normal review and publishing.

## Event catalogue

| Event | Roblox type | Trigger | Breakdown |
| --- | --- | --- | --- |
| `raid_start` | Custom | A player reaches a raid place that has not ended | Map |
| `raid_extract` | Custom | Extraction completes | Map, elapsed-time band (with `_field`, `_rift` or `_home` on a map with rifts, OT-211), loot-value band |
| `rift_drop` | Custom | A player lands at a rift point (once per raid, OT-211) | Map, `r<region>_p<rift>` indices, `default` or `picked` |
| `raid_death` | Custom | The raid records a death | Map, elapsed-time band |
| `raid_mia` | Custom | The raid records a timeout or rejects a late arrival | Map, elapsed-time band |
| `killer_knockout` | Custom | A valid hit knocks a killer out (not a finish; see `docs/killer-knockout.md`) | Map, killer archetype, stage (`1`/`2`/`3`) |
| `killer_drive_off` | Custom | A valid hit finishes a killer (final death after 3 knockouts) | Map, killer archetype |
| `mob_kill` | Custom | A player's hit kills a mob and a player in the raid is credited | Map, mob id |
| `mob_steal` | Custom | A thief mob steals an item from a player (at most 2 per player per raid) | Map, mob id |
| `container_search` | Custom | A player finishes searching a lootable container (once per container per raid) | Map, container type (pickups found, 0-20, is validated but not charted) |
| `tutorial_step` | Funnel | A tutorial step is reached, a deploy save succeeds, or the first extract completes after the tutorial | Eight ordered steps in `ExtractOnboarding` |
| `shop_buy` | Economy sink | A trader or faction purchase succeeds | Vendor, quantity band, value band; SKU is supplies, backpack or faction item |
| `trader_sell` | Economy source | A sale to the trader succeeds | Trader, quantity band, value band |
| `faction_sell` | Economy source | A faction sale succeeds | Faction, quantity band, value band |
| `quest_claim` | Custom | A faction claim succeeds, or a contract is claimed (`QuestService`) | Faction (or `freelance`), tier (`daily`, `weekly` or `line`) |
| `quest_accept` | Custom | A contract is accepted at the board | Faction (or `freelance`), tier, objective kind |
| `quest_abandon` | Custom | A held contract is abandoned | Faction (or `freelance`), tier, objective kind |
| `quest_complete` | Custom | Extraction makes a contract ready to claim | Faction (or `freelance`), tier, objective kind |
| `quest_fail` | Custom | A contract's raid progress is lost (death, time-out), or an unclaimed contract expires | Faction (or `freelance`), reason (`raid_lost` or `expired`), objective kind |
| `deploy_cancelled` | Custom | A player leaves a squad, or deploy fails before arrival | Map, fixed reason |
| `convergence_chapter` | Custom | A Convergence chapter is completed in the hub: chapter 3, Tribute, when the Beacon panel's payment succeeds (OT-097) | `chapter_<n>` (1 to 3) |
| `convergence_ritual` | Custom | A player joins a ritual charge at the Beacon (once per charge), is rewarded when it completes, or the charge fails for them (it drains to nothing, or completes while they are out of the ring) (OT-097) | `joined`, `completed` or `failed` |
| `cosmetic_equip` | Custom | A `CosmeticEquip` request equips an owned beam colour, or clears it (never a rejected request) (OT-097) | Beam id from `Cosmetics`, or `default` |

**Rift points (OT-211, [`rift_points.md`](rift_points.md) section 11):** `rift_drop` is logged once per raid when a player lands at a rift (after the arrival hush starts): `map`, `region` (1 to 8, the region's place in the manifest), `rift` (1 to 8, its place in the region) and `default` (1 when it was the region's default rift). Dimensions: map, `r<region>_p<rift>`, `default` or `picked`. `raid_extract` on a map with rifts also carries `exit` (`rift` or `field`) and `home` (1 for the squad's drop rift), as a second complete contract (like the FP purchase): the ordinary payload is unchanged, and a half-filled one is rejected. Its duration dimension gains a suffix: `60_179_field`, `60_179_rift` or `60_179_home`. `deploy_cancelled` gains the reason `left_select` (a member left during Drop Select). Only small indices go out, never ids, names or coordinates.

**Funnel:** Welcome → Stash → Vesper → Deploy Board → Extract or Lose → Deploy → Deployment Prepared → First Extract. A saved in-progress step can be re-reported at join; Roblox deduplicates repeated steps. Skip and raid-tip acknowledgments do not emit funnel events; skipped tours are excluded from the first-extract milestone. Treat this as the guided onboarding funnel, not as an all-players conversion rate. `raid_start` counts arrivals, not hub teleport attempts. `raid_mia` is not a disconnect metric.

**Contracts (OT-170):** the five quest events are logged by `QuestService` with coarse enums only: the contract's faction or `freelance`, its tier, and its objective kind (`eliminate`, `capture`, `survive`, `defend`, `escort`, `scavenge`, or `other` for anything newer). Never the contract id, the offer key (it carries a rotation period), progress or reward amounts. `quest_fail` is logged once per contract that had progress in a lost raid, and once per held, unclaimed contract dropped when its period ends (noticed at the player's next board request). Contract payouts are not logged as economy Credit flows, so the economy charts are unchanged. Compare accepts with completes and claims by kind to see which objectives players finish.

**The Convergence and cosmetics (OT-097, [`convergence.md`](convergence.md)):** `HubEvolution` (through `HubServer.logConvergence`, which keeps every `Analytics.log` call in the files the wiring test reads) and the `CosmeticEquip` handler log once at the server site where the thing is already decided, never from a client value. The fields are one small number (`chapter`) or one code-owned enum (`result`, `cosmetic`), so **these events carry no player data**: no names, ids, Credits or tribute items. Chapters 1 (Three Fronts) and 2 (Hold the Line) are recorded at extraction in the raid place (`RaidManager`), so `convergence_chapter` takes `1` and `2`, but they are not logged yet; that needs a call next to `Evolution.recordRaid`. A ritual that joined and then hit a server shutdown or a player leaving the game logs no end. Compare `joined` with `completed` and `failed` to see how often co-op rituals finish, and the `cosmetic_equip` beam ids with the `cp_beam` purchases to see which colours are worn.

**Economy:** Credit events use the genuine positive Credit amount and nonnegative post-transaction balance required by the native economy API. The three optional dimensions are coarse: the vendor, a quantity band, and a Credit value band. FP, quest payouts and the appraised value of extracted stash items are not recorded as Credit flows; the economy chart covers the instrumented purchase and sale activity, not the entire economy.

## Privacy and failure behavior

- For Rifters' 13+ design audience, only code-owned finite enums and bounded whole numbers pass validation. Extra fields, nested tables, free text, malformed enums, nonfinite numbers and long strings are rejected. No names, user IDs, chat, quest keys, coordinates, device data or session identifiers in the payload. The required Roblox `Player` argument is used only by Roblox's analytics API; the platform associates events with players internally.
- At most 20 accepted attempts per connected player per rolling minute on this server. There is no persistent telemetry buffer and no retry. Missing or failing analytics methods are protected and never block gameplay.
- Use aggregate charts. Do not add an arbitrary string field, character names, user identifiers, date-bearing quest keys or raw error text to the schema.

## Where to look

In Creator Hub, select the experience and open **Analytics**. Use **Custom** events to compare raid outcomes and deploy failures by map, quest claims by faction, or contract accepts, completes and fails by objective kind; this does not collect precise death locations. Use **Funnels** to inspect where the guided tour loses players before the first extract. Use **Economy** to compare in-game Credits from sales with purchases. Give dashboards time to populate and use comparable date ranges. The fixed filter slots are listed as breakdowns above (left to right).

Roblox references: [event limits](https://create.roblox.com/docs/production/analytics/event-types), [custom fields](https://create.roblox.com/docs/production/analytics/custom-fields), [funnels](https://create.roblox.com/docs/production/analytics/funnel-events), and [economy events](https://create.roblox.com/docs/production/analytics/economy-events).
