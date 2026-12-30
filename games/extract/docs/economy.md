# Hub economy

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](DECISIONS.md). Building waits for signed-off specs.
>
> - **D289 Level cap 100 with prestige.** The character level cap **rises from 50 to 100 with the prestige update**, so the D203 gates at 70 and 100 can be reached. From that update this supersedes D60's tier-stepped cap; until then D60 holds. *Design note:* region tiers 8 to 11 still have no maps, so the progression and prestige specs must show how levels 51 to 100 are earned and paced.
> - **D290 Prestige resets all Realm upgrades.** Prestige resets **all Personal Realm upgrades, the Craft and Stash stations included**, and **refunds half their cost**. Higher recipes (D197) and storage upgrades (D231) wait until those stations are rebuilt. *Lead interpretation, pending owner change:* items stored in the Stash are **never lost**; while the Stash is unbuilt they are **withdraw-only** until it is rebuilt. Decorations and themes still stay (D203). *Design note:* the prestige spec must handle beginner protection (D190), the class-change price (D103), stat points and level-gated passive slots (D175) explicitly, say whether skills, trees and region unlocks survive, and define how the half refund is counted and rounded.
> - **D292 Convergence reward outside the FP cap.** The Convergence's one-time FP reward is a **one-time milestone outside the 600 FP weekly cap** (D209). The D211 check counts **only each player's own faction points** (owner decision **D382**, 2026-12-30); the earlier server-highest Convergence unlock is **superseded by D382**. *Lead interpretation, pending owner change:* the weekly cap applies before the genre multiplier, as D41 does for daily caps.
> - **D293 Reach of the 0.1% Legendary roll.** The 0.1% random Legendary roll (D227) covers **containers and elite or boss gear drops, not common mobs**. *Lead interpretation, pending owner change:* it rolls once per container and once per elite or boss gear drop, draws from a chosen pool of Legendary gear set in the loot spec, leaves named genre legendaries with region bosses (D71, D226), and excludes the tutorial.
> - **D297 Income balanced by simulation.** *Lead interpretation, pending owner change:* all new loot, material and Credit sources and the D230 sinks are **simulated together and balanced by the economy simulation**. The lead may scale amounts inside the existing caps; D182's Credit prices stay final. Older "added rewards replace income" rules give way where a later decision adds income on top, such as D225.
> - **D300 Bound items stay with their owner.** *Lead interpretation, pending owner change:* **bound items cannot be picked up by squadmates**, and neither can premium items (D181). Ordinary items and gear still pass under D221. *Design note:* crafted gear counts as bound today, so this covers it too.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D192 Phase 1 material total.** Personal Realm Phase 1 costs **285 material units** in total, with the same supply (the regional distribution proposed in research 06). This sets the total under D183 and replaces D182's 570 Scrap Metal; D182's Credit prices stay. The split per purchase is set in the crafting spec. *Design note:* 285 is about twice the 127 units the proposed supply was sized for, so pacing will be slower or drop rates need tuning.
> - **D194 Hub material exchange.** A fixed, game-run **hub exchange at 2:1 value** is the fallback for missing materials: the player gives twice the value received. This is not player trading. *Design note:* bound booster Cloth, premium items and quest items stay excluded, as research 06 proposed and Bible 14 requires.
> - **D201 Resource generators only.** Of the old base generators, keep **capped resource generators only**. Credit generators are dropped. The cap and placement are set in the Personal Realm spec.
> - **D203 One general prestige.** **One general prestige**, tied to the character, replaces Realm (base) prestige and its base tier 5 plus level 20 rule. Prestiges 1 to 5 open at character levels **15, 35, 50, 70 and 100**. Prestige **resets character level and Personal Realm upgrades**. *Lead interpretation, pending owner change:* decorations and themes stay. *Design note:* the live level cap is 50 under D60, so the level 70 and 100 gates wait until that cap rises; see the open items in research 24. *(2026-12-29: see D289.)* *(2026-12-29: see D290.)*
> - **D204 Prestige bonuses.** Each of the first five prestiges offers a **choice of bonuses that stack**. After the fifth, a player may prestige again **any time after level 15** to **swap one earlier bonus**, with no further stacking. Bonuses may raise **XP, skill XP, material yield and Credits**, plus **small combat stats capped at a few percent in total**. Bonuses **never** give FP. *Design note:* small combat bonuses count inside the combined caps (D232) unless the owner says otherwise; exact values come from the spec and simulation.
> - **D209 Weekly FP cap.** FP is capped at **600 per faction per week**. Rank thresholds stay. *Design note:* under D41 caps apply before the genre multiplier unless the spec and owner settle otherwise. *(2026-12-29: see D292.)*
> - **D218 Contract rewards.** Offer **more contracts with smaller rewards** inside the income caps, rather than one consolidated daily and weekly payout per faction.
> - **D221 Dropped items.** **Any squadmate can pick up** items a player drops, as today. This is an exception, inside a raid, to the no-transfer rule; there is still no trading system. *(2026-12-29: see D300.)*
> - **D225 Gear drops on top.** Gear drops are **added on top of current loot**. *Design note:* needs an economy simulation.
> - **D227 0.1% Legendary chance.** Some Legendary loot also has a **0.1% chance on loot generation or gear drops**. Which items and sources qualify is an open item (research 24). *(2026-12-29: see D293.)*
> - **D228 Blacksmith level upgrade cost.** Each Blacksmith item-level upgrade costs **10% of the crafting price**.
> - **D229 Quality enhancement.** The Blacksmith can **enhance gear to the next quality tier**. Cost depends on the current quality. An attempt **can fail**, and failure can **degrade or break** the item; those chances rise with quality. *Lead interpretation, pending owner change:* "break" means broken but repairable (D46), not deleted, and failure protection is never sold for Robux.
> - **D230 Mixed Credit sinks.** Surplus Credits leave through a **mix of all options**: home builds, repairs, storage and cosmetics, plus lower Credit income and higher crafting prices. *Lead interpretation, pending owner change:* keep the income trim and price rise modest and tune all of it with the economy simulation. D182's Personal Realm Credit prices stay final. *(2026-12-29: see D297.)*
> - **D231 Storage upgrades need the home Stash.** **Storage upgrades require the Personal Realm Stash.**
> - **D240 Free boosters and cosmetics.** Every player gets **one free tier I XP booster and one free tier I resource booster each week**, plus **one free cosmetic each month**.
> - **D247 Personal container loot.** **Each squad member gets personal loot** from containers. *Design note:* squad loot totals rise, so this needs an economy simulation.
> - **D249 Materials tab.** Stored materials go in a **separate materials tab**.
> - **D250 Phase 2 wing prices.** Phase 2 Personal Realm wings cost **8,000 / 12,000 / 18,000 Credits**, plus matching materials (D183).
> - **D257 Faction rank gear and Credits.** Faction ranks also give **access to better faction loot and gear**, **faction-tied gear rewards** and **Credits on rank up**. *Lead interpretation, pending owner change:* rank-up Credits stay inside the income caps, and these rewards give no FP. *Design note:* D179's cosmetic-only limit still covers Personal Realm rank rewards.
> - **D268 Tutorial replay loot.** Tutorial replays give loot **once a day**.
> - **D288 Codex rewards.** Codex completion gives **titles plus small Credits**, within the income caps and never FP.

> The player-facing name of the faction currency is **FP** (**Faction Points**). Internal fields and keys are unchanged: spendable balance is still `cp`, lifetime total is still `cpTotal`, and rewards still use `rewards.cp`. The developer-only `tools/economy_sim.luau` report still labels this currency with its former abbreviation.

> **Dec 16, 2026 docs pass:** the sim tables below predate the owner's Dec 13 to 16 decisions. Before any tuning is final, re-run `tools/economy_sim.luau` with: the **class genre multiplier on FP, Credits and XP** (1.10 own genre, down to 0.60, caps applied first; D41), **repair costs, research failures and material use as sinks**, crafted gear (bound, no Credit faucet), the new XP curve and the level-cap steps (D38) (C20). The rules and bands are meant to stay here; the long sim tables should move to tool output (open).

A simulation of the hub economy (OT-025): where Credits and FP come from, where they go, how fast tiers and offers unlock, and **proposed** bands for the lead to accept or change. The simulation reports only; no data was changed.

- **Script:** [`tools/economy_sim.luau`](../tools/economy_sim.luau). Run `lune run games/extract/tools/economy_sim.luau` from the repo root; the default takes about a minute. Pass `--full` for the original 1,000-player pooled cohort.
- **Deterministic:** it uses a seeded PRNG and a fixed start day, with no clock. Two runs print identical output.
- **Tables:** the tables in section 3 are its output on this branch after OT-061. Re-run the script after any change to items, loot tables, maps, shops or factions, and paste the new tables here.
- **Tests:** in `tests/run.luau`, block "economy". Weapon instance prices (D33, `docs/weapon-scaling.md`) are in these tables since OT-073 (section 9). They run the same simulation with 30 players per archetype and check the invariants plus the bands that hold today.

## 1. Assumptions

These are the explicit modelling assumptions. They are also at the top of the script (`ASSUMPTIONS`).

