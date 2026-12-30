# Audio plan

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D277 Audio sources.** Allowed audio is **Pro Sound Effects plus original sounds**, widening D13.
> - **D281 Music later.** Music comes **after warning, chase and ambient sounds**.

## 1. What is audible today

[`Sounds.luau`](../shared/src/shared/Sounds.luau) defines clip IDs, volumes and categories. See [audio assets](audio-assets.md) for sources and upload records.

`KillerAI` sends the boss’s chase cue to the hunted player through `KillerChase`. `RaidHud` plays it locally. Thornmother shares the masked slasher’s cue.

| Boss | Chase | Steps | Attack |
|---|---|---|---|
| `butcher` | `chase_butcher` | `footsteps_heavy` | `cleaver_swing` |
| `carnival_clown` | `chase_calliope` | `footsteps_squeak` | `mallet_hit` |
| `killer_doll` | `chase_music_box` | `footsteps_tiny` | `scissors_snip` |
| `masked_slasher` | `chase_slasher` | `killer_footsteps` | `killer_lunge` |
| `phantom_bride` | `chase_choir` | `footsteps_fabric` | `ghost_whoosh` |
| `shade` | `chase_hum` | `footsteps_shuffle` | `killer_lunge` |
| `thornmother` | `chase_slasher` | `mob_thorn_creak` | `killer_lunge` |
| `trapper` | `chase_drums` | `footsteps_chain` | `hook_swing` |

- Hub buttons play `ui_click`. A pending action needs server confirmation for `quest_claimed` or `shop_purchase`. Purchases spend Credits or FP. Sales raise Credits and reduce the sold stack.
- `PlayerSteps` plays `footsteps_soft` locally during grounded movement in the hub and raids, capped at volume 0.12 and 0.22 seconds per step, at least 0.4 seconds apart.
- Ordinary doors use `door_creak`. Forced doors use `door_slam`. The Bride signals a blink with `bride_blink`, the Shade reacts to light with `shade_flicker`, and traps use `trap_arm` and `trap_snap`.
- Player swings vary by weapon family. Mob impacts use `mob_hit`. Loot uses `pickup` and `item_drop`. Container cues are listed below.
- The raid HUD plays `flashlight_click`, `battery_low`, `extract_beep` and `extract_done`. Map ambience comes from the place configuration.

## 2. Remaining gaps

Thornmother still shares the Masked Slasher's chase sound (`chase_slasher`) and attack sound (`killer_lunge`). The Shade now has its own attack, `shade_swipe`. Player steps use one surface clip.

## 3. Original sound brief (historical)

The following requests predate the uploads and wiring in section 1.

### 3.1 Per-killer identity

| Killer | Slot | Proposed key | Search terms | Vol | Loop |
|---|---|---|---|---|---|
| Masked Slasher | chase | *chase_slasher* | "Horror String Rise", "Stinger Strings Tension" | 0.7 | no |
| | footsteps | (keep `killer_footsteps`) | | | |
| | attack | (keep `killer_lunge`) | | | |
| The Butcher | chase | *chase_butcher* | "Low Drone Industrial", "Metal Scrape Drone" | 0.7 | no |
| | footsteps | *footsteps_heavy* | "Footsteps Heavy Boots Concrete", "Foot Stomp Heavy" | 0.8 | no |
| | attack | *cleaver_swing* | "Heavy Metal Swoosh", "Cleaver Chop" | 0.85 | no |
| The Clown | chase | *chase_calliope* | "Carnival Organ", "Calliope Music Detuned" | 0.6 | no |
| | footsteps | *footsteps_squeak* | "Squeaky Shoe", "Rubber Squeak Step" | 0.5 | no |
| | attack | *mallet_hit* | "Mallet Hit Wood", "Rubber Mallet Impact" | 0.8 | no |
| The Killer Doll | chase | *chase_music_box* | "Music Box Detuned", "Toy Piano Eerie" | 0.6 | no |
| | footsteps | *footsteps_tiny* | "Porcelain Clink", "Small Footsteps Wood" | 0.4 | no |
| | attack | *scissors_snip* | "Scissors Snip", "Scissors Cut" | 0.8 | no |
| The Phantom Bride | chase | *chase_choir* | "Ghostly Choir", "Whisper Choir Reverse" | 0.6 | no |
| | footsteps | *footsteps_fabric* | "Cloth Rustle", "Fabric Drag" | 0.35 | no |
| | attack | *ghost_whoosh* | "Whoosh Ghostly", "Air Whoosh Low" | 0.8 | no |
| | **signature: blink tell** | *bride_blink* | "Whisper Reverse", "Breath Reverse Ghost" | 0.85 | no |
| The Shade | chase | *chase_hum* | "Electrical Hum Drone", "Buzz Electric Low" | 0.6 | no |
| | footsteps | *footsteps_shuffle* | "Shuffle Feet", "Footsteps Drag" | 0.5 | no |
| | attack | (keep `killer_lunge`) | | | |
| | **signature: turns toward a light** | *shade_flicker* | "Light Flicker Buzz", "Fluorescent Flicker" | 0.7 | no |
| The Trapper | chase | *chase_drums* | "Tribal Drum Slow", "Percussion Heartbeat Low" | 0.7 | no |
| | footsteps | *footsteps_chain* | "Chain Rattle", "Chains Walk" | 0.6 | no |
| | attack | *hook_swing* | "Metal Hook Swing", "Chain Whip" | 0.85 | no |
| | **signature: trap arms** | *trap_arm* | "Mechanism Click Metal", "Latch Click" | 0.7 | no |
| | **signature: trap snaps** | *trap_snap* | "Bear Trap Snap", "Metal Clang Snap" | 1.0 | no |

