# Killer knockout loop

> **Now bosses (owner, Dec 16, 2026; D67 to D76).** The enemies this doc calls "killers" are now **bosses**, and they can be killed. Tiers: elite, boss, quest boss and region boss. Knockdowns and revivals scale with tier, replacing the flat 3-knockout loop, and only elites respawn after the final death (lead default). The file name stays because code comments point at it; internal code ids stay for now (D73). Tier design: [`bosses.md`](bosses.md). Where this doc describes the live D31 loop, that is what the code does today until the code follow-ups land.

Killers no longer vanish for a short retreat the first time their health hits 0. They go down
in a visible, harmless knockout, come back stronger, and only the **fourth** deplete is a
final death with high-rarity loot. A finished killer respawns at base power after 5 minutes.

This is the contract for that loop (decision **D31**). It supersedes the single-bar retreat
in D14 ("vanish `retreatSeconds`, return at full health, never killed"). Stun, weapon
durability, and "weapons are an escape tool" still stand. Owner request t35u; the numbers
below are the defaults already approved with the owner.

Read this before claiming OT-056 to OT-061.

## 1. Loop at a glance

| Step | What happens | Reward | Quest credit |
|---|---|---|---|
| Health reaches 0, knockouts so far 0, 1 or 2 | **Knockout:** the killer drops in place for **20 s**, visible and harmless (no attacks, chase, abilities or further damage; no stun-lock). Then it stands up **buffed**. | A modest Credit + CP pot, split among damage contributors still present in the raid. Pending until extract. | No |
| Health reaches 0 for the **fourth** time (after 3 knockouts) | **Final death:** the killer is finished. It drops high-rarity loot and leaves the map. | Guaranteed epic + a chance at legendary, from the map's killer loot table. Top damage dealer gets the best roll; other contributors get lesser rolls. Pickups reserved like OT-050. | Yes: this is a **drive-off** |
| 5 minutes later | A fresh copy **respawns at its spawn**, at **base power** (stage 0, base health, no buffs). | None | No |

A killer can be finished at most twice in today's raid lengths (Slasher Town 12 min, Dust
Creek 11 min, Forest Cabin 10 min) if the first finish happens early.

## 2. How this changes drive-off

Until D31, `Combat.hit` at 0 health set `retreatUntil = now + toughness.retreatSeconds`
(30-60 s by archetype, 40 s for the Masked Slasher). `KillerAI` unparented the model
(`setPresent(false)`), and `Combat.tick` brought it back at full base health. That could
repeat forever. The swing that caused the retreat incremented `raider.driveOffs`, and
`Faction.recordRaid` counted those only on extraction. Mob kills never counted (D30).

