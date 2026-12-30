# Rifters spec 03: Personal Realm and prestige

**Status:** Approved by owner 2026-12-29
**Approved:** 2026-12-29, between 6:30 and 6:49 PM AKST, with the answers to Q1 to Q6 below (spec 3 sign-off card). Build listings follow the split in §16.
**Date:** 2026-12-29 · **Checked against:** Game Bible rev 55, decisions D1 to D315
**Scope:** Personal Realm Phase 1 and Phase 2 stations, themes, visits, server-validated entry, capped resource generators, the class-change theme reset, storage upgrades, the interior part limit, and the one general prestige: gates, reset, refund, bonuses, UI and saves.

*Sources: D39, D43, D90, D103, D167, D175, D179, D182, D183, D190, D197, D201 to D207, D220, D231, D250, D253, D289, D290, D291, D297, D304, D305; quick fix 11 (server-validated Realm entry); [spec 02](02-crafting-and-materials.md) (approved); [spec 01](01-tag-registry.md) §6.4; [research 10](../research/10-personal-realm-housing-decoration.md); [research 08](../research/08-progression-levels-and-skills.md); [research 22](../research/22-universal-tag-registry.md); [research 23](../research/23-codex-bestiary-glossary-lore.md); [research 24](../research/24-owner-decisions-consistency-check.md).*

## Reading guide

