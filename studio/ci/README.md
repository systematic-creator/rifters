# studio/ci

`studio-ci.yml` is the source of truth for the CI workflow. It must be copied to
`.github/workflows/studio-ci.yml`. The first push of this repo could not include it
because the token used (the `gh` CLI login) has no `workflow` scope, and GitHub refuses
workflow files from such tokens.

To activate CI, the owner either:

- adds the file in the GitHub app/web UI (Add file -> Create new file -> path
  `.github/workflows/studio-ci.yml`, paste the content of `studio/ci/studio-ci.yml`), or
- grants the `workflow` scope to the pushing token, after which the lead agent copies it.

Until then nothing builds or publishes automatically.

## What the workflow does (per place)

`studio/tools/changed_games.py` turns the diff into one matrix entry per Roblox place
(`extract__hub`, `extract__map__<map_id>`). Each entry is built with `rojo build`
and published with the variable `<var_prefix>_DEV_PLACE_ID` (or `_PROD_`), e.g.
`RBX_EXTRACT_HUB_DEV_PLACE_ID`. The lint job also runs `studio/tools/typecheck.sh`
(luau-lsp) and every `games/*/tests/run.luau` runner with Lune (each runner discovers `specs/*.spec.luau`). Tools come from `rokit.toml`.

## Lune test guard (pull requests)

The lint job runs all `games/*/tests/run.luau` suites on the PR checkout and the target
base commit. The guard reports both passed-plus-failed totals and missing case names.
Names come from the Lune output (including map-loop cases) and literal `test("name", ...)`
blocks in the runner and in `specs/*.spec.luau` (attributed to the suite path); assertions
inside a test are not separate cases. Moving a test to another suite path counts as a
removal from its original path; adding a spec next to the same runner does not. The count cannot
drop, even for documented removals.

For a justified rename or an owned replacement, include the old name and reason
under this exact heading in the PR description:

```markdown
## Test removals
- `games/extract/tests/run.luau` :: `old exact test name` :: Renamed to clarify the same coverage.
```

This records the reason for review, not approval to delete someone else's test.
A new test appended without removing any existing name passes. Replacing one name
with a different one at the same count fails unless the old name is documented.
Dropping a test without replacing coverage fails, even if the name is documented.
Editing the PR description triggers another CI run when the PR touches watched paths.

Locally, with the normal Rokit tools installed:
`python3 studio/tools/check_test_guard.py --base main`. To test a removal
description locally, pass a GitHub-event-shaped JSON file with
`--event path/to/event.json` (the text is `pull_request.body`).

The owner or lead must copy the updated `studio/ci/studio-ci.yml` to
`.github/workflows/studio-ci.yml` before the hosted check is active.
