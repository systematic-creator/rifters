# KILLER CONTRACT

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D244 No forced boss lures.** **Forced boss lures are removed** and encounters rely on exploration. Replaces D35's timed lure. *Design note:* the combat spec keeps the opt-in "survive while hunted" objective working, since only forced lures were removed.

> **Now bosses (owner, Dec 16, 2026; D67 to D76).** The enemies this doc calls "killers" are now **bosses**, and they can be killed. Tiers: elite, boss, quest boss and region boss. Knockdowns and revivals scale with tier, replacing the flat 3-knockout loop, and only elites respawn after the final death (lead default). The file name stays because code comments point at it; internal code ids stay for now (D73). Tier design: [`bosses.md`](bosses.md). Where this doc describes the live D31 loop, that is what the code does today until the code follow-ups land.

Killers are the enemies of Rifters: Dead by Daylight-style AI that wander a territory,
hear and see survivors, stalk, chase and attack. **A killer is data plus optional ability
modules.** The shared brain and runtime do the rest, so adding a killer does not change
the framework.

| Piece | File | Owner | Pure (Lune-tested) |
|---|---|---|---|
| Archetype (what the killer is) | `shared/src/shared/Killers/<id>.luau` | killer PR | yes |
| Abilities (extra powers) | `shared/src/server/KillerAbilities/<ability>.luau` | killer PR | should be (use `ctx` for the killer; see §3) |
| Schema (what is allowed) | `shared/src/shared/KillerSchema.luau` | lead agent | yes |
| Brain (decisions, states) | `shared/src/shared/KillerBrain.luau` | lead agent | yes |
| Combat (weapons vs killer) | `shared/src/shared/Combat.luau` | lead agent | yes |
| Runtime (model, senses, pathfinding, attacks, sounds) | `shared/src/server/KillerAI.luau` | lead agent | no |
| Sounds by name | `shared/src/shared/Sounds.luau` | lead agent (verified ids only) | yes |

Implemented: **The Masked Slasher** (`masked_slasher`, ability `burst`). Use it as the template.

## 1. Archetype fields

Every field is checked by `KillerSchema.validate` at server start (an invalid archetype is
skipped with a warning) and in the tests (an invalid archetype fails CI).

