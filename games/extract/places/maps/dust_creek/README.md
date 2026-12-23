# Dust Creek

- **ID:** `dust_creek`; **theme:** adventure; **size:** 600 × 450 studs (the 480 × 360 core plus an outer ring, OT-271).
- **Raid:** 11 minutes, up to four players. Dusk lighting and the existing wind bed.
- **Status:** western exterior dressing pass complete offline. Uses textured stock materials and primitive parts, with no new asset IDs. Registered in `MapList` as a separate place.
- CI variable: `RBX_EXTRACT_MAP_DUST_CREEK_DEV_PLACE_ID` (and `_PROD_`). Dev place id: `119437572634299`.
- **Design:** [OT-023 Dust Creek plan](../../../docs/maps/dust_creek.md).

## Interior dressing

The saloon is a dry-goods and water stop, with trestle tables and chairs set
to either side of its two-door crossing. The bank gets a teller work area
and vault safe; the sheriff's office gets a short cot and property locker.
The depot separates seating, ticket sales and lost property; the freight
shed has a waybill shelf and crate pallet. The chapel has backed pews and a
small vestry desk. The mine has a low sorting pallet and assay bench; the
covered pump hut has a service bench and visible pump fittings.

Fifteen indoor searches and the existing outdoor water-tower toolbox wrap
original loot spots only. No loot table, new light, or road route changes.
Check doorway approaches, the vault and assay-room paths, and the raised
counter and pallet search drops on a phone before release.


## Outskirts shelters

Three walk-in roofs sit away from the old routes: a corrugated repair shack
around the existing water-tower toolbox, a vented tool hut outside Boot Hill's
fence, and a canvas coach stop south of the Stagecoach extract. They have
grounded posts and short spans, open entrances and clear search faces.

The two Boot Hill slots retain their loot table and move under the hut and
coach-stop roofs. The outside repair toolbox keeps its original floor support
and position. No new loot slots, light sources, route moves or asset IDs.
Phone check: approach from the track and verify entrances, sight lines and
pickup reach under all three roofs.

## Routes and landmarks

North = +Z; diagram is schematic. Main Street, South Track, the ore road, and the north bypass give players routes that avoid crossing the two hazard zones.

```text
                               N (+Z)
  +------------------------------------------------------------------+
  | NW start   Water Tower         Boot Hill            Mine   Mule   |
  |   |                         Bank back lot           ramp   Trail  |
  |   |      Church                 Bank            ore road / bypass|
  |   |               Saloon          |                     Depot    |
  |===+======================== Main Street ========================|
  |   |         Sheriff          Stagecoach        stalled engine    |
  |   |                                            rail line Handcar |
  | SW start ================== South Track ========================|
  |                       South start                  SE start      |
  +------------------------------------------------------------------+
  W (−X)                                                        E (+X)
```

| Landmark | Loot | Layout |
| --- | --- | --- |
| Saloon | `dc_saloon`, four spots | Store counter, goods shelf of cans and jars, sideboard, front table, and upstairs landing; front and side doors. |
| Bank | `dc_bank`, two spots | L-shaped teller counter; separate gated vault and open staff exit. |
| Sheriff's office | `dc_sheriff`, two spots | Desk and property shelf; open cell partitions and a yard-side door. |
| Depot | `dc_depot`, four spots | Ticket counter, lost property, bench, and freight shed; walk around the stalled engine on the platform. |
| Water Tower | `dc_water`, two spots | Low pump canopy and base-height loot; no climb required. |
| Mine entrance | `dc_mine`, two spots | Open entry ramp, ore bin, assay room, and north return; outside trail bypasses tailings. |
| Church | `dc_church`, two spots | Open aisle, collection box, vestry, and open side passage. |
| Boot Hill | `dc_boot`, two spots | Low stonework, a caretaker box and two fence gaps. |

The manifest uses all eight OT-023 override tables as written. The front table and depot bench bring the plan's 18 loot markers to the listing's minimum of 20 without adding vault or mine rolls.

| Extract | Center (X, Z) | Hold | Risk |
| --- | --- | ---: | --- |
| Stagecoach | (16, −42) | 12 s | Closest to central shops, but open and the longest hold. |
| Rail Handcar | (197, −40) | 8 s | Far from town; exposed straightaway at the end. Platform and South Track approaches. |
| Mule Trail | (196, 124) | 10 s | Close to the mine and the edge of the Shade's patrol. Dry north approach bypasses the runoff. |

The Trapper patrols the bank block (62-stud territory); the Shade patrols the mine mouth (58 studs). Each has one authored spawn and four local patrol markers. Steam at the depot deals 10 damage/s; mine runoff deals 8 damage/s. Both are optional routes with a safe bypass.

### Interior routes

