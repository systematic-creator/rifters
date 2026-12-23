# OT-261 — Quest research: Neon Spire (unified Sci-Fi / Cyberpunk, post-launch)

**Document type:** Research and original quest proposals
**Status:** Research only. Proposals are not decisions: the lead reviews them and sys_owner approves anything before it becomes a decision or feeds OT-262.
**Realm:** Neon Spire (D163, named D165), post-launch. Proposals are kept light.
**Factions (two rivals, D164):** the **Neon Syndicate** (`cyberpunk`, vendor Vex, Fixer) and the **Orbital Salvage Union** (`scifi`, vendor Unit K-7, Salvage Quartermaster). Ids and data stay unchanged.
**Region arc (working direction, `maps_genres.md` §1.4):** neon megacity streets, the undercity and corporate towers (cyberpunk, lower tiers); a spaceport or orbital elevator; then derelict stations, mech bays and off-world labs (sci-fi, higher tiers). Region names and bosses are not designed yet; the region names below are working labels.
**Content rating:** Roblox 13+ Moderate. No gore (machines power down and scatter into sparks; no body horror or infestation); alcohol-free; no drug framing; no real-world hacking steps. Player-facing names are Rifters and Credits. Faction progression stays slow.
**Companion doc:** [`scifi-cyberpunk.md`](scifi-cyberpunk.md) (OT-250, LitRPG research), whose proposed mobs and bosses these chains reuse.

---

## 1. Sources

Observations only. No names, characters, scenarios or text are taken from these works; everything in section 3 is an original take.

| # | Title | Author / studio | Kind | Public source |
|---|---|---|---|---|
| S1 | *Slumrat Rising* | Warby Picus | Cyberpunk-fantasy LitRPG (web serial, novels) | https://www.hoopladigital.com/series/slumrat-rising/30433133224 |
| S2 | *Dungeon Crawler Carl* | Matt Dinniman | LitRPG with an alien-run game system (novels) | https://mattdinniman.com/book/dungeon-crawler-carl |
| S3 | Cyberpunk 2077 | CD Projekt Red | Open-world cyberpunk RPG (game) | https://www.cyberpunk.net/dlc |
| S4 | Warframe | Digital Extremes | Sci-fi looter action game (game) | https://wiki.warframe.com/w/Void_Relic |
| S5 | Prey (2017) | Arkane Austin / Bethesda | Sci-fi immersive sim on a space station (game) | https://bethesda.net/en-NZ/news/prey-typhon-guide |

**Rating note:** S2 and S3 are adult works. Only their **quest structures** are studied here; none of their content, tone or imagery fits a 13+ game and none is proposed.

## 2. Notes per source (quest lessons)

### S1 — *Slumrat Rising*
- **Quest shape:** a climb out of the bottom of a stacked city; each level up the city is a new set of jobs and a new boss.
- **Lesson for us:** the main questlines should **go up**: undercity first, then towers, then orbit. Each line's finale opens the next region for that player (D167).

### S2 — *Dungeon Crawler Carl* (structure only)
- **Quest shape:** floors with a boss that gates the next floor; a system voice announces feats and rewards.
- **Lesson for us:** a calm station AI voice can read LitRPG popups (proposed in OT-250). A quest-boss step is the **gate** of a region's line.

### S3 — Cyberpunk 2077 (structure only)
- **Quest shape:** fixers hand out gigs per district; finishing a fixer's full set pays a unique reward; some gigs have a non-violent route.
- **Lesson for us:** Vex is a Fixer. Vex's lines read as **gigs**: short, practical, district by district. Our objective types already allow non-combat steps (escort, scavenge, capture: carry out).

### S4 — Warframe
- **Quest shape:** rival syndicates; missions that ask you to **defend** a point or **extract** a target; quest bosses with shield and weak-point phases.
- **Lesson for us:** the two rival factions can share one beat (a key both want) without one costing points with the other. Station bosses suit **shield, then weak point**.

### S5 — Prey (2017)
- **Quest shape:** a derelict station of sealed decks; power must be restored deck by deck; voice logs tell what happened; things are not what they seem.
- **Lesson for us:** a **derelict station line** where each step restores a system (power, air, lights). The "not what it seems" beat becomes the **Decoy Drone** with a readable tell, never an unwarned jump scare.

## 3. Proposed quest chains

All chains use the contract shape in `quests.md` section 3 (`tier = "line"`, one step at a time, rank-gated) and only the Bible's objective types: **eliminate, capture (hold a zone / carry an item out), survive while hunted, defend, escort, scavenge, quest boss**. Every beat is 140 characters or fewer.

**Rewards (all chains).** Every step pays the D118 template: about **150 to 250 Credits, 5 to 15 of one material, and 1 item in a Common to Rare band**, inside the contract caps (3 payouts a day, 600 Credits and 120 CP a day). CP per step is the normal contract CP (**15 to 30**) to the line's own faction. A finale adds **no CP lump**, only a bound unique reward, once per profile. A quest-boss step adds 1 Rift Shard (D109).

