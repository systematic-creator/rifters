# 32 — Dungeon Rifts: Roblox technical fit

**Target file:** `docs/research/32-dungeon-roblox-technical-fit.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

## Summary

Build the first Dungeon Rift as one small, server-owned, fixed layout inside the existing hub. Enter it through a second mode in the Central Rift Portal's existing Delve / Ready-Up Panel. The hub can probably hold one or two such dungeons, but its part budget is tight. If phone tests or capacity fail, use reserved servers of an existing Realm place and build only the dungeon there. Neither approach creates a new place. Building waits until the system builds for specs 5 to 11 merge (D395).

## 1. Basis and current implementation

Rifters main `1feef6d`, Game Bible rev 67 [1, 2, 3]. All new numbers below are proposals unless identified as existing limits.

- **Raids:** each registered Realm map is its own place holding several regions. `Teleport.toMap` creates a reserved server identifier and sends the squad to that place. `RaidManager` runs the raid timer, escalation, extraction and loss. `MapLoader` builds the map and checks its markers [3, 4].
- **Queue:** `PartyQueue` handles same-hub parties through the Central Rift Portal. Launching a raid clamps the loadout, calls `Stash.beginRaid`, saves, then teleports. A failed save or teleport restores the loadout [4].
- **Personal Realm:** spec 03 §5 describes the current client moving the character to a pocket 4,096 studs above the hub, onto a client-only floor. The approved change requires server-validated entry, a server floor counted against the hub budget, and return to the hub after disconnect [3]. `PlotService` assigns one of 14 homestead plots per hub player [4]. Do not copy the current client-driven movement for combat dungeons.
- D185 approves new places only for Sundered Realm and Rift Crossroads. No other new place is approved [2].

## 2. Hosting options

| Option | New place? | Loading | Isolation and cleanup | Capacity |
|---|---|---|---|---|
| Instanced area in the existing hub | No | No cross-place teleport; build a small dungeon while the player waits | Server must isolate enemies, noise, damage, sound and interactions; destroy the instance afterwards | Shares the hub's 3,200-part budget and 14 player slots |
| Instanced area alongside a raid in an existing Realm place | No | Teleport to the map | Same server runs two different mode rules | Poor fit in Lantern's Rest, which already has 4,940 static parts |
| Reserved server of an existing Realm place | No | Cross-place teleport and profile handoff in each direction | Strong runtime isolation; server ends after everyone leaves | One squad per server; best if the raid map is not built |
| Player-owned private server of an existing place | No | Cross-place teleport | Separates outsiders, depending on that server's permissions | Not needed for a free matchmaking queue; ownership and access settings add complexity |
| Dedicated new dungeon place | Yes | Cross-place teleport | Strong isolation | Flexible, but needs owner creation and approval |

Roblox supports reserved servers and private servers through the same teleport service. A new reserved-server identifier creates a server; reusing the identifier sends players back to it [5]. Both options can use an existing place and do not require creating another place. Player-owned private servers are a different access model from the developer-created reserved servers used by current raids.

The hub is the preferred starting point because it avoids two teleports in a short session and keeps the player's profile on one server. A reserved server is the strongest fallback. It must be decided before map startup: the current map entry points always start the shared raid framework. Building a dungeon beside the full raid map would not solve the Lantern's Rest budget problem.

## 3. Rooms

| Approach | Authoring and runtime cost | Replayability and control |
|---|---|---|
| Fully procedural | Higher initial work; needs checks for connectivity, unreachable markers and blocked camera views | Most varied, but harder to keep readable on a small screen |
| One handcrafted layout | Lowest work for a first version; easy to test every path | Consistent navigation and timing; becomes familiar after repeated runs |
| Hybrid assembled from handcrafted rooms | Some extra work for common connectors; later rooms are easier to add | Varies routes while keeping authored combat spaces |

Cogmind's developer describes using hand-made map prefabs within generated maps to retain control over important spaces [6]. Rogue Basin's grid-based dungeon generator is an example of the simpler fully generated approach: dividing space into cells makes rooms easier to place without overlap [7].

Start with one fixed Lantern's Rest dungeon, designed as connected room templates and built in code. Roblox Studio-only edits are lost at the next publish, so room definitions belong in the repository [1]. Use the two-floor route from research 29: two rooms on floor 1, a choice between an elite room and a quieter side room on floor 2, a rest area, and a final encounter. Build the two logical floors side by side and connect them through a short transition, or stack them if camera and streaming tests are satisfactory.

Later, author two interchangeable rooms for each ordinary slot and let the server choose among valid combinations. Keep the first and final rooms fixed. Every room needs standard entrances, a safe player entry point, enemy spawns, an optional container point, patrol points and clear navigation lanes.

Follow existing marker conventions in `Markers.luau`, but scope dungeon discovery by run. Do not register dungeon markers in a way that makes the normal raid loot or extraction systems process them. A dungeon exit must not count as a raid extraction. Attachments already serve as some markers, avoiding extra parts [4].

Keep routes wide enough for four players and avoid narrow camera corners. Validate every possible combination offline: each room reachable, markers on solid surfaces, no overlapping parts, and no escape from the dungeon bounds.

## 4. Mobile performance

Run the budget tools on current main before this report; the static results were:

| Existing place | Static parts | Existing limit | Room remaining before reaching the limit |
|---|---:|---|---:|
| Hub, peak steady total | 2,759 | 3,200 parts; 150 transparent | 441 |
| Lantern's Rest | 4,940 | Under 5,000 parts; 21 lights, 132 transparent, 29 Neon | 59, to stay below 5,000 |
| Rust Lands | 3,535 | Same raid-map limits | 1,464, to stay below 5,000 |

Reserve additional capacity for runtime objects, and recheck every budget after the current system builds merge [1, 8]. Personal Realm server floors will also use hub capacity. Lantern's Rest already has 29 Neon parts. Rust Lands has more room, but placing a dungeon inside an active raid would mix modes.

**Proposed dungeon budget**

| Item | Proposed amount per dungeon | Two simultaneous dungeons |
|---|---:|---:|
| Anchored dungeon geometry, including props | 120 | 240 |
| Active enemies | At most 3 regular mobs, or 1 boss | At most 6 regular mobs, or a mix |
| Enemy parts at the existing maximum | 54 for mobs (18 each), or 28 for a boss | 108 |
| Total geometry and enemies | 174 | 348 |
| Added dynamic lights, transparent parts and Neon | 0 for the first version | 0 |

Two such dungeons would bring the measured hub total to about 3,107 parts, leaving 93 under 3,200 before other runtime additions. Start with **one** dungeon per hub server and raise it to two only after testing together with occupied Personal Realms. If neither capacity nor reward state can be reserved safely, keep the player in the queue.

The hub's 3,200 limit should explicitly count all runtime dungeon geometry and enemy parts; otherwise two separate checks could each pass while the combined server exceeds the budget. Never raise a cap to make a change fit.

Use Medium graphics as the phone default (D254), and test Low as well. Keep Android at a steady 30 FPS on the low-end target and aim for 60 FPS on Xbox. Set memory targets from baseline device tests (D255) [1, 9]. Use existing primitive mob and boss rigs. Give dungeon enemies no extra lights and disable inactive rooms' enemies.

The hub has streaming enabled with a 400-stud target radius and a 96-stud minimum [4]. Streaming mainly reduces client work; it does not remove the server's objects, and content can remain loaded beyond the target radius [10]. Separate dungeon areas from the hub and Personal Realms by more than 400 studs, for example at distinct negative heights. Hold the player behind the loading screen until the starting room is available. Count streamed objects in tests rather than assuming distance alone isolates players.

Lighting is shared within a place through Roblox services. Reuse the hub's client lighting approach in `HubLightingZones.luau` to make the dungeon readable locally, and restore the previous view on return. Do not change global hub lighting for everyone.

Clean up on success, failure, launch failure and shutdown: disconnect events, cancel pending tasks, remove enemies, effects and geometry, then free the slot. Run cleanup more than once safely. Measure server and client memory after ten consecutive runs to detect leaks.

## 5. Matchmaking, disconnects and saves

1. Add a Raid / Dungeon Rift choice to the existing Delve / Ready-Up Panel at the **Single Central Rift Portal** (D178). Keep Raid as the default. Changing mode clears everyone's Ready state.
2. Extend the existing rate-limited `PartyQueue` request and its argument validation. Avoid creating a new client-to-server remote.
3. Support Solo, Duos and Party up to four. Keep Fill off initially or reuse the existing Party Fill toggle with the same rules. Match only players who selected Dungeon Rifts and the same Realm. Never merge dungeon and raid queues.
4. Recheck access immediately before launch. Until parties ship, every squad member needs region access; afterwards only the leader needs it (D291, D215). Also check the dungeon unlock proposed in research 31.
5. Reserve a dungeon slot atomically for the whole squad. If all slots are busy, show a cancellable waiting message. Save an active-run record before moving anyone.
6. Move characters on the server with the existing anti-cheat teleport allowance. Start the encounter when every connected participant has loaded, with a proposed 10-second limit; if loading fails, return the squad and cancel without penalty.
7. Do not let new players join an active dungeon in the first version.
8. On completion or failure, save the result and restore the loadout, then return players to the hub and show the server-written result (D208).

Use a separate dungeon mode state. Calling `Stash.beginRaid` unchanged could send dungeon items through raid loss and recovery rules. Record the original loadout and preserve brought-in gear on every outcome, while retaining legitimate consumable use.

**Disconnects.** Allow the proposed 60-second reconnect from research 31 to the same hub server. Keep the original run identifier and server routing information on the server. The reconnecting client must return to the original hub server, for example through a saved server identifier checked by the server; do not put trusted inventory or reward data in teleport data. Preserve the profile session lock so only one server can change the inventory. If the player does not return in time, or the original server has ended, settle the run as a failure with checkpointed partial XP and keep gear. If cross-server reconnect routing is not ready for the first release, ask the owner before shipping a simpler immediate-settlement rule.

**Profile writes.** Keep one shared profile record and its existing session lock in `ProfileStore` [4, 9]. Add optional dungeon fields: active run identifier, dungeon definition and seed, completed encounters, daily reward counter, first-clear flags and last result. Check checkpoint timing against existing saves. Save at entry, at completed encounters and at settlement, coalescing unnecessary writes. Commit rewards and the settled state in the same profile update. A repeated settlement must do nothing.

If the server shuts down, use `ProfileStore.beforeRelease` handling to settle or preserve the current state before releasing profiles. After a crash, recover on next join from the last saved dungeon checkpoint, preserving brought-in gear. Until a save succeeds, show results as pending rather than inventing values. Put excess materials into existing preserved overflow. Keep dungeon run data outside the limited Personal Realm base block.

**Isolation.** Give each run an identifier and check it for every enemy target, noise event, attack, container interaction and effect. Prevent outsiders from entering another run. Send dungeon sounds and notifications only to participants where practical. The hub's current safety check returns players whose X or Z coordinate is beyond 900 studs or who fall below the hub void height [4]. Add an explicit exception only for a server-recorded active dungeon, and return a player who falls inside that dungeon to its last safe room.

## 6. Existing files for a later build

Paths are relative to `games/extract/`.

| File | Reason |
|---|---|
| `places/hub/src/server/Main.server.luau`, `HubSafety.luau` | Start the dungeon service and recognize active dungeon bounds |
| `places/hub/src/server/HubRiftPortal.luau`, `places/hub/src/client/ReadyUpPanel.luau` | Add the mode choice to the existing portal |
| `shared/src/server/PartyQueue.luau`, `shared/src/shared/PartyQueueRules.luau` | Validate mode, access, readiness and launch |
| `shared/src/server/ProfileStore.luau`, `shared/src/shared/Stash.luau` | Save active runs, preserve loadouts and recover after crashes |
| `shared/src/server/MobDirector.luau`, `MobRuntime.luau`, `KillerAI.luau`, `Noise.luau`, `Melee.luau` | Run fixed encounters and restrict combat and noise to one run |
| `shared/src/server/AntiCheat.luau` | Allow server-initiated movement between hub and dungeon |
| `shared/src/server/SkillXp.luau`, `QuestService.luau`, `MobLoot.luau`, `Containers.luau` | Apply dungeon rewards and prevent raid-only drops or quest progress |
| `shared/src/client/LoadingScreen.luau`, `RaidHud.luau`, `MapClient.luau`, `places/hub/src/client/HubLightingZones.luau` | Transition, dungeon status, route display and local lighting |
| `shared/src/shared/Markers.luau`, `shared/src/server/InternalTagData.luau` | Register any new marker or tag names without changing internal IDs |
| `tools/hub_budget.luau`, `tools/mob_budget.luau`, `tools/clip_scan.luau` | Count and validate runtime dungeon content |
| Fallback only: `shared/src/server/Teleport.luau`, `RaidManager.luau`, `places/maps/slasher_town/src/server/Main.server.luau` | Start a dungeon-only reserved server and return to the hub |

## 7. Build slices

No slice starts until the current system builds for specs 5 to 11 merge. Keep unfinished slices behind a disabled flag, because merges to main publish to the public Dev game.

1. **Layout and budget:** one fixed room set, marker and connectivity checks, and budget accounting.
2. **Solo entry and return:** server movement, one reserved slot, loading and cleanup, using synthetic progress only in development tests.
3. **Persistence:** loadout protection, settlement, failure and crash recovery.
4. **Fixed encounters:** regular enemies and the final encounter, with dungeon-specific rewards.
5. **Squad support:** extend Ready-Up, shared entries, participation checks and disconnect handling.
6. **Presentation and release checks:** phone and Xbox controls, results, accessibility and repeated performance runs.
7. **Later expansion:** hybrid room selection, a second concurrent dungeon or reserved-server overflow.

Recheck the listed files after the current system builds merge. Rework existing screens only after those merges (D314). Add new tests in new spec files as Bible 11 requires.

## 8. Conflicts found

- Lead guidance prefers instanced areas inside existing places, but both the hub and Lantern's Rest have limited spare capacity. A small dungeon is necessary.
- D251 allows per-region limits after phone tests; current whole-map limits still hold.
- The current Personal Realm client moves its own character. Dungeons need the server-authoritative approach specified for the future Personal Realm.
- `HubSafety` would return players placed outside its boundaries or below the hub. Dungeon bounds need an explicit, narrow exception.
- Normal raid startup, mob spawning and loot assume a raid. Reusing those paths without a mode distinction could apply raid losses, respawning enemies or Legendary drops.
- Research 31 proposed a 60-second reconnect. Implementing that across different hub servers requires additional routing, which must be included in the squad-support slice.

## 9. Recommendations

| Priority | Recommendation |
|---|---|
| 1 | Build one fixed, server-owned dungeon inside the existing hub first. |
| 2 | Start with one concurrent dungeon and measure before allowing two. |
| 3 | Reuse the Central Rift Portal, Ready-Up Panel and existing profile store. |
| 4 | Use dungeon-only reserved servers of existing Realm places if hub tests fail. |
| 5 | Add hybrid room variation only after the fixed layout works. |

## 10. Open questions for the owner

1. **Hosting:** A (recommended): small instances in the existing hub, with reserved servers as fallback. B: dungeon-only reserved servers of existing Realm places from the start. C: instances alongside raids in Rust Lands. D: approve a new dungeon place.
2. **Rooms:** A (recommended): one fixed layout, then hybrid assembled rooms. B: keep fixed layouts permanently. C: hybrid rooms from the first release. D: fully procedural rooms.
3. **Concurrent hub dungeons:** A (recommended): one initially, two after tests. B: two from the first release. C: send every additional squad to a reserved server. D: allow more only by reserving part of the hub budget through a separate owner decision.
4. **Disconnect:** A (recommended): support reconnection within 60 seconds, otherwise settle partial XP and keep gear. B: always settle a disconnection immediately and keep gear. C: end the whole squad's run when anyone disconnects. D: pause the dungeon while a player reconnects.

## Sources

1. Rifters Game Bible, rev 67. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/docs/GAME_BIBLE.md> (checked 2026-12-30).
2. Rifters decision log. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/games/extract/docs/DECISIONS.md> (checked 2026-12-30).
3. Rifters specifications. <https://github.com/systematic-creator/rifters/tree/1feef6db1eb630449bed3de71cce6d52411e8930/docs/specs> (checked 2026-12-30).
4. Rifters game source. <https://github.com/systematic-creator/rifters/tree/1feef6db1eb630449bed3de71cce6d52411e8930/games/extract> (checked 2026-12-30).
5. Roblox Creator Hub, teleport between places. <https://create.roblox.com/docs/projects/teleport> (checked 2026-12-30).
6. Grid Sage Games, Map Prefabs in Depth. <https://www.gridsagegames.com/blog/2017/01/map-prefabs-in-depth/> (checked 2026-12-30).
7. Rogue Basin mirror, Grid Based Dungeon Generator. <https://chizaruu.github.io/roguebasin/grid_based_dungeon_generator> (checked 2026-12-30).
8. Rifters art direction and budgets. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/docs/bible/07-art.md> (checked 2026-12-30).
9. Rifters research 11, performance, saves and tech. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/docs/research/11-performance-saves-and-tech.md> (checked 2026-12-30).
10. Roblox Creator Hub, instance streaming. <https://create.roblox.com/docs/workspace/streaming> (checked 2026-12-30).

Checks skipped: Android and Xbox play tests; Studio streaming and teleport tests; measurement of actual loading times; implementation of runtime budget checks.
