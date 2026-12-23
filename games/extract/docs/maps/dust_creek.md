# Dust Creek: Western raid plan (OT-023)

Status: the greybox and OT-102 western exterior dressing are implemented. This remains the design baseline for the separate Dust Creek place. Android review and publishing are lead work.

## 1. Pitch and tone

Dust Creek was abandoned when its first gold rush dried up. Now the Outfit wants the small fortunes left behind in till drawers, the depot's lost property and the mine assay bins. Take an easy loop through town for Credits and supplies, or follow the ore road to the vault or the mine for a shot at gold. The choice is whether a second stop is worth a longer way out. It's a dusty 13+ frontier adventure: long shadows, rattling signs and tall tales, no gore, real brands or jumpscare scripting. Use big silhouettes and readable doorways rather than dark interiors everywhere.

## 2. Place and raid settings

| Field | Greybox value |
| --- | --- |
| Place folder and manifest id | `dust_creek` |
| Display name | Dust Creek |
| Board description | Pick through an abandoned gold-rush town, then get out with what you can carry. |
| Theme | `adventure` |
| Manifest version | `0.1.0` |
| Size | 480 × 360 studs; centered at (0, 0), X −240 to +240, Z −180 to +180 |
| Player cap | 4 |
| Raid time | 660 seconds (11 minutes) |
| Default extract time | 10 seconds (each zone overrides it below) |
| Lighting | `dusk` |
| Ambience | `{ "wind" }`, an existing looping bed |
| Default loot table | `dc_water` (all planned loot markers explicitly set their own table) |

## 3. Layout and traversal

North is +Z; east is +X. Coordinates below are (X, Z) in studs, not (row, column). Diagram is schematic; the numbers in the tables are the blockout anchors. Main Street runs east-west near Z=0. Keep a second through route on South Track near Z=−110 and connect the two at the west end, town center and depot. The mine is a short covered approach and two surface-level rooms under a bluff, not a multi-floor dungeon.

```text
                              N (+Z)
 +------------------------------------------------------------------+
 | S1             WATER TOWER        BOOT HILL    MINE / assay       |
 | west trail       tank              fence gap    ore road   E3     |
 | ridge cover        |                  |            ramp  mule trail|
 |              CHURCH                  BANK       ore-road branch  |
 |         back lane      SALOON         vault          |   DEPOT   |
 |=========== MAIN STREET ===== coach E1 =============+==== engine=|
 |      SHERIFF             side lane                         | E2   |
 |      yard                                                    rail |
 | S2  ================ SOUTH TRACK ====================== S4       |
 |                      S3                                          |
 +------------------------------------------------------------------+
 W (−X)                         S (−Z)                        E (+X)
```

Raid spawns: S1 (−198, 112), S2 (−198, −116), S3 (−36, −145), S4 (146, −132). Give each a flat, unobstructed floor and at least two foot exits; use fences, stacked lumber or terrain silhouettes to break sightlines toward loot rooms and the center. Plan walkable corridors at least 12 studs wide on the primary loop, clear doorways about 7 studs wide, and return slopes rather than drops. A rear bypass round the bank and an exterior mine path keep a single door or hazard from cutting the map in two.

## 4. Landmarks, doors and loot markers

All door counts are tagged hinged parts; other exits indicated below are untagged open passages. Place loot on reachable surfaces, not behind solid scenery. Each landmark uses its own override.

