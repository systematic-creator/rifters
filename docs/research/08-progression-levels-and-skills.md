# 08 — Progression pacing: character levels, stats, skills and long-term goals

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](../../games/extract/docs/DECISIONS.md). Building waits for signed-off specs.
>
> - **D289 Level cap 100 with prestige.** The character level cap **rises from 50 to 100 with the prestige update**, so the D203 gates at 70 and 100 can be reached. From that update this supersedes D60's tier-stepped cap; until then D60 holds. *Design note:* region tiers 8 to 11 still have no maps, so the progression and prestige specs must show how levels 51 to 100 are earned and paced.
> - **D290 Prestige resets all Realm upgrades.** Prestige resets **all Personal Realm upgrades, the Craft and Stash stations included**, and **refunds half their cost**. Higher recipes (D197) and storage upgrades (D231) wait until those stations are rebuilt. *Lead interpretation, pending owner change:* items stored in the Stash are **never lost**; while the Stash is unbuilt they are **withdraw-only** until it is rebuilt. Decorations and themes still stay (D203). *Design note:* the prestige spec must handle beginner protection (D190), the class-change price (D103), stat points and level-gated passive slots (D175) explicitly, say whether skills, trees and region unlocks survive, and define how the half refund is counted and rounded.

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D198 Skill curve.** The skill curve stays as it is through level 50 and **flattens only after level 50**.
> - **D199 Combat skill gates gear.** **Combat skill limits which gear a player can wield**, up to Legendary at 85.
> - **D200 Mixed character XP.** Character XP comes from a **mix of loot value and raid actions**, replacing XP equal to extracted value. The mix is set in the progression spec.
> - **D203 One general prestige.** **One general prestige**, tied to the character, replaces Realm (base) prestige and its base tier 5 plus level 20 rule. Prestiges 1 to 5 open at character levels **15, 35, 50, 70 and 100**. Prestige **resets character level and Personal Realm upgrades**. *Lead interpretation, pending owner change:* decorations and themes stay. *Design note:* the live level cap is 50 under D60, so the level 70 and 100 gates wait until that cap rises; see the open items in research 24. *(2026-12-29: see D289.)* *(2026-12-29: see D290.)*
> - **D204 Prestige bonuses.** Each of the first five prestiges offers a **choice of bonuses that stack**. After the fifth, a player may prestige again **any time after level 15** to **swap one earlier bonus**, with no further stacking. Bonuses may raise **XP, skill XP, material yield and Credits**, plus **small combat stats capped at a few percent in total**. Bonuses **never** give FP. *Design note:* small combat bonuses count inside the combined caps (D232) unless the owner says otherwise; exact values come from the spec and simulation.
> - **D208 Post-extraction readout.** After extraction a readout shows **XP by source and amount, extracted loot, quest progress, and FP and skill gains**. It reads **server-written results** only; teleport data is never trusted for value.