| | cautious | steady | greedy |
|---|---|---|---|
| Plays | extracts early, carries little | fills the bag | always stays to the end, dies more often |
| Minutes per raid | 6 | 10 | the whole raid (Slasher Town 12, Forest Cabin 10) |
| Loot spots searched per raid | 8 | 14 | 22 |
| Stops looting at | half the backpack weight | full | full |
| **Extract chance** | **90 %** | **75 %** | **60 %** |
| **Death** | loses everything carried | same | same |
| Finish / drive-off chance (per raid) | 1 % | 8 % | 15 % |
| Non-finish knockout chance (1-3 KOs) | 20 % | 30 % | 40 % |
| Knockout pot when extracted | 24 Credits + 4 FP per KO | same | same |
| Finish loot when extracted | 637 Credits expected value | same | same |
| Hub shop kit before every raid | none | bandage (30) | bandage + battery (70) |

Common to every archetype:
- **Play time and population:** one 60-minute session a day for 30 days, with 2 minutes in the hub between raids. 1000 players per archetype.
- **Raid:** solo (no squad sharing loot). Each raid is on a random registered map (Slasher Town, Forest Cabin or Dust Creek).
- **Loot:**
  - Every map is built with its real `Build` to count its loot spots per table, with the manifest's overrides.
  - A searched spot rolls its table with `Weighted.roll`.
  - An item is kept only if `Inventory.add` fits it; there is no swapping for better items.
- **Start:** `Config.StartingCoins` (100) and backpack level 1. The tutorial starter kit is left out.
- **After an extraction:**
  1. The raid is recorded with `Faction.recordRaid`.
  2. In the hub, every finished quest of every open faction is claimed with `Faction.claim`; deliver quests take stash items.
  3. The player sells everything else, except items an unfinished deliver quest asks for. Each genre item goes to the open faction that buys it (the best `cpPerCoin`, ties to the lowest `order`) for Credits + FP. Everything else goes to the hub trader for its value.
  4. A backpack upgrade is bought as soon as it is affordable.
- **Weapons (OT-073):** a found weapon sells for its expected instance value on the map it was found on; a shop weapon costs its instance price. See section 9.
- **Knockouts and finish loot (OT-061):** a finish implies exactly three knockouts. A non-finish raid scores either zero knockouts or 1-3 based on the archetype chance. Each knockout pot is pending until extraction. Finish loot models the expected value of the solo top-damager final-death roll: one guaranteed epic, upgraded to legendary with the configured 25% chance, averaged across the current maps' tables. The simulator uses 637 Credits as that cross-map approximation; it is not a new loot-table or Config value.
- **Not bought:** faction shop offers. The "affordable" table records the first day a player *could* buy each offer (tier, Credits and FP all met) while saving everything. FP is therefore never spent, so FP income equals lifetime FP.

## 2. What it measures

- **Income per archetype:**
  - Credits and FP per raid, per hour of play and per day;
  - Credits are all Credit income (trader + faction sales + quest rewards), and FP is the sum over all open factions.
- **Sources versus sinks:**
  - Sources: trader sales, faction sales, quest Credits, FP from selling, FP from quests.
  - Sinks: hub shop kits, backpack upgrades, and the trader value of loot lost on death. Items handed in to deliver quests are listed too, because they leave the stash.
  - The game has no other Credit or FP sink today. Faction offers would be one, but the simulation does not buy them.
- **Days to each tier** of each open faction (median day; the share of players who reached it, if not all).
- **Days until each faction offer is affordable** (median).
- **Buy-then-sell round trips** for every hub and faction shop item, sold back the best way, with the Credit loss and any FP gained.
- **Quest reward averages** per faction, against the contract in `docs/factions.md`.

## 3. Results (OT-223, 2026-12-19, backpack Credit sink)

Generated with `lune run games/extract/tools/economy_sim.luau` from `main` at `442618e1ef13`. Table headers use Credits; the simulation still uses `coins` internally.

## Simulation: 300 players per archetype, 30 days

### Income per archetype

| Archetype | Raids/day | Extract | Credits/raid | Credits/hour | Credits/day | FP/raid | FP/hour | FP/day | KOs/raid | Finish loot/raid | KO Credit share |
|---|---|---|---|---|---|---|---|---|---|---|---|
| cautious | 7.0 | 90% | 580 | 4354 | 4063 | 130.6 | 979 | 914 | 0.4 | 6 | 2% |
| steady | 5.0 | 75% | 947 | 4735 | 4735 | 207.6 | 1038 | 1038 | 0.8 | 39 | 2% |
| greedy | 4.0 | 60% | 1077 | 4970 | 4312 | 238.4 | 1100 | 955 | 1.1 | 57 | 2% |

### Sources and sinks (per player, 30 days)

| Archetype | Trader Credits | Faction sale Credits | Quest Credits | FP from selling | FP from quests | Kit (hub shop) | Backpack upgrades | Loot lost on death | Items handed to quests | Credits left |
|---|---|---|---|---|---|---|---|---|---|---|
| cautious | 17188 | 51119 | 53592 | 10124 | 16976 | 0 | 11850 | 9081 | 14847 | 110149 |
| steady | 23055 | 56164 | 62824 | 11148 | 19635 | 4496 | 11850 | 29182 | 14985 | 125797 |
| greedy | 21480 | 47502 | 60383 | 9438 | 18875 | 8356 | 11850 | 51658 | 14242 | 109259 |

### Day a tier is reached (median; share of players in brackets if not all)

| Faction | Tier | FP | cautious | steady | greedy |
|---|---|---|---|---|---|
| horror | 2 Night Owl | 100 | 2 | 2 | 2 |
| horror | 3 Lantern Bearer | 300 | 4 | 3 | 4 |
| horror | 4 Grave Warden | 800 | 7 | 7 | 8 |
| horror | 5 Midnight Elder | 2000 | 15 | 14 | 16 (99%) |
| fantasy | 2 Knight | 100 | 1 | 1 | 1 |
| fantasy | 3 Spellblade | 300 | 1 | 1 | 1 |
| fantasy | 4 Champion | 800 | 3 | 3 | 3 |
| fantasy | 5 Legend | 2000 | 6 | 6 | 6 |
| scifi | 2 Scrapper | 100 | 1 | 1 | 2 |
| scifi | 3 Rigger | 300 | 2 | 2 | 2 |
| scifi | 4 Salvage Chief | 800 | 6 | 5 | 6 |
| scifi | 5 Void Captain | 2000 | 19 | 16 | 18 |
| cartoon | 2 Stand-In | 100 | 4 | 3 | 4 |
| cartoon | 3 Scene Stealer | 300 | 7 | 5 | 6 |
| cartoon | 4 Headliner | 800 | 13 | 12 | 13 |
| cartoon | 5 Showstopper | 2000 | 30 (2%) | 27 (61%) | 27 (51%) |
| postapoc | 2 Scrap Runner | 100 | 1 | 2 | 2 |
| postapoc | 3 Rig Hand | 300 | 3 | 3 | 3 |
| postapoc | 4 Convoy Guard | 800 | 12 | 10 | 10 |
| postapoc | 5 Road Captain | 2000 | 27 | 22 | 23 (98%) |
| western | 2 Trail Hand | 100 | 2 | 2 | 2 |
| western | 3 Deputy | 300 | 3 | 3 | 3 |
| western | 4 Trail Marshal | 800 | 7 | 6 | 6 |
| western | 5 Frontier Legend | 2000 | 20 | 19 | 18 |
| cyberpunk | 2 Runner | 100 | 3 | 2 | 3 |
| cyberpunk | 3 Relay | 300 | 4 | 3 | 4 |
| cyberpunk | 4 Signal Broker | 800 | 8 | 8 | 8 |
| cyberpunk | 5 Neon Insider | 2000 | 23 | 20 | 22 (99%) |

### Day a faction offer is affordable (tier, Credits and FP all met; median)