| Landmark (X, Z) | Loot table / markers | Doors and sightlines |
| --- | --- | --- |
| Saloon (−68, 20) | `dc_saloon` ×3: till, sideboard, upstairs landing | 2: front and side. Store counter and stair partition break the view down Main. Side door gives a way out without the stairs. |
| Bank (40, 47) | `dc_bank` ×2: teller drawer, vault shelf | 2: front and vault. An L-shaped counter hides the vault threshold from the street. Open rear staff exit; the vault is a short dead end. |
| Sheriff's office (−105, −58) | `dc_sheriff` ×2: desk, property shelf | 2: front and yard. Low desks let you read the room on approach; opaque cell partition blocks a clean view through the building. Cells stay open. |
| Train depot (135, −27) | `dc_depot` ×3: ticket counter, lost property, freight pallet | 2: ticket office and freight shed. Stalled engine interrupts the rail sightline; a clear parallel platform avoids crossing behind it. |
| Water tower (−151, 95) | `dc_water` ×2: repair crate, pump box | 0. Low pump hut and buckets make approach cover. No climb needed; the loot is at the base. |
| Mine entrance (125, 126) | `dc_mine` ×2: ore-bin lip, assay bench | 1 at assay room. Offset ore carts shorten the line of sight. Include a lit open ramp back to the road and a dry outside bypass. |
| Church (−115, 51) | `dc_church` ×2: collection box, vestry | 2: front and vestry. Long aisle is readable but exposed, and the side passage gives a short return to town. |
| Boot Hill (−17, 116) | `dc_boot` ×2: caretaker box, stone bench | 0. Low stonework and fence gaps break the long view without hiding the gate, trail or loot. |

## 5. Extractions

**Rift points (OT-210, [`../rift_points.md`](../rift_points.md)):** one region, `dust_creek`, with four `EX_RiftPoint` drop-and-exit zones (16 × 10 × 16, a pale floor mark each) on the old spawn clusters:

| Rift id | Name | X, Z | Notes |
| --- | --- | --- | --- |
| `west_ridge` | West Ridge | −198, 112 | S1 |
| `sheriff_yard` | Sheriff Yard | −198, −116 | S2 |
| `south_track` | South Track | −36, −145 | S3, **default** |
| `rail_siding` | Rail Siding | 146, −132 | S4 |

`MapList` mirrors the ids and names for Drop Select. The three extracts below stay as **field exits** with their names and times; `EX_RaidSpawn` stays but is unused now that the map has rifts. `tools/rift_check.luau` passes for every distance and the floor.

Each is its own visibly marked, non-colliding `EX_Extract` zone with a clear adjacent route, labeled via `ExtractName`. Place cues outside the hazard volumes. Noise below is qualitative: the current framework supplies extract noise. There is no per-zone volume setting.

| ExtractName | Center (X, Z); footprint | ExtractSeconds | Risk and wayfinding |
| --- | --- | --- | --- |
| Stagecoach | (16, −42); 14 × 12 studs | 12 | Fastest to reach from central shops, slowest hold. Painted coach and wide open yard make the countdown exposed. |
| Rail Handcar | (197, −40); 12 × 12 studs | 8 | Long approach from the west; quiet-feeling behind a berm but the last rail stretch is a straight sightline. Reach it via either depot platform or South Track. |
| Mule Trail | (196, 124); 10 × 14 studs | 10 | Short return from the mine but close to the Shade's patrol edge. Stone cairns mark an exposed switchback; keep an outer footpath around the mine. |

## 6. Loot table overrides

Use the names verbatim as `manifest.lootTableOverrides` keys and `LootTable` marker attributes. All tables have `rolls = 1`. Entries are `item: weight`; `empty` means omit the item field, and quantity is exactly one except where a range is shown. A weight is relative to the other entries in that same row. Every row sums to 100. This is the launch table set and needs no OT-034 items.

| Override | Entries |
| --- | --- |
| `dc_saloon` | `empty: 15`, `canned_food: 26`, `bandage: 20`, `cloth: 15`, `old_coin: 20 (1–2)`, `gold_watch: 4` |
| `dc_bank` | `empty: 18`, `old_coin: 42 (2–4)`, `gold_watch: 30`, `gold_bar: 10` |
| `dc_sheriff` | `empty: 17`, `bandage: 30`, `medkit: 12`, `crowbar: 16`, `old_coin: 25 (1–2)` |
| `dc_depot` | `empty: 16`, `scrap_metal: 22`, `canned_food: 20`, `battery: 17`, `old_coin: 20 (1–2)`, `gold_watch: 5` |
| `dc_water` | `empty: 20`, `scrap_metal: 25`, `duct_tape: 22`, `battery: 18`, `bandage: 15` |
| `dc_mine` | `empty: 16`, `scrap_metal: 26`, `old_coin: 24 (1–3)`, `gold_watch: 12`, `gemstone: 14`, `gold_bar: 8` |
| `dc_church` | `empty: 19`, `cloth: 25`, `bandage: 25`, `old_coin: 25 (1–3)`, `gold_watch: 6` |
| `dc_boot` | `empty: 25`, `cloth: 20`, `duct_tape: 15`, `old_coin: 25 (1–2)`, `gold_watch: 15` |

