# 09 — Factions and slow FP pacing: ranks, shops, the genre matrix and hidden factions

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](../../games/extract/docs/DECISIONS.md). Building waits for signed-off specs.
>
> - **D292 Convergence reward outside the FP cap.** The Convergence's one-time FP reward is a **one-time milestone outside the 600 FP weekly cap** (D209). *Lead interpretation, pending owner change:* the D211 check keeps D29's existing "highest FP present on the server" rule, and the weekly cap applies before the genre multiplier, as D41 does for daily caps.

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D209 Weekly FP cap.** FP is capped at **600 per faction per week**. Rank thresholds stay. *Design note:* under D41 caps apply before the genre multiplier unless the spec and owner settle otherwise. *(2026-12-29: see D292.)*
> - **D210 Genre FP multipliers.** The D41 genre FP multipliers go live **after the FP cap and a simulation**.
> - **D256 Faction rank cosmetics.** Faction ranks give the **cosmetic rewards proposed in research 09**, especially at rank 4.
> - **D257 Faction rank gear and Credits.** Faction ranks also give **access to better faction loot and gear**, **faction-tied gear rewards** and **Credits on rank up**. *Lead interpretation, pending owner change:* rank-up Credits stay inside the income caps, and these rewards give no FP. *Design note:* D179's cosmetic-only limit still covers Personal Realm rank rewards.

