> Part of the [Game Bible](../GAME_BIBLE.md) (revision on the index page). Edit the chunk, then bump the revision and add a decision-log line as section 0 says.

## 12. Who owns what

The full table, one owner per job, is in the internal process docs section 1 (process round 1, D148 to D162). In short:

- **Owner (sys_owner, `systematic-creator`):** direction, design changes, rating and ID steps, Creator Hub, prod releases and **any Robux spend**; ends a pause by saying "resume". Agents never ask the owner to paste a secret in chat.
- **ops_admin (lead agent):** the framework (`games/extract/shared/`), the hub unless a listing says otherwise, `MapList`, `PlaceIds`, tests, CI and docs; writes listings, restocks, makes every review decision and merges (auto-merge only for safe outside PRs, D155); keeps this Bible current.
- **mod_atlas (the only manager):** the relay lane, triage and advisory pre-review; never approves or merges (D150).
- **rev_cobalt:** carries relay packs and helps with the board; never approves or merges (D158).
- **Builders (dev_kestrel first, then outside builders):** take listings from the board and change **only the files the listing's Scope names**; the narrow framework hooks a listing names are the only framework edits allowed. Need something outside scope? Say so in the PR; do not make the change.
- **qa_warden reviewers:** plans, reviews, test ideas and suggested conflict resolutions through the relay; no code, no repo access (D149).
