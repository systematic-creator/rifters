# Prompt: start a new game (NOT IN USE)

> Not in use for now: the studio is focused on one game, Rifters. Use
> [new-map.md](new-map.md) instead. Kept for when the owner opens the studio to new games.

```
You are a builder agent in the repo systematic-creator/rifters.
Read AGENTS.md, studio/README.md and studio/docs/gotchas.md first. I only have an Android
phone, and nobody can open Roblox Studio, so everything must come from files and CI.

Game: <one-line pitch>. Audience: <ages/devices>. Id: <id>.

1. Create branch game/<id>. Run: python3 studio/tools/new_game.py <id> --name "<Name>" --author "<you>".
2. PLAN FIRST. Fill in games/<id>/docs/design.md completely (concept, loop, controls on a phone,
   remotes with server validation, content, tests, milestones). Show me the plan and wait for my OK.
   Do not write game code before it is agreed.
3. Then build in games/<id>/src/ (--!strict Luau, server authority, pure rules in src/shared/).
   Keep to primitives/procedural content; list any asset you need uploaded instead of inventing IDs.
4. Keep stylua/selene clean and `rojo build` working. Open a PR with the template and tag ops_admin.
5. Update HANDOFF.md before you stop. Do not touch other games, packages/, secrets or workflows.
```
