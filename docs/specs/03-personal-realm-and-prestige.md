# Rifters spec 03: Personal Realm and prestige

**Status:** Draft, awaiting owner sign-off
**Date:** 2026-12-29 · **Checked against:** Game Bible rev 54, decisions D1 to D308
**Scope:** Personal Realm Phase 1 and Phase 2 stations, themes, visits, server-validated entry, capped resource generators, the class-change theme reset, storage upgrades, the interior part limit, and the one general prestige: gates, reset, refund, bonuses, UI and saves.

*Sources: D39, D43, D90, D103, D167, D175, D179, D182, D183, D190, D197, D201 to D207, D220, D231, D250, D253, D289, D290, D291, D297, D304, D305; quick fix 11 (server-validated Realm entry); [spec 02](02-crafting-and-materials.md) (approved); [spec 01](01-tag-registry.md) §6.4; [research 10](../research/10-personal-realm-housing-decoration.md); [research 08](../research/08-progression-levels-and-skills.md); [research 22](../research/22-universal-tag-registry.md); [research 23](../research/23-codex-bestiary-glossary-lore.md); [research 24](../research/24-owner-decisions-consistency-check.md).*

## Reading guide

- **What changes for players:** the Personal Realm gets its stations, themes, visits and capped resource generators. Later, one general prestige lets a player reset their character level and Realm upgrades for a lasting bonus.
- **Numbers:** every amount below is a proposal unless marked **[fixed]**. Amounts marked **[sim]** must be checked by the economy simulation before release (D297).
- **Lead proposal** marks a rule no decision settles. Each one is either confirmed by an open question in [§14](#14-open-questions) or can be changed by the owner at sign-off.
- Nothing here is built, and no listing is posted, before owner sign-off.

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
2. **Starting theme (lead proposal):** until the first extraction, the Realm shows the Lantern's Rest theme (`horror`). If Lantern's Rest is unavailable, it shows another released Realm's theme.
3. Switching among unlocked themes, and choosing a preset color, is **free** [fixed, D206]. Switches are visual only; prices never change with the theme.
4. The server derives unlocks from saved extractions and release state, and rejects a locked theme.
5. **Class change resets the theme only** [fixed, D202]. The theme returns to the starting theme; unlocked themes, builds, stations, pedestals, decorations and stored items all stay. The rest of D43 and D103 stays: once every 30 days, 500 × level Credits capped at 25,000, first change free within 7 days.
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
- **Placement (lead proposal):** one resource generator on an outdoor pad, arriving with Phase 3 utility pads (D179). It is a Personal Realm upgrade, so prestige resets it (§10).
- **Output (lead proposal) [sim]:** it runs only on fuel from successful extractions, up to an 8-hour bank, as the old design did. It gives at most **1 material per successful extraction**, at most **6 per day**, drawn from the owner Realm's common materials. It replaces nothing and adds a small amount, so the simulation checks it (D297).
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
- Prestige is optional and never required for content.
- **Levels 51 to 100 (lead proposal):** with D289 the cap is 100 regardless of region tiers. Higher levels are earned in the existing regions, which keep paying full rewards on the highest live tier (D142). The progression spec (spec 4) sets the XP mix; this spec only needs the gates reachable.

### 10.2 What resets and what stays

| Resets | Stays |
| --- | --- |
| Character level and character XP, back to level 1 with 0 XP | Skills and skill XP |
| All Personal Realm upgrades: Stash, Craft station, Pocket Clearing tiers 2 and 3, six pedestals, Phase 2 wings, storage upgrades, resource generator [fixed, D290] | Class tree unlocks, Rift Shards and spent ranks |
| | Region unlocks and quest progress |
| | Faction FP and ranks |
| | Decorations owned and placed, themes unlocked and the chosen theme [fixed, D203] |
| | Gear, inventory, Credits, and Stash contents |
| | Stat points already earned, and passive slots already opened (lead proposal, §10.4) |
| | Prestige count and chosen bonuses |

The free tier 1 clearing, cabin, Rift Anchor and return rift stay.

### 10.3 Refund math

- Each reset upgrade refunds **half of what was actually paid** for it [fixed, D290], from the recorded costs (spec 02 §4 and §11).
- **Rounding:** half, rounded **down**, separately for Credits and for each material.
- Example, full Phase 1: 30,750 Credits refunds **15,375**. 136 Lumber refunds 68, 118 Stone refunds 59, 14 Scrap Metal refunds 7, 12 Precious Metal refunds 6, 5 Mechanical Parts refunds 2.
- A build bought before costs were recorded uses the cost in force when it was bought: the old Scrap Metal cost for builds bought before spec 02, otherwise the spec 02 cost.
- Refunded materials go to the materials tab. If it is full, they go to preserved overflow.
- Refunds are paid once per prestige, in the same save as the reset.

### 10.4 Knock-on rules (lead proposals)

D290 asks the spec to settle these.

| Topic | Lead proposal | Why |
| --- | --- | --- |
| Beginner protection (D190) | Judged by the **highest character level ever reached**. A player who has reached level 5 never gets loadout protection back through prestige. | Otherwise every prestige would restore protection for levels 1 to 4. |
| Class-change price (D103) | **500 × highest character level ever reached**, capped at 25,000. | Otherwise prestige would make class changes cheaper. |
| Stat points (D39) | Kept. Levelling again grants stat points only for levels **above the highest level reached before**. | Points are not lost, and repeated prestiges cannot farm points. |
| Passive slots (D175) | Slots already opened stay open, judged by highest level reached. | A reset level should not unequip passives. |
| Skills and trees | Kept. | D203 resets character level and Realm upgrades only. |
| Region unlocks | Kept. | Unlocks come from questlines (D167), not level. |
| Level-based titles | Kept. | Cosmetic. |

### 10.5 Stash after a reset

- Items stored in the Stash are **never lost** [fixed, D290].
- While the Stash is unbuilt, stored items are **withdraw-only**: the player can take items out but not put more in, until the Stash is rebuilt.
- The free hub stash still works as today.

## 11. Prestige bonuses

### 11.1 Bonus list

Each of the first five prestiges lets the player choose **one** bonus. The same bonus can be chosen more than once, and chosen bonuses stack [fixed, D204]. Bonuses never give FP [fixed, D204].

| Bonus | Per pick | Most picks | Most from prestige |
| --- | --- | --- | --- |
| Character XP | +5% character XP | 5 | +25% [sim] |
| Skill XP | +5% skill XP | 5 | +25% [sim] |
| Material yield | +5% materials found in raids | 5 | +25% [sim] |
| Credits | +5% Credits earned in raids and contracts | 5 | +25% [sim] |
| Combat: damage | +1% damage against mobs | 3 | +3% |
| Combat: health | +1% maximum health | 3 | +3% |

- All values are proposals and **[sim]** where they add income.
- **Combat cap:** all combat picks together add at most **3%** in total. Combat picks count inside the combined caps (D232 note in D204). Boss damage stays inside the +15% boss cap.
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
3. **Preview:** lists exactly what resets, what stays, and the refund in Credits and each material, computed on the server.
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
| `prestige` | count, up to 5 bonus IDs, highest level reached, swap count | about 120 bytes |
| `progress.realmExtracted` | Realms with a successful extraction, for themes, if not already saved | about 60 bytes |

Total new save data is about **700 bytes** at most, well under the 8 KB base block limit in research 10. The lead reviews the save change. Prestige writes the reset, refund and bonus together, so a disconnect cannot leave half a prestige.

## 14. Open questions

The spec text follows option A in each case.

### Q1. Should beginner protection and the class-change price use the highest level ever reached?

- A. Yes, both use the highest level ever reached (recommended). Prestige cannot restore protection or cheapen class changes.
- B. Use the current level, as the rules read today.
- C. Highest level for protection, current level for the class-change price.

### Q2. Should stat points and opened passive slots survive prestige?

- A. Yes; levelling again grants points only above the previous highest level (recommended). Nothing earned is lost, and points cannot be farmed.
- B. Yes, and levelling again grants points again.
- C. No; stat points and passive slots reset with the level.

### Q3. What should the starting theme be, and what should a class change reset the theme to?

- A. Lantern's Rest until the first extraction; a class change returns to Lantern's Rest (recommended).
- B. The theme of the player's class genre until the first extraction; a class change switches to the new class genre's theme.
- C. Lantern's Rest at the start; a class change switches to the new class genre's theme if it is unlocked.

### Q4. Where should the capped resource generator go, and how much should it give?

- A. One generator on a Phase 3 outdoor pad, at most 1 material per successful extraction and 6 per day (recommended). Small, capped, checked by simulation.
- B. One generator beside the cabin in Phase 1, with the same cap.
- C. Keep generators out until Phase 3 is designed.

### Q5. Should the prestige bonus values be the starting point?

- A. +5% per pick for XP, skill XP, materials and Credits, and +1% per combat pick with a 3% combat total (recommended). Tuned by simulation.
- B. Smaller: +3% per pick, and +1% per combat pick with a 2% combat total.
- C. Larger: +8% per pick, and +1% per combat pick with a 4% combat total.

### Q6. Sign off the Personal Realm and prestige spec?

- A. Approve with these answers (recommended).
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
| D205 theme after first extraction | §3 |
| D206 free theme switching | §3 |
| D207, D220, D291 party visits only once parties ship | §4 |
| D231 storage upgrades need the Stash | §8 |
| D250 Phase 2 wing prices | §7 |
| D253 interior part limit after phone tests | §9 |
| D289 level cap 100 | §10.1 |
| D290 full reset, half refund, Stash withdraw-only | §10 |
| D297 simulation | [sim] marks |
| Quick fix 11 server-validated entry | §5 |

No conflict with D1 to D308 was found. Research 10's theme unlock "when the Realm is available" gives way to D205, and its class-change reset gives way to D202.

## 16. Proposed listings (not posted)

Each is Size M. None is posted before owner sign-off.

| # | Listing | Size | Scope | Depends on | Auto-merge |
| --- | --- | --- | --- | --- | --- |
| P1 | Server-validated Realm entry and return | M | §5 server checks, moves and floors. | Sign-off | no (server authority) |
| P2 | Themes: unlock on first extraction, free switching, class-change reset | M | §3 rules and saved unlocks. | P1 | no (saves) |
| P3 | Visit permissions | M | §4 Private until parties ship; visitor limits. | P1 | no (permissions) |
| P4 | Prestige core: gates, reset, refund ledger | M | §10.1 to §10.3 and §10.5, level cap 100. | Spec 02 C2 (recorded costs) | no (saves, economy) |
| P5 | Prestige bonuses and knock-on rules | M | §10.4 and §11. | P4 | no (economy, combat stats) |
| P6 | Prestige UI flow | M | §12 panel and confirmations. | P5 | yes (UI only) |
| P7 | Phase 2 wings and storage upgrade Stash rule | M | §7 and §8. | Spec 02 C2 | no (prices, economy) |
| P8 | Resource generator | M | §6, Phase 3. | P4 | no (economy) |

**Unblocks:** OT-243 (H13: Homestead Isle and plots), which is on hold and gets amended from the old plot design to D179 and this spec once it is signed off. Specs 1 and 2 are already approved, so spec 3 sign-off is the last gate for OT-243. No other held listing waits on this spec.

Checks skipped: economy simulation; phone and Xbox playtests.