**Main questlines (D167).** Chain A is proposed as the undercity's main questline, Chain B as the corporate towers' (it ends at the elevator), and Chain C as the derelict station's. Chain D is a side line in the off-world labs.

Legend: **[E]** exists in the repo data today · **[O]** proposed in OT-250 (`scifi-cyberpunk.md`), not in data · **[N]** new, recommended in section 4.

### Chain A — *Static in the Undercity* (Neon Syndicate; undercity main questline)

Hook: someone is jamming every signal under the streets, and Vex's runners have gone quiet.

| Step | Objective | Beat (≤140 chars) | Enemies and region |
|---|---|---|---|
| 1 | **Scavenge** 4 Pocket Cells [E: `pocket_cell`] | Vex's relays are dark. Bring back four Pocket Cells to power them again. | Patrol Drones [O]; undercity |
| 2 | **Escort** a runner ward [N] to the old transit hub | A runner knows where the jam comes from. Get them to the transit hub safely. | Patrol Drones [O], Decoy Drones [O]; undercity |
| 3 | **Capture: hold** the transit relay 30 s | Hold the relay while Vex traces the jam. Keep the drones off the console. | Patrol Drone waves [O]; undercity |
| 4 | **Eliminate** 6 Decoy Drones [O] | The jam hides in crates that are not crates. Watch for the blinking light. | Decoy Drones [O]; undercity |
| 5 | **Quest boss**: defeat the Jammer Rig [N] | The jamming rig wakes up and fights back. Drop its shields, then cut its core. | Jammer Rig [N]: shield phase, then a core weak point |

Finale: bound title **"Clear Signal"** and a bound **neon trim** cosmetic [N]. Finishing this line opens the corporate towers (D167). The rig powers down in a shower of sparks.

### Chain B — *The Elevator Key* (both factions; towers main questline, the bridge)

Hook: the orbital elevator needs an access key, and it sits in a corporate tower. Vex wants it sold; K-7 wants it used.

| Step | Objective | Beat (≤140 chars) | Enemies and region |
|---|---|---|---|
| 1 | **Scavenge** 3 corporate keycards [N] | The tower doors open for keycards. Lift three from the lower offices. | Patrol Drones [O]; towers |
| 2 | **Survive while hunted** for 2 windows | Tower security has your scent. Stay ahead of the sweep until the lifts reset. | Tower Enforcer [O] hunts the squad; towers |
| 3 | **Defend** the lift shaft, 3 waves | Hold the lift while it climbs. Security sends drones up the shaft. | Patrol Drone waves [O]; towers |
| 4 | **Quest boss**: defeat the Tower Enforcer [O] | The Enforcer guards the vault floor. Break its shield, then hit the power pack. | Tower Enforcer [O]: telegraphed slams, then a weak point |
| 5 | **Capture: carry out** the elevator key [N] | The key is yours. Choose who gets it: Vex's buyers or K-7's dock crews. | Patrol Drones [O]; towers to spaceport |

**The choice:** step 5 is two variants of one contract, one for each faction. Either gives the same reward to the chosen faction; **neither removes points from the other** (slow, soft rivalry). Both open the spaceport and the elevator ride. Finale: bound title **"Keyholder"** and a bound **elevator-pass** badge cosmetic [N].

### Chain C — *Dead Decks* (Orbital Salvage Union; derelict station main questline)

Hook: a station went silent mid-shift. K-7 wants its salvage, and its black box, before anyone else.

| Step | Objective | Beat (≤140 chars) | Enemies and region |
|---|---|---|---|
| 1 | **Scavenge** 3 coupling parts [N: `coupling_part`] | The station is dark. Pull three power couplings so the decks wake up. | Hull Crawlers [O]; derelict station |
| 2 | **Capture: hold** the reactor deck 30 s | Hold the reactor deck while the couplings seat. The lights come back deck by deck. | Hull Crawlers [O], Decoy Drones [O] |
| 3 | **Escort** a salvage drone ward [N] to the cargo bay | K-7's salvage drone maps the bay. Walk it through the dark corridors. | Hull Crawlers [O]; derelict station |
| 4 | **Survive while hunted** for 2 windows | Something big is patrolling the decks again. Keep moving until the doors unseal. | Deck Warden [O] hunts; derelict station |
| 5 | **Quest boss**: defeat the Deck Warden [O] | The Deck Warden guards the black box. Wait for the wind-up, then strike. | Deck Warden [O]: long wind-up, slow turn |

Finale: bound title **"Deck Walker"** and a bound **hull decal** cosmetic [N]. Finishing this line opens the mech bays (D167). Names avoid clashing with existing contract ids (`black_box`, `power_couplings` stay contract ids; the chain uses quest items with distinct ids).

### Chain D — *Lights in the Lab* (Orbital Salvage Union; off-world labs side line)

A gentler, curious line: a research lab left its experiments running.