| Faction | Offer | Tier | Price | FP price | cautious | steady | greedy |
|---|---|---|---|---|---|---|---|
| horror | horror_vigil_tonic | 2 | 0 | 25 | 2 | 2 | 2 |
| horror | horror_beam_amber | 2 | 0 | 150 | 2 | 2 | 3 |
| horror | horror_sexton_spade | 3 | 0 | 350 | 4 | 4 | 4 |
| horror | horror_ritual_dagger | 5 | 0 | 1500 | 15 | 14 | 16 (99%) |
| fantasy | fantasy_moonwell_draught | 2 | 0 | 20 | 1 | 1 | 1 |
| fantasy | fantasy_beam_moonsilver | 2 | 0 | 150 | 1 | 1 | 1 |
| fantasy | fantasy_oath_blade | 3 | 0 | 350 | 1 | 1 | 2 |
| fantasy | fantasy_oath_blade_masterwork | 5 | 0 | 1500 | 6 | 6 | 6 |
| scifi | scifi_nano_patch | 2 | 0 | 15 | 1 | 1 | 2 |
| scifi | scifi_beam_ion | 2 | 0 | 150 | 1 | 1 | 2 |
| scifi | scifi_arc_cutter | 3 | 0 | 350 | 2 | 2 | 3 |
| scifi | scifi_arc_cutter_masterwork | 5 | 0 | 1500 | 19 | 16 | 18 |
| cartoon | cartoon_zip_soda | 2 | 0 | 15 | 4 | 3 | 4 |
| cartoon | cartoon_beam_bubblegum | 2 | 0 | 150 | 5 | 4 | 5 |
| cartoon | cartoon_squeak_mallet | 3 | 0 | 350 | 8 | 7 | 7 |
| cartoon | cartoon_squeak_mallet_masterwork | 5 | 0 | 1500 | 30 (2%) | 27 (61%) | 27 (51%) |
| postapoc | postapoc_road_rations | 2 | 0 | 15 | 1 | 2 | 2 |
| postapoc | postapoc_beam_ember | 2 | 0 | 150 | 1 | 2 | 2 |
| postapoc | postapoc_road_hook | 3 | 0 | 350 | 4 | 4 | 4 |
| postapoc | postapoc_road_hook_masterwork | 5 | 0 | 1500 | 27 | 22 | 23 (98%) |
| western | western_trail_canteen | 2 | 0 | 15 | 2 | 2 | 2 |
| western | western_beam_minelamp | 2 | 0 | 150 | 2 | 2 | 2 |
| western | western_prospectors_pick | 3 | 0 | 350 | 4 | 3 | 4 |
| western | western_pick_masterwork | 5 | 0 | 1500 | 20 | 19 | 18 |
| cyberpunk | cyberpunk_pocket_cell | 2 | 0 | 15 | 3 | 2 | 3 |
| cyberpunk | cyberpunk_beam_magenta | 2 | 0 | 150 | 3 | 3 | 3 |
| cyberpunk | cyberpunk_neon_baton | 3 | 0 | 350 | 4 | 4 | 4 |
| cyberpunk | cyberpunk_neon_baton_masterwork | 5 | 0 | 1500 | 23 | 20 | 22 (99%) |

### Buy-then-sell round trips (every shop item)

| Shop | Offer | Item | Price | FP price | Sells back for | FP back | To | Credit loss |
|---|---|---|---|---|---|---|---|---|
| hub | buy_battery | battery | 40 | 0 | 15 | 0 | trader | 25 |
| hub | buy_bandage | bandage | 30 | 0 | 10 | 0 | trader | 20 |
| hub | buy_canned_food | canned_food | 30 | 0 | 12 | 0 | trader | 18 |
| hub | buy_medkit | medkit | 120 | 0 | 45 | 0 | trader | 75 |
| hub | buy_crowbar | crowbar | 110 | 0 | 35 | 0 | trader | 75 |
| hub | buy_nail_bat | nail_bat | 180 | 0 | 69 | 0 | trader | 111 |
| hub | buy_machete | machete | 240 | 0 | 86 | 0 | trader | 154 |
| hub | buy_fire_axe | fire_axe | 460 | 0 | 182 | 0 | trader | 278 |
| horror | horror_vigil_tonic | vigil_tonic | 0 | 25 | 5 | 0 | trader | -5 |
| horror | horror_beam_amber | beam_amber | 0 | 150 | 0 | 0 | trader | 0 |
| horror | horror_sexton_spade | sexton_spade | 0 | 350 | 0 | 0 | trader | 0 |
| horror | horror_ritual_dagger | ritual_dagger | 0 | 1500 | 0 | 0 | trader | 0 |
| fantasy | fantasy_moonwell_draught | moonwell_draught | 0 | 20 | 5 | 0 | trader | -5 |
| fantasy | fantasy_beam_moonsilver | beam_moonsilver | 0 | 150 | 0 | 0 | trader | 0 |
| fantasy | fantasy_oath_blade | oath_blade | 0 | 350 | 0 | 0 | trader | 0 |
| fantasy | fantasy_oath_blade_masterwork | oath_blade | 0 | 1500 | 0 | 0 | trader | 0 |
| scifi | scifi_nano_patch | nano_patch | 0 | 15 | 5 | 0 | trader | -5 |
| scifi | scifi_beam_ion | beam_ion | 0 | 150 | 0 | 0 | trader | 0 |
| scifi | scifi_arc_cutter | arc_cutter | 0 | 350 | 0 | 0 | trader | 0 |
| scifi | scifi_arc_cutter_masterwork | arc_cutter | 0 | 1500 | 0 | 0 | trader | 0 |
| cartoon | cartoon_zip_soda | zip_soda | 0 | 15 | 5 | 0 | trader | -5 |
| cartoon | cartoon_beam_bubblegum | beam_bubblegum | 0 | 150 | 0 | 0 | trader | 0 |
| cartoon | cartoon_squeak_mallet | squeak_mallet | 0 | 350 | 0 | 0 | trader | 0 |
| cartoon | cartoon_squeak_mallet_masterwork | squeak_mallet | 0 | 1500 | 0 | 0 | trader | 0 |
| postapoc | postapoc_road_rations | road_rations | 0 | 15 | 5 | 0 | trader | -5 |
| postapoc | postapoc_beam_ember | beam_ember | 0 | 150 | 0 | 0 | trader | 0 |
| postapoc | postapoc_road_hook | road_hook | 0 | 350 | 0 | 0 | trader | 0 |
| postapoc | postapoc_road_hook_masterwork | road_hook | 0 | 1500 | 0 | 0 | trader | 0 |
| western | western_trail_canteen | trail_canteen | 0 | 15 | 5 | 0 | trader | -5 |
| western | western_beam_minelamp | beam_minelamp | 0 | 150 | 0 | 0 | trader | 0 |
| western | western_prospectors_pick | prospectors_pick | 0 | 350 | 0 | 0 | trader | 0 |
| western | western_pick_masterwork | prospectors_pick | 0 | 1500 | 0 | 0 | trader | 0 |
| cyberpunk | cyberpunk_pocket_cell | pocket_cell | 0 | 15 | 5 | 0 | trader | -5 |
| cyberpunk | cyberpunk_beam_magenta | beam_magenta | 0 | 150 | 0 | 0 | trader | 0 |
| cyberpunk | cyberpunk_neon_baton | neon_baton | 0 | 350 | 0 | 0 | trader | 0 |
| cyberpunk | cyberpunk_neon_baton_masterwork | neon_baton | 0 | 1500 | 0 | 0 | trader | 0 |

### Quest reward averages

| Faction | Dailies | Avg daily Credits | Avg daily FP | Weeklies | Avg weekly Credits | Avg weekly FP |
|---|---|---|---|---|---|---|
| horror | 10 | 109 | 31 | 7 | 559 | 204 |
| fantasy | 5 | 118 | 33 | 3 | 583 | 203 |
| scifi | 6 | 100 | 30 | 4 | 575 | 198 |
| cartoon | 4 | 108 | 32 | 3 | 517 | 170 |
| postapoc | 4 | 102 | 30 | 3 | 557 | 180 |
| western | 4 | 110 | 32 | 3 | 630 | 190 |
| cyberpunk | 4 | 130 | 34 | 3 | 610 | 187 |

## Mob loot: 300 players per archetype, 30 days (baseline vs mob kills)

| Archetype | Mob kills/raid | Credits/raid without | Credits/raid with | Mob loot value/raid | Mob share of loot | FP/raid without | FP/raid with | Tier/offer earlier by (days) | Newly reached by most |
|---|---|---|---|---|---|---|---|---|---|
| cautious | 2 | 580 | 593 | 10.6 | 3% | 130.6 | 131.7 | 1 | 0 |
| steady | 6 | 947 | 971 | 20.8 | 3% | 207.6 | 209.9 | 1 | 0 |
| greedy | 8 | 1077 | 1095 | 14.1 | 2% | 238.4 | 240.3 | 1 | 0 |

## Weapon instances: 300 players per archetype, 30 days (catalog vs instance prices)

### Expected value of a found weapon (world roll, average of seeded rolls)

| Weapon | Catalog value | slasher_town (level 5) | forest_cabin (level 1) | dust_creek (level 7) |
|---|---|---|---|---|
| arc_cutter (uncommon) | 115 | 159 (x1.38) | 148 (x1.28) | 165 (x1.44) |
| crowbar (common) | 35 | 42 (x1.20) | 39 (x1.12) | 43 (x1.24) |
| fire_axe (rare) | 140 | 223 (x1.59) | 207 (x1.48) | 233 (x1.67) |
| machete (uncommon) | 75 | 103 (x1.38) | 96 (x1.28) | 108 (x1.44) |
| nail_bat (uncommon) | 60 | 83 (x1.38) | 77 (x1.29) | 86 (x1.44) |
| neon_baton (uncommon) | 115 | 159 (x1.38) | 148 (x1.28) | 165 (x1.44) |
| oath_blade (uncommon) | 110 | 152 (x1.38) | 141 (x1.29) | 158 (x1.44) |
| prospectors_pick (uncommon) | 120 | 166 (x1.38) | 154 (x1.29) | 173 (x1.44) |
| ritual_dagger (epic) | 420 | 781 (x1.86) | 727 (x1.73) | 825 (x1.96) |
| road_hook (uncommon) | 105 | 145 (x1.38) | 135 (x1.29) | 151 (x1.44) |
| sexton_spade (rare) | 130 | 207 (x1.59) | 193 (x1.48) | 217 (x1.67) |
| squeak_mallet (uncommon) | 100 | 138 (x1.38) | 128 (x1.28) | 144 (x1.44) |

### Shop weapon prices (offer price x the tier's shop level)