```lua
return {
	id = "masked_slasher",            -- lowercase a-z0-9_, equals the file name
	name = "The Masked Slasher",      -- 1-40 chars, shown in messages ("X is chasing you!")
	description = "...",
	look = {                          -- the runtime builds a blocky body from this
		height = 6.4,                 -- 2-14 studs
		body = { r, g, b },
		mask = { r, g, b } | nil,     -- a face plate with eye holes
		eyes = { r, g, b } | nil,     -- glowing (neon) eyes
		crawl = false,                -- low, long body (crawlers, dolls, animals)
		weapon = { size = { x, y, z }, color = { r, g, b } } | nil,  -- glows during the wind-up
	},
	movement = {
		mode = "walk" | "crawl" | "blink",   -- "blink" requires an ability with id "blink"
		walkSpeed, investigateSpeed, stalkSpeed, runSpeed, windupSpeed, recoverSpeed, -- 0-40
		burstTurnRate = 90,   -- optional, 30-180 deg/s: max turn rate while an ability burst
		                      -- is active; REQUIRED if any ability `speed` >= sprint speed (20)
	},
	senses = {
		sightDark = 28,   -- studs: survivor with flashlight off
		sightLit = 90,    -- studs: survivor with flashlight on
		close = 8,        -- studs: always sensed, no line of sight or cone needed
		fov = 130,        -- degrees, vision cone (10-360)
		hearing = 1.0,    -- multiplier on every noise radius (0-3)
	},
	attacks = {           -- at least one; the first whose triggerRange fits is used
		{
			id = "lunge",
			kind = "lunge" | "swipe",   -- runtime-supported kinds
			damage = 40,                -- per hit (survivors have 100 health)
			triggerRange = 9,           -- starts the wind-up at this distance
			hitRange = 4.5,             -- hit check during the attack
			windup = 0.45,              -- 0.1-3 s telegraph (readable danger!)
			lungeSpeed = 34, lungeTime = 0.35,  -- lunge only: dash speed and time
			recovery = 1.2,             -- slow window after the attack
			cooldown = 2.4,             -- before the next wind-up
		},
	},
	abilities = {         -- each id must match a module in KillerAbilities; params are free-form
		{ id = "burst", speed = 25, duration = 1.4, cooldown = 7, minDistance = 10, maxDistance = 35 },
	},
	behavior = {
		stalk = {                     -- optional (enabled = false for pure chasers)
			enabled = true,
			minDistance = 18, maxDistance = 34,   -- comfort band: approaches if farther
			minSeconds = 5, maxSeconds = 9,       -- random stalk duration
			breakDistance = 13,                   -- survivor too close -> chase
			breakOnSprint = true,                 -- survivor sprints -> chase
			freezeWhenWatched = true,             -- stands still while looked at
			watchedBreakSeconds = 2.5,            -- stared at this long -> chase
		},
		loseTargetAfter = 5,          -- s without sight -> investigate last seen spot
		investigateLinger = 3,        -- s spent at a searched spot
		stealthWhileStalking = true,  -- no footsteps while stalking
	},
	territory = { radius = 110, leash = 1.8 },  -- wander radius; returns home beyond radius*leash
	toughness = {                 -- see Combat.luau and docs/killer-knockout.md (D31)
		health = 900,             -- >= 100
		regenPerSecond = 12,
		stunThreshold = 100,      -- stun meter needed for a stun
		stunSeconds = 2.5,        -- <= 6
		stunImmunitySeconds = 8,  -- no stun-locks
		stunDecayPerSecond = 6,
		retreatSeconds = 40,      -- deprecated by D31; knockout is 20 s, respawn is 300 s (global)
	},
	sounds = { chase = "chase_stinger", footsteps = "killer_footsteps", attack = "killer_lunge" },
	-- Sounds names only (Shared/Sounds). Never put raw ids here.
}
```

The Masked Slasher uses the registered `KillerRigs/masked_slasher` primitive rig rather than
the fallback body: a tall dark coat silhouette, pale face mask, mask cutouts and a named metal
weapon. It remains asset-free and animation-compatible: the rig has an R15 `Humanoid`, a
`HumanoidRootPart`, `Head`, `Weapon`, hidden name display, infinite health and only the root
colliding. It deliberately has no glowing eyes, lights, meshes, decals or uploaded assets.

The Clown (OT-120) uses `KillerRigs/carnival_clown`: 25 primitive parts, including the root.
The costume is a hunched, puffy faded-red outfit with three white pom-poms, a wide white
`Ruff` over a purple `RuffTrim`, long arms in white gloves and oversized yellow `Shoe`s. The
`Head` is in white face paint, with a red ball `Nose`, a dark `Grin`, orange hair tufts and a
small hat. The oversized purple mallet is held upright: `Weapon` is its head and
`WeaponHandle` the shaft. Unlike the Slasher, it keeps two glowing yellow Neon `Eye` parts
(it wants to be seen), so stealth and `KillerFx` find them by name. It has the same contract:
an R15 `Humanoid`, `HipHeight` 2, height 6.8, the `EX_Killer` tag and the `Killer` attribute.
Only the root collides, and there are no lights, meshes, decals or asset ids.

The Killer Doll (OT-121) uses `KillerRigs/killer_doll`: a crawler of 23 primitive parts,
including the root. It stays low (`HipHeight` 0.5, 2.5 studs tall, about 4 long). It is a
cracked porcelain doll in a faded pink dress: a `Dress` bodice, a `Skirt` spread on the floor
with a white lace `SkirtHem`, and a `Bow`. Porcelain arms reach forward onto the floor, and
legs in white stockings trail behind. The big porcelain `Head` has ringlets, one hairline
`Crack` and two glassy blue Neon `Eye` parts. The sewing scissors are in the right hand
(`Weapon` is the blades). It has the same contract as the Slasher rig apart from the crawl
hip: no lights, meshes, decals or asset ids, and it is unsettling rather than gory.

