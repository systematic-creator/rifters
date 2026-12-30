# 13 — Quests, contracts and in-raid events: questlines, rewards and rare events

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D214 Region locks apply to everyone.** When quest-based region locks (D167) turn on, they apply to **everyone, existing players included**. *Lead interpretation, pending owner change:* show a one-time notice explaining why.
> - **D216 New multi-route main questline.** An **entirely new main questline** with **multiple routes to completion** opens the first locked region. Rewards **vary by route** and stay inside the income caps.
> - **D217 Main quests at the reward cap.** Main quests **unlock on claim**, and main claims are **shown first**. Existing caps stay.
> - **D218 Contract rewards.** Offer **more contracts with smaller rewards** inside the income caps, rather than one consolidated daily and weekly payout per faction.
> - **D246 Events and challenges.** **One Rift Challenge** may appear alongside a rare event.
> - **D259 Quest bosses later.** Quest bosses (D74) come **later, as optional side-line finales**.

**Target file:** `docs/research/13-quests-contracts-and-events.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `aec1463`, Game Bible rev 49, and reports 01–12 of this research pass. This report responds to sys_owner's request for a full research pass and follows sys_owner's 2026-12-29 direction on matching materials and regional resources. New features remain on hold until the pass ends and sys_owner signs off. All new numbers and changed objectives below are proposals.

## Summary

- **Connect quests to raids first.** Six objective types are written, but I found no runtime code that starts them or saves contract progress at extraction.
- Reuse the existing stories as each region's main questline. Give the first region of each Realm a short line with no faction-rank, random-loot, time or event requirement.
- Use one board for main quests, side lines, dailies, weeklies and hidden quests. Give every type the D110 and D118 reward format, funded by removing other quest rewards.
- Use one server schedule for events. Time of day is background; Blood Moon and Rift Surge replace that raid's Rift Challenges; only one combat encounter runs at a time.

## 1. What ships today versus what the docs say

| Area | Current main | Docs and decisions |
| --- | --- | --- |
| Board | The hub contract board starts `QuestService`. Players can hold 3 contracts | Accept, do the objective in a raid, extract, then claim at the board [1, 2] |
| Contracts | Five genre pools contain 78 entries: horror 19, western 17, cartoon 15, fantasy 12, sci-fi 15 | There are six objective types; the number six does not describe the genre pools |
| Availability | Loading the pools offline made all 36 horror and western entries available. The other 42 are valid by that check but have no registered map | Only available content should be offered [3] |
| Raid integration | Eliminate, capture, defend, escort, scavenge and survive hunted exist as modules. No raid runtime caller was found for starting them or for `QuestService.onExtract` | The design doc says the lead wires objectives into raid boot [4, 5] |
| Objective markers | Both registered maps have capture zones and carry-item markers. I found no defend or escort markers in the map builds | Defend and escort need their own markers [4] |
| Questlines | 16 lines exist in data, 60 steps in total. Comments already call `lamplighters_round` Slasher Town's main line. `RegionUnlocks.MainLines` is empty | Finishing a region's main line personally unlocks the next region (D167) [6, 7] |
| Quest bosses | No quest-boss contract kind | D74, D100, D109: spawns anywhere in the region, replaces that region's boss, pays a normal reward plus 1 Rift Shard |
| Rewards | Fixed Credits and FP; some finales add one item. Live-map daily contracts pay 50–82C; lines pay 40–70C; weekly contracts pay 240–495C | D110 and D118: about 150–250C, 5–15 of one material and 1 Common–Rare item, scaled per pool |
| Faction swap | Every one of the seven open faction records still offers 3 dailies and 2 weeklies. The function that removes slots is used by the economy simulator, with no live caller found | Contracts replace one daily and one weekly faction quest [8, 9] |
| Events | Rift Challenges run from their own boot script. A time-window cache is wired into raids | Rare events and hidden quests remain design only [10, 11, 4] |
| Time-specific quests | The limit and raid time override exist. Only test contracts name a time stage. The raid server does not know the squad leader, so the first joining holder wins | D166 gives the squad leader priority, then the first member holding one [5, 12] |

## 2. Reference comparison: verified facts

| Game | Verified fact | Use for Rifters |
| --- | --- | --- |
| **The Witcher 3** | The journal separates main quests, secondary quests, contracts, treasure hunts, completed quests and failed quests. Notice boards offer monster contracts and local announcements [13, 14] | Keep every quest on one board, but separate the tabs |
| **Monster Hunter World** | Assignments advance the story. Investigations are discovered through tracks and show reward quality. Bounties are passive tasks completed during other quests [15] | Only main lines unlock regions. Let dailies and weeklies progress during the same raid |
| **Warframe** | Main quests are divided into story arcs, with separate side quests. In 2019 Digital Extremes replaced random timed alerts with Nightwave, citing missed rewards and missing access to essential resources [16, 17] | Never put required progression or essential materials behind a short time window |
| **Old School RuneScape** | Dragon Slayer I builds toward one dragon through preparation, three map pieces and traveling to the island of Crandor. Completing it gives access to buying and wearing the rune platebody [18] | Give each short line a setup, a middle step and a memorable finish that opens something lasting |

## 3. Structure and quest taxonomy — proposal

| Type | Player purpose | Frequency and limits | Reward rule |
| --- | --- | --- | --- |
| **Main questline** | Learn a region and open the next one | One line per region, 3–4 steps, never expires | Each step pays once; finale adds one existing bound keepsake |
| **Side questline** | Optional Realm stories | 3–5 steps once per profile; may require faction rank | Same template; no region gate |
| **Daily faction quest** | Easy task that fits normal looting | Resets at 00:00 UTC | Template reward plus faction FP |
| **Daily contract** | Directed action such as capture or scavenge | Shown alongside the daily faction quests | Template reward plus faction FP |
| **Weekly** | Longer goal across several raids | Resets at the existing UTC week boundary | Larger reward; FP set per faction as described below |
| **Quest boss contract** | Optional hunt | Uses the existing contract caps; initially one non-repeatable side-line finale per boss | Normal reward + 1 Rift Shard + separate D105 boss loot |
| **Freelance job** | Optional Credits for players without a faction preference | Still off at first; existing limit 2 per day | Fund from the same caps; no FP |
| **Hidden quest** | Discovery | 1 active at a time, 2–3 steps, once per profile | One finale payment |
| **Event** | Surprise variation within a raid | Never required | Loot or a loot swap, not a new quest currency |

**Board tabs:** Main, Today, This week, Discoveries and Journal. Pin the main step for the player's current region at the top. Show the Ashfall Union once, as proposed in report 09, while preserving internal faction IDs.

- **Main lines are personal and never rank-gated.** Set every main step to rank 1. Side lines can keep faction-rank requirements. This keeps slow faction progression independent of region access.
- Keep the limit of **3 accepted contracts**. The board can show the main step as a suggestion even when all slots are full.
- Show only objectives in regions the player has unlocked. Add an optional region to contract scope; today scope names a whole map or a genre. Existing map-scoped contracts keep working.
- One action can advance every compatible accepted quest, as shared progress already does. Each player still receives only their own reward.
- Squad members must accept their own copy. Do not reduce anyone's progress when another member leaves. Warn before abandoning a completed but unclaimed reward, because abandoning currently discards it.
- Keep at most **one active time-specific quest** (D166). Pass the trusted squad leader from the hub server so the leader's choice takes precedence. Main steps never require a time stage.
- Raise the saved quest-line limit in report 11's combined save migration before adding more lines. Current data already defines 16 of the 20 available entries, before counting future regions.

**Hidden quests.** Keep the existing 2.5% tell, one active hidden quest and one payment per profile. Do not offer a hidden starter whose later steps need a locked region. The Lantern's Rest example needs Forest Cabin, so offer that starter only after Forest Cabin is unlocked or remove that step. Hidden quests and events never unlock required content.

## 4. Objectives — proposal

| Order | Objective | Recommendation |
| --- | --- | --- |
| 1 | **Eliminate** | Keep boss-knockdown contracts available. Do not offer mob-kill contracts at launch: D143 says mob kills give no quest credit at launch. Changing this requires the clearly marked option in question 6 [19]. Weekly boss contracts remain within existing limits |
| 1 | **Capture** | Connect first. Both hold-zone and carry-out already have markers on both registered maps |
| 2 | **Scavenge** | Add to dailies. Accept 2–4 common alternatives. Do not make the first region unlock depend on a rare drop. Keep the ban on asking for shop items |
| 3 | **Defend** | Add markers to both maps, then offer as optional weekly or side content. It creates a clear co-op moment but adds up to three waves |
| 3 | **Escort** | Add later to side lines. The primitive ward works, but a slow companion is less comfortable on a phone |
| 3 | **Survive while hunted** | Keep optional and consent-based. Preserve the existing warning and time limits |
| 4 | **Quest boss** | Build after the boss changes in report 04. Use the Trapper first, then the Hollow Knight, as optional side-line finales |
| — | **New objective types** | Build none now. "Investigate a landmark" can already be a short hold-zone objective |

At first connection, record carry and scavenge completion before contract progress, then save all of it with the extraction; clear unfinished raid progress on death, collapse or leaving. If a player extracts during escalation, the successful extraction still counts.

**Quest-boss coordination.** The boss spawns at a server-chosen safe point anywhere in the region, away from exits, and replaces only that region's region boss (D74, D100, D114). If squad members hold different quest-boss contracts for the same region, use the leader's contract, otherwise the first member's, and show this before launch. Only squads whose members hold the active contract meet that boss. Every holder who extracts can claim the normal reward plus **1 Rift Shard**; boss loot follows D105 separately. Keep the first quest-boss contracts limited to one completion per profile.

## 5. Rewards and caps — proposal

### Reward table

Credits below are before the D41 genre multiplier. All values are tunable drafts. The standard row is the confirmed D110/D118 template.

| Type | Credits | Materials | Item | FP |
| --- | --- | --- | --- | --- |
| Daily faction quest or standard daily contract | 150–250 | 5–15 of one material | 1 Common–Rare | Preserve each faction's simulated FP budget; see below |
| Main-line step or side-line step | 150–250 | 5–15 of one material | 1 Common–Rare | Count within that faction's FP budget |
| Main-line or side-line finale | 150–250 | 5–15 of one material | 1 Common–Rare, plus the existing once-per-profile keepsake | No extra FP lump |
| Harder or rare daily contract | 225–275 | 10–18 of one material | 1 Uncommon–Rare | No higher than the equivalent standard daily |
| Weekly, chosen from faction weekly and weekly contract | 400–500 | 15–25 of one material | 1 Uncommon–Rare | Faction weekly FP only as needed to preserve current pace; weekly contracts keep 0 FP |
| Quest boss contract | 150–250 | 5–15 of one material | 1 Common–Rare **+ 1 Rift Shard** | Normal contract FP |
| Hidden quest finale | 150–250 | 5–15 of one material | 1 Common–Rare; any named reward replaces this item rather than adding another | At most the daily contract FP |
| Freelance job | 150–250 | 5–15 of one material | 1 Common–Rare | 0 |

Set material draws to report 06's distribution. Slasher Town favors **Lumber, Cloth and Paper**; Dust Creek favors **Stone, Scrap Metal and Leather**, until Stone is approved, use Scrap Metal, Leather and Mechanical Parts. Use the three favorite shares of 25%, 15% and 12%, with some chance for every other common material. Rare Realm, regional, mob and boss materials stay mostly in exploration, mob and boss drops. "Scrap" means Scrap Metal (D123).

Build one shared generator keyed by **quest type × genre × rarity**, as D110 requires. Do not hand-write a separate list for every combination at first; each key points to existing items. Add a contract rarity field with Standard as the default. Show the range before acceptance, for example: "Reward: 150–250C, 5–15 Lumber, Cloth or Paper, 1 Common–Rare item". The server rolls once at extraction or claim and saves the result so retries cannot reroll.

### Funding and caps

Three contract payouts of 200C already equal the **600C daily contract cap**. Raising today's 50–82C dailies without removing other rewards would add income. Use this staged change:

1. **Connect and swap.** When raid contracts start working, apply the documented swap: each faction's daily faction quests go from 3 to 2, and weekly faction quests from 2 to 1, with one contract of each added.
2. **Then consolidate for D118.** Each visible faction shows up to **3 daily choices** and **2 weekly choices**. The player may claim **1 daily reward and 1 weekly reward per visible faction per period**. Main steps appear separately.
3. A main, side, hidden or quest-boss claim **replaces that faction's daily reward for that day** when one is still available. If the player already claimed that day's reward, the special claim remains available and replaces the faction's next daily reward. Show this on the board before claiming. Unlock the next region when the final step is claimed, as now.

Illustration for The Lantern Wake, offering every current legacy slot: its daily quests average **109C**, so 3 × 7 × 109 = **2,289C per week**. Its weekly quests average about **559C**, so 2 × 559 ≈ **1,117C**. Together that is about **3,406C per week**. Under consolidation, 7 daily rewards averaging 200C plus one weekly averaging 450C give **1,850C per week**. Eight rewards also add materials and items. At an illustrative 10 materials × 8C and one 50C item, that is another **1,040C**, for about **2,890C** in total. This compares offered value, not what players actually claim. Current contracts are also offered, so the live comparison must include them.

Keep the existing caps:
- **3 contract payouts per day, 12 per week, 600 Credits and 120 FP per day** from contracts. Keep counting contracts, line steps and hidden quests against these limits. Apply caps before the D41 multiplier: at 1.10× these become 660 Credits and 132 FP.
- At most **2 freelance payouts per day**. Count **all weapons and wearable gear** toward the existing **1 gear reward per week**, rather than only weapons. A finale pays once per profile.
- No payout when the stash cannot hold the whole reward: leave the claim ready and ask the player to make space.
- Keep completed repeatable rewards claimable for **7 days**, as proposed in report 09. Main steps already never expire.
- Main steps that reach a payout cap stay ready. The board warns the player to claim main steps first.

**FP.** Fewer, larger Credit rewards must not speed up factions. Set the consolidated FP for each visible faction from the FP that players actually earned from the removed slots, and keep it **at or below** that amount. Also apply report 09's proposed limit of 90 FP per visible faction per day and keep its separate one-time Convergence reward. Never sell FP or add FP boosters. Put value limits on reward items so selling them does not bypass these rules; bind finale keepsakes.

**Taper.** D142 permanently keeps the taper off on the highest live tier. Remove it there for contracts, faction quests and event loot before releasing new rewards. Lower tiers may taper after higher tiers exist.

Before enabling consolidated rewards, run `economy_sim` for cautious, steady and greedy players, including first-time players doing main lines. Required results: total Credits within +3% of baseline, quests at most half of Credit income, no faction's FP above baseline and no faction rank earlier. If the simulation fails, **do not ship the increase**; reduce the remaining offer counts or ask the owner to choose a lower scaled D118 range.

## 6. One plan for in-raid events — proposal

| Layer | What happens | Proposed schedule | Reward |
| --- | --- | --- | --- |
| **Background time** | Dawn, day, dusk and night, with existing small mob modifiers | Every raid. A time-specific quest sets the starting stage (D166) | None |
| **Rare event** | Blood Moon or Rift Surge | Roll once after the starting time is settled. Keep 7.5% for Blood Moon when eligible, otherwise 1.5% for Rift Surge | Value-matched loot swaps; existing rare-event rules |
| **Rift Challenge** | D173 optional floating rifts | Only if no rare event was rolled. Keep current timing: first at 120–210 s, then every 240–360 s, at most 3, one at a time | Existing 1–3 rolls, plus at most 2 escalation rolls |
| **Time-window cache** | One Night Cache at dusk or night | Keep 35% when eligible, as a loot variation. Use a different spot from any surge cache or hidden tell | Replaces that spot's loot |
| **Hidden tell** | Marked container | Separate 2.5% discovery roll; hidden clues are not combat events | Starts a capped hidden quest |
| **Rift Escalation** | Existing overtime | Starts when the normal raid clock ends | Existing escalation rules |

- **Tutorial:** no rare events, challenges or time-window caches in the first tutorial raid.
- **One combat encounter at a time.** Priority: extraction and arrival, then a quest boss or other engaged boss, then a defend, escort threat or hunted quest encounter, then a Rift Challenge or Rift Surge pulse. If the player tries to start a Rift Challenge during another encounter, leave the rift available and show "Finish your current fight first". Delay other pulses or challenges until **15 seconds** after the encounter ends, matching report 04.
- **Quest bosses and legendary rifts:** when a squad holds a quest-boss contract, a legendary Rift Challenge uses an elite instead of spawning another boss in that region. This preserves D100 and D114. Apply the existing tone table to every cross-Realm visitor, including legendary rifts; Sundered Realm remains serious.
- **Shared enemy budget:** count challenge, defend and event enemies against one raid total, using the lower of the map budget and `Config.Mobs.MaxAlive` (20; default 14). The challenge spawner currently checks only its own limit of 6.
- **End of the normal clock:** keep the existing rule that new Rift Challenges do not appear in the last 150 seconds. Start no new rare-event pulses or time-window encounters during escalation. An already active challenge follows its existing escalation rules.
- **Presentation:** one queued banner at a time. Every rarity and time stage uses words and a shape as well as color. Use primitive parts, respect reduced motion, and show only discovered or relevant event markers on the minimap.
- **Economy and fairness:** events give no direct FP. Add all event types to the simulation and require the existing rare-event limit of Credits and FP within +1%. Event chances cannot be bought or rerolled with Robux. Community goals remain optional server-wide events or cosmetics under D167; their schedule belongs to report 17.

## 7. Starter questlines — proposal

Keep the existing line IDs, stories and finale keepsakes. Change only the objectives of these two starting lines so both use capture objectives only. All steps are rank 1, solo-completable and finish only after extraction and claim.

### Slasher Town — *Lamplighter's Round* (`lamplighters_round`), The Lantern Wake

Old Vesper wants the town's dark street lamps lit again.

| Step | Proposed objective | Story beat |
| --- | --- | --- |
| 1 | Hold the existing `church_yard` zone for 20 seconds | Check the church yard lamps; Gremlins chewed the town's wiring |
| 2 | Hold the existing `crossroads` zone for 30 seconds | The Wake relights the lamp at Main and Elm |
| 3 | Carry a bound lamp core from the existing Slasher Town quest-item marker and extract | Bring out the lamp core so the Wake can light the road to the forest |

The finale keeps the existing **Antique Music Box**, worth 150C, as its once-per-profile keepsake. It unlocks **Forest Cabin**. The current line uses scavenge, escort and two hunt windows, with rank 2 required for its finale.

### Dust Creek — *Water for Dust Creek* (`water_for_dust_creek`), Ashfall Union

Sheriff Hale thinks the town's dry pump can run again.

| Step | Proposed objective | Story beat |
| --- | --- | --- |
| 1 | Hold the existing `main_street` zone for 20 seconds | Meet the residents on Main Street and learn why the pump is dry |
| 2 | Hold the existing `water_tower` zone for 30 seconds | Hale checks the tower pipes |
| 3 | Carry a bound pump valve from the existing Dust Creek quest-item marker and extract | The pump needs the valve the miners left behind |
| 4 | Hold the existing `main_street` zone for 30 seconds | Hold the street while the first water comes through |

The finale keeps the existing **Coyote Charm** as its once-per-profile keepsake and unlocks **Rust Junction**. Keep four steps so saved step numbers retain their meaning. The Trapper fight stays in an optional side line, *The Long Way to Boot Hill*, once quest bosses exist.

**Migration.** Players who finished either line stay finished. Ready claims remain ready. For an unfinished step, preserve the same fraction of progress, rounded down. Before enabling gates, preserve Forest Cabin and Rust Junction for existing players as proposed in report 12. Carry objectives award progress when extraction succeeds; preserve the existing rule that a squadmate can carry out a dropped quest item.

**Next regions, later.** Keep `bramble_vigil` as Forest Cabin's main line after defend, escort and its markers are connected, and give that line a Forest Cabin region scope. Today its steps are scoped to the whole `slasher_town` map, so actions in either region can count. Write Rust Junction's main line before gating the region after it.

## 8. Conflicts found

1. Six quest objective modules and the contract board exist, but no raid runtime caller was found that starts those objectives or commits their progress at extraction.
2. Quest data already describes intended main lines, but `RegionUnlocks.MainLines` assigns none, so no region is gated by a questline.
3. The Lantern Wake's intended Slasher Town main finale requires faction rank 2, which would tie D167 region access to faction progression.
4. The faction rotation swap is applied in the economy simulator, but no live caller was found; live faction records still offer all 3 daily and 2 weekly quests alongside contracts.
5. D110 and D118 specify about 150–250C plus materials and an item for all quest types; current contracts pay fixed, mostly smaller rewards, and three 200C contracts reach the 600C daily cap.
6. Several quest design sections still say there is no gameplay code or that later objectives exist only as test contracts, although non-test questlines use those objectives.
7. The weekly gear cap checks only weapons, and a claim can silently discard reward items that exceed the stash limit.
8. D166 gives the squad leader's time-specific quest priority; the raid server does not know the leader and uses join order.
9. Rare events, Rift Challenges and time-window caches follow different overlap and economy rules; challenge spawns check a separate limit of 6 rather than the shared raid mob limit.
10. Quest contracts are scoped to maps or genres, so Forest Cabin quest steps currently count anywhere on the Lantern's Rest map.
11. The hidden-quest event document allows late joiners to see a running event, while the squad section says joining mid-raid is not possible.
12. The quest document both states that "Scrap" means Scrap Metal under D123 and says that this still needs confirmation.
13. The existing Slasher Town main finale gives an item worth 150C, while the Dust Creek main finale gives one worth 9C.

14. D143 says mob kills give no quest credit at launch, but the current contract pools contain mob-elimination dailies, weeklies and side-line steps.

## 9. Recommendations

| Priority | Change |
| --- | --- |
| **First** | Connect boss-knockdown and capture objectives to raids, keeping mob-kill quest credit off under D143, extraction and failure cleanup; apply the faction swap at the same time |
| **First** | Implement D142's permanent exemption and prevent claims from losing items when storage is full |
| **First** | Add region scope, designate the two starter lines, migrate existing saves and then enable region gates |
| **First** | Add one shared event and combat schedule and one shared mob budget |
| **Next** | Simulate and introduce consolidated D110/D118 rewards, including materials and FP |
| **Next** | Build quest-boss contracts after boss changes; offer optional scavenge, defend, escort and hunted content |
| **Later** | Add rare events, hidden quests and optional time-specific contracts; then write lines for later regions |

## 10. Open questions for the owner

1. **Starter lines:** A. Reuse existing line IDs and stories with the simpler objectives above (recommended). B. Keep the existing objectives and connect all six types before opening gates. C. Create entirely new main lines. D. Let players choose one of two main lines per region.
2. **D118 funding:** A. Show several choices and pay one consolidated daily and one weekly reward per visible faction (recommended). B. Keep current offer counts and use lower scaled values for ordinary dailies, still within D118's scaling rule. C. Increase other quest-income reductions and retain the current swap. D. Raise the daily caps, which would break the existing cap rule.
3. **Main-line progression under caps:** A. Keep unlocking on final claim and show main claims first (recommended). B. Unlock at successful extraction and leave the reward pending. C. Give main steps two additional payouts per week; this raises a cap. D. Let main steps pay no Credits and unlock immediately on extraction.
4. **Events:** A. Rare events replace Rift Challenges for that raid; time caches may accompany either (recommended). B. Allow one Rift Challenge during a rare event. C. Allow only one of any rare event, challenge or time cache per raid. D. Keep each system independent.
5. **Quest bosses:** A. Build them after the starting lines as optional side-line finales (recommended). B. Add them to the two starting lines before release. C. Add repeatable weekly quest-boss contracts within caps. D. Defer all quest bosses until after launch.

6. **Mob-kill quests:** A. Keep mob-kill quest credit off at launch under D143 and use the capture-based starters above (recommended). B. Explicitly change D143 and enable mob-kill contracts with the existing count limits. C. Enable mob-kill contracts only after launch as optional dailies. D. Convert all mob-kill contracts into capture contracts.

## Sources

1. docs/bible/03-6-quests-and-bases.md — Rifters repository at aec1463. <https://github.com/systematic-creator/rifters/blob/aec1463/docs/bible/03-6-quests-and-bases.md> (checked 2026-12-29).
2. games/extract/shared/src/server/QuestService.luau — Rifters repository at aec1463. <https://github.com/systematic-creator/rifters/blob/aec1463/games/extract/shared/src/server/QuestService.luau> (checked 2026-12-29).
3. games/extract/shared/src/shared/Quests/init.luau — Rifters repository at aec1463. <https://github.com/systematic-creator/rifters/blob/aec1463/games/extract/shared/src/shared/Quests/init.luau> (checked 2026-12-29).
4. games/extract/docs/quests.md — Rifters repository at aec1463. <https://github.com/systematic-creator/rifters/blob/aec1463/games/extract/docs/quests.md> (checked 2026-12-29).
5. games/extract/shared/src/server/RaidManager.luau — Rifters repository at aec1463. <https://github.com/systematic-creator/rifters/blob/aec1463/games/extract/shared/src/server/RaidManager.luau> (checked 2026-12-29).
6. games/extract/shared/src/shared/RegionUnlocks.luau — Rifters repository at aec1463. <https://github.com/systematic-creator/rifters/blob/aec1463/games/extract/shared/src/shared/RegionUnlocks.luau> (checked 2026-12-29).
7. games/extract/shared/src/shared/Quests/contracts/horror.luau — Rifters repository at aec1463. <https://github.com/systematic-creator/rifters/blob/aec1463/games/extract/shared/src/shared/Quests/contracts/horror.luau> (checked 2026-12-29).
8. games/extract/shared/src/shared/Faction.luau — Rifters repository at aec1463. <https://github.com/systematic-creator/rifters/blob/aec1463/games/extract/shared/src/shared/Faction.luau> (checked 2026-12-29).
9. games/extract/shared/src/shared/Config.luau — Rifters repository at aec1463. <https://github.com/systematic-creator/rifters/blob/aec1463/games/extract/shared/src/shared/Config.luau> (checked 2026-12-29).
10. games/extract/shared/src/shared/RiftChallenges.luau — Rifters repository at aec1463. <https://github.com/systematic-creator/rifters/blob/aec1463/games/extract/shared/src/shared/RiftChallenges.luau> (checked 2026-12-29).
11. games/extract/shared/src/shared/TimeStageRules.luau — Rifters repository at aec1463. <https://github.com/systematic-creator/rifters/blob/aec1463/games/extract/shared/src/shared/TimeStageRules.luau> (checked 2026-12-29).
12. games/extract/docs/DECISIONS.md — Rifters repository at aec1463. <https://github.com/systematic-creator/rifters/blob/aec1463/games/extract/docs/DECISIONS.md> (checked 2026-12-29).
13. The Witcher 3 journal — Witcher Wiki. <https://witcher-games.fandom.com/wiki/The_Witcher_3_journal> (checked 2026-12-29).
14. Notice board — Witcher Wiki. <https://witcher-games.fandom.com/wiki/Notice_board> (checked 2026-12-29).
15. Monster Hunter World quests — Monster Hunter Wiki. <https://monsterhunterwiki.org/wiki/MHWorld/Quests> (checked 2026-12-29).
16. Quests — WARFRAME Wiki. <https://wiki.warframe.com/w/Quests> (checked 2026-12-29).
17. Nightwave - The Wolf of Saturn Six: A Farewell to Alerts — Digital Extremes, February 22, 2019. <https://forums.warframe.com/topic/1063459-nightwave-the-wolf-of-saturn-six-a-farewell-to-alerts/> (checked 2026-12-29).
18. Dragon Slayer I — Old School RuneScape Wiki. <https://oldschool.runescape.wiki/w/Dragon_Slayer_I> (checked 2026-12-29).
19. games/extract/docs/mobs.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/docs/mobs.md> (checked 2026-12-29).

Checks skipped: live Roblox raid on phone or Xbox; full economy simulation of the proposed rewards; open changes not yet merged to main; measurement of defend, escort and hunt duration.