| Shop | Offer | Item | Tier | Shop level | Offer price | Instance price | Sells back for |
|---|---|---|---|---|---|---|---|
| horror | horror_sexton_spade | sexton_spade | 3 | 12 | 0 | 0 | 0 |
| horror | horror_ritual_dagger | ritual_dagger | 5 | 24 | 0 | 0 | 0 |
| fantasy | fantasy_oath_blade | oath_blade | 3 | 12 | 0 | 0 | 0 |
| fantasy | fantasy_oath_blade_masterwork | oath_blade | 5 | 24 | 0 | 0 | 0 |
| scifi | scifi_arc_cutter | arc_cutter | 3 | 12 | 0 | 0 | 0 |
| scifi | scifi_arc_cutter_masterwork | arc_cutter | 5 | 24 | 0 | 0 | 0 |
| cartoon | cartoon_squeak_mallet | squeak_mallet | 3 | 12 | 0 | 0 | 0 |
| cartoon | cartoon_squeak_mallet_masterwork | squeak_mallet | 5 | 24 | 0 | 0 | 0 |
| postapoc | postapoc_road_hook | road_hook | 3 | 12 | 0 | 0 | 0 |
| postapoc | postapoc_road_hook_masterwork | road_hook | 5 | 24 | 0 | 0 | 0 |
| western | western_prospectors_pick | prospectors_pick | 3 | 12 | 0 | 0 | 0 |
| western | western_pick_masterwork | prospectors_pick | 5 | 24 | 0 | 0 | 0 |
| cyberpunk | cyberpunk_neon_baton | neon_baton | 3 | 12 | 0 | 0 | 0 |
| cyberpunk | cyberpunk_neon_baton_masterwork | neon_baton | 5 | 24 | 0 | 0 | 0 |

### Income

| Archetype | Credits/raid catalog | Credits/raid instances | Change | Weapon share of Credit income | Of which above catalog | FP/raid catalog | FP/raid instances | Largest tier-day shift |
|---|---|---|---|---|---|---|---|---|
| cautious | 571 | 580 | +1.6% | 5.2% | 1.5% | 130.5 | 130.6 | 1 |
| steady | 934 | 947 | +1.4% | 4.7% | 1.4% | 207.6 | 207.6 | 1 |
| greedy | 1063 | 1077 | +1.3% | 4.3% | 1.3% | 238.4 | 238.4 | 1 |

### Focused faction rewards (210 players per archetype, 30 days)

Day/raid pairs count from the first raid focused on that faction. Medians are among buyers; the completion column shows how many finished out of those who started.

| Archetype | Faction | FP per focused raid | Beam day/raid | Signature day/raid | Masterwork / full set day/raid | Full set calendar day | Completed / started | Steady pacing flag |
|---|---|---:|---|---|---|---:|---:|---|
| cautious | horror | 21.6 | 2/9 | 4/22 | 14/91 | 20 | 81/113 | - |
| cautious | fantasy | 52.6 | 1/4 | 2/10 | 7/41 | 20 | 88/111 | - |
| cautious | scifi | 17.4 | 2/8 | 4/25 | 17/114 | 19 | 61/118 | - |
| cautious | cartoon | 10.7 | 3/19 | 8/47 | 27/183 | 27 | 21/91 | - |
| cautious | postapoc | 18.2 | 2/8 | 4/28 | 16/108 | 16 | 30/51 | - |
| cautious | western | 44.2 | 1/5 | 3/14 | 7/45 | 10 | 60/60 | - |
| cautious | cyberpunk | 40.2 | 1/5 | 3/13 | 8/51 | 14 | 84/90 | - |
| steady | horror | 32.7 | 2/7 | 4/17 | 13/60 | 19 | 86/116 | - |
| steady | fantasy | 79.9 | 1/3 | 2/6 | 6/26 | 20 | 97/115 | - |
| steady | scifi | 28.8 | 2/7 | 4/16 | 14/65 | 17 | 63/127 | - |
| steady | cartoon | 19.0 | 3/13 | 6/27 | 20/97 | 21 | 35/93 | >15 days |
| steady | postapoc | 28.2 | 2/6 | 4/17 | 15/71 | 15 | 31/65 | - |
| steady | western | 64.1 | 1/3 | 3/10 | 7/31 | 9 | 60/61 | - |
| steady | cyberpunk | 60.9 | 1/4 | 2/9 | 8/35 | 13 | 87/90 | - |
| greedy | horror | 36.3 | 2/6 | 4/16 | 14/54 | 22 | 79/105 | - |
| greedy | fantasy | 92.2 | 1/3 | 2/6 | 6/22 | 20 | 85/108 | - |
| greedy | scifi | 30.9 | 2/6 | 4/15 | 18/70 | 20 | 61/114 | - |
| greedy | cartoon | 21.6 | 4/11 | 7/26 | 24/94 | 24 | 27/91 | - |
| greedy | postapoc | 32.5 | 2/6 | 5/16 | 16/61 | 16 | 31/56 | - |
| greedy | western | 72.8 | 1/3 | 3/7 | 7/27 | 12 | 60/61 | - |
| greedy | cyberpunk | 67.9 | 2/4 | 3/9 | 8/30 | 13 | 77/90 | - |

### General Store spend and Credit balance (average per player, day 30)

| Mode | Archetype | bags | gear | supplies | Gross + starting Credits | Credits left |
|---|---|---|---|---|---|---|
| pooled | cautious | 11850 | 0 | 0 | 121999 | 110149 |
| pooled | steady | 11850 | 0 | 4496 | 142143 | 125797 |
| pooled | greedy | 11850 | 0 | 8356 | 129465 | 109259 |
| focused | cautious | 11850 | 0 | 0 | 90776 | 78926 |
| focused | steady | 11850 | 0 | 4492 | 102943 | 86601 |
| focused | greedy | 11850 | 0 | 8333 | 90494 | 70311 |

### General Store Credit round trips

| Section | Offer | Credit cost | Resale Credits | Net Credit loss |
|---|---|---:|---:|---:|
| supplies | buy_battery | 40 | 15 | 25 |
| supplies | buy_bandage | 30 | 10 | 20 |
| supplies | buy_canned_food | 30 | 12 | 18 |
| supplies | buy_medkit | 120 | 45 | 75 |
| gear | buy_crowbar | 110 | 35 | 75 |
| gear | buy_nail_bat | 180 | 69 | 111 |
| gear | buy_machete | 240 | 86 | 154 |
| gear | buy_fire_axe | 460 | 182 | 278 |
| bags | backpack_upgrade | 2000-5900 | 0 (not resellable) | 2000-5900 |

## 4. Reading

- **Credits pile up early: a steady player has more Credits than sinks by about day 2.** Bases, repair, research failures and materials are the planned sinks (C20).
  - Every archetype earns about 4 100-4 800 Credits a day, and the only real Credit sinks (backpack upgrades, 11,850 Credits in all, plus kits) take about 8-12 % of that.
  - After 30 days a player holds 120 000-136 000 Credits. The most expensive Credit price anywhere is the Ritual Dagger at 2 044, still less than half of one day's steady income.
  - From day 2 on, Credits gate nothing; only tiers (FP) do.
- **Quests are the biggest single source.**
  - They give about 38-45 % of Credits and about 57-63 % of FP, because a player works on every open faction's quests at once (3 dailies + 2 weeklies each).
  - Each newly opened faction (Fantasy and Sci-Fi are next) adds about 420 Credits and 125 FP per day for a steady player. Income grows with the number of factions, not with skill.
- **Tier pacing is at the documented floor and uneven between factions.** Bible 3.8 treats today's pace as the fastest acceptable, not a baseline to beat (owner rule: slow progression). The class genre multiplier (D41) needs a fresh run.
  - Tier 2 comes on day 1 everywhere, and tier 4 within about 9 days.
  - Tier 5 depends on what the faction buys:
    - Western (old coins, gold watches, gold bars) and Cyberpunk (data drives, electronics, gems, gold watches) buy common high-value loot, so tier 5 comes on day 7-9.
    - Horror takes 9-11 days.
    - Post-Apoc takes 12-15 days.
    - Cartoon (carnival junk) takes 19-26 days.
- **Risk barely pays.**
  - Greedy earns about 7-17 % more Credits per *hour* than the others, but less per *day* than steady (fewer raids), and it loses about 1.8 times as much loot to deaths as steady (5.7 times as much as cautious).
  - Steady is the best plan per session. Unless longer raids are meant to be the "safe" choice, the reward for staying to the end looks too small.
- **Knockout income is deliberately modest.**
  - Knockouts average 0.4, 0.8 and 1.1 per raid for cautious, steady and greedy. Their 24-Credit pots are only 2%, 1% and 1% of Credit income; the expected finish-loot contribution is 6, 38 and 58 Credits per raid.
  - A finish still requires extraction for both the three pots and the expected 637-Credit final-loot roll. No pending knockout or finish reward is credited on death.
- **No buy-sell loop exists.**
  - Every shop item loses 18-980 Credits when bought and sold back.
  - None earns FP back, because no open faction buys any item a shop sells.
  - Deliver quests never accept a shop item (that rule is tested in the faction tests), so quests cannot be farmed with shop purchases either.