Old coins are the reliable Outfit trade good. Gold watches can turn a side route into a worthwhile run; only the bank and mine roll gold bars. Across those four markers, the tables generate 0.36 bars per raid on average before pickup or loss. These rolls don't guarantee any bars.

Proposed OT-034 items only; do not put them in the above tables or the greybox manifest. Weight is backpack weight, not roll weight.

| Proposed item | Id | Rarity | Value | Weight | Stack |
| --- | --- | --- | ---: | ---: | ---: |
| Weathered Horseshoe | `weathered_horseshoe` | common | 12 | 0.8 | 5 |
| Saloon Token | `saloon_token` | common | 7 | 0.1 | 20 |
| Prospector's Pan | `prospector_pan` | common | 15 | 1.0 | 4 |
| Trail Badge | `trail_badge` | uncommon | 38 | 0.3 | 5 |
| Mine Lantern (collectible, no use effect) | `mine_lantern` | uncommon | 42 | 1.3 | 2 |
| Engraved Spurs | `engraved_spurs` | rare | 135 | 0.9 | 2 |
| Railroad Pocket Watch | `railroad_pocket_watch` | rare | 160 | 0.5 | 2 |
| Sealed Assay Ledger | `sealed_assay_ledger` | epic | 440 | 1.0 | 1 |

## 7. Mobs

Prospector Husks hold two or three open posts near the mine approach and assay side, using a slow,
telegraphed pickaxe slam to knock explorers away from the ore road. Dust Coyotes appear in
pairs along South Track, the ore road, and the town edges; they circle at a distance before
pouncing, then give up after twelve seconds without a sighting. Husk drops are pans, lanterns,
old coins, saloon tokens, and weathered horseshoes. Coyote drops are cloth, canned food, saloon
tokens, and the common `coyote_charm`. The mob markers stay at least 40 studs from every raid
start; Husk posts do not reach an extract zone with their 40-stud leash. t57u moved the coyote markers and the husk posts onto the loot routes: 19 of 20 loot spots have a mob marker within 60 studs.

## 8. Killer lineup and territories

Set the manifest to exactly one `trapper` and one `shade`. Use the ids as `Killer` on the corresponding spawn. Names below are flavor for the plan only; do not rename or retune either archetype. Territories govern local patrol, not hard containment during a chase.