The saloon is a dry goods store: tables sit to either side of the walking lane,
and the stairs to the existing landing start beyond the side-door crossing.
The bank has a west-wall waiting bench and a clear approach to the hinged
vault door. The depot's east opening lines up with a walk-through in the
freight shed's west wall, connecting the two without moving either building.
Depot shelves and assay stock sit against rear walls; the chapel pews stop
short of the east entrance. The front and rear mine openings, vestry
and pump access stay clear. All searches, loot markers and shelters are unchanged.

Phone check: walk through the saloon's front and side doors, climb to the landing,
cross from the depot into the freight shed, enter the bank vault and assay room,
and cross the chapel from its east opening.
Check that the ticket-counter, vault-safe and assay-toolbox drops stay reachable.

## Mobs

- **Prospector Husks** stand guard at the open mine approaches and assay side. Their slow,
  telegraphed pickaxe swing knocks explorers back, and they drop pans, lanterns, old coins,
  saloon tokens, and weathered horseshoes.
- **Dust Coyotes** circle in pairs along South Track, the ore road, and the town edges. They
  pounce after circling a target and drop cloth, canned food, saloon tokens, and a `coyote_charm`.

**Marker budget:** 4 raid spawns, 20 loot spawns, 3 extracts, 2 killer spawns, 8 patrol points, 11 doors, 2 hazards and 4 rift points.

**Rift points (OT-210):** West Ridge (−198, 112), Sheriff Yard (−198, −116), South Track (−36, −145, the default) and Rail Siding (146, −132), each a 16 × 10 × 16 `EX_RiftPoint` zone on an old trail entry. The manifest's `regions` block lists them and `MapList` mirrors them. The three extracts stay as field exits.

## Rust Junction (region 2, OT-144)

| Field | Value |
| --- | --- |
| Region id | `rust_junction` (display name Rust Junction) |
| Genre | `postapoc` (internal id, unchanged) |
| Tier / band | 1 / levels 1 to 8 |
| Unlock | `{ kind = "open" }` |
| Origin / size | (520, 0, 0) / 440 × 360 studs, east of Dust Creek; the map footprint is now 1480 × 450 |
| Neighbours | `dust_creek` both ways |
| Lighting | `dusk` (the manifest preset, until a dedicated ashen-haze preset exists) |

A collapsed highway interchange with two standing deck spans and a fallen span, a gas station and mart with a fuel-pump canopy, a fenced scrapyard, a stalled four-vehicle convoy, a bunker hatch, a dry ditch with berms, and two scavenger camps with tarp roofs and fuel-barrel fires. All barrels hold fuel only; there is no drink anywhere. Sun-bleached concrete, rusted metal and pale timber keep it readable at dusk.

**Rifts (3):** `rust_junction_interchange` Interchange Ramp (the default, relative −170, −130), `rust_junction_scrapyard` Scrapyard Gate (170, 130) and `rust_junction_convoy` Convoy Halt (0, 152), each an 18 × 10 × 18 `EX_RiftPoint` zone on flat ground. `MapList` mirrors them under `rust_junction`.

**Markers:** 38 loot spots on `postapoc_room` and `postapoc_cache`, one field exit (West Trail, west edge), one region entry, 10 mob spawns, 4 patrol points and one boss spawn. The boss spawn uses the existing `trapper` archetype as a stand-in for the Warden; the mob spawns use `prospector_husk` and `dust_coyote` as stand-ins for the post-apocalyptic roster. Interiors (mart, bunker) have door gaps of 5 to 6 studs.

**Build note:** the region builder is `src/map/regions/rust_junction.luau`, exported as `build(parent, origin, ctx)` and built from relative coordinates only. Because the offline tools load `Build.luau` on its own with no `require`, `Build.luau` builds the same relative layout at the manifest origin; the two stay in step on marker positions.

**Framework requests:** the Warden region-boss archetype (welded road-sign armour) and the Hound Handler; the Scrapper, Rustback and Scrap Hound mob rigs; the `ashen_haze` lighting preset; and any post-apocalyptic sounds beyond the existing named beds in `Sounds.luau` (such as `postapoc_metal_wind` and `postapoc_gantry_creak`) if the lead wants them wired as region ambience.

**Owner checks (Xbox and phone, not run offline):** drop at each Rust Junction rift, walk the mart and bunker doorways, search loot in the scrapyard and convoy, leave by the West Trail field exit, meet the boss spawn, and cross west into Dust Creek and back.

### Spawn plan (OT-274)

After the OT-271 expansion no mob or patrol reached the outer ring, the two mine Husks covered
the same loot, and the Rail Handcar had no threat within 60 studs. OT-274 moves four mob markers
and one Trapper patrol point, and keeps the counts, leashes, pair size and caps:

| Mob | Spot (x, z) | Note |
| --- | --- | --- |
| Prospector Husk | (-150, 70) | Unchanged: the church yard |
| Prospector Husk | (90, 172) | Moved from (95, 145): the Telegraph Trail, 32 studs short of the relay and still in reach of the mine loot |
| Prospector Husk | (255, 72) | Moved from (155, 155): the Pumpjack Claim |
| Coyote pair | (-95, 2), (-60, -25), (60, 20), (-30, 100) | Unchanged: Main Street, the bank and the ore road |
| Coyote pair | (-80, -185) | Moved from (-50, -80): the Wagon Wreck Camp |
| Coyote pair | (155, 5) | Moved from (110, 5): east of the depot, still on its four loot spots and 53 studs from the Rail Handcar |

- **Caps:** `cap = 10`, `raidTotalCap = 26`, respawn 80 to 130 s, weights 3 Husk to 5 Coyote, all unchanged. Raising them made no difference in `encounter_sim` (about 5.5 alive on average, well under 10).
- **Coverage:** 18 of 20 loot spots have a mob marker within 60 studs (unchanged; the rule is 70%). Each outer-ring landmark has a mob within 40 studs.
- **Safe starts:** every mob marker and patrol point is at least 40 studs from each rift point, and both killer spawns at least 60.
- **Spacing:** mob markers are at least 40 studs apart; a Coyote pair is one marker.
- **Killers:** spawns and territories unchanged. The Trapper's north point moved from the bank block (50, 87) to the Telegraph Trail (70, 184), at the edge of his 125 studs. The Shade is unchanged and walks past the Mule Trail.
- **Extracts:** no mob leash reaches an extract, and each has a mob, killer or patrol point within 60 studs: the Trapper's patrol point at (23, 21) by the Stagecoach, the depot pair by the Rail Handcar, and the Shade's patrol by the Mule Trail (about 40 studs).
- **Pacing (`encounter_sim`, 30 raids):** first mob seen at a median of 27 s (was 32; target 60 s), 4 to 5 mobs passed by 3 minutes (was 5; target 3), killer seen at a median of 80 to 81 s and a 90th percentile of 100 s (targets 150 s and 220 s).

## Western dressing

- Main Street has hitch rails, troughs, barrels and stacked crates. The damaged
  wagon and its loose wheel sit off the road.
- The town facades carry porch roofs, posts, darker trim, framed shutters and
  text-only wanted posters. The original clapboard walls remain.
- Two mine carts sit on the existing rail bed, with a low fence beside the
  track. A windmill marks the water tower side; cacti and tumbleweed mark the
  dry outskirts.
- The scenery leaves the 12-stud street corridor and four studs around
  protected markers clear. It adds no lights and does not change gameplay geometry.

## Outer ring (OT-271)

The footprint grew from 480 × 360 to 600 × 450. The core town is unchanged:
the same parts, extracts, rifts, loot, doors and markers in the same places
(the dressing pass still bounds itself to the old 480 × 360 core). The rim
and edge bluffs keep their counts (96 rim, 64 edge) and move out to the new edge.

The ring adds three points of interest, each a model with `PointOfInterest`,
`Centre` and `HalfExtents` attributes, joined to the street network by box
roads tagged `RingRoad` (in the `Ring Trails` model):

| POI | Centre | Road |
| --- | --- | --- |
| Pumpjack Claim (pumpjack, engine shed, oil tank) | (268, 62) | Claim Road east from the town edge, then Claim Spur north |
| Wagon Wreck Camp (wagons, cold fire ring, crates) | (-80, -198) | Wreck Trail south |
| Telegraph Relay (shack, battery box, porch) | (86, 204) | Telegraph Trail north, along an 8-pole telegraph line |

`Ring Dressing` fills the rest of the ring with sandstone shelves, dry scrub,
cacti, broken fence and boulders, clear of roads, POIs and the edge.
The ring adds no lights, Neon or transparent parts, and uses textured
materials only. It adds no loot, rifts or mob markers; ring spawns are left to OT-274.

Budget: 3,260 parts in `map_budget` (2,881 before), with lights 10, Neon 10
and transparent 52, the same as before. `clip_scan` shows no new warnings.

## Verification and next steps

The deterministic dressed build creates **2,608 anchored parts**. Earlier greybox collision-grid checks found routes from all four raid starts to all three extract zones, with doors closed and hazard footprints treated as blocked. Separate door-open checks reached each ground-level loot approach and verified the half-stud saloon stair steps. These are geometry checks, not a Studio playthrough.

Next: on Android, check the porch signs and walkable doors, sprint down Main Street and along the parallel depot platform, and try a squad raid through all three extracts. Check frame time near the depot and water tower.
