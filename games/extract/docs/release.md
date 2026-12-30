# Rifters release checklist

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D274 Update cadence.** Planned updates ship **every two weeks**. *Lead interpretation, pending owner change:* four weeks is the fallback if quality slips.

Dev and Prod are separate targets. Test the exact candidate in the private Dev universe.
Only the lead publishes to Prod, after the owner approves the candidate commit and release notes.
For variable names, experience setup and place mapping, see
[Open Cloud publishing](../../../studio/docs/open-cloud-publishing.md).

## 1. Prepare the candidate

- [ ] Record the candidate commit and review the definition of done (the internal process docs).
- [ ] Record the CI run for this commit. Report checks that actually ran and their results.
- [ ] Deploy the candidate to Dev. On a phone, verify the hub, every raid map, teleport back to the hub,
      and the stash round trip. Record the device, the checks performed, and any place or flow not tested.
- [ ] List player-facing changes and known issues. Make gaps in phone testing explicit.
- [ ] Record the **last good Prod tag** and its publish run. For the first release, write
      `none — first Prod release` and agree on a contingency with the owner before publishing.

## 2. Check Prod readiness and publish

**Blocked on OT-084 / lead** until the separate Prod universe, its hub and map place IDs,
the `prod` environment's place variables and publishing access, and runtime routing to Prod
places are configured and verified. Candidate checks and Dev playtesting can proceed in the meantime.
A skipped upload is not a release, even if the workflow is green.

- [ ] Match the Prod hub and every map against the place list from
      `python3 studio/tools/changed_games.py --all`. Verify the build will route to those Prod places.
- [ ] Get owner approval for the candidate commit. The lead alone creates an immutable
      `vMAJOR.MINOR.PATCH` tag (for example `v0.3.0`) on that commit. Increment MAJOR for
      breaking changes, MINOR for features, or PATCH for fixes.
- [ ] The `v*` trigger runs the Prod publish for every place using its Prod place ID.
      Check each place's upload result individually for success, not just the overall run.
      Record any skipped or failed upload and do not announce a complete release.
- [ ] Record new place revisions if the publish output provides them. Verify the live hub
      and the hub → raid → hub route, and record what actually ran before announcing the release.

## 3. Release notes

- **Release tag and commit:** tag URL and commit SHA
- **Prod publish:** CI run URL
- **Last good Prod tag:** tag and prior publish link, or first-release contingency
- **Changes:** short player-facing summary
- **Places:** hub and each raid map, publish outcome, and revision if known
- **Known issues and untested flows:** include anything not tested on a phone and why
- **Live verification:** what was checked after publishing, and what was not checked

## Rollback

A Prod publish replaces a whole place. If a release is bad or only partially published, the lead
uses the recorded **last good Prod tag**, checks out that exact commit, and rebuilds and republishes
the complete set to the **Prod** place IDs. Re-running the approved Prod workflow for the last good
tag also works when that run still targets the right Prod places. Do not move the existing tag or
publish the rollback to Dev. Confirm each Prod upload and smoke-test hub → raid → hub. Record the
rollback run, restored revisions if available, and remaining issues. Republishing code does not
undo data writes or migrations; handle any save-data recovery separately.

**Premium data (rev 50):** before any Robux sale is enabled, every rollback target must
preserve premium purchases and receipts. Never roll back to a build that would drop them.
Disable sales during a rollback and keep them off until the owner approves turning them on.