**Target file:** `docs/research/09-factions-and-fp-pacing.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `0926c82`, Game Bible rev 49, and reports 01–08 of this research pass. This report responds to sys_owner's request for a full research pass. New features remain on hold until the pass ends and sys_owner signs off. All new numbers and names below are proposals.

## Summary

- Keep ranks at **0 / 100 / 300 / 800 / 2,000 FP** and sales at **0.2 FP per Credit**. Add a proposed daily limit of **90 FP per visible faction**, before the genre multiplier.
- Finish the Rust Lands merge so the Ashfall Union shares one quest rotation, one hub display and one Convergence reward.
- Add cosmetic rewards at every rank, especially the currently empty rank 4. Keep existing faction weapons within current power limits.
- Wire the genre matrix only together with the daily limit and after simulation.
- Build Fusion first with the Researcher. Add two optional hidden factions later, one for exploration and one for stealth.

## 1. What ships today versus what the docs say

| Area | Ships today | Docs and decisions |
| --- | --- | --- |
| Factions | Seven open data files. Two display the name Ashfall Union | Six visible factions across five Realms; Neon Spire keeps two separate rival factions (D120, D164) |
| Rust Lands | Shop rank display, purchases and spending already combine the two ledgers without rewriting saved data | D132 adds existing progress together; D136 names the faction; D137 sets Sheriff Hale with Mara Dusk; D141 keeps two shop lists side by side |
| FP | Sales, faction quests, contracts, boss knockdowns and the Convergence award FP. Only contracts have an explicit daily FP cap | Owner rule: faction progression stays slow. Player-facing name is FP; internal IDs stay |
| Genre matrix | `GenreMatrix.luau` includes D145 values. The economy simulator uses it; live game rewards do not | D41, D59, D145 require simulation before wiring |
| Hidden factions | None built | D52: three hidden factions, Fusion first. D147 deferred their development |
| Shops | Four FP-only offers per data file | D34: genre-exclusive goods for that faction's FP, gated by rank |

## 2. Reference comparison: verified facts

| Game | Verified fact | Use for Rifters |
| --- | --- | --- |
| **Warframe** | Each syndicate has a daily standing limit. It starts at 16,000 and increases by 500 per Mastery Rank [1] | Use a visible daily limit, but do not let character level or skill increase FP |
| **Sea of Thieves** | Representing a trading company as an emissary increases gold and reputation when selling loot to that company, with larger rewards at higher grades [2] | Let players express loyalty through visible banners, without copying a reward multiplier that would speed up FP |
| **World of Warcraft** | Renown levels give faction rewards such as cosmetic equipment, pets, mounts, titles and new quest chains [3] | Make every rank grant something visible without adding combat power |
| **Fallout: New Vegas** | Each faction tracks positive and negative reputation separately; the combination determines the player's overall reputation [4] | Give rival Neon Spire factions distinct dialogue while preserving earned Rifters ranks |

## 3. Pacing — proposal

### Current simulation

Rerun on `0926c82`: 300 players per archetype, 30 days, one hour a day. The main sections completed before the run reached its time limit. This baseline lets players work on all factions at once.

| Faction | Steady day: rank 2 | Rank 3 | Rank 4 | Rank 5 | Steady FP per focused raid |
| --- | --- | --- | --- | --- | --- |
| The Lantern Wake | 2 | 3 | 7 | 14 | 33.4 |
| The Gilded Oath | 1 | 2 | 3 | 7 | 64.1 |
| Orbital Salvage Union | 1 | 2 | 4 | 11 | 41.4 |
| The Toon Brigade | 3 | 5 | 12 | 27; only 52% reached it | 21.5 |
| Ashfall Union: `postapoc` record | 1 | 3 | 10 | 22 | 32.8 |
| Ashfall Union: `western` record | 2 | 4 | 7 | 20 | 47.4 |
| Neon Syndicate | 2 | 4 | 7 | 19 | 64.1 |

The focused column comes from separate simulations that favor one faction, so it should not be converted directly into the pooled rank days. The Gilded Oath fails the documented band requiring median rank 5 to come later than day 7.

### Proposed pacing and cap

Keep the existing thresholds. Add **90 FP per visible faction per UTC day**, before applying the genre multiplier. Count the Ashfall Union once. Existing FP and ranks remain unchanged.

| Rank | Total FP | Fastest: 90 FP/day | Fastest at 1.10×: 99 FP/day | 45 FP/day, illustrative casual pace | Proposed target for focused steady play |
| --- | --- | --- | --- | --- | --- |
| 1 | 0 | Start | Start | Start | Start |
| 2 | 100 | Day 2 | Day 2 | Day 3 | Days 1–3 |
| 3 | 300 | Day 4 | Day 4 | Day 7 | Days 3–7 |
| 4 | 800 | Day 9 | Day 9 | Day 18 | Days 9–14 |
| 5 | 2,000 | Day 23 | Day 21 | Day 45 | Days 21–35 |

Each day column assumes the listed amount every day.

- Count sales, faction quests, contracts and knockdown FP toward the same faction limit. Retain the existing contract limit of **120 FP per day across contracts**, applied before the genre multiplier.
- Apply daily caps first, then the D41 multiplier. At 1.10× the proposed maximum becomes 99; at 0.60× it becomes 54.
- Keep the one-time Convergence reward separate, because it is an existing endgame reward awarded once per player.
- When a cap is reached, selling still pays the normal Credits. **Show the reduced FP before the player confirms** and let them keep the item for another day.
- For a quest or contract that would exceed the cap, pay its full Credits and items and only the remaining FP, after showing this preview. Extend claim windows for completed quests to **7 days** (proposed), so players can choose to wait.
- Do not carry unused allowance forward and do not create a global cap across all factions.
- Show the remaining daily FP in the faction panel and reset information in the player's local time for phones.

A daily cap slows the fastest factions and should affect the slower Toon Brigade less often. When Wacky World opens, revisit the Toon Brigade's item list and replace some shared horror items with its own items. Measure the result rather than raising FP rates now.

## 4. FP source audit

Current steady simulation: **29,672 FP over 30 days**, or **989 FP a day across all factions**. Of this, faction sales give **321 a day (32.4%)** and quests give **668 a day (67.6%)**. In the separate contract scenario, contracts replace some quest slots and lower total steady FP from 1,001.1 to 808.5 per day.

| Source | Current or planned state | Proposal |
| --- | --- | --- |
| Selling to a faction | Same Credits as the trader, plus `floor(Credits × 0.2)` for eligible items | Keep rate and existing lists initially. Include in daily faction cap |
| Daily and weekly faction quests | Each of seven data files offers 3 dailies and 2 weeklies | Keep individual rewards. Share one rotation for the Ashfall Union |
| Contracts | At most 3 payouts and 120 FP a day, before multiplier | Keep contracts as replacements for quest slots |
| Boss knockdowns | 4 FP per knockdown pot, split among players; banked on extraction | Keep. A boss defeat counts once per final death for quests and contracts (D75) |
| Convergence | 150 FP to every open faction record, once | Award 150 once to the merged Ashfall Union |
| Material drops | The Ashfall Union's `postapoc` record buys Scrap Metal, Duct Tape, Cloth and Electronics. Orbital Salvage Union buys Scrap Metal, Duct Tape and Electronics; Neon Syndicate buys Electronics; Toon Brigade buys Cloth | Simulate report 06 before shipping. More components can increase FP if sold |
| Salvage and hub exchange | Salvaging can turn other items into components that factions buy | Test salvage and report 06's fixed exchange together. Add no FP for the exchange itself |
| Generators | Planned output, at most 40 components a day across a profile | If generators produce faction-eligible components, count any resulting FP under the same cap |
| Rift Escalation, challenges and higher tiers | Can provide more or rarer items and mob loot | Add no direct FP. Keep faction-eligible loot at tier 1 value |
| Premium, skills and prestige | No FP boosters (D181). Skills and prestige should not grant FP | Keep bound booster Cloth unusable for FP. No FP from skill XP, Rift Shards or Personal Realm changes |
| Loot lost or recovered | Death loses pending knockdown FP; server recovery returns checkpointed pending rewards once | Keep existing rules |

Report 06 proposes 12 direct components per successful raid, worth about 114 Credits. If every one of those units earned FP, the maximum would be **22.8 FP per raid**, or about **86 FP a day** at 3.75 successful raids. This is an upper bound, not a forecast: only some materials give FP, and players will keep many for building.

Some building materials also earn FP when sold. For example, Dust Creek favors Scrap Metal, which both the Ashfall Union and Orbital Salvage Union buy. The selling screen should show when an item is needed for a pinned build. Never require a player to sell a material needed for normal Personal Realm construction.

## 5. Rewards without power creep — proposal

Each faction currently offers a utility consumable and a 150-FP beam colour at rank 2, a 350-FP signature weapon at rank 3, and a 1,500-FP masterwork at rank 5. **Rank 4 has no offer.** Buying one of each existing offer in a faction costs **2,015–2,025 FP**, slightly more than the 2,000 FP needed for rank 5. Keep these existing offers and prices.

| Rank | Existing rewards | Proposed additional rewards |
| --- | --- | --- |
| 1 — 0 FP | Can sell eligible items to the faction and complete its quests | Show the faction's accepted materials and valuables; no extra reward needed |
| 2 — 100 FP | Utility consumable, 15–25 FP; beam colour, 150 FP | Free faction title |
| 3 — 300 FP | Bound signature weapon, 350 FP | Small Personal Realm banner, **100 FP** |
| 4 — 800 FP | None | Rift Anchor frame, **250 FP**; free emblem title |
| 5 — 2,000 FP | Bound masterwork weapon, 1,500 FP | Room skin, **500 FP**, and a free master title |
| Beyond 5 | FP continues to accumulate | Optional cosmetic banner variations at **250 FP** each; no sixth power rank and no FP multiplier |

- These decorations are optional. Show their FP costs clearly so players can save for an existing weapon if they prefer.
- Personal Realm decorations should use matching materials if they require any crafting. Prefer preset decorations purchased only with FP, so they do not add a conflicting material requirement. Any crafted version must use the materials visible in its model, following report 06.
- Keep faction weapons as sidegrades within existing weapon and combat caps. Do not add permanent damage, health, XP or FP bonuses.
- Keep FP across factions separate. Do not let Credits buy FP rewards. Spending FP never lowers rank.
- Prevent FP-bought items from becoming a way to transfer goods between players. Current shop documentation allows a squadmate to pick up a dropped bound faction weapon, which remains bound; bind future faction rewards to their purchaser and prevent dropping them for another player.
- **Neon Spire rivalry:** the Orbital Salvage Union and Neon Syndicate keep separate ledgers, ranks and shops (D164). Express rivalry through dialogue, banners and different cosmetic designs. Do not remove FP from one faction when the player helps the other.

## 6. Genre matrix and Rust Lands merge — proposal

### Genre matrix

The matrix is worth keeping because D41 already defines it and it gives classes a modest home advantage. Enable it **only after** the daily cap and a new simulation.

| Class Realm against content Realm | Lantern's Rest | Rust Lands | Wacky World | Sundered Realm | Orbital Salvage content | Neon Syndicate content |
| --- | --- | --- | --- | --- | --- | --- |
| Lantern's Rest | 1.10 | 1.025 | 0.70 | 1.00 | 1.05 | 1.00 |
| Rust Lands | 1.025 | 1.10 | 0.925 | 0.775 | 0.95 | 0.90 |

These rows show the merged D145 values; keep all other existing D41 values. The lowest current value is 0.60.

- Without a cap, 1.10× would speed up the fastest faction. Test each class and each visible faction with both caps and the matrix.
- Apply the multiplier to faction contribution, and to Credits and XP from the relevant contracts and raid maps. Keep trader prices and Fusion FP unchanged (D59).
- For faction sales, determine the multiplier from the receiving faction, as the simulator does. Document this rule in the selling screen.
- Show the multiplier on drop select and offer screens. Default to 1 for an unknown or unassigned class.
- If simulation shows any faction reaching a rank earlier than today, do not enable the matrix until the owner resolves it. Narrowing the matrix would change D41 and is only an owner option.

### Rust Lands merge

| Part | Current state | Proposed completion |
| --- | --- | --- |
| Saved FP | Two saved records; shop calculations add spendable and lifetime FP | Keep both IDs and current stored values. No destructive migration is needed |
| Rank names | The two records use different rank names | Use one displayed set: **Newcomer, Trail Scout, Caravan Hand, Union Ranger, Ashfall Warden** (proposed) |
| Shops | Both shop lists are returned separately | Keep the two lists side by side under their lore names (D141) |
| Quests | Both records offer their own 3 daily and 2 weekly quests: **6 daily and 4 weekly** total | Offer one set of **3 daily and 2 weekly**, drawn from both records. Preserve quests already in progress |
| Vendors | Western data places Sheriff Hale; post-apocalyptic data places Mara Dusk and retains an old booth sign | Present Sheriff Hale with Mara Dusk at one Rust Lands vendor (D137). The hub already defines one Rustline district |
| Hub stages and Convergence | Hub stages read each record separately; Convergence adds 150 FP to each open record, giving the merged faction **300 FP** | Use combined FP for hub stages and award **150 FP once** |
| Survival quests | Match by map theme unless a quest lists its maps | Let Ashfall Union extraction quests count in the merged Rust Lands where D120 intends one world; check each quest's restrictions |

Do not remove previously earned FP from existing players.

## 7. Hidden factions — proposal

Keep hidden factions for later development, consistent with D147. Build Fusion first when the Researcher ships. All three have separate ledgers, no hub booth, no genre multiplier, and no effect on visible ranks, hub stages or the Convergence (D52). Use the existing Researcher's tent and reserved hub seams; **no new places** are needed.

| Hidden faction | Reveal | Proposed FP sources | Daily cap | Rewards |
| --- | --- | --- | --- | --- |
| **Fusion** — existing design | After 3 successful researches | **20 FP** per successful research; **10 FP** for handing in 1 rare regional material or Realm essence | **60 FP**, as D52 requires | Spend only at the Researcher on fixed, bound research-related items. Keep the second research slot tied to Fusion progress; premium slots remain on hold |
| **The Waymark Keepers** — proposed | Extract from **3 different regions** | **10 FP** for extracting from a region not used in the player's previous extraction; **20 FP** for the first extraction from each region after reveal | **30 FP** | Cosmetic map markers, lantern decorations and a title |
| **The Quiet Couriers** — proposed | Complete **5 successful extractions** that each included at least 3 containers searched unseen | **5 FP** per qualifying extraction; **5 FP** for extracting after slipping past 3 enemy packs in one raid | **30 FP** | Cosmetic footsteps effects, a dark ribbon banner and a title |

- Fusion's hand-ins are optional. Never require an essence from a Realm that is not available.
- Give the researcher purchases the same binding and power limits as other faction gear.
- Define hidden-faction progression steps only for unlocking their own rewards: proposed **0 / 60 / 180 / 360 FP**, with Fusion's second research slot at **60 FP**. These are private steps and do not count as visible faction ranks.
- The Quiet Couriers reward optional stealth without making stealth mandatory (D170). Count each qualifying action once.
- Hidden-faction hand-ins consume the submitted material and give no Credits or visible-faction FP.

## 8. Conflicts found

1. The Gilded Oath reaches rank 5 on median day 7 in the current simulation, while the documented economy band requires median day later than 7. Current rank timing also differs widely between factions.
2. The Ashfall Union's shop already combines western and post-apocalyptic FP, but quests, rank names, hub stages and Convergence rewards still treat the two records separately.
3. The Convergence pays the merged Ashfall Union 300 FP instead of 150 because it rewards every open data record.
4. Rust Lands and the genre matrix are partly incomplete: `GenreMatrix.luau` is used by the simulator but not by live rewards. Enabling its 1.10× bonus without limits would speed up existing factions.
5. `factions.md` still says only Horror is implemented and that the other six factions are stubs; all seven files are open. It also refers to the old EXTRACT logo.
6. Report 06 increases direct component drops. Several components give FP when sold, so the material change can increase FP unless it is simulated and capped.
7. Rank 4 unlocks no faction shop offer. D179 also specifies that faction ranks unlock cosmetic Rift frames, banners and room skins only; existing D34 faction shops already sell weapons and consumables. Keep those existing D34 offers and make new Personal Realm rank rewards cosmetic.
8. Faction-shop documentation allows dropped bound faction weapons to be picked up by a squadmate, which conflicts with the intent of prohibiting trading between players.

## 9. Recommendations

| Change | When |
| --- | --- |
| Fix future Convergence rewards and hub stages for the merged Ashfall Union | First |
| Add the daily FP cap and clear previews, after simulation | First |
| Share one Ashfall Union quest rotation and unify its vendor display | First |
| Simulate regional material changes against every faction | First |
| Add rank 4 and other cosmetic rewards | Next |
| Wire the genre matrix with caps applied first | Next, after simulation |
| Build Fusion with the Researcher | Later |
| Build the two other hidden factions | Later |

## 10. Open questions for the owner

1. **FP pacing:** A. Add 90 FP per visible faction per day, before the genre multiplier (recommended). B. Keep current uncapped sales and quests. C. Reduce each faction's quest rotation without capping sales. D. Use a weekly cap of 600 FP per visible faction.
2. **Ashfall Union quests:** A. Share one normal rotation across both old records (recommended). B. Keep both rotations and rely only on the shared daily FP cap. C. Alternate between the two old rotations each day. D. Replace both rotations with a larger new rotation.
3. **New rank rewards:** A. Add the proposed cosmetic rewards, especially at rank 4 (recommended). B. Add only a rank 4 cosmetic. C. Keep current rewards unchanged. D. Add material rewards at each rank.
4. **Genre matrix:** A. Enable D41 after adding caps and passing simulation (recommended). B. Enable D41 now without new caps. C. Leave the matrix disabled. D. Change D41 to a narrower range of multipliers.
5. **Hidden factions:** A. Build Fusion first, then the proposed exploration and stealth factions (recommended). B. Build only Fusion for now. C. Build all three together. D. Design two different hidden factions based on other activities.

## Sources

1. Standing — WARFRAME Wiki. <https://wiki.warframe.com/w/Standing> (checked 2026-12-29).
2. Sea of Thieves - All About Emissaries — Rare / Sea of Thieves. <https://www.seaofthieves.com/news/all-about-emissaries> (checked 2026-12-29).
3. Renown — Warcraft Wiki. <https://warcraft.wiki.gg/wiki/Renown> (checked 2026-12-29).
4. Fallout: New Vegas Reputations — The Fallout Wiki. <http://fallout.wiki/wiki/Fallout:_New_Vegas_Reputations> (checked 2026-12-29).

Checks skipped: full completion of the simulation's later sections; dedicated simulation of a merged Ashfall Union or the proposed daily cap; live player data; phone and Xbox playtests.
