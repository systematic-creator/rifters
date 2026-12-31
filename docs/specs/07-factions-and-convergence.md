# Rifters spec 07: Factions and Convergence

**Status:** Approved by the owner on 2026-12-30 (D393, Game Bible rev 63)
**Provisional approval:** 2026-12-29 evening AKST, under the owner's overnight authority (D327). The lead's recommended answer is applied to each open question in [§15](#15-open-questions-with-the-answers-applied). The owner can overturn any of them in the morning. Build listings follow the split in §17.
**Date:** 2026-12-29 · **Checked against:** Game Bible rev 59, decisions D1 to D351 · **Updated:** 2026-12-30, owner decisions D382 (Game Bible rev 62); **Updated:** 2026-12-30, approved by the owner with D387 (Game Bible rev 63, D393)
**Scope:** The six visible factions and the merged Ashfall Union, slow faction progression, the weekly FP cap of 600 per faction, genre FP multipliers after the cap, faction ranks and rank rewards (better faction loot and gear access, faction-tied gear, rank cosmetics, Credits on rank up), the Convergence requirement, chapters, map rule, ritual and reward, hunted-contract marks, and the rule that boosters never give FP.

*Sources: D20, D29, D34, D41, D52, D59, D75, D110, D120, D132, D136, D137, D141, D145, D164, D167, D179, D181, D204, D208, D209, D210, D211, D218, D239, D240, D244, D256, D257, D258, D288, D292, D297, D300, D313, D323, D327, D333, D339; PR #60 (hunted-contract marks in the raid tracker); PR #70 (Convergence pays the merged Ashfall Union 150 FP once); [spec 05](05-loot-gear-and-economy.md) (provisional); [spec 06](06-combat-raids-and-loss-protection.md) (provisional); [research 09](../research/09-factions-and-fp-pacing.md); [research 17](../research/17-retention-and-live-ops.md); [research 24](../research/24-owner-decisions-consistency-check.md); [`games/extract/docs/convergence.md`](../../games/extract/docs/convergence.md).*

## Reading guide

- **What changes for players:** each faction gives at most 600 FP a week, so faction ranks stay slow; the faction panel shows how much FP is left this week; faction ranks give cosmetics, better faction gear and Credits; the Convergence opens once any three factions reach rank 4; adding maps never makes an active Convergence longer; active hunted contracts keep their `Hunted · ` mark in the raid tracker.
- **Numbers:** every amount below is a proposal unless marked **[fixed]**. Amounts marked **[sim]** must be checked by the economy simulation before release (D297).
- **Lead decision under owner authority** marks an answer the lead applied under D327. It stands until the owner changes it.
- Player-facing text says **FP** (Faction Points). Internal fields and keys stay `cp`, `cpTotal` and `rewards.cp`.
- Code paths are relative to `games/extract/`. `shared/` means `shared/src/shared/`.
- No asset IDs are introduced.

## 1. Goals and scope

**In scope:** the items in the scope line above.

**Out of scope:** faction rank gear pieces as items, gear conversion and the Combat gear gate on rank rewards (spec 05 §9, provisional; its L9 listing builds the gear side), contract objectives and main questlines (spec 8), the post-extraction readout of FP gains (spec 9, D208), faction panel layout (spec 10), and paid boosters and cosmetics (spec 11). Hidden factions (D52) stay deferred (D147); this spec only keeps their existing rules.

## 2. Factions today

- **Six visible factions across five Realms** (D136, D164): The Lantern Wake (Lantern's Rest), the Ashfall Union (Rust Lands), The Gilded Oath (Sundered Realm), The Toon Brigade (Wacky World), and in Neon Spire the Orbital Salvage Union and the Neon Syndicate, which stay separate rival factions with their own ledgers, ranks and shops. Seven data records remain in `shared/Factions/`; the Rust Caravan (`postapoc`) and the Dust Creek Outfit (`western`) are one faction, the Ashfall Union (D120, D132).
- **Ranks:** 5 ranks at **0 / 100 / 300 / 800 / 2,000 lifetime FP**. Spending FP never lowers a rank. Rank thresholds stay [fixed, D209].
- **FP sources:** selling a faction's genre items (0.2 FP per Credit of value), daily and weekly faction quests, contracts, boss knockdown pots, and the one-time Convergence reward.
- Faction shops sell genre-exclusive goods for that faction's own FP, gated by rank; FP-bought weapons are bound (D34). Bound items cannot be picked up by squadmates (D300).
- **Faction progression stays slow** [fixed, owner rule 2026-12-06; D75, D132]. Do not add FP sources, lower thresholds, raise the FP per Credit rate or inflate quest rewards. `economy.md` treats rank 5 in roughly 7 to 26 days as the fastest acceptable.

## 3. Weekly FP cap

- **FP is capped at 600 per faction per week** [fixed, D209]. Rank thresholds stay.
- **All FP sources for a faction count toward its cap:** sales, faction quests, contracts and knockdown FP. The existing contract limit of 120 FP per day across contracts stays and applies inside the weekly cap.
- **The cap applies before the genre multiplier** (D41, D292 lead interpretation). See §4.
- **The Convergence's one-time FP reward is outside the weekly cap** [fixed, D292].
- There is no global cap across factions, and unused allowance does not carry over to the next week.
- The Ashfall Union counts **once**: its two saved ledgers share one weekly allowance, and their lifetime FP is added together for rank (D132).
- *Lead decision under owner authority (D344):* the week is a **fixed UTC week that starts Monday 00:00 UTC**, the same clock as the contract caps, which are per UTC day. The faction panel shows the reset in the player's local time.
- *Lead decision under owner authority (D345):* when a gain would pass the cap, the player still gets the **full Credits and items**, and only the **remaining FP**. The reduced FP is **shown before the player confirms** a sale, and the player can keep the item for the next week. Completed quests can be claimed for **7 days**, so a player can wait for the reset.
- The weekly counter is saved per profile as an optional field: the week number and FP counted per faction. It is written in the same profile save as the FP itself, so a retry cannot count twice.

### 3.1 Pacing under the cap

Fastest possible pace at 600 FP a week (about 85.7 FP a day), before any genre multiplier:

| Rank | Lifetime FP | Fastest, weeks | Fastest, days |
| --- | --- | --- | --- |
| 2 | 100 | 0.17 | about 1.2 |
| 3 | 300 | 0.5 | about 3.5 |
| 4 | 800 | 1.33 | about 9.3 |
| 5 | 2,000 | 3.33 | about 23.3 |

Most players earn less than the cap, so real times are longer. The weekly cap limits the fastest factions; slower factions such as The Toon Brigade reach it less often. All pacing is **[sim]**.

## 4. Genre FP multipliers

- **The D41 genre FP multipliers go live after the FP cap and a simulation** [fixed, D210]. `GenreMatrix.luau` holds the D41 and D145 values but is not used by live rewards today.
- The multiplier applies to faction contribution, and to Credits and XP from contracts and raids on that genre's maps; trader prices and Fusion FP are unchanged (D41, D59). For faction sales, the multiplier comes from the receiving faction.
- Because the cap applies first, an own-genre pairing (1.10) can earn up to 660 FP a week, and a hostile pairing (0.60) up to 360.
- The multiplier is shown on the drop select and faction offer screens. An unknown or unassigned class uses 1.
- **Simulation gate:** the simulation runs each class against each visible faction with the weekly cap and the matrix. If any faction reaches a rank earlier than it does today without the cap, the matrix stays off until the owner decides. Narrowing the matrix would change D41 and is only an owner option. **[sim]**
- Region tiers never speed up FP (spec 05 §11).

## 5. Faction ranks and rank rewards

Faction ranks give **cosmetic rewards** [fixed, D256], especially at rank 4, and also **access to better faction loot and gear**, **faction-tied gear rewards** and **Credits on rank up** [fixed, D257]. Rank-up Credits stay inside the income caps and these rewards give **no FP**.

| Rank | Lifetime FP | Existing offers (D34) | Cosmetics (research 09, D256) | Gear and Credits (D257, D333) |
| --- | --- | --- | --- | --- |
| 1 | 0 | Sell eligible items, complete quests | none | none |
| 2 | 100 | Utility consumable, beam colour (150 FP) | Free faction title | Better faction gear unlocked in the shop |
| 3 | 300 | Bound signature weapon (350 FP) | Small Personal Realm banner (100 FP) | One faction-tied gear piece |
| 4 | 800 | none | Rift Anchor frame (250 FP), free emblem title | Better faction gear unlocked in the shop |
| 5 | 2,000 | Bound masterwork weapon (1,500 FP) | Room skin (500 FP), free master title | One faction-tied gear piece |

- *Lead decision under owner authority (D333, spec 05):* faction shops unlock better faction gear by rank, with one faction-tied gear piece at ranks 3 and 5, and Credits on rank up. A reward above the player's Combat level is kept and shown as locked (spec 04 §6).
- *Lead decision under owner authority (D346):* rank-up Credits are **250 at rank 2, 500 at rank 3, 1,000 at rank 4 and 2,000 at rank 5**, paid once per faction per rank, inside the income caps, **never FP** **[sim]**.
- Cosmetic decorations are optional and cost FP, so players can save for a weapon instead. Personal Realm rank rewards stay cosmetic only (D179).
- Faction weapons stay sidegrades inside the weapon and combat caps. Ranks never add permanent damage, health, XP or FP bonuses.
- Rank rewards are bound to the player who earned them and cannot be dropped for another player (D300).
- The Neon Spire rivals keep separate ranks. Helping one never removes FP from the other; rivalry shows in dialogue, banners and cosmetic designs.
- Prestige keeps faction FP and ranks (spec 03 §10.2).
- Each rank-up reward is granted once and recorded per faction and rank, so a reload cannot pay it twice.

## 6. The merged Ashfall Union

- Existing progress in the two old ledgers is added together (D132), and internal ids stay.
- The shop keeps both old lists side by side (D141), at one vendor: Sheriff Hale with Mara Dusk (D137).
- *Lead decision under owner authority (D347):* the Ashfall Union offers **one shared rotation of 3 daily and 2 weekly quests**, drawn from both old records, instead of 6 daily and 4 weekly. Quests already in progress are kept until they finish or expire.
- Hub stages and the Convergence read the combined FP, and the Convergence pays the merged faction **150 FP once** (PR #70, merged).
- Proposed displayed rank names: Newcomer, Trail Scout, Caravan Hand, Union Ranger, Ashfall Warden (research 09).

## 7. The Convergence

### 7.1 Unlock

- **The Convergence requires any three factions at rank 4** [fixed, D211], replacing every open faction. Hidden factions never count (D52). The Ashfall Union counts once, using its combined lifetime FP.
- **Each player is checked separately, using only their own faction points** [fixed, D382, owner 2026-12-30]. A player can start the Convergence only when that player's own FP puts at least three visible factions at rank 4, counting each visible faction once. Another player's FP never unlocks it, so a friend cannot carry a player in. Each player's own Convergence progress stays personal.
- ~~The unlock used the highest FP present on the server (D29, D292 lead interpretation, D348): any player present in the hub could meet a faction's rank.~~ **Superseded by D382.**
- *Lead default (D382):* the server checks the player's own FP again before that player receives the Convergence completion reward. Saved progress and already completed Convergences are kept. Players who already finished can still help others at the ritual (D350). Hub faction growth stages still use the highest FP present (D29).
- The hub shows each player which visible factions count **for that player** and how many of the three that player has met (D382).

### 7.2 Chapters

- **Three Fronts:** extract alive from the required maps. **Hold the Line:** defeat 8 bosses. **Tribute:** 20,000 Credits and 3 rare-or-better items. **Ritual:** a 45 s co-op charge at the rift pillar, at least 2 players live and 1 on Dev.
- **New maps mid-Convergence [fixed, D258]:** if maps are added while a player is in chapter 1, **any maps count, up to the same number** required when they started.
- *Lead decision under owner authority (D349):* when a player starts chapter 1, the game saves the **number of registered maps at that moment** as that player's required count. Each distinct map the player extracts from counts once, and any registered map counts, including maps added later. Players already in chapter 1 when this ships get the current registered count saved, and a completed chapter is never taken away. Completed players stay complete.

### 7.3 Ritual with few players

- ~~*Lead decision under owner authority (D350):* the ritual **keeps its two-player minimum** outside Dev. When an eligible player waits alone at the rift pillar, the hub shows **"A Convergence ritual is waiting"**.~~ *(Superseded by D387.)* Players who already finished can keep helping.
- **Owner decision (D387, 2026-12-30):** a solo eligible player **can do a longer solo Convergence ritual**. *Lead default:* the ritual takes **45 s** with two or more charging players and **90 s** for one player. Progress is kept as a fraction, so a second player joining speeds up the rest. A lone player sees a notice that the ritual works alone and takes longer, not that it needs two players. The merged notice from PR #94 (OT-447) needs a follow-up. The unlock still counts only each player's own FP (D382).

### 7.4 Reward

- **Reward:** 1 legendary and 2 epic existing items, plus **150 FP once per open visible faction**, with the merged Ashfall Union paid once (PR #70). The reward is paid once per player.
- **The one-time FP reward is outside the 600 FP weekly cap** [fixed, D292]. It still adds to lifetime FP and can raise a rank.
- The hub evolves and stays evolved on that server.
- After the Convergence, completed players can place a cosmetic Convergence Lantern trophy in their Personal Realm, help others at the ritual, or keep working on prestige, skills and regions (research 17). None of these repeats the payout.

## 8. Contracts, hunted marks and quests

- Contracts offer **more contracts with smaller rewards** inside the income caps (D218).
- **Hunted-contract marks (PR #60, merged):** the contract board warns "You will be hunted" before a survive contract is taken, and in the expanded raid tracker an active hunted contract's detail line starts with `Hunted · `. The mark is never red, because red stays reserved for the chase. Done, lost, expired and off-map contracts show no mark.
- The opt-in "survive while hunted" contract stays after forced boss lures are removed (D244, D339). This spec keeps the marks as they are.
- Quest rewards stay semi-random and shown as a range (D110).

## 9. Hidden factions

- Three hidden factions, each with its own ledger; **Fusion** is first (D52). Hidden-faction development stays deferred (D147).
- Fusion FP is capped at 60 a day, spent only at the Researcher, never multiplied, and never counts for ranks, hub stages or the Convergence unlock.
- Hidden factions never appear in the faction panel, tag filters or counts before they are revealed (spec 01).

## 10. Boosters and paid items

- **Boosters are XP and resource boosters only; there are no FP boosters** [fixed, D181]. Squad boosters also cover XP and resources only, never FP (D239).
- Every player gets one free tier I XP booster and one free tier I resource booster each week (D240). Neither changes FP.
- Bound booster Cloth cannot be sold for FP. Prestige bonuses never give FP (D204, D313). Codex rewards give titles and small Credits, never FP (D288).
- Every product stays disabled until sys_owner approves it (D181).

## 11. Economy simulation

- The simulation adds the weekly FP cap, the genre multipliers after the cap, rank-up Credits, the Convergence tribute and reward, and the Ashfall Union merge (quick fix 50).
- It reports days to ranks 2 to 5 per visible faction for steady and casual players, how often each faction hits the weekly cap, and rank-up Credits against the income caps. **[sim]**
- Faction-eligible materials from the crafting changes (spec 02) and salvage are included, because selling them gives FP.

## 12. Saves

- New optional profile fields: weekly FP counted per faction and week number, rank rewards granted per faction and rank, and the Convergence chapter 1 required map count.
- Any migration is versioned, keeps both Ashfall Union ledgers and all earned FP, and is reviewed by the lead. No saved FP or rank is ever lowered.

## 13. Phone and Xbox

- The faction panel shows rank, lifetime FP, FP left this week and the reset time in local time, in one column on phone, with large text (D262).
- Reduced FP at the cap is shown as text before confirming, not by color alone.
- The Convergence panel shows the three-faction requirement, chapter progress and the required map count as text. Xbox uses the 10-foot layout and controller focus order.
- The hunted mark stays at the start of the tracker line, because the line is cut off at the end on a phone.

## 14. Concerns

- The weekly cap of 600 is well below today's uncapped income for the fastest factions, so some players will notice slower FP. That is the point of slow faction progression, but the panel must explain the cap clearly.
- *(Superseded 2026-12-30, D382:)* ~~The "highest FP present" unlock (D348) lets a player start the Convergence because of another player's ranks.~~ Only each player's own FP unlocks the Convergence. With slow faction progression, some players will wait longer before they can join a friend's Convergence.
- Rank-up Credits and personal container loot both add Credit income; the simulation must check them together.
- Factions whose Realms are not released yet still count toward "any three". With any three, this should not block anyone, but the hub should show which factions can be progressed today.

## 15. Open questions, with the answers applied

Under D327 the lead applied the recommended option (A) to each question. The owner can overturn any answer in the morning.

### Q1. When does the weekly FP cap reset?

- A. A fixed UTC week starting Monday 00:00 UTC, shown in the player's local time (recommended, applied, D344).
- B. A rolling 7 days from each player's first FP gain of the week.
- C. A fixed week starting Monday in each player's local time.

### Q2. What happens when a gain would pass the weekly FP cap?

- A. Full Credits and items, only the remaining FP, with the reduced FP shown before the player confirms, and completed quests claimable for 7 days (recommended, applied, D345).
- B. Refuse the sale or claim until the next week.
- C. Pay the full FP and subtract the excess from next week's allowance.

### Q3. How much Credits should a faction rank up give?

- A. 250 at rank 2, 500 at rank 3, 1,000 at rank 4 and 2,000 at rank 5, once per faction per rank, inside the income caps, never FP (recommended, applied, D346).
- B. A flat 500 Credits at every rank from 2 to 5.
- C. No rank-up Credits; ranks give gear access and cosmetics only.

### Q4. How should the merged Ashfall Union offer quests?

- A. One shared rotation of 3 daily and 2 weekly quests drawn from both old records (recommended, applied, D347).
- B. Keep both old rotations and rely only on the shared weekly FP cap.
- C. Alternate between the two old rotations each day.

### Q5. Whose faction ranks unlock the Convergence?

- A. ~~The highest FP present on the server, as today (D29, D292), counting each visible faction once (previously applied, D348).~~ **Superseded by D382.**
- B. Only the starting player's own ranks in any three factions.
- C. Each player's own ranks, checked separately for each player (**owner decision, 2026-12-30, D382**).

### Q6. How is the chapter 1 map count kept when maps are added?

- A. Save the number of registered maps when the player starts chapter 1; any maps count toward it, including new ones (recommended, applied, D349).
- B. Save the list of maps registered at the start, and count only those maps.
- C. Change chapter 1 to three extractions from any maps.

### Q7. How should the Convergence ritual work when a player is alone?

- ~~A. Keep the two-player minimum and show "A Convergence ritual is waiting" (recommended, applied, D350).~~ *(Superseded.)*
- **Owner answer (D387):** C. Allow a longer solo ritual; lead default 90 s solo against 45 s with two or more players.
- B. Let any hub player help, even without finishing earlier chapters.
- C. Allow a longer solo ritual after waiting.

## 16. Cross-check

| Decision | Where handled |
| --- | --- |
| D20, D34 faction data and shops | §2 |
| Owner rule 2026-12-06, D75, D132 slow faction progression | §2, §3 |
| D209 600 FP per faction per week | §3 |
| D210 genre FP multipliers after the cap and a simulation | §4 |
| D41, D59, D145 genre matrix | §4 |
| D256 rank cosmetics; D257, D333 rank gear and Credits | §5 |
| D120, D132, D136, D137, D141 Ashfall Union merge | §6 |
| D211 any three factions at rank 4; D52 hidden factions | §7.1, §9 |
| D258 new maps mid-Convergence | §7.2 |
| D292 Convergence reward outside the weekly cap; PR #70 Ashfall paid once | §3, §7.4 |
| D244, D339 hunted contracts; PR #60 hunted marks | §8 |
| D181, D239, D240 boosters never give FP | §10 |
| D208 readout shows FP gains | §1 (spec 9) |
| D327 overnight authority | Status, §15 |

No conflict with D1 to D342 was found. Research 09's proposed 90 FP daily cap gives way to the owner's weekly cap (D209). Research 17's proposal to freeze each player's required map list gives way to D258's "any maps, same count".

## 17. Build listings

Each is Size S or M. Posted after this spec under D327, staged by dependency.

| # | Listing | Size | Scope | Depends on | Auto-merge |
| --- | --- | --- | --- | --- | --- |
| F1 | Weekly FP cap, part 1: pure weekly allowance rules | M | §3. | Spec 7 approved (D393) | no (economy) |
| F2 | Weekly FP cap, part 2: sales, quests, contracts and knockdown FP | M | §3. | F1 | no (economy, saves) |
| F3 | Faction panel: FP left this week, reset time and cap preview | S | §3, §13. | F2 | yes (UI only) |
| F4 | Genre FP multipliers after the weekly cap, behind a flag | M | §4. | F2 | no (economy) |
| F5 | Faction rank rewards: cosmetics record and rank-up Credits | M | §5. | F1 | no (economy, saves) |
| F6 | Ashfall Union: one shared quest rotation and combined weekly allowance | M | §6. | F2 | no (economy) |
| F7 | Convergence unlock: any three visible factions at rank 4 | M | §7.1. | Spec 7 approved (D393) | no (hub) |
| F8 | Convergence chapter 1: saved map count, any maps count | S | §7.2. | F7 | no (saves) |
| F9 | Convergence ritual waiting notice | S | §7.3. | F7 | yes (UI only) |
| F10 | Faction and Convergence economy simulation | M | §11. | F2, F4, F5 | no (economy) |

Checks skipped: economy simulation; phone and Xbox playtests.
