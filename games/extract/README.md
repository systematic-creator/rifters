# Rifters

Gather-and-extract survival game for Roblox. Deploy from the hub into a map, scavenge loot,
hide from (or fight off) AI killers, extract before the timer ends, or die and lose what you
carried. Rated 13+. First map: **Slasher Town**.

- Design (living, plan first): [`docs/design.md`](docs/design.md) · decisions: [`docs/DECISIONS.md`](docs/DECISIONS.md) · hand-off: [`HANDOFF.md`](HANDOFF.md)
- Map contract (for map agents): [`places/maps/README.md`](places/maps/README.md)
- KILLER CONTRACT (for killer agents): [`docs/killers.md`](docs/killers.md)
- Killer knockout loop (D31): [`docs/killer-knockout.md`](docs/killer-knockout.md)
- Weapon scaling, levels and prefixes (D33): [`docs/weapon-scaling.md`](docs/weapon-scaling.md)
- FACTION CONTRACT (for faction agents): [`docs/factions.md`](docs/factions.md)

## Layout

```
shared/src/shared/   # pure modules (items, loot, inventory, stash rules, manifest schema, net names,
                     #   sounds, weapons, combat, killer schema + brain, Killers/<id> archetypes)
shared/src/server/   # framework: ProfileStore, RaidManager, HubServer, MapLoader, LootSpawner,
                     #   Extraction, KillerAI, Melee, Movement, Doors, Flashlight, Hazards, Noise, Teleport, Remotes...
shared/src/shared/Factions/          # one data file per hub faction (FACTION CONTRACT)
shared/src/server/KillerAbilities/  # one module per killer ability
shared/src/client/   # RaidHud, HubHud, Ui
places/hub/          # hub place (start place): project, entry scripts, HubWorld builder
places/maps/<id>/    # one place per map: project, entry scripts, src/map/{Manifest,Build}
tests/run.luau       # thin Lune runner; cases in tests/specs/*.spec.luau
```

## Build and check (from the repo root)

```bash
stylua --check games && selene games && studio/tools/typecheck.sh
lune run games/extract/tests/run.luau
rojo build games/extract/places/hub/default.project.json -o build/hub.rbxl
rojo build games/extract/places/maps/forest_cabin/default.project.json -o build/forest_cabin.rbxl
rojo build games/extract/places/maps/slasher_town/default.project.json -o build/slasher_town.rbxl
python3 studio/tools/verify_audio.py   # re-verify the audio ids (network)
```

## Places and variables

| Place | Project | CI variable (Dev) |
|---|---|---|
| Hub (start place) | `places/hub/default.project.json` | `RBX_EXTRACT_HUB_DEV_PLACE_ID` |
| Slasher Town | `places/maps/slasher_town/default.project.json` | `RBX_EXTRACT_MAP_SLASHER_TOWN_DEV_PLACE_ID` |
| Forest Cabin | `places/maps/forest_cabin/default.project.json` | `RBX_EXTRACT_MAP_FOREST_CABIN_DEV_PLACE_ID` |

Runtime teleport ids: `shared/src/shared/PlaceIds.luau` (Dev ids for universe `10781154263`; a `0` still means the place is unpublished). Hub `86461897014183`, Slasher Town `101203462784230`, Forest Cabin `108261530688573`, Dust Creek `119437572634299`.
