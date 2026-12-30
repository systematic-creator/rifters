# 11 — Performance, saves and technical limits: budgets, streaming, profiles and anti-cheat

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](../../games/extract/docs/DECISIONS.md). Building waits for signed-off specs.
>
> - **D295 Neon fallback.** *Lead interpretation, pending owner change:* the per-group Neon limit (D252) is **verified in phone tests**. If it is over budget, the hub **falls back to the whole-hub limit**.

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D251 Per-region part limits.** Map part limits become **per region, set after phone tests**. Current whole-map limits hold until then.
> - **D252 Hub Neon per group.** The hub's **40-Neon limit applies per group**, as `hub_budget` counts it, replacing the whole-hub reading. *Design note:* watch phone performance. *(2026-12-29: see D295.)*
> - **D254 Phone graphics default.** Phones default to **Medium** graphics, lowered if tests fail.
> - **D255 Memory targets.** Memory targets come **from baseline device tests**.

**Target file:** `docs/research/11-performance-saves-and-tech.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `0926c82`, Game Bible rev 49, the open Personal Realm progression change, and reports 01–10 of this research pass. This report responds to sys_owner's request for a full research pass. New features remain on hold until the pass ends and sys_owner signs off. All new numbers below are proposals.

## Summary

- Keep every current gameplay and content cap. **Slasher Town has 4,940 parts**, only 59 below the 4,999 maximum, and is at its Neon cap of 29.
- Multi-region Realms and Personal Realms are feasible. First enable and verify streaming in map project files, and give Personal Realms a server-controlled floor and movement.
- Keep one shared, session-locked profile. Add validation and size checks to the base block, then combine existing optional fields into the next version, **v11**.
- Keep anti-cheat corrections and flags without bans. Bring separate handlers into one inventory and extend existing checks to newer systems.
- Use one low-end Android phone and the owner's Xbox for repeatable tests before adding regions.

## 1. What ships today versus what the docs say

Offline budget tools at `0926c82` reported:

| Place | Parts | Lights | Transparent | Neon |
| --- | ---: | ---: | ---: | ---: |
| Slasher Town, including Forest Cabin | 4,940 | 19 | 48 | 29 |
| Dust Creek, including Rust Junction | 3,535 | 14 | 110 | 14 |
| Separate Forest Cabin build | 2,442 | 1 | 49 | 2 |
| Sundered Realm, unreleased | 1,557 | 21 | 131 | 28 |
| Wacky World, unreleased | 378 | 0 | 47 | 0 |
| Hub, current peak | 2,759 | 47 | 133 | 687 |
| Hub V2, projected | 2,204 | 47 | 130 | 630 |

These are static builds; players, enemies and runtime loot add more during play. All four budget tools for maps, hub, mobs and plots exited successfully.

| Area | Current code | Documents |
| --- | --- | --- |
| Streaming | Hub project enables streaming with a 400-stud target and 96-stud minimum. None of the five map project files specifies streaming | D115 and `maps_genres.md`: neighboring regions stream in; map projects enable streaming at about 256 studs |
| Saves | `Stash.Version = 10`. Class and premium data are cleaned separately in `ProfileStore`; skills and gear are cleaned in `Stash`. Base and progress pass through unchanged | D56, Bible 3.11 and `status.md` describe planned v11–v13 |
| Enemies | Most alive mobs: 14 in Slasher Town, 10 in Dust Creek and Sundered Realm, 8 in separate Forest Cabin and Wacky World | Same 14 maximum |
| Security | Central remote wrapper checks rate and arguments. Blacksmith, party queue and class selection have their own rate-limited handlers | D19: log and correct, never ban |
| Publishing | Production universe ID is still 0 | Merges to main publish to Dev; a separate production release needs an owner-approved tag |

## 2. Reference comparison — verified facts

| Source | Verified fact | Application (proposal) |
| --- | --- | --- |
| Roblox performance design | Choose a lower-end baseline device and test throughout development. Studio and its device emulator are not accurate for measuring client memory. [1] | Test on a real Android phone |
| Roblox performance diagnosis | Default client frame-rate cap and server heartbeat are 60 FPS. Roblox advises keeping server memory below 50%. Developer Console shows memory, network and script performance. [2] | Record both client and server measurements |
| Roblox streaming | Increasing streaming radius increases memory and bandwidth needs. Objects can remain loaded beyond the target radius, depending on stream-out settings. Streaming cannot be enabled by a script. [3] | Set streaming in project files and measure actual loaded content |
| Roblox DataStores | A key value can contain up to 4,194,304 characters. Each key has a write throughput limit of 4 MB per minute; writes are rounded up to kilobytes. [4] | Keep profiles far smaller and avoid unnecessary saves |
| Roblox security | The server should validate request types, sizes, permissions, distance and timing, and apply rate limits itself. [5] | Use the same server checks for every current and new action |
| GDC mobile talk | Google and the developer of a mobile game describe profiling and performance work when bringing games to Android. Only the abstract was read. [6] | Base device targets on measured sessions |

## 3. Budgets — proposal

The existing target in `hub-world.md` is a steady **30 FPS on a 2 GB Android phone** at default quality and **60 FPS** on mid-range devices. Keep it. Touch devices on automatic quality currently use the medium visual tier, so test that default as well as low quality.

| Measure | Low-end Android | Mid-range Android | Xbox and PC |
| --- | --- | --- | --- |
| Frame rate | Steady 30 FPS; 95% of frames within 40 ms | 60 FPS target; stay above 30 | 60 FPS target; stay above 30 |
| Client memory | Set a baseline on a chosen 2 GB phone; investigate if any session grows more than 20% above that device's baseline | Same baseline method | Same baseline method |
| Raid map parts | Fewer than 5,000 | Same | Same |
| Raid lights, transparent, Neon | 21 lights, 132 transparent, 29 Neon | Same | Same |
| Hub server parts | 3,200; 150 transparent | Same | Same |
| Enabled hub lights on client | 24, following `hub-world.md` | 24 | 24 |
| Exterior Personal Realm anchors | 900 client parts | 900 | 1,200 |
| Inside one Personal Realm | 600 client parts, from report 10 | 600 | 600 |
| Enemies | At most 14 mobs alive, plus existing region bosses | Same | Same |
| Particle emitters | 4 ambient per map; rate 15, lifetime 4 seconds | Same | Same |

Keep gameplay identical across devices. Lower quality should reduce shadows, particles and animation only, and must leave boss warnings, paths and extraction rifts readable. Mob rigs remain at most 18 parts and boss rigs at most 28. Fourteen mobs at the mob rig maximum would be **252 parts**, before bosses and players.

The map tool measures a whole place, each region, and each region plus its neighbors. It applies the whole-place limits to every map today. The regional plan proposes applying the same numbers to each region and multiplying by 1.5 for a streamed window. Do not apply that larger window automatically: it would increase what a server builds and what a phone could receive. Keep the current whole-map cap until sys_owner decides the regional policy.

Until then, replace or combine parts in Slasher Town before adding scenery there. Warn when a build uses **95%** of any cap. Never raise a cap to make a change fit.

## 4. Streaming — proposal

**Multi-region Realms are feasible** inside existing map places. Keep D2: each map remains its own place, with a separate hub. A Realm can add regions to its existing map without creating a place.

1. Record the actual streaming properties of each published map in Studio, because the project files leave them unspecified and the engine has its own defaults.
2. Set `StreamingEnabled` explicitly in all map project files. Start at the documented **256-stud** target radius. Test lowering the hub's 96-stud minimum toward Roblox's recommended 64 if memory is high, while keeping nearby ground available.
3. Test opportunistic stream-out on the low-end phone. Roblox's default low-memory behavior removes distant content only when memory is low. [3]
4. Use atomic models for enemy rigs so a rig appears as a whole, and keep persistent objects to a few essential landmarks.
5. Keep gameplay markers on the server. Make client visuals recover when an enemy, door or loot object streams out and back in.

Streaming does not remove those parts from the server. A map with many regions still needs a server memory and loading test with four players standing in different regions.

**Client-rendered Personal Realms are feasible.** Current interiors measured 29 to 58 parts, and the exterior anchors measured at most 672 parts for all 14 pads. Keep exteriors client-only under D180. The current interior is created by the owner's client at a separate position 4,096 studs above the hub, and the client moves the character there.

Before releasing entry to players, have the server create one invisible anchored floor per occupied pocket, plus any walls needed for safety, and count those parts in the hub budget. The server should validate entry, create the floor, move the character and record a short allowed movement window. The client builds its visuals at that location and destroys them on return. Send interior decoration data only to the people inside that pocket. Keep the exterior attribute within 1 KB.

The open progression change only accepts Personal Realm purchases within 18 studs of the exterior anchor. Before allowing home editing, extend that check to accept the owner's server-recorded position inside their own pocket, while still rejecting visitors.

## 5. Saves — proposal

### Measured size

A default profile is **543 bytes** as JSON. Synthetic profiles containing plain weapons, after sanitizing, measured:

| Synthetic weapons | Saved profile size |
| --- | ---: |
| 12 | 1,938 bytes |
| 32 | 4,258 bytes |
| 100 | 12,146 bytes |
| 400 | 46,946 bytes |

These are test fixtures, not live player profiles. Weapons and newer gear each allow 400 entries, so combining gear, quests and a Personal Realm can grow the record considerably.

### Recommended design

- Keep **one DataStore record per player**, the existing keys and the existing session lock (D3, D177). Do not split decor or gear into separate stores now.
- Keep checkpoints every 30 seconds and after drops, autosave every 60 seconds, and the 120-second session lock (D18).
- Set proposed whole-profile thresholds: warn at **32 KB**, stop optional purchases that add data at **96 KB**, and treat **128 KB** as the design ceiling. Always bank an extraction; put excess into overflow as report 07 describes. Measure with `JSONEncode` and log only size and version, not personal contents.
- Keep the base block under **8 KB**, with report 10's target of 6 KB. Add base and progress sanitizers before the open Personal Realm progression change writes player data.
- Saves can originate from autosave, checkpoints and purchases. Serialize saves per player or coalesce ordinary ones, while preserving required checkpoint and extraction saves. Retry failed final saves with a short limit before releasing the player.
- Check the quest limit of **20 lines** before adding many regions, because region unlocks are derived from completed questlines. Review the 32-skill limit as well.

### Versioning and migration

1. Build fixtures for current v10 profiles: empty, older migrated, mid-raid, and a large profile with class, skills, gear, premium items and a Personal Realm.
2. Use **v11** for one combined migration covering the optional fields already built: gear and research, progress and class, skills and base. Follow D56 by giving the first migration v11. Preserve every existing field name and missing optional field, filling defaults without changing balances or item IDs.
3. Save a recoverable pre-migration copy for test fixtures, and use DataStore version history for recovery. Make each migration repeatable: running it twice gives the same result.
4. Deploy migrations to all places together as far as the per-place publishing setup allows. Before that, refuse to load a profile from a newer version and release its lock without changing its contents.
5. The current sanitizer keeps a newer version number but rebuilds the profile from known fields. An offline test with a v99 fixture kept version 99 and lost an unknown future field. This guard should ship before v11.
6. Keep item aliases under D15. If an unknown item or gear entry appears, report it and preserve a recoverable copy instead of silently losing value.
7. Record the result in one generated version table. Shared save code remains under the lead's ownership (D4).

## 6. Security — risk list

This is a defensive review of where the server must enforce rules. No live exploit testing was done.

| Priority | System | Risk | Recommended protection |
| --- | --- | --- | --- |
| High | Personal Realm entry | Client currently moves the character; the floor exists only on that client | One server-validated move for enter, leave, visit and Home; server floor and ownership checks |
| High | Personal Realm purchases and future decor | Matching materials require several deductions; base data is not yet sanitized | Validate ownership, unlocks, quantities and limits; deduct all costs and grant the build together; reject invalid layouts |
| High | Save compatibility | Older server can drop data written by a newer server | Reject newer versions before sanitizing |
| Medium | Crafting, salvage and proposed exchange | Repeated or combined transactions could create items or Credits | Server chooses prices and results; apply each transaction once; test sequences for value gain |
| Medium | Party queue and region unlocks | A member or visitor could launch or enter content without permission | Keep leader checks; verify every participant's access on the server at launch |
| Medium | Quests, skills and classes | Client requests could claim progress or actions at the wrong time | Award progress from server events; check cooldowns, alive state and class on the server |
| Medium | Separate remote handlers | The documented inventory says all requests use the central wrapper, but three newer systems bind their own handlers | Add Blacksmith, party queue and class selection to the inventory and shared checks, while retaining their existing protections |
| Medium | Premium entitlements | An entitlement could be granted or duplicated | Keep products disabled until approved; report 18 covers receipts |
| Low | Raid checkpoints and teleporting | Interrupted transfer could lose or duplicate carried items | Keep D3 and D18 tests for failed teleports, shutdown and recovery; never trust teleport data for value |

The anti-cheat document says malformed requests are saved as `bad_args`, but `Stash.FlagKinds` does not include that flag, and an offline sanitizing test removed it. Add the flag to the saved list or correct the document, so review data is accurate. Keep D19: correct the position, reject the action, log and flag; no bans.

## 7. Test plan — proposal

Use the owner's Android phone if it is representative, plus one 2 GB Android phone as the baseline, and the owner's Xbox. Roblox notes that Studio memory readings differ from a real client. [1]

| Test | Procedure | Proposed pass condition |
| --- | --- | --- |
| Offline budgets | Run map, hub, mob and plot budget tools | All within current caps |
| Join | Time from deploy to being able to move, three cold joins per map | Within 15 seconds on the baseline phone |
| Full raid | Four players, Slasher Town, maximum mobs, cross both directions between regions | 30 FPS target on low-end Android; no missing floor at the border |
| Long session | Play 20 minutes and record frame rate, device heat and memory at start, middle and end | No crash; memory growth below 20% after the first minutes |
| Full hub | 14 players on Homestead Isle, all anchors filled, in current and V2 layouts | Within exterior and hub caps; steady frame rate |
| Personal Realm | Enter and leave 10 times with a full proposed layout | Interior removed each time; memory returns near the starting level |
| Saves | Load old fixtures, play, extract, leave and rejoin; compare inventories | Exact items and Credits preserved |
| Recovery | In a test server, simulate shutdown and failed deployment | D18 recovery holds; no duplicate items |
| Defensive requests | Use automated checks to confirm ordinary actions work and unauthorized actions are rejected | No change to another player's inventory or Realm |

Record device, quality setting, build, date and result for each test. The owner can run the phone and Xbox sessions; the lead records server and save results. Run the migration test after v11 and repeat the raid test before adding each region.

## 8. Conflicts found

1. D115 and `maps_genres.md` require neighboring regions to stream into raid maps, but none of the map project files specifies streaming settings.
2. Bible 7 caps a raid map below 5,000 parts; the regional contract proposes the same cap per region and a streamed window 1.5 times larger, while `map_budget.luau` still enforces the whole-map cap.
3. Bible 7 lists a hard cap of 40 Neon in the hub; `hub_budget` reports 687 Neon parts for the current hub and 630 for V2 and still reports the hub as within budget, using separate limits for groups.
4. D56 and Bible 3.11 plan v11 gear, v12 progress and v13 base with migrations; these features were added at v10 as optional fields.
5. `Stash.sanitize` keeps a newer profile's version but does not keep unknown fields from that newer version.
6. The base and progress blocks are saved without sanitizing or a size limit.
7. Personal Realm entry and return are performed by the client, while Bible 11 and the hub anti-cheat expect server-controlled movement.
8. `anticheat.md` says no file besides the central wrapper binds server events; Blacksmith, party queue and class selection do so with their own checks.
9. `anticheat.md` says `bad_args` flags are stored in the profile; the flag is not in `Stash.FlagKinds` and is removed on load.
10. The raid map project uses high-quality lighting settings with global shadows; the low-end Android target is 30 FPS. The actual device cost has not been measured.
11. Hub budget history in Bible 3.14 and `hub.md` records 2,647 parts; the current offline result is 2,759.

## 9. Recommendations

| Change | Timing |
| --- | --- |
| Refuse newer profile versions and preserve recoverable data | First |
| Sanitize base and progress data and add profile size monitoring | First |
| Add server-controlled Personal Realm movement and floors | First |
| Enable and test explicit streaming on one raid map, then the others | First |
| Resolve the hub Neon count and regional budget policy | First |
| Run baseline phone and Xbox tests | First |
| Write the combined v11 migration | After safeguards are deployed |
| Unify the remote inventory and save the malformed-request flag | First |
| Add further regions after streaming and memory tests | Later |
| Evaluate regional streaming windows larger than current whole maps | Later, only with owner decision |
| Consider splitting profile data only if measured live profiles approach the ceiling | Later |
| Set up the production universe under owner control | Before public production release |

## 10. Open questions for the owner

1. **Regional budgets:** A. Keep current whole-map caps and reduce content where needed (recommended). B. Allow per-region caps after phone tests, with a separate server limit. C. Allow only one additional region per map under a fixed total. D. Delay all additional regions.
2. **Save migration:** A. One combined v11 migration after adding safeguards (recommended). B. Separate v11, v12 and v13 migrations as originally planned. C. Keep v10 and add sanitizers only. D. Redesign the whole profile format.
3. **Default phone quality:** A. Keep medium until tests show a problem, then lower automatic quality if needed (recommended). B. Start all automatic touch devices on low. C. Add a manual Rifters quality setting. D. Use high quality everywhere.
4. **Hub Neon:** A. Confirm whether 40 applies to each group or the whole hub, then align docs and tools (recommended). B. Reduce the whole hub to 40 Neon. C. Replace most Neon with non-glowing materials. D. Leave the discrepancy unchanged.
5. **Memory targets:** A. Set device targets from baseline tests (recommended). B. Use fixed memory limits chosen before testing. C. Track crashes only. D. Track only server memory.

## Sources

1. Design for performance — Roblox Creator Hub. <https://create.roblox.com/docs/performance-optimization/design> (checked 2026-12-29).
2. Identify performance issues — Roblox Creator Hub. <https://create.roblox.com/docs/performance-optimization/identify> (checked 2026-12-29).
3. Instance streaming — Roblox Creator Hub. <https://create.roblox.com/docs/workspace/streaming> (checked 2026-12-29).
4. Data store error codes and limits — Roblox Creator Hub. <https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits> (checked 2026-12-29).
5. Securing the client-server boundary — Roblox Creator Hub. <https://create.roblox.com/docs/scripting/security/client-server-boundary> (checked 2026-12-29).
6. Maximize Performance: Porting, Profiling, and 16KB Page Size Innovations for Android Games — GDC Vault, Google Play. <https://www.gdcvault.com/play/1035651/Maximize-Performance-Porting-Profiling-and> (checked 2026-12-29). Session abstract only.

Checks skipped: live device frame-rate and memory tests; published map streaming properties in Studio; live player profiles; full review of every remote handler; GDC talk beyond its abstract.
