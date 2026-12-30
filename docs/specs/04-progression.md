# Rifters spec 04: Progression

**Status:** Approved by owner 2026-12-29
**Approved:** 2026-12-29, 7:21 PM AKST, with the answers to Q1 to Q7 below (spec 4 sign-off card). Build listings follow the split in §16.
**Date:** 2026-12-29 · **Checked against:** Game Bible rev 56, decisions D1 to D327
**Scope:** Character level cap 100 and the XP curve above 50, mixed character XP, stat points and the prestige point-gain scaling, skill cap 100 and the smooth skill curve, Combat skill gear gating, Stealth XP, basic hits and class resources, active slots at level 1, Vanish as a skill, prestige bonuses as they touch progression, the post-extraction readout, and the class explanation with skill previews.

*Sources: D38, D39, D42, D60, D64, D90, D142, D169, D170, D171, D174, D175, D190, D196, D198, D199, D200, D203, D204, D208, D243, D266, D267, D289, D297, D302, D309, D310, D313, D314, D315; quick fixes 2, 4 and 5; [spec 03](03-personal-realm-and-prestige.md) (approved); [research 08](../research/08-progression-levels-and-skills.md); [research 22](../research/22-universal-tag-registry.md); [research 23](../research/23-codex-bestiary-glossary-lore.md); [research 24](../research/24-owner-decisions-consistency-check.md).*

## Reading guide

