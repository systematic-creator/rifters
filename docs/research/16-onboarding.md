# 16 — Onboarding: the first session, tutorial and teaching systems over time

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D185 New places approved.** New Roblox places are approved for **Sundered Realm** and the **Rift Crossroads** tutorial, keeping D79 and D83. The owner creates them in Roblox; APIs cannot create places. No other new place is approved.
> - **D265 Shorter hub tour.** The hub tour is **shorter**.
> - **D266 Class explanation.** The class pick explains each class by **plain role and skills, with stats hidden by default**. A **toggle shows advanced stat summaries**.
> - **D267 Skill previews.** Inspecting or hovering a skill shows a **looping preview animation** in the style of Warframe. *Lead interpretation, pending owner change:* previews arrive with finished skill animations, with a text-and-icon fallback until then.
> - **D268 Tutorial replay loot.** Tutorial replays give loot **once a day**.
> - **D269 Tutorial skippers.** Players who skip the tutorial get the **starter kit only**.
> - **D270 Delayed hints.** Later systems are taught by **delaying hints, not access**.
> - **D271 Guide quests.** Advanced hints and refreshers are delivered as **short optional guide quests** framed as "filler" quests.

**Target file:** `docs/research/16-onboarding.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `1538e3d`, Game Bible rev 49, published reports 01–12 and reports 13–15. This report responds to sys_owner's request for a full research pass. New features remain on hold until the pass ends and sys_owner signs off. All new numbers and timings below are proposals.

## Summary

- Keep D65's order: hub tour, guided tutorial raid, mandatory class pick, then regular raids.
- Keep D117's five tutorial beats, but teach active combat, dodging and banking. Present stealth as an optional way to escape.
- Rift Crossroads remains the approved tutorial location and needs owner approval for a new place. A clearly marked fallback uses a private server of Slasher Town.
- Introduce later systems when the player first needs them, without adding unlock gates.
- Add a funnel that includes players who skip; the current funnel excludes skipped tours from its first-extract milestone.

## 1. What ships today versus what the docs say

| Area | Current main | Docs and decisions |
| --- | --- | --- |
| Hub tour | Saved, skippable steps: welcome, stash, Old Vesper, deploy board, extract or lose, deploy. The starter kit is granted once, including on skip. The wording still sends players to gateways and the horror booth [1, 2] | D22 and D23 define the tour and one-time kit. D65 adds the tutorial raid and class pick. D178 replaces the gateway ring with one central portal [3] |
| Tutorial raid | Four first-raid tips cover looting, hiding, extraction and light. No Rift Crossroads map exists in `games/extract/places/maps` [1, 4] | D83, D87, D94 and D117 approve a dedicated five-minute tutorial with five beats [5] |
| Tone | One first-raid tip says to run out of sight and hide [1] | D169 makes combat central and stealth optional [3] |
| Class pick | `HubClassDais.luau` contains the dais and deployment checks, active only with Hub V2. No server caller that binds the dais or calls these checks was found. The class panel shows stat and affinity summaries [6, 7, 8] | The launch lineup is eight classes after D129. Existing players pick on their next hub visit [9, 3] |
| Controls in hints | Tutorial hints have their own controller tokens: Run on L3 and Light on L1 [10] | D58 moves Light to L3. Report 14 proposes generating all hints from one control table [3] |
| Measurement | An enabled analytics module records an eight-step onboarding funnel. Skipped tours are excluded from the first-extract milestone [11, 12] | The same analytics doc says to treat this funnel as guided onboarding, not all-player conversion [11] |

## 2. Reference comparison: verified facts

| Reference | Verified fact | Use for Rifters (opinion) |
| --- | --- | --- |
| Hades | Players fight through changing combat rooms and return between attempts to a central home, where some activities become available as the story advances [13]. A training character in that home helps the player practise weapons [14] | Use each return to the Rifters hub to introduce one useful next action |
| Deep Rock Galactic | The first launch opens a tutorial that can be exited and replayed from the manual [15]. New players begin with one mission type and one region; an assignment introduces the others step by step [16] | Keep Rifters tutorials skippable and replayable. Start regular play with one recommended destination while leaving other available starter regions selectable |
| Genshin Impact | Many game systems unlock at successive Adventure Ranks, spreading new features across progression [17] | Stagger **explanations** in Rifters. Do not copy this into new level gates, which would conflict with the current access rules |
| Roblox onboarding | Recommends teaching essentials and the core loop, getting players to fun quickly, and leaving them with short-, mid- and long-term goals [18] | Shorten the time before the first action and end with one clear goal |
| Roblox analytics | If a later funnel step is logged, earlier missing steps are automatically counted as completed [19]. Retention reports measure returns on days 1, 7 and 30 [20] | Record skips separately so they do not look like completed tutorial steps |

## 3. First 15 minutes — proposal

The target below is **about 10 minutes** through the class pick and a short optional first look at the hub. A regular raid is 10–12 minutes, so the first 15 minutes end during that raid. Players should be able to extract early with a small haul. Report 02 estimates 17–22 minutes for the first full raid; the shorter hub tour proposed here reduces that somewhat, and the tutorial enables a class pick [21].

| Time | Step | What the player does |
| --- | --- | --- |
| 0:00–0:30 | Welcome | One card: enter a Rift, collect loot by fighting or sneaking, extract to keep it. The welcome screen offers **Start** and **Skip**. No settings or purchase screens are required |
| 0:30–1:30 | Kit | The guide beam points to Old Vesper. Take the one-time starter kit. Keep the existing order, opening the stash first and then visiting Old Vesper, but use a single short line for the stash [1, 3] |
| 1:30–2:00 | Portal | Follow the beam to the Central Rift. One card explains that the tutorial is safe and that a regular raid risks unbanked loot. Preselect the tutorial for a new player |
| 2:00–7:00 | Tutorial raid | Play the five beats below. **Skip tutorial** remains available from the start, with the existing confirmation |
| 7:00–8:00 | Class pick | Return to the hub, see banked tutorial loot, and follow the beam to the rift dais. Choose and confirm a class |
| 8:00–8:30 | Class practice | Read one short card about the chosen class and try Dodge in the hub if desired |
| 8:30–10:00 | Prepare | Return to the safe hub route: stash, then portal. Offer the starter main quest as one optional card. Ready-Up defaults to **Solo**, with Duos and Party visible. Recommend Slasher Town, without preventing another available starter region |
| 10:00–15:00 | First regular raid | Show only the hint relevant to the current action. Point to an extraction point once the player has collected a few items. The player may leave early or continue |

Do not force the player to manage the stash twice before the tutorial. Equip the starter kit automatically for the tutorial and tell the player. If the player reached the tutorial without visiting Old Vesper, use the existing starter-kit grant once; preserve its one-time flag.

**Skip paths.** Keep the two skips separate in saved logic. Skipping the hub tour grants the starter kit and offers the guided raid directly. Keep a second visible **Skip to class pick** so D94 still holds: a player can skip straight to the mandatory class pick. If the player closes the game, resume at the last saved stage.

**Existing players.** On their next hub visit, point any returning player without a class to the dais (D102). Make the tutorial optional. If they skip it, count it as done (D146). Give the one free class change and do not repeat the starter kit.

**First death in a regular raid.** Show a calm result: items kept, items lost, and how to start again. Introduce the free Camp Kit and Safe Pocket only if those systems are enabled; until then, describe only protections that actually work [21, 5].

## 4. Tutorial — proposal

### D117 beats, revised for D169

Keep the five beats, their order and the three genre corners. The proposed route is the horror alley, the western yard, the fantasy ruin, then extraction. The player still sees every launch genre before choosing a class.

| Beat | Current approved content | Proposed lesson | Approximate time |
| --- | --- | --- | --- |
| 1 | Loot a room | Horror alley: search one container and collect a fixed common item. Explain that collected loot is banked only by extracting. Show the flashlight as a way to see | 60 s |
| 2 | A Gremlin snatch | Western yard: one Gremlin takes a scripted tutorial trinket. Hit it to recover the trinket. If the player misses it, the trinket returns to a marked spot after 20 seconds. Teach that Gremlins steal items | 60 s |
| 3 | Break line of sight | A marked enemy shows a clear attack warning. The player dodges that warning. Then show that cover breaks line of sight and that the player can run to safety. Make hiding optional and allow the player to continue forward | 60 s |
| 4 | One elite fight against a Killer Doll at half health | Fantasy ruin: fight the same Killer Doll at half health. Use ordinary attacks and Dodge, and apply a bandage when hurt. Keep the fight readable and without gore | 90 s |
| 5 | Extract | Enter the marked exit and remain for the countdown. Show a short result with loot kept and the Camp Kit | 30 s |

Use one short card at a time. Generate button text from the control table, as report 14 proposes. The tutorial happens before class selection, so teach common actions there; introduce class skills on the first regular raid.

**Rules that stay.** The tutorial remains about 5 minutes, skippable from the start, unfailable and replayable. Going down returns the player to the last beat with nothing lost. The first completion keeps found loot and the Camp Kit [3]. No rare events, Rift Challenges or time-window caches occur in the tutorial, as report 13 proposes.

**Rewards and replays.** Use a small fixed first-run reward of common materials, decided with the economy simulation, rather than rare or legendary items. Proposed replay rule: replays repeat the lessons but grant no items, Credits, XP or FP after the first completion. Award tutorial rewards once using a saved server-side flag. A player who skips receives the starter kit and class pick, but not the first-completion tutorial loot; this is a proposal for the owner. If a new player skips everything, still make sure they can obtain the normal free starting equipment.

**Disconnects.** If a player disconnects during the first tutorial, resume the same beat or let them restart that beat from the hub, retaining already collected tutorial items. Do not apply regular-raid loss to the protected tutorial. Save any new tutorial state with a migration and tests.

### Where the tutorial lives

**Approved location:** retain **Rift Crossroads**, about 160 × 160 studs, built from primitives (D83, D87) [4]. It needs a new place, created only after lead and owner approval. This report adds no place.

**If no new place is available — option that changes D83 and D87:** run a solo tutorial mode in a **fresh reserved server of the existing Slasher Town place**. That map already has Gremlins and the Killer Doll [4]. Start near a searchable house, disable normal enemy spawning and escalation for that server, and use a short scripted route. Show western and fantasy previews as small, temporary primitive displays along the route, or as fixed preview cards before the class pick. Keep the normal map ID unchanged and distinguish the mode in server-saved data. Never mix tutorial players with regular squads.

Forest Cabin is another existing map, but its listed enemies differ, and its part and gameplay setup would also need a tutorial mode [4]. A lesson entirely inside the hub would avoid another teleport, but the hub is meant to stay calm and has a limited part budget.

**Interim change that needs no new place:** update the existing hub tour, first-raid tips and control hints now. Do not enable a mandatory tutorial gate until a working tutorial route exists, because a new player could otherwise be unable to reach the class pick.

## 5. Class pick — proposal

Keep the mandatory pick **after** completing or skipping the tutorial raid and **before** the first regular raid (D65). Wire the existing dais into hub startup and enforce the class check on both the old gateway deployment path and the central portal path before turning on Hub V2.

Show the eight launch classes in three Realm groups: Lantern's Rest, Rust Lands and Sundered Realm. Keep the existing select-then-confirm interaction, described in classes.md as one screen and two taps [9]. Do not preselect a class for the player.

Each card should show:
- class name and a simple primitive silhouette;
- one play-style sentence, such as **Knight: stays close and fights with melee**, based on the existing affinity descriptions;
- two or three short lines describing its actual starting skills and Dodge;
- **Good for beginners** only where a playtest supports that label. Until then, avoid these labels.

Move numeric stat growth into **More details**. Explain that any class can use gear from any genre and works best with its own genre [9]. Show the Personal Realm theme associated with the class.

State before confirmation that the first class change is free within 7 days (D103). Also warn prominently that changing class currently resets the base, as classes.md describes [9]. Existing players retain their D102 free change.

After confirmation, point to the first regular raid. During that raid, highlight one class skill at a safe moment. If the player skips the tutorial, include an additional optional lesson in the first regular raid: dodge, attack and heal, triggered when each becomes relevant.

## 6. Staggered teaching — proposal

The schedule delays **hints**, not access. Keep existing region, skill and faction requirements unchanged. Show only systems that are actually enabled. Queue one hint at a time, and hold non-urgent hints during combat. Store seen hints as compact saved flags. Put every lesson in a read-only **Guide** in the hub so players can reread it.

| Moment | Introduce | Hint or action |
| --- | --- | --- |
| Tutorial | Loot, attack, dodge, flashlight, healing, extraction | Five beats above |
| Class pick | Eight classes, one selected play style | Class cards |
| First regular raid | Class skills and resource bar, minimap, backpack slots and weight | Skill when a fight begins; minimap after landing; weight when the pack is half full |
| First return | Stash, trader, Credits, XP, one starter main quest | Offer Lamplighter's Round in Slasher Town or Water for Dust Creek in Dust Creek, from report 13, once contracts work |
| First death or before first regular raid | What is lost and what is protected | One warning before the first regular deployment; a detailed result after the first death |
| First unresearched gear extracted | Researcher, when available | Keep the existing toast and beam, at most three times [5] |
| Second regular raid or first duplicated gear | Blacksmith salvage and repair | Explain that crafting and building use materials matching the finished object |
| Third regular raid | Party Fill and fixed callouts | One optional card at Ready-Up; solo remains fully viable |
| Level 2 | Stat points | Show where to allocate the free point |
| When the pack is full or Rift Escalation first begins | Greed versus safety | **Extract to bank your loot, or stay for more risk** |
| Level 5 | New skill or passive slots; end of loadout protection | Explain both separately. The active-slot discrepancy below needs resolving first |
| After two or three extractions | Personal Realm, free home and public hub stations | One optional pointer; vendors and faction turn-ins remain in the plaza |
| First visit to another region or Realm | Different favorite materials; every region still has some of each common material | One line on the loading card |
| Days 2–7, by play milestone rather than calendar | Daily and weekly contracts, factions and FP, skill levels, optional Rift Challenges | At most two new system hints per session. Introduce factions as slow progression |
| When the first main questline finishes | Next region unlocked personally | Show the newly opened region and the requirement to bring a squad whose members have also unlocked it |
| Later | Housing decoration and visits, Convergence, prestige | Only when the feature ships and becomes relevant |
| Any time a premium offer is enabled | Premium shop | No purchase prompt during the first session; all offers remain subject to Bible 14 |

If a player reaches several milestones together, keep the lessons queued. Returning after a break shows one **Continue** hint pointing to the player's last tracked goal, not the whole tutorial again.

## 7. Metrics — proposal

Keep the existing `ExtractOnboarding` funnel unchanged for historical comparison. Add a separate first-session funnel that includes everyone, including players who skip.

| Step | Proposed all-player funnel |
| --- | --- |
| 1 | First hub join |
| 2 | Tutorial raid completed or skipped |
| 3 | Class selected |
| 4 | First regular raid arrived |
| 5 | First regular raid ended |
| 6 | Returned to hub after a regular raid |
| 7 | Second regular raid started |

Roblox automatically completes earlier funnel steps when a later one is recorded [19]. Record skips as separate events, because completing this funnel must not imply that the player played every tutorial beat. Track first successful regular extraction as a separate all-player milestone. Count tutorial and regular extractions separately.

Use a second, detailed tutorial funnel only for players who **start** the tutorial: each of the five beats, then tutorial extraction. Log a separate fixed-value event when someone skips the hub tour or skips the tutorial, including the beat number when applicable. If the player skips midway, analyze that event separately rather than counting the missing beats as learned.

Add fixed events for:
- tutorial checkpoint after going down, by beat;
- class selected, by existing class ID;
- first contract accepted and first contract claimed;
- second regular raid started;
- time bands for first hub join to class pick, and first hub join to first regular extraction.

Respect the existing limits: finite code-owned values, no personal information, at most 20 accepted attempts per player per rolling minute, and no effect on gameplay if analytics fails. Do not add device data to payloads [11].

Use Roblox's built-in day 1 and day 7 retention alongside these funnels [20]. Compare cohorts before and after the change. Investigate the largest drop between steps and the tutorial beat with the most repeated knockdowns. Set numerical targets only after collecting a baseline; no live player data was available for this report. Also run a small observed test with new players on Android and Xbox, without collecting personal details in analytics.

## 8. Conflicts found

1. The hub tour still directs players to gateways, while D178 uses one Central Rift Portal.
2. First-raid tips and part of the D117 tutorial sequence emphasize hiding, while D169 makes combat the main activity and stealth optional.
3. D83 and D87 require a dedicated Rift Crossroads tutorial map, but that map is not built and the current research rules prohibit new places without an owner decision.
4. Bible 3.12 lists six launch classes from D86, while D129 expands the launch lineup to eight.
5. The class dais module and class panel exist, but no server code was found that binds the dais or enforces its deployment check; the mandatory class pick therefore appears incomplete even for a future Hub V2 release.
6. Tutorial controller hints use L3 for Run and L1 for Light, which differs from D58.
7. The current onboarding funnel excludes skipped tours from the first-extract milestone, so it cannot measure all new players.
8. Bible 15 still lists tutorial failure and loot rules as unconfirmed drafts, although D117 confirmed them.
9. Character progression report 08 and D62 describe skill slots differently: report 08 gives three signature skills and Dodge at level 1, while `ClassKits` opens active slots at levels 1, 5, 15 and 25.
10. Current class-pick cards show older base template names, while D179 replaces those bases with Personal Realms.
11. The approved Safe Pocket, Camp Kit and loadout protection are still listed as unbuilt in report 02, while D117 promises a Camp Kit from the tutorial raid.

## 9. Recommendations

| Order | Change |
| --- | --- |
| **First** | Update hub tour directions, first-raid tips and controller hints; use the central portal when Hub V2 is enabled |
| **First** | Resolve the tutorial location: approve Rift Crossroads as a new place, or explicitly choose the existing-map fallback |
| **First** | Wire the class dais and deployment checks; rewrite class cards in plain language |
| **First** | Add the all-player funnel and separate skip and failure events |
| **First** | Build the five revised tutorial beats in the approved location, with a one-time reward |
| **Later** | Add the staggered hints and readable Guide as each underlying system ships |
| **Later** | Review funnel data and playtests, then adjust the slowest or most confusing steps |

## 10. Open questions for the owner

1. **Tutorial location:** A. Approve a new place for Rift Crossroads, keeping D83 and D87 (recommended). **Option that changes D83 and D87:** B. Run the tutorial in a private server of existing Slasher Town. **Another change:** C. Run it in existing Forest Cabin. **Another change:** D. Run a simpler tutorial in the hub.
2. **Tutorial beats:** A. Keep the five beats and update them toward active combat as proposed (recommended). B. Keep the current wording exactly. C. Keep the beats but remove the Gremlin theft and use only a combat dodge lesson. D. Allow the player to choose one genre corner instead of seeing all three; this would change D87.
3. **Hub tour length:** A. Shorten the presented tour, keeping existing step IDs and the one-time kit (recommended). B. Keep the current tour. C. Send new players directly into the tutorial and give the hub tour afterward; this changes D65. D. Offer only a skippable single welcome card before the tutorial.
4. **Class explanations:** A. Plain-language role and starting skills, with stats under More details (recommended). B. Keep current stat summaries. C. Add a short optional practice area in the hub. D. Let players try all classes before choosing; this needs a much longer tutorial.
5. **Tutorial replays:** A. First completion grants loot once; replays are practice only (recommended). B. Every replay grants a small amount of common loot. C. Replays grant loot once per day. D. Replays grant loot with no limit; this needs an economy review.
6. **Skipping tutorial rewards:** A. Skippers get the starter kit only (recommended). B. Skippers get the starter kit and the same tutorial loot. C. Skippers get tutorial loot if they later complete a replay. D. Skippers choose between the starter kit and a class-specific weapon.
7. **Teaching later systems:** A. Delay hints only, keeping existing access rules (recommended). B. Hide some menus until the player reaches each lesson, while keeping every system reachable from a Guide. C. Show all hints in the first session. D. Add level gates to hide whole systems.

## Sources

1. games/extract/shared/src/shared/Tutorial.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/shared/Tutorial.luau> (checked 2026-12-29).
2. games/extract/shared/src/server/Onboarding.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/server/Onboarding.luau> (checked 2026-12-29).
3. games/extract/docs/DECISIONS.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/docs/DECISIONS.md> (checked 2026-12-29).
4. docs/bible/04-maps.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/bible/04-maps.md> (checked 2026-12-29).
5. docs/bible/03-5-convergence-light-stash-onboarding.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/bible/03-5-convergence-light-stash-onboarding.md> (checked 2026-12-29).
6. games/extract/places/hub/src/server/HubClassDais.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/places/hub/src/server/HubClassDais.luau> (checked 2026-12-29).
7. games/extract/shared/src/client/ClassPickPanel.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/client/ClassPickPanel.luau> (checked 2026-12-29).
8. games/extract/shared/src/shared/Config.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/shared/Config.luau> (checked 2026-12-29).
9. games/extract/docs/classes.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/docs/classes.md> (checked 2026-12-29).
10. games/extract/shared/src/shared/TutorialHints.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/shared/TutorialHints.luau> (checked 2026-12-29).
11. games/extract/docs/analytics.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/docs/analytics.md> (checked 2026-12-29).
12. games/extract/shared/src/server/Analytics.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/server/Analytics.luau> (checked 2026-12-29).
13. Hades: How to play guide — Hades Wiki (community). <https://hades.fandom.com/wiki/How_to_play_guide_for_Hades> (checked 2026-12-29).
14. Skelly — Hades Wiki (community). <https://hades.fandom.com/wiki/Skelly> (checked 2026-12-29).
15. Deep Rock Galactic: How to Play Guide — Official Deep Rock Galactic Wiki. <https://deeprockgalactic.wiki.gg/wiki/How_to_Play_Guide_for_Deep_Rock_Galactic> (checked 2026-12-29).
16. Deep Rock Galactic: Assignments — Official Deep Rock Galactic Wiki. <https://deeprockgalactic.wiki.gg/wiki/Assignments> (checked 2026-12-29).
17. Adventure Rank — Genshin Impact Wiki (community). <https://genshin-impact.fandom.com/wiki/Adventure_Rank> (checked 2026-12-29).
18. Onboarding — Roblox Creator Docs. <https://create.roblox.com/docs/production/game-design/onboarding> (checked 2026-12-29).
19. Funnel events — Roblox Creator Docs. <https://create.roblox.com/docs/production/analytics/funnel-events> (checked 2026-12-29).
20. Retention — Roblox Creator Docs. <https://create.roblox.com/docs/production/analytics/retention> (checked 2026-12-29).
21. docs/research/02-core-loop-and-raid-pacing.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/research/02-core-loop-and-raid-pacing.md> (checked 2026-12-29).

Checks skipped: live Roblox onboarding, phone and Xbox playtests, live analytics dashboards, and a complete runtime trace proving that no dynamically loaded code binds the class dais.