- **What changes for players:** the Personal Realm gets its stations, themes, visits and capped resource generators. Later, one general prestige lets a player reset their character level and Realm upgrades for a lasting bonus.
- **Numbers:** every amount below is a proposal unless marked **[fixed]**. Amounts marked **[sim]** must be checked by the economy simulation before release (D297).
- **Lead proposal** marks a rule no decision settles and the owner can still change.
- The owner signed off on 2026-12-29. The six questions in [§14](#14-open-questions) were answered at sign-off.

## 0. How to read this spec

- **[fixed]** marks a rule that comes straight from an owner decision. Everything else becomes binding at sign-off.
- Code paths are relative to `games/extract/`. `shared/` means `shared/src/shared/`.
- No asset IDs are introduced. Models use primitives or art chosen later by the lead.

## 1. Goals and scope

**In scope:** Phase 1 stations and prices, themes, class-change theme reset, visits, server-validated entry, resource generators, Phase 2 wings and their materials, storage upgrades and the Stash rule, the interior part limit, and prestige.

**Out of scope:** material amounts for Phase 1 and gear (spec 02), mixed character XP and stat point spending (spec 4), gear drops (spec 5), beginner protection rules themselves (spec 6), region questlines (spec 8), and paid storage (spec 11). Decor placement controls stay as research 10 proposed them for Phase 2.

## 2. Personal Realm Phase 1

- Every player gets a free tier 1 Pocket Clearing, basic cabin, Rift Anchor and return rift.
- Credit prices are final [fixed, D182]: Stash 1,500; Craft station 3,000; Pocket Clearing tier 2 6,000 and tier 3 12,000; six Trophy Pedestals 500 / 750 / 1,000 / 1,500 / 2,000 / 2,500. **Total 30,750 Credits.**
- Materials are the approved spec 02 §4 split, **285 units**: Stash 18 Lumber + 5 Scrap Metal; Craft station 26 Lumber + 9 Scrap Metal + 5 Mechanical Parts; tier 2 32 Lumber + 22 Stone; tier 3 60 Lumber + 42 Stone; each pedestal 9 Stone + 2 Precious Metal.
- The Stash opens the same inventory as the free hub stash. The Craft station is needed for Uncommon and higher recipes (D197, D304). Salvage, repair, level upgrades, rerolls and enhancement stay at the Hub Blacksmith (D298, D305).
- Builds already bought stay owned when the new costs go live (spec 02 §4).

## 3. Themes

1. A theme unlocks **after the player's first successful extraction in that Realm** [fixed, D205]. A Realm with two theme variants unlocks both.
2. **Starting theme [fixed, D311, Q3 B]:** the Realm starts in the theme of the player's **class genre**. Before the class pick, or for a class with no genre, it shows `PlotState.DefaultTheme` (`western`) until a class is chosen. The class genre theme is **granted as the default even if the player has not yet extracted in that Realm**; this is a default grant, not an unlock, so D205 still governs every other theme. If the class genre's theme is not released, the Realm shows the default theme until it is.

   | Class genre | Starting theme |
   | --- | --- |
   | horror (Lamplighter, Sexton) | `horror` |
   | western (Drover, Prospector) | `western` |
   | post-apocalyptic (Scrapper, Wayfarer) | `postapoc` |
   | fantasy (Knight, Runecaller) | `fantasy` |
   | cartoon, sci-fi, cyberpunk (later classes) | the matching theme, once released |
3. Switching among unlocked themes, and choosing a preset color, is **free** [fixed, D206]. Switches are visual only; prices never change with the theme.
4. The server derives unlocks from saved extractions and release state, and rejects a locked theme.
5. **Class change resets the theme only** [fixed, D202]. The theme **switches to the new class genre's theme** [fixed, D311, Q3 B], granted as the default even if not yet extracted there; unlocked themes, builds, stations, pedestals, decorations and stored items all stay. A player who wants the old theme back can switch to it for free if it is unlocked (D206). The rest of D43 and D103 stays: once every 30 days, 500 × current level Credits capped at 25,000 (D309), first change free within 7 days.
6. A saved theme that is no longer available is displayed as an available one; nothing is removed.

## 4. Visits

- Until parties ship, every Personal Realm is **Private** [fixed, D291]. Only the owner enters.
- Once parties ship, the default is **Party**: party members can visit [fixed, D207, D291]. Phase 2 adds the `Open` / `Party` / `Private` setting (D179).
- Visitors can look. They cannot use stations, edit anything, open storage or take items.
- Queued squadmates are not party members, so they cannot visit before parties ship.

## 5. Server-validated entry (quick fix 11)

Today `PersonalRealmClient.luau` moves the character itself to a pocket 4,096 studs up on a client-only floor.

1. Enter and return are requests to the server. The server checks the requester, the slot owner, visit permission (§4), that the character is alive and in the hub, and distance to the anchor.
2. The server moves the character and records where the player is. The client only asks and renders.
3. Each occupied pocket gets a server floor, counted in the hub's 3,200 server part budget. Exterior anchors stay client-only (D180).
4. A player who disconnects inside returns to the hub on rejoin.
5. This ships before Phase 1 opens to players.

## 6. Resource generators

- Keep **capped resource generators only**; Credit generators are dropped [fixed, D201].
- **Placement [fixed, D312, Q4 B]:** **one** capped resource generator **beside the cabin in Phase 1**. It is free with the cabin. It is a Personal Realm upgrade, so prestige resets it (§10) and it is rebuilt for free.
- **Output [fixed, D312, Q4 B] [sim]:** it gives at most **1 material per successful extraction** and at most **6 per day**, drawn from the owner's class genre Realm's common materials (or the current theme's Realm if that is simpler to build). A failed raid gives nothing. It never runs on a timer while the player is away.
- It replaces nothing and adds a small amount, so the simulation checks it (D297).
- It never gives Credits or FP. Caps never rise with prestige.

## 7. Phase 2 wings

Credit prices are fixed [fixed, D250]. Materials follow spec 02's matching rules, using research 10's proposals.

| Order | Wing | Credits [fixed] | Materials | Units |
| --- | --- | --- | --- | --- |
| 1 | Alchemist's Room (wooden room, slate floor) | 8,000 | 20 Lumber + 8 Stone | 28 |
| 2 | Gallery Room (wooden room, stone floor, glass windows) | 12,000 | 18 Lumber + 8 Stone + 2 Glass | 28 |
| 3 | Base Forge (stone forge with metal fittings) | 18,000 | 16 Stone + 10 Scrap Metal + 2 Mechanical Parts | 28 |
| | **Total** | **38,000** | | **84** |

- Wings are bought in order, at most one per clearing tier, so the third needs clearing tier 3 (research 10).
- Wings are Personal Realm upgrades: prestige resets them and refunds half (§10).
- The Squad Delve Mirror comes free with Phase 2 and opens the Ready-Up panel (D179).
- Decorations are cosmetic, kept through prestige (D203), and priced in spec 02's rules when Phase 2 is specified in detail.

## 8. Storage upgrades

- **Storage upgrades require the Personal Realm Stash** [fixed, D231].
- Proposed prices stay 1,500 / 4,000 / 9,000 / 16,000 Credits (research 07), plus matching materials [sim].
- Storage upgrade levels are Personal Realm upgrades, so prestige resets them and refunds half. Stored items are never lost: anything above the lower capacity stays in preserved overflow, and nothing is sold or deleted.
- While the Stash is unbuilt after a prestige, storage is withdraw-only (D290).

## 9. Interior part limit

The Personal Realm interior part limit is **set after phone tests** [fixed, D253]. Until then, research 10's proposed 600 client parts is a measuring target only, not a limit. The phone test records frame rate and memory at clearing tiers 1 to 3 with stations, pedestals and, later, wings.

## 10. General prestige

### 10.1 Gates

- **One general prestige**, tied to the character, replaces Realm prestige [fixed, D203].
- Prestiges 1 to 5 open at character levels **15, 35, 50, 70 and 100** [fixed, D203]. The level cap rises from 50 to 100 with the prestige update [fixed, D289].
- After the fifth prestige, a player may prestige again **any time from level 15** to swap one earlier bonus [fixed, D204].
- Prestige is optional and never required for content. *(Clarified 2026-12-29, D323 and D324: late-game regions should be almost impossible to delve without a few prestige ranks, but region tier shows only a soft warning with a recommended level and prestige rank, with no hard locks, so prestige is still never a hard requirement.)*
- **Levels 51 to 100 (lead proposal):** with D289 the cap is 100 regardless of region tiers. Higher levels are earned in the existing regions, which keep paying full rewards on the highest live tier (D142). The progression spec (spec 4) sets the XP mix; this spec only needs the gates reachable.

### 10.2 What resets and what stays

| Resets | Stays |
| --- | --- |
| Character level and character XP, back to level 1 with 0 XP | Skills and skill XP |
| All Personal Realm upgrades: Stash, Craft station, Pocket Clearing tiers 2 and 3, six pedestals, Phase 2 wings, storage upgrades, resource generator [fixed, D290] | Class tree unlocks, Rift Shards already earned and spent ranks (skill point gains earned later use the new rank's rate, §10.4) |
| | Region unlocks and quest progress |
| | Faction FP and ranks |
| | Decorations owned and placed, themes unlocked and the chosen theme [fixed, D203] |
| | Gear, inventory, Credits, and Stash contents |
| Stat points, including spent allocations, and opened passive slots [fixed, D310] | |
| | Prestige count, chosen bonuses and the point-gain rank (§10.4) |

**Prestige keeps skills [fixed, D326, owner, 7:33 PM AKST].** Prestige resets **character level, stat points and Personal Realm upgrades**, plus what earlier decisions already reset (opened passive slots, D310), but **never skills or skill XP**. This clarifies any earlier wording that prestige "resets everything". Because Combat skill stays, the Combat gear gate (D320) does not take gear away after a prestige.

The free tier 1 clearing, cabin, Rift Anchor and return rift stay.

### 10.3 Refund math

- Each reset upgrade refunds **half of what was actually paid** for it [fixed, D290], from the recorded costs (spec 02 §4 and §11).
- **Rounding:** half, rounded **down**, separately for Credits and for each material.
- Example, full Phase 1: 30,750 Credits refunds **15,375**. 136 Lumber refunds 68, 118 Stone refunds 59, 14 Scrap Metal refunds 7, 12 Precious Metal refunds 6, 5 Mechanical Parts refunds 2.
- A build bought before costs were recorded uses the cost in force when it was bought: the old Scrap Metal cost for builds bought before spec 02, otherwise the spec 02 cost.
- Refunded materials go to the materials tab. If it is full, they go to preserved overflow.
- Refunds are paid once per prestige, in the same save as the reset.
- The resource generator is free, so it refunds nothing. Phase 2 wings and storage upgrades refund half of their recorded costs the same way.

### 10.4 Knock-on rules

D290 asks the spec to settle these. The owner settled the first four at sign-off.

| Topic | Rule | Why |
| --- | --- | --- |
| Beginner protection (D190) | Judged by the **current level** [fixed, D309, Q1 B]. A prestiged player **regains beginner loadout protection at levels 1 to 4**; the owner accepted this. | The rules read today use the current level. |
| Class-change price (D103) | **500 × current level**, capped at 25,000 [fixed, D309, Q1 B]. After a prestige the price falls with the level. The 30-day limit and the one free first change stay. | Same as the rules read today. |
| Stat points (D39) | **Reset with the level** [fixed, D310]. Spent allocations are cleared. Levelling again earns points at the prestige rank's rate (below). | Owner's own answer at sign-off. |
| Passive slots (D175) | **Reset with the level** [fixed, D310]. Slots reopen at current levels 5, 15, 25 and 35. Passives bought in the class tree stay owned and are unequipped while their slot is closed. | Owner's own answer at sign-off. |
| Skills and trees | Kept. | D203 resets character level and Realm upgrades only. |
| Region unlocks | Kept. | Unlocks come from questlines (D167), not level. |
| Level-based titles | Kept. | Cosmetic. |

**Point-gain scaling [fixed, owner decision D310]:** each prestige rank, up to the 5th, raises **stat point and skill point gain per level**. The reset and the per-rank increase are the owner's own decision, not lead defaults. The size is set by D315 (owner, 7:07 PM AKST), which replaces the earlier +10% per rank lead default. Skill points are the Rift Shards earned per level (D42, 1 per level).

- **Size [fixed, D315]:** **+25% at rank 1** and **+100% at rank 5**. *Lead default:* the steps between are **+45% at rank 2, +65% at rank 3 and +85% at rank 4**. The owner's reason: a big long-term incentive, and high-prestige players act as visible aspiration for others.
- **Risk:** prestiged players reach the existing stat caps much faster. At rank 5 a level 100 player earns twice the points, so the caps bind earlier in the climb. The caps themselves do not change. Spec 4 covers this risk and proposes a visible prestige rank marker.
- The rank used is the prestige count, capped at 5. Prestiges after the 5th (bonus swaps, D204) **do not raise it further**.
- **Rounding:** each level gained adds `base × multiplier(rank)` to a saved fractional accumulator, separately for stat points and skill points. Whole points are paid out when the accumulator reaches 1, and the remainder stays. Totals are therefore deterministic and never depend on rounding order.
- The free stat point (1 per level, D39) stays 1 per level. The extra points from prestige join the class-placed share.
- Existing stat caps and power caps stay unchanged. More points reach the same caps sooner; they never raise them.
- Accumulators reset to 0 with the points on each prestige.
- Rift Shards from rare rewards (D42, D109) are not per-level gains and are unchanged.

Total points earned from level 1 to a level, by prestige rank (stat points; skill points use the base-1 column):

| Rank | Gain per level | 2-point class at 50 | 2-point class at 100 | 3-point class at 50 | 3-point class at 100 | Skill points at 50 | Skill points at 100 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | base | 98 | 198 | 147 | 297 | 49 | 99 |
| 1 | +25% (D315) | 122 | 247 | 183 | 371 | 61 | 123 |
| 2 | +45% (lead default) | 142 | 287 | 213 | 430 | 71 | 143 |
| 3 | +65% (lead default) | 161 | 326 | 242 | 490 | 80 | 163 |
| 4 | +85% (lead default) | 181 | 366 | 271 | 549 | 90 | 183 |
| 5 | +100% (D315) | 196 | 396 | 294 | 594 | 98 | 198 |

Because points reset, a rank 5 player who reaches level 100 holds 396 stat points in a 2-point class, twice the rank 0 total. The progression spec (spec 4) sets how points are spent.

### 10.5 Stash after a reset

- Items stored in the Stash are **never lost** [fixed, D290].
- While the Stash is unbuilt, stored items are **withdraw-only**: the player can take items out but not put more in, until the Stash is rebuilt.
- The free hub stash still works as today.

## 11. Prestige bonuses

### 11.1 Bonus list

Each of the first five prestiges lets the player choose **one** bonus. The same bonus can be chosen more than once, and chosen bonuses stack [fixed, D204]. Bonuses never give FP [fixed, D204].

| Bonus | Per pick | Most picks | Most from prestige |
| --- | --- | --- | --- |
| Character XP | +3% character XP | 5 | +15% [sim] |
| Skill XP | +3% skill XP | 5 | +15% [sim] |
| Material yield | +3% materials found in raids | 5 | +15% [sim] |
| Credits | +3% Credits earned in raids and contracts | 5 | +15% [sim] |
| Combat: damage | +1% damage against mobs | 2 | +2% |
| Combat: health | +1% maximum health | 2 | +2% |

- Values are the owner's smaller set [fixed, D313, Q5 B], and **[sim]** where they add income.
- **Combat cap:** all combat picks together add at most **2%** in total. Combat picks count inside the combined caps (D232 note in D204). Boss damage stays inside the +15% boss cap; regular enemies (mobs and elites) use the +25% cap (D380).
- Material yield adds fractional progress toward one extra unit, so small percentages still pay out over time. It never creates FP.
- Credits bonuses apply to earned Credits only, not to sales, refunds or purchases.
- Prestige bonuses stack with boosters under the booster rules in Bible 14; the simulation checks the total.

### 11.2 Swaps after the fifth prestige

- From the sixth prestige on, the player picks one earlier bonus to remove and one bonus to add.
- The new bonus must differ from the removed one, and the result must respect the combat cap and pick limits.
- The prestige count keeps rising and is shown as a number; no further stacking.

### 11.3 Tags

Bonus definitions follow spec 01 §6.4: an ID, an effect and an optional target query. A bonus applies once per event however many tags match. This spec uses no target queries; every bonus applies to its whole effect.

## 12. UI flow

1. **Entry:** a Prestige panel in the Personal Realm, and a Prestige entry in the Character Menu. It shows the prestige count, current bonuses and the next gate.
2. **Locked state:** shows the level needed and the current level.
3. **Preview:** lists exactly what resets (character level, stat points, passive slots and all Realm upgrades), what stays, the refund in Credits and each material, and the new point gain per level, computed on the server.
4. **Bonus choice:** the six bonuses with their values and caps; unavailable choices say why.
5. **Confirm:** a second confirmation that names the reset. The server rechecks the gate, applies the reset, refund and bonus in one save, and returns the result.
6. **After:** a summary of the refund and the new bonus. The Stash shows a withdraw-only note until rebuilt.
7. Phone and Xbox: large buttons, controller focus on the confirm step, and the reduced-motion setting respected (D262).

## 13. Save changes

Profile v10 stays; new fields are optional, so older profiles load unchanged.

| Field | Contents | Estimate |
| --- | --- | --- |
| `base.realm.paid` | Credits and materials paid per Phase 1 purchase, wing and storage upgrade (spec 02 §11) | about 400 bytes at most |
| `base.realm.themes` | unlocked theme IDs, if not derivable from extractions | about 80 bytes |
| `base.realm.privacy` | visit setting, from Phase 2 | about 20 bytes |
| `prestige` | count, up to 5 bonus IDs, swap count, stat and skill point fractional accumulators | about 120 bytes |
| `base.realm.generator` | materials given today, the day, and extractions counted | about 40 bytes |
| `progress.realmExtracted` | Realms with a successful extraction, for themes, if not already saved | about 60 bytes |

Total new save data is about **720 bytes** at most, well under the 8 KB base block limit in research 10. The lead reviews the save change. Prestige writes the reset, refund, point reset and bonus together, so a disconnect cannot leave half a prestige. Spent stat allocations are stored with the stat points once spending ships (spec 4); they are cleared with the reset.

## 14. Open questions (resolved at sign-off, 2026-12-29)

The owner answered on 2026-12-29, between 6:30 and 6:49 PM AKST: Q1 B, Q2 with the owner's own answer, Q3 B, Q4 B, Q5 B, and Q6 A (approve with these answers). The spec text follows those answers.

**Sign-off record:** the owner approved this spec with these answers (D309 to D313).

### Q1. Should beginner protection and the class-change price use the highest level ever reached?

- A. Yes, both use the highest level ever reached (recommended). Prestige cannot restore protection or cheapen class changes.
- B. Use the current level, as the rules read today. **Chosen.** A prestiged player regains beginner loadout protection at levels 1 to 4; the owner accepted this.
- C. Highest level for protection, current level for the class-change price.

### Q2. Should stat points and opened passive slots survive prestige?

- A. Yes; levelling again grants points only above the previous highest level (recommended). Nothing earned is lost, and points cannot be farmed.
- B. Yes, and levelling again grants points again.
- C. No; stat points and passive slots reset with the level.
- **Owner's own answer (chosen, D310):** stat points and passive slots **reset** with the level on prestige, and each prestige rank, up to the 5th, **raises stat and skill point gain per level**. The size was later set by the owner in D315: +25% at rank 1, rising to +100% at rank 5 (§10.4).

### Q3. What should the starting theme be, and what should a class change reset the theme to?

- A. Lantern's Rest until the first extraction; a class change returns to Lantern's Rest (recommended).
- B. The theme of the player's class genre until the first extraction; a class change switches to the new class genre's theme. **Chosen.**
- C. Lantern's Rest at the start; a class change switches to the new class genre's theme if it is unlocked.

### Q4. Where should the capped resource generator go, and how much should it give?

- A. One generator on a Phase 3 outdoor pad, at most 1 material per successful extraction and 6 per day (recommended). Small, capped, checked by simulation.
- B. One generator beside the cabin in Phase 1, with the same cap. **Chosen.**
- C. Keep generators out until Phase 3 is designed.

### Q5. Should the prestige bonus values be the starting point?

- A. +5% per pick for XP, skill XP, materials and Credits, and +1% per combat pick with a 3% combat total (recommended). Tuned by simulation.
- B. Smaller: +3% per pick, and +1% per combat pick with a 2% combat total. **Chosen.**
- C. Larger: +8% per pick, and +1% per combat pick with a 4% combat total.

### Q6. Sign off the Personal Realm and prestige spec?

- A. Approve with these answers (recommended). **Chosen.**
- B. Approve, with changes noted.
- C. Revise and bring it back.

## 15. Cross-check

| Decision | Where handled |
| --- | --- |
| D182, D192 Phase 1 prices and 285 units | §2 |
| D201 resource generators only | §6 |
| D202 class change resets theme only | §3 |
| D203 one general prestige, gates, decorations and themes stay | §10 |
| D204 bonus choice, stacking, swaps, never FP | §11 |
| D205 theme after first extraction in that Realm | §3; the class genre default is granted without extraction (D311) |
| D206 free theme switching | §3 |
| D207, D220, D291 party visits only once parties ship | §4 |
| D231 storage upgrades need the Stash | §8 |
| D250 Phase 2 wing prices | §7 |
| D253 interior part limit after phone tests | §9 |
| D289 level cap 100 | §10.1 |
| D290 full reset, half refund, Stash withdraw-only | §10 |
| D297 simulation | [sim] marks |
| Quick fix 11 server-validated entry | §5 |
| D309 current level for protection and class-change price | §10.4 |
| D310 stat points and passive slots reset; point gain per rank | §10.2, §10.4 |
| D315 point gain +25% at rank 1 to +100% at rank 5 | §10.4 |
| D311 class genre starting theme | §3 |
| D312 generator beside the cabin in Phase 1 | §6 |
| D313 smaller prestige bonuses | §11 |

No conflict with D1 to D315 was found. Research 10's theme unlock "when the Realm is available" gives way to D205, and its class-change reset gives way to D202. D311 fits D202 (only the theme changes) and D205 (other themes still unlock on first extraction; the class genre theme is a default grant). One accepted side effect: under D309 a prestiged player is protected again at levels 1 to 4.

## 16. Build listings

Each is Size M. The owner approved this split at sign-off.

| # | Listing | Size | Scope | Depends on | Auto-merge |
| --- | --- | --- | --- | --- | --- |
| P1 | Server-validated Realm entry and return | M | §5 server checks, moves and floors. | Sign-off | no (server authority) |
| P2 | Themes: unlock on first extraction, free switching, class genre default and class-change switch | M | §3 rules and saved unlocks. | P1 | no (saves) |
| P3 | Visit permissions | M | §4 Private until parties ship; visitor limits. | P1 | no (permissions) |
| P4 | Prestige core: gates, reset, refund ledger | M | §10.1 to §10.3 and §10.5, level cap 100. | Spec 02 C2 (recorded costs) | no (saves, economy) |
| P5 | Prestige bonuses and knock-on rules | M | §10.4 (current-level protection and price, point reset and per-rank gain) and §11. | P4 | no (economy, combat stats) |
| P6 | Prestige UI flow | M | §12 panel and confirmations. | P5 | yes (UI only) |
| P7 | Phase 2 wings and storage upgrade Stash rule | M | §7 and §8. | Spec 02 C2 | no (prices, economy) |
| P8 | Resource generator | M | §6, beside the cabin in Phase 1. | P1 | no (economy) |

**Held work:** OT-243 (H13: Homestead Isle and plots) was on hold for this spec. Its Size L scope is the old plot design, and P1 to P8 plus the crafting listings cover the approved Personal Realm, so the lead withdraws it as superseded rather than reopening it.

Checks skipped: economy simulation; phone and Xbox playtests.
