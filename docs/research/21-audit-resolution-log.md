# 21 — Audit resolution log

> Lead follow-up to the [consistency audit](20-cross-document-consistency-audit.md), Bible rev 50, 2026-12-29. Only documentation changed. No game code or tests were edited, and nothing the audit leaves to the owner was decided.

## Summary

- **86 of 88** lead entries settled: 66 with documentation changes and 20 that need code only.
- **2** lead entries deferred to the owner, because the cited decisions do not settle them.
- **36** entries await the owner.
- **Rev 51 (2026-12-29):** the owner answered all 38 open entries in D185 to D288. Each is marked resolved below. Conflicts that remain are in [research 24](24-owner-decisions-consistency-check.md). *(Rev 52, 2026-12-29: all 14 are resolved by D289 to D302.)*
- New decisions: **D182** (Personal Realm Phase 1 prices), **D183** (material-matched costs), **D184** (regional and Realm materials). The Robux rules were already **D181**; the Bible log now cites that number.

## Entries

| ID | Topic | Outcome | Where |
| --- | --- | --- | --- |
| CA-01 | Pitch | Resolved | Bible 1 |
| CA-02 | Older design | Resolved | design.md |
| CA-03 | Map layout and availability | Resolved | GAME_BIBLE.md, Bible 4, maps_genres.md |
| CA-04 | Loss protection | Docs resolved; code follow-up | Bible 2; code fix 35 |
| CA-05 | Raid timeout description | Resolved | Bible 2, Bible 3.1, places/maps/README.md |
| CA-06 | Priority and status | Resolved | GAME_BIBLE.md, status.md |
| CA-07 | Escalation length | Resolved by D188, D189 (rev 51; was: Awaiting owner (Q02)) | DECISIONS.md and the matching Bible chunks. |
| CA-08 | Backpack prices | Resolved | Bible 3.1 |
| CA-09 | Raid timer source | Docs resolved; code follow-up | rift_points.md, maps_genres.md, places/maps/README.md; code fix 36 |
| CA-10 | Landing | Resolved | Bible 2 |
| CA-11 | Protection on disconnect | Resolved by D190 (rev 51; was: Awaiting owner (Q02)) | DECISIONS.md and the matching Bible chunks. |
| CA-12 | Combat versus hiding | Docs resolved; code follow-up | Bible 3.2, Bible 3.12; code fix 37 |
| CA-13 | Active skill slots | Docs resolved; code follow-up | Bible 3.15, classes.md, progression.md, controls.md; code fix 2 |
| CA-14 | Ambush and damage cap | Resolved by D233 (rev 51; was: Awaiting owner (Q03)) | DECISIONS.md and the matching Bible chunks. |
| CA-15 | Class resource gain | Docs resolved; code follow-up | Bible 3.2; code fix 4 |
| CA-16 | Launch classes | Resolved | Bible 3.12, Bible 3.19, hub.md |
| CA-17 | Classes status | Resolved | classes.md |
| CA-18 | Sundered Realm at launch | Resolved by D185 (rev 51; was: Awaiting owner (Q01)) | DECISIONS.md and the matching Bible chunks. |
| CA-19 | Cooldowns | Resolved | progression.md |
| CA-20 | Dodge protection | Settled; code follow-up | code fix 3 |
| CA-21 | Stealth and gear affixes | Settled; code follow-up | code fix 5, 38 |
| CA-22 | Combined caps | Resolved by D232 (rev 51; was: Awaiting owner (Q03)) | DECISIONS.md and the matching Bible chunks. |
| CA-23 | Class picker | Resolved by D219 (rev 51; was: Awaiting owner (Q18)) | DECISIONS.md and the matching Bible chunks. |
| CA-24 | Boss knockdown loop | Docs resolved; code follow-up | Bible 3.2, Bible 3.3; code fix 6 |
| CA-25 | Squad scaling and leaders | Docs resolved; code follow-up | Bible 3.16; code fix 7, 39 |
| CA-26 | Elite creatures | Docs resolved; code follow-up | Bible 3.3, glossary.md; code fix 40 |
| CA-27 | Roster and known gaps | Resolved | Bible 5, Bible 15 |
| CA-28 | Warden | Settled; code follow-up | code fix 41 |
| CA-29 | Enemy level bands | Resolved | Bible 3.16, progression.md |
| CA-30 | Mob caps and events | Resolved by D235, D246 (rev 51; was: Awaiting owner (Q04)) | DECISIONS.md and the matching Bible chunks. |
| CA-31 | Boss damage | Resolved | Bible 3.3, Bible 3.16 |
| CA-32 | Boss loot shares | Settled; code follow-up | code fix 9 |
| CA-33 | Legendary gear | Resolved by D226, D227 (rev 51; was: Deferred to owner) | D71 covers each genre's named legendary; extending it to all random Legendary gear, including Legendary Rift Challenges (D173), is a design choice. DECISIONS.md and the matching Bible chunks. |
| CA-34 | Weapon durability | Docs resolved; code follow-up | gear.md, Bible 3.2; code fix 8 |
| CA-35 | Parallel gear systems | Docs resolved; code follow-up; later decided by D224 (rev 51) | gear.md; code fix 10, 42 |
| CA-36 | Golden Railroad Spike | Docs resolved; code follow-up | Bible 3.6; code fix 43 |
| CA-37 | Loot documentation | Resolved | loot_layers.md, gear.md |
| CA-38 | Loot and container models | Docs resolved; code follow-up | Bible 3.5, Bible 3.6, containers.md; code fix 44 |
| CA-39 | Additional gear loot | Resolved by D225 (rev 51; was: Awaiting owner (Q05)) | DECISIONS.md and the matching Bible chunks. |
| CA-40 | Personal Realm materials | Resolved by D192 (rev 51; was: Awaiting owner (Q06)) | DECISIONS.md and the matching Bible chunks. |
| CA-41 | Blacksmith materials | Resolved by D193, D195 (rev 51; was: Awaiting owner (Q06)) | DECISIONS.md and the matching Bible chunks. |
| CA-42 | Stone | Resolved by D191 (rev 51; was: Awaiting owner (Q06)) | DECISIONS.md and the matching Bible chunks. |
| CA-43 | Regional material drops | Docs resolved; code follow-up | Bible 3.6, loot_layers.md; code fix 45 |
| CA-44 | Salvage | Docs resolved; code follow-up | Bible 3.18; code fix 46 |
| CA-45 | Research and crafting stations | Resolved; later decided by D197 (rev 51) | Bible 3.14, Bible 3.18, research.md, crafting.md, gear.md |
| CA-46 | Skill cap | Resolved by D196 (rev 51; was: Awaiting owner (Q07)) | DECISIONS.md and the matching Bible chunks. |
| CA-47 | Personal crafting stations | Resolved by D197 (rev 51; was: Awaiting owner (Q07)) | DECISIONS.md and the matching Bible chunks. |
| CA-48 | Material exchange | Resolved by D194 (rev 51; was: Awaiting owner (Q06)) | DECISIONS.md and the matching Bible chunks. |
| CA-49 | Cloth booster | Docs resolved; code follow-up | Bible 14; code fix 47 |
| CA-50 | Reward taper | Docs resolved; code follow-up | Bible 3.16, enemy_levels.md, progression.md; code fix 1 |
| CA-51 | Combat skill requirements | Resolved by D199 (rev 51; was: Deferred to owner) | D169 says skills including Combat styles unlock higher-tier gear, so removing the wielding requirement is not settled by D174 alone. DECISIONS.md and the matching Bible chunks. |
| CA-52 | Foraging and skill XP | Docs resolved; code follow-up | Bible 3.15; code fix 48 |
| CA-53 | Wits | Resolved | progression.md |
| CA-54 | Character level cap | Resolved | enemy_levels.md, progression.md |
| CA-55 | Stat points | Settled; code follow-up | code fix 49 |
| CA-56 | Economy simulation | Docs resolved; code follow-up | Bible 3.7; code fix 50 |
| CA-57 | Overflow storage | Resolved | Bible 3.11, base_plots.md, economy.md |
| CA-58 | Item loss at limits | Settled; code follow-up | code fix 14, 15, 26, 27 |
| CA-59 | Old base design | Resolved by D201 (rev 51; was: Awaiting owner (Q08)) | DECISIONS.md and the matching Bible chunks. |
| CA-60 | Blacksmith upgrade cost | Resolved by D228, D229 (rev 51; was: Awaiting owner (Q05)) | DECISIONS.md and the matching Bible chunks. |
| CA-61 | Experience formula | Resolved | Bible 3.7 |
| CA-62 | FP pacing | Resolved by D209 (rev 51; was: Awaiting owner (Q09)) | DECISIONS.md and the matching Bible chunks. |
| CA-63 | Ashfall Union | Docs resolved; code follow-up | Bible 3.8, Bible 3.9, convergence.md; code fix 16, 51 |
| CA-64 | Genre matrix | Resolved by D210 (rev 51; was: Awaiting owner (Q09)) | DECISIONS.md and the matching Bible chunks. |
| CA-65 | Faction documentation | Resolved | factions.md, Bible 3.8 |
| CA-66 | Faction rank rewards | Resolved by D256, D257 (rev 51; was: Awaiting owner (Q09)) | DECISIONS.md and the matching Bible chunks. |
| CA-67 | Transfers through dropped items | Resolved by D221 (rev 51; was: Awaiting owner (Q10)) | DECISIONS.md and the matching Bible chunks. |
| CA-68 | Class change and prestige | Resolved by D202, D203, D204 (rev 51; was: Awaiting owner (Q08)) | DECISIONS.md and the matching Bible chunks. |
| CA-69 | Personal Realm themes | Resolved by D205, D206 (rev 51; was: Awaiting owner (Q08)) | DECISIONS.md and the matching Bible chunks. |
| CA-70 | Display names | Settled; code follow-up | code fix 34, 52 |
| CA-71 | Displayed trophies | Docs resolved; code follow-up | Bible 3.14; code fix 53 |
| CA-72 | Personal Realm movement | Docs resolved; code follow-up | Bible 3.14; code fix 11 |
| CA-73 | Saving unknown and base data | Settled; code follow-up | code fix 12, 13 |
| CA-74 | Art and part budgets | Resolved by D251, D252, D253 (rev 51; was: Awaiting owner (Q11)) | DECISIONS.md and the matching Bible chunks. |
| CA-75 | Streaming | Settled; code follow-up | code fix 17 |
| CA-76 | Profile version plan | Docs resolved; code follow-up | Bible 3.11, status.md; code fix 54 |
| CA-77 | Anti-cheat records | Docs resolved; code follow-up | anticheat.md; code fix 18, 55 |
| CA-78 | Phone rendering | Docs resolved; code follow-up | Bible 3.6, Bible 7; code fix 56 |
| CA-79 | Central portal and obsolete gates | Docs resolved; code follow-up | Bible 2, 3.17, 4, 6, hub.md, glossary.md; code fix 32, 57 |
| CA-80 | Level gates | Resolved | Bible 3.16, GAME_BIBLE.md, design.md |
| CA-81 | Main questline unlocks | Settled; code follow-up | code fix 58 |
| CA-82 | Existing access and parties | Resolved by D214, D215 (rev 51; was: Awaiting owner (Q12)) | DECISIONS.md and the matching Bible chunks. |
| CA-83 | Blacksmith position | Settled; code follow-up | code fix 19 |
| CA-84 | Locked Neon Spire vendors | Resolved | Bible 3.8, Bible 6, hub.md |
| CA-85 | Material terminology | Resolved | quests.md, Bible 3.6, loot_layers.md |
| CA-86 | Map dimensions | Resolved | Bible 4 |
| CA-87 | Quest runtime and docs | Docs resolved; code follow-up | quests.md; code fix 59 |
| CA-88 | Main-line faction requirement | Docs resolved; code follow-up | Bible 3.13, quests.md; code fix 60 |
| CA-89 | Contract rewards | Resolved by D218 (rev 51; was: Awaiting owner (Q13)) | DECISIONS.md and the matching Bible chunks. |
| CA-90 | Squad leader time quest | Settled; code follow-up | code fix 61 |
| CA-91 | Region-specific quests | Docs resolved; code follow-up | Bible 3.13, quests.md; code fix 62 |
| CA-92 | Mid-raid joining | Resolved | quests.md, monetization-tech.md |
| CA-93 | Controller bindings | Settled; code follow-up | code fix 31, 63 |
| CA-94 | Touch and keyboard actions | Resolved by D222, D260 (rev 51; was: Awaiting owner (Q14)) | DECISIONS.md and the matching Bible chunks. |
| CA-95 | Camera control | Resolved by D223 (rev 51; was: Awaiting owner (Q14)) | DECISIONS.md and the matching Bible chunks. |
| CA-96 | Control authority | Settled; code follow-up | code fix 64 |
| CA-97 | Leaving a squad | Settled; code follow-up | code fix 28 |
| CA-98 | Touch skills and settings | Settled; code follow-up | code fix 65 |
| CA-99 | Raid inventory menu | Settled; code follow-up | code fix 66 |
| CA-100 | Text and motion | Resolved by D262 (rev 51; was: Awaiting owner (Q14)) | DECISIONS.md and the matching Bible chunks. |
| CA-101 | Mob-kill quest credit | Docs resolved; code follow-up; later decided by D284 (rev 51) | Bible 3.4, Bible 3.13, quests.md; code fix 25 |
| CA-102 | Squad servers | Resolved | design.md |
| CA-103 | Friend parties | Resolved by D220 (rev 51; was: Awaiting owner (Q10)) | DECISIONS.md and the matching Bible chunks. |
| CA-104 | Pings and mute | Settled; code follow-up | code fix 67 |
| CA-105 | Partial party deployment | Settled; code follow-up | code fix 29 |
| CA-106 | Personal Realm visits | Resolved by D207 (rev 51; was: Awaiting owner (Q08)) | DECISIONS.md and the matching Bible chunks. |
| CA-107 | Tutorial place | Resolved by D185 (rev 51; was: Awaiting owner (Q01)) | DECISIONS.md and the matching Bible chunks. |
| CA-108 | Analytics gaps | Settled; code follow-up | code fix 68 |
| CA-109 | Convergence source document | Resolved | convergence.md, Bible 3.9 |
| CA-110 | Convergence faction requirements | Resolved by D211 (rev 51; was: Awaiting owner (Q09)) | DECISIONS.md and the matching Bible chunks. |
| CA-111 | Convergence and new maps | Resolved by D258 (rev 51; was: Awaiting owner (Q09)) | DECISIONS.md and the matching Bible chunks. |
| CA-112 | Convergence ritual size | Docs resolved; code follow-up | convergence.md; code fix 69 |
| CA-113 | Community goals | Resolved by D272 (rev 51; was: Awaiting owner (Q15)) | DECISIONS.md and the matching Bible chunks. |
| CA-114 | Premium offer proposals | Resolved by D236, D237, D238, D239, D240 (rev 51; was: Awaiting owner (Q16)) | DECISIONS.md and the matching Bible chunks. |
| CA-115 | Older premium bans | Resolved | design.md, progression.md |
| CA-116 | Premium rollback | Resolved | release.md, Bible 14 |
| CA-117 | Boss terminology | Resolved | Bible 1, 3, 7, 8 |
| CA-118 | Thornmother audio | Docs resolved; code follow-up | audio-plan.md; code fix 70 |
| CA-119 | Audio sources | Resolved by D277 (rev 51; was: Awaiting owner (Q17)) | DECISIONS.md and the matching Bible chunks. |
| CA-120 | Neon Spire ambience | Resolved | audio-genres.md |
| CA-121 | Lighting guidance | Resolved | Bible 7 |
| CA-122 | Realm and faction counts | Resolved | Bible 3.8 |
| CA-123 | Document precedence | Resolved | GAME_BIBLE.md, DECISIONS.md |
| CA-124 | Recording the latest owner rulings | Resolved | DECISIONS.md (D182 to D184), Bible 13 |

