# 31 — Dungeon Rifts: progression and economy fit

**Target file:** `docs/research/31-dungeon-progression-and-economy.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

## Summary

Let Dungeon Rifts level the same character at a lower rate per minute than a successful extraction raid. Pay a small fixed amount of Credits and common materials, no FP and no Legendary gear, and preserve equipped gear on failure. Unlock the mode after the player's first successful extraction. Run the existing economy simulation with dungeon scenarios before approving any values. Current economy rules remain until sys_owner signs off on changes (D396).

## 1. Basis

Rifters main `1feef6d`, Game Bible rev 67 [1, 2, 3]. A steady successful raid gives about 1,280 character XP and about 27 direct material components [3]. The simulator assumes 10 minutes for that raid and 2 minutes in the hub afterwards [4]. Research 29 proposes a dungeon of about 7 to 8 minutes; with 2 minutes in the hub, this report uses 10 minutes per dungeon cycle and 12 per raid cycle.

## 2. Side modes in extraction games

**Escape from Tarkov.** Current guides describe PvE as a separate character with its own stash and progress [5]. This prevents safer PvE play from directly supplying the PvP character, but players must maintain separate progress. Tarkov also has offline practice; one guide reports that practice keeps neither loot nor experience [6]. Rifters wants one shared character (D395), so separating profiles would not meet the goal, and paying nothing would not make a useful side progression loop.

**Hunt: Showdown.** Soul Survivor is a faster solo mode in which players start with basic equipment and find better items during the match. Only the winner keeps that hunter, with its equipment, traits and experience, for use in other modes [7]. This creates a limited transfer back into the main game. The mode is still competitive PvP, unlike Rifters' co-op PvE (D187).

**Dark and Darker.** Its Arena sets two teams against each other. A community wiki describes winners keeping looted items, and notes that under conditions where losing did not remove gear, Arena could be an easy but inefficient way to make money [8]. The page itself warns that some details may be outdated. This is the clearest warning for a no-loss mode: even an inefficient safe reward needs a defined limit.

**ARC Raiders.** The Ceasefire map condition provides a rotating PvE opportunity. IGN reports reduced loot value there: for example, a container that would yield an Epic item instead gives two Rare items [9]. This is close to the recommendation here: lower risk comes with lower-value rewards, while the player can still gather useful supplies.

## 3. Proposed rewards

All dungeon values below are proposals for a tier 1 dungeon. Each participating player receives their own reward; nobody can take another player's reward.

| Reward | Successful dungeon | Failure, quit or disconnect |
|---|---|---|
| Character XP | 640 | 128 for each completed stage, up to 256 for the two stages before the final encounter |
| Combat, Stealth and Salvaging XP | Half the normal award for the same eligible action, with a total cap of 150 skill XP per player per run across these skills | Half the normal award for eligible actions already completed, within the same cap |
| Credits | 200 | 0 |
| Materials | 10 common units: 5 Scrap Metal and 5 Lumber in the first version | 0 |
| Gear | None in the first version | None |
| FP | 0 | 0 |
| Cosmetics | One cosmetic title after the first clear of each Realm | 0 |

The two floor 2 routes proposed in research 29 lead to the same completion reward. Let the quieter side room and its container allow the player to choose a different split of the same 10 materials, such as 6 Scrap Metal and 4 Lumber. This keeps either route equal in material quantity.

Do not award named Legendaries, which stay with region bosses, or other Legendary gear. Do not apply the container or elite Legendary roll to dungeon rewards. Keep raid Rift Challenges as a separate Legendary source under existing rules [3]. If gear is added later, limit it to bound Common or Uncommon gear and simulate it first.

Dungeon materials may be used for crafting or sold under normal rules. Count their sale value when comparing modes. At 6 Credits for Lumber and 8 for Scrap Metal, the listed base values of five of each total 70 Credits [11]; actual sales reflect D386 and seller rules. As a conservative illustration, adding the full 70 to 200 Credits gives 270.

**Comparison per minute**

| Measure | Successful steady raid | Successful dungeon | Dungeon as share of raid |
|---|---:|---:|---:|
| Cycle time including hub | 12 min | 10 min | — |
| Character XP | 1,280; 106.67/min | 640; 64/min | 60.0% |
| Materials | About 27; 2.25/min | 10; 1/min | 44.4% |
| Credits per minute | 947 / 12 = 78.92 | 200 / 10 = 20 | 25.3% |
| Credits including full material base value | Not calculated | 270 / 10 = 27 | 34.2% of historical raid Credits |

The 947 Credits per raid comes from the documented steady-player simulation in `games/extract/docs/economy.md` [10]. That document contains older results, so the Credit comparison is indicative only. The XP comparison also assumes a successful raid; failed raids give no character XP. A dungeon is therefore more predictable as well as less rewarding, which is part of its appeal.

Apply existing XP taper and prestige bonuses consistently, and include those bonuses in the simulation. Premium boosters currently count down only during active raids (D181); leave them paused in dungeons and do not apply them there in the first version. Do not treat dungeon completion as an extraction for Personal Realm rewards.

## 4. Loss and failure

- **Death:** regular enemies can still kill players (D384). The player keeps brought-in gear and items. Consumables already used remain used. In co-op, a defeated player waits for the squad or returns to the hub; do not allow repeated re-entry into the same run. If every player dies, the run fails.
- **Voluntary quit:** show a confirmation that lists the partial XP retained. Settle that player's run as a failure and return them to the hub.
- **Disconnect:** allow a proposed 60-second reconnect to the same active run. If the player returns, continue without resetting encounters. If time expires or the run ends, settle the failure. Keep gear in either case.
- **Server crash:** restore brought-in items and settle only checkpointed partial XP. Do not duplicate rewards.
- **Success:** grant completion rewards once when the final encounter ends. Leaving through the exit afterwards does not change the reward.

Treat a raid and a dungeon as mutually exclusive server states. Lock the loadout at dungeon entry so items cannot be moved into a dungeon from outside or transferred to squadmates. Disable player item transfers inside dungeons. Do not allow dungeon rewards to count as extracted raid loot, feed raid XP, or generate extraction bonuses.

Use the existing wear rules for actions taken during the dungeon, with no additional loss on death, and state the dungeon loss rule at entry.

Prevent farming by recording a unique run ID and committing each player's settlement once with their profile. Credit each enemy or objective once. Do not respawn cleared dungeon enemies. Require participation in a completed encounter before paying co-op rewards, so an idle player cannot simply be carried. Limit rewards to a proposed three full-reward dungeon clears per UTC day; further clears give half character XP and half skill XP, and no Credits or materials. Failed runs that complete no encounter give nothing. Failed runs that awarded character XP also count toward the three, and subsequent runs use reduced rewards. Show this limit before entry and use the UTC reset shared with daily rewards (D392).

## 5. Economy simulation plan

Run the unchanged baseline first from the repository root:

- `lune run games/extract/tools/economy_sim.luau`
- Then run the same command with `--full` for the 1,000-player legacy pooled cohort.

The current simulator is deterministic and seeded. Its default is 300 players per cautious, steady and greedy archetype over 30 days, with 60-minute daily sessions [4]. The current contract model uses faction quest rotation as a stand-in for the contract board, and no dedicated daily-login or Codex reward model was found in this reading [4]. Prepare a separate approved change to include those current rewards. Later implementation work should add dungeon scenarios without changing the baseline output when those scenarios are disabled.

**Scenarios**

1. Baseline: raids only, using all approved current systems.
2. Mixed: replace two raids in a day with dungeons, keeping total play time equal.
3. Dungeon-only: the player spends the whole session in dungeons.
4. Added time: baseline raids plus one dungeon, representing extra play.
5. Failure-heavy: frequent dungeon deaths, disconnects and retries.
6. Co-op: four players receive individual dungeon rewards.
7. Higher tiers and boosted play: include existing XP, resource and prestige bonuses.
8. Limit sensitivity: compare no daily limit, three full clears and a lower limit.

**Include these sources and sinks together:** raids and raid losses; dungeon rewards; the hub contract board with 10 listings refreshing about every 6 hours (D385); daily consecutive-login rewards (D392), whose 7-day cycle gives 12 common materials, 190 Credits and a title, tested with both perfect and interrupted streaks; Codex milestone rewards of titles and 50 to 150 Credits, which are exempt from caps and paid once (D391); crafting, repairs, enhancement and Personal Realm costs; sales and generator output. Apply D386's 5% lower sales income and 10% higher gear crafting costs.

**Measure:** Credits, materials and gear created and destroyed by source; XP and skill XP by source; FP; days to level 15, 50 and Prestige; days to Personal Realm Phase 1; Legendary counts; storage overflow; and the share of time spent in each mode. Extend the run to 90 days as well as 30 to see longer progression and one-time milestones.

**Proposed acceptance checks:**

- Dungeon XP, material units and sale-inclusive value per minute each remain below successful raid values in the same tier.
- Dungeon-only play cannot obtain named or other Legendary gear.
- No scenario produces duplicate rewards, negative balances or a profitable exchange loop.
- Dungeons produce no FP and do not unlock raid regions.
- For equal-time mixed play, review any increase above 10% in total Credits or materials per day. This threshold is a proposal for review, not an existing cap.

Record the simulator commit, seed and assumptions with each result.

## 6. Boundaries

- **Unlock:** after one successful extraction, so every player learns the core loop first. Each Realm's dungeon uses that Realm's existing access rules. All squad members need access before parties ship (D291).
- **Contracts:** existing hub contracts and main, side and hidden quests do not progress in dungeons at first. Later, the contract board could offer a clearly labelled optional dungeon contract within the same three payouts per day and other existing limits (spec 8 §6).
- **Character XP:** treat dungeon character XP as its own category, subject to owner approval. Research 08 limits other non-raid XP to 25% of weekly raid XP. Applying that limit to dungeons would give a dungeon-only player no dungeon XP and defeat the purpose of the side loop. With the proposed daily reduction, six successful dungeons in an hour give 3 × 640 + 3 × 320 = 2,880 XP.
- **Codex:** count bestiary encounters under existing rules. Award dungeon lore only on successful completion.
- **Extraction-only progress:** dungeon completion never counts as extraction, never unlocks a raid region, and never completes a Convergence requirement.
- **Main loop:** the hub's raid entrance remains the prominent extraction entry. Place dungeon entry beside it or within the same portal menu without hiding raids.
- **Daily rewards:** do not add a second login reward for dungeons.
- Build only after system builds for specs 5 to 11 merge (D395).

## 7. Conflicts found

- Spec 4 §3 pays character XP only on successful extraction. Awarding dungeon XP requires an explicit new XP source and readout category.
- Spec 4 §3 and research 08 limit non-raid XP to 25% of weekly raid XP. This report proposes a separate dungeon XP category; the owner must approve that exception.
- D395's no-loss direction differs from raid loss rules in spec 6. Show the difference before entry.
- Research 29 reuses an existing boss for the final dungeon encounter. That boss must use a dungeon-specific reward rule so it does not generate the normal region-boss Legendary roll.
- Spec 5 allows Legendary drops from eligible containers and elites. Dungeon containers must explicitly exclude those rolls if this proposal is adopted.
- D396 may revise the economy. Recalculate these rewards after any approved redesign.
- The economy document's recorded Credit figures may predate current approved changes. Refresh the baseline before comparing.

## 8. Recommendations

| Priority | Recommendation |
|---|---|
| 1 | Adopt lower, predictable dungeon rewards with no FP or Legendary gear. |
| 2 | Preserve brought-in gear on failure and settle every run once on the server. |
| 3 | Unlock after the first successful extraction. |
| 4 | Exclude existing raid contracts and region-unlocking quests from dungeons. |
| 5 | Simulate all reward sources together before sign-off. |

## 9. Open questions for the owner

1. **Gear loss:** A (recommended): no loss of brought-in gear. B: lose durability only. C: lose a portion of dungeon rewards only. D: use normal raid loss rules.
2. **Repeat rewards:** A (recommended): three full clears per UTC day, then reduced XP only. B: no daily limit, with the lower rewards above. C: three clears per day and no further rewards. D: a weekly limit shared with other side activities.
3. **Unlock:** A (recommended): after the first successful extraction. B: at character level 5. C: immediately after the tutorial. D: after completing the first region's main questline.

4. **Dungeon character XP:** A (recommended): create a separate dungeon XP category with lower per-minute rewards. B: include dungeons in the existing 25% non-raid XP limit. C: raise the overall non-raid XP limit. D: give dungeons skill XP only.

## Sources

1. Rifters Game Bible, rev 67. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/docs/GAME_BIBLE.md> (checked 2026-12-30).
2. Rifters decision log. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/games/extract/docs/DECISIONS.md> (checked 2026-12-30).
3. Rifters specifications. <https://github.com/systematic-creator/rifters/tree/1feef6db1eb630449bed3de71cce6d52411e8930/docs/specs> (checked 2026-12-30).
4. Rifters economy simulation. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/games/extract/tools/economy_sim.luau> (checked 2026-12-30).
5. COE, Tarkov PvE guide (secondary). <https://coe.gg/tarkov/pve/> (checked 2026-12-30).
6. Games Finder, offline practice in Escape from Tarkov (secondary, 2021). <https://gameslikefinder.com/article/tarkov-offline-mode/> (checked 2026-12-30).
7. Hunt Wiki, Soul Survivor (secondary). <https://huntshowdown.wiki.gg/wiki/Game_Modes/Soul_Survivor> (checked 2026-12-30).
8. Dark and Darker Wiki, Arena (secondary). <https://darkanddarker.wiki.spellsandguns.com/Arena> (checked 2026-12-30).
9. IGN, ARC Raiders Ceasefire PvE guide. <https://www.ign.com/wikis/arc-raiders/How_to_Play_PvE:_Tips_and_Tricks> (checked 2026-12-30).
10. Rifters hub economy. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/games/extract/docs/economy.md> (checked 2026-12-30).
11. Rifters item database. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/games/extract/shared/src/shared/ItemDb.luau> (checked 2026-12-30).

Checks skipped: running or modifying the economy simulation; on-device play tests; checking official developer posts for every external game.
