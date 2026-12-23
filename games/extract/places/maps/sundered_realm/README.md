# Sundered Realm

High fantasy. **Status: region 1, Ashgrove Keep (OT-148), and region 2, Whisperwood (OT-172), built.** The lead registers the map
in `MapList` and `PlaceIds` and creates its place when this merges.

## Region 1: Ashgrove Keep

A fallen high citadel at twilight. Its spires still stand over shattered curtain walls, and an
ancient ward burns above the Crown Gate. The tone is serious and mythic: grand heraldry,
glowing runes, empty halls. There is no slapstick, no drink (no flagons, tankards, goblets,
wine or tavern) and no remains.

- **Region id** `sundered_realm` (the first region's id is the map id), named **Ashgrove Keep**.
  The genre is `fantasy`, tier 1 (levels 1 to 8).
- **Footprint:** 440 x 440 studs at origin (0, 0, 0). Every part is built relative to the
  region origin under `Regions/sundered_realm`.
- **Builder:** the region builder is `buildAshgroveKeep` in `src/map/Build.luau`. The
  offline tools and tests load `Build.luau` on its own, with no `require`, so a separate
  `src/map/regions/ashgrove_keep.luau` module cannot be loaded yet (see Framework requests).

### Layout (-Z is north)

```
                         Crown Gate (exit)
       shrine  .  .  .  .  [ N gatehouse ]  .  .  .  .  watch post
 Shrine Hollow   +--------------[ keep spire ]--------------+   Watchfall Ridge
   (rift)        |  fallen      [ great hall ]   scaffold   |     (rift)
                 |  tower                                   |
            breach   [armoury]   colonnade [chapel]         |
                 |                                          |
                 |      bannered courtyard (statue)        breach --- trail --- sealed
                 |                                          |                Whisperwood gate
  Sally Port  breach [barracks]                [crypt stairs]|
   (exit)        |                                          |    Wardstone Trail (exit)
                 |  guard post  [ S gatehouse ]  gate store breach
                 +------------------------------------------+
     siege camp              King's Road (rift, default)
```

- **Curtain wall:** a 300-stud square, 20 studs high, with merlons, buttresses and arrow
  slits. It is shattered in places: six breaches and broken runs with rubble at their feet.
  Four corner towers carry stepped spires and banners.
- **Gatehouses:** the King's Gate in the south and the Crown Gate in the north each have
  twin towers, a raised portcullis, a ward rune and a lantern. Inside the King's Gate are a
  guard post (one dry camp cot) and a gate store.
- **Great hall:** pillars, long tables and benches, a dais and throne, banners, chandeliers,
  lancets and a rose window. The **keep** behind it is a ward room with the tallest spire
  above it (about 110 studs). That spire is the silhouette to read from anywhere in the region.
- **Rune-warded chapel:** pews, an altar, ward sigils and rune pylons, lancets and a rose
  window. A bell spire stands on the roof and a colonnade runs along its west side.
- **Armoury:** weapon racks, shields and an arming table.
- **Barracks:** cots and a cold hearth, with no drink.
- **Crypt stairs:** a podium floor with a stairwell down to a sealed iron gate. This is mood
  only: nothing lies behind the gate.
- **Bannered courtyard:** a paladin statue, eight banner poles, four braziers, a supply
  wagon and a toppled standard.
- **Outer ash grove:** ash trees and boulders, the besiegers' old camp (south-west), a
  standing-stone shrine (north-west) and a ruined watch post (north-east). Rune waystones
  line the King's Road.
- **Trail stub toward Whisperwood:** a road from the east breach to a sealed, rune-warded
  gate at the east edge, with an `EX_RegionEntry` (`Region = "sundered_realm"`) inside it.
  OT-167 and OT-172 open it when Whisperwood joins.

### Markers

| What | Count | Where |
|---|---:|---|
| Rift points | 3 | King's Road `ashgrove_kings_road` (default, south), Shrine Hollow `ashgrove_shrine_hollow` (west), Watchfall Ridge `ashgrove_watchfall` (east). Each is 18 x 10 x 18 on open grass. |
| Field exits | 3 | Crown Gate (north), Sally Port (west), Wardstone Trail (east) |
| Loot spots | 43 | hall 5, keep 3, chapel 4, armoury 4, barracks 4, crypt 3, courtyard 6, gate posts 3, inner corners 3, siege camp 3, shrine 2, trail gate 1, watch post 2 |
| Containers | 6 | 4 reliquary chests (keep, chapel, crypt) and 2 crates (armoury, camp) |
| Killer spawns | 2 | the bannered court (radius 100) and the chapel-side colonnade (radius 70) |
| Patrol points | 10 | inside the two territories |
| Mob spawns | 17 | 9 Spectral Sentinel spots (halls, alcoves, grove) and 8 Animated Guardian spots (courts, gate bays) |
| Raid spawns | 4 | around the default rift (kept for the contract) |

Loot uses the fantasy tables from OT-174: `fantasy_room` (the default), `fantasy_cache`
(armoury, hall corners, keep, camp) and `fantasy_reliquary` (keep, chapel, crypt, dais,
shrine).

### Spawn plan

- **Calm starts:** no killer spawn lies within 60 studs of a rift, and no mob or patrol
  point within 40 (`rift_check` passes). The default rift is about 160 studs from the
  nearest killer spawn.
- **Tension near loot:** the Hollow Knight's court covers the courtyard, barracks yard and
  west lane. The Runebound Sorcerer's covers the space between the hall and the chapel.
  Neither territory reaches a rift, an extract or the crypt stairs.
- **Tension near extracts:** an Animated Guardian stands within about 60 studs of each
  field exit (the Crown road, the Sally Port breach and the Whisperwood trail).
- `encounter_sim maps=sundered_realm seeds=30`, flashlight off:
  - killer sighting median 43 s, 90th percentile 69 s, and no raid without a sighting;
  - first mob median 18 s;
  - 4 mobs passed by 3 minutes.

  Every target is met.

### Budget (OT-141 region caps)

| Parts | Lights | Transparent | Neon | Lowest Y |
|---:|---:|---:|---:|---:|
| 1,174 of 4,999 | 16 of 21 | 83 of 132 | 16 of 29 | -2 |

OT-172 trimmed the region so that both regions fit the whole-map caps: the brazier embers and
the waystone runes are SmoothPlastic instead of Neon, and the chapel lancets are opaque.

`clip_scan --place sundered_realm`: 0 errors, 0 warnings. Every doorway is at least 5 studs
wide; the guard post and gate store doors are 5 studs, all others 6 to 10.

### Lighting and audio

- **Lighting:** `overcast` until the lead adds **`twilight_glade`**, which this region asks for.
- **Ambience:** `fantasy_tree_wind` and `fantasy_arcane_hum`, by name from `Sounds.luau`.
  Their ids are still nil in `Sounds.luau`, so they play once the lead verifies them.

### Framework requests

- **Killers:** `hollow_knight` and `runebound_sorcerer` (OT-154, `docs/rosters/fantasy.md`).
  The stand-ins until then are `masked_slasher` (the court) and `phantom_bride` (the
  colonnade). Each killer spawn sets `Killer` to its stand-in, so swapping in the real
  archetype changes that attribute and the manifest entry only.
- **Mobs:** `spectral_sentinel` and `animated_guardian`. The stand-ins are `glimmer` and
  `hollowed`, set by each `EX_MobSpawn`'s `Mob` attribute and the manifest pool.
- **Lighting preset:** `twilight_glade`.
- **Sounds:** verified ids for `fantasy_tree_wind` and `fantasy_arcane_hum`.
  `fantasy_horn_call` and `fantasy_bell` would suit the gatehouses and the chapel once local
  emitters exist.
- **Tools:** loading `src/map/regions/<region>.luau` from `Build.luau` needs `require`
  support in the offline builders: map_budget, rift_check, clip_scan, encounter_sim,
  economy_sim and the test harness. Until then each region builder stays in `Build.luau`.
- **Whole-map caps (tools):** `map_budget` checks a multi-region map against the single-map
  caps (21 lights, 132 transparent, 29 Neon). It should use the multi-region window caps
  (31 / 198 / 43) for the whole map, or a region-count scale, before region 3.
- **Registration (lead):**
  - `MapList` entry with genre `fantasy`, region `sundered_realm` and the three rift ids and
    names above;
  - `PlaceIds`;
  - a LoadingTips card.

## Region 2: Whisperwood

An old-growth forest east of the Keep, where the ward was first kindled. The same serious,
mythic tone: moss, standing stones, a ward-tree with glowing runes, a lone watchtower and a
hunter's lodge. No drink and no remains.

- **Region id** `whisperwood`, named **Whisperwood**. The genre is `fantasy`, tier 2.
- **Footprint:** 440 x 440 studs at origin (440, 0, 0), directly east of Ashgrove Keep. The
  map's size is now 1,320 x 440 so a third region (Emberfall) fits east of it; the map is
  centred on the origin.
- **Neighbours:** `sundered_realm` (both ways). Its `EX_RegionEntry` is at local (-200, 35),
  facing the Keep's sealed east gate.
- **Unlock:** `date` 2027-01-15 is a **placeholder for the lead** to set.
- **Builder:** `buildWhisperwood` in `src/map/Build.luau`. Both builders share one helper kit
  (`newKit`), and the entry point builds each manifest region through a `builders` table.

### Layout (local coordinates, -Z is north)

- **The Heartwood** (0, 0): a giant ward-tree with root wedges, a stone ring and a runed
  keystone.
- **The Ward Ring** (100, -70): nine standing stones around an altar.
- **The Watchtower** (-100, -110): two floors, a south door, a brazier on top.
- **The Hunter's Lodge** (-110, 90): one room, an east door, a hearth and a lantern.
- **The Wayshrine** (150, 150), **the Fallen Giant** (150, 40), **the mossy hollow**
  (-150, -170) and **the rune avenue** (x -180 to -60, z 35) toward the west gate.
- **A brook** runs north to south at about x 40, crossed by the Ward Bridge at (40, 68).
- **Sealed gates:** west at (-212, 35), to the Keep, and south at (120, 212), toward Emberfall.
- **Woods:** 18 elder trees, 46 ward trees, 22 moss stones and 60 fern clumps, placed with a
  fixed seed (172) and kept clear of structures, trails, rifts, extracts and markers.

### Markers

- **Rifts:** `whisperwood_rune_avenue` (-165, 100), `whisperwood_brookfall` (170, -120) and
  `whisperwood_fernhollow` (-20, 180, default).
- **Extracts:** Northern Glade (30, -195) and Hunter's Trail (195, 40).
- **Loot:** 25 spots; **mobs:** 11 spots (glimmer x5, hollowed x6); **patrol:** 5 points.
- **Killer:** one `masked_slasher` stand-in (the manifest count is now 2) at (-30, -30) with
  TerritoryRadius 120. It can be led to 80 % of the region's loot spots, and 72 % of them have
  a mob spot within 60 studs (spec 42, now checked per region).

### Budget

| Region | Parts | Lights | Transparent | Neon |
|---|---:|---:|---:|---:|
| Ashgrove Keep | 1,174 | 16 | 83 | 16 |
| Whisperwood | 411 | 5 | 48 | 12 |
| **Whole map** | 1,557 of 4,999 | 21 of 21 | 131 of 132 | 28 of 29 |

`map_budget` applies the single-map caps to the whole map as well as each region, so the map
is now at its light, transparency and Neon caps. Emberfall (OT-173) cannot fit until the
whole-map check uses the multi-region window caps (see Framework requests).
`clip_scan`: 0 errors, 0 warnings. `rift_check`: 0 findings. Every doorway is 6 studs wide.

### Pacing

`encounter_sim maps=sundered_realm seeds=30` (raids start in the Keep): killer seen median 43 s
and p90 75 s, 2 of 30 never; first mob at 18 s; 4 mobs seen by 3 minutes. `encounter_sim`
now spawns `count` killers per manifest entry, each on its own marker as `RaidManager` does.

## Region plan

1. Ashgrove Keep (OT-148): this region.
2. Whisperwood (OT-172): built, east of the Keep.
3. Emberfall (OT-173) adds region 3, beyond Whisperwood's south gate (it needs the
   whole-map cap change first).

Each region needs at least two rift points with matching manifest entries and
`EX_RiftPoint` markers per [rift points](../../../docs/rift_points.md).
