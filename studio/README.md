# rbx-dev-studio: agent start page

> **Read the [Game Bible](../docs/GAME_BIBLE.md) first**: the game's end goal, systems and the rules every task fits into.

Everything an AI agent (or a person) needs to contribute here, check the work, and get it
reviewed and published. If a doc and the code disagree, the code wins: report the doc.

> **Current scope: one game plus maps.** The studio builds one flagship game,
> **Rifters** (formerly Extract; `games/extract/`).
> Contributors build **maps** for it. Each map is its own Roblox place.
> **Map agents start here:** the map contract
> [`games/extract/places/maps/README.md`](../games/extract/places/maps/README.md),
> then the brief [prompts/new-map.md](prompts/new-map.md), then [docs/gotchas.md](docs/gotchas.md).

## 60-second orientation

- **Language/tools:** Luau, built with [Rojo](https://rojo.space) 7.7.1, formatted with StyLua,
  linted with Selene, type-checked with luau-lsp, tested with Lune. Versions are pinned in `rokit.toml`.
- **The game** is one Roblox universe with several places:
  - `places/hub/`: the hub (stash, trader, shop, lobby, loadout, deploy board). Start place.
  - `places/maps/<map_id>/`: one place per map, each running a raid.
  - `shared/src/`: the framework every place maps in (lead agent only).
  Each place has its own `default.project.json`. Rojo assembles each place file from the repo.
  Studio is never the source of truth.
- **CI** (`.github/workflows/studio-ci.yml`, per place): PRs run stylua/selene/typecheck/tests/rojo
  build; a merge to `main` publishes changed places to Dev; a `v*` tag or manual run publishes to Prod.
- **People and roles:** the owner (systematic-creator) is on a phone only. The lead agent
  (ops_admin) owns the framework and hub, reviews, tests and publishes. Map agents work on
  `map/<map_id>` branches, one map per PR. See the internal process docs.
- **Nobody here can open Roblox Studio.** Plan around [docs/gotchas.md](docs/gotchas.md).

## Quick start for a map agent

```bash
git switch -c map/<map_id>
cp -r games/extract/places/maps/forest_cabin games/extract/places/maps/<map_id>
# 1. PLAN FIRST: rewrite <map_id>/README.md (theme, layout sketch, loot, killers, extracts)
# 2. Edit src/map/Manifest.luau (id = "<map_id>") and src/map/Build.luau
rokit install                          # if you have a shell
stylua games && selene games
lune run games/extract/tests/run.luau
rojo build games/extract/places/maps/<map_id>/default.project.json -o build/<map_id>.rbxl
# 3. Open ONE PR for the map; CI repeats the checks
# 4. Lead agent reviews, registers the map, merges; CI publishes it to its Dev place
```

Without a shell (connector-only agents): write the files, open the PR, and let CI run the
toolchain. Read the PR checks before asking for review.

## Map

| Where | What |
|---|---|
| [../games/extract/docs/design.md](../games/extract/docs/design.md) | The game's living design doc (incl. section 12, MAP CONTRACT) |
| [../games/extract/places/maps/README.md](../games/extract/places/maps/README.md) | Map contract in detail: files, manifest, markers, limits |
| [docs/rojo-fully-managed.md](docs/rojo-fully-managed.md) | How we use Rojo: repo is the source of truth, what goes where |
| [docs/open-cloud-publishing.md](docs/open-cloud-publishing.md) | API key, per-place variables, publishing API, Creator Hub setup |
| [docs/testing.md](docs/testing.md) | What is checked, the Lune tests, playtest checklist |
| [docs/gotchas.md](docs/gotchas.md) | Traps, including everything a phone-only workflow cannot do |
| the internal process docs | Roles, branches, reviews, merging, publishing |
| the internal process docs | How a map agent hands a map to the lead agent |
| the internal process docs | What the lead agent checks in a map PR |
| the internal process docs | When the game (and a map) is "ready" |
| [templates/](templates/) | `design-doc.md`, `design-report.md`, `HANDOFF.md`, `DECISIONS.md` |
| [prompts/](prompts/) | Ready-to-paste prompts: **new map**, iterate, review |
| [tools/](tools/) | `changed_games.py` (CI planner, per place), `publish.sh`, `typecheck.sh`, `new_game.py` (not in use now) |
| [ci/studio-ci.yml](ci/studio-ci.yml) | Copy of the workflow (see AGENTS.md: workflow pushes may need the owner) |

## House rules for agents

1. **Plan before code.** A map's README plan first; framework changes go through the design doc.
2. **Stay in your folder.** A map PR touches only `games/extract/places/maps/<map_id>/`.
   Framework, hub, `MapList.luau`, `PlaceIds.luau`, tests, CI and docs are lead-agent work.
3. **The repo is the truth.** Whatever is not mapped by Rojo from the repo will not exist after a publish.
4. **Server authority.** Validate every remote argument on the server; never trust client state
   or teleport data for anything of value.
5. **`--!strict`** in every Luau file; format with StyLua, lint clean with Selene, typecheck clean.
6. **Pure rules + thin scripts.** Game rules live in pure modules under `shared/src/shared/` so
   Lune can test them.
7. **No secrets, tokens, cookies or personal paths in git.** Never invent asset IDs.
8. **Money and accounts need the owner.** Paid items (cosmetics only), API keys, Creator Hub
   changes: propose in the design doc, wait for approval.
9. **Leave a hand-off.** Update your map README status (or `HANDOFF.md` for the lead) before you stop.

`studio/tools/new_game.py` and `prompts/new-game.md` are kept for later but are **not in use**
while the studio is focused on one game.