The trap snap also needs a framework hook to play at the trap, such as `ctx.playSoundAt(name, pos)` (lead).

### 3.2 Event sounds

| Event | Proposed key | Search terms | Category | Vol | Loop | Plays from |
|---|---|---|---|---|---|---|
| item drop | *item_drop* | "Bag Drop Floor", "Backpack Drop" | ui | 0.6 | no | inventory drop (server, at the player) |
| flashlight click | *flashlight_click* | "Flashlight Switch Click", "Switch Click Small" | foley | 0.5 | no | flashlight toggle (client) |
| battery low | *battery_low* | "Electronic Beep Low", "Low Battery Beep" | ui | 0.4 | no | HUD when the battery is under 20% (client) |
| extract countdown, final tick | *extract_done* | "Clock Tick Final", "Beep Long Confirm" | ui | 0.6 | no | `RaidHud` at 0 (client) |
| hub UI click | *ui_click* | "Button Click UI", "Click Soft Plastic" | ui | 0.4 | no | hub panels (client) |
| quest claimed | *quest_claimed* | "Chime Success", "Bell Ding Positive" | ui | 0.6 | no | `FactionPanel` claim (client) |
| shop purchase | *shop_purchase* | "Coins Drop Pile", "Coin Jingle" | ui | 0.6 | no | `FactionPanel` buy/sell (client) |
| door slam | *door_slam* | "Door Slam Wood", "Door Close Hard" | world | 0.9 | no | `Doors` when a killer opens a door (server) |

## 4. Verification

The method is the one in the header of `Sounds.luau`, and `studio/tools/verify_audio.py` re-checks every id. For each candidate id:

1. `economy.roblox.com/v2/assets/<id>/details` must return `AssetTypeId` 3 (Audio), `IsPublicDomain` true, and Creator `ProSoundEffects` (user 7462895450).
2. `apis.roblox.com/toolbox-service/v1/items/details?assetIds=<id>` must return artist "Pro Sound Effects" and `isVerifiedCreator` true.

**Update 2026-12-04:** the Pro Sound Effects lookup was still not possible, so every sound in §3 was instead generated procedurally and uploaded by us as our own Audio assets (CC0, all approved). Ids, source, license and what each sound is wired to are in [`audio-assets.md`](audio-assets.md). They are simple placeholders: if a better Pro Sound Effects match is verified later, swap the id in `Sounds.luau`.

**Original note (OT-027):** no new ids were added in OT-027. The session that wrote this plan could not reach either endpoint: its network proxy refused `economy.roblox.com` (HTTP 403, "no rule allows this host"). An unverified id must not go in, so every sound in §3 was listed without one. To add Pro Sound Effects ones later:
- look each one up with the search terms (Creator Store, creator ProSoundEffects);
- check both endpoints and note the results next to the key here;
- add the entry to `Sounds.luau` with `name`, `category`, `use`, `volume` and `looped`;
- run `python3 studio/tools/verify_audio.py`.

## Container Search hooks (OT-118)

| Sounds key | Brief | Volume |
| --- | --- | ---: |
| `container_open_wood` | A short wood scrape and hinge tick, not a heavy impact. | 0.35 |
| `container_open_metal` | A small latch click followed by a quick, dry metal swing. | 0.32 |
| `container_safe_unlock` | One distinct lock click, then a low door movement; no prolonged rattle. | 0.36 |
| `container_rummage` | A quiet seamless rustle loop, local to the holding player; no alert cue. | 0.18 |

Ids were filled on 2026-12-06 after procedural CC0 uploads were approved; see [`audio-assets.md`](audio-assets.md).
The actual search noise used by killers is unchanged.
