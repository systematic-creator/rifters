# Rojo, fully managed

Source: [Roblox docs: Fully managed Rojo](https://create.roblox.com/docs/projects/rojo/fully-managed).

The repo defines the game. `rojo build` turns `default.project.json` plus `src/` into a
`.rbxl` place file; CI publishes that file. Studio (when someone has it) is only a viewer and a
tool for exporting `.rbxm` models into the repo.

## Consequences

- No Team Create, no live world editing. Collaboration is branches and PRs.
- Any setting (Lighting, StreamingEnabled, Players properties) must be in `default.project.json`
  `$properties`, or it is lost at the next publish.
- Publishing **replaces the whole place**. Maps/terrain/models that exist only in the live place are gone.
- Code is Luau under `src/`. Models and levels that must be authored in Studio are committed as
  `.rbxm` files inside the place folder (one file per asset) and mapped by Rojo.
- `rojo serve` live-sync needs the Studio plugin, so it is not part of the phone-only loop. It still
  works for anyone who has Studio on a desktop.

## Layout of a multi-place game (Rifters)

Each place has its own project file that maps the shared framework plus its own code:

| Path (under `games/extract/`) | Becomes (in every place) |
|---|---|
| `shared/src/shared/` | `ReplicatedStorage.Shared` (pure modules: items, loot, stash rules, schema, net names) |
| `shared/src/server/` | `ServerScriptService.Framework` (raid manager, hub server, profile store, teleport...) |
| `shared/src/client/` | `StarterPlayer.StarterPlayerScripts.FrameworkClient` (HUDs) |
| `places/hub/src/server`, `src/client` | `ServerScriptService.Place`, `StarterPlayerScripts.Place` (hub entry scripts, hub world) |
| `places/maps/<id>/src/map/` | `ServerScriptService.Map` (`Manifest`, `Build`) |
| `places/maps/<id>/src/server`, `src/client` | `ServerScriptService.Place`, `StarterPlayerScripts.Place` (entry scripts) |

Project files reference the framework with relative paths (`../../shared/...` for the hub,
`../../../shared/...` for maps). Build a place with
`rojo build games/extract/places/<hub | maps/<id>>/default.project.json -o build/<name>.rbxl`.

The older single-place scaffold from `new_game.py` (not in use now) maps `src/server`,
`src/client`, `src/shared` of one `games/<id>/default.project.json`.

File naming: `Name.server.luau` = Script, `Name.client.luau` = LocalScript, `Name.luau` =
ModuleScript, `init.luau` = a folder that is itself a module.

## Adding assets

- Parts and simple models: build them in Luau (primitives) or describe them in `.model.json`.
- Meshes, textures, audio: upload to Roblox once (Creator Hub web, or Studio's importer) and put the
  asset ID in a config module. Uploading needs the owner.
- Complex models: a desktop session exports `Save to File -> .rbxm` into `src/`.

## Packages

`packages/` holds shared Luau code mapped into games on request (add `"Packages": { "$path": "../../packages" }`
to a game's project file). Wally dependencies go in the game's `wally.toml`; CI runs `wally install`.

## Terrain

Terrain is binary, cannot be live-synced, and Rojo's Syncback may drop it. Treat terrain as a
desktop-only task, or generate it from Luau at runtime.
