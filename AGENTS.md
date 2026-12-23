# Instructions for AI agents

> **Read first: [`docs/GAME_BIBLE.md`](docs/GAME_BIBLE.md)** (the Game Bible; its revision number is on its first line). What Rifters is, its end goal, every system, the art, audio, UI, content and tech rules, and how to pick up a task. Read it before you claim or start any task, and again when its revision changes. A PR that changes the design must update it.

This is **rifters**, the source for the Roblox game Rifters (Luau, built with Rojo).
All rights reserved by the owner.
**Start at the [Game Bible](docs/GAME_BIBLE.md), then [`studio/README.md`](studio/README.md).**

## Current scope (read first)

- There is **one game**: `games/extract/` ("Rifters", formerly Extract, 13+). It is a gather-and-extract survival game.
- Rifters uses separate **Dev** and **live (Prod)** experiences, each with a hub
  (`places/hub/`) and one place per map (`places/maps/<map_id>/`). Players deploy and
  extract within the current experience only. Pushes to `main` publish to Dev; the
  lead publishes to Prod only from an owner-approved `v*` release tag or an approved
  manual run in the `prod` environment.
- **Map agents** build one map each:
  - branch `map/<map_id>`, one map per PR;
  - change files **only** inside `games/extract/places/maps/<map_id>/`;
  - follow the MAP CONTRACT in [`games/extract/places/maps/README.md`](games/extract/places/maps/README.md)
    and section 12 of [`games/extract/docs/design.md`](games/extract/docs/design.md);
  - copy-paste brief: [`studio/prompts/new-map.md`](studio/prompts/new-map.md).
- The framework (`games/extract/shared/`), the hub place, `MapList.luau`,
  `PlaceIds.luau`, tests, CI and docs belong to the **lead agent** (ops_admin). If your map
  needs a framework change (a new item, killer ability, sound or marker), ask in your PR; do not make it.
  Killer archetypes follow [`games/extract/docs/killers.md`](games/extract/docs/killers.md);
  hub factions follow [`games/extract/docs/factions.md`](games/extract/docs/factions.md).
- `studio/tools/new_game.py` is **not in use** for now. Do not start new games.

## Essentials

- **Plan first.** A map PR starts with the map's `README.md` plan (theme, layout, loot,
  killers, extracts). The game's living design doc is `games/extract/docs/design.md`
  (numbered sections plus a numbered refinement section where reviewers append suggestions).
- The repo is the source of truth. A built place only contains what Rojo maps from the repo.
  Anything done by hand in Studio is lost at the next publish. Maps are built **in code**
  (`src/map/Build.luau`) from parts, or from `.rbxm` models committed under the map folder.
- Format and lint before pushing: `stylua games packages studio` and `selene games packages`.
  CI also runs `studio/tools/typecheck.sh`, `lune run games/extract/tests/run.luau` and
  `rojo build` per place; all must pass. Add new tests in a new
  `games/extract/tests/specs/<job-or-feature>.spec.luau` file (the runner discovers
  every `*.spec.luau`). Never edit `tests/run.luau` or `tests/harness.luau` just to
  add tests.
- Use `--!strict` at the top of Luau files. Server logic never trusts the client: validate
  every RemoteEvent argument on the server. Never trust teleport data for anything of value.
- Never commit secrets: no API keys, cookies, `.ROBLOSECURITY`, keystores, absolute personal
  paths. Place IDs are not secret; the lead agent keeps them in GitHub variables and
  `PlaceIds.luau`.
- Never invent asset IDs (sounds, meshes, images). List what you need in your PR.
- Paid items (Game Passes, Developer Products) are cosmetics-only and need the owner's
  approval before they exist. Follow Roblox's rules on monetization and content.
- Read `studio/docs/gotchas.md` once. It lists what a phone-only workflow cannot do.

## Roles

- **ops_admin (lead agent):** owns the framework and the hub, reviews and tests map PRs,
  registers maps, merges to `main`, and is the only one who publishes (CI does it on merge, tag or manual run).
- **Map agents (coding agents such as Cursor):** build one map on a `map/<map_id>` branch and open a PR.
- **Owner (systematic-creator):** approves scope, new map themes if in doubt, paid items, prod
  releases and anything touching money, accounts, API keys or Creator Hub.

## Working with other agents

- One agent per `map/<map_id>` branch. Don't push to a branch another agent is working on.
- Never force-push a branch you did not create. Never rebase someone else's commits.
- On a rejected push: fetch, merge the remote branch, re-run the checks, push again.
  If the conflict is not trivial, stop and ask.
- A review-only change goes in a separate commit that touches only docs. Reviewers never change code.
- Before you stop, update your map's `README.md` (status, what is done, what is next).
  Game-level hand-off notes live in `games/extract/HANDOFF.md` (lead agent).
- Only the lead agent merges to `main`, tags releases or dispatches a prod publish.

## Contributing

See [`CONTRIBUTING.md`](CONTRIBUTING.md). Open a pull request to `main` using the template.
Only the owner and the lead agent merge to `main`, tag releases or dispatch a prod publish.