- **Quest rewards match the contract.**
  - Faction averages sit inside "about 60-150 Credits and 20-40 FP" (dailies) and "about 400-700 Credits and 150-300 FP" (weeklies).
  - The fast pacing comes from many factions at once, not from generous single quests.

## 5. Proposed bands

These are **proposed**; the lead decides. A band that holds today is a test (in `tests/run.luau`, "economy: proposed bands that hold today"); one that fails today is a finding below, not a failing test.

| # | Proposed band | Today (steady unless noted) | Status |
|---|---|---|---|
| B1 | A steady player reaches Horror tier 2 in 1-3 days | day 2 | **holds, tested** |
| B2 | A steady player reaches Horror tier 5 in 3-6 weeks (day 21-42) | day 9 | **finding:** faster than this band, but at the floor the owner accepts (Bible 3.8); a decision, not a bug |
| B3 | No faction's tier 5 is reachable within a week (median day > 7) | Fantasy day 6, Western day 19, Horror day 14 | **finding** for Fantasy; tested for Horror only |
| B4 | No shop item pays back: buy-then-sell loses Credits and earns no FP; no quest takes a shop item | all 35 offers lose 18-980 Credits, 0 FP | **holds, tested** (round trips here; the quest rule in the faction tests) |
| B5 | Risk pays per hour: greedy earns at least as many Credits per hour as cautious, and loses the most to deaths | 5 138 vs 4 402 Credits/h | **holds, tested** |
| B6 | Credit sinks take at least 25 % of a steady player's Credit income over 30 days | about 11.5 % (16,346 of 142,143) | **finding**: clearly higher after OT-159, but below the 25 % target |
| B7 | The most expensive Credit offer costs at least 3 days of steady income | 2 000 vs 4 734 a day | **finding**: prices or income |
| B8 | Quests give at most half of all Credit income | 38-45 % | holds today, **not tested**: every new open faction adds quests, so Fantasy and Sci-Fi would trip it in PRs that may not touch tests. Re-check when they open. |
| B9 | A steady player earns at least as much per day as a greedy one only if raids are meant to be safe | steady 4 778 vs greedy 4 456 a day | **design question**: decide which plan should pay best per day |

## 6. Findings for the lead

1. **Credit inflation (B6, B7).**
   - On Dec 8 the owner approved the 2,000 base and 1,950 step and accepted the one-day tier-5 speedup in the OT-159 comparison. The live ladder is **2,000 / 3,950 / 5,900 Credits (11,850 total)**. In the refreshed OT-223 tables, a steady pooled player spends 11,850 on backpacks and 4,496 on supplies, about 11.5% of the 142,143 gross-plus-starting Credits.
   - B6 remains below its 25% target, so future sinks remain an owner decision; no second sink is added by OT-159.
2. **Tier 5 too fast and uneven (B2, B3).**
   - The thresholds 0/100/300/800/2000 are reached in 7-11 days by sellers of common high-value loot.
   - Options: raise the tier 5 threshold, lower `cpPerCoin` for factions that buy common valuables, or move `gold_watch` (bought by two factions) and `old_coin` off the sell lists.
3. **Income scales with the number of open factions.** With 7 open factions, quest income alone will be about 2 900 Credits and 900 FP a day for a steady player. Consider capping claimable quests per day across factions, or lowering per-faction rotation counts as more factions open.
4. **Greedy play is under-rewarded per day.** If staying to the end should pay more, raise late-raid loot (rarer tables or extract bonuses) or lower the death rate the design expects.

## 7. Re-running

```bash
lune run games/extract/tools/economy_sim.luau > /tmp/economy.md   # about a minute; add --full for the larger pooled cohort
```

Paste the tables into section 3 and update the "Today" column of section 5. Lowering `ASSUMPTIONS.PLAYERS` makes it faster, and the medians change little above about 200 players.

## 8. Mob loot (OT-050)

Mobs (`docs/mobs.md`) drop a little loot. This section is the check that they do not change the economy. The script prints it after the main report; the test is "mob loot: mob income stays within 15% of raid loot and moves no tier more than a day" in `tests/specs/20-mob-loot.spec.luau`; `tests/specs/ot-230-mob-loot-cleanup.spec.luau` pins the rules it relies on to `Config.Mobs`.

**Assumptions** (`ASSUMPTIONS.archetypes[].mobKills` in the script):
- Mob kills per raid: **cautious 2, steady 6, greedy 8**. Every kill happens after the 10 s spawn-camp guard.
- Drops use the real rules (`MobCredit.resolveKill`, `MobRules.dropRoll`): 0.9 decay per loot-bearing kill, the 10 kill cap and the 150 Credit value cap, each with a fresh book per raid.
- Each map uses the mob pool from its manifest once the mob files exist; until then it uses the design mix in the script (`DESIGN_MOBS`: Gremlin and Hollowed in Slasher Town, Thornling and Glimmer in Forest Cabin, Prospector Husk and Dust Coyote in Dust Creek). Every item is common or uncommon.
- What drops fits the bag like any other loot, is lost on death, and is sold like any other loot.
- Mobs draw from their own random stream, so the comparison uses the same raids, loot and deaths with and without mobs.

**Result** (300 players per archetype, 30 days; no-mob numbers are the same simulation without kills; re-run 2026-12-20 for OT-230, same main as section 3):

| Archetype | Mob kills/raid | Credits/raid without | Credits/raid with | Mob loot value/raid | Mob share of loot | FP/raid without | FP/raid with | Tier/offer earlier by (days) | Newly reached by most |
|---|---|---|---|---|---|---|---|---|---|
| cautious | 2 | 580 | 593 | 10.6 | 3% | 130.6 | 131.7 | 1 | 0 |
| steady | 6 | 947 | 971 | 20.8 | 3% | 207.6 | 209.9 | 1 | 0 |
| greedy | 8 | 1077 | 1095 | 14.1 | 2% | 238.4 | 240.3 | 1 | 0 |

- Mob loot is **2-3 %** of raid loot value (the limit is 15 %), and the hard ceiling is 150 Credits a raid per player (D143).
- Credits per raid rise by 13-24 (2-3 %), and FP per raid by about 1 %.
- No tier or offer moves more than **1 day** earlier, and none that most players miss without mobs is reached with them.

**Finding that changed the design mix:** with tables full of `cloth` and `scrap_metal`, Cartoon (which buys `cloth` only) and Post-Apoc (`scrap_metal`) tiers came 2 days earlier for cautious players, because every faction pays the same FP per Credit but the small factions have few sources. Mob tables should be mostly items only the trader buys (`canned_food`, `battery`, `bandage`), with at most about a third genre items. Map tasks that add mobs must keep the test green.

## 9. Weapon instances (OT-073)

Weapons are instances with a rarity, a level and prefixes (D33, `docs/weapon-scaling.md`). This section checks what that does to the economy. The script prints it last; the test is "economy: weapon instance prices stay modest" in `tests/run.luau`.

**Assumptions** (top of the script, `WEAPON_ROLL_SAMPLES`, `WEAPON_PLAYERS`):
- A found weapon is a `"world"` roll on the map it was found on, at the manifest's `lootLevel` (none set today, so `Config.WeaponAffix.DefaultLootLevel`: Slasher Town 5, Forest Cabin 1, Dust Creek 7).
- It sells to the trader for the **expected** `WeaponAffix.instanceValue` of that roll: the average of 4 000 seeded rolls per weapon and map. Rarity upgrades, the level band and the Assay / Gilded chance enter only through that average. No player keeps a weapon for its stats, and no open faction buys weapons (the script errors if one ever does).
- A shop weapon costs `WeaponAffix.shopPrice`: the offer price times the level multiplier of the tier's shop level (`ShopLevelByTier` 1/6/12/18/24). It sells back for the value of a catalog-rarity, no-prefix instance at that level.
- The comparison runs the same 300 players per archetype with catalog prices and with instance prices. Prices draw no random numbers, so both runs have the same raids, loot and deaths.

**Result** (300 players per archetype, 30 days):

#### Expected value of a found weapon (world roll, average of seeded rolls)

| Weapon | Catalog value | slasher_town (level 5) | forest_cabin (level 1) | dust_creek (level 7) |
|---|---|---|---|---|
| arc_cutter (uncommon) | 115 | 159 (x1.38) | 148 (x1.28) | 165 (x1.44) |
| crowbar (common) | 35 | 42 (x1.20) | 39 (x1.12) | 43 (x1.24) |
| fire_axe (rare) | 140 | 223 (x1.59) | 207 (x1.48) | 233 (x1.67) |
| machete (uncommon) | 75 | 103 (x1.38) | 96 (x1.28) | 108 (x1.44) |
| nail_bat (uncommon) | 60 | 83 (x1.38) | 77 (x1.29) | 86 (x1.44) |
| neon_baton (uncommon) | 115 | 159 (x1.38) | 148 (x1.28) | 165 (x1.44) |
| oath_blade (uncommon) | 110 | 152 (x1.38) | 141 (x1.29) | 158 (x1.44) |
| prospectors_pick (uncommon) | 120 | 166 (x1.38) | 154 (x1.29) | 173 (x1.44) |
| ritual_dagger (epic) | 420 | 781 (x1.86) | 727 (x1.73) | 825 (x1.96) |
| road_hook (uncommon) | 105 | 145 (x1.38) | 135 (x1.29) | 151 (x1.44) |
| sexton_spade (rare) | 130 | 207 (x1.59) | 193 (x1.48) | 217 (x1.67) |
| squeak_mallet (uncommon) | 100 | 138 (x1.38) | 128 (x1.28) | 144 (x1.44) |

