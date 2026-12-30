# Enemy levels, region level bands and outgrowing a region

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](DECISIONS.md). Building waits for signed-off specs.
>
> - **D289 Level cap 100 with prestige.** The character level cap **rises from 50 to 100 with the prestige update**, so the D203 gates at 70 and 100 can be reached. From that update this supersedes D60's tier-stepped cap; until then D60 holds. *Design note:* region tiers 8 to 11 still have no maps, so the progression and prestige specs must show how levels 51 to 100 are earned and paced.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D232 Higher damage cap against mobs.** The combined damage cap is an exception to the caps kept by D169. **Owner decision D380 (2026-12-30):** **+25% against regular enemies (mobs and elites)**; bosses, quest bosses and region bosses stay at **+15%**, and the damage-taken cap is unchanged. D232's earlier "mobs only" wording and pending lead interpretation are superseded by D380.
> - **D234 No numeric boss target.** The numeric boss-difficulty target (a maxed player loses at least 90% of straight fights) is **dropped**. *Lead interpretation, pending owner change:* judge boss difficulty by playtests on phone and Xbox; bosses still stay dangerous.

> Design and phasing. **Built in code** (`LevelBands`, `EnemyLevel`, `EnemyLevelService`, `RewardTaper`; see [`status.md`](status.md)); the header used to say no gameplay code existed. The owner's direction (t80u, 2026-12-07): "Killers and mobs need levels (small variation between games), levels granted should be based on region and very slightly tied to average level in raid party. Players should be able to slightly 'out grow' the starter regions as I want these maps to eventually be rather extensive as well as the list of maps itself."
> Read [`GAME_BIBLE.md`](../../../docs/GAME_BIBLE.md) sections 3.3 (bosses, formerly killers), 3.4 (mobs), 3.7 (economy), 4 (maps) and 3.15 (player levels) first. Related: [`maps_genres.md`](maps_genres.md) section 2 (regions), [`progression.md`](progression.md), [`loot_layers.md`](loot_layers.md), [`economy.md`](economy.md) section 13, [`killers.md`](killers.md) section 6, [`mobs.md`](mobs.md) section 14, [`quests.md`](quests.md).

## 1. The model in one paragraph

Every **region** has a **level band** (for example 1 to 8 for the starter regions). When a raid starts, the server rolls a **level for every killer and mob** from the band of the region it spawns in, plus a small random variation and a very slight nudge from the squad's average level, always clamped to the band. A level changes a few of an enemy's numbers by **small, capped steps** (health, damage, senses, ability cooldowns) and the **tier of its loot**; it never changes speed, telegraphs or the 3-knockout loop. Players who are well **above** a band get a modest edge but **much smaller rewards**, so the starter regions stay dangerous and useful for new players, and everyone else is pushed on to the next regions and maps.

## 2. Level bands, region tiers and map tiers

A **tier** is a rung of the ladder. A region's tier gives it its default band; a region may set its own band inside its tier. The live player cap is 50 and rises with tiers 6 and up as `cap = max(50, 10 x highest live tier)`, to 100 (D38, D60; progression.md section 2).

| Tier | Default band | Mid (`(min+max)/2`) | Role |
|---|---|---|---|
| 1 | 1 to 8 | 4.5 | **Starter regions** (Slasher Town, Forest Cabin, Dust Creek and the first regions of post-apoc, cartoon and fantasy) |
| 2 | 7 to 16 | 11.5 | Second regions and maps |
| 3 | 15 to 25 | 20 | |
| 4 | 24 to 35 | 29.5 | |
| 5 | 34 to 45 | 39.5 | |
| 6 | 44 to 55 | 49.5 | Players at the level cap are mid-band here |
| 7 | 54 to 65 | 59.5 | Beyond today's live cap of 50; its first region raises the cap to 70 (D38) |
| 8+ | from tier 5 on, each tier starts 10 levels after the previous one and spans 11 levels above its `min` (tier 8 is 64 to 75) | | New tiers are data rows, no code change |

Bands overlap by one or two levels on purpose, so there is no cliff when a player crosses into the next tier.

**Data:** a pure module `shared/src/shared/LevelBands.luau` holds the tier table. The region contract (`maps_genres.md` section 2.1) gains two optional fields:

```
regions = {
  { id = "slasher_town", ..., tier = 1, levelBand = { 1, 8 }, ... },   -- levelBand optional: defaults to the tier's band
}
```

