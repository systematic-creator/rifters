# Rift points: choosing where to drop, and leaving through the same rifts

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](DECISIONS.md). Building waits for signed-off specs.
>
> - **D291 Squad access before parties.** Until parties ship, **every squad member needs region access**. Once parties ship, only the leader does (D215). **Party visits to a Personal Realm (D207) begin when parties ship.** Replaces the lead interpretation in D220 that applied both rules to queued squads. *Design note:* until parties ship, Realms stay Private.
> - **D301 Carried squadmates' progress.** *Lead interpretation, pending owner change:* a squadmate carried into a locked region **earns quest progress but no region unlock**. They unlock that region only through their own main questline (D167). If the leader leaves, carried members finish the raid. The quests spec makes sure carried progress cannot by itself grant an unlock.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D189 Extraction at collapse.** An extraction countdown that has **already started** still finishes when the Rift collapses.
> - **D215 Leader access for squads.** **Only the squad leader** needs region access for the squad to enter. Narrows D167's per-player Drop Select for squads. *(2026-12-29: see D291.)* *(2026-12-29: see D301.)*

> Design and phasing. **Built:** rift points, Drop Select and last drop (`RiftRules`, `Rifts`, `DropSelect`, `LastDrop`; see [`status.md`](status.md)). Under D178 the Central Rift Portal replaces the hub gateways mentioned below. Approved by the owner on 2026-12-07 (t86u): *"Upon starting a raid world player should be able to choose which region they drop in and which drop point on that region they want to spawn at (each map needs at least 2 drop points / "rift points" that act as both drop points and exfil)."*
> Read [`GAME_BIBLE.md`](../../../docs/GAME_BIBLE.md) sections 2, 3.17, 4 and 9 first. Related: [`maps_genres.md`](maps_genres.md) (regions, trails, unlocks), [`enemy_levels.md`](enemy_levels.md) (level bands), [`quests.md`](quests.md), [`hub_redesign.md`](hub_redesign.md) (gateways), the map contract in [`places/maps/README.md`](../places/maps/README.md) and the internal process docs.

## 1. The idea in one paragraph

Every region has **at least two rift points**: marked places where the worlds are thin enough to step through. A rift point is **where a squad drops in and a way out** (an exfil). When a squad's countdown at the hub gateway ends, the squad sees a **Drop Select** screen: the leader picks a **region** (only unlocked ones; each shows its level band) and a **rift point** in it (the screen opens on the **leader's last drop** for that map if it is still valid, otherwise the standard default), the others watch the pick, and the whole squad drops at that one rift point. In the raid, rift points stay sealed for a short settling time, then work as exfils: you can leave through any open rift point in any region you can reach. Rules about distance, timing, noise and closing keep rifts from being spawn traps or instant escapes. The server decides everything; the client only asks.

## 2. Decisions (all recorded here; the owner can overrule any)