#### Shop weapon prices (offer price x the tier's shop level)

| Shop | Offer | Item | Tier | Shop level | Offer price | Instance price | Sells back for |
|---|---|---|---|---|---|---|---|
| horror | horror_crowbar | crowbar | 1 | 1 | 110 | 110 | 35 |
| horror | horror_nail_bat | nail_bat | 2 | 6 | 180 | 198 | 76 |
| horror | horror_machete | machete | 3 | 12 | 240 | 293 | 105 |
| horror | horror_fire_axe | fire_axe | 3 | 12 | 460 | 561 | 222 |
| horror | horror_ritual_dagger | ritual_dagger | 5 | 24 | 1400 | 2044 | 920 |
| fantasy | fantasy_crowbar | crowbar | 1 | 1 | 110 | 110 | 35 |
| fantasy | fantasy_nail_bat | nail_bat | 2 | 6 | 180 | 198 | 76 |
| fantasy | fantasy_machete | machete | 3 | 12 | 240 | 293 | 105 |
| fantasy | fantasy_fire_axe | fire_axe | 3 | 12 | 460 | 561 | 222 |
| fantasy | fantasy_ritual_dagger | ritual_dagger | 5 | 24 | 1400 | 2044 | 920 |
| scifi | scifi_pry_bar | crowbar | 1 | 1 | 110 | 110 | 35 |
| scifi | scifi_spike_bar | nail_bat | 2 | 6 | 150 | 165 | 76 |
| scifi | scifi_cable_cutter | machete | 3 | 12 | 220 | 268 | 105 |
| scifi | scifi_emergency_axe | fire_axe | 4 | 18 | 440 | 590 | 244 |
| cartoon | cartoon_crowbar | crowbar | 2 | 6 | 105 | 116 | 39 |
| cartoon | cartoon_nail_bat | nail_bat | 3 | 12 | 180 | 220 | 84 |
| postapoc | postapoc_crowbar | crowbar | 1 | 1 | 100 | 100 | 35 |
| postapoc | postapoc_nail_bat | nail_bat | 2 | 6 | 175 | 193 | 76 |
| postapoc | postapoc_fire_axe | fire_axe | 4 | 18 | 470 | 630 | 244 |
| western | western_crowbar | crowbar | 2 | 6 | 108 | 119 | 39 |
| western | western_machete | machete | 3 | 12 | 245 | 299 | 105 |
| western | western_fire_axe | fire_axe | 5 | 24 | 480 | 701 | 266 |
| cyberpunk | cyberpunk_crowbar | crowbar | 2 | 6 | 105 | 116 | 39 |
| cyberpunk | cyberpunk_nail_bat | nail_bat | 2 | 6 | 180 | 198 | 76 |
| cyberpunk | cyberpunk_machete | machete | 3 | 12 | 240 | 293 | 105 |

#### Income

| Archetype | Credits/raid catalog | Credits/raid instances | Change | Weapon share of Credit income | Of which above catalog | FP/raid catalog | FP/raid instances | Largest tier-day shift |
|---|---|---|---|---|---|---|---|---|
| cautious | 608 | 617 | +1.5% | 4.9% | 1.4% | 143.9 | 143.9 | 1 |
| steady | 1020 | 1033 | +1.3% | 4.3% | 1.2% | 245.7 | 245.7 | 0 |
| greedy | 1196 | 1210 | +1.2% | 4.0% | 1.2% | 292.6 | 292.6 | 0 |

**Reading:**
- **Weapon income is small.** Found weapons are 4-5 % of Credit income. The part above the catalog price is 1.2-1.4 %. Credits per raid rise by 1.2-1.5 %, and FP per raid does not move, because no faction buys weapons. The band is at most +10 %.
- **Tier pacing does not move.** At 1 000 players the tier-day and offer-day medians are identical with and without instance prices; only weapon offer prices change. At 300 players one median moves by 1 day, which is noise. The band is at most 1 day.
- **Versus the pre-OT-061 baseline tables** (cautious 616, steady 1 035, greedy 1 205), the new knockout/finish model is lower in all three cases (587, 956 and 1 113 Credits/raid). It therefore stays inside the requested +10% income band without retuning live Config, loot tables, shop prices or quest rewards.
- **Shop prices.**
  - The Fire Axe costs 561 at tier 3 (Horror, Fantasy), was 460. It costs 590-630 at tier 4 (Sci-Fi, Post-Apoc) and 701 at tier 5 (Western).
  - The Ritual Dagger (tier 5) costs 2 044, was 1 400. That is now the most expensive Credit price in the game, still under half a day of steady income (about 5 200).
  - Every shop weapon still costs at least twice what it sells back for (tested).
- **Found weapon values.**
  - On average a found weapon is worth 1.1-2.0 times its catalog value: 1.12-1.24 times for the common crowbar, and 1.73-1.96 times for the epic Ritual Dagger.
  - Dust Creek, at the highest loot level, pays the most.
  - A found Fire Axe averages 207-233, against 561 for the cheapest shop axe.
- **No change proposed.** Both bands hold, so no value multiplier needs to come down. If a later map sets a much higher `lootLevel`, re-run: the expected value grows by about 2 % of catalog value per level.

## 10. Focused faction shops and General Store spending (OT-083)

The original pooled simulation still routes each genre item to its best vendor and claims quests from every faction. The focused run uses the same maps, raid schedules, kits and seed. Starting factions are balanced across the simulated players. Each raider claims quests and sells accepted genre loot for FP only in their current faction; other loot goes to the trader. Knockouts count toward the focused balance only when the live map's payout faction matches. The player buys the beam, signature weapon, then masterwork through the same server purchase rule, skipping consumables, and changes focus after completing the set. A new faction begins on the next raid. No simulated player buys gear for combat or pays costs outside the listed kit and backpack upgrades.

Days since focus include the start day. FP per focused raid includes failed raids and unfinished sets. Purchase and finish medians are conditional on reaching that milestone within the 30-day run, not a forecast that every starter finishes. The pacing check also flags a faction if fewer than half of its starts with at least 15 days of observation finish by that deadline.

### Focused faction rewards (210 players per archetype, 30 days)

Day/raid pairs count from the first raid focused on that faction. Medians are among buyers; the completion column shows how many finished out of those who started.

| Archetype | Faction | FP per focused raid | Beam day/raid | Signature day/raid | Masterwork / full set day/raid | Full set calendar day | Completed / started | Steady pacing flag |
|---|---|---:|---|---|---|---:|---:|---|
| cautious | horror | 22.4 | 2/8 | 4/20 | 13/85 | 19 | 80/114 | - |
| cautious | fantasy | 52.3 | 1/5 | 2/10 | 7/41 | 20 | 96/110 | - |
| cautious | scifi | 18.5 | 2/8 | 4/24 | 16/108 | 18 | 61/125 | - |
| cautious | cartoon | 11.0 | 4/21 | 8/49 | 27/183 | 27 | 28/91 | - |
| cautious | postapoc | 19.0 | 2/8 | 4/25 | 16/107 | 16 | 30/58 | - |
| cautious | western | 44.1 | 1/5 | 3/14 | 7/46 | 9 | 60/60 | - |
| cautious | cyberpunk | 42.1 | 2/6 | 3/15 | 8/49 | 14 | 85/90 | - |
| steady | horror | 34.6 | 2/7 | 4/16 | 12/59 | 18 | 89/120 | - |
| steady | fantasy | 78.7 | 1/3 | 2/6 | 6/27 | 20 | 102/119 | - |
| steady | scifi | 30.2 | 2/6 | 4/15 | 14/66 | 18 | 71/131 | - |
| steady | cartoon | 19.2 | 3/12 | 6/27 | 20/98 | 24 | 39/101 | >15 days |
| steady | postapoc | 29.2 | 2/5 | 4/17 | 14/67 | 14 | 30/68 | - |
| steady | western | 66.1 | 1/4 | 2/9 | 7/31 | 8 | 60/60 | - |
| steady | cyberpunk | 64.3 | 1/3 | 2/8 | 7/32 | 12 | 90/90 | - |
| greedy | horror | 38.3 | 2/6 | 4/14 | 14/53 | 19 | 78/110 | - |
| greedy | fantasy | 96.9 | 1/3 | 2/5 | 6/22 | 20 | 88/107 | - |
| greedy | scifi | 34.8 | 2/5 | 4/13 | 15/57 | 18 | 65/118 | - |
| greedy | cartoon | 22.2 | 3/11 | 7/25 | 22/87 | 24 | 32/95 | - |
| greedy | postapoc | 35.0 | 2/5 | 4/14 | 14/54 | 14 | 30/59 | - |
| greedy | western | 76.3 | 1/3 | 3/8 | 7/26 | 12 | 60/60 | - |
| greedy | cyberpunk | 67.3 | 2/4 | 3/9 | 8/31 | 14 | 81/90 | - |

### General Store spend and Credit balance (average per player, day 30)

