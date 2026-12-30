# Killer balance audit

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D234 No numeric boss target.** The numeric boss-difficulty target (a maxed player loses at least 90% of straight fights) is **dropped**. *Lead interpretation, pending owner change:* judge boss difficulty by playtests on phone and Xbox; bosses still stay dangerous.

> **Now bosses (owner, Dec 16, 2026; D67 to D76).** The enemies this doc calls "killers" are now **bosses**, and they can be killed. Tiers: elite, boss, quest boss and region boss. Knockdowns and revivals scale with tier, replacing the flat 3-knockout loop, and only elites respawn after the final death (lead default). The file name stays because code comments point at it; internal code ids stay for now (D73). Tier design: [`bosses.md`](bosses.md). Where this doc describes the live D31 loop, that is what the code does today until the code follow-ups land.

Audit of every killer archetype (7 killers). It covers the metrics, the target bands, the outliers with concrete number changes, and the counterplay for each killer. The three proposed numbers were **applied on main** (2026-12-04): Clown `burstTurnRate` 120, Killer Doll `runSpeed` 17, Masked Slasher `sightDark` 26. OT-070 then retuned Crowbar to 22 damage, Fire Axe to 48 damage / 1.15 s, and the Killer Doll to 500 health. The matching `BALANCE_EXEMPT` entries were removed, so every archetype is asserted against the bands.

