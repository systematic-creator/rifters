# 02 — Core extraction loop and raid pacing: Delve & Bank, escalation, loss and extraction

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D188 Escalation overtime.** Rift Escalation (D169) overtime lasts **6 minutes with 3 tiers**, adopted after testing. Replaces the 15 minutes and 5 tiers set in code.
> - **D189 Extraction at collapse.** An extraction countdown that has **already started** still finishes when the Rift collapses.
> - **D190 Beginner protection extended.** Loadout protection for **levels 1 to 4** also covers **disconnects and Rift collapse**. Extends D90; loot found in the raid is still lost.

**Target file:** `docs/research/02-core-loop-and-raid-pacing.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `02fbffc`, Game Bible rev 49, and the first report of this research pass, on comparable extraction games. Every number introduced as a change or target below is a proposal.

This report responds to sys_owner's request for a full research pass. New features remain on hold until the pass ends and sys_owner signs off. It builds on the first report's advice to give players a clear choice to leave and to make extraction readable.

## Summary

- Build the approved **Safe Pocket, free Camp Kit and loadout protection** before tuning raid times.
- Keep the standard raid at the map's **10–12 minutes** (D143). Treat escalation as optional overtime.
- Keep a hard collapse, but shorten overtime from **15 minutes to 6 minutes** (proposed), with clearer warnings. Record the existing builder values or the new ones as a decision either way.
- Keep current backpack sizes and the backpack prices the owner already approved; correct Bible 3.1 to match them.
- Aim for a phone session of **one to three raids**, with about **1–2 minutes** in the hub between raids (proposed).

## 1. What ships today versus what the docs say

Paths below are relative to `games/extract/` unless they begin with the root `docs/bible`.

| Area | Built code | Documents |
| --- | --- | --- |
| Raid length | `shared/src/server/RaidManager.luau` uses the map manifest: **720 s** for Lantern's Rest and **660 s** for Rust Lands. `shared/src/shared/Config.luau` has a fallback of **900 s** | Bible 4 lists 12, 10 and 11 minutes. `docs/rift_points.md` says the timer is the entry region's `raidSeconds` |
| End of timer | `shared/src/shared/RiftEscalation.luau` starts tier 1 when the clock ends and adds a tier every **120 s**, up to tier 5. Each tier adds **2 enemy levels** to newly spawned enemies and shifts drops toward rarer items. The Rift collapses **900 s** after the clock ends | Bible 3.1 and D169 describe escalation without setting these numbers. Bible 2's diagram still says time-out loses everything |
| Challenges | First challenge at **120–210 s**, then every **240–360 s**, at most **3**. None appears in the last **150 s** of the standard timer. Each lasts **45–120 s** once started (`shared/src/shared/RiftChallenges.luau`) | D173 defines optional challenges without these timing values |
| Loss protection | No Safe Pocket, free Camp Kit or loadout protection found. Death, collapse, disconnect and leaving lose carried items | Bible 2 and 3.11 list all three as approved |
| Crashes | Shutdown returns current items; a crash returns the last checkpoint, saved every **30 s** | Matches D18 |
| Backpack | **8 slots / 20 weight** at level 1, **+2 slots / +6 weight** per level, up to level 4 (**14 / 38**). Upgrades cost **2,000, 3,950 and 5,900 Credits** | Bible 3.1 has the same capacity but prices upgrades at **500 × level**. `docs/economy.md` records that the owner approved the live prices |

## 2. Reference comparison — verified facts

| Game | Pressure over time | Extraction and loss | What carries over |
| --- | --- | --- | --- |
| **Deep Rock Galactic** | Players fight hostile creatures while completing an objective, then travel back through the cave to extract [1] | A failed mission still gives 25% of credits, experience and mined minerals [2] | Purchased equipment, perks and cosmetics [1] |
| **Risk of Rain 2** | Difficulty rises over time, bringing stronger creatures [3] | Players defend a teleporter to progress [3] | Currency is converted to experience between levels [3] |
| **ARC Raiders** | Normally up to 30 minutes, or 40 under some conditions [4] | Most exits close on a map timer. An exit already activated can still let a player escape in overtime. Items in a safe pocket survive death [5, 4] | Safe pockets vary with the equipped augment [6] |
| **Escape from Duckov** | An occasional storm quickly kills an unprepared player [7] | Death returns the player to base; the lost items can be recovered once before a second death [7] | Stored equipment in the base [7] |
| **Hades** | Rooms lead to regional bosses; one review puts a successful run at about 30 minutes [8] | Run-specific upgrades are lost on death [9] | Other currencies buy permanent upgrades [9] |
| **Dead Cells** | No fixed length verified | Death removes items and abilities [10] | Collected currency buys permanent upgrades [10] |
| **Dead Rails** | A secondary guide says each wave grows larger as the run progresses; another secondary guide describes an 8-minute day-night cycle, and a guide says hostile spawns increase at night [11, 12, 13] | Cooperative journey toward Mexico [14] | Currency earned in a run buys weapons and gear [11] |

## 3. Minute-by-minute raid — proposal

Example for the 12-minute Lantern's Rest raid. On an 11-minute map, shorten the middle looting phase by one minute.

| Time | Solo | Squad of 2–4 |
| --- | --- | --- |
| **0:00–1:00** | Land with 12 s of arrival hush. Check the nearest exit on the minimap and search nearby containers. All exits sealed | Land together. Leader indicates a direction; propose a preset "follow me" signal, with no new voice or text input |
| **1:00–3:00** | Most exits open at 1:00; home rift at 2:30. The current pressure system aims for a first boss encounter at 2–3 minutes. Choose to fight a suitable enemy, slip past or leave | Spread across nearby containers but stay close enough to regroup |
| **3:00–7:00** | Delve toward better loot. Fight or use stealth to reach deeper loot and choose whether to start a challenge; put the most valuable eligible item in the Safe Pocket | One player starts a challenge only after the others arrive. Any player may decline and keep looting |
| **7:00–10:00** | Decide whether to leave. If the backpack is nearly full or healing supplies are low, head to an exit | Show each member that they decide individually; add a non-verbal "heading to exit" signal |
| **10:00–12:00** | Travel to the chosen exit and hold for the countdown, or knowingly stay for escalation | Players extracting together should start their countdowns together, because a used rift closes for 15 s |
| **12:00 onward** | Optional escalation for up to 6 proposed minutes | Same shared clock; no separate squad extension |

## 4. Escalation — proposal

**Recommendation:** keep escalation starting when the standard raid timer ends, because D169 replaces the instant loss at 0:00. Interpret D143 as the length of the **standard raid**, which is what the game presents to players. Show overtime separately as **Rift Escalation**.

- Use **three tiers**: tier 1 at the end of the standard timer, tier 2 after **2 minutes**, tier 3 after **4 minutes**, and collapse after **6 minutes**. Keep **+2 enemy levels per tier**.
- That gives a maximum raid of **18 minutes** on Lantern's Rest and **17 minutes** on Rust Lands, compared with **27 and 26 minutes** now.
- Make the proposed end clear on the deploy screen: **"Standard raid: 12 minutes. Optional Rift Escalation: up to 6 more minutes."**
- Keep a **hard collapse**. It bounds server time and gives the player a known end for a phone session.
- Warn at **2 minutes** and **1 minute** before the standard timer ends. Show the countdown to collapse throughout overtime, with warnings at **60 s** and **30 s**.
- If an extraction countdown began before collapse, let that countdown finish. This resembles ARC Raiders [5]. This is a proposed exception and needs owner approval because collapse currently removes everyone still alive.
- Challenges stop appearing before the end of the standard timer now. Keep that behavior.
- Before changing loot from escalation, run the economy simulation, including FP from selling rarer genre items. Reducing the maximum tier should reduce, not increase, that risk.

**Owner option:** keep the current 15-minute overtime for players who want a long, risky raid. This remains consistent with D169 but makes a raid up to 27 minutes long.

## 5. Loss and recovery — proposal

Keep full loss as the default. Build the approved protections exactly as decided. Do not add paid insurance or paid revives.

| Event | Current code | Approved or proposed result |
| --- | --- | --- |
| Successful extraction | All carried items banked | Unchanged |
| Death, levels 1–4 | All carried items lost | **Approved:** return the loadout brought in (D90) and the Safe Pocket item, without duplicating an item that is both. Found loot elsewhere is lost |
| Death, collapse or leaving, level 5+ | All carried items lost | **Approved:** keep only the Safe Pocket item |
| Collapse, disconnect or voluntary leaving, levels 1–4 | All carried items lost | **Approved:** keep the Safe Pocket item (D127). **Proposed:** also return the loadout for levels 1–4, because D90 names only death |
| Server shutdown | Current items returned | Unchanged (D18) |
| Server crash | Last checkpoint returned | Unchanged (D18); propose checkpointing the Safe Pocket after every swap |
| Failed teleport | Loadout returned | Unchanged (D18) |
| No weapon in the loadout | No free Camp Kit built | **Approved:** offer the free Camp Kit at the stash: crowbar, 2 bandages, 1 battery, 1 Zip Soda. Worth 0; cannot be sold or salvaged (D89) |

Implementation notes:
- Safe Pocket: one item, any item except legendaries and quest items, swappable mid-raid. Define stack behavior before building. Proposal: allow **one stack that occupies one inventory slot**, since the pocket is defined as one slot, and show the quantity. The owner should confirm this.
- Show on the deploy screen which items are protected. Show on the loss screen what was lost and what was kept.
- Add a confirmation before voluntary leaving if one is absent. Tell players before deployment that disconnecting also loses items.
- A phone may lose its connection accidentally. Keep one loss rule for both disconnects and voluntary leaving, and do not add a safe quit. As an **owner option**, a disconnect could leave the character in the raid for **30 seconds** so the player can reconnect; if they do not return, apply normal loss. This must not let players safely bank by quitting.
- **Broke player:** the free Camp Kit lets anyone start another raid with zero Credits. Keep its claim at the stash, as D89 specifies, and let the deploy screen point a player without a weapon to the stash. Camp Kit items may be stored in the stash but never in the vault (D107). Do not add free Credits or FP. Prevent Camp Kit items from filling quest deliveries or extraction-value XP.
- Save each loss outcome in the same profile write as the protected items, and make it idempotent so a retry cannot duplicate items.

## 6. Extraction and carry limits — proposal

- Keep exits sealed for the first **60 s**, the home rift for **150 s**, and a used rift closed for **15 s**. Keep all locks lifting in the last **120 s**, as in `shared/src/shared/RiftRules.luau`.
- The two registered maps use a **10 s** extraction countdown in their manifests; the fallback is **8 s**. Keep 10 s initially. Keep extraction noisy and show the countdown with a sound and a visible progress ring, and show which other exits are open.
- Explain before the first squad extraction that a rift closes for 15 s after someone leaves. Players already counting there can finish. Consider keeping the same closure but showing **"leaving now closes this rift to others for 15 s"**.
- Keep backpack capacity unchanged for now. Measure how often players extract with a full backpack and how often they discard items.
- Keep the live backpack prices of **2,000 / 3,950 / 5,900 Credits**, approved according to `docs/economy.md`. Update Bible 3.1. Any later price change requires an economy simulation.
- Show both slots and weight in the bag, with words when one limit prevents a pickup.

## 7. Session shape — proposal

The deployment countdown is up to **10 s**, Drop Select up to **20 s**, arrival grace **10 s**, and return-to-hub delay **6 s** (`Config.luau`), plus loading time. D178 adds a Central Rift Portal with a Ready-Up panel and party queue; use that flow to shorten the wait between raids.

| Session | Proposed plan | Approximate length |
| --- | --- | --- |
| First session | Existing hub tutorial, about 5 minutes proposed, then one raid | About 17–22 minutes |
| Short session | One raid and return to hub | About 12–16 minutes |
| Typical session | 2 raids, with 1–2 minutes in the hub between them | About 25–32 minutes |
| Long session | 3 raids | About 38–48 minutes |

- Add a hub action to **sell selected common loot** with confirmation, and a **reuse last loadout** action, if these are absent. Do not sell anything automatically.
- After returning, show banked value, XP, kept items and lost items together. Hades brings players back to a central hub after either success or failure, where some currencies buy lasting upgrades [9]. Use a similar clear transition point without adding purchase prompts.
- Deep Rock Galactic also rewards failed missions with partial rewards [2]. Do not copy that partial reward: D63 keeps full loss outside the approved protections.
- Measure actual time in the hub, percentage of raids extracting before escalation, percentage reaching each tier, and the share of players who start another raid after a loss.

## 8. Conflicts found

1. Bible 2 says time-out loses everything; built escalation and D169 continue the raid.
2. D143 says raids stay 10–12 minutes. Escalation allows up to 26–27 minutes on the registered maps. The escalation and challenge numbers are not recorded as owner decisions.
3. Bible 3.1 backpack prices differ from live code and from the owner-approved prices in `docs/economy.md`.
4. Approved Safe Pocket, Camp Kit and loadout protection are not built.
5. `docs/rift_points.md` says the raid timer comes from the entry region, and its opening says no gameplay code exists. `RaidManager.luau` reads the top-level map value. The Forest Cabin region inside Lantern's Rest lists 600 s, while that map lists 720 s.
6. The fallback raid timer is 900 s, longer than D143's range. No registered map needs to use it.
7. Bible 2 still says players land at a random raid spawn today; Bible 3.17 and the code support choosing a rift point.
8. `games/extract/places/maps/README.md` also still says everyone left at time-out loses their loot.
9. D90 states that protected loadouts return after death; it does not explicitly mention disconnects or collapse.

## 9. Recommendations and pacing table

| Setting | Current value | Proposed value | Reason | When |
| --- | --- | --- | --- | --- |
| Safe Pocket, Camp Kit, loadout protection | Not built | Build as approved | Gives every player a fair recovery | First |
| Standard raid | 12 min Lantern's Rest; 11 min Rust Lands | Unchanged | Follows D143 | Keep |
| Escalation start | End of standard timer | Unchanged | Follows D169 | Keep |
| Escalation tiers | 5 tiers, every 120 s | **3 tiers, every 120 s** | Makes overtime a short, understandable gamble | After simulation |
| Collapse | 15 min after standard timer | **6 min after standard timer** | Keeps phone sessions bounded | After playtest |
| Collapse warning | 60 s | **60 s and 30 s**, plus persistent countdown | Avoids surprise loss | First |
| Challenges | First at 120–210 s; up to 3 | Unchanged | Measure usage before changing | Keep |
| Exit locks | 60 s all exits; 150 s home; 15 s after use | Unchanged | Prevents immediate exits and gives choices later | Keep |
| Extraction countdown | 10 s on registered maps | Unchanged | No evidence yet that it is too long | Keep |
| Backpack | 8 / 20 up to 14 / 38 | Unchanged | Working limits; collect data first | Keep |
| Backpack prices | 2,000 / 3,950 / 5,900 C | Unchanged in code; correct Bible | Preserve approved prices | First, docs only |
| Fallback raid timer | 900 s | **720 s** | Match D143 if a map omits its timer | Later |
| Hub time between raids | Not measured | **1–2 min target** | Support short phone sessions | Later |

## 10. Open questions for the owner

1. **Escalation length:** A. Shorten to 6 minutes and 3 tiers after a playtest (recommended). B. Keep 15 minutes and 5 tiers and record those values. C. Use an intermediate 10 minutes. D. Remove the hard collapse and rely only on rising difficulty.
2. **Extraction in progress at collapse:** A. Let an already started countdown finish (recommended). B. Keep the current loss for everyone. C. Give everyone an automatic escape but bank only the Safe Pocket. D. Pause collapse while any player is extracting.
3. **Accidental disconnect:** A. Keep current loss and build the approved protections first (recommended). B. Add a 30-second reconnect window with the character still in danger. C. Return the whole loadout after any disconnect. D. Return the loadout only for levels 1–4 after a disconnect.
4. **Backpack prices:** A. Keep live prices and correct the Bible (recommended). B. Lower prices to the Bible's 500 × level after simulation. C. Set a middle price after simulation. D. Make backpack upgrades depend on faction rank.

## Sources

1. Deep Rock Galactic — Wikipedia contributors. <https://en.wikipedia.org/wiki/Deep_Rock_Galactic> (checked 2026-12-29).
2. Missions — Official Deep Rock Galactic Wiki. <https://deeprockgalactic.wiki.gg/wiki/Missions> (checked 2026-12-29).
3. Risk of Rain 2 — Wikipedia contributors. <https://en.wikipedia.org/wiki/Risk_of_Rain_2> (checked 2026-12-29).
4. ARC Raiders — Wikipedia contributors. <https://en.wikipedia.org/wiki/Arc_Raiders> (checked 2026-12-29).
5. Extraction Points — ARC Raiders Wiki. <https://arcraiders.wiki/wiki/Extraction_Points> (checked 2026-12-29).
6. Augments — ARC Raiders Wiki. <https://arcraiders.wiki/wiki/Augments> (checked 2026-12-29).
7. 12 Things I Wish I Knew Before Playing Escape From Duckov — Kotaku. <https://kotaku.com/escape-from-duckov-guide-tips-weapon-mods-storm-2000639589> (checked 2026-12-29). Published 2025-10-29; older.
8. Hades Review — GameBanshee. <https://www.gamebanshee.com/reviews/124565-hades-review/all-pages.html> (checked 2026-12-29). Older review.
9. Hades — Wikipedia contributors. <https://en.wikipedia.org/wiki/Hades_(video_game)> (checked 2026-12-29).
10. Dead Cells — Wikipedia contributors. <https://en.wikipedia.org/wiki/Dead_Cells> (checked 2026-12-29).
11. Dead Rails Wiki - How to Play, Tips and Survival Guide — Roblox Database. <https://robloxdatabase.com/games/dead-rails/> (checked 2026-12-29). Secondary guide.
12. Day Cycle — Dead Rails Wiki (Fandom). <https://deadrails.fandom.com/wiki/Nights> (checked 2026-12-29). Secondary guide.
13. Guides — Dead Rails Wiki. <https://deadrailswiki.wiki/en/guides/> (checked 2026-12-29). Secondary guide.
14. Roblox public game data: Dead Rails, DOORS and 99 Nights in the Forest — Roblox. <https://games.roblox.com/v1/games?universeIds=7018190066,2440500124,7326934954> (checked 2026-12-29).

Checks skipped: phone and Xbox playtests; live timing of loading and hub visits; economy simulation; automated tests and builds (documentation only); run-length measurement for Dead Cells and Dead Rails.