| Archetype | Count | Spawn; TerritoryRadius | Patrol points (X, Z) and purpose |
| --- | ---: | --- | --- |
| `trapper` | 1 | Bank back lot (39, 66); 125 studs (t57u: was 62; it now roams the whole town and the ore road, and the raid's killer pressure leads it toward the squad) | (−6, 54), (23, 21), (63, 38), (50, 87). The old claim hunter puts pressure on the lucrative town center. Front and rear routes keep a dangerous block avoidable. |
| `shade` | 1 | Mine mouth (125, 126); 58 studs | (95, 118), (107, 98), (151, 112), (152, 143). The apparition works in the shaded mine approach: flashlight use is a tradeoff here, not a requirement on the whole map. Keep the outside bypass legible at dusk. |

Spawns clear all raid spawns by at least 60 studs and extracts by at least 40. Patrols sit on walkable floors, not in the ore hazard or in an extract zone. If the blockout moves a marker, recheck both clearances and the corresponding territory radius.

## 8. Hazards

Use only the existing box-zone mechanic; make each semi-transparent and visibly distinct, with a safe path around it. Damage is per second, and neither volume spans a whole primary route.

| HazardName | Center (X, Z); footprint | Damage | Readability and bypass |
| --- | --- | ---: | --- |
| Tailings runoff | (160, 125); 12 × 8 studs | 8 | Pale mineral runoff below a broken flume. Dry track to the north stays open. |
| Split steam pipe | (152, −56); 10 × 8 studs | 10 | Broken pipe and a pale steam cue beside the depot engine. Broad platform bypass. |

## 9. Marker budget

| Tag | Planned | Contract minimum |
| --- | ---: | --- |
| `EX_RaidSpawn` | 4 | 1 |
| `EX_LootSpawn` | 18 | 4 |
| `EX_Extract` | 3 | 1 |
| `EX_KillerSpawn` | 2 | 1 per configured archetype |
| `EX_PatrolPoint` | 8 | optional |
| `EX_Door` | 11 | optional |
| `EX_Hazard` | 2 | optional |
| `EX_RiftPoint` | 4 | 2 per region |

Total: 52 markers. Use anchored static parts and CFrame placements, fixed-seed prop variation if needed, clear floors at spawns, no geometry below Y=−50, and no routes that require leaving the bounds. Use the existing MAP CONTRACT attributes and entry points.

## 10. Dust Creek Outfit quest hooks

These are design ideas, not new quests in this PR. Dust Creek loot supports the Outfit's existing rotations; test those first. Map-specific credit for item and drive-off quests would need lead support: use these as route prompts, not promises that the existing tracker knows which room an item came from.

| Cadence / kind | Hook |
| --- | --- |
| Daily / extract items | **Stock the Trail:** Extract with 3 Canned Foods. The saloon and depot both offer a chance at them. |
| Daily / extract items | **Last Train:** Extract with 1 Gold Watch. Try depot lost property or Boot Hill. |
| Daily / deliver items | **Pay the Toll:** Deliver 2 Old Coins from your stash after taking a low-risk town loop. |
| Daily / drive off | **Clear the Crossing:** Drive off one killer, then extract to bank credit. The two districts offer distinct fights. |
| Weekly / extract items | **Assay Run:** Extract with 3 Gold Bars or Gold Watches in any combination across the week. |
| Weekly / deliver items | **Outfit Reserve:** Deliver 1 Gold Bar from your stash. Bank and mine are the chase locations. |

## 11. Part-count estimate and greybox checks

| Category | Budget |
| --- | ---: |
| Terrain, slopes, roads and boundary | 450 |
| Eight landmark shells and doors | 850 |
| Interior cover, shelves and furnishings | 500 |
| Rails, stalled engine, coach, fences and wayfinding | 450 |
| Non-door markers | 37 |
| Polish allowance | 200 |
| Total | 2,487 |

The 11 door markers are included in the shell budget. Targets: about 2,500 parts and under 5,000. Preserve cover silhouettes before filling the polish allowance. Walk a spawn → landmark → extract loop from all four entries, and measure the marker clearances before dressing the map. Check pathfinding at narrow doors, the mine ramp and depot bypass in Studio when available; offline geometry checks don't prove Roblox pathfinding.

### OT-102 exterior prop pass

| Area | Added dressing |
| --- | --- |
| Main Street and porches | Barrel hoops, stacked crates, hitching rails, troughs, a broken wagon, and loose spoked wheels. |
| Building fronts | Porch roofs and posts, framed shutters, darker roof trim, and text-only sign boards and wanted posters. |
| Depot and waterworks | Two mine carts on the existing rails, rail fence, and a fixed-sail windmill near the water tower. |
| Outskirts | Three cactus heights with varied arms, plus dry tumbleweed. |

The dressed build measures 2,592 anchored parts, up 538 from pre-dressing main.
It keeps the 12-stud Main Street corridor and the marker footprints clear
without changing gameplay geometry, lighting, or existing map materials.

## 12. Framework requests (not required for OT-024)

- Consider a `western` theme and a dry/dusty dusk preset later. Keep `adventure` and `dusk` now.
- Consider a verified looping rail-yard creak or dry wind layer if the stock wind feels too generic. No new sounds or IDs needed for the greybox.
- OT-034 owns the proposed items. Once merged, the lead can decide whether to integrate its shared tables or revise these map overrides. No dependency for the first build.
- If Dust Creek-only contracts are wanted, consider map-scoped item and drive-off credit. Do not add a new quest kind merely to run this map.

References: [MAP CONTRACT](../../places/maps/README.md), [Slasher Town layout](../../places/maps/slasher_town/README.md), [Rifters design](../design.md), [Dust Creek Outfit](../../shared/src/shared/Factions/western.luau).