| # | Decision | Why |
|---|---|---|
| R1 | **Drop choice happens in the hub, after the gateway countdown and before the teleport.** The map server never sees a pick it has not validated. | The region and rift must be known when the reserved server starts (raid timer, killers, streaming), and they ride in `TeleportData`, which the map server re-validates (R14). |
| R2 | **The leader picks, the squad sees the pick, the whole squad drops at one rift point.** The leader is the squad's first member (the one who opened the queue); if they leave, the next member becomes leader. Members can watch the pick change live and leave the squad (B). | The owner asked for a shared drop; a single leader avoids vote ties and keeps the screen simple on a phone. |
| R3 | **A 20 s timer** (`Config.DropSelectSeconds`) runs on the screen. When it ends the **current pick** is used; with no pick, the default (R4). The leader can confirm early with **Drop in**. Solo players get the same screen. | Never stall a squad; a one-press confirm keeps repeat raids fast. |
| R4 | **Standard default:** the map's default region, and that region's **default rift point** (the one marked `Default`, else the first by id). Used when there is no valid last drop and when a squad's `TeleportData` is bad (so the squad stays together). | No random spawns; a bad or missing value is never a way to choose. |
| R5 | **Only unlocked regions are selectable.** A date-locked region shows a lock icon and "Opens 2027-01-15"; it cannot be picked and the server rejects it. Under-levelled and outgrown are guidance only, shown as words (amber and grey, never red). | *D167:* unlocked is per player: a later region opens once that player finishes the previous region's main questline. Unlock rules ([`maps_genres.md`](maps_genres.md) 2.3) and bands ([`enemy_levels.md`](enemy_levels.md) section 2) are settled; nothing blocks entry by level. |
| R6 | **Every region has at least 2 rift points** (3 or 4 for big regions). The data lives in the manifest, is mirrored in `MapList` for the hub, and is checked by a validation tool plus tests (section 3). | Owner requirement. |
| R7 | **Rift points double as exfils.** A rift point is a zone you stand in for a countdown (default 8 s, 6 to 12 per rift), exactly like today's extract zones. | Owner requirement. |
| R8 | **Existing `EX_Extract` zones stay, renamed in the docs as "field exits".** They keep their names, times and tests. Rift points are **additional** and mandatory (at least 2 per region). | Replacing them would break three maps' tests, plans and the quest wording for no gain; having both gives squads a real choice of route. |
| R9 | **Settling:** no exfil of any kind works in the first `RiftSettleSeconds` = **60 s** of the raid. **Home lock:** the rift the squad dropped at stays sealed for `RiftHomeLockSeconds` = **150 s**. Both lift in the last 120 s of the raid. | Stops drop-and-leave loops (extraction pays XP equal to the value carried, so leaving at once with a rich loadout would farm XP). |
| R10 | **Closing:** after someone completes an exit at a rift point, that rift accepts **no new countdown for 15 s** (players already counting there finish). | Gives a chasing killer a window and stops one rift from being a revolving door. |
| R11 | **Noise:** a rift countdown is louder than a field exit (noise radius 45 studs against 35). | Convenience should cost something; killers hear it through the existing noise system. |
| R12 | **Arrival hush:** for `RiftHushSeconds` = **12 s** after landing, killers and mobs do not notice a player at a rift. It ends early if the player attacks or leaves the rift zone by 15 studs. Mob ring spawns also skip rift zones during a hush. | "No spawning on top of a killer": static distance rules (section 3.2) plus this guard for roaming killers. |
| R13 | **Exfil in another region is allowed** if that region is unlocked and you can walk there (region trails, OT-167). It grants nothing extra. *Confirmed (D115):* a squad can extract in any reachable unlocked region. | Going deeper and leaving there is the point of trails. |
| R14 | **Server authority end to end** (section 7): the pick is validated at the hub and again on the map server; slots, states and timers are server-owned. | Bible 11. |
| R15 | **Last drop (owner answer, 2026-12-07).** Drop Select opens on the **leader's last drop** for this map if it is still valid; otherwise the standard default (R4). Stored per map in profile v10 `lastDrop` (section 7.1). Server-validated, never client-trusted. | The owner wanted a "use my last pick" shortcut. |
| R16 | **`EX_RaidSpawn` is kept but unused on a map that has rift points** (it remains the fallback for a map without them and for tests). A later cleanup retires it. | Zero risk to existing maps and tests. |

## 3. The contract

### 3.1 Data

A region lists its rift points in the manifest (`regions[i].rifts`). A map with rift points must declare `regions`; a one-entry block is fine (OT-141 allows it).

```lua
regions = {
	{ id = "dust_creek", name = "Dust Creek", genre = "western", origin = { 0, 0, 0 }, size = { 480, 360 },
	  neighbors = {}, unlock = { kind = "open" },
	  rifts = {
	  	{ id = "west_ridge", name = "West Ridge", blurb = "Quiet ridge above the water tower.", default = true },
	  	{ id = "south_track", name = "South Track", blurb = "Open ground near the rail line." },
	  	{ id = "rail_siding", name = "Rail Siding", blurb = "Long run to the depot." },
	  	{ id = "sheriff_yard", name = "Sheriff Yard", blurb = "Cover behind the yard fence." },
	  } },
}
```

