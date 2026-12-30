# 17 — Retention, endgame and live-ops: return loops, the Convergence and updates

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](../../games/extract/docs/DECISIONS.md). Building waits for signed-off specs.
>
> - **D292 Convergence reward outside the FP cap.** The Convergence's one-time FP reward is a **one-time milestone outside the 600 FP weekly cap** (D209). *Lead interpretation, pending owner change:* the D211 check keeps D29's existing "highest FP present on the server" rule, and the weekly cap applies before the genre multiplier, as D41 does for daily caps.
> - **D294 Variant queue fallback.** *Lead interpretation, pending owner change:* queue screens **show how many players are waiting** and keep Launch Now easy to find. After a wait, a **variant queue can merge into the normal queue**. The wait length is set in the spec, players see that the merge happened, and merging never launches a partly filled queue on its own (D263).

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D211 Convergence faction requirement.** The Convergence requires **any three factions at rank 4**, replacing every open faction. Hidden factions still never count (D52). *(2026-12-29: see D292.)*
> - **D258 New maps mid-Convergence.** If maps are added while a player is in Convergence chapter 1, **any maps count, up to the same number** required when they started.
> - **D272 Community goals.** Community goals use a **global counter with cosmetic rewards**. This needs cross-server storage; targets still need owner approval (D125).
> - **D273 Separate variant queues.** Normal and variant versions of a map have **separate queues**. *Lead interpretation, pending owner change:* show how many players are waiting in each queue. *Design note:* this splits a small player pool, more so with manual-only launch (D263). *(2026-12-29: see D294.)*
> - **D274 Update cadence.** Planned updates ship **every two weeks**. *Lead interpretation, pending owner change:* four weeks is the fallback if quality slips.
> - **D275 Retention goals.** Set **no retention goals until measured**.

