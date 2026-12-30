# Rifters spec 04: Progression

**Status:** Draft, awaiting owner sign-off
**Date:** 2026-12-29 · **Checked against:** Game Bible rev 55, decisions D1 to D315
**Scope:** Character level cap 100 and the XP curve above 50, mixed character XP, stat points and the prestige point-gain scaling, skill cap 100 and the skill curve after 50, Combat skill gear gating, Stealth XP, basic hits and class resources, active slots at level 1, Vanish as a skill, prestige bonuses as they touch progression, the post-extraction readout, and the class explanation with skill previews.

*Sources: D38, D39, D42, D60, D64, D90, D142, D169, D170, D171, D174, D175, D190, D196, D198, D199, D200, D203, D204, D208, D243, D266, D267, D289, D297, D302, D309, D310, D313, D314, D315; quick fixes 2, 4 and 5; [spec 03](03-personal-realm-and-prestige.md) (approved); [research 08](../research/08-progression-levels-and-skills.md); [research 22](../research/22-universal-tag-registry.md); [research 23](../research/23-codex-bestiary-glossary-lore.md); [research 24](../research/24-owner-decisions-consistency-check.md).*

## Reading guide

- **What changes for players:** levels go to 100 with the prestige update, character XP rewards both loot and raid actions, skills go to 100, Combat skill decides which gear can be wielded, and a readout after extraction shows what the raid earned.
- **Numbers:** every amount below is a proposal unless marked **[fixed]**. Amounts marked **[sim]** must be checked by the economy simulation or a pacing simulation before release (D297).
- **Lead proposal** marks a rule no decision settles. Each one is either confirmed by an open question in [§14](#14-open-questions) or can be changed by the owner at sign-off.
- Nothing here is built, and no listing is posted, before owner sign-off.

## 0. How to read this spec

- **[fixed]** marks a rule that comes straight from an owner decision. Everything else becomes binding at sign-off.
- Code paths are relative to `games/extract/`. `shared/` means `shared/src/shared/`.
- No asset IDs are introduced. Icons and preview animations use existing icons or art chosen later by the lead.

## 1. Goals and scope

**In scope:** the items in the scope line above.

**Out of scope:** prestige gates, reset and refund (spec 03, approved), gear drops and conversion (spec 5), damage caps and beginner protection rules (spec 6), codex entries (spec 9), and control bindings (spec 10). The post-extraction readout is specified here, as the task prefers, rather than in spec 9.

## 2. Character level cap 100

- The character level cap **rises from 50 to 100 with the prestige update** [fixed, D289]. Until then the live cap stays 50 (D60).
- The XP curve stays D38: XP to go from level n to n+1 is `round(80 × n^1.2)`. It is extended unchanged to 100.

| Level | Cumulative XP | Steady days (4,800 XP/day) | Casual days (2,400 XP/day) |
| --- | --- | --- | --- |
| 5 | 985 | 0.2 | 0.4 |
| 15 | 13,041 | 2.7 | 5.4 |
| 35 | 87,866 | 18.3 | 36.6 |
| 50 | 194,435 | 40.5 | 81.0 |
| 60 | 291,465 | 60.7 | 121.4 |
| 70 | 410,223 | 85.5 | 170.9 |
| 85 | 630,583 | 131.4 | 262.7 |
| 100 | 903,381 | 188.2 | 376.4 |

- **Levels 51 to 100 without higher-tier maps:** region tiers 8 to 11 have no maps. Levels above 50 are earned in the existing regions, which keep paying full rewards on the highest live tier (D142) [fixed, D289 design note]. No new places are added.
- XP above the cap stays banked on the profile, as today, and counts when the cap rises.
- Prestige gates at 15, 35, 50, 70 and 100 (D203) are reachable on this curve.
- Concern: at the steady rate, level 100 takes about 188 days before prestige bonuses. That is long, but prestige is optional (spec 03 §10.1), and the +3% XP picks (D313) shorten later runs only slightly. Pacing is **[sim]**.

## 3. Mixed character XP

Character XP comes from a **mix of loot value and raid actions**, replacing XP equal to extracted value [fixed, D200]. XP is paid once, on successful extraction. Death, disconnect and leaving mid-raid give no character XP, keeping extraction risk (D169).

Proposed mix, from research 08 §3, tuned so a steady successful raid still gives about **1,280 XP** **[sim]**:

| Source | Award | Steady successful raid |
| --- | --- | --- |
| Extracted loot value | 60% of the value of loot found in the raid | about 768 |
| Extraction | 200, only if the player completed at least one search or eligible action | 200 |
| Searching | 12 per unique completed search, at most 20 searches | about 168 |
| Fighting or sneaking | 24 per credited kill, ambush or pack slipped past; each enemy counts once; at most 10 combined | about 144 |
| **Total** | | **about 1,280** |

- Count only loot found during the raid. Camp Kit items are worth 0 (D89). Items brought from the stash, premium items and refunds do not count.
- The reward taper and the genre multiplier (D41, D59) apply to the whole raid amount under their existing rules. The highest live tier pays full rewards (D142).
- Prestige character XP bonuses add +3% per pick, up to +15% (D313), after the other multipliers.
- Non-raid XP (contracts 100, first extraction per region 300, crafts and builds 10) stays planned and inside the weekly 25% limit (research 08). It is not part of this build.
- Each source is written by the server into the raid result, for the readout (§12).

## 4. Stat points and prestige point-gain scaling

- D39 stays: 2 or 3 stat points per level by class, 1 free and the rest placed by class weights. Rating is `10 × p / (p + 15)`. Points are saved and spent in the hub, one at a time, with a server check (research 08 §5).
- Existing characters receive the points their current level has earned on first load after the change.
- Combined caps stay: damage +15% (+25% against mobs, D232), health +15, stamina +25%, search time −25%, cooldowns −20%.

**Prestige [fixed, owner decision D310]:** stat points and opened passive slots reset with the level, and each prestige rank, up to the 5th, raises stat and skill point gain per level. Both rules are the owner's own decision, not lead defaults. The size is an owner decision [fixed, D315]: **+25% at rank 1** and **+100% at rank 5**. *Lead default:* **+45% at rank 2, +65% at rank 3 and +85% at rank 4**. This replaces the earlier +10% per rank lead default. The owner's reason: a big long-term incentive, and high-prestige players act as visible aspiration for others. Existing stat caps and power caps stay unchanged. Fractional points accumulate, so totals are deterministic. Skill points are the Rift Shards earned per level (D42).

| Rank | Gain per level | 2-point class, total at 100 | 3-point class, total at 100 | Skill points at 100 |
| --- | --- | --- | --- | --- |
| 0 | base | 198 | 297 | 99 |
| 1 | +25% (D315) | 247 | 371 | 123 |
| 2 | +45% (lead default) | 287 | 430 | 143 |
| 3 | +65% (lead default) | 326 | 490 | 163 |
| 4 | +85% (lead default) | 366 | 549 | 183 |
| 5 | +100% (D315) | 396 | 594 | 198 |

- Passive slots reopen at current levels 5, 15, 25 and 35 (D175). Passives stay owned and are unequipped while their slot is closed.
- More points reach the same caps sooner and never raise them.
- **Risk:** prestiged players reach the existing stat caps much faster. At rank 5 a player earns twice the points per level, so a rank 5 player reaches at level 100 what a rank 0 player of a 2-point class would need about twice the levels for, and the combined caps (damage, health, stamina, search time, cooldowns) bind earlier in the climb. The caps still hold, so the gap between a capped rank 5 player and a capped rank 0 player stays bounded, but the climb to the caps is much shorter. How early each cap is reached is **[sim]**.
- **Visible prestige rank marker (lead default):** show the prestige rank as a small badge on the nameplate and in the hub player list, plus an optional cosmetic (for example a rank-colored nameplate trim), so other players can see the rank and high-prestige players work as visible aspiration. It is cosmetic only, gives no power, and uses no invented asset IDs. See Q7.

## 5. Skills: cap 100 and the curve

- All six skills (`combat`, `salvaging`, `foraging`, `smithing`, `alchemy`, `stealth`) have cap **100** [fixed, D196]. Epic stays at 60 and Legendary at 85 (D174).
- The curve **stays as it is through level 50** and **flattens only after level 50** [fixed, D198]. Through 50, the cost from L to L+1 stays `floor((L + 300 × 2^(L/7)) / 4)`.
- **After 50 (lead proposal):** the cost from L to L+1, for L ≥ 50, is **9,612 + 20 × (L − 50)**, where 9,612 is the cost from 49 to 50. The curve continues without a jump and then rises slowly. **[sim]** for pacing.

| Skill level | Cumulative XP, unchanged extension | Proposed cumulative XP | Days at 900 XP/day (proposed) |
| --- | --- | --- | --- |
| 15 | 2,406 | 2,406 | 2.7 |
| 35 | 22,394 | 22,394 | 24.9 |
| 50 | 101,314 | 101,314 | 112.6 |
| 60 | 273,718 | 198,334 | 220.4 |
| 85 | 3,258,562 | 449,634 | 499.6 |
| 100 | 14,391,123 | 606,414 | 673.8 |

- Saved skill XP needs no conversion, because nothing changes through 50 and no player can be above 50 today.
- Skill XP is saved when earned and is not lost on death. Prestige keeps skills and skill XP (spec 03 §10.2). Prestige skill XP bonuses add +3% per pick, up to +15% (D313).
- Concern: even flattened, Legendary at 85 takes about 500 days of one skill at 900 XP a day. Research 08 expected skills to take weeks, not years. See Q2.

### 5.1 Skill XP awards (research 08 §6, proposals)

| Skill | Award |
| --- | --- |
| Combat | 30 XP per credited mob kill; 75 XP for taking part in a boss defeat, once per raid |
| Salvaging | 18 XP per completed ordinary search; 8 XP per found item dismantled |
| Foraging | 30 XP per natural gathering spot searched; 10 XP per extracted unit of Lumber, Stone, Leather, Chemicals or Moonleaf Resin, at most 80 per raid |
| Smithing | 60 / 80 / 100 / 130 / 160 XP for crafting Common to Legendary; 40 per upgrade; 20 per repair |
| Alchemy | 30 / 40 / 50 / 70 / 90 XP for brewing Common to Legendary |
| Stealth | §7 |

Awards are server-side and at most 200 XP each. No skill XP for hub exchanges or for dismantling items the player crafted, brewed or bought.

## 6. Combat skill gates gear

- **Combat skill limits which gear a player can wield**, up to Legendary at 85 [fixed, D199].

| Rarity | Combat skill needed |
| --- | --- |
| Common | 1 |
| Uncommon | 15 |
| Rare | 35 |
| Epic | 60 |
| Legendary | 85 |

- Gear already owned and wielded before this ships stays wieldable (D302). The gate applies to equipping from then on.
- A blocked item shows the Combat level needed, in text, not by color alone.
- Smithing and Alchemy keep the same ladder for crafting and brewing (D174).

## 7. Stealth XP (quick fix 5)

D170 defines Stealth XP, but no award exists in code.

- **6 XP** per crouched search completed while unseen.
- **12 XP** per ambush, or per pack slipped past, once per enemy or pack.
- Server-side only. Existing Stealth unlocks at 10, 20, 30, 40 and 50 stay; above 50, rewards are cosmetic (research 08).
- Stealth stays optional for every class (D170).

## 8. Basic hits build class resources (quick fix 4)

D171 says hitting enemies builds class resources, but pools gain only from skill strikes and dodges.

- A basic hit that damages an enemy adds class resource on the server.
- **Build & Spend** classes (Knight, Sexton, Scrapper, Drover): **4** per basic hit, one third of the 12 per skill hit (lead proposal).
- **Charges** classes: basic hits add progress toward the next charge; **3** basic hits restore 1 charge (lead proposal).
- **Steady Regen** classes keep regenerating and gain nothing from hits, as today.
- Resource gain modifiers apply, inside the existing +25% gain cap. Basic hits on nothing, on allies or on already dead enemies give nothing.

## 9. Active slots at level 1 (quick fix 2)

- All four active slots are open at level 1 [fixed, D175]: slots 1 to 3 hold the class's signature skills, and slot 4 is the Movement slot with Dodge as the default.
- `ClassKits.SlotLevels` is `{ 1, 5, 15, 25 }` today and becomes `{ 1, 1, 1, 1 }`. Passive slots stay at 5, 15, 25 and 35.

## 10. Vanish as a replaceable skill (D243)

- Vanish becomes a **replaceable skill** that takes a skill slot, instead of a separate control [fixed, D243].
- **Lead proposal:** Vanish can be placed in active slots 1 to 3 in place of a signature skill. It is not a Movement skill, so it does not go in slot 4. Its cooldown and stealth rules stay as they are.
- A player who never swaps keeps Vanish where the lead places it by default: see Q4.
- The old Vanish control is removed only after the slot version ships, so no player loses Vanish mid-update.

## 11. Prestige bonuses that touch progression

From spec 03 §11 (D313): character XP and skill XP bonuses are +3% per pick, up to +15%. They apply to the amounts in §3 and §5 and are shown as their own line in the readout. Combat picks stay inside the combined caps.

## 12. Post-extraction readout (D208)

After extraction, a readout shows **XP by source and amount, extracted loot, quest progress, and FP and skill gains** [fixed, D208].

1. **Source of truth:** the server writes a raid result when the raid ends: outcome, XP per source (§3), prestige bonus XP, extracted items with values, quest and contract progress, FP by faction, and skill XP by skill with level-ups. The client reads only that saved result. Teleport data is never trusted for value.
2. **Order on screen:** outcome; character XP total with one line per source; level progress; extracted loot; quest progress; FP; skill gains.
3. **Failure:** on death or disconnect the readout shows what was lost and any skill XP kept, with no character XP.
4. **Missing result:** if the result is not saved yet, the readout waits briefly, then shows "Results unavailable" and never invents values.
5. The last result stays viewable from the Character Menu until the next raid ends.
6. Phone and Xbox: one scrolling column, large text sizes respected, reduced motion respected (D262).
7. Save: the last result is about 600 bytes and replaces the previous one.

Codex unlocks from the same raid are shown by the codex (spec 9), not repeated here.

## 13. Class explanation and skill previews

- The class pick explains each class by **plain role and skills, with stats hidden by default**. A **toggle shows advanced stat summaries** [fixed, D266]. The toggle state is remembered per player.
- Inspecting or hovering a skill shows a **looping preview animation** in the style of Warframe [fixed, D267]. Previews arrive with finished skill animations; until then a **text-and-icon fallback** shows the skill's description, cooldown and icon (*lead interpretation*, D267).
- On phone, tap to inspect; on Xbox, focus shows the preview. No asset IDs are added here.

## 14. Open questions

The spec text follows option A in each case.

### Q1. Should the mixed XP amounts in §3 be the starting point?

- A. Yes: 60% of loot value, 200 for extraction, 12 per search, 24 per fight or sneak, about 1,280 XP per steady raid (recommended). Keeps today's pace; tuned by simulation.
- B. Weight actions more: 40% of loot value, with larger search and fight awards.
- C. Weight loot more: 80% of loot value, with smaller action awards.

### Q2. How should the skill curve flatten after level 50?

- A. Cost from L to L+1 is 9,612 + 20 × (L − 50) (recommended). No jump at 50; Legendary at 85 is about 450,000 XP.
- B. Flat cost of 9,612 per level after 50. Legendary at 85 is about 438,000 XP.
- C. Keep rising, but at half the old growth. Legendary stays far slower.

### Q3. How much class resource should a basic hit give?

- A. 4 per basic hit for Build & Spend; 3 basic hits per charge for Charges (recommended). Rewards basics without replacing skills.
- B. 6 per basic hit; 2 basic hits per charge.
- C. 2 per basic hit; 4 basic hits per charge.

### Q4. Where does Vanish sit by default?

- A. In slot 3, replacing the third signature skill, and swappable back (recommended). Vanish works from the start for players who use it.
- B. Not equipped by default; players add it from the skill list.
- C. In slot 1, replacing the first signature skill.

### Q5. Should the Combat gear gate apply to gear players already wield?

- A. No; already wielded gear stays wieldable, and the gate applies to new equips (recommended). Matches D302.
- B. Yes; gear above the Combat level is unequipped on the next hub visit.

### Q7. Should prestige rank be visible to other players?

- A. Yes: a small nameplate badge showing the rank, plus an optional cosmetic trim (recommended, lead default). Makes high-prestige players visible aspiration, with no power.
- B. Badge only, no extra cosmetic.
- C. No visible marker; rank shows only on the player's own Character Menu.

### Q6. Sign off the progression spec?

- A. Approve with these answers (recommended).
- B. Approve, with changes noted.
- C. Revise and bring it back.

## 15. Cross-check

| Decision | Where handled |
| --- | --- |
| D38 XP curve | §2 |
| D39 stat points | §4 |
| D42 Rift Shards per level | §4 |
| D142 full rewards on highest live tier | §2, §3 |
| D170 Stealth | §7 |
| D171 class resources | §8 |
| D174 Epic 60, Legendary 85 | §5, §6 |
| D175 slots at level 1 | §9 |
| D196 skill cap 100 | §5 |
| D198 curve flattens only after 50 | §5 |
| D199 Combat gates gear | §6 |
| D200 mixed character XP | §3 |
| D208 readout from server results | §12 |
| D243 Vanish slot | §10 |
| D266, D267 class explanation and previews | §13 |
| D289 level cap 100 | §2 |
| D302 converted gear stays wieldable | §6 |
| D310 prestige point reset and scaling | §4 |
| D315 point gain +25% at rank 1 to +100% at rank 5 | §4 |
| D313 prestige bonuses | §11 |

No conflict with D1 to D315 was found. Research 08's skill curve, which flattened after 35, gives way to D198. Its proposal to remove Combat gear requirements gives way to D199. Its base tier 5 prestige gives way to D203.

## 16. Proposed listings (not posted)

Each is Size M. None is posted before owner sign-off.

| # | Listing | Size | Scope | Depends on | Auto-merge |
| --- | --- | --- | --- | --- | --- |
| G1 | Level cap 100 with the prestige update | M | §2 curve extension and banked XP. | Spec 03 P4 | no (saves) |
| G2 | Mixed character XP | M | §3 sources and server result lines. | G1 | no (economy) |
| G3 | Stat points saved and spent, prestige point scaling | M | §4. | Spec 03 P5 | no (saves, combat stats) |
| G4 | Skill cap 100 and curve after 50 | M | §5. | Sign-off | no (saves) |
| G5 | Combat skill gear gate | M | §6. | G4 | no (gear) |
| G6 | Stealth XP and skill awards | M | §5.1 and §7. | G4 | no (economy) |
| G7 | Basic hits build class resources | M | §8. | Sign-off | yes |
| G8 | Active slots at level 1 and Vanish slot | M | §9 and §10. | Sign-off | no (controls) |
| G9 | Post-extraction readout | M | §12. | G2 | yes (UI only) |
| G10 | Class explanation toggle and skill preview fallback | M | §13. | Sign-off | yes (UI only) |

Checks skipped: economy and pacing simulation; phone and Xbox playtests.