- **What changes for players:** levels go to 100 with the prestige update, character XP rewards both loot and raid actions, skills go to 100, Combat skill decides which gear can be wielded, and a readout after extraction shows what the raid earned.
- **Numbers:** every amount below is a proposal unless marked **[fixed]**. Amounts marked **[sim]** must be checked by the economy simulation or a pacing simulation before release (D297).
- **Lead proposal** or **lead default** marks a rule no decision settles. The owner can still change it.
- The owner signed off on 2026-12-29 at 7:21 PM AKST. The seven questions in [§14](#14-open-questions) were answered at sign-off.

## 0. How to read this spec

- **[fixed]** marks a rule that comes straight from an owner decision. Everything else became binding at sign-off.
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
- **Future higher-tier regions [fixed, D323, owner, 7:28 PM AKST]:** later regions will have **higher spawn level caps and higher-tier loot, materials, gear and enemies**. **Region tier** is an extra layer of level scaling on top of character and enemy level. **Late-game regions should be almost impossible to delve without a few prestige ranks.** Spec 5 defines the region tiers and how loot, materials, gear and enemies scale per tier. Region tier is shown as a **soft warning with a recommended level and prestige rank, with no hard locks** [fixed, D324]. In **mixed squads, enemies are fixed by region tier, with no squad scaling** [fixed, D325], except boss, quest boss and region boss health, which gains +10% per extra squad member [fixed, D381].
- XP above the cap stays banked on the profile, as today, and counts when the cap rises.
- Prestige gates at 15, 35, 50, 70 and 100 (D203) are reachable on this curve.
- Concern: at the steady rate, level 100 takes about 188 days before prestige bonuses. That is long, but prestige is optional (spec 03 §10.1), and the +3% XP picks (D313) shorten later runs only slightly. Pacing is **[sim]**.
- **Upper bounds (D323):** the day estimates in this table, and the mixed XP amounts in §3, assume the **current regions**. Future higher-tier regions should pay more XP, materials and loot, so these estimates are **upper bounds** on the time needed once those regions exist. How much faster later regions pay is set with spec 5 and checked by simulation.

## 3. Mixed character XP

Character XP comes from a **mix of loot value and raid actions**, replacing XP equal to extracted value [fixed, D200]. XP is paid once, on successful extraction. Death, disconnect and leaving mid-raid give no character XP, keeping extraction risk (D169).

Mix, tuned so a steady successful raid still gives about **1,280 XP** **[sim]**. The owner chose to **weight raid actions more than loot value** [fixed, D316, Q1 B]: loot value gives about 40% of the raid XP and actions about 60%.

| Source | Award | Steady successful raid | Share |
| --- | --- | --- | --- |
| Extracted loot value | 40% of the value of loot found in the raid | about 512 | 40% |
| Extraction | 300, only if the player completed at least one search or eligible action | 300 | 23% |
| Searching | 18 per unique completed search, at most 20 searches | about 252 (14 searches) | 20% |
| Fighting or sneaking | 36 per credited kill, ambush or pack slipped past; each enemy counts once; at most 10 combined | about 216 (6 credited) | 17% |
| **Actions subtotal** | | **about 768** | **60%** |
| **Total** | | **about 1,280** | 100% |

- The earlier draft gave loot 60% of its value (about 768) and actions about 512 (extraction 200, 12 per search, 24 per fight or sneak). The signed-off mix swaps those shares: loot drops to about 512 and actions rise to about 768, with each action award 1.5 times the draft.
- Because the total per steady raid stays about 1,280, the curve-time math in §2 is unchanged: about 4,800 XP a day steady (3.75 raids) and 2,400 casual, so level 50 is about 40.5 steady days and level 100 about 188.2.
- A raid with no actions earns only its loot share, so extracting with loot but without searching, fighting or sneaking pays less than before. A raid rich in actions but light on loot pays more. The extraction award still needs at least one search or eligible action, so idling to extraction earns nothing from it.

- Count only loot found during the raid. Camp Kit items are worth 0 (D89). Items brought from the stash, premium items and refunds do not count.
- The reward taper and the genre multiplier (D41, D59) apply to the whole raid amount under their existing rules. The highest live tier pays full rewards (D142).
- Prestige character XP bonuses add +3% per pick, up to +15% (D313), after the other multipliers.
- Non-raid XP (contracts 100, first extraction per region 300, crafts and builds 10) stays planned and inside the weekly 25% limit (research 08). It is not part of this build.
- Each source is written by the server into the raid result, for the readout (§12).

## 4. Stat points and prestige point-gain scaling

- D39 stays: 2 or 3 stat points per level by class, 1 free and the rest placed by class weights. Rating is `10 × p / (p + 15)`. Points are saved and spent in the hub, one at a time, with a server check (research 08 §5).
- Existing characters receive the points their current level has earned on first load after the change.
- Combined caps stay: damage +15% against bosses (+25% against mobs and elites, D232 confirmed by D380), health +15, stamina +25%, search time −25%, cooldowns −20%.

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
- **Visible prestige rank marker [fixed, D322, Q7 A]:** show the prestige rank as a small badge on the nameplate, plus an optional cosmetic trim (for example a rank-colored nameplate trim), so other players can see the rank and high-prestige players work as visible aspiration. The hub player list may show the same badge. It is cosmetic only, gives no power, and uses no invented asset IDs.

## 5. Skills: cap 100 and the curve

- All six skills (`combat`, `salvaging`, `foraging`, `smithing`, `alchemy`, `stealth`) have cap **100** [fixed, D196]. Epic stays at 60 and Legendary at 85 (D174).
- All six skills share **one smooth curve across all skill levels**, and the cost per level **never decreases** [*lead default, D343, replacing D336*]. The cost from L to L+1 is **`floor(159.33 × 1.0475^(L − 1))`**, a gently rising cost of about 4.75% per level. The first step, 1 to 2, costs 159; 49 to 50 costs 1,478; 50 to 51 costs 1,548; 84 to 85 costs 7,500; 99 to 100 costs 15,045. **[sim]** for pacing.
- **Why the curve changed below 50:** D198 said the curve stays as it is through level 50 and flattens only after 50, and D335 recorded "levels 1 to 50 stay unchanged". Keeping the old curve through 50 made the cost drop from 9,612 (49 to 50) to 286 (50 to 51) under D336, a cliff. The owner's own words were "flatten the curve", with the targets in D335. One smooth curve removes the cliff. This changes levels below 50, so saved skill XP is converted (below).
- **Targets [fixed, D335, owner 7:42 PM AKST]: flattened.** Before any region tier bonus, **Combat 85 takes about 180 steady days** and **Combat 100 about 365 steady days**, at about 900 skill XP per steady day. The early gear gates stay sensible: Combat 15 (Uncommon) in a few days, Combat 35 (Rare) within about a month.

| Skill level | Cumulative XP, old curve and D336 (replaced) | Cumulative XP, smooth curve (D343) | Steady days at 900 XP/day | Casual days at 450 XP/day |
| --- | --- | --- | --- | --- |
| 15 | 2,406 | 3,061 | 3.4 | 6.8 |
| 35 | 22,394 | 12,879 | 14.3 | 28.6 |
| 50 | 101,314 | 29,217 | 32.5 | 64.9 |
| 60 | 105,639 | 48,460 | 53.8 | 107.7 |
| 85 | 161,978 | 162,007 | 180.0 | 360.0 |
| 100 | 328,462 | 328,380 | 364.9 | 729.7 |

Math: the targets need 180 × 900 = 162,000 XP at 85 and 365 × 900 = 328,500 XP at 100. With the old curve kept through 50, level 50 alone costs 101,314 XP, so the 35 steps from 50 to 85 could add only about 60,700 XP while the 15 steps from 85 to 100 had to add about 166,500 XP. No curve that keeps levels 1 to 50 unchanged can do that without the cost dropping at 50. A single geometric curve fitted to both targets gives 162,007 XP at 85 (180.0 steady days) and 328,380 XP at 100 (364.9 steady days), and its cost rises at every level.

For comparison, D336 gave 101,314 XP at 50 and 105,639 at 60, with the cliff at 50. D317 gave about 1,171.4 steady days at 85 and 2,625.3 at 100.

- **Saved skill XP is converted so no skill loses a level.** Because the new curve is cheaper below 50, keeping saved XP unchanged would raise skill levels. Instead, on the first load after the change, each skill keeps its current level and its progress fraction toward the next level: new XP = new total for that level + fraction × new cost of the next level, rounded down. The conversion is versioned, runs once, and is reviewed by the lead. A skill at the old cap of 50 stays at 50 with the same progress fraction.
- Skill XP is saved when earned and is not lost on death. Prestige keeps skills and skill XP (spec 03 §10.2). Prestige skill XP bonuses add +3% per pick, up to +15% (D313).
- Note: with the smooth curve, **Combat 85 (Legendary gear) takes about 180 steady days and Combat 100 about 365 steady days** at 900 skill XP a day in one skill; casual play at 450 a day takes about twice that. Combat 60 (Epic gear) takes about 54 steady days, under the 3 to 4 months the lead aimed for. These day counts assume the **current regions** and are **upper bounds** (D323): future higher-tier regions should pay more skill XP, which would shorten the climb.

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

- **The gate also applies to gear a player already wields** [fixed, D320, Q5 B]: gear above the player's Combat level is **unequipped**. This replaces the clause in D302 that let converted items stay wieldable by their current owners; the rest of D302 (conversion never lowers saved stats, and the D49 clamp applies only to new upgrades) stays.
- *Lead default (D321, not an owner decision):* the unequipped gear **stays in the inventory**, is **shown as locked with the required Combat level** in text, not by color alone, and is **auto-unequipped by the server** on the next hub visit or load after the gate ships, or whenever the check finds wielded gear above the player's Combat level. Nothing is deleted or sold.
- A blocked item shows the Combat level needed, in text, not by color alone.
- **Prestige keeps skills [fixed, D326, owner, 7:33 PM AKST]:** prestige resets character level, stat points, opened passive slots and Personal Realm upgrades, plus anything else earlier decisions already reset, but **never skills or skill XP**. A prestiged player keeps their Combat level, so **the Combat gear gate does not take gear away after a prestige**. Only a Combat level below the requirement unequips gear.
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
- **Build & Spend** classes (Knight, Sexton, Scrapper, Drover): **4** per basic hit, one third of the 12 per skill hit [fixed, D318, Q3 A].
- **Charges** classes: basic hits add progress toward the next charge; **3** basic hits restore 1 charge [fixed, D318, Q3 A].
- **Steady Regen** classes keep regenerating and gain nothing from hits, as today.
- Resource gain modifiers apply, inside the existing +25% gain cap. Basic hits on nothing, on allies or on already dead enemies give nothing.

## 9. Active slots at level 1 (quick fix 2)

- All four active slots are open at level 1 [fixed, D175]: slots 1 to 3 hold the class's signature skills, and slot 4 is the Movement slot with Dodge as the default.
- `ClassKits.SlotLevels` is `{ 1, 5, 15, 25 }` today and becomes `{ 1, 1, 1, 1 }`. Passive slots stay at 5, 15, 25 and 35.

## 10. Vanish as a replaceable skill (D243)

- Vanish becomes a **replaceable skill** that takes a skill slot, instead of a separate control [fixed, D243].
- **Lead proposal:** Vanish can be placed in active slots 1 to 3 in place of a signature skill. It is not a Movement skill, so it does not go in slot 4. Its cooldown and stealth rules stay as they are.
- **Default [fixed, D319, Q4 A]:** Vanish sits in **slot 3** by default, replacing the third signature skill, and can be swapped back. Recorded with the spec 4 sign-off.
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

*Addendum (2026-12-30, D398, rev 69):* the latest raid result, including failures, stays viewable from the Character Menu, and the last successful raid stays viewable from the hub Last Raid button (spec 09 §3). Both read one shared server-written record. Codex unlocks show in the readout through that record. See [spec 10](10-controls-onboarding-performance-and-presentation.md) §5.

*Addendum (2026-12-30, D407, rev 69):* Dungeon Rifts XP is its own category, separate from the weekly 25% non-raid limit, at 60% of a successful raid's XP per minute. The 25% limit stays for other non-raid XP.

## 13. Class explanation and skill previews

- The class pick explains each class by **plain role and skills, with stats hidden by default**. A **toggle shows advanced stat summaries** [fixed, D266]. The toggle state is remembered per player.
- Inspecting or hovering a skill shows a **looping preview animation** in the style of Warframe [fixed, D267]. Previews arrive with finished skill animations; until then a **text-and-icon fallback** shows the skill's description, cooldown and icon (*lead interpretation*, D267).
- On phone, tap to inspect; on Xbox, focus shows the preview. No asset IDs are added here.

## 14. Open questions (resolved at sign-off, 2026-12-29)

The owner answered on 2026-12-29 at 7:21 PM AKST: Q1 B, Q2 C, Q3 A, Q4 A, Q5 B, Q7 A, and Q6 A (approve with these answers). The spec text follows those answers.

**Sign-off record:** the owner approved this spec with these answers (D316 to D322).

### Q1. Should the mixed XP amounts in §3 be the starting point?

- A. Yes: 60% of loot value, 200 for extraction, 12 per search, 24 per fight or sneak, about 1,280 XP per steady raid (recommended). Keeps today's pace; tuned by simulation.
- B. Weight actions more: 40% of loot value, with larger search and fight awards. **Chosen (D316).** Loot gives 40% of its value (about 512); extraction 300, 18 per search (about 252) and 36 per fight or sneak (about 216); actions about 768, total about 1,280.
- C. Weight loot more: 80% of loot value, with smaller action awards.

### Q2. How should the skill curve flatten after level 50?

- A. Cost from L to L+1 is 9,612 + 20 × (L − 50) (recommended). No jump at 50; Legendary at 85 is about 450,000 XP.
- B. Flat cost of 9,612 per level after 50. Legendary at 85 is about 438,000 XP.
- C. Keep rising, but at half the old growth. Legendary stays far slower. **Chosen at sign-off (D317); replaced 2026-12-29 7:42 PM AKST by the owner's flattened curve (D335, lead numbers D336, replaced by the smooth curve D343).** Cost from L to L+1 is floor(9,612 × g^(L − 49)), g ≈ 1.05204. Combat 85 is 1,054,276 XP, about 1,171 steady days; Combat 100 is 2,362,728 XP, about 2,625 steady days.

### Q3. How much class resource should a basic hit give?

- A. 4 per basic hit for Build & Spend; 3 basic hits per charge for Charges (recommended). Rewards basics without replacing skills. **Chosen (D318).**
- B. 6 per basic hit; 2 basic hits per charge.
- C. 2 per basic hit; 4 basic hits per charge.

### Q4. Where does Vanish sit by default?

- A. In slot 3, replacing the third signature skill, and swappable back (recommended). Vanish works from the start for players who use it. **Chosen (D319).**
- B. Not equipped by default; players add it from the skill list.
- C. In slot 1, replacing the first signature skill.

### Q5. Should the Combat gear gate apply to gear players already wield?

- A. No; already wielded gear stays wieldable, and the gate applies to new equips (recommended). Matches D302.
- B. Yes; gear above the Combat level is unequipped on the next hub visit. **Chosen (D320).** Lead default (D321): the gear stays in the inventory, shows as locked with the required Combat level, and is auto-unequipped server-side. Prestige keeps skills, so it does not cause this.

### Q7. Should prestige rank be visible to other players?

- A. Yes: a small nameplate badge showing the rank, plus an optional cosmetic trim (recommended, lead default). Makes high-prestige players visible aspiration, with no power. **Chosen (D322).**
- B. Badge only, no extra cosmetic.
- C. No visible marker; rank shows only on the player's own Character Menu.

### Q6. Sign off the progression spec?

- A. Approve with these answers (recommended). **Chosen.**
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
| D198 curve flattens only after 50 (its below-50 clause gives way to the smooth curve, D343) | §5 |
| D199 Combat gates gear | §6 |
| D200 mixed character XP | §3 |
| D208 readout from server results | §12 |
| D243 Vanish slot | §10 |
| D266, D267 class explanation and previews | §13 |
| D289 level cap 100 | §2 |
| D302 conversion keeps saved stats; its wieldable clause is replaced by D320 | §6 |
| D310 prestige point reset and scaling | §4 |
| D315 point gain +25% at rank 1 to +100% at rank 5 | §4 |
| D313 prestige bonuses | §11 |
| D316 mixed XP weights raid actions more | §3 |
| D317 skill curve after 50 at half the old growth (replaced by D335) | §5 |
| D335 flattened skill curve targets | §5 |
| D336 flattened skill curve numbers (replaced by D343) | §5 |
| D343 smooth skill curve across all levels | §5 |
| D318 basic hits: 4 per hit, 3 hits per charge | §8 |
| D319 Vanish defaults to slot 3 | §10 |
| D320 Combat gate unequips gear already wielded | §6 |
| D321 lead default for unequipped gear | §6 |
| D322 nameplate prestige badge and optional trim | §4 |
| D323 future higher-tier regions and region tier scaling | §2, §3, §5 |
| D324 region tier soft warning, no hard locks | §2 |
| D325 mixed squads: enemies fixed by region tier | §2 |
| D326 prestige keeps skills | §5, §6 |
| D327 overnight authority for specs 5 to 11 | none (process) |

No conflict with D1 to D327 was found, apart from D320 replacing D302's clause that converted gear stays wieldable by its current owners. Research 08's skill curve, which flattened after 35, gives way to D198. Its proposal to remove Combat gear requirements gives way to D199. Its base tier 5 prestige gives way to D203.

## 16. Build listings

Each is Size M. The owner approved this split at sign-off.

| # | Listing | Size | Scope | Depends on | Auto-merge |
| --- | --- | --- | --- | --- | --- |
| G1 | Level cap 100 with the prestige update | M | §2 curve extension and banked XP. | Spec 03 P4 | no (saves) |
| G2 | Mixed character XP, actions weighted more | M | §3 sources and server result lines. | G1 | no (economy) |
| G3 | Stat points saved and spent, prestige point scaling, prestige badge and trim | M | §4. | Spec 03 P5 | no (saves, combat stats) |
| G4 | Skill cap 100 and smooth curve across all levels (D335, D343) | M | §5. | Sign-off | no (saves) |
| G5 | Combat skill gear gate, including unequipping wielded gear above the gate | M | §6. | G4 | no (gear) |
| G6 | Stealth XP and skill awards | M | §5.1 and §7. | G4 | no (economy) |
| G7 | Basic hits build class resources | M | §8. | Sign-off | yes |
| G8 | Active slots at level 1 and Vanish slot, Vanish in slot 3 by default | M | §9 and §10. | Sign-off | no (controls) |
| G9 | Post-extraction readout | M | §12. | G2 | yes (UI only) |
| G10 | Class explanation toggle and skill preview fallback | M | §13. | Sign-off | yes (UI only) |

Checks skipped: economy and pacing simulation; phone and Xbox playtests.