**Target file:** `docs/research/17-retention-and-live-ops.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `1538e3d`, Game Bible rev 49, published reports 01–12 and reports 13–16. This report responds to sys_owner's request for a full research pass. New features remain on hold until the pass ends and sys_owner signs off. All new numbers, names and dates below are proposals.

## Summary

- Let one raid advance several goals at once. Reuse existing quests, levels, crafting and Personal Realms instead of adding parallel reward tracks.
- Move the Convergence rules into a maintained document. Count the merged Ashfall Union once for unlocking and rewards.
- After a quiet first two weeks, publish one planned update every four weeks. Rotate featured variants only after ordinary raids are stable.
- Use optional, recurring community celebrations under D167. Never let them control region access.
- Measure a baseline before treating any retention target as fixed. Avoid streaks, expiring earned rewards and pressure notifications.

## 1. What ships today versus what the docs say

| Area | Current main | Docs and decisions |
| --- | --- | --- |
| Convergence unlock | Requires at least five open faction records and rank 4 in every open, non-hidden record, using the highest standing among players present. Seven faction files are marked open [1, 2, 3] | Six visible factions are approved across five Realms. The two Rust Lands records are the merged Ashfall Union [4, 5] |
| Convergence progress | Extract from every registered map, defeat eight bosses and extract, pay 20,000 Credits and three rare-or-better items, then complete a 45-second ritual. Outside the Dev universe the ritual needs two players [6, 4] | Bible 3.9 agrees on these steps and moves the ritual to the central rift pillar in the new hub [7] |
| Convergence reward | One legendary, two epics and 150 FP per open faction record, once per player. The merged Ashfall Union therefore receives 300 FP [4, 5] | Report 09 proposes 150 FP once per visible faction, keeping previously earned FP [5] |
| Documentation | Convergence mechanics remain in sections 8 and 9 of an archived document [4] | Those sections still hold until the new hub is re-specified [4] |
| Titles | Cosmetic titles derive from character and skill levels; the code notes that displaying and choosing them is follow-up work [8] | D81 calls for visible progression feedback [9] |
| Variants and community goals | No rotating variant or community counter was found in runtime code | Bible 4 plans rotating weekly variants. D167 makes community goals optional bonuses or cosmetics [10, 11, 9] |
| Releases | Releases require owner approval, phone checks and a recorded rollback version [12] | D66 keeps the full scope, including bases, the full hub, later skill slots and levels above 50 [9] |

## 2. Reference comparison: verified facts

| Reference | Verified fact | Use for Rifters (opinion) |
| --- | --- | --- |
| Deep Rock Galactic | Added the ability to reactivate previous seasons and play them at the player's own pace; seasonal cosmetics remain earnable for free [13] | Make past Rifters cosmetic rewards obtainable again |
| Warframe | Nightwave rewards players for completing challenges. Missed weekly challenges can return as recovered challenges later [14] | Offer short sessions and longer weekly choices. Let unfinished goals return |
| Fortnite | Added a Battle Royale limited-time mode in its version 6.30 update, built around protecting one of two team objectives [15] | Temporary modes can refresh a game, but separate queues would split Rifters' small population |
| Fall Guys | Removed levels from its regular rotation for periods through vaulting. It ended that process with an update that restored a broader set of levels [16] | Keep every unlocked Rifters region available. Feature extra variants without removing normal destinations |
| Roblox | Advises comparing D1, D7 and D30 with similar games and watching retention after updates [17, 18] | Use Roblox's similar-game benchmarks after release |
| Roblox events | Experience events appear on the game page; players can opt into a notification. Roblox says the best events run 7–30 days [19] | Announce one main event at a time, for at least a week |
| Roblox benchmark data | A search excerpt from GameAnalytics' 2026 report gives median D1, D7 and D30 retention of 10.3%, 1.6% and 0.5% for the large Roblox games it studied [20] | Treat as outside context only; it is not Rifters data and the full report was not opened |

## 3. Return loops — proposal

**Core loop:** prepare in the hub → raid with a goal → fight or sneak for loot → extract and bank → spend time on one hub activity → choose the next goal. Show a clear visible level-up, XP and damage feedback under D81, respecting reduced-motion settings. Keep plain rarity names.

| Time scale | Proposed goal | How it advances | Reward |
| --- | --- | --- | --- |
| Every raid | Extract with useful loot or finish one quest step | Normal play in any unlocked region | Existing extracted loot and generic XP |
| Daily | One chosen daily quest or contract for a faction the player cares about | Reuse report 13's consolidated choices; no requirement to visit every faction | Existing rewards and caps |
| Weekly | Finish a weekly quest, or play two raids in different unlocked regions | Any eligible raid counts. The second option is a tracking goal only, with no extra payout | Existing weekly reward; optional cosmetic progress only after simulation |
| Monthly | Advance a region main questline, build one Personal Realm project, or reach a skill milestone | Persistent progress that does not reset at month end | Personal region unlocks under D167, crafted buildings and cosmetic titles |
| Long term | Complete the Convergence | See section 4 | Existing one-time Convergence reward |
| After the Convergence | Collect trophies, help other players finish rituals, try featured variants | Existing regions and hub | Earned cosmetics and titles |

The hub shows **one tracked goal** and offers up to two alternatives in a small menu. A player returning after a week should see saved progress first.

Use report 13's limits: 3 contract payouts a day, 12 a week, 600 Credits and 120 FP per day from contracts before the genre multiplier, plus report 09's proposed 90 FP per visible faction per day. Keep completed repeatable rewards claimable for at least the proposed 7 days. Do not make a monthly reward an additional layer of FP.

Materials continue to match what a build is made of. Regions, Realms, mobs and bosses keep their different materials, and every region still drops some of each common material. Returning to an earlier region therefore remains useful. Keep D142's rule that the reward taper is permanently off on the highest live tier.

## 4. Endgame: the Convergence — proposal

**Maintain one rules document.** Copy the still-valid Convergence sections into a current document after owner approval. Keep internal IDs such as `three_fronts` and `drive_off`. The archived visual plan should not be read as requiring the old islands.

**Merged factions.** Count each visible faction once. For Ashfall Union, compare the combined lifetime FP of its two existing records with the rank 4 threshold, 800 FP. Calculate each player's combined value first, then take the highest combined value in the hub. Award 150 FP once to one canonical existing record for that visible faction. Do not remove FP already granted to completed players.

**Unreleased Realms.** Cartoon, science-fiction and cyberpunk faction records are marked open even though their Realms are not all registered [3, 10]. Show the player exactly which visible factions are missing from the current hub. Keep the existing requirement initially. If playtests show that factions without a released Realm prevent the Convergence, use the owner option below to require only visible factions tied to released Realms. Any change to the minimum faction count must be reviewed at the same time.

**Keep progress stable.** Save the list of required maps when each player starts. If a newly released map is added later, an active player's chapter should still use the list captured at the start. For players already active before this change, capture the current list during migration and never take away a completed chapter. Completed players remain complete.

**Ritual with few players.** Keep the cooperative ritual and the existing reward. In the hub, show a fixed message when an eligible player is waiting at the Central Rift: **A Convergence ritual is waiting**. Let finished players continue helping, as they do now. If a solo player can never find a partner, the owner can choose the clearly marked fallback in section 10.

**After the Convergence.** Keep the Convergence itself once per player. Give completed players a choice:
- place an earned **Convergence Lantern** trophy in their Personal Realm, a fixed primitive cosmetic granted once;
- help other players at the hub ritual;
- work on Personal Realm prestige, skills and other regions;
- join featured variants and optional community celebrations.

None of these repeats the original FP or item payout. Preserve character progression and existing prestige rules from report 08 [21]. When a later major Realm releases, consider a separate optional story chapter only after review; do not reset the completed Convergence automatically.

## 5. Events and variants: a sustainable calendar — proposal

**Cadence.** Use one planned content update every **4 weeks**. Small fixes can ship sooner through the normal release process. Keep the full D66 scope; this cadence schedules maintenance and post-launch variety and does not remove approved launch features.

| Relative week | Update | Player-facing activity | Team focus |
| --- | --- | --- | --- |
| Launch | Full approved launch | Normal raids, main questlines, daily and weekly quests, Personal Realms and Convergence | Monitor saving, teleports and onboarding |
| 2 | Fixes only | Same content | Fix the most common problems |
| 3 | No new content | Show one optional featured **existing** region in the hub; no loot change | Measure which regions players choose |
| 4 | Update 1 | First community celebration, local to each hub server | Enable only after testing |
| 5–7 | Fixes as needed | Alternate celebration weeks with quiet weeks | Prepare first variant |
| 8 | Update 2 | First rift-storm variant: **corrupted**, one genre overtaken by another | Test on Android and Xbox and run economy simulation |
| 9–11 | Fixes as needed | Week 9: corrupted variant; weeks 10–11: normal raids | Review performance and participation |
| 12 | Update 3 | Later variant only if the first was stable: **split**, then **fusion**, then **chaos** in subsequent cycles | Reuse tested content; return an earlier cosmetic for players who missed it |

This calendar does not schedule new places. Wacky World and Neon Spire follow their existing release conditions and owner approvals.

**Variants.** Build variants inside existing places. Feature at most **one variant on one map** at a time. Make that week's variant the version played by everyone entering that map, announced before Ready, so the map keeps a single queue. Other maps remain normal. Show the variant and one sentence explaining it before launch. Freeze the choice when a raid starts, so a weekly change never alters an active raid. Keep all region unlocks, content rules and D142. Variants change appearance and eligible enemy mix without adding income.

**Community celebrations.** Proposed name: **Lantern Gathering**. During one celebration week, each hub server counts successful extractions once when players return. After **10** such extractions, the hub displays extra primitive lanterns for **30 minutes**. Players who were away miss no power or access. If counting returns proves unreliable, use a scheduled hub decoration with no counter.

This local version changes the earlier D125 design of counting extractions across servers; list that choice for the owner. A global counter is a later option and needs owner approval for its target and storage, as D167 states [9]. Avoid targets based on tens of thousands of extractions until population is known.

Reward the first community celebration with the shared hub display only. Later, a returning player who contributed at least one extraction could choose one fixed earned cosmetic. Give the cosmetic a future return opportunity. Keep community counting separate from in-raid random events, consistent with the quest design [11]. No community goal unlocks a region.

Keep report 13's in-raid event schedule unchanged: rare events replace Rift Challenges, there is one combat encounter at a time, and events pay no direct FP. Paid offers are outside this report; any future offer must still follow D181 and Bible 14.

**Release routine.** For each update, use the existing release checklist, include event start and end times in UTC with local display in game, and provide a switch that returns players to normal raids. Test rollback compatibility before changing saved data, because rolling back code does not undo saved-data changes [12]. If the team misses an update, skip or repeat an old celebration rather than shipping untested content.

## 6. Metrics — proposal

| Metric | Initial proposed target | How to measure and respond |
| --- | --- | --- |
| D1 retention | **12%** initial goal; review after baseline | Share of a new-player cohort returning the next day [18]. If below target, inspect report 16's onboarding funnel |
| D7 retention | **3%** initial goal; review after baseline | Return on day 7 [18]. Check first-week deaths, quest progress and time to understand crafting |
| D30 retention | **1%** initial goal; review after baseline | Return on day 30 [18]. Check access to later regions, crafting and Convergence participation |
| First regular extraction | No fixed target before baseline | Separate all-player milestone from report 16, including players who skipped the tutorial |
| Second regular raid | No fixed target before baseline | Share starting another regular raid after returning to the hub |
| Weekly returning players | No fixed target before baseline | Compare consecutive weekly cohorts in Roblox analytics |
| Convergence completion | No fixed target before baseline | Log chapters 1 and 2, currently missing from analytics, alongside chapters 3 and ritual events [22]. Measure time spent waiting for a ritual partner |
| Variant participation | No fixed target before baseline | Compare extraction and death rates, disconnections and performance with normal weeks on the same map |
| Economy and fairness | Within report 13 and existing event limits | Run economy simulation before reward changes; watch Credits and FP generated per player |
| Health | No acceptable increase in save loss | Check crashes, failed teleports, disconnects and save errors after every release |

The three retention numbers are **proposed starting goals**, informed by the external medians above [20]. They are not Roblox requirements or measured Rifters results. Roblox recommends comparing against similar games [17]. Collect at least **4 weeks** of cohorts where possible; D30 cannot be read until a cohort is 30 days old. If a cohort has fewer than **100** new players, label the result as low confidence. Replace these goals with a baseline and the similar-game benchmark once available. Do not add analytics fields containing personal or device data [22].

## 7. Healthy engagement — proposal

- **No login streaks.** Missing a day never removes progress, reduces rewards or breaks a bonus.
- **No lost earned rewards.** Main quest progress never expires. Keep completed rewards available through a generous claim window; consider making all completed rewards non-expiring if storage allows.
- **Recurring cosmetics.** Announce that event cosmetics return in later cycles. Do not make regional access, essential materials or power depend on attending an event.
- **A good stopping point.** The results screen can say **Loot banked. Your progress is saved.** Offer one next goal without a countdown.
- **Quiet notifications.** Use optional Roblox event notifications for major updates only, at most one planned announcement per week. Never send messages implying that rewards or progress will be lost.
- **Returning players.** Show a short summary of saved goals after an absence. Do not offer escalating rewards that pressure players to stay longer.
- **Solo and squads.** Most goals must work solo. Keep the Convergence ritual as the explicit cooperative exception.
- **Protect younger players.** Follow Roblox parental controls and content rules. Keep celebrations 13+, alcohol-free and without gore. Show paid offers only under Bible 14, and never link a purchase to recovering missed progress.

## 8. Conflicts found

1. The current Convergence rules still live in the archived hub-world document.
2. The Convergence checks each faction record separately and grants the merged Ashfall Union 300 FP instead of 150.
3. Seven faction records are marked open, including factions for Realms not yet registered, and the Convergence requires rank 4 in every open non-hidden faction.
4. Adding a registered map increases the extraction requirement for an active Convergence player, because chapter 1 checks the current map list.
5. The Convergence ritual requires two players outside Dev, which can block completion when few players are online.
6. D125 describes community goals as server-wide extraction counts, while D167 leaves the repurposed goals' targets and storage for owner approval.
7. Analytics still do not record completion of Convergence chapters 1 and 2.

## 9. Recommendations

| Order | Change |
| --- | --- |
| **First** | Move current Convergence rules into a maintained document; merge Ashfall Union checks and future rewards without reducing existing balances |
| **First** | Preserve active Convergence progress when new maps are added; show a clear hub message when a ritual is waiting |
| **First** | Complete Convergence analytics and collect baseline retention |
| **First** | Launch with existing daily, weekly and long-term goals; use the first two weeks for fixes |
| **Later** | Add earned Convergence trophy and a local optional community celebration |
| **Later** | Add the first map variant, then rotate variants and recurring cosmetics on a four-week update cycle |
| **Later** | Consider a global community counter only with owner-approved targets and storage |

## 10. Open questions for the owner

1. **Convergence factions:** A. Keep all open visible factions, merging Ashfall Union into one (recommended for preserving current rules). B. Require only visible factions whose Realms are released, adjusting the minimum count. C. Require the starting player's own rank 4 in any three visible factions. D. Remove the faction requirement.
2. **Ritual population:** A. Keep two players and add a waiting notice (recommended). B. Keep two players and let any hub player help without completing earlier chapters. **Option that changes the cooperative ritual:** C. Allow a longer solo ritual after waiting. D. Make the ritual solo for everyone.
3. **New maps and active chapter 1:** A. Freeze each player's required maps when they start (recommended). B. Let active players choose any set of the original number of maps. C. Keep the current rule and require every newly added map. D. Change chapter 1 to three extractions from any maps.
4. **Community goals:** A. Local hub celebrations with shared decorations (recommended; differs from D125's cross-server count). B. Global counter with separately approved storage and targets. C. Scheduled cosmetic hub decorations without any counter. D. No community events at first.
5. **Variant queues:** A. One featured variant replaces normal play on one map for that week; other maps stay normal (recommended). B. Offer normal and variant as separate choices on the same map. C. Apply the variant only to some raids on that map, assigned at launch. D. Delay all variants.
6. **Update cadence:** A. One planned update every four weeks, plus fixes (recommended). B. Every two weeks. C. Every eight weeks. D. No fixed schedule.
7. **Retention goals:** A. Use the provisional goals, then replace them with measured baseline goals (recommended). B. Set no numerical goals until baseline data exists. C. Always use Roblox's similar-game median. D. Use more ambitious goals approved by sys_owner.

## Sources

1. games/extract/shared/src/shared/HubStages.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/shared/HubStages.luau> (checked 2026-12-29).
2. games/extract/shared/src/shared/Config.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/shared/Config.luau> (checked 2026-12-29).
3. games/extract/shared/src/shared/Factions — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/tree/1538e3d/games/extract/shared/src/shared/Factions> (checked 2026-12-29).
4. games/extract/docs/hub-world.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/docs/hub-world.md> (checked 2026-12-29).
5. docs/research/09-factions-and-fp-pacing.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/research/09-factions-and-fp-pacing.md> (checked 2026-12-29).
6. games/extract/shared/src/shared/Evolution.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/shared/Evolution.luau> (checked 2026-12-29).
7. docs/bible/03-5-convergence-light-stash-onboarding.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/bible/03-5-convergence-light-stash-onboarding.md> (checked 2026-12-29).
8. games/extract/shared/src/shared/Titles.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/shared/Titles.luau> (checked 2026-12-29).
9. games/extract/docs/DECISIONS.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/docs/DECISIONS.md> (checked 2026-12-29).
10. docs/bible/04-maps.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/bible/04-maps.md> (checked 2026-12-29).
11. games/extract/docs/quests.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/docs/quests.md> (checked 2026-12-29).
12. games/extract/docs/release.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/docs/release.md> (checked 2026-12-29).
13. Q&A on reactivating seasons in Deep Rock Galactic — Deep Rock Galactic Steam news. <https://store.steampowered.com/news/app/548430/view/4195740093438639600> (checked 2026-12-29).
14. Nightwave — WARFRAME Wiki. <https://wiki.warframe.com/w/Nightwave> (checked 2026-12-29).
15. v6.30 Patch Notes — Epic Games, Fortnite. <https://www.fortnite.com/patch-notes/v6-30> (checked 2026-12-29).
16. Vaulting — Fall Guys Wiki (community). <https://fallguysultimateknockout.fandom.com/wiki/Vaulting> (checked 2026-12-29).
17. Analytics — Roblox Creator Docs. <https://create.roblox.com/docs/production/analytics> (checked 2026-12-29).
18. Retention — Roblox Creator Docs. <https://create.roblox.com/docs/production/analytics/retention> (checked 2026-12-29).
19. Experience events and updates — Roblox Creator Docs. <https://create.roblox.com/docs/production/promotion/experience-events> (checked 2026-12-29).
20. 2026 Roblox Benchmark Report — GameAnalytics. <https://www.gameanalytics.com/reports/2026-roblox-report> (checked 2026-12-29). Search excerpt only; full page could not be retrieved.
21. docs/research/08-progression-levels-and-skills.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/research/08-progression-levels-and-skills.md> (checked 2026-12-29).
22. games/extract/docs/analytics.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/docs/analytics.md> (checked 2026-12-29).

Checks skipped: live retention and analytics data, live Convergence sessions, the full GameAnalytics report (only a search excerpt was available), and phone and Xbox performance of proposed variants.
