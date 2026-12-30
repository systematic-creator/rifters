> Part of the [Game Bible](../GAME_BIBLE.md) (revision on the index page). Edit the chunk, then bump the revision and add a decision-log line as section 0 says.

## 8. Audio direction

**Rule: a sound must match the event it plays for.** A player should be able to guess what happened with their eyes closed. The owner's playtest (t62u) said the sounds do not accurately portray what is happening; OT-127 audits and fixes that and is the reference list of what "wrong" looks like.

- **One event, one honest sound.** Do not reuse a sound across unrelated events: a player's swing must not sound like a boss's attack, a door creak must not be a blink tell, picking up loot must not sound like a zipper, an extract tick must not be a sci-fi radio beep on a western map, a weapon family (blade, blunt, small) should not all swing the same, a floating wisp should not have footsteps, and **players need footsteps**.
- **Per-character identity:** each boss has its own chase sound, footsteps and attack sound; each mob family its own idle, alert, attack and hurt/death sounds. Prefer **silence to a wrong sound** (a slot set to `nil`).
- **Tone (13+ Moderate):** unsettling, not gruesome. No screams of pain, no gore stingers, **no alcohol-themed sounds**.
- **Positional, capped and local:** mob sounds are positional and capped (12). UI, chase stinger, extract ticks and the container rummage play only for the player concerned. Footsteps and effects must not drown bosses.
- **Where sounds live:** every sound is a named entry in `shared/src/shared/Sounds.luau`; code refers to names, **never raw ids**. **Never invent an id.** A sound with no verified id stays `nil` (silent) with a TODO. Sources: free Roblox-licensed Pro Sound Effects (verified by `studio/tools/verify_audio.py`), or original CC0 procedural sounds from `studio/tools/gen_sfx.py` uploaded through `studio/tools/upload_sfx.py` (files in `games/extract/art/sfx/`, notes in `docs/audio-assets.md`). Uploads go to moderation first; wire the id only when approved.
- Plan and mapping: `docs/audio-plan.md` (its first sections pre-date many added sounds; the code table in `Sounds.luau` is authoritative).

**Owner decisions, rev 51 (2026-12-29).** These win over older text above. Full text: `games/extract/docs/DECISIONS.md`; open conflicts: [research 24](../research/24-owner-decisions-consistency-check.md).

- **D277 Audio sources.** Allowed audio is **Pro Sound Effects plus original sounds**, widening D13.
- **D281 Music later.** Music comes **after warning, chase and ambient sounds**.
