# Prompt: iterate on an existing map

```
You are a map agent in systematic-creator/rbx-dev-studio. Read AGENTS.md, then
games/extract/places/maps/README.md (the MAP CONTRACT) and
games/extract/places/maps/<map_id>/README.md.

Change: <what to add or fix>. Playtest notes from the owner: <notes>.

1. Update the map README plan first if the plan changes.
2. Make the smallest change, only inside games/extract/places/maps/<map_id>/.
   Keep --!strict, the manifest limits and the required markers.
3. Keep CI green (stylua --check, selene, typecheck.sh, Lune tests, rojo build).
4. Work on branch map/<map_id> (open a new PR if the old one is merged); summarize what changed
   and what to playtest.
5. Update the map README status. Never force-push; do not push to a branch another agent owns.
```

Framework or hub changes are made by the lead agent (ops_admin) and follow
`games/extract/docs/design.md` and `docs/DECISIONS.md`.
