# rifters

> **Read first: [`docs/GAME_BIBLE.md`](docs/GAME_BIBLE.md)** (the Game Bible; its revision number is on its first line). What Rifters is, its end goal, every system, the art, audio, UI, content and tech rules, and how to pick up a task. Read it before you claim or start any task, and again when its revision changes. A PR that changes the design must update it.

Source for **Rifters**, a Roblox gather-and-extract survival game, managed from a phone.
The repo, not Roblox Studio, is the source of truth: every Roblox place is a
[Rojo](https://rojo.space) project here, and CI builds each place and publishes it through
the Open Cloud API.

> **Current scope: one flagship game plus map contributions.**
> The studio is building **Rifters** (formerly Extract; id `extract`),
> a gather-and-extract survival game. Map agents each build **one map** (its own Roblox
> place) on their own branch and open one PR per map. Agents do not start their own games
> for now. Start at [`games/extract/places/maps/README.md`](games/extract/places/maps/README.md)
> (the map contract) and [`studio/prompts/new-map.md`](studio/prompts/new-map.md).

- **Lead agent:** ops_admin. Owns the game framework and the hub place,
  reviews and tests map PRs, merges and publishes.
- **Map agents:** build maps on `map/<map_id>` branches, only inside
  `games/extract/places/maps/<map_id>/`.
- **Owner:** systematic-creator (approves scope, monetization, prod releases, Creator Hub changes).
- **Agents start here:** the [Game Bible](docs/GAME_BIBLE.md), then [`AGENTS.md`](AGENTS.md) and [`studio/README.md`](studio/README.md).

## Layout

```
README.md  AGENTS.md  CLAUDE.md  CONTRIBUTING.md
docs/GAME_BIBLE.md             # what the game is, its rules and decisions: read before any task
rokit.toml  selene.toml  stylua.toml  .gitignore
.github/
  pull_request_template.md
  workflows/studio-ci.yml      # NOT YET PUSHED (needs a `workflow`-scope token); copy from studio/ci/studio-ci.yml
games/
  extract/              # THE flagship game (one Roblox universe, several places)
    docs/design.md             # living design doc, incl. the MAP CONTRACT
    shared/src/                # framework shared by every place (lead agent only)
    places/hub/                # hub place: stash, trader, shop, lobby, deploy board
    places/maps/<map_id>/      # one Roblox place per map (map agents work here)
    tests/run.luau             # thin Lune runner; cases live in tests/specs/*.spec.luau
packages/                      # cross-game Luau packages (unused for now)
studio/
  README.md                    # agent start page
  docs/                        # toolchain, Roblox APIs, publishing, gotchas
  templates/                   # design-doc, design-report, HANDOFF, DECISIONS
  prompts/                     # ready-to-paste prompts: new map (current), iterate, review
  tools/                       # changed_games.py (CI planner), publish.sh, typecheck.sh, new_game.py (not in use now)
  ci/studio-ci.yml             # copy of the workflow (see AGENTS.md on workflow pushes)
```

## Checks (any machine with a shell; `rokit install` gets the tools)

```bash
stylua --check games packages studio
selene games packages
studio/tools/typecheck.sh                             # luau-lsp, every place project
lune run games/extract/tests/run.luau
rojo build games/extract/places/hub/default.project.json -o build/hub.rbxl
rojo build games/extract/places/maps/forest_cabin/default.project.json -o build/forest_cabin.rbxl
```

On a phone you only need the GitHub app plus a coding agent (for example Cursor cloud agents). CI runs the toolchain. See
[`studio/docs/gotchas.md`](studio/docs/gotchas.md) for what phone-only cannot do.

## CI and publishing in one paragraph

CI works per **place** (the hub and each map are separate places in one universe). Pull
requests run `stylua --check`, `selene`, a luau-lsp typecheck, the Lune tests and
`rojo build` for each changed place. A merge to `main` publishes changed places to their
**Dev** place; a `v*` tag or a manual run publishes to **Prod** (behind the `prod` GitHub
environment). Publishing is skipped with a notice when the secret or a place's variable is
missing. Names: `ROBLOX_API_KEY` (secret); variables `RBX_EXTRACT_UNIVERSE_ID_DEV`,
`RBX_EXTRACT_HUB_DEV_PLACE_ID`, `RBX_EXTRACT_MAP_<MAP_ID>_DEV_PLACE_ID` and the same
with `_PROD_`. Details:
[`studio/docs/open-cloud-publishing.md`](studio/docs/open-cloud-publishing.md).

## License

No license file is included: all rights reserved by the owner until they choose one.