- Report script: `lune run games/extract/tools/killer_balance.luau` (from the repo root). It is pure and deterministic, and it lists `shared/src/shared/Killers/`, so a new killer appears automatically.
- Tests: the `killer balance bands` block at the end of `games/extract/tests/run.luau`. It asserts the bands below for every archetype, with the known outliers exempted by id.
- Rules this builds on: D14 and D31 (weapons are an escape tool; killers knock out three times, then a final death and a 5-minute respawn at base power — see [`killer-knockout.md`](killer-knockout.md)), D16 (`runSpeed` below sprint, base `damage <= 60`, no stun-lock, no single weapon can out-damage a killer's base health), and D17 (a burst above sprint speed needs `movement.burstTurnRate`) in [`DECISIONS.md`](DECISIONS.md). The `retreat s` column below is historical; D31 uses a global 20 s knockout and a 300 s respawn. Knockout columns are hits to empty **one** bar, not hits to finish. Catalog weapon stats and the Doll's health are retuned under D33 (`docs/weapon-scaling.md`); re-run this report after OT-070.

## 1. Report (script output after the applied numbers)

| killer | run | escape | burst | burst margin | hits to down | dps | windup | window | sight dark/lit | hearing | stun/hp | crowbar | nail_bat | machete | fire_axe | ritual_dagger | sprint s dark/lit | finish hits |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| butcher | 13 | 7 | - | - | 2 | 9.6 | 1.05 | 3.45 | 23/76 | 1.15 | 0.091 | 88 (7) | 91 (10) | 51 (5) | 32 (4) | 98 (25) | 1.7/9.3 | 217 |
| carnival_clown | 15 | 5 | 23 (turn-limited) | -3 | 4 | 13.0 | 0.35 | 1.25 | 24/80 | 1.30 | 0.129 | 50 (4) | 50 (5) | 31 (3) | 19 (3) | 54 (14) | 3.6/14.8 | 123 |
| killer_doll | 17 | 3 | - | - | 7 | 7.3 | 0.40 | 1.40 | 22/70 | 1.10 | 0.120 | 27 (2) | 25 (3) | 19 (2) | 12 (2) | 27 (7) | 5.8/21.8 | 68 |
| masked_slasher | 17 | 3 | 25 (turn-limited) | -5 | 3 | 12.5 | 0.45 | 1.65 | 26/90 | 1.00 | 0.111 | 72 (6) | 74 (8) | 42 (4) | 26 (4) | 80 (20) | 5.7/27.0 | 178 |
| phantom_bride | 13 | 7 | - | - | 3 | 9.6 | 0.60 | 2.00 | 34/80 | 0.80 | 0.113 | 74 (6) | 79 (8) | 40 (4) | 25 (4) | 84 (21) | 3.9/10.4 | 181 |
| shade | 18 | 2 | - | - | 4 | 12.8 | 0.35 | 1.30 | 2/150 | 0.30 | 0.111 | 72 (6) | 74 (8) | 42 (4) | 26 (4) | 80 (20) | 0.0/72.2 | 178 |
| trapper | 14 | 6 | - | - | 3 | 10.4 | 0.60 | 1.90 | 30/85 | 1.40 | 0.110 | 71 (6) | 71 (8) | 44 (4) | 28 (4) | 77 (20) | 3.8/13.0 | 177 |

Weapon columns: hits to knock the killer out once (stage 0 bar) ignoring durability (fresh weapons of that kind it takes). Finish hits is the fewest swings over a whole D31 life (three knockouts, buffed revives, and the final bar).
Sprint speed 20, stamina 6 s of sprint, killer hit invulnerability 0.6 s, survivor health 100.

### What the columns mean

| Column | How it is computed |
|---|---|
| run, escape | `movement.runSpeed`, and `Config.SprintSpeed` (20) minus it: how many studs/s a sprinting survivor gains. |
| burst, burst margin | The fastest ability speed above `runSpeed`: `speed` (bursts) or any `*Speed` param (lurches). The value is shown as the runtime applies it. Without `burstTurnRate`, KillerAI clamps an override at or above sprint to 19 (`clamped`). With one, the killer turns slowly while bursting (`turn-limited`, D17). The margin is sprint minus burst; a negative margin means faster than a sprint. |
| hits to down | `ceil(100 / damage)` of the first attack (survivors have 100 health). |
| dps | Damage divided by the attack cycle. The cycle is `windup + strike + max(recovery, cooldown)`, where the strike is `lungeTime` for a lunge or 0.15 s for a swipe (KillerBrain). This is the sustained rate against a survivor who stands in range. |
| windup, window | The telegraph, and the telegraph plus `recovery`: the time a survivor has to react to an attack and then punish or run. |
| sight, hearing | `senses.sightDark` / `sightLit` (studs) and `senses.hearing` (noise radius multiplier). |
| stun/hp | `stunThreshold / health`: how much of a stun one drive-off attempt gives on the way. |
| weapon columns | Hits to knock the killer out from full health, with one player swinging as fast as allowed (`swingTime`, never faster than `KillerHitInvulnerability` 0.6 s) while the killer regenerates (`Combat`). Durability is ignored; the number in brackets is how many fresh weapons of that kind the attempt uses up. D16 makes that at least 2 for every pair. |
| sprint s dark/lit | Seconds of sprint from the attack's `triggerRange` to its sight range, at the escape margin. Compare it with `Config.StaminaMax` (6 s): a value up to 6 means one full stamina bar gets you out of sight in the open. |
| retreat s | `toughness.retreatSeconds`. |

## 2. Target bands

Each band is derived from the seven killers and from D16/D17. **Asserted** bands are in the tests (no exemptions after the applied numbers); **advisory** bands are for review.

| Metric | Band | Status | Why |
|---|---|---|---|
| escape margin | ≥ 2 studs/s (target 2-7) | asserted | Running is the main answer (D14). Below 2, a short stamina bar never opens a gap. |
| burst above sprint | only with `burstTurnRate` (D17) | asserted | A faster-than-sprint burst must be juke-able. |
| clamped ability speed | none | asserted | A number the runtime silently overrides is a design bug: the data says one thing and the game does another. The Clown's lurch is no longer clamped: it has `burstTurnRate` 120. |
| dark-sight sprint | ≤ `StaminaMax` (6 s) | asserted | With the flashlight off, one stamina bar should get a survivor out of sight in the open. Killers whose counterplay is not running (the Shade) pass anyway. The Doll and Masked Slasher now fit after the applied numbers. |
| lit-sight sprint | none | advisory | Every killer sees a lit survivor too far away to outrun (9-72 s). Turning the light off is the counterplay, which keeps flashlights a real choice. |
| hits to down | ≥ 2 (target 2-7) | asserted | No one-hit downs (D16 caps damage at 60). |
| wind-up | ≥ 0.35 s | asserted | Readable at human reaction time. |
| counterplay window | windup + recovery ≥ 1.2 s | asserted | Room to dodge, then run or swing back. |
| dps | ≤ 15 (current 7-13) | asserted | Standing in range should not be instantly fatal. |
| drive-off, best weapon | 10-60 hits | asserted | Possible as a team, never trivial. The current range is 12 (Doll, Fire Axe) to 32 (Butcher, Fire Axe). |
| drive-off, one weapon | ≥ 2 weapons for every weapon and killer | asserted | D16: weapons are escape tools. |
| stun / health | 0.08-0.20 | asserted | A drive-off attempt always stuns on the way, but a stun is not free. |
| retreat | 30-60 s | asserted | Inside D16's 20-600, and long enough to loot and leave. |
| hearing | 0.3-1.5 | advisory | Above 1.5, sprinting anywhere in a territory would pull the killer. |

## 3. Applied changes (was: known outliers)

All three proposed values were checked with `KillerSchema.validate` and against every band above, then applied on main (2026-12-04). The matching `BALANCE_EXEMPT` entries in `tests/run.luau` were removed.

| Killer | Field | Old | New | Why |
|---|---|---|---|---|
| `carnival_clown` | `movement.burstTurnRate` | *(none)* | `120` | The `erratic` lurch asks for 23 studs/s, but with no turn rate KillerAI clamps it to 19 without a warning (burst column: `19 (clamped)`). A turn rate makes the designed lurch real and juke-able, the same as the Masked Slasher's burst (D17). It is faster than the Slasher's 90 because the lurches are short (0.5-0.9 s) and erratic. Alternative: set `lurchSpeed` to 19 and accept the weaker weave. |
| `killer_doll` | `movement.runSpeed` | `18` | `17` | Escape margin 2: a survivor needs 8.8 s of sprint to leave its dark sight, more than a full stamina bar (6). With 17 it is 5.8 s. It still chases quickly, and its counterplay (look at it and it freezes) is unchanged. |
| `masked_slasher` | `senses.sightDark` | `28` | `26` | 6.3 s of sprint to leave its dark sight, and its burst (25, turn-limited) closes gaps on top of that. With 26 it is 5.7 s. Lit sight (90) is unchanged, so it still punishes survivors who keep the flashlight on. |

Not outliers, but worth a look:
- **Butcher:** hits to down is 2 (58 damage), at the bottom of its band. That is acceptable because of the longest wind-up (1.05 s), the longest window (3.45 s) and the lowest escape-time ask (1.7 s dark). If playtests show surprise downs, lower `damage` to 50 (3 hits).
- **Shade:** the lit sprint is 72 s, by design: the counterplay is turning the flashlight off (sight 2 in the dark). Its escape margin is 2, the minimum. It is fine as long as it stays blind in the dark.
- **Phantom Bride:** retreat 60 s is the top of the band. Combined with escape margin 7 and the blink cooldown of 10 s, she is the most "leave her alone" killer. Fine.

## 4. Counterplay per killer

**The Butcher (`butcher`).** Slow (13), so any sprint opens a gap fast: 1.7 s gets you out of dark sight. Its hit is the hardest (2 downs a survivor), but the 1.05 s wind-up is the longest in the game. Watch for the wind-up and step sideways out of the lunge line, then run during its 2.4 s recovery. Knocking it out takes the most effort (32+ Fire Axe hits): don't try alone.

**The Clown (`carnival_clown`).** Loud: the laugh reveals everyone within 60 studs, but it also tells you it is coming. After a laugh, break line of sight instead of out-running it. The erratic weave lurches at 23 studs/s (turn-limited at 120°/s) and stumbles every second or so; sprint during the stumbles or cut a sharp corner to shake a lurch. Its swipe is quick (0.35 s wind-up) but short-ranged (6 studs): keep your distance rather than trying to dodge at close range.

**The Killer Doll (`killer_doll`).** Keep looking at it: it freezes while watched (stalk and chase). The music box tells you it is near. Its swipe is weak (7 hits to down) and it is the easiest killer to knock out (12-27 hits, 2-3 weapons), so fighting back as a group works. Its base health is now 500 under D33; the capped 110-damage instance still needs 5 hits against its 4 HP/s regen. Running alone in the dark used to take 8.8 s of sprint (more than one stamina bar); with `runSpeed` 17 it is 5.8 s.

**The Masked Slasher (`masked_slasher`).** It stalks first and freezes while watched, so face it while you back off. In a chase its burst (25) is faster than your sprint but turns slowly (90°/s): turn sharply around corners to shake it. Its lunge has a 1.2 s recovery: run the moment it whiffs.

**The Phantom Bride (`phantom_bride`).** Nearly invisible while stalking; her faint eyes are the tell. Staring at her makes her come, so look away and move on. When she chases, she becomes fully visible and is slow (13). The door creak before a blink is your cue to change direction or put a wall between you: she cannot blink through walls. The 10 s blink cooldown is your window to run.

**The Shade (`shade`).** Blind in the dark (sight 2) and nearly deaf (0.3), but sees a flashlight 150 studs away. Turn the light off when it turns toward you, and walk rather than sprint. Never run from it with the light on: you will not out-run 150 studs of sight (72 s).

**The Trapper (`trapper`).** Slow (14) and easy to out-run (3.8 s dark). The danger is its traps along the patrol route: dim metal plates that click when armed. Use a flashlight to check the ground on paths it walks. A snapped trap slows you to 40% for 3 s and pulls the Trapper to the noise, so leave the area right after. It does not break the stalk when you sprint, so running early is free.