| Field | Rule |
|---|---|
| `id` | `a-z0-9_`, 1 to 32, **unique within the map** (not just the region). Prefix it with the region id when a map has several regions. |
| `name` | 1 to 32 characters, shown on Drop Select, the HUD and the zone label. No alcohol words (bible 10). |
| `blurb` | optional, at most 48 characters: a hint about the place ("Open ground near the rail line."). It never names a killer or a loot table. |
| `default` | optional; **at most one `true` per region**; without one the first rift by id is the default. |
| count | **2 to 8 per region**. |

`MapList` mirrors each region's rift ids and names (the hub reads `MapList`, not the map place); the existing test that keeps `MapList` and manifests in step also checks the rifts.

### 3.2 The marker `EX_RiftPoint`

A **zone marker** like `EX_Extract`: semi-transparent, non-colliding, with a label. Tag it on an anchored part; the part's size and CFrame are the zone.

| Attribute | Rule |
|---|---|
| `RiftId` | required, must match a manifest rift id; one marker per id |
| `RiftName` | required, must match the manifest name |
| `ExtractSeconds` | optional, 6 to 12 (default `Config.DefaultExtractSeconds`, 8) |

Geometry and placement rules (the validation tool, section 8, checks every one):

- Footprint **14 to 24 studs** a side, height 8 to 14; a flat, unobstructed floor across the whole footprint, with two foot exits.
- Inside the region's footprint, at least **20 studs from its edge**.
- At least **60 studs from every other rift point** in the region (so choices are really different places).
- At least **60 studs from every `EX_KillerSpawn`**, **40 from every `EX_PatrolPoint`** and every `EX_MobSpawn`, **30 from every quest marker** (`EX_QuestZone`, `EX_QuestItem`, `EX_QuestEscortEnd`), **12 from every loot spot**, and outside every `EX_Hazard`.
- A killer territory may cover a rift; its **spawn and patrol points** may not be near one.
- Landmarks near the rift are not loot rooms: **rare tables are behind danger or distance, not at a drop** (the existing checklist rule, now enforced by the 12-stud loot clearance and the checklist).
- A region needs **at least 2** rifts and still has its own loot spots (at least 4) and an extract path; it must work if its neighbours are not loaded (streaming).

**Drop slots.** The server places squad members on a ring: slot `i` of `n` at angle `(i - 1) * 360 / n` degrees, radius 4 studs from the zone's centre (radius 5 above 4 players), dropped onto the floor with a raycast, falling back to the centre. The footprint minimum guarantees room for 8.

**Visuals** (OT-207): a tall pale-teal shimmer column readable from 100 studs, a ring on the floor, a floating name label, built from primitives (no asset ids). The **state is shown by shape and words as well as colour** (sealed: dim, closed ring, "Sealed 0:42"; open: bright, open ring, "Open"; closing: flickering ring, "Closing"), so it works for colour-blind players (OT-158).

## 4. The selection flow (hub)

1. The squad forms at the gateway as today (walk in or the Join squad prompt, up to 4, **10 s** gather countdown from the first join). Gateways queue the **map**: the squad's queue key stays the plain map id (OT-141 keys still work); the region is no longer part of the queue.
2. When the countdown ends the squad **leaves the queue and enters Drop Select** (it is moved out of the queue table, so the gateway is free for a new squad immediately; its billboard shows "N squads choosing a drop").
3. **Opening pick (server).** The hub reads the **leader's** `lastDrop[mapId]`. It is used only if the region still belongs to this map, is **unlocked now**, and the rift still belongs to that region; otherwise the standard default (R4). A new leader mid-select does not reset the current highlight or the timer.
4. **The screen** (one modal panel; phone first, TV safe area, bible 9):
   - **Region cards** across the top: name, level band ("Lv 7 to 16") and the one-word status for *your* level, the genre colour as an accent only. Locked regions show a lock icon and "Opens 2027-01-15" (or "Opening soon") and cannot be selected. Maps with one region show no region row.
   - **Rift list** for the selected region: each rift's name, its blurb, a "Default" tag on the region's default rift, and a "Last drop" tag on the leader's last rift when it is the opening pick. One row is highlighted (the opening pick).
   - **A timer bar** ("Dropping in 14s").
   - **A "Drop in" button** (the leader's primary button, focused when the panel opens, so one press of **A** drops at the opening pick: the leader's last drop if it is valid, otherwise the standard default). Members see "Waiting for <leader name> to choose" instead of the button, and the leader's highlighted region and rift update live. A **Leave squad** button is always there (**B** on a controller).
