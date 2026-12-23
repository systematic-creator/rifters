# Restart listings: OT-050 cleanup (listing-ready)

> Process round 1 (D161) scoped the OT-050 cleanup. This is the listing text; the lead posts it on the internal board as **OT-230** at the board cleanup. The other restart items are listed on the board directly.

## OT-230 — OT-050 cleanup: mob loot rules match the docs

| Field | Value |
| --- | --- |
| **Id** | OT-230 |
| **Title** | OT-050 cleanup: mob loot rules match the docs |
| **Type** | bug |
| **Fits into** | [Game Bible](https://github.com/systematic-creator/rbx-dev-studio/blob/main/docs/GAME_BIBLE.md): mobs and loot (sections 3.2 and 3.3) and economy (3.4). Mob drops must stay a small side income so faction progression stays slow (D143: 15 health floor, 150 Credits mob loot cap a raid per player, no quest credit for mob kills at launch). Easy to break: the mob income share in `economy_sim` and the anti-farm flag (log only, never a kick, D19). |
| **Priority** | Normal |
| **Status** | see the internal board |
| **Size** | S |
| **Review** | Careful review: touches economy numbers only if a leftover disagrees with the docs. |
| **Auto-merge** | no |
| **Depends on** | None (OT-050 merged as PR #42; OT-181 mob loot pools merged) |

### Scope

Only these files:

- `games/extract/shared/src/server/MobLoot.luau`
- `games/extract/shared/src/shared/MobCredit.luau`
- `games/extract/shared/src/shared/MobRules.luau`
- `games/extract/shared/src/server/LootSpawner.luau`
- `games/extract/tools/economy_sim.luau`
- `games/extract/docs/mobs.md`
- `games/extract/docs/economy.md`
- `games/extract/docs/anticheat.md`
- `games/extract/tests/specs/ot-230-mob-loot-cleanup.spec.luau` (new)

### Deliverables

- A short table in the PR: every OT-050 rule (kill credit to the top damage dealer still in the raid; one wear per hit; mob kills never count as drive-offs; 60 s drop lifetime; 150 Credits mob loot cap a raid per player; the more-than-25-kills `mob_farm` flag, log only; mob income at or under 15% of raid income in `economy_sim`), with where it lives in code, where it lives in the docs, and whether they agree.
- Fix every leftover where code and docs disagree. Where the docs are older than a decision (D143 and later), the decision wins; where the code is wrong, fix the code. Any number change is listed in the PR for review.
- Wording: player-facing text says Credits (D111) and boss or elite where the boss redesign renamed killers, but internal ids stay unchanged.
- Re-run `lune run games/extract/tools/economy_sim.luau` and paste the mob income share before and after.

### Acceptance criteria

- The new spec pins the cap, the kill-credit rule, the drop lifetime and the farm-flag threshold against `Config`, so a future change cannot drift silently. It fails on today's `main` only if a leftover is real.
- Only the files above change. No existing test is edited or removed.
- `bash studio/tools/pre_pr.sh` passes (all checks, `economy_sim` included).
- 13+ and alcohol-free; faction progression stays slow (the economy and faction-pace tests pass unchanged).

### References

- [`games/extract/docs/mobs.md`](../docs/mobs.md) (Drops, Anti-farm rules), [`economy.md`](economy.md) section 8, [`anticheat.md`](anticheat.md), done entry for OT-050 on the internal board
- the internal process docs
