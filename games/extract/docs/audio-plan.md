# Audio plan

Audit of what Rifters plays today, the gaps, and the sounds we want next (OT-027). Sounds are looked up by name in [`Sounds.luau`](../shared/src/shared/Sounds.luau); nothing hard-codes an id. **Wiring a sound into a killer, `SoundFx` or the UI is lead work.** This plan only names what is wanted.

## 1. What is audible today

All 14 entries in `Sounds.luau` are referenced. The test `sounds: coverage report` in `tests/run.luau` prints any entry that becomes unreferenced.

| Sound | Category | Vol | Loop | Used by |
|---|---|---|---|---|
| `town_ambience` | ambience | 0.35 | yes | map `ambience` of `slasher_town` and `forest_cabin` (via `Atmosphere.apply` → `SoundFx.ambience`) |
| `town_day` | ambience | 0.25 | yes | hub: `HubServer` → `Atmosphere.apply("daylight", { "town_day" })` |
| `wind` | ambience | 0.25 | yes | map `ambience` of `slasher_town` and `forest_cabin` |
| `footsteps_soft` | foley | 0.6 | no | killer footsteps: `killer_doll`, `phantom_bride` (`KillerAI`, `sounds.footsteps`) |
| `killer_footsteps` | foley | 0.7 | no | killer footsteps: `butcher`, `carnival_clown`, `masked_slasher`, `shade`, `trapper` |
| `door_creak` | world | 0.8 | no | `Doors` (open/close); `phantom_bride` blink tell (`abilities.blink.tellSound`) |
| `chase_stinger` | music | 0.7 | no | **every killer's** `sounds.chase`, sent to the hunted player's client by `KillerAI` (`KillerChase` remote) |
| `clown_laugh` | killer | 0.9 | no | ability `laugh` (`carnival_clown`) |
| `doll_music_box` | killer | 0.6 | no | ability `music_box` (`killer_doll`) |
| `weapon_swing` | combat | 0.7 | no | `Melee` (player swings); killer attack of `carnival_clown`, `killer_doll`, `trapper` |
| `weapon_hit` | combat | 0.9 | no | `Melee` (a weapon hits a killer) |
| `killer_lunge` | killer | 0.8 | no | killer attack of `butcher`, `masked_slasher`, `phantom_bride`, `shade` |
| `pickup` | ui | 0.6 | no | `RaidManager` (loot picked up); ability `traps` (the arming click) |
| `extract_beep` | ui | 0.5 | no | `RaidHud` extract countdown (client) |

### Categories

The test enforces this set: `ambience`, `foley`, `world`, `music`, `killer`, `combat`, `ui`. To add a category, add it here and to `SOUND_CATEGORIES` in the test.

## 2. Gaps

- **No killer has its own chase sound.** All seven play `chase_stinger` (a piano sting), so a chase sounds the same whoever is hunting you.
- **Footsteps come in two flavours.** Five killers share `killer_footsteps` (a foot stomp); the Doll and the Bride share `footsteps_soft`.
- **Attacks come in two flavours.** `killer_lunge` (a knife scrape) is used by four killers, including the Butcher's cleaver and the Shade. Three killers reuse the *player's* `weapon_swing`, so a survivor cannot tell their own swing from a killer's attack.
- **Signature cues are borrowed.**
  - **Bride:** her blink tell reuses `door_creak`, which players also hear from every door.
  - **Trapper:** a trap arms with `pickup`, the same sound as looting. The snap has no sound at all, because `ctx.playSound` plays only at the killer (see the OT-007 PR); it is only an AI noise ping.
  - **Shade:** it has no cue.
- **Missing event sounds:** item drop, flashlight click, battery low, hub UI click, quest claimed, shop purchase, door slam. The extract countdown has `extract_beep`, but its final "extracted" tick does not.

## 3. Wanted sounds

Every wanted sound should come from the Pro Sound Effects library on the verified `ProSoundEffects` account (§4). The search terms are what to type in the Creator Store audio search, filtered to that creator. Names in *italics* are the proposed `Sounds` keys.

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