The Butcher (OT-122) uses `KillerRigs/butcher`: 22 primitive parts, including the root. It is
the largest killer, 8.8 studs tall and over 5 across the shoulders. It has thick legs and
boots, a broad torso with a plain canvas `Apron` and a leather `Belt`, and big shoulders and
arms. A `Hood` sits over a dull, featureless `Mask` with two dark slits. The long cleaver
hangs from the right hand: `Weapon` is the tall, flat blade, with a darker `WeaponSpine` and a
wooden `WeaponHandle`. It has no eyes, and no blood, meat or carcass props.

Placed (OT-150): the Butcher spawns outdoors in the Starlite Diner back lot on Slasher Town
(60, 62), with an 80-stud territory and three patrol points in the lot. It stays around the
diner and Main Street; the Masked Slasher remains the town-wide roamer.

The Trapper (OT-122) uses `KillerRigs/trapper`: 27 primitive parts, including the root. It is
leaner, 7 studs tall, in worn leather: a long `Coat`, a `Belt` with an open bear-trap jaw
(`TrapJaw`) at the left hip, three `Chain` links across the chest, and a `Hood` over a rusted
`CorrodedMetal` `Mask` with two dark slits. It deliberately has no glowing eyes and no part
named `Eye`. The iron hook hangs from the right hand: `Weapon` is the shank, with a
`HookCurve`, a `HookTip` and a leather `WeaponHandle`. Both follow the Slasher rig's
contract (`HipHeight` 2) with no lights, meshes, decals or asset ids.
The Phantom Bride (OT-123) uses `KillerRigs/phantom_bride`: 20 primitive parts, including the
root. She wears a faded white wedding dress: a floor-length flared `Skirt` with a lace
`SkirtHem` and a `Train`, a `Body` bodice with a pale `Sash`, and long sleeves. A pale `Head`
sits under dark `Hair`, a `VeilTop` and a long `Veil` falling behind. Her two cold blue Neon
`Eye` parts stay visible while stealth fades the dress. The withered bouquet is in the right
hand: `Weapon` is the bunch, with stems and two blooms.

The Shade (OT-123) uses `KillerRigs/shade`: 18 primitive parts, including the root. It is a
pale, too-thin figure whose body parts are partly transparent (0.35, and the head 0.25): long
legs, a narrow torso trailing three ragged `Wisp`s, hunched shoulders, long arms, a thin
`Neck` and an elongated `Head` with a dark hollow `Mouth`. Its landmark is two large, solid,
bright Neon `Eye` parts. It has **no `Weapon` part** (`look.weapon` is nil) and no dress, veil
or bouquet, so it never reads as the Bride. The root stays invisible and collidable as on
every rig. Neither has lights, meshes, decals or asset ids, and both use `HipHeight` 2.

Balance rules (reviewed by the lead agent):
- `runSpeed` must stay **below** the survivor sprint speed (`Config.SprintSpeed`, 20).
  Killers catch up with abilities, wind-ups and survivor stamina, not raw speed.
- An ability `speed` (bursts) is 0-40. At or above the sprint speed it needs
  `movement.burstTurnRate` (30-180 degrees/s): while the speed override is active the
  runtime turns the killer at most that fast, so a sharp turn shakes it off. Without a
  turn rate, the runtime clamps any override to just below sprint speed.
- Every attack is telegraphed (`windup >= 0.1`, visible on the model) and leaves a
  `recovery` window. No instant kills: `damage <= 60` per hit.