**Target file:** `docs/research/08-progression-levels-and-skills.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `0926c82`, Game Bible rev 49, and reports 01–06 of this research pass. Report 07 on the Credits economy had not yet been submitted. This report responds to sys_owner's request for a full research pass. New features remain on hold until the pass ends and sys_owner signs off. All new numbers and names below are proposals.

## Summary

- First, turn off the reward taper while every live region is tier 1, as D64 already requires.
- Keep the character XP curve and pay XP on extraction. Make part of that XP depend on fighting, searching and sneaking, so different playstyles progress at similar rates.
- Save and apply stat points, including points already earned by existing characters, under the existing combined caps.
- Keep six long-term skills and raise them to 100. Make levels after 35 cheaper so Epic and Legendary crafting are reachable without making skills fast.

## 1. What ships today versus what the docs say

| Area | Ships today | Docs and decisions |
| --- | --- | --- |
| Character XP | Only a successful extraction gives character XP: the extracted inventory value times the taper. Death gives none | D38 curve is built. Contracts, quests, first-time milestones, crafting and building are planned; all non-raid XP together is limited to 25% of weekly raid XP |
| Character cap | 50. XP above the cap stays on the profile | D60: cap rises only from tier 6, to 60 at tier 6 and 100 at tier 10. Levels above 50 remain in scope (D66) |
| Taper | `RewardTaper.forPlayer` and `QuestService` apply the taper now. No D64 exception was found in the game code | D64 and D142: the highest live tier always pays full rewards, including after higher tiers open |
| Stats | `LevelCurve.statPoints` calculates points; the character sheet displays free points assuming 2 points per level. Points are not spent | D39: 2 or 3 points per level, 1 free and the rest placed by class. Six stats under combined caps |
| Class slots | `ClassKits.SlotLevels` is 1, 5, 15, 25 | D175: three signature skills and a Movement slot at level 1; passive slots at 5, 15, 25, 35 |
| Skills | Six skills capped at 50. Only container searches (12 XP) and credited mob kills (15 XP) award skill XP | D169, D170, D174: skills level over weeks; Smithing and Alchemy unlock Epic at 60 and Legendary at 85 |
| Regions | Lantern's Rest and Rust Lands; all live regions are tier 1, levels 1–8 | Bands are guidance and do not block entry |

## 2. Reference comparison: verified facts

| Game | Verified fact | Use for Rifters |
| --- | --- | --- |
| **Old School RuneScape** | Skill XP doubles roughly every 7 levels after the early levels. Level 92 is nearly halfway to the XP needed for 99 [1] | Keep a long curve, but avoid copying its steepest part across a cap of 100 |
| **Diablo IV** | When the Lord of Hatred expansion raised the cap from 60 to 70, the game director said the time needed to reach maximum level remained the same [2] | When raising the cap, measure total time rather than changing several rates at once |
| **Deep Rock Galactic** | At class level 25, a promotion assignment becomes available. Promotion resets the class level but keeps previously unlocked items and upgrades [3] | Offer optional goals after reaching a cap without requiring a character reset |
| **Warframe** | Mastery Rank tracks how much content an account has experienced by ranking up different equipment and companions and completing other activities [4] | Use titles and collection goals to reward trying several skills and Realms |

## 3. XP sources — proposal

Keep one generic character XP currency. Replace pure value equality with a **hybrid reward paid once, on successful extraction**. Extracted value is simple and rewards bringing loot home, but it ties leveling to item prices. Report 06 proposes converting some container rolls into direct components, and materials differ in value: Stone is proposed at 5, Lumber is 6 and Scrap Metal is 8. A player carrying building materials should not fall far behind a player carrying valuables.

From the documented 4,800 XP a day and 5 raids at 75% extraction, a steady player has 3.75 successful raids a day, or about **1,280 XP per successful raid**. Proposed XP:

| Part | Proposed award | Steady successful raid |
| --- | --- | --- |
| Extracted loot | 60% of extracted value | 768 |
| Extraction | 200 | 200 |
| Searching | 12 per unique completed search, at most 20 searches | 14 searches = 168 |
| Fighting or sneaking | 24 per credited kill, or per ambush or pack slipped past; at most 10 combined | 6 actions = 144 |
| **Total** | | **1,280** |

- Count each enemy only once toward the combined action award. Pay the 200 extraction XP only if the player completed at least one search or eligible action during that raid.
- Count only loot found during the raid. Camp Kit items remain worth 0 (D89). Exclude premium items and items brought from the stash.
- Keep death at zero character XP for now, preserving D169's extraction risk. Persistent skill XP is saved when earned and is not removed by the death handler.
- Apply the reward taper and the existing D41/D59 genre multiplier to the whole raid amount, keeping their existing rules. Show provisional XP during the raid using D96's small popups, and show the breakdown at extraction.
- Higher tiers raise loot value, by up to 1.60× for containers. Monitor XP at each tier. Normalize the value portion to tier 1 if XP per hour rises, so higher tiers pay more Credits and materials without speeding up character levels too much. Proposed target: **4,300–5,300 XP per hour** for a steady player before genre multipliers.

Add planned non-raid XP later: **100 XP** per contract, **300 XP** for the first extraction from each region, and **10 XP** for a completed craft or Personal Realm build. Keep all of these within the weekly 25% limit. Booster rules follow Bible 14: character XP only, never skill XP or FP.

## 4. Pacing table

Keep D38 unchanged. **Steady:** 1 hour a day, 4,800 XP per day, as documented. **Casual (proposed definition):** 30 minutes a day, 2,400 XP per day. Both are assumed to play every day. The baseline excludes boosters, genre multipliers and non-raid XP, and assumes the D64 exception is active now and that later players use regions within their level band.

| Character level | Cumulative XP | Steady hours and days | Casual hours | Casual days |
| --- | --- | --- | --- | --- |
| 2 | 80 | 0.02 | 0.03 | 0.03 |
| 5 | 985 | 0.2 | 0.2 | 0.4 |
| 8 | 3,050 | 0.6 | 0.6 | 1.3 |
| 10 | 5,137 | 1.1 | 1.1 | 2.1 |
| 15 | 13,041 | 2.7 | 2.7 | 5.4 |
| 25 | 41,374 | 8.6 | 8.6 | 17.2 |
| 35 | 87,866 | 18.3 | 18.3 | 36.6 |
| 50 | 194,435 | 40.5 | 40.5 | 81.0 |
| 60 | 291,465 | 60.7 | 60.7 | 121.4 |
| 75 | 477,968 | 99.6 | 99.6 | 199.2 |
| 85 | 630,583 | 131.4 | 131.4 | 262.7 |
| 100 | 903,381 | 188.2 | 188.2 | 376.4 |

Levels above 50 are available only after the matching tiers open under D60.

**If the taper remains active today**, a steady player staying in tier 1 needs about **3.0 days** for level 15, **57.9 days** for level 35 and **146.7 days** for level 50. The taper starts at level 11 and reaches its 25% floor at level 23. This calculation applies each level's taper to assumed XP of 4,800 per day before tapering.

Sensitivity at level 50 for a steady player:
- Maximum non-raid XP adds 25%, raising income to 6,000 per day: **32.4 days**.
- Always playing in the class's best genre, at 1.10×: **36.8 days**.
- Always playing at the lowest genre multiplier, 0.60×: **67.5 days**.
- These are constant-rate illustrations; real players mix regions.

## 5. Stats — proposal

Implement D39 as written. A level 50 character has **49 free points** and either **98 or 147 total points**, depending on class. A level 100 character has **198 or 297**.

1. **First release:** on the first load after the change, grant existing characters all points earned from their current level. Do not change saved XP. Save automatic and free allocations separately.
2. **Spending:** confirm one point at a time in the hub, with a preview of the rating and its effects. Add a suggested allocation button for players who prefer not to choose. Validate every allocation on the server.
3. **Early feel:** rating is `10 × p / (p + 15)`. The first 5 points give a rating of 2.5; 15 give 5.0; 30 give 6.7. Early choices therefore feel meaningful, while later points have diminishing returns.
4. **Caps:** add all bonuses through one shared rule and apply the combined caps: damage +15%, damage taken from bosses −10%, health +15, stamina +25%, search time −25%, cooldowns −20%, sprint speed +0. Keep boss speeds, telegraphs and knockdowns unchanged.
5. **Resetting:** keep the D43 class-change refund. Do not add a separate paid respec now.

| Stat | Make this effect easy to see |
| --- | --- |
| Might | Melee damage and carry weight |
| Agility | Stamina and recovery |
| Vigor | Maximum health and healing |
| Wits | Search time, noise and minimap enemy-ping range. Keep Perception folded into Wits (D172) |
| Craft | Crafting time and a small reduction in matching material costs |
| Arcana | Ward strength, light battery use and utility cooldowns |

Craft reduces component cost by 1% per rating point, capped at 10%. Under report 06, apply that discount **only to the materials the item is made of**. Round each resulting cost up and keep at least 1 unit of every required material. For the proposed 8-unit Common recipe this often saves nothing; a 24-unit Legendary recipe can save up to 2 units. Record the amounts actually paid for later salvage. Leave Personal Realm material costs unchanged at first, so its already reduced quantities and approved Credit prices remain predictable.

Show the D81/D96 level-up banner in raids and the full stat card in the hub. The card should use the actual class's point total.

## 6. Skills — proposal

Keep the existing six skills and their IDs: `combat`, `salvaging`, `foraging`, `smithing`, `alchemy` and `stealth`. Do not split Combat into separate skills now; the existing proficiency categories can distinguish playstyles later. Raise **all six caps to 100**, independently of the character cap, and keep D174's thresholds for Smithing and Alchemy at 1, 15, 35, 60 and 85.

### Curve

The current skill curve grows by about 10% per level. Extending it unchanged to 100 would require 3,258,562 XP for level 85, or about **2,172 hours** at the planned 1,500 XP per hour.

Keep every threshold through skill level **35**. From level L = 35 onward, the proposed cost to reach the next level is **1,600 + 20 × (L − 35)**. The cost drops once after level 35, from 2,182 to 1,600, and then rises gradually.

| Skill level | Current or unchanged extension | Proposed cumulative XP | Hours at planned 1,500/hour | Days at proposed 900/day | Casual days at 450/day |
| --- | --- | --- | --- | --- | --- |
| 1 | 0 | 0 | 0 | 0 | 0 |
| 5 | 387 | 387 | 0.3 | 0.4 | 0.9 |
| 15 | 2,406 | 2,406 | 1.6 | 2.7 | 5.3 |
| 35 | 22,394 | 22,394 | 14.9 | 24.9 | 49.8 |
| 50 | 101,314 | 48,494 | 32.3 | 53.9 | 107.8 |
| 60 | 273,718 | 68,394 | 45.6 | 76.0 | 152.0 |
| 85 | 3,258,562 | 126,894 | 84.6 | 141.0 | 282.0 |
| 100 | 14,391,123 | 167,994 | 112.0 | 186.7 | 373.3 |

**Migration:** convert saved skill XP once, preserving each player's current level and fraction toward the next level. Without conversion, a current level 50 player would jump to level 74. At the new cap of 100, stop adding XP as the code does today.

### Awards and unlocks

A steady hour in the economy simulation is 5 raids, 70 searches and 30 mob kills. At current awards, that is at most **840 XP per hour** across Salvaging and Foraging and **450 XP per hour** in Combat, below the 1,500 in `SkillLevels`. The code comment assumes a search every 30 seconds or a kill every minute. Target roughly **800–1,000 XP per hour** for an actively used raid skill. Crafting skills depend on materials and will usually be slower.

| Skill | Proposed XP source | Unlocks |
| --- | --- | --- |
| Combat | **30 XP** per credited mob kill, up from 15; **75 XP** for participating in a boss defeat, once per player per raid. Keep the existing farm check | Remove the Combat requirement to wield higher-rarity gear. Keep existing titles at 20 and 50 and add cosmetic titles at 60, 85 and 100 |
| Salvaging | **18 XP** per completed ordinary search; **8 XP** per found item actually dismantled | Keep existing salvage milestones, but allow basic dismantling from level 1 so new players can recover matching materials. Keep the salvage bonus capped at +20% |
| Foraging | **30 XP** per completed search of a natural gathering spot; **10 XP** per extracted unit of Lumber, Stone, Leather, Chemicals or Moonleaf Resin, at most **80 XP** per raid from this extraction award | Replace unavailable herb unlocks with cosmetic gathering effects and titles. Add herbs only with later garden patches |
| Smithing | **60 / 80 / 100 / 130 / 160 XP** for crafting Common through Legendary; **40 XP** for an upgrade; **20 XP** for a repair that restores durability | D174 gear rarities and existing upgrade caps |
| Alchemy | **30 / 40 / 50 / 70 / 90 XP** for brewing Common through Legendary | D174 heals, wards and tonics, using report 06's non-alcoholic recipes |
| Stealth | Keep report 03: **6 XP** per crouched unseen search; **12 XP** per ambush or pack slipped past, once per enemy or pack | Keep existing unlocks at 10, 20, 30, 40 and 50; add cosmetic rewards above 50. Keep rare-cache bonuses inside economy limits |

All awards remain server-side and at most 200 XP each. Give no dismantling XP for items the player crafted, brewed or bought, and no skill XP for hub exchanges, preventing repeated crafting loops. Salvage must still respect the existing 60% value limit.

**Foraging in every region:** today only the Fridge gives Foraging XP. `ContainerTypes` defines Fridges for horror, post-apocalyptic and cartoon genres, so a western region such as Dust Creek has no defined Foraging container. Convert about **4 of every 14** existing search spots in each region into primitive natural gathering spots. Keep the same loot rolls and report 06's regional distribution. If Stone is not approved, omit it from the extraction award.

With that split, a steady hour has about 50 ordinary searches and 20 natural searches: **900 Salvaging XP** and **600 Foraging XP**, plus the Foraging extraction award. Thirty kills give **900 Combat XP**.

### Character unlock timeline

| Character level | Unlock |
| --- | --- |
| 1 | Choose a class after the tutorial or skipping it; three signature skills; Movement slot with Dodge; class tree tier I |
| 2 | First stat points |
| 5 | Passive slot 1 |
| 7–8 | Tier 2 regions become a suggested choice once available |
| 15 | Class tree tier II; passive slot 2; existing Seasoned Rifter title |
| 20 | Prestige becomes possible if the Personal Realm has also reached base tier 5 |
| 25 | Passive slot 3 |
| 30 | Existing Veteran Rifter title |
| 35 | Class tree tier III; passive slot 4 |
| 50 | Current character cap; existing Realm Warden title |
| 60 | Class tree tier IV, when tier 6 raises the cap |
| 85 | Class tree tier V, when tier 9 raises the cap |
| 100 | Final character level |

Skill unlocks follow skill levels, not character levels. Show the two tracks separately in the hub.

## 7. Region tiers and play beyond live content — proposal

| Tier | Suggested levels | Character cap when this is highest | Day steady player reaches band start | Casual day |
| --- | --- | --- | --- | --- |
| 1 (live) | 1–8 | 50 | 0 | 0 |
| 2 | 7–16 | 50 | 0.5 | 0.9 |
| 3 | 15–25 | 50 | 2.7 | 5.4 |
| 4 | 24–35 | 50 | 7.9 | 15.7 |
| 5 | 34–45 | 50 | 17.2 | 34.4 |
| 6 | 44–55 | 60 | 30.5 | 61.0 |
| 7 | 54–65 | 70 | 48.1 | 96.1 |
| 8 | 64–75 | 80 | 70.1 | 140.1 |
| 9 | 74–85 | 90 | 96.7 | 193.3 |
| 10 | 84–95 | 100 | 128.0 | 256.0 |
| 11 | 94–105 | 100 | 164.1 | 328.3 |

- Keep overlapping bands and keep regions open without level locks. Recommend the next tier on the deploy screen when the player enters its band.
- **Now:** implement D64 in both raid rewards and contracts. While no tier 2 region exists, all tier 1 rewards are full. When tier 2 opens, apply the taper to lower tiers only. Under D142, the highest live tier continues to pay full rewards permanently.
- Players who pass level 8 before tier 2 opens continue earning full rewards under D64. Direct them toward Personal Realm building, skill levels, collections and cosmetic titles. Add **no new places**; use existing regions and the hub.
- At character cap 50, keep banking excess character XP. Show the stored XP and explain that it will count when the cap rises.
- Keep existing Personal Realm prestige at **base tier 5 and character level 20**. It resets the Personal Realm build and keeps character levels and faction progress. Do not add a character-level reset.
- Squad members keep individual tapers, so a high-level friend can help without reducing another player's rewards. Allow returning to lower regions for their favorite materials.
- Keep D142 permanently: players who outgrow the highest available tier still earn full rewards there. Lower tiers retain their taper.

## 8. Conflicts found

1. D64 and D142 disable the taper on the highest live tier; raid and contract code still apply it.
2. D142 permanently disables the taper on the highest live tier. Bible 3.16, `enemy_levels.md` and `progression.md` retain D64's earlier wording, which ends that exception when tier 2 opens.
3. Skill cap is 50, while D174 requires 60 and 85. Smithing data defines Epic and Legendary but those levels cannot be reached.
4. `SkillLevels` lists Combat as a gear-wielding requirement and describes that as D174. D174 assigns the rarity ladder to Smithing and Alchemy.
5. D175 starts all four active slots at level 1. Code, `classes.md` and Bible 3.15 still list the older active-slot levels 1, 5, 15 and 25 from D62.
6. The skill code plans for 1,500 XP per hour, but its comment and the steady simulation assumptions produce much less. Foraging depends on Fridges, which are absent from some genres, and its unlocks refer to herbs that report 06 defers.
7. The Wits stat table says boss tells appear 1% sooner per rating point. The same document says stats never change telegraphs. Keep telegraph timing fixed and use Wits for minimap detection and searching.
8. `enemy_levels.md` says raising the player cap later is a separate owner decision, whereas D60 already defines when it rises. `progression.md` still says the code uses the old character curve.
9. Documented classes receive either 2 or 3 stat points per level. D39 allows both; the difference grows with level and should be checked against the combined caps.

## 9. Recommendations

| Change | When |
| --- | --- |
| Implement the D64 taper exception for raids, loot and contracts | First |
| Persist stat points and apply capped bonuses, including retroactive points | First |
| Align active slots with D175 and complete level-up feedback | First |
| Remove Combat wielding gates and raise all skill caps to 100 | First |
| Measure actual extracted value and XP by region before changing XP rewards | First |
| Introduce hybrid extraction XP after simulation | Next |
| Add Smithing, Alchemy, Stealth and Foraging awards and the flatter upper skill curve | Next |
| Add small non-raid XP rewards under the weekly limit | Later |
| Add higher skill titles and ladder tiers as regions open | Later |

## 10. Open questions for the owner

1. **Character XP:** A. Use the hybrid extraction reward (recommended). B. Keep XP equal to extracted value. C. Use the hybrid reward and also give small character XP on death. D. Replace extraction XP entirely with fixed activity XP.
2. **Skill curve:** A. Keep levels through 35, flatten the curve afterward, and preserve existing levels during migration (recommended). B. Keep the whole curve through 50 and flatten only above 50. C. Keep the current curve and raise only the cap. D. Use the new curve on saved XP directly, allowing existing players to gain levels.
3. **Combat and gear:** A. Remove Combat's wielding requirement and give Combat cosmetic rewards (recommended). B. Extend Combat's wielding requirement through Legendary at 85. C. Keep Combat requirements only as display goals without blocking equipment. D. Replace Combat's requirements with small combat bonuses within existing caps.
4. **Stats:** A. Implement D39 as documented and grant retroactive points (recommended). B. Give every class 3 points per level, changing D39. C. Give every class 2 points per level, changing D39. D. Delay stats until more region tiers exist.
5. **Outgrowing the highest live tier:** A. Follow D142 and always pay full rewards on the highest live tier (recommended). B. Change D142 and apply the taper to every tier once tier 2 opens. C. Change D142 and use a higher taper floor on the highest live tier. D. Change D142 so that only character XP is exempt from the taper on the highest live tier.

## Sources

1. Experience — Old School RuneScape Wiki. <https://oldschool.runescape.wiki/w/Experience> (checked 2026-12-29).
2. Blizzard changing pace of levelling in Diablo 4 for Lord of Hatred expansion — Eurogamer. <https://www.eurogamer.net/blizzard-changing-pace-of-levelling-in-diablo-4-for-lord-of-hatred-expansion> (checked 2026-12-29).
3. Promotion — Deep Rock Galactic Wiki. <https://deeprockgalactic.wiki.gg/wiki/Promotion> (checked 2026-12-29).
4. Mastery Rank — WARFRAME Wiki. <https://wiki.warframe.com/w/Mastery_Rank> (checked 2026-12-29).

Checks skipped: phone and Xbox playtests; live player XP data; separate measurement of extracted XP by region; migration test on saved profiles.
