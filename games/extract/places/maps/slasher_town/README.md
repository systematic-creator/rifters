# Slasher Town (first full map)

- **id:** `slasher_town` · **theme:** horror · **players:** up to 4 · **raid:** 12 min · **age:** 13+
- **Killers:** 4: the Masked Slasher roams the whole town, the Clown holds the carnival, the Killer Doll holds the toy shop, the Butcher works the Starlite Diner back lot (see [Killers](#killers)).
- **CI variable:** `RBX_EXTRACT_MAP_SLASHER_TOWN_DEV_PLACE_ID` (and `_PROD_`). Dev place id: `101203462784230`.
- Everything is built in `src/map/Build.luau` from primitives; data is in `src/map/Manifest.luau`.

## Layout (town core 400 x 400 studs inside a 500 x 500 footprint since OT-270, north = +Z)

```
 N  +---------------------------------------------------------------+
    | CORN | Church Elm3                    ###### CARNIVAL ######  |
    | FIELD|  Elm2   |   Elm1               # Ferris   Funhouse  #  |
    |      |         |  [Killer spawn]      # tents    (maze,    # <- Back Gate
    | scare|         |                      # booth     cache)   #  |
    | crow | Maple  Ashford  |  DINER   Corner #######  #######     |
    |======|=================+==============================  <- Town Limits
    |      | Willow  TOY SHOP|  Bell     HARDWARE                    |
    |      |         | live wire                                      |
    |      |  SHERIFF|                                                |
    | TRUCK|         |   (bus stop spawn)                             |
 S  +---------------------------------------------------------------+
     W                                                             E
```

- **Streets:** Main Street (west-east) and Elm Street (south-north) with sidewalks and
  street lights (every third one is dead, so some corners are dark).
- **Houses (8):** pitched roofs, porch lights, hinged doors (`EX_Door`, creak + noise),
  two rooms each, with kitchens, open wardrobes, reading nooks or pantries. Loot: horror rooms, some with weapons or valuables.
- **Starlite Diner:** counter, stools, booths, a neon sign, a kitchen in the back
  (`diner_kitchen` loot can roll a machete) and the register (`valuables`).
- **Toy shop:** shelves and a row of dolls staring out of the window (`toy_shop` loot:
  porcelain dolls, music boxes, carnival tokens).
- **Hardware store:** shelving aisles, a checkout counter and a workbench break up sight lines.
- **Sheriff's office:** a lobby desk, two open cells, an evidence room and a back-office nook.
  The hardware store and sheriff's office still have `weapons` loot.
- **Church:** on the north-west lot, a central aisle runs between pews to a pulpit and side room.
  Two loot spots (`horror_room`, `valuables`) and a patrol point on the approach.
- **Carnival corner:** fenced, with an arch, three striped tents (`carnival_prizes`),
  a ticket booth, a rusted Ferris wheel and the Funhouse (a small maze with mirrors and a
  `horror_cache` in the middle).
- **Cornfield edge:** rows of corn break line of sight; a scarecrow (weapon spot) and
  the old pickup truck.
- **Hazard:** a downed power line sparking in the street (15 damage/s).
- **Open-area shelters:** a cornfield garden shed, a west bus shelter and a carnival game stall
  cover the three searches that previously stood in the open; each keeps its original loot table.

## Outer ring (OT-270)

The map grew from 400 x 400 to 500 x 500 studs. The town core is exactly what it was: it is
still built at its original 400 size (cornfield rows and the exterior-dressing bounds), so every
building, interior, door, container, marker and dressing piece stays where it was, with the same
part counts. The ground and the four boundary walls moved out 50 studs per side. The new
50-stud band is the outer ring, built after the core so the core's random layout is unchanged.

| Way out | Leaves from | Point of interest | Centre (x, z) |
|---|---|---|---|
| County Road (asphalt, 22 wide) | Main Street's east end (200, 0), past the Town Limits extract | **Last Stop Gas**: a forecourt under a rusted canopy with two pumps, a boarded-up brick kiosk, a tall price sign, oil drums and tires | (226, -32) |
| Drive-In Lane (dirt, 10 wide) | Elm Street's north end (0, 150) | **Old Drive-In**: a weathered screen with a torn panel, two rows of speaker posts, two car hulks, a ticket booth | (-62, 224) |
| Water Tower Lane (dirt, 10 wide) | Elm Street's south end (0, -190) | **Water Tower**: a rusted tank on four legs with a ladder, a concrete pump house and a broken fence | (-96, -228) |

Leaning utility poles line the county road. The rest of the band is dressed on a jittered grid
with bare dead trees, dark pines, hedges, boulders and broken picket runs, all clear of the core,
the lanes, the points of interest, the edge and every marker. Everything is opaque and textured:
no new lights, Neon or transparent parts (still 18 / 27 / 126). Budget after: 2,744 parts
(was 2,479).

No marker moved and none was added. Spreading mobs and killers into the ring is the follow-up
rebalance (OT-273).

Phone check: from the Elm Bus Stop rift, walk south down the Water Tower Lane; from the
crossroads, take Elm Street north to the Drive-In Lane; from Main Street, walk east past the
Town Limits extract to Last Stop Gas. Each landmark should read from about 30 studs.

## Exterior dressing

Eight front yards have walkable porch steps, open picket gates, mailboxes and
muted lawns. Maple has a two-chain swing; Willow and Elm have open timber
porches and benches; other houses have planters or bicycles. Four parked cars
and ribbed bins break up the curb without blocking either main travel lane.

The Elm bus shelter has a readable route board and a roadside flag, plus a
bench and a glazed back panel. Utility lines sag above the street; paper and
leaves catch light at the kerbs. Houses keep their existing lamps and doors.
No extra light sources, new asset IDs, or changes to loot, spawns, or extracts.

The exterior pass brought the map to **2,076 anchored parts**, 18 lights, 119 transparent parts,
and 27 Neon parts. The new work keeps clearances at doors, raid markers, and
the central street routes. Live phone readability and frame time still need
review.

## Interior dressing

The front doors lead past entry mats into lived-in rooms, with furniture pushed
off the central walking line. Kitchens, wardrobes, reading nooks and utility
rooms keep distinct silhouettes. The diner has booth tables and a prep station;
the hardware store has stocked bins and a workbench; the toy shop has a low
checkout table and boxed stock. The sheriff's evidence and service rooms reuse
the crate and locker listed as “garage” in the old placement comments (there
is no separate garage shell). The vestry and Funhouse have their own search spots.

The eight houses now have a clear entry and a framed 4.9-stud opening into the
bedroom, with the kitchen and utility furnishings kept on the other side.
The diner separates booth seating, the serving counter and the register from
the east kitchen entry. The toy shop's shortened shelving opens a cross-aisle
behind the displays; the hardware store has wider stock aisles and a distinct
workbench. The sheriff's cell and evidence approaches stay clear, the church
vestry has a wider entry, and three alternating Funhouse wings mark an S-shaped
route without an accidental extra divider.

The doorway regression covers all 14 front entries (including the 11 hinged
doors), the eight bedroom openings and the nine venue passages, against
authored geometry and the closed search props spawned by the server.

Search props use existing loot slots only. Cash boxes sit on counters, taller
storage backs onto walls or shelving, and the search faces point toward clear
aisles. No new spots, table overrides, light sources or asset IDs. Check the
aisle widths, opened props and pickup reach on a phone before release.

## Mobs

- **Gremlins** travel in small packs around the toy shop, diner back lot and carnival edge. They
  rush in to snatch one eligible common or uncommon item, then flee; defeating one can return a
  small horror collectible such as a gnawed button, token or porcelain fragment.
- **Hollowed Townsfolk** slowly patrol Main Street, the church yard and the cornfield edge. Their
  grab is telegraphed but briefly slows anyone it reaches. Their drops are quiet town keepsakes,
  tapes, food and Credits.

## Spawn plan (OT-273)

After the OT-270 expansion every mob marker was still in the town core, two Gremlin packs sat
16 studs apart behind the diner, and the hardware store, the Cornfield Truck and the three ring
landmarks had no mobs. OT-273 moves five mob markers and one patrol point, and keeps the counts,
leash radii, pack size and caps:

| Mob | Spot (x, z) | Note |
| --- | --- | --- |
| Gremlins (pack of 3) | (-95, -65), (-25, -65), (40, 75), (100, 95), (180, 70) | Unchanged: the toy shop, the hazard lane, the diner back lot and the carnival edge |
| Gremlins (pack of 3) | (120, -15) | Moved from (80, 75): the hardware store front, covering its weapons and storage |
| Gremlins (pack of 3) | (215, -50) | Moved from (95, 70): Last Stop Gas |
| Hollowed | (-75, 75), (35, 0), (-35, 0), (-125, 75) | Unchanged: Main Street and the church yard |
| Hollowed | (-130, -150) | Moved from (0, 35): in the corn, short of the Cornfield Truck (the leash stops 5 studs outside the extract) |
| Hollowed | (-70, 205) | Moved from (-150, 70): the Old Drive-In |
| Hollowed | (-110, -205) | Moved from (-150, 120): the Water Tower |

- **Caps:** `cap = 14` (the mobile budget's alive maximum), `raidTotalCap = 36`, respawn 70 to 120 s, weights 5 Gremlin to 3 Hollowed, all unchanged.
- **Coverage:** 33 of 38 loot spots have a mob marker within 60 studs (was 29; the rule is 70%). The five left are the carnival back lot, which is the Clown's ground, the sheriff's office weapons spot at (-52, -120), 61 studs from the nearest marker, and a room at (40, 146) by the Slasher's lair. Each ring landmark has a mob within 40 studs.
- **Safe starts:** every mob marker and patrol point is at least 40 studs from each rift point, and every killer spawn at least 60.
- **Spacing:** mob markers are at least 40 studs apart; a Gremlin pack is one marker. Gremlins stay outside the Clown's 60-stud core, and the Hollowed at least 40 studs from every killer lair.
- **Killers:** spawns, territories and the 28-point count are unchanged. One of the Slasher's street points moves from (-110, 24), 23 studs from (-90, 12), to the Old Drive-In approach (-40, 205), so he walks into the ring.
- **Extracts:** no mob leash reaches an extract. Town Limits has the Gremlins at (180, 70) and at Last Stop Gas nearby, the Cornfield Truck has the corn Hollowed, and the Carnival Back Gate has the Clown.
- **Pacing (`encounter_sim`, 30 raids):** first mob seen at a median of 11 s (target 60 s), 6 mobs passed by 3 minutes (target 3), killer seen at a median of 30 s and a 90th percentile of 48 s (targets 150 s and 220 s).

## Markers

| Marker | Count | Notes |
|---|---|---|
| `EX_RaidSpawn` | 3 | bus stop (south Elm), west end of Main by the corn, behind the hardware store (kept; unused once rift drops land, OT-202) |
| `EX_RiftPoint` | 3 | drop-and-exit points, see [Rift points](#rift-points) |
| `EX_LootSpawn` | 38 | tables: horror_room, horror_cache, weapons, storage, valuables, common_room, toy_shop, diner_kitchen, carnival_prizes |
| `EX_Extract` | 3 | Town Limits (10 s), Cornfield Truck (12 s), Carnival Back Gate (8 s) |
| `EX_KillerSpawn` | 4 | one per killer, with `Killer` and `TerritoryRadius` (see [Killers](#killers)) |
| `EX_PatrolPoint` | 28 | streets, yards, carnival, corn, church approach, the Old Drive-In approach; plus 5 in the carnival, 5 in and outside the toy shop, and 3 in the diner back lot |
| `EX_Door` | 11 | houses, toy shop, hardware store, sheriff (the diner and funhouse are open) |
| `EX_Hazard` | 1 | live wire |

The dressed build contains 2,359 authored parts including markers, or 2,479 when the map budget tool includes the 27 searchable containers (OT-208 added three rift zones and three floor marks; the exterior dressing keeps one prop fewer clear of the rifts; OT-150 adds one killer spawn and three patrol points).

## Rift points

Three rift points (OT-208, [`rift_points.md`](../../../docs/rift_points.md) section 10), each both a drop and an exit. Each is a 16 x 10 x 16 invisible zone with `RiftId` and `RiftName`, over a thin opaque teal floor mark (10 x 10), so only the zones add to the transparent-part count (119 to 122). The three extracts stay as field exits.

| Id | Name | Centre (x, z) | Near | Notes |
|---|---|---|---|---|
| `elm_bus_stop` | Elm Street Bus Stop (**default**) | (30, -180) | the bus stop, south Elm Street | Nudged 30 east of the old raid spawn: the patrol point at (0, -150) is 28 studs from it, and the region edge stops a move south. |
| `cornfield_road` | Cornfield Road | (-130, -30) | the west end of Main, by the corn | Nudged 10 east and 10 south of the old raid spawn, clear of the patrol point at (-160, 0). |
| `carnival_lane` | Carnival Lane | (150, -85) | behind the hardware store | On the old raid spawn. |

`lune run games/extract/tools/rift_check.luau` checks the distances (60 from killer spawns, 40 from patrol points and mob spawns, 12 from loot spots, outside the hazard) and the floor. If a check fails, move the rift, never a killer, mob or loot marker. The rift ids, names and default are mirrored in `MapList.luau` for Drop Select.

## Killers

A fixed lineup of 4 (the framework spawns exactly what `Manifest.luau` lists). Every spawn is
60+ studs from every raid spawn and 40+ from every extract; the test
`slasher_town: killer lineup, spawns and territories` checks this and the patrol points.

| Killer | Spawn | Territory radius | Patrol points | Behaviour |
|---|---|---|---|---|
| The Masked Slasher (`masked_slasher`) | north end of Elm Street (0, 150) | 200 (the whole town) | all of them | Fast stalker; hunts anyone, anywhere. |
| The Clown (`carnival_clown`) | carnival midway, in front of the Funhouse (145, 135) | 60 (inside the fence) | 5: entrance, ticket booth, back fence, between the tents, west fence | Loud: its laugh reveals everyone nearby, then it lurches erratically. |
| The Killer Doll (`killer_doll`) | toy shop, middle aisle (-64.5, -38) | 40 (the shop and its sidewalk) | 5: three aisles inside, two on the sidewalk | Freezes while watched; its music box plays when it moves close. |
| The Butcher (`butcher`) | Starlite Diner back lot (60, 62), outdoors behind the shell | 80 (the diner, the back lot and a stretch of Main Street) | 3: west and east sides of the back lot, behind the kitchen wall | Slow and heavy; a long telegraphed lunge, heavy footfall. At 8.8 studs tall it does not fit inside the diner, so it works the lot outside. |

Why these four: the Slasher keeps every street dangerous, so nobody loots in peace. The
Clown turns the carnival (prizes, the Back Gate extract) into a noisy gamble: you hear it
coming, but its laugh gives you away. The Doll makes the toy shop a slow, tense room where
you keep your eyes on it while you loot. The Butcher turns the diner run into a
close-quarters gamble: the kitchen loot is good, but something huge is working the back lot
behind it. Each plays differently: chase, noise, sight, weight.

### Alternate lineups

Documentation only; the lead may build a rotation later. Each is the Slasher plus two.

| Lineup | Killers | Theme |
|---|---|---|
| Carnival night | `masked_slasher`, `carnival_clown`, `trapper` (hardware store and sheriff's office) | Loud and busy: laughs, traps and chases on the east side. |
| Quiet hunt | `masked_slasher`, `shade` (cornfield and the dark north-west), `phantom_bride` (church) | Little noise; danger comes from the dark and from blinks. |
| Main Street butchery | `masked_slasher`, `butcher` (the diner), `killer_doll` | Close quarters in the shops along Main; heavy hits indoors. |

## Planned (outsource tasks, not built here)

- A lineup rotation (see [Alternate lineups](#alternate-lineups)); lead work.
- Real props/meshes replacing primitives; flickering street lights; a school.

## Forest Cabin join (OT-334, OT-142 Parts 2 and 3)

Part 2 joins Forest Cabin to Slasher Town as region 2, east of the town, linked by the County Road. The internal id stays `slasher_town`. Part 3 names the merged horror map Lantern's Rest in `MapList` and on its loading card, and retires standalone `forest_cabin` from `MapList`. The retired id stays in `legacyIds` so old references still resolve, and the old Forest Cabin place stays for rollback.