- `toughness.health >= 100` and a stun immunity of at least the stun time (no stun-locks);
  `retreatSeconds` 20-600 (still accepted by the schema; unused at runtime after D31).
  Instanced weapons (D33, [`weapon-scaling.md`](weapon-scaling.md)) add rarity, level and prefix caps (`MaxWeaponDamage` 110, one instance cannot deal 900+ total damage). No single **catalog** weapon may out-damage a killer's **base** health (`durability x damage <
  health`): weapons are escape tools. The knockout loop (3 downs, then a final death and a
  5-minute respawn) is in [`killer-knockout.md`](killer-knockout.md) and is not per-archetype
  data. All of the schema rules are enforced by `KillerSchema` and the tests.

## 2. States (KillerBrain)

```
           hear noise               see survivor (first time)
  wander ------------> investigate ----------------------> stalk
    ^  ^                   |   ^                             | too close / sprint / stared at / timeout
    |  |  linger done      |   | lost target                 v
    |  +-------------------+   +---------------------------- chase <---------------+
    |                                                         | attack ready & in triggerRange
    |   home again                                            v                    |
  return <-- dragged beyond radius*leash          windup -> attack -> recover -----+
  (from chase / stalk / investigate)
  stunned: a full stun meter (any state) -> chase again or investigate
  knockout: health 0 (any state), fewer than 3 knockouts this life -> downed 20 s, then
            revive buffed (see docs/killer-knockout.md, D31)
  dead: fourth deplete -> hidden, loot, respawn at home at base power after 300 s