## Code follow-ups

Each brings code in line with an approved decision. Larger items need a spec first.

| Fix | Entry | Change |
| --- | --- | --- |
| 1 | CA-50 | Reward taper on the highest live tier |
| 2 | CA-13 | Active skill slots |
| 3 | CA-20 | Dodge invulnerability |
| 4 | CA-15 | Basic hits and class resources |
| 5 | CA-21 | Stealth XP |
| 6 | CA-24 | Boss knockdowns and respawns |
| 7 | CA-25 | Boss squad health scaling |
| 8 | CA-34 | Broken gear deleted |
| 9 | CA-32 | Boss loot by tier |
| 10 | CA-35 | Weapon level caps |
| 11 | CA-72 | Personal Realm entry on the client |
| 12 | CA-73 | Save guard for newer profiles |
| 13 | CA-73 | Unsanitized base and progress blocks |
| 14 | CA-58 | Silent storage loss |
| 15 | CA-58 | Store charges before checking space |
| 16 | CA-63 | Convergence reward for the merged Ashfall Union |
| 17 | CA-75 | Streaming not set on maps |
| 18 | CA-77 | Malformed-request flag not saved |
| 19 | CA-83 | Hub Blacksmith position |
| 25 | CA-101 | Mob-kill contracts offered at launch |
| 26 | CA-58 | Weekly gear cap counts only weapons |
| 27 | CA-58 | Quest claim can lose reward items |
| 28 | CA-97 | Hub B leaves a squad without asking |
| 29 | CA-105 | Party deployment sends partial parties |
| 31 | CA-93 | Tutorial controller hints use old bindings |
| 32 | CA-79 | Hub tour still points to the gateways |
| 34 | CA-70 | Class-pick cards still show old base template names |
| 35 | CA-04 | **Loss protection.** Build the Safe Pocket, free Camp Kit and loadout protection (D63, D88 to D90, D127) before the tutorial depends on them. Larger than a quick fix; split into one listing each. Whether protection also covers disconnect and collapse is an owner question. |
| 36 | CA-09 | **One raid timer.** Set the Forest Cabin region's `raidSeconds` to the map's 720 s (or drop it) and bring `Config.DefaultRaidSeconds` (900) inside D143's 10 to 12 minutes. |
| 37 | CA-12 | **Tutorial hints toward combat.** Reword `TutorialHints.luau` lines that treat hiding as required so they teach fighting, dodging and banking, with stealth optional. |
| 38 | CA-21 | **Gear affixes in combat.** Apply the approved stealth and shared Resource affixes (D170, D171) in combat before gear drops are enabled. |
| 39 | CA-25 | **Elite leaders.** Add leader elites with 2 to 3 followers and the 10 s scatter (D97, D98). |
| 40 | CA-26 | **Distinct challenge elites.** Give challenge elites that copy mobs distinct temporary names, then replace them with related creatures (D124). |
| 41 | CA-28 | **The Warden.** Build and place the Warden in Rust Junction (D114, D130). Larger than a quick fix. |
| 42 | CA-35 | **Finish the newer gear.** Add melee definitions for the three newer weapon bases, correct stale comments, and prepare a lossless migration before drops are enabled. |
| 43 | CA-36 | **Golden Railroad Spike.** Add the item at 1,250 Credits, dropped by the Trapper (D101, D126). |
| 44 | CA-38 | **Gear drop models.** Replace the Neon cube used for gear drops with primitive models within the 6-part limit. |
| 45 | CA-43 | **Regional material drops.** Tune component drops on the composed loot layers under D184. Waits for the owner's materials answers. *(Answered 2026-12-29: D191, D192; now waits for the crafting spec.)* |
| 46 | CA-44 | **Salvage only broken crafted gear.** Make the Blacksmith salvage path refuse unbroken crafted or bound gear (D50). |
| 47 | CA-49 | **Cloth recipes on the booster.** Show recipes that use Cloth on the resource booster offer before purchase. |
| 48 | CA-52 | **Foraging in every Realm.** Add a Foraging XP source in every Realm and align the skill XP assumptions with the simulation. |
| 49 | CA-55 | **Stat points.** Grant and apply stat points as D39 describes and verify the combined caps. |
| 50 | CA-56 | **Extend the economy simulation.** Add the Blacksmith, Convergence tribute, escalation and Rift Challenges to `economy_sim.luau`. |
| 51 | CA-63 | **Ashfall Union counted once.** Count the merged faction once for unlocks and rotations, keeping internal ids and earned FP. |
| 52 | CA-70 | **Display names.** Show Realm names instead of hub district names in `PlotState.luau`, and name the first Rust Lands region Dust Creek. Internal ids stay. |
| 53 | CA-71 | **Show purchased pedestals.** Show every purchased pedestal inside the Personal Realm; keep the exterior diorama to 1 or 2 trophies (D179). |
| 54 | CA-76 | **Combined v11 migration.** After fixes 12 and 13, prepare one v11 migration that preserves all current fields. |
| 55 | CA-77 | **Shared remote wrapper.** Move the Blacksmith, party queue and class dais handlers onto `Remotes.on`. |
| 56 | CA-78 | **Device performance check.** Measure lighting and loot readability on Android and Xbox before changing defaults. |
| 57 | CA-79 | **Hub budget gate check.** Replace the old gate-ring check in `hub_budget.luau` with a check for the central portal. |
| 58 | CA-81 | **Main questlines.** Assign main questlines in `RegionUnlocks` and replace Whisperwood's date unlock (D167). Waits for the owner's region-access and questline answers. *(Answered 2026-12-29: D214 to D216; now waits for the quests spec.)* |
| 59 | CA-87 | **Wire quest objectives.** Start objectives in raids and call `QuestService.onExtract`. |
| 60 | CA-88 | **No rank gate on main lines.** Remove the faction rank 2 requirement from the intended Slasher Town main finale, or move it to an optional reward. |
| 61 | CA-90 | **Squad leader time quest.** Pass the server-verified squad leader to the raid so D166 priority applies. |
| 62 | CA-91 | **Region-scoped quest steps.** Record the region of each objective event and check it on the server. |
| 63 | CA-93 | **Approved controller bindings.** Move skills to hold-LB and the flashlight to L3 (D45, D58), and generate hints from the same table. |
| 64 | CA-96 | **One binding table.** Move Crouch, Vanish, map and camera bindings into `Controls.luau`. |
| 65 | CA-98 | **Touch controls.** Use D62's 0.25 s hold and slide, contextual Use, and a saved button opacity setting. |
| 66 | CA-99 | **Character Menu in raids.** Open the unified Character Menu in raids instead of the separate Bag (D177). |
| 67 | CA-104 | **Pings and mute.** Hide the unused Mute control until fixed callouts exist, or build callouts that respect it. |
| 68 | CA-108 | **Analytics gaps.** Add an all-player onboarding measure and record Convergence chapters 1 and 2. |
| 69 | CA-112 | **Ritual waiting notice.** Show a waiting notice when a lone player tries to start the two-player ritual. |
| 70 | CA-118 | **Thornmother sounds.** Give the Thornmother distinct verified chase and attack sounds. |