| Step | Objective | Beat (≤140 chars) | Enemies and region |
|---|---|---|---|
| 1 | **Eliminate** 6 lab drones | The lab's cleaning drones lock everyone out. Shut down six of them. | Patrol Drones [O] (lab variant); off-world lab |
| 2 | **Scavenge** 3 sample canisters [N] | The lab left samples in cold storage. Bring three canisters to K-7. | Hull Crawlers [O]; off-world lab |
| 3 | **Defend** the lab's beacon, 3 waves | Hold the beacon while it calls the Union's ship. Drones swarm the signal. | Drone waves [O]; off-world lab |
| 4 | **Capture: carry out** the lab core [N] | The lab core holds years of research. Carry it to the extract intact. | Decoy Drones [O]; off-world lab |

Finale: bound title **"Lab Light"** and a bound **orbit trail** cosmetic [N].

## 4. Recommendations (new items, mobs and bosses)

New entries are proposals only and need their own owner-approved listings. Values follow the existing `scifi` and `cyberpunk` bands in `ItemDb`.

| Id (suggested) | Kind | Role | Rarity / value band | Region | Why it fits this Realm |
|---|---|---|---|---|---|
| `jammer_rig` | Quest boss (machine) | Chain A step 5 | Quest-boss variant | Undercity | A machine boss suits the gore-free Realm; related to the drone family (D124) |
| `runner_ward` | Escort ward (NPC config) | Chain A step 2 | n/a | Undercity | Vex's runners are the Syndicate's street face |
| `corporate_keycard` | Valuable / quest item | Chain B step 1 | Uncommon, cyberpunk band | Towers | Also proposed as a tower valuable in OT-250 |
| `elevator_key` | Quest item (bound) | Chain B step 5 | Quest, 0 C | Towers | The bridge beat between the two halves |
| `coupling_part` | Quest item (bound) | Chain C step 1 | Quest, 0 C | Derelict station | Distinct from the `power_couplings` contract id |
| `salvage_drone_ward` | Escort ward (NPC config) | Chain C step 3 | n/a | Derelict station | A Union tool, not a person, so the escort reads as salvage work |
| `sample_canister` | Quest item (bound) | Chain D step 2 | Quest, 0 C | Off-world lab | Curiosity, not horror |
| `lab_core` | Quest item (bound) | Chain D step 4 | Quest, 0 C | Off-world lab | A carry-out goal with a clear story |
| Cosmetics: neon trim, elevator-pass badge, hull decal, orbit trail | Bound cosmetics | Finales | Unique | n/a | One per line, once per profile |
| Titles: "Clear Signal", "Keyholder", "Deck Walker", "Lab Light" | Titles | Finales | Unique | n/a | Recognition rather than power |

**Already in the repo data [E]:** `pocket_cell` (Neon Syndicate exclusive), plus `nano_patch`, `neon_baton`, `arc_cutter` and the `beam_ion` and `beam_magenta` cosmetics that the chains' item rolls can reach. All seven objective types exist.

**Proposed in OT-250 [O], not in data:** Patrol Drone, Decoy Drone, Hull Crawler, Tower Enforcer, Deck Warden. No Neon Spire mob or boss is in data yet, and the Realm has no map, so every chain is post-launch.

## 5. Systems touched

| Chain / recommendation | Quests | Factions | Items | Mobs | Bosses | Economy |
|---|---|---|---|---|---|---|
| A *Static in the Undercity* | 5-step line; undercity main questline (D167) | Neon Syndicate CP, 15 to 30 per step | `pocket_cell` [E]; `runner_ward` [N] | Patrol and Decoy Drones [O] | Jammer Rig [N] | Template rewards inside the caps; +1 Rift Shard |
| B *The Elevator Key* | 5-step line; towers main questline (D167); a faction choice at step 5 | The chosen faction's CP; never a loss for the other | `corporate_keycard`, `elevator_key` [N] | Patrol Drones [O] | Tower Enforcer [O] | As above; +1 Rift Shard |
| C *Dead Decks* | 5-step line; derelict station main questline (D167) | Orbital Salvage Union CP | `coupling_part` [N]; `salvage_drone_ward` [N] | Hull Crawlers, Decoy Drones [O] | Deck Warden [O] | As above; +1 Rift Shard |
| D *Lights in the Lab* | 4-step side line | Orbital Salvage Union CP | `sample_canister`, `lab_core` [N] | Drones [O] | none | As above |
| Finale cosmetics and titles | Finale rewards, once per profile | none (no CP lump) | Bound cosmetics [N] | none | none | No Credit value; owner-approved listings |

## 6. Open questions for the lead

1. **The faction choice** in Chain B step 5 needs two contract variants that share one quest item. Is a one-time choice per profile acceptable, or should both variants be playable (one after the other)?
2. **Region names** are working labels. Once the owner names Neon Spire's regions, the chains take those names.
3. Titles are not a system yet. If they are out, finales fall back to bound cosmetics only.
