# games/

Current scope: **one game**. New games are not being started for now
(`studio/tools/new_game.py` is kept but not in use).

## Catalog

| Id | Name | Places | Status |
|---|---|---|---|
| `extract` | Rifters (formerly Extract, 13+) | hub, maps: `slasher_town`, `forest_cabin` | in development; not published yet |

The lead agent keeps this table current when a map is added or a place goes live.

## Layout of a game with several places

```
games/<game>/
  docs/design.md  docs/DECISIONS.md  HANDOFF.md  README.md
  shared/src/{shared,server,client}   # framework mapped into every place
  places/hub/default.project.json     # start place
  places/maps/<map_id>/default.project.json
  tests/run.luau                      # thin Lune runner (specs/*.spec.luau)
```

Ids are lowercase letters, digits and underscores. CI derives per-place variable names:
`RBX_<GAME>_HUB_DEV_PLACE_ID`, `RBX_<GAME>_MAP_<MAP>_DEV_PLACE_ID` (and `_PROD_`).
Map contributions: [`extract/places/maps/README.md`](extract/places/maps/README.md).