5. **Input.** Touch: tap a region card, tap a rift row, tap Drop in. Gamepad: **LB / RB** switch region (the hub's tab keys), the **D-pad or stick** moves the highlight through the rifts (inside the modal the focus stack owns the D-pad, so the contract-board and Drop/Settings D-pad binds do not apply while it is open), **A** selects, **B** leaves. All targets are 44 px or more, nothing runs off the safe area, and the panel traps focus (bible 9). `Controls.luau` gets the hint entries.
6. **Server checks on every pick** (section 7): only the leader can change it; the region must belong to this map, be unlocked **now**, and the rift must belong to that region. Anything else is ignored (a stale client is normal play and is not flagged; a malformed call is dropped and counted as `bad_args`).
7. **Launch.** On Drop in or timer end, the server re-validates the pick and the unlock date, then runs today's launch path (loadout moved out of the stash, `Stash.beginRaid` per member, a failed save drops that member). `TeleportData` becomes `{ source, mapId, regionId, riftId }`. If the pick fails validation at launch, the **standard default** (R4) is used for the whole squad (not each member's last drop, which would split them) and the squad is told which drop it got.
8. **Edges.** Leaving or disconnecting during the screen removes that member (the squad dissolves if empty); the leader's departure passes leadership on without resetting the timer. A member who joined a map's queue while another squad is choosing starts a fresh squad. Unpublished maps are never queued (unchanged).

## 5. The drop (map server)

- **A squad with valid `TeleportData`** lands together at that region and rift (`resolveRegion` then `resolveRift`). **Never random, never from a client remote.**
- **If `TeleportData` is present but invalid** (unknown, locked, a rift from another region, wrong type): everyone gets the **standard default** (R4), not each player's last drop, so the squad cannot split. The squad is told which drop it got.
- **If `TeleportData` is missing** (a direct join, Studio, or a join that is not a hub launch): this player's `lastDrop[mapId]` is used if it is valid now (same checks as the opening pick); otherwise the standard default. Then it is recorded (7.1).
- **A rejoin of an in-progress raid** (late arrival on the reserved server) uses the **raid's already-chosen rift**, not last drop and not a new pick. After landing it is recorded.
- `RaidManager.onCharacter` places the character at its slot at that rift, replacing the random pick from every `EX_RaidSpawn`. Late arrivals during the deploy grace use the same rift; the server assigns slots in arrival order.
- The raid timer is the **map-level** `raidSeconds`, whichever region the squad enters (rev 50).
- The arrival hush (R12) starts at landing. See section 6.4.

## 6. Rift points as exfils

### 6.1 States (server-owned, replicated as the `RiftState` attribute)

| State | When | Effect |
|---|---|---|
| **sealed** | the first 60 s of the raid (all exfils), the squad's home rift for 150 s, and any rift of a locked region | no countdown starts; the HUD shows time left |
| **open** | otherwise | stand in the zone for the countdown |
| **closing** | 15 s after someone completes an exit here | new countdowns blocked; players already inside finish |

Field exits (`EX_Extract`) obey the **60 s settle** only; they have no home lock and no closing. All locks end in the **last 120 s** of the raid (the final call). The countdown, leaving the zone resetting it, and the per-zone `ExtractSeconds` are exactly today's `Extraction.luau` behaviour.

