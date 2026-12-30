> Part of the [Game Bible](../GAME_BIBLE.md) (revision on the index page). Edit the chunk, then bump the revision and add a decision-log line as section 0 says.

## 3. Systems (continued)

### 3.17 Rift points: choosing the drop, and leaving through the rifts (approved 2026-12-07)

- **Direction (owner t86u):** at the start of a raid the player chooses which **region** to drop into and which **drop point** in it; every map needs at least 2 drop points, called **rift points**, that are **both the drop and an exfil**. Full design: `games/extract/docs/rift_points.md`.
- **Selection:** before launch from the Central Rift Portal (D178) the squad sees **Drop Select** in the hub: the leader (the squad's first member) picks an unlocked region (each shows its level band; *D167, rev 35:* a region is unlocked for a player once that player has finished the previous region's main questline, so Drop Select shows each player's own unlocks) *(amended 2026-12-29, D215: only the leader needs access)* and a rift point; the others see the pick live; the whole squad drops at that one rift point. 20 s timer; the screen opens on the **leader's last drop** for that map if the region is still unlocked and the rift still exists, otherwise the map's default region and that region's default rift; one press to confirm early. Phone and Xbox friendly (44 px targets, LB/RB for region, A/B, safe area).
- **Contract:** every region has **2 to 8 rift points** (manifest `regions[i].rifts`, mirrored in `MapList`, marker `EX_RiftPoint`), at least 60 studs apart, 60 studs from boss spawns and 40 from patrol points and mob spawns, never in a hazard, validated by a tool and tests. Existing `EX_Extract` zones stay as **field exits**.
- **Exfil rules:** every exit is sealed for the first **60 s**; the rift you dropped at stays sealed for **150 s**; a rift closes for **15 s** after someone leaves through it; a rift countdown is louder (noise radius 45, field exits 35); you can leave through any open rift in any region you can reach; all locks lift in the last 120 s.
- **Anti-camping and anti-exploit:** a **12 s arrival hush** after landing (bosses and mobs do not notice you; it ends early if you attack or leave the zone); clearances from bosses and mobs; no random spawns; a rejoin of an in-progress raid uses the raid's already-chosen rift; a join with no teleport data uses last drop if it is still valid, otherwise the standard default. If squads ever share a server, drops are at least 100 studs apart.
- **Authority:** the pick is validated at the hub (the new `DropPick` remote, one table argument, `RemoteArgs`, rate limited) and again on the map server; slots, rift states and timers are server-owned; the drop actually used is saved as profile v10 `lastDrop` (per map, server-written after landing, never from the client).

**Owner decisions, rev 51 (2026-12-29).** These win over older text above. Full text: `games/extract/docs/DECISIONS.md`; open conflicts: [research 24](../research/24-owner-decisions-consistency-check.md).

- **D189 Extraction at collapse.** An extraction countdown that has **already started** still finishes when the Rift collapses.
- **D215 Leader access for squads.** **Only the squad leader** needs region access for the squad to enter. Narrows D167's per-player Drop Select for squads. *(2026-12-29: see D291.)* *(2026-12-29: see D301.)*

**Conflict resolutions, rev 52 (2026-12-29).** These settle the conflicts left open in rev 51 and win over older text above. Full text: `games/extract/docs/DECISIONS.md`; log: [research 24](../research/24-owner-decisions-consistency-check.md).

- **D291 Squad access before parties.** Until parties ship, **every squad member needs region access**. Once parties ship, only the leader does (D215). **Party visits to a Personal Realm (D207) begin when parties ship.** Replaces the lead interpretation in D220 that applied both rules to queued squads. *Design note:* until parties ship, Realms stay Private.
- **D301 Carried squadmates' progress.** *Lead interpretation, pending owner change:* a squadmate carried into a locked region **earns quest progress but no region unlock**. They unlock that region only through their own main questline (D167). If the leader leaves, carried members finish the raid. The quests spec makes sure carried progress cannot by itself grant an unlock.