```

`KillerBrain.step(brain, percept)` is pure: the runtime passes what the killer senses
(`visible` survivors with distance, `watching`, `sprinting`; the loudest `heard` noise;
`stunned`, `knockedOut`, `dead`) and gets an `Intent` (`state`, `moveTo`, `speed`, `faceTo`,
`targetId`, `attack`). `KillerBrain.provoke(brain, id, pos, now)` makes it hunt a survivor
right away (used when it is hit, and by reveal abilities).

## 3. Ability API

```lua
-- shared/src/server/KillerAbilities/<id>.luau
return {
	id = "<id>",
	new = function(ctx, params)      -- once per spawned killer; params = the archetype entry
		return {
			tick = function(dt, intent) end,          -- every 0.1 s, after the brain step
			onState = function(from, to) end,         -- optional, on every state change
		}
	end,
}
```

`ctx` (provided by `KillerAI`). Reach the killer and survivors only through `ctx`, so the ability can be
tested with a fake one. Plain `Instance.new`, `Vector3`, `CFrame` and `Color3` are fine (the test
runner loads abilities with the same globals as map builds):

| Field | What it does |
|---|---|
| `archetype`, `brain`, `home`, `radius` | read-only data |
| `model`, `root`, `humanoid`, `worldFolder` | the killer's instances; put spawned parts (traps) in `worldFolder` |
| `now()` | clock |
| `target()`, `targetDistance()` | the hunted player and distance (or nil) |
| `players()` | survivors alive in the raid |
| `position()`, `positionOf(player)` | the killer's position; a survivor's position (nil if they have no character) |
| `setSpeedOverride(speed, seconds)`, `clearSpeedOverride()` | temporary chase speed (bursts) |
| `setAttribute(name, value)` | model attributes (for client effects) |
| `after(seconds, fn)` | delayed callback |
| `playSound(name)` | a `Sounds` name at the killer |
| `noise(pos, radius)` | emit a noise |
| `reveal(player)` | the killer learns exactly where the player is and hunts them |
| `slowPlayer(player, factor, seconds)` | slow a survivor (traps) |
| `damagePlayer(player, amount)` | hurt a survivor |
| `teleportTo(pos)` | move instantly (blink) |
| `isWatched()` | any survivor looking at the killer right now (dolls) |

Need something `ctx` does not have? Ask the lead agent in the PR; do not edit `KillerAI`.

### Pressure (t57u)

A killer wanders its own territory and meets only a squad that walks into it. On a large map that was rare, so the raid asks `KillerPressure` (pure, `shared/src/shared/KillerPressure.luau`) once a second for a nudge, `Config.Pressure`:
- The first lure comes `FirstSeconds` (70) plus up to `FirstJitter` (20) s into the raid, then one every `IntervalSeconds` (80) plus up to `IntervalJitter` (30) s.
- Only a killer with a territory of at least `MinRoamRadius` (100) studs is lured, only while it is wandering or investigating, and only toward a player within `ReachFraction` (0.9) of its leash reach (`radius x leash`) from home.
- It is skipped (and asked again after `EngagedDelay` 30 s) while any killer is already hunting, or after 15 s if a killer is within `CalmDistance` (60) of a player.
- The lure is `KillerBrain.lure(brain, pos, now)`: the killer investigates the nearest player's spot, and the goal is refreshed every `RefreshSeconds` (3 s) for at most `LureSeconds` (45 s). It does not reveal the player: sight, stalk and chase work as always, and the leash still brings the killer home.
- The killer loops run under `pcall`: an error in one tick is warned (at most once every 10 s) and the loop continues.

Dust Creek's Trapper territory is now 125 studs (was 62) so it can reach the ore road and the west and south loot. Details: `docs/mobs.md` (Pacing and the t57u fix).

## 4. Adding a killer (one PR per killer)

1. Branch `killer/<id>`. Add `shared/src/shared/Killers/<id>.luau` and any new abilities in
   `shared/src/server/KillerAbilities/`. **Only those files** (plus a test block, below).
2. Sounds: use existing `Sounds` names. Need a new sound? Propose a Creator Store id in the
   PR (free, Roblox-licensed, verified with `studio/tools/verify_audio.py`); the lead agent adds it.
   Never invent ids.
3. Tests: add a `games/extract/tests/specs/` file (for example
   `ot-NNN-killer-<id>.spec.luau`) with a test for each new ability using a fake
   `ctx` (see the `burst` test). Do not edit `tests/run.luau`. The archetype is
   validated automatically.
4. Checks: `stylua --check`, `selene`, `studio/tools/typecheck.sh`, `lune run games/extract/tests/run.luau`.
5. To place it on a map: the map's manifest gets `killers = { { archetype = "<id>", count = 1 } }`
   and its Build an `EX_KillerSpawn` with `Killer = "<id>"` (and `TerritoryRadius`). That is a
   map change: a separate PR or the lead agent does it.

Do **not** edit: `KillerBrain`, `KillerAI`, `KillerSchema`, `Combat`, `Melee`, other killers.
If the brain needs a new behavior (for example "moves only when unseen"), describe it in the
PR; the lead agent adds a data flag to the brain and schema with tests.

## 5. Planned killers (outsource tasks, not implemented)

The names and ids match the listings on the internal board. The internal board is the owner-facing list; this table says what each needs from the
framework.

| Task | Id | Idea | Needs |
|---|---|---|---|
| OT-001 | `carnival_clown` | lives in the carnival; erratic dashes; a **laugh** that reveals every survivor within 60 studs for 3 s (`clown_laugh`) | ability `laugh` (`ctx.players`, `ctx.positionOf`, `ctx.reveal`), ability `burst`-style dashes (`ctx.setSpeedOverride`), attack kind `swipe` |
| OT-002 | `killer_doll` | small, crawling; **freezes when watched**; music box plays nearby (`doll_music_box`) | `look.crawl`, `movement.mode = "crawl"`, `behavior.stalk.freezeWhenWatched`, ability `still_when_watched` (`ctx.isWatched` + `ctx.setSpeedOverride(0, ...)`, covers chase), ability `music_box` (`ctx.playSound`). Freezing while *wandering* needs a brain flag (lead agent) |
| OT-003 | `butcher` | huge, slow, hits hard; a long telegraphed lunge; big territory | data only (`lunge`, `damage <= 60`, `runSpeed` low, `windup` long, large `territory.radius`); optional ability for heavy footfall noise (`ctx.noise`) |
| OT-004 | `phantom_bride` | stealth and blink: nearly invisible while stalking, short blinks | `movement.mode = "blink"`, abilities `blink` (`ctx.teleportTo`) and `stealth` (transparency on `ctx.model`) |
| OT-007 | `trapper` | places bear traps along its patrol route that slow and hurt | ability `traps` (`ctx.worldFolder`, `ctx.positionOf`, `ctx.slowPlayer`, `ctx.damagePlayer`, `ctx.after`) |
| OT-008 | `shade` | sees only survivors with a lit flashlight, blind to the rest | data only (`senses.sightDark` 0, `close` small, `sightLit` large) plus an optional ability |

`The Shade` used to mean the stealth/blink killer; that idea is **The Phantom Bride** now, so
the two do not overlap.

Wacky World: [Wind-Up Mayor and Jack-in-the-Box](rosters/cartoon.md) are **in data, not placed** (OT-160).
`Killers/windup_mayor.luau` (boss: a short toy `lunge`, the back key is the `Weapon` tell) and
`Killers/jack_in_the_box.luau` (elite: one close `swipe`, the crooked lid is the `Weapon` tell) use the
roster brief's first-playtest numbers and no abilities. Their `KillerRigs` are 25 and 20 primitive parts
(6.8 and 4.8 studs), with no lights, meshes, decals, unions or asset ids. Jack's look follows D134 (a
lanky spring-limbed jester) rising from the brief's lavender box. Sound slots are empty until verified
cartoon audio exists. No map manifest lists them; OT-145 (Sprinkle Square) places them.

Rust Lands: [Warden and Hound Handler](rosters/postapoc.md) are planned, not in code (OT-152).

Sundered Realm: the Hollow Knight (a grand fallen paladin) and the Runebound Sorcerer are planned high-fantasy designs in the [OT-154 roster brief](rosters/fantasy.md), not in code. A Wyvern may follow later as a grounded or perched presence.

The lead agent keeps this list in step with the internal board.

## 5b. Presence safeguards (owner t100u: "killers have trouble spawning, are invisible")

- **Engine states locked.** `KillerAI.spawn` switches off the Humanoid states a killer never uses
  (jumping, climbing, swimming, falling down, ragdoll, seated, platform standing, dead), the same list
  `MobRuntime.spawn` uses for mobs. A physics bump can no longer freeze a killer in a state the brain
  knows nothing about.
- **Watchdog.** `Shared/KillerWatch` (pure) tells `KillerAI` when a killer is *lost* (outside the world,
  below its home by 60 studs or more, a NaN position) or *stuck* (it wants to walk at 5+ studs/s and has
  moved under 2 studs for 14 s). Lost: put back at its spawn. Stuck: its path is dropped; stuck twice in a
  row with no survivor within 50 studs: put back at its spawn. A survivor never sees it pop.
- **Server log.** Each map server prints `[RaidManager] <map>: N killers placed (<id>@x,y,z ...)` at
  start, and warns when fewer were placed than the manifest asks for.
- **Outline.** `KillerFx.rim`: within 70 studs a killer gets a faint local outline (occluded, so never
  through a wall; off on minimal graphics; off for a downed killer; off while a stealthy killer is faded
  to 0.5 or more, so the Phantom Bride keeps her stealth). Lighting itself is not touched here.

## 6. Levels (t80u, design only)

Killers get a **level** per raid, rolled on the server from the region's level band ([`enemy_levels.md`](enemy_levels.md) sections 2 and 3). All numbers in `Killers/<id>.luau` are defined at **level 5**; a level changes only these, relative to level 5 and clamped:

| Stat | Per level | Range |
|---|---|---|
| Health | +3 % | ×0.85 to ×2.20 |
| Attack damage per hit | +1 % | ×0.95 to ×1.60 (**the 60-per-hit cap stays**) |
| `sightDark`, `sightLit`, `hearing` | +0.5 % | ×0.97 to ×1.25 (`close` never changes) |
| Ability cooldowns | -0.5 % | ×0.80 to ×1.02 |

**Never scaled:** every `movement` speed and turn rate, `windup`, `recovery`, `triggerRange`, `hitRange`, the knockout loop and the rule that a killer's run speed is below the survivor's sprint of 20. The finish loot pool tier follows the level (`enemy_levels.md` section 5); the 24-Credit knockout pot does not. The schema gets an optional `levelScale` table to override a rate for one killer (never past the ranges above). Balance targets: `enemy_levels.md` section 8 (maxed-for-band players lose at least 90 % of straight fights).