### 6.2 Noise and killer pressure

A rift countdown calls `Noise.emit(position, 45, "extract")` every second (field exits stay 35). The existing killer hearing and `KillerPressure` lure do the rest; there is no new killer behaviour. Killers keep their leashes, so a rift in a killer's territory is dangerous and one outside it is quieter. Quest holders see the same noise.

### 6.3 Any rift, any region

You may exfil at any open rift point of any region of the map you can reach. Reaching a neighbour region's rift means walking the trail (OT-167); a rift in a locked region is sealed. A far rift pays the same as a near one. Because a rift sits in its region's band, **leaving deeper is a risk you chose**, not a trap: killers there roll their levels from that band ([`enemy_levels.md`](enemy_levels.md)).

### 6.4 Anti-camping and anti-exploit

| Risk | Rule |
|---|---|
| Spawning on or next to a killer or mob | Static: 60 / 40 / 40 stud clearances (3.2), checked by the tool. Dynamic: the arrival hush (12 s). Ring spawns of mobs skip rift zones during a hush; killer pressure never lures a player who is in a hush. |
| Spawn trapping at the home rift | The home rift is sealed for 150 s, so it is not the obvious place to camp. Landing is on a ring of up to 8 slots, no spawn kill on one point. |
| Instant escape | 60 s settle, 150 s home lock, 8 s countdown, 15 s closing. |
| Revolving-door exfil | Closing (R10). |
| Dropping onto other squads | Today every squad has its **own reserved server**, so this cannot happen. If squads ever share a server, the same rules apply as pure functions (`RiftRules.pickable`): a squad's drop must be **100 studs or more** from any other squad's drop, and a rift used for a drop is unavailable to another squad for 60 s. |
| Re-rolling the drop | A rejoin of an in-progress raid uses the raid's already-chosen rift, not a new pick. A join with no `TeleportData` uses last drop only if it is still valid, otherwise the standard default. Reserved servers cannot be re-entered to re-pick. |
| Camping the drop screen | Only the leader can change the pick; the timer is 20 s; members can leave. |
| Information leaks | Drop Select shows only static data: names, blurbs, bands, lock state. It never shows killer positions or loot. |
| Reading the map early | The map server sends the squad the rift list (names, positions, states) once, because far parts are not streamed to phones. Rift positions are beacons and are meant to be known. |

## 7. Server authority and remotes

- **New remote `DropPick` (client to server, hub only).** Written reason: the pick cannot be an attribute, because the client has to send a choice; it is the smallest possible surface. One table argument `{ kind = "region" | "rift" | "confirm", id = string? }`, validated with `RemoteArgs` (`enum` for `kind`, `id` for the ids), rate limited at 0.2 s, handler validates first. Listed in [`anticheat.md`](anticheat.md).
- **`SquadState`** (server to client) gains the select phase: `{ phase = "select", leaderId, regionId, riftId, secondsLeft }`. The region and rift **data** (names, blurbs, bands) comes from `MapList` on the client; only the picks and timer are sent.
- **Validated twice.** The hub checks the pick on every `DropPick` and again at launch; the map server re-checks `TeleportData` with `resolveRegion` and `resolveRift` (keeping only an open region of that map and a rift of that region). Last drop is read only from the **saved profile** on the server, never from `TeleportData` or a client argument, and is run through the same region and rift checks before it is used.
- **Map server:** positions, slots, `RiftState`, home lock and closing live on the server. The client never says "I am at a rift" or "the rift is open". Extraction still reads the player's root position on the server (`Zones.contains`). `AntiCheat.allowTeleport` is called after the placement so the drop is not flagged as a teleport.

### 7.1 Profile v10 `lastDrop`

Smallest shape, keyed **per map** (a Dust Creek drop is useless on Slasher Town):

```lua
lastDrop = {
  dust_creek = { region = "dust_creek", rift = "south_track" },
}
```