**Drive-off is not removed. It is redefined as the final death.** A knockout is not a
drive-off. The player-facing quest kind stays `drive_off` ("drive off N killers, counted
when you extract"). What changed is the *work* behind one credit: a player must now take a
killer through three knockouts and a fourth deplete, instead of emptying one health bar.

| Topic | Before (D14) | After (D31) |
|---|---|---|
| Health reaches 0 | Vanish `retreatSeconds`, return at full base health | Knockout 20 s in place, then revive buffed, until the fourth deplete |
| "Driven off" for quests | That retreat | The final death only |
| Convergence Ch. 2 "drive off 8 killers" | 8 retreats, banked on extract | 8 **finishes**, still banked only on extract (`hold_the_line`) |
| Faction dailies (`count = 1`) / weeklies (`count = 3` or `4`) | Same events | Same counts, now meaning finishes. This is harder; quest N is **unchanged** until a playtest (open question 1) |
| Who gets the quest increment | The player whose valid hit caused the retreat (`RaidManager` on `Swing`) | The player whose valid hit causes the **final death**. Same last-hit rule, not a split among contributors |
| `toughness.retreatSeconds` | 20-600, required by `KillerSchema`, used by `Combat` | **Deprecated.** Ignored at runtime once OT-057 lands. Schema may keep accepting it so existing archetype files stay valid. Global timers are `KnockoutSeconds = 20` and `RespawnSeconds = 300` |
| "Killers are never permanently killed" | True: they only retreat | Still true for the raid and the game: a finished killer respawns at base power after 5 minutes. They can be finished, but they are not gone for good |
| Stun | Unchanged | Unchanged. Stun is a separate meter. A knockout clears stun. You cannot stun or damage a downed or dead killer |
| Who can finish a killer | n/a | Same melee path: `Melee.swing` → `Combat` / `KillerKnockout`. No new remote |

Do not invent a second quest kind for knockouts, and do not credit knockouts as
`driveOffs`. Mob kills still never count.

## 3. States

Add two states and retire `retreat` as a live state. After OT-057, a leftover `retreat`
percept or state must be treated as `knockout` (or ignored) so old tests and ability
hooks do not quietly revive the vanish behaviour.

```
  wander / investigate / stalk / chase / windup / attack / recover / stunned / return
       |
       |  health reaches 0 and knockouts < 3
       v
   knockout  ----20 s---->  (stage += 1, full buffed health, clear stun)
       |                         |
       |                         +--> wander, or chase if a survivor is still nearby
       |
       |  health reaches 0 and knockouts == 3
       v
   dead  ----300 s---->  respawn at home, stage 0, base toughness, empty damage books
                         then wander
```

`KillerBrain.step` is still pure. The runtime passes `knockedOut` and `dead` (instead of,
or in addition to, `retreating`). While `knockedOut` or `dead`:

- intent state is `knockout` or `dead`
- no `moveTo`, no `attack`, no ability `tick` that deals damage, reveals, blinks, bursts,
  or places new traps
- traps already in the world stay (a Trapper does not get a free wipe of its board)
- stealth or invisibility is dropped: a downed killer is always visible
- `Humanoid` speed is 0; the model stays parented in the workspace during knockout
- during `dead`, the model is unparented (same idea as today's retreat hide) after the
  loot is spawned at its last position

Revive places the killer where it fell (not snapped home). Respawn after a final death
snaps to the `EX_KillerSpawn` home, like today's post-retreat `setPresent(true)`.

## 4. Numbers

All of these live in `Config.Knockout` (exact keys; later tasks must not rename them).

### Stages

Stage is the number of knockouts already taken this life (`0..3`). Buffs are **cumulative
on the archetype base**, not compounded on the previous buffed value.

| Stage | When | Max HP | Move speeds | Attack / ability damage | Regen |
|---|---|---|---|---|---|
| 0 | Spawn or post-death respawn | 1.00 × base | 1.00 × base | 1.00 × base | 1.00 × base |
| 1 | After knockout 1 | 1.25 × | 1.15 × | 1.15 × | 1.25 × |
| 2 | After knockout 2 | 1.50 × | 1.30 × | 1.30 × | 1.50 × |
| 3 | After knockout 3 (the last life) | 1.75 × | 1.45 × | 1.45 × | 1.75 × |

Worked example, Masked Slasher (`health 900`, `runSpeed 17`, `damage 40`, `regen 12`):

| Stage | Max HP | Run (before cap) | Run (after cap) | Damage | Regen / s |
|---|---|---|---|---|---|
| 0 | 900 | 17 | 17 | 40 | 12 |
| 1 | 1125 | 19.55 | 19 | 46 | 15 |
| 2 | 1350 | 22.10 | 19 | 52 | 18 |
| 3 | 1575 | 24.65 | 19 | 58 | 21 |

Total health through a finish, ignoring regen: `900 + 1125 + 1350 + 1575 = 4950`. Regen
still applies while the killer is up, so a broken fight heals. There is **no regen
during knockout or death**. A revive restores **full buffed max HP** and clears the stun
meter. A post-death respawn restores base max HP.

### Caps that keep D16 and D17 honest

A raw +15 % move-speed per stage would put most `runSpeed` values (Doll and Slasher 17,
Shade 18, even the Clown 15) **above** the survivor sprint of 20. A raw +15 % damage would
put the Butcher (58) over the schema's 60 after a single knockout, and near a one-shot
(survivors have 100 health) after three.

| Cap | Value | Why |
|---|---|---|
| Buffed `runSpeed` | at most `Config.SprintSpeed - 1` (**19**) | D16: killers catch up with abilities and stamina, not raw speed. Walk, investigate, stalk, wind-up and recover speeds take the full +15 % per stage and are not under this cap |
| Ability burst / speed override | scales +15 % per stage; **D17 still applies** (a burst at or above sprint still needs `movement.burstTurnRate`, and the runtime still turns no faster than that). No new permission to skip the turn-rate rule | A stage-3 Slasher burst is `25 × 1.45 ≈ 36`, still inside the 0-40 ability band |
| Buffed attack / ability damage | rounded to the nearest whole number, then at most **`MaxBuffedDamage = 80`** | The schema cap of 60 still applies to **base** archetype data only. 80 is never a one-shot |
| Base data | `KillerSchema` is unchanged: `runSpeed` below sprint, `damage <= 60`, `health >= 100`, stun immunity at least the stun time, no single weapon may out-damage **base** health | Weapons stay escape tools. One fire axe still cannot empty even stage 0 of any current killer |

### `Config.Knockout` keys

```
KnockoutsBeforeDeath = 3
KnockoutSeconds = 20
RespawnSeconds = 300
SpeedBonusPerStage = 0.15
DamageBonusPerStage = 0.15
HealthBonusPerStage = 0.25
MaxRunSpeed = 19          -- Config.SprintSpeed - 1; do not hard-code 19 in rules, derive it
MaxBuffedDamage = 80
KnockoutCoins = 24        -- pot per knockout, split among eligible contributors
KnockoutCp = 4            -- pot per knockout, integer, same split
PayoutCapPerPlayer = 6    -- knockout Credit/CP payouts per player per raid
FinalLootCapPerPlayer = 2 -- final-death loot grants (best or lesser) per player per raid
CoinCapPerPlayer = 144    -- 6 × 24, a solo ceiling
CpCapPerPlayer = 24       -- 6 × 4
OwnerReserveSeconds = 10  -- same idea as Config.Mobs
PickupLifetime = 60
SpawnCampSeconds = 15
SpawnCampRadius = 20
LegendaryChanceTop = 0.25
EpicChanceOther = 0.20
FarmFlagFinishes = 3      -- log-only killer_farm flag
```

`MaxRunSpeed` must be `Config.SprintSpeed - 1`, not a second magic number.

## 5. Knockout rewards (Credits and CP)

Each valid (not spawn-camped, not capped) knockout pays a **pot of 24 Credits and 4 CP**,
split among damage contributors who are still in the raid and alive at the instant of the
knockout.

These numbers are deliberately small against today's economy (`docs/economy.md`): a steady
player already earns about 1 013 Credits and 212 CP per raid, and Credits stop gating anything
by day 2. Three solo knockout pots are 72 Credits and 12 CP, well under 10 % of a raid's
income, before the extract-or-lose filter. The real payoff for a finish is the loot in
section 6. OT-061 must re-run the simulator and reject the values if they shift any
median tier day by more than 1, or raise any archetype's Credits/raid by more than 10 %.

### Split

Reuse the same authorship rule as `MobCredit.topDamager`: ties go to the **lowest user id**.

1. Take `damageByUserId` for **this health bar only** (reset on each revive).
2. Keep only players who are present, alive, and have damage > 0.
3. `Credits[i] = floor(KnockoutCoins * damage[i] / totalDamage)`; same for CP.
4. Give leftover Credits and CP to the top damager.
5. Apply the per-player caps in section 8 (a player already at a cap is dropped from the
   pot, then the split is recomputed among the rest). If nobody remains, the pot is
   discarded; the knockout itself still happens.

### When the Credits and CP actually land

CP today is only granted in the hub (quest claims and faction sales). Mid-raid CP must not
bypass extract-or-lose (D3, D18).

- At the knockout, the server adds the share to `raider.pendingCoins` and
  `raider.pendingCp` (and remembers the map's genre faction for the CP).
- Those fields are written in the **same extract save** as `driveOffs`.
- **Death, MIA and leaving forfeit pending rewards**, like everything else carried.
- A shutdown or crash that returns the last checkpoint (D18) also banks pending knockout
  rewards that had been checkpointed; the write must be idempotent (no double credit).
- CP goes to the **map's genre faction** (Slasher Town and Forest Cabin → Horror / Lantern
  Wake; Dust Creek → Western / Dust Creek). It is added even if that faction is still a
  stub, because lifetime CP is what later opens tiers.

There is no Credit pickup for the knockout pot (it is not an item). Players see a short
server message: how many Credits and CP they were promised, and that it banks on extract.

## 6. Final-death loot

There is **no map "killer loot table" on main today**. OT-059 adds three named tables in
`LootTables.luau`, referenced from this doc and from `Config` or the map manifest as
`killerLootTable`. Existing world loot tables are not reused for this roll (they are full
of commons and empties).

### Tables (existing `ItemDb` items only)

**`killer_slasher_town`** and **`killer_forest_cabin`** (horror; Forest Cabin is the horror
reference map and has no genre of its own):

| Role | Items (value) |
|---|---|
| Epic | `cracked_mask` (480), `mourning_mirror` (400), `ritual_dagger` (420), `gold_bar` (500), `gemstone` (400) |
| Legendary | `cursed_film_reel` (1300), `midnight_grandfather_clock` (1200), `strange_idol` (1200) |
| Lesser (rares) | `cursed_charm` (125), `antique_locket` (140), `music_box` (150), `gold_watch` (120) |

**`killer_dust_creek`** (western + universal). Dust Creek currently has **no western
legendary** in `ItemDb` (open question 2):

| Role | Items (value) |
|---|---|
| Epic | `sealed_assay_ledger` (440), `gold_bar` (500), `gemstone` (400) |
| Legendary | `strange_idol` (1200) |
| Lesser (rares) | `engraved_spurs` (135), `railroad_pocket_watch` (160), `gold_watch` (120) |

Equal weight inside each role unless a later balance pass says otherwise. Do not add new
item ids in these tasks; propose them in the PR if a western legendary is wanted.

### Who rolls what

Credit uses **`totalDamageByUserId` across the whole life** (all four bars), not just the
last bar. People who did the early knockouts still get a roll if they are present and
alive at the death. Books reset on the post-death respawn.

| Recipient | Roll |
|---|---|
| **Top damage dealer** (lowest user id on a tie), still present and alive | One guaranteed epic from the map table, plus a `LegendaryChanceTop` (25 %) chance of one legendary *instead of* the epic (not in addition). One pickup. |
| **Every other eligible contributor** | One guaranteed rare from the lesser list, plus an `EpicChanceOther` (20 %) chance to upgrade that roll to an epic. **No legendary.** One pickup each. |
| Anyone already at `FinalLootCapPerPlayer` | No pickup (the death still happens; quest credit is separate) |
| Spawn-camped death | No loot, no pending Credits/CP, no drive-off credit (section 8) |

Squad cap is 4, so at most four pickups. Spawn them at the body through
`LootSpawner.createPickup`, **10 s owner reserve** for the rolled recipient
(`ownerUserId`), **60 s lifetime**, same as OT-050. A player who cannot fit the item
leaves it on the ground; it is not auto-stacked into a full bag. The existing
`onPickup` range and cooldown checks apply. Taking a reserved pickup early is ignored
without a flag.

Final-death loot is **carried**, so it is lost on death, MIA or leaving, and kept on
extract, like any other pickup. It is not also granted as a pending profile item.

Weapons used up on the way are unchanged (durability still breaks them). Finishing a
killer is meant to cost several weapons; that is the point of D16.

## 7. Quests, Convergence and analytics

### Quests

- `drive_off` progress still comes from `info.driveOffs` in `Faction.recordRaid`, still
  only on extract.
- `RaidManager` increments `raider.driveOffs` **only** on a valid final death, and only
  for the player whose swing caused it (last hit). Knockouts must not increment it.
- Convergence Chapter 2 (`hold_the_line`, "Drive off 8 killers in total") uses the same
  counter. No change to the chapter target in this decision.
- Quest copy may keep the words "drive off". A finish *is* driving the killer off the
  map for 5 minutes. OT-060 may tighten flavor text; it must not change `kind` or `count`.

Because one credit now takes four health bars (about 5 000 HP plus regen, versus one bar
of 380-1 100), dailies, weeklies and the Convergence chapter all get harder. That is
accepted for v1 of this loop; see open question 1.

### Analytics

Studio still sends nothing. Events stay privacy-limited (D31 does not relax OT-031):
finite enums, no user ids, no coordinates, no names in the payload.

| Event | Roblox type | Trigger | Breakdown |
|---|---|---|---|
| `killer_knockout` | Custom | A valid (not spawn-camped) knockout lands | Map, killer archetype, stage after the knockout (`1` / `2` / `3`) |
| `killer_drive_off` | Custom | A valid final death lands (this event already exists; **change the trigger** from "a retreat" to "a finish") | Map, killer archetype (keep the current fields; do not add user ids or a raw stage if it would exceed the schema — stage at death is always 3, so it is not a useful breakdown) |

Do not add a `killer_respawn` event (low gameplay value, extra volume). A denied
spawn-camp or cap does not emit a reward event (and does not need a denial event).

`killer_knockout` is logged for the last-hit player, like `killer_drive_off`, so the
catalogue stays a "something happened in this raid" event rather than a per-contributor
economy event. Pending Credits and CP are not recorded as Credit flows (the same rule as
quest payouts in `docs/analytics.md`).

## 8. Anti-exploit

Policy stays D19: log and correct, never ban. Every payout is server-side from
server-known damage, presence and clocks. The client never names a target, a killer, a
share or an owner. `Swing` stays a no-argument request.

### Damage books

Each spawned killer keeps:

- `damageByUserId` for the current bar (reset on each revive, and on respawn)
- `totalDamageByUserId` for the current life (reset only on post-death respawn)
- a receipt set `(killerUid, barIndex, userId)` so the same knockout cannot pay twice
- `spawnedAt` / `respawnedAt`, `home`, `enteredChaseThisLife`

Books are **not** saved in the profile. They live on the server for the raid. A player
leaving does not reset the killer's stage, health, or anyone else's receipts. Rejoining
the same reserved server (rare) does not replay missed payouts; the player may contribute
to later bars only. A new raid always starts killers at stage 0.

### Spawn-camping

A knockout or final death is **spawn-camped** when either is true at the moment that bar
hits 0:

1. Age since spawn or last post-death respawn is less than `SpawnCampSeconds` (15 s).
2. Every point of damage on **this bar** was dealt while the killer was within
   `SpawnCampRadius` (20 studs) of home **and** the killer had not entered `chase` or
   `attack` since that spawn/respawn.

A camped event still performs the knockout or death (the killer goes down or finishes;
you cannot use camping to stall it), but it pays **no Credits, no CP, no loot, and no
drive-off credit**, and it emits no reward analytics event. Earlier uncamped knockouts
on the same life keep their pending rewards.

Fighting a killer near its house *after a real chase* still pays: rule 2 requires that
the killer never entered chase or attack.

### Per-player caps (per raid)

| Cap | Value |
|---|---|
| Knockout Credit/CP payouts | 6 |
| Final-death loot grants | 2 |
| Credits from knockout pots | 144 |
| CP from knockout pots | 24 |

Caps never stop the state machine, only the rewards. A log-only `killer_farm` flag
(same shape as `mob_farm`) is raised once if a player is the last hit on
`FarmFlagFinishes` (3) valid final deaths in one raid. A warning and a profile counter,
never a kick or a ban.

### Other

- Invulnerability between hits stays `Config.KillerHitInvulnerability` (0.6 s).
- Picking up another player's reserved killer drop inside 10 s is ignored, no flag.
- Pending rewards and loot rolls use only server damage records, never teleport data
  or a client-reported credit.

## 9. Tells (visual and audio)

Players must be able to read the stage at a glance, including on a phone.

- Model attributes, replicated, no per-frame remotes: `State` already exists; add
  `KnockoutStage` (`0..3`) and `KnockedOut` (boolean). Clients may listen to those.
- **Knockout:** the killer collapses in place (sit / platform-stand or a slight tilt;
  primitive parts only, no uploaded animation). A short message:
  `"{name} is down! It isn't finished."`
- **Revive:** the aura intensifies and an audio sting plays. Message:
  `"{name} is back on its feet — stronger."`
- **Stage aura:** a `PointLight` or `Highlight` on the torso, primitive only.
  Stage 1: dim crimson. Stage 2: brighter red. Stage 3: intense red-orange neon, obviously
  "last life". No aura at stage 0. At most one light per killer (mobile budget).
- **Final death:** message `"{name} is finished. Take what it dropped."` Then the model
  is hidden and the loot appears.
- **Sounds:** propose names `killer_knockout` and `killer_revive` in `Sounds.luau`. Do
  **not** invent asset ids (D13). Propose free, Roblox-licensed Creator Store ids in the
  PR; the lead verifies and adds them. Until then, reuse existing names: `weapon_hit` for
  the down, `chase_stinger` for the revive. Silent is worse than a reused sting, but a
  reused sting is acceptable for v1.

## 10. What does not change

- Stun meter, stun immunity, and "no stun-lock".
- Weapon durability and the swing remote.
- `runSpeed` of **base** data stays below sprint; burst turn rates stay as they are.
- Killers and mobs still ignore each other (D30).
- Profile shape, other than whatever pending/checkpoint field OT-059 needs to bank
  rewards idempotently (no new quest kind, no profile v5).
- Map geometry, spawn markers, and archetype data files (no retune of base health,
  damage or `retreatSeconds` in those files for this work).
- Client Device, HubHud and LoadingScreen files (out of scope; another change is in
  flight there).

## 11. Implementation notes

The build is split so each listing is claimable (OT-056 to OT-061). Order:

1. **OT-056** (high): a pure `KillerKnockout` module and `Config.Knockout`, with Lune
   tests for stages, caps, splits, spawn-camp, receipts, and loot rolls.
2. **OT-057** (high): the server state machine in `Combat`, `KillerBrain`, `KillerAI`
   and the Melee messages. This is the core runtime change.
3. **OT-058**: buff visuals and audio, driven only by the attributes OT-057 sets.
4. **OT-059**: payouts and loot (server module + `LootTables` + RaidManager pending
   rewards + LootSpawner).
5. **OT-060**: quest increment, analytics catalogue, short doc cross-links that the
   implementation actually shipped.
6. **OT-061**: economy simulator assumptions, a re-run, and a paste into `economy.md`.

Existing tests that say "killers are driven off, not killed, and come back" and the
brain's `retreat` state must be rewritten in the task that changes that module (OT-056
for `Combat` helpers if they move; OT-057 for `Combat` / `KillerBrain` call sites;
OT-060 / OT-061 for quest and economy wording). `killer_balance.luau` should keep a
"hits to empty one bar" column (now: hits to knockout) and may add a "hits to finish"
column; the asserted "one weapon cannot out-damage a killer" rule stays against **base**
health. `retreatSeconds` bands in the balance tests are dropped or made advisory once
the field is unused.

## 12. Open questions

1. **Quest counts.** Dailies still ask for 1, weeklies for 3 or 4, Convergence Ch. 2 for
   8, but each credit is now a four-bar finish. Leave the counts as they are for v1, and
   retune after a playtest? Or lower them now (for example weeklies to 2, Convergence to
   4)? **Default: leave them, review after playtest.**
2. **A western legendary.** Dust Creek's killer table can only offer `strange_idol` as a
   legendary today. Add a Dust Creek / western legendary in a later item pass? *Resolved (D101):* yes, the Golden Railroad Spike, guarded by the Trapper.
3. **Drive-off credit for groups.** Last-hit credit matches today's retreat. Should every
   eligible contributor get a `driveOffs` increment on a finish? That would make
   Convergence Ch. 2 much easier in a squad. **Default: last hit only.**
4. **Checkpointed pending rewards.** The default is to bank them on a D18 shutdown/crash
   restore, idempotently. Confirm that is the right call, or forfeit them on any
   non-extract exit including a crash.

Resolved with the owner (t35u and the approved defaults): 3 knockouts then a final death;
20 s downed window; +15 % speed and damage and +25 % max HP per stage (with the D16/D17
caps in section 4); guaranteed epic plus a legendary chance on the finish; 5-minute
respawn at base power; only the final kill counts as a drive-off.