and `MapList` entries get a `tier` (the map's entry tier: the lowest tier among its open regions). A region without `tier` defaults to **1** (so every map that exists today is a starter map and nothing changes). Validation: `1 <= min <= max`, `max - min <= 14`, and a region's band must be inside `[tierMin - 2, tierMax + 2]`.

**Many regions, many maps:** a map is a list of regions that can have **different tiers** (Slasher Town and Forest Cabin tier 1, a later Hollow Asylum tier 2, an Asylum depths tier 3). A genre can have several maps, each with its own tier ladder; new maps join as new rows. Nothing about levels assumes five genres or a fixed number of regions.

**Where the band is shown (so players can choose):**

| Place | What it shows |
|---|---|
| **Gateway** billboards (hub) | The genre's recommended range, for example "Lv 1 to 8", and a one-word status for **your** level: *In range*, *Under-levelled* (amber), *Outgrown* (grey). Never red (red is reserved for danger, bible 7). |
| **Drop Select** (the hub screen after the gateway countdown, `rift_points.md` section 4) | One card per region of the map: its band and the same status word for the viewer. Locked regions show the date instead. |
| **Region trails** (the connectors between regions, OT-167) | A signpost billboard at the trail head with the next region's band and the same status word. |
| **Contract board** and **raid tracker** | "Rec. Lv N to M" on each contract (a contract defaults to its region's band) and a warning chip when you are under or far above it. |
| **Raid HUD** | The chase banner names the killer's level ("The Masked Slasher (Lv 6) is chasing you"). Mobs show no level tag (clutter on a phone); a mob's level shows only in the debug overlay. |

Nothing blocks entry: any player can enter any region. The status is guidance and the reward taper (section 6) is the nudge.

## 3. The level roll (server only, per raid)

**Inputs** at raid start: the region's `levelBand = { bMin, bMax }`, `mid = (bMin + bMax) / 2`, and `partyAvg`, the mean of the **player levels of every squad member at deploy** (a solo player uses their own level; joining mid-raid is not possible).

**Definitions:**

```
round(x)  = sign(x) * floor(abs(x) + 0.5)          -- half away from zero
clamp(x, a, b) = max(a, min(b, x))
base      = ceil(mid)                              -- 5 for the 1 to 8 band
nudge     = clamp(round((partyAvg - mid) * 0.15), -1, +1)
raidRoll  = rng:NextInteger(-1, 1)                  -- once per raid per kind (killer, mob)
spawnRoll = rng:NextInteger(-1, 1)                  -- once per spawned enemy
level     = clamp(base + raidRoll + spawnRoll + nudge, bMin, bMax)
```

- **Variation:** `raidRoll + spawnRoll` ranges over -2 to +2, so two raids in the same region feel slightly different (the raid roll shifts the whole raid; the spawn roll varies each enemy).
- **Party nudge:** it is zero until the squad average is at least `0.5 / 0.15 = 3.34` levels from the band's mid, and is never more than 1 level either way. For the starter band (mid 4.5): **+1 from an average of 7.84 up**, **-1 at an average of 1.17 or lower** (in practice a solo level-1 player, so a brand-new player meets slightly easier enemies), 0 in between. For the 7 to 16 band (mid 11.5): +1 from an average of 14.84, -1 at 8.17 or lower.
- **Clamp:** an enemy is **never outside its region's band**, so a player cannot make the starter band harder by bringing a high-level friend, and a weak player cannot be fed enemies above the band.
- **Seeded and reproducible:** `rng = Random.new(hash(raidId .. ":" .. regionId .. ":" .. kind))`; the per-enemy `spawnRoll` uses the next draw in spawn order. The same inputs always give the same levels, so a bug report can be replayed.
- **Region of spawn:** an enemy takes the band of the region whose bounds contain its spawn marker, so a raid that crosses into a higher-tier neighbour meets higher-level enemies there.
- **Logged and server-side only:** the client never sends or computes a level. The server writes the analytics event `enemy_level` `{ raidId, mapId, regionId, band, partyAvg, nudge, raidRollKiller, raidRollMob }` once per raid and `enemy_spawn_level` `{ raidId, kind, id, level }` for each killer and (sampled at 1 in 10) mob. The enemy model carries a numeric attribute `ex_level` (read by the chase banner and the debug overlay).
- **Base level of today's data:** every existing number in `Killers/<id>.luau` and `Mobs/<id>.luau` is defined at **level 5** (`L0 = 5`, the starter band's base), so launching levels leaves the average starter-region enemy unchanged (the roll is symmetric around level 5); individual enemies move by up to about 6 % in health and 2 % in damage.

## 4. What a level changes

Everything below is relative to `L0 = 5`, with `dL = level - 5`. Values are clamped to the stated range. **Speeds, turn rates, telegraph (`windup`), `recovery`, `triggerRange` and `hitRange` never scale**, so chases stay readable on a phone and an Xbox.

### 4.1 Killers (bosses, D67)

| Stat | Per level | Range (multiplier) | Notes |
|---|---|---|---|
| Health | +3 % | 0.85 to 2.20 | Level 1: ×0.88; level 8: ×1.09; level 25: ×1.60; level 65: ×2.20 |
| Attack damage per hit | +1 % | 0.95 to 1.60 | **Hard cap stays 60 per hit** (killers.md). Level 25: ×1.20 |
| Senses (`sightDark`, `sightLit`, `hearing`) | +0.5 % | 0.97 to 1.25 | `close` (8 studs) never changes |
| Ability cooldowns | -0.5 % | 0.80 to 1.02 | Faster abilities at higher level; the existing burst turn-rate rule still applies |
| Speed (all `movement` values) | 0 | exactly 1.0 | |
| `windup`, `recovery`, ranges | 0 | exactly 1.0 | A level never removes the telegraph |
| Knockout loop (3 knockouts, D31) | none | unchanged | A level changes health, not the loop. *Design (D69):* the loop becomes tier-based knockdowns; a level still does not change it. Squad-size health for bosses, quest bosses and region bosses (D72) is separate |
| Killer finish loot pool tier | see 5 | | `lootTier = 1 + floor((level - 1) / 8)`, at most 6 |

### 4.2 Mobs

| Stat | Per level | Range (multiplier) | Notes |
|---|---|---|---|
| Health | +3 % | 0.85 to 1.60 | The base rule (15 to 90 health, at most 5 crowbar hits) applies to the **level 5** data; the scaled value is at most **1.6 times** the base, so at most 144 |
| Attack damage per hit | +2 % | 0.90 to 1.50 | Base at most 10, **scaled hard cap 15**; windup stays at least 0.4 s, cooldown at least 1.2 s |
| Senses (`aggro`, `aggroLit`, `hearing`) | +0.5 % | 0.97 to 1.20 | `leash` unchanged |
| Ability cooldowns | -0.5 % | 0.85 to 1.02 | |
| Speed, windup, recovery | 0 | exactly 1.0 | ~~Mobs still never take a player below 15 health, whatever their level~~ *(floor superseded by D384: mobs can kill players)* |
| Loot pool tier | see 5 | | |

A mob stays "weak by rule" at every level: a player with level-appropriate weapons still kills it in a handful of swings, because weapons scale too ([`weapon-scaling.md`](weapon-scaling.md)); `mob_budget` checks the scaled maximums.

### 4.3 Worked examples

| Enemy (data at level 5) | Level 1 | Level 5 | Level 8 | Level 20 | Level 40 |
|---|---|---|---|---|---|
| Killer health 900 | 792 | 900 | 981 | 1,305 | 1,845 |
| Killer lunge damage 40 | 38 | 40 | 41 | 46 | 54 |
| Killer `sightLit` 90 studs | 88 | 90 | 91 | 97 | 106 |
| Mob health 30 | 26 | 30 | 33 | 43 | 48 (cap) |
| Mob bite damage 6 | 5.5 | 6 | 6.4 | 7.8 | 9 (cap 15 on a base of 10) |

## 5. Level and loot

- **Mobs:** mob `loot` tables (OT-181) get optional **tier rows**: a row may name `minTier`; a mob of loot tier `t = 1 + floor((level - 1) / 8)` (at most 6) can drop rows with `minTier <= t`. The tier's **expected value** is `1 + 0.08 * (t - 1)` times the base (at most 1.40), with the extra paid in the **general and component layers**, not the genre layer (see 7).
- **Killers:** the killer `loot` pool (OT-180) is picked by the same `t`. The **24-Credit knockout pot does not scale**; only the finish loot rolls move up a tier.
- **Containers and loot spots:** a region's tier `T` scales its tables' expected value by `RF(T) = 1 + 0.10 * (T - 1)` (at most 1.60), again in the general and component layers (`LootLayers.compose`, loot_layers.md section 1.1). Tier 1 is exactly today's loot.
- Components and salvage yields never change with level; higher tiers just **find more of them** (the layer shares above).

## 6. Outgrowing a region: the edge and the taper

Let **`d = playerLevel - band.max`** for the region the player is in (negative or zero means in or under the band).

### 6.1 The modest edge (above the band only)

```
edge(d)  = clamp(0.005 * d, 0, 0.10)        -- zero at or below the band, 5 % at d = 10, 10 % at d >= 20
damage you deal to enemies  *= 1 + edge(d)
damage you take from enemies *= 1 - edge(d)
```

The edge is its **own cap, outside the stat caps** in progression.md section 3.2, so the worst case is +25 % dealt and -20 % taken (stats plus edge). **A hit is never reduced below 60 % of its un-edged value, and killers still knock out and finish players at every level.**

### 6.2 The reward taper

Rewards earned **by that player in that region** are multiplied by `taper(d)`:

```
taper(d) = 1                                   for d <= 2          (a grace of 2 levels)
taper(d) = clamp(1 - 0.06 * (d - 2), 0.25, 1)  for d  > 2
```

| d (levels above the band's max) | 2 | 4 | 6 | 8 | **10** | 12 | 14 | 15 or more |
|---|---|---|---|---|---|---|---|---|
| taper | 1.00 | 0.88 | 0.76 | 0.64 | **0.52** | 0.40 | 0.28 | 0.25 (floor) |

The **floor of 25 %** keeps starter regions worth visiting, for example to play with friends, but not worth farming.

**D64, confirmed by D142:** while a region is on the **highest live tier**, the taper is **permanently off** there: `taper(d) = 1` for every `d`. This holds after tier 2 maps exist too; the taper then applies only to lower tiers. Today every live region is tier 1, so tier 1 pays full rewards. The modest edge in 6.1 does not change.

**What the taper multiplies** (all server-side, per player):

1. **XP** from extracted value.
2. **Loot rolls** at containers and loot spots **that player searches**: the roll's empty-result weight is raised so the expected Credit, component and item value is `taper(d)` of normal (the roll count never changes; containers still add no loot).
3. **Mob drops and killer finish loot** credited to that player.
4. **Contract rewards** (Credits, XP, components, **FP**): a contract uses **its own band** (default: its region's), so a level-30 player doing a tier-1 contract earns the tapered amount. Gear and blueprint rewards are not tapered but are **not offered** to a player more than 14 levels above the contract's band.
5. **Not tapered:** item trader values and salvage yields, faction FP **thresholds**, the cost of anything, and the players around you (a high-level friend does not reduce a low-level squad mate's rewards: each player has their own `d`).

### 6.3 What this achieves

A player at level 18 or more (d >= 10) earns about **half** the rewards in a starter region and, by level 23, a quarter. Meanwhile tier 2 pays +10 % more per container and +8 % more per mob tier, so moving on is better. The player is never **locked out** of low regions and never **forced** to leave.

## 7. Economy (the agreed band)

The economy sim stays near flat ([`economy.md`](economy.md) section 13 has the checks):

- **Tier 1 is unchanged** apart from the level variance (symmetric, so the mean income is unchanged), so the baseline (about 4,778 Credits and 1,054 FP a day for a steady player) holds.
- **Higher tiers pay more Credits but not more faction FP.** The tier factor applies to the **general and component layers**; the **genre layer's expected value (the part that earns FP at 0.2 FP per Credit) is held at the tier-1 amount**. The sim must show **no faction tier reached earlier than the baseline** even if a player spends every raid in tier 3.
- **Per-day income by tier** for a steady player: tier 2 at most +12 %, tier 3 at most +24 %, tier 4 at most +36 % over the tier-1 baseline (including the loot factor, tougher enemies and fewer successful extractions the sim models).
- **Replacement, not addition:** the taper takes rewards away from outgrown regions, and higher-tier factors apply only where the player is in-band. A player who splits time between tiers earns no more than a player who stays in-band in the highest tier they can handle.
- Base generators, salvage and quests keep their own caps ([`base_plots.md`](base_plots.md) section 5, [`quests.md`](quests.md) section 4); none of them scales with enemy level.

## 8. Balance targets (checked by `encounter_sim`)

A **straight fight** is a duel where the player stands and trades blows with a killer (no dodging, doors or darkness). The **maxed-for-band player** has level `band.max`, all the stat points they have earned, the best skills and the best weapon available at that level.

| Player vs a killer of the region's band | Player loses at least |
|---|---|
| In or under the band (`d <= 0`) | **90 %** of straight fights |
| 10 levels above (`d = 10`, edge 5 %) | **75 %** |
| 20 levels above (`d = 20`, edge 10 %) | **60 %** |

Knockouts stay possible at every level, and the knockout loop (3 knockouts to finish, D31) never changes. *Design (D69):* knockdowns then scale with tier, not with level; the duel targets need a re-run once tiers are in code. `killer_balance.luau` keeps checking that no killer's run speed passes the survivor's sprint of 20 (levels never change speed).

### 8.1 Duel results (OT-198)

`lune run games/extract/tools/encounter_sim.luau mode=duel` plays 400 straight fights per cell and exits non-zero if a target is missed. The killer is the real levelled archetype on the real knockout loop, with its level drawn from the band for each fight. The player **wins only by finishing it** (all four bars before going down), so a knockout is not a win. The player is an upper bound on any player of that level:
- every combined cap in [`progression.md`](progression.md) section 3.2 reached, so 115 health, melee +15 % and -10 % damage taken;
- a Ward of 15;
- the best catalog weapon as a legendary of item level min(50, level + 20), at the 110 damage cap, with durability ignored;
- the section 6.1 edge.

Basic attacks only, with 85 % player and 90 % killer accuracy. "-" marks a player above the level cap of 50.

| Killer | Tier (band) | Lost at band min | Lost at band max | Lost at max +10 | Lost at max +20 | Knocked out once (band max) |
|---|---|---:|---:|---:|---:|---:|
| butcher | 1 (1-8) | 100 % | 100 % | 100 % | 100 % | 76 % |
| butcher | 2 (7-16) | 100 % | 100 % | 100 % | 100 % | 48 % |
| butcher | 3 (15-25) | 100 % | 100 % | 100 % | 100 % | 32 % |
| butcher | 4 (24-35) | 100 % | 100 % | 100 % | - | 20 % |
| butcher | 5 (34-45) | 100 % | 100 % | - | - | 8 % |
| butcher | 6 (44-55) | 100 % | - | - | - | - |
| carnival_clown | 1 (1-8) | 100 % | 100 % | 100 % | 100 % | 98 % |
| carnival_clown | 2 (7-16) | 100 % | 100 % | 100 % | 100 % | 92 % |
| carnival_clown | 3 (15-25) | 100 % | 100 % | 100 % | 100 % | 88 % |
| carnival_clown | 4 (24-35) | 100 % | 100 % | 100 % | - | 40 % |
| carnival_clown | 5 (34-45) | 100 % | 100 % | - | - | 10 % |
| carnival_clown | 6 (44-55) | 100 % | - | - | - | - |
| jack_in_the_box | 1 (1-8) | 100 % | 100 % | 100 % | 95 % | 100 % |
| jack_in_the_box | 2 (7-16) | 100 % | 100 % | 100 % | 100 % | 100 % |
| jack_in_the_box | 3 (15-25) | 100 % | 100 % | 100 % | 100 % | 100 % |
| jack_in_the_box | 4 (24-35) | 100 % | 100 % | 100 % | - | 98 % |
| jack_in_the_box | 5 (34-45) | 100 % | 100 % | - | - | 81 % |
| jack_in_the_box | 6 (44-55) | 100 % | - | - | - | - |
| killer_doll | 1 (1-8) | 100 % | 99 % | 75 % | 21 % | 100 % |
| killer_doll | 2 (7-16) | 100 % | 100 % | 92 % | 76 % | 100 % |
| killer_doll | 3 (15-25) | 100 % | 100 % | 100 % | 99 % | 100 % |
| killer_doll | 4 (24-35) | 100 % | 100 % | 100 % | - | 100 % |
| killer_doll | 5 (34-45) | 100 % | 100 % | - | - | 99 % |
| killer_doll | 6 (44-55) | 100 % | - | - | - | - |
| masked_slasher | 1 (1-8) | 100 % | 100 % | 100 % | 100 % | 64 % |
| masked_slasher | 2 (7-16) | 100 % | 100 % | 100 % | 100 % | 44 % |
| masked_slasher | 3 (15-25) | 100 % | 100 % | 100 % | 100 % | 29 % |
| masked_slasher | 4 (24-35) | 100 % | 100 % | 100 % | - | 6 % |
| masked_slasher | 5 (34-45) | 100 % | 100 % | - | - | 0 % |
| masked_slasher | 6 (44-55) | 100 % | - | - | - | - |
| phantom_bride | 1 (1-8) | 100 % | 100 % | 100 % | 100 % | 100 % |
| phantom_bride | 2 (7-16) | 100 % | 100 % | 100 % | 100 % | 86 % |
| phantom_bride | 3 (15-25) | 100 % | 100 % | 100 % | 100 % | 73 % |
| phantom_bride | 4 (24-35) | 100 % | 100 % | 100 % | - | 45 % |
| phantom_bride | 5 (34-45) | 100 % | 100 % | - | - | 30 % |
| phantom_bride | 6 (44-55) | 100 % | - | - | - | - |
| shade | 1 (1-8) | 100 % | 100 % | 100 % | 100 % | 77 % |
| shade | 2 (7-16) | 100 % | 100 % | 100 % | 100 % | 61 % |
| shade | 3 (15-25) | 100 % | 100 % | 100 % | 100 % | 41 % |
| shade | 4 (24-35) | 100 % | 100 % | 100 % | - | 7 % |
| shade | 5 (34-45) | 100 % | 100 % | - | - | 0 % |
| shade | 6 (44-55) | 100 % | - | - | - | - |
| thornmother | 1 (1-8) | 100 % | 100 % | 100 % | 100 % | 16 % |
| thornmother | 2 (7-16) | 100 % | 100 % | 100 % | 100 % | 9 % |
| thornmother | 3 (15-25) | 100 % | 100 % | 100 % | 100 % | 7 % |
| thornmother | 4 (24-35) | 100 % | 100 % | 100 % | - | 1 % |
| thornmother | 5 (34-45) | 100 % | 100 % | - | - | 0 % |
| thornmother | 6 (44-55) | 100 % | - | - | - | - |
| trapper | 1 (1-8) | 100 % | 100 % | 100 % | 100 % | 94 % |
| trapper | 2 (7-16) | 100 % | 100 % | 100 % | 100 % | 63 % |
| trapper | 3 (15-25) | 100 % | 100 % | 100 % | 100 % | 42 % |
| trapper | 4 (24-35) | 100 % | 100 % | 100 % | - | 18 % |
| trapper | 5 (34-45) | 100 % | 100 % | - | - | 6 % |
| trapper | 6 (44-55) | 100 % | - | - | - | - |
| windup_mayor | 1 (1-8) | 100 % | 100 % | 100 % | 96 % | 100 % |
| windup_mayor | 2 (7-16) | 100 % | 100 % | 100 % | 100 % | 100 % |
| windup_mayor | 3 (15-25) | 100 % | 100 % | 100 % | 100 % | 100 % |
| windup_mayor | 4 (24-35) | 100 % | 100 % | 100 % | - | 99 % |
| windup_mayor | 5 (34-45) | 100 % | 100 % | - | - | 98 % |
| windup_mayor | 6 (44-55) | 100 % | - | - | - | - |

**Missed (owner decision):** the Killer Doll in a starter band loses only about 21 % of fights against a level-28 player (band max + 20). Its 15-damage snip cannot keep up with a capped weapon and the 10 % edge. Every other cell meets its target. The Doll is knocked out at least once in almost every fight at band max, as section 8 allows.

## 9. Connections

- **Player levels and stats** ([`progression.md`](progression.md)): the live cap stays 50 and rises by 10 per new region tier above it, up to 100 (D38); the XP curve becomes `round(80 x n^1.2)`. Tiers 8 to 11 (64 to 75, 74 to 85, 84 to 95, 94 to 105) serve levels 60 to 100 and have no maps yet (G9). Stats and skills still use their combined caps; the edge in 6.1 is separate.
- **Factions:** unchanged. FP thresholds, rates and ranks are as before; tapered contracts and the held genre layer only ever make FP slower.
- **Quests and contracts** ([`quests.md`](quests.md)): a contract has a `levelBand` (default: its region's) and a recommended level on the board; hunted contracts use the normal killer at its rolled level.
- **Bases:** nothing in a base scales with enemy level.

## 10. Phasing and listings

| Step | What | Listing |
|---|---|---|
| 1 | Pure rules: `LevelBands`, `EnemyLevel` (the roll, the scale factors, the edge, the taper), with tests | OT-190 |
| 1 | Region `tier` and `levelBand` fields in the contract and `MapList` | OT-191 |
| 2 | The server roll, party average, logging and the `ex_level` attribute | OT-192 |
| 2 | Killer level scaling; mob level scaling | OT-193, OT-194 |
| 3 | Loot tiers (mob, killer, container); the reward taper | OT-195, OT-196 |
| 3 | Level display (gateways, trails, board, banner) | OT-197 |
| 3 | `encounter_sim` and `economy_sim` updates | OT-198, OT-199 |