| Mode | Archetype | bags | gear | supplies | Gross + starting Credits | Credits left |
|---|---|---|---|---|---|---|
| pooled | cautious | 3000 | 0 | 0 | 123271 | 120271 |
| pooled | steady | 3000 | 0 | 4496 | 143025 | 135529 |
| pooled | greedy | 3000 | 0 | 8360 | 133441 | 122081 |
| focused | cautious | 3000 | 0 | 0 | 92262 | 89262 |
| focused | steady | 3000 | 0 | 4494 | 104004 | 96510 |
| focused | greedy | 3000 | 0 | 8333 | 94752 | 83419 |

### General Store Credit round trips

| Section | Offer | Credit cost | Resale Credits | Net Credit loss |
|---|---|---:|---:|---:|
| supplies | buy_battery | 40 | 15 | 25 |
| supplies | buy_bandage | 30 | 10 | 20 |
| supplies | buy_canned_food | 30 | 12 | 18 |
| supplies | buy_medkit | 120 | 45 | 75 |
| gear | buy_crowbar | 110 | 35 | 75 |
| gear | buy_nail_bat | 180 | 69 | 111 |
| gear | buy_machete | 240 | 86 | 154 |
| gear | buy_fire_axe | 460 | 182 | 278 |
| bags | backpack_upgrade | 500-1500 | 0 (not resellable) | 500-1500 |

**Reading.** The steady archetype earns roughly **19–79 FP per focused raid**, with about **35 FP** at the median across factions. No steady set is under 25 raids. The Toon Brigade is the only one above the 15-day target: **20 days / 98 raids** among finishers. In a simulation-only sensitivity check on the same seed, changing its last-rank gate from **2,000 to 1,400 lifetime FP** and its masterwork from **1,500 to 900 FP** moved the steady median to **14 days / 66 raids**; 35 of the 60 starters observed for at least 15 days finished within 15 days. Changing only one of those values would leave the other as a bottleneck. No live data was changed.

The default report uses 300 pooled players per archetype to keep the run close to a minute; pass `--full` to reproduce the 1,000-player pooled cohort. On the same repository snapshot, the default pooled Credit income per raid, hour and day differs by less than 0.4% from the previous 1,000-player report (the band is 5%). Focused play ends with fewer Credits because it claims fewer quests, not because faction offers charge Credits. The General Store still leaves large balances after 30 days. The gross column is the starting balance plus **observed** income before subtracting spend; it is not a replay with backpack purchases disabled. All listed item round trips lose Credits, and backpack upgrades cannot be resold.

## 11. Lootable containers (t57u, 2026-12-06)