| Rule | Detail |
|---|---|
| Version | **v10** (the current code version). v8 and v9 were skipped and are never used (D56); the one versions table is in [`status.md`](status.md). `sanitize` fills `lastDrop` when it is missing and never drops `base` or `progress` if they are already present. OT-183 and the future v9 listing add their blocks whenever they are missing and never lower `Stash.Version`. |
| Sanitize | Keys and values are `^[a-z][a-z0-9_]*$`, 1 to 32 characters; unknown keys dropped; at most **16** maps (extra keys dropped, stable by id); a missing or hostile block becomes `{}`. |
| Who is read | Only the **leader's** entry for this map, and only to open Drop Select (or to place a join that has no `TeleportData`). |
| Who is written | The map server, **after a successful landing**, writes `lastDrop[mapId] = { region, rift }` for that player (the drop actually used, after validation). A failed teleport does not write. Members and the leader all get the raid they just landed in, so whoever leads next time has a last drop. Nothing is written from a client remote. |
| Fallback | A last drop is used only if its region belongs to this map, is unlocked **now**, and its rift still belongs to that region. Otherwise the **standard default** (R4). A locked region, a removed rift, a typo, or a leftover from an old map all fail closed. |

Pure helpers live in `LastDrop.luau` (`clean`, `get`, `set`, `openingPick`). Listing: OT-212.

## 8. Validation and tests

- **`ManifestSchema.validate`** rejects: a region with fewer than 2 or more than 8 rifts; a bad or duplicate rift id (map-wide); a name or blurb out of range; more than one `default`; a map with a `rifts` block but no `regions`.
- **`tools/rift_check.luau`** (new, called by `tests/run.luau` like `map_budget`) builds every map and region offline and reports **per region** the rifts, their distances to everything in 3.2, the footprint, the floor clearance, and that every marker has a manifest entry and the reverse. It exits nonzero on a breach.
- **Tests:** `RiftRules` (resolve, slots, the state machine, closing, home lock, last-120 s lift, `pickable`); `resolveRift` falls back on every malformed input; `MapList` rift mirror; the hub's select flow as a pure state machine (leader hand-over, timer, validation, locked regions); `DropPick` argument shapes; Escort and capture accept a rift as the extract; the three existing maps pass `rift_check`.
- The existing tests are unchanged except where a listing names them; the **test guard** still applies.

## 9. How it fits the rest

- **Regions, trails and unlocks** ([`maps_genres.md`](maps_genres.md) 2.1 to 2.3, OT-167): `rifts` is a new region field. A region's `entry` marker is optional once it has rifts (a drop uses the default rift; a trail walk uses `EX_RegionEntry`). Drop Select uses the same `isOpen` check as the trail gates.
- **Level bands** ([`enemy_levels.md`](enemy_levels.md), OT-191, OT-197): Drop Select shows each region's band and status through `Regions.bandOf` and the shared status function. Without OT-191 on `main` it shows the region name only.
- **Quests** ([`quests.md`](quests.md)): contracts complete at **any** exit. **Escort** with `to = "extract"` counts any rift point or field exit as the goal (a sealed rift counts for delivery, the extract itself needs it open). **Capture** "carry out" completes at any exit. Quest markers stay 30 studs from rifts (3.2), defend waves never spawn inside a rift's 40-stud clearance, and `EX_QuestEscortEnd` is never a rift.
- **Hub** ([`hub_redesign.md`](hub_redesign.md)): gateways still queue and count down; the extra step is Drop Select (section 10 of that doc). In the approved hub the gateways become the ring of 7 rift gates ([`hub.md`](hub.md), H7; OT-147 is withdrawn); the Drop Select flow is unchanged.
- **Raid events** ([`quests.md`](quests.md) section 7): a Blood Moon or "Rift Surge" event never changes rift states unless this doc is updated first.
- **Bases and economy:** none. No Credits, items, XP or reward rates change, so `economy_sim` has nothing new to check; the 60 s settle is the only change to when XP can be earned.
- **Analytics** ([`analytics.md`](analytics.md)): `rift_drop` and an exit kind on `raid_extract`, with only bounded integers (section 11).
- **Rating (13+):** no gore, no alcohol, and no new scares; the arrival hush softens the start of a raid.

