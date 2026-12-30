# Status: what is built, in flight, or design only

> **Snapshot:** main at 30ed74c (Dec 29, 2026, Bible rev 50), refreshed by hand from the code and the [consistency audit](../../../docs/research/20-cross-document-consistency-audit.md). **This page is meant to be generated** from the code and test list by a tool (a later code task, open). Until then, update it only from the code, never from memory. The Bible and topic docs point here instead of writing "built" or "design only" themselves (S4).

## Publishing and tests

- A merge to `main` publishes the Dev places through `.github/workflows/studio-ci.yml` (Extract (Dev), universe `10781154263`). **Production is not set up.**
- 221 spec files under `games/extract/tests/specs/`. Spec names: see [`tests/README.md`](../tests/README.md).
- The December pause is over. New feature work waits for owner decisions and specs after the research pass *(updated 2026-12-29, rev 51: decisions D185 to D288 are recorded and feature work now waits for signed-off specs)*; bug fixes against approved decisions continue. See Current priority in the [Game Bible](../../../docs/GAME_BIBLE.md).

## Built and running

| Area | What is in code |
|---|---|
| Core loop | Raids, hub, stash and profile (v10), trader, General Store, faction shops (D34), the hub tour and first-raid tips |
| Maps | Two registered maps: Lantern's Rest (`slasher_town`: Slasher Town, Forest Cabin) and Rust Lands (`dust_creek`: Dust Creek, Rust Junction). All live regions are tier 1 |
| Rifts and time | Rift points, Drop Select, last drop; Rift Escalation (`RiftEscalation`); Rift Challenges; time of day and the horror day cycle; minimap and camera toggle |
| Enemies | 10 boss archetypes and 8 mobs with rigs, including the Thornmother in Forest Cabin; enemy levels (`EnemyLevel`, `LevelBands`) |
| Combat and classes | Class kits, class resources, dodge and stealth rules; 12 catalog melee weapons |
| Loot and crafting | Loot layers, 14 components and 5 essences, salvage, the Hub Blacksmith, 9 container types |
| Progression | D38 level curve (`LevelCurve`), six skills capped at 50 (`SkillLevels`), popups and titles |
| Factions | Seven data records, Rust Lands merge rules (`RustLandsMerge`), the Convergence |
| Personal Realms | Ten Phase 1 purchases (`BaseRules`, `BaseService`), all still charging Scrap Metal |

## Built but switched off or incomplete

| Area | State |
|---|---|
| Hub V2 | Built, including the Central Rift Portal and party queue; `Config.Hub.LayoutV2` is false. The class dais is not bound |
| Other maps | Sundered Realm and Wacky World are built with no place ids. Wacky World's roster is placed; Sundered Realm has no roster |
| Newer gear | Weapon, Armor and Relic pieces can be saved; drops are off (`GearSlots.DropsLive = false`) and affixes have no combat effect |
| Quests | Board, data and six objective modules exist; objectives are not wired into raids. `RegionUnlocks.MainLines` is empty |
| Stats and genre matrix | Stat points are computed but not spent. `GenreMatrix` is not used for live rewards |
| Premium | Catalog and storage exist; every product is disabled |

## Approved but not built, or built differently

- Safe Pocket, Camp Kit and loadout protection (D63, D88 to D90).
- Rift Crossroads tutorial map (D83, D87).
- Boss knockdowns and respawns by tier (D69, D70; code runs the flat D31 loop), squad scaling (D381, supersedes D85), elite leaders (D97, D98), loot by tier (D105), the Golden Railroad Spike (D101).
- The Warden and the post-apoc and fantasy rosters; the Husk Foreman and Oathbound Guardian.
- Active slots at level 1 (D175), controller bindings (D45, D58), repairable broken weapons (D46), rarity level caps (D49), the permanent taper exception (D142).
- Class trees, Rift Shards and class change; research; hidden factions; quest bosses; map variants; community goals.

The full list of code follow-ups is in the [audit resolution log](../../../docs/research/21-audit-resolution-log.md).

## Profile versions (the one table, C10)

| Version | Block | State |
|---|---|---|
| v1, v2 | the first record (Credits, XP, backpack, stash counts) | built |
| v3 | `tutorial`, `settings` | built |
| v4 | `hub.evolution` (Convergence) | built |
| v5 | weapon instances (`gear`, `loadoutGear`, `raid.gear`, `gearSerial`) | built |
| v6 | beam colours and optional bound gear (cosmetics) | built |
| v7 | contracts (`quests`) | built |
| v8 | (was reserved for the base) | **skipped**, never used (D56) |
| v9 | (was reserved for stats and skills) | **skipped**, never used (D56) |
| v10 | `lastDrop`; later optional fields `ownedGear`, `equipped`, `progress`, `skills`, `base` and `premium` | built (current `Stash.Version`) |
| v11 | one combined migration that keeps every current field and adds the planned gear fields (`quality`, `broken`, `crafted`, `parts`, `suffix`, `blueprint`), the D49 level clamp ([`gear.md`](gear.md)), and `research` and `fusion` | planned; replaces the separate v11, v12 and v13 plan |

Before v11, older servers must refuse newer profiles unchanged and the optional blocks must be validated. A migration adds its block when missing and never lowers the version.