Containers (`docs/containers.md`) wrap existing loot spots: a wrapped spot rolls the same
table when it is searched instead of at raid start, and no container adds a spot. The sim
matches each manifest's `containers` to the spots with `ContainerRules` and uses
`ContainerRules.lootTableFor` (a placement's own `lootTable` would be counted). With the first
set (18 Slasher Town, 4 Forest Cabin, 8 Dust Creek, no table overrides) the full report is
byte-identical to the run before containers: Credits, FP and the tier days above are unchanged.
The search hold (1.5-4 s) only makes a wrapped spot slower to loot than an open one.

## 12. Planned: components, salvage, bases and progression (design, 2026-12-07)

Owner direction t77u. Designs: [`loot_layers.md`](loot_layers.md), [`base_plots.md`](base_plots.md), [`progression.md`](progression.md). None of this is in the sim yet; each phase's PR adds its model and must keep the economy **near flat**:

| Lever | Rule the sim must show | Why |
|---|---|---|
| Salvage | Yield trader value at most 60 % of the item's value; at most 50 % of any Credit price for shop items; bound and FP items cannot be salvaged. Credits per day not above the baseline. | No buy-and-salvage loop; salvage is for building, not selling. |
| Base generators | At most 300 Credits and 40 components per day per profile, activity-gated (2 h of fuel per extraction, 8 h bank and hopper). Generator Credits **replace** freelance-job Credit payouts. Total Credits per day within +3 % of the baseline for every archetype. | Generators must never out-earn raiding (a day of generators is about a third of one raid). |
| Base building | A basic template costs about 45,000 Credits and 900 components; storage upgrades about 30,500 Credits in total. | The largest sink in the game; benchmark B6 (sinks at least 25 % of income) moves from about 5 % toward 30 %. |
| Stash and equipment caps | Stash weight 400 to 1,600, equipment 8 to 24 slots; overflow kept until the player chooses what to do with it (Bible 3.11). | The anti-hoarding lever. |
| Crafting | Crafted items are bound (no trader value). | Crafting is never a Credit faucet. |
| Levels, stats, skills | Search speed and carry-weight bonuses are capped (-25 % search, +6 weight); the sim includes them. | Loot per raid rises only a little. |
| Factions | FP sources, rates and rank thresholds unchanged; templates and prestige grant no FP. | Owner rule: faction progression stays slow. |

## 13. Planned: enemy levels, region tiers and the reward taper (design, 2026-12-07)

Owner direction t80u. Design: [`enemy_levels.md`](enemy_levels.md). Each phase's PR adds its model to `economy_sim.luau` and must show:

| Lever | Rule the sim must show | Why |
|---|---|---|
| Tier 1 (starter regions) | Unchanged: about 4,778 Credits and 1,054 FP a day for a steady player; level variance is symmetric | Launching levels must not move the baseline. |
| Higher tiers | Loot factor `1 + 0.10 * (T - 1)` (containers) and `1 + 0.08 * (t - 1)` (mob and killer pools), in the **general and component layers only**; the genre layer's expected value stays at the tier-1 amount | More Credits and components for harder regions without faster faction FP. |
| Per-day income by tier (steady) | Tier 2 at most +12 %, tier 3 at most +24 %, tier 4 at most +36 % over tier 1, including tougher enemies and the extraction rate the sim models | Progression pays, but near flat. |
| Faction pace | **No faction tier reached earlier** than the baseline even for a player who plays only tier 3 | Owner rule: faction progression stays slow. |
| Reward taper | `taper(d) = clamp(1 - 0.06 * (d - 2), 0.25, 1)` on XP, loot rolls, drops and contract rewards for a player `d` levels above the band | Outgrowing a starter region must not become farming. *Revised (D64, owner, Dec 16):* off on the highest live map tier until tier 2 maps exist. |
| Base generators, salvage, quests | Their caps are unchanged and none scales with enemy level | Replacement, not addition. |

### 13.1 Results (OT-199, `economy_sim` tiers model)

**Model** (`Sim.withTiers`, `Sim.runTiers`; assumptions `TIER_*` and `TAPER_LEVEL` in the script):
- Every raid is on today's maps with every region set to the tier. Enemies roll a level in the tier's band (`EnemyLevel.roll`); the player is in-band, or a given number of levels above the band's max.
- **Containers:** `LootLayers.scaleValue` with `RF(T)` on each spot's table (the genre layer is held at tier 1). **Mobs:** `LootLayers.levelTable` at the mob's loot tier. **Taper:** `RewardTaper.lootTable` on both, and finish loot kept at the taper's expected value. These are the game's own modules, loaded by the sim.
- **Never scaled:** knockout coins, faction quests (not tapered in the game either), item values.
- **Tougher enemies:** the player levels with the band, so kills per raid hold. The extra risk is modelled as 2 points fewer extractions per tier above 1 (a steady player extracts 75 % in tier 1, 69 % in tier 4). "Loot only" drops that penalty (an upper bound).
- **Tier 1 in-band reproduces today's run with mobs draw for draw** (spec `ot-199-economy-sim-tiers`).

**Result** (200 players per archetype in-band, 100 per offset run, 30 days, with mobs; `lune run games/extract/tools/economy_sim.luau`, last section):

#### Steady player by tier (in-band)

| Tier | Band | Container factor | Credits/day | Change | Limit | Loot only | FP/day | Extracted | Tier/offer earlier by (days) | Newly reached by most |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 1-8 | 1.00 | 4853 | +0.0% | - | +0.0% | 1048.1 | 75% | 0 | 0 |
| 2 | 7-16 | 1.10 | 4966 | +2.3% | +12% | +4.6% | 1066.3 | 73% | 1 | 0 |
| 3 | 15-25 | 1.20 | 4976 | +2.5% | +24% | +7.8% | 1065.9 | 71% | 1 | 0 |
| 4 | 24-35 | 1.30 | 5056 | +4.2% | +36% | +11.9% | 1077.7 | 69% | 1 | 0 |

#### Every archetype by tier (in-band): Credits/day change, and the faction pace

"Held" is the proposal: LootLayers also holds the general items an open faction buys for FP (cloth, duct_tape, electronics, gemstone, old_coin, scrap_metal) at their tier-1 value, like the genre layer.

| Tier | Archetype | Credits/day | Change | Loot only | FP/day | Change | Largest faction FP/day change | Faction tier earliest (mean days earlier) | Median tier/offer earlier (days) | Held: Credits | Held: FP | Held: largest faction FP/day | Held: faction tier earliest (mean days) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 2 | cautious | 4238 | +2.2% | +4.2% | 934.3 | +1.4% | +4.1% (fantasy) | 0.8 (scifi 5) | 1 | +0.3% | -3.1% | +0.4% (western) | 0.1 (postapoc 4) |
| 2 | steady | 4966 | +2.3% | +4.6% | 1066.3 | +1.7% | +4.8% (fantasy) | 0.3 (scifi 5) | 1 | -0.3% | -3.0% | +0.0% (western) | 0.2 (western 5) |
| 2 | greedy | 4331 | -1.1% | +2.1% | 949.5 | -1.4% | +2.8% (fantasy) | 0.5 (fantasy 5) | 0 | -3.4% | -5.6% | -1.5% (western) | 0.0 (horror 2) |
| 3 | cautious | 4329 | +4.4% | +8.6% | 948.4 | +3.0% | +8.7% (fantasy) | 1.3 (scifi 5) | 1 | +0.6% | -5.8% | +0.4% (western) | 0.0 (western 5) |
| 3 | steady | 4976 | +2.5% | +7.8% | 1065.9 | +1.7% | +7.6% (fantasy) | 0.3 (fantasy 5) | 1 | -1.4% | -6.5% | -0.7% (western) | 0.1 (western 3) |
| 3 | greedy | 4333 | -1.1% | +4.4% | 949.2 | -1.4% | +4.4% (fantasy) | 0.3 (fantasy 5) | 1 | -6.8% | -10.5% | -2.3% (western) | 0.0 (horror 2) |
| 4 | cautious | 4409 | +6.4% | +12.3% | 958.3 | +4.0% | +12.9% (fantasy) | 1.5 (scifi 5) | 2 | -0.7% | -9.5% | +0.1% (western) | 0.1 (western 5) |
| 4 | steady | 5056 | +4.2% | +11.9% | 1077.7 | +2.8% | +11.8% (fantasy) | 0.5 (scifi 5) | 1 | -3.2% | -10.3% | -2.0% (western) | 0.0 (western 2) |
| 4 | greedy | 4197 | -4.2% | +6.3% | 918.5 | -4.6% | +3.9% (fantasy) | 0.2 (fantasy 5) | 0 | -10.8% | -15.8% | -4.5% (western) | -0.1 (fantasy 2) |

#### By level offset (steady player, 100 players per archetype): Credits/day and extracted loot/day as a share of in-band

| Tier | +5 (taper 82%) Credits | +5 loot | +10 (taper 52%) Credits | +10 loot | +15 (taper 25%) Credits | +15 loot |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 87% | 83% | 63% | 53% | 36% | 26% |
| 2 | 88% | 84% | 63% | 54% | 36% | 26% |
| 3 | 89% | 86% | 65% | 56% | 38% | 27% |
| 4 | 88% | 86% | 64% | 56% | 37% | 27% |

#### Taper scenario: a level-30 player in a tier 1 region (22 levels above the band, taper 25%)

| Archetype | Credits/day in-band | Credits/day | Share | Loot/day in-band | Loot/day | Share | FP/day in-band | FP/day |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| cautious | 4173 | 1404 | 34% | 2885 | 772 | 27% | 925.3 | 354.4 |
| steady | 4848 | 1761 | 36% | 3259 | 832 | 26% | 1046.1 | 442.0 |
| greedy | 4338 | 1892 | 44% | 2795 | 853 | 31% | 953.3 | 475.7 |

**Reading:**
- **Tier 1 is unchanged** (the same run as today). **Income stays well inside the limits:** a steady player gets +2.3 %, +2.5 % and +4.2 % at tiers 2, 3 and 4 (limits +12, +24, +36 %); even the loot-only upper bound is +4.6, +7.8 and +11.9 %. A greedy player earns *less* in tier 3 and 4, because the extra deaths cost more than the loot adds.
- **The taper works on what it covers:** at 15 or more levels above the band, extracted loot falls to 26-31 % of in-band at every tier. A level-30 player in a tier 1 region keeps about a quarter of the loot (26 % for a steady player) and 34-44 % of total Credits. The rest is faction quest rewards and knockout coins, which the taper does not cover (OT-196 tapers XP, loot, drops and contracts only).
- **Faction pace fails as built.** The genre layer is held exactly, but six **general** items are bought by an open faction for FP: cloth, duct_tape, electronics, gemstone, old_coin and scrap_metal. `RF(T)` scales them, so fantasy FP per day rises by up to +12.9 % at tier 4. A scifi or fantasy tier 5 is reached 0.3 to 1.5 days earlier on average (1 to 2 days by the median). This breaks the rule "no faction tier reached earlier than the baseline, even for a player who plays only tier 3".
- **Proposal ("Held" columns; not built):** treat the general items an open faction buys like the genre layer in `LootLayers.scaleValue`, i.e. hold them at their tier-1 value. Then no faction's FP per day rises more than 0.4 %, and no tier moves more than 0.2 days (noise). The cost: the extra value then has fewer rows to go into, so Credits per day come out flat (-3 to +1 %) for steady and cautious players and fall for greedy ones. If the lead wants higher tiers to pay and keep the pace, the levers are a larger `RF(T)` on the remaining general rows, or fewer general items on the faction buy lists. Neither is tuned here.
- **Not modelled:**
  - D64 turns the taper off on the highest live map tier until tier 2 maps exist; the sim shows the rule as designed.
  - Containers.luau does not pass the region tier to `compose` yet (noted in OT-195); the sim applies `RF(T)` as designed.
  - Players splitting time between tiers are not modelled.

## 14. Boss loot by tier (D105, OT-226, 2026-12-20)

D105 sets what a boss drops on its final death, by tier (`bosses.md` section 5). **The game does not grant it yet.** Every killer still grants the D31 final loot: the solo top damager gets an epic, or a legendary 25 % of the time, worth about 637 Credits. The sim keeps the D31 grant in its main report, because it mirrors the code. `Sim.withBossTiers` swaps in D105 for the same players and draws, and the script prints the comparison last.

**Assumptions** (`Sim.BossTiers`, `Sim.D105` in the script):
- **Tiers of the live killers** (bosses.md section 2):
  - Elites: the Killer Doll, the Clown, the Butcher, the Phantom Bride and the Shade.
  - Region bosses: the Masked Slasher (Slasher Town, and Forest Cabin until the Thornmother ships) and the Trapper.
  - No live map has a plain boss or a quest boss yet. Their values are listed for reference only.
- **Shares:**
  - An elite makes 1 roll with a 15 % rare, and nothing from the boss table otherwise.
  - A boss drops a rare, upgraded to an epic 20 % of the time.
  - A quest boss drops an epic.
  - A region boss drops an epic plus a 10 % roll for the genre legendary.
- **Item values:** a tier's value is the average of the map's boss table (`LootTables.killer_<map>`): `lesser` holds the rares, plus the `epic` and `legendary` lists. The genre legendary is the table's legendary list, because the Golden Railroad Spike (D101) is not an item yet.
- **Which killer is finished:** every killer in the map's manifest is equally likely to be the one finished. This is a simplification: elites fall faster, and region bosses are harder. The finish rate per archetype is unchanged (the `driveOff` chance).
- **What stays the same:** the knockdown pot (24 Credits and 4 FP), the D31 farm caps, and the sale of finish loot to the trader (no FP).

**Result** (300 players per archetype, 30 days; `lune run games/extract/tools/economy_sim.luau`):

| Map | Killers (tier) | D31 now (top damager) | Elite | Boss | Quest boss | Region boss | D105 map average |
|---|---|---|---|---|---|---|---|
| slasher_town | masked_slasher (region boss), carnival_clown (elite), killer_doll (elite), butcher (elite) | 638 | 20 | 195 | 440 | 563 | 156 |
| forest_cabin | masked_slasher (region boss), phantom_bride (elite) | 638 | 20 | 195 | 440 | 563 | 292 |
| dust_creek | trapper (region boss), shade (elite) | 635 | 21 | 200 | 447 | 567 | 294 |

| Archetype | Finishes/raid | Finish loot/raid D31 | Finish loot/raid D105 | Credits/raid D31 | Credits/raid D105 | FP/raid D31 | FP/raid D105 | Tier/offer earlier by (days) | Newly reached by most |
|---|---|---|---|---|---|---|---|---|---|
| cautious | 0.01 | 5.5 | 2.2 | 580 | 577 | 130.6 | 130.6 | 1 | 0 |
| steady | 0.08 | 39.1 | 15.1 | 947 | 922 | 207.6 | 207.4 | 0 | 0 |
| greedy | 0.15 | 57.1 | 22.2 | 1077 | 1042 | 238.4 | 238.3 | 0 | 0 |

- **Finish loot falls by about 60 %** (for example, 39 to 15 Credits a raid for a steady player). Most finishes on today's maps are elites, and an elite's expected drop (about 20 Credits) is less than its own knockdown pot.
- **Credits per raid fall by 0.5 to 3.2 %.** FP per raid is unchanged (within 0.2), because finish loot is sold to the trader.
- **Faction pace:** no tier or offer is reached more than 1 day earlier, and nothing new is reached by most players. Faction progression stays slow; D105 slows Credits slightly and leaves FP alone.
- **For the lead (not tuned here):**
  - On a live map, an elite finish pays less loot than the 15 % rare suggests.
  - A region boss pays about 565 Credits, below today's 637, even with its guaranteed epic.
  - If D105 should not cut boss income, the shares or the tier mix are the levers to revisit.
  - No number breaks the faction-pace targets.

