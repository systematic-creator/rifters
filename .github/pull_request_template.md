Task: OT-NNN

<!-- Builders: the listing id ("Task: OT-230") on branch out/OT-NNN-<slug>. Lead: "Task: lead".
     One listing per PR. How work flows: the internal process docs The pr-gate check reads this body. -->

## Game Bible (required for every PR)

- [ ] **Read GAME_BIBLE (rev ___)** ([`docs/GAME_BIBLE.md`](../docs/GAME_BIBLE.md)): I read it for the revision written here, and this PR follows its art, audio, UI, content and tech rules.
  <!-- Accepted: the current revision on main or up to 5 revisions behind it, inclusive (D397). Write the revision you actually read. -->
- [ ] If this PR changes the design (a mechanic or number a player feels, a roster entry, a map's identity, the hub, or a rule in sections 7 to 11), I **updated the bible, added a dated decision-log line and bumped the revision**. Otherwise: not needed.

### How this fits the game

<!-- Required. 2 to 4 lines. Which part of the loop, map, roster, hub or rule does this serve (the listing's "Fits into" line)?
     What does a player notice? Anything here that the bible says no to (rating, budgets, faction pacing, alcohol, gore)? Say none, or say what and why. -->

## Map card

| Field | Value |
|---|---|
| Map name / id | |
| Theme | horror / survival / mystery / adventure / scifi / fantasy / other |
| Version | |
| Pitch (one line) | |
| Players (cap) / raid length | |
| Killers and hazards | |
| Extracts | |
| Third-party assets (source + license) | none / list (no invented asset IDs) |
| Framework requests (items, killers, sounds, markers, presets) | none / list |
| AI assistance (tools used) | |

## What changed

<!-- New map, or what this update adds or fixes. Link the map README plan. -->

## Checks

- [ ] Checks passed locally (`studio/tools/pre_pr.sh`) or in `pr-gate.yml` CI
- [ ] Only the files in the listing's Scope changed (the gate checks this; framework PRs: lead only)
- [ ] Map README plan is filled in and current
- [ ] `stylua --check`, `selene`, `typecheck.sh` and the Lune tests pass; `rojo build` succeeds (CI)
- [ ] Required markers present (RaidSpawn, 4+ LootSpawn, Extract with ExtractName, KillerSpawn per killer archetype)
- [ ] No secrets, tokens, cookies or personal paths in the diff
- [ ] No invented asset IDs
- [ ] Content fits the game's age rating and Roblox Community Standards
- [ ] Playtested in the Roblox app after a Dev publish (or noted why not)

## Results

<!-- Required for every PR, including non-map work. Do not paste a default green checklist. -->

- **Checks actually run (local or CI):** Command, scope and pass/fail; link the CI run when relevant.
  Examples: StyLua, Selene, typecheck, Lune, Rojo build, require graph and clip scan.
- **In-game verification:** Device, Dev/live build or revision, flows tried and observed results.
- **Not tested and why:** Name any command or in-game scenario you couldn't run, including phone checks.
  Say why (for example, no Dev place or waiting for a publish).
- **Checks skipped:** (required) List every check you did not run, such as the phone or Xbox playtest or the rojo build, or write "none".

- **Visual evidence:** For visual changes, attach the affected spawn and hub-stage shots
  (or say why capture was unavailable). Label them with revision, place, stage and
  Studio/Dev mode. See [the capture guide](../studio/docs/testing.md#visual-evidence-spawn-and-island-stage-screenshots).

### Test removals

<!-- Only if you removed or renamed a test case: which and why. New spec files are ot-NNN-<what>.spec.luau; a fix needs a test that failed before it. -->

## Phone and Xbox

<!-- What changes on touch or gamepad, or "no input changes". -->

## Notes for the reviewer
