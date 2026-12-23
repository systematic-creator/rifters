# packages/

Cross-game Luau code and Wally packages. **Empty for now.** Rifters' shared framework
lives with the game in `games/extract/shared/` (mapped into the hub and every map place),
because only one game exists. If a second game ever needs it, the lead agent moves the
reusable parts here.

Rules:

- Adding or changing a package is a lead-agent decision; record it in the consuming game's `docs/DECISIONS.md`.
- A change here makes CI rebuild every place of every game.
- Keep packages pure Luau, `--!strict`, with no game-specific assumptions and no secrets.
- A place opts in by mapping the folder in its `default.project.json`, e.g.
  `"Packages": { "$path": "../../../../packages" }` under `ReplicatedStorage` for the hub
  (paths are relative to the project file; a map is one level deeper).
- Third-party dependencies are declared in a game's `wally.toml`, not committed (Wally's `Packages/` is git-ignored).
