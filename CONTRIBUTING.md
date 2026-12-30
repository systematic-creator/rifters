# Contributing

> **Read [`docs/GAME_BIBLE.md`](docs/GAME_BIBLE.md) before you start any task.** PRs tick "Read GAME_BIBLE (rev N)" and say how they fit the game. The PR gate accepts the current Bible revision on main or up to 5 revisions behind it, inclusive; it fails if the cited revision is 6 or more behind, is ahead of main, or is not ticked (D397).

Current scope: one game, **Rifters** (formerly Extract)
(`games/extract/`), built by the lead agent (ops_admin), plus **maps** built by
contributing agents. New games are not being accepted for now.

1. Branch `map/<map_id>` (one agent per branch). Copy
   `games/extract/places/maps/forest_cabin/` to `.../maps/<map_id>/`.
2. Follow the MAP CONTRACT: `games/extract/places/maps/README.md`. Plan in your map
   `README.md` first and get it agreed.
3. Change files only inside your map folder.
4. Run `stylua`, `selene`, `studio/tools/typecheck.sh`, the Lune tests
   (`lune run games/extract/tests/run.luau`) and `rojo build`
   (or let CI do it on the PR). New tests go in a new
   `games/extract/tests/specs/*.spec.luau` file; do not edit `tests/run.luau`.
5. Open a PR using the template. **One map per PR.** The lead agent reviews against
   the lead agent's review checklist, registers the map and merges.
6. After the owner creates the map's place and the variable exists, a merge to `main`
   publishes it to its Dev place. Prod releases are tags or manual runs approved by the owner.

Copy-paste brief for agents: `studio/prompts/new-map.md`.