## 10. Retrofit: every existing map gets 2 or more rift points

Coordinates are targets in each map's own studs (builders may nudge them to flat floor; the tool is the judge). All are on the existing raid-spawn clusters, which are already 60 or more studs from every killer spawn.

| Map | Rift points (id: name at X, Z) | Notes |
|---|---|---|
| **Dust Creek** (480 x 360) | `west_ridge`: West Ridge (-198, 112); `sheriff_yard`: Sheriff Yard (-198, -116); `south_track`: South Track (-36, -145); `rail_siding`: Rail Siding (146, -132) | The four S1 to S4 spawns. Keep the three extracts as field exits. Default `south_track`. |
| **Slasher Town** (400 x 400) | `elm_bus_stop`: Elm Street Bus Stop (0, -178); `cornfield_road`: Cornfield Road (-140, -20); `carnival_lane`: Carnival Lane (150, -85) | Its three raid spawns. Default `elm_bus_stop`. |
| **Forest Cabin** (320 x 320) | `southwest_trail`: Southwest Trail (-120, -130); `northwest_clearing`: North-West Clearing (-120, 100) | The two southwest spawns are 15 studs apart, so they become one rift; the second is new. Check the cabin, bog and patrol clearances with the tool. |

New regions (OT-142, OT-144, OT-145, OT-148, OT-172, OT-173) ship with at least 2 rift points each, passing the same tool.

## 11. Analytics (counts only, no names or places)

| Event | Trigger | Breakdown |
|---|---|---|
| `rift_drop` | a player lands (after the hush starts) | Map, region index 1 to 8, rift index 1 to 8, whether the drop was the squad's default |
| `raid_extract` (extended) | an exit completes | existing breakdown plus exit kind (`rift` or `field`) and, for `rift`, whether it was the home rift |
| `deploy_cancelled` (extended) | a squad dissolves or a member leaves during Drop Select | existing breakdown, reason `left_select` |

Ids are never sent, only small indices.

## 12. Phasing and listings

| Step | What | Listing |
|---|---|---|
| 1 | `RiftRules` (pure), manifest and `MapList` rift data, `resolveRift`, marker name | OT-200 |
| 1 | `rift_check` tool | OT-201 |
| 2 | Server drop at the chosen rift | OT-202 |
| 2 | Exfil rules: settling, home lock, closing, noise, quest feeds | OT-203 |
| 2 | Arrival hush | OT-204 |
| 2 | Profile v10 `lastDrop` (sanitize, migration, `openingPick`) | OT-212 |
| 2 | Hub Drop Select server and the `DropPick` remote | OT-205 |
| 3 | Drop Select screen (phone and Xbox) | OT-206 |
| 3 | Raid HUD rift chip and rift visuals | OT-207 |
| 3 | Retrofit: Slasher Town, Forest Cabin, Dust Creek | OT-208, OT-209, OT-210 |
| 3 | Rift analytics | OT-211 |

New regions and maps listed elsewhere (OT-142, OT-144, OT-145, OT-148, OT-172, OT-173) carry the rift requirement in their listing text. OT-147, OT-167, OT-171 and OT-197 are amended to match. OT-202, OT-205 and OT-206 use last drop; OT-183 is coordinated so v8 does not collide with v10.

## 13. Settled questions

- **Remember my last drop?** Yes (owner, 2026-12-07). Drop Select defaults to the leader's last region and rift for that map when they are still valid (R15, section 7.1).

The timer and lock numbers (20 s select, 60 s settle, 150 s home lock, 15 s closing, 12 s hush) are first guesses, not questions: they all live in `Config`, so tuning after your first playtest is cheap.
