# OT-250 — LitRPG research: Neon Spire (unified Sci-Fi / Cyberpunk, post-launch)

**Document type:** Research and original design proposals
**Status:** Research only. Proposals are not decisions: the lead reviews them and sys_owner approves anything before it becomes a decision or a listing.
**Realm:** Neon Spire (D163, named D165), post-launch. Keep proposals light.
**Factions (two rivals, D164):** the **Orbital Salvage Union** (`scifi`, Unit K-7, Salvage Quartermaster; ranks Drifter to Void Captain) and the **Neon Syndicate** (`cyberpunk`, Vex, Fixer; ranks Unknown Signal to Neon Insider). Ids and data stay unchanged.
**Region arc:** lower tiers (cyberpunk): neon megacity streets, the undercity, corporate towers. Then a spaceport or orbital elevator. Upper tiers (sci-fi): derelict stations, mech bays, off-world labs.
**Content rating:** Roblox 13+ Moderate. No gore (defeated machines power down or scatter into sparks; no body horror); alcohol-free; no drug framing (healing items are patches and cells, not "stims" taken for a high); no real-world hacking instructions. Faction progression stays slow.
**Companion docs:** [`classes.md`](../../games/extract/docs/classes.md) (Void Salvager and Circuit Adept, both locked), [`maps_genres.md`](../../games/extract/docs/maps_genres.md) §1.4, quest research OT-261 (not written yet).

---

## 1. Sources

Observations only. No names, characters or text are reused.

| # | Title | Author / studio | Kind | Half | Public source |
|---|---|---|---|---|---|
| S1 | *Slumrat Rising* | Warby Picus | Cyberpunk-fantasy LitRPG (web serial, novels) | Cyberpunk | https://www.hoopladigital.com/series/slumrat-rising/30433133224 |
| S2 | *Sigiljack* | Royal Road author | Sci-fantasy cyberpunk progression LitRPG (web serial) | Cyberpunk | https://www.royalroad.com/fiction/124319 |
| S3 | *Dungeon Crawler Carl* | Matt Dinniman | LitRPG with an alien-run game system (novels) | Sci-fi frame | https://mattdinniman.com/book/dungeon-crawler-carl |
| S4 | Cyberpunk 2077 | CD Projekt Red | Open-world cyberpunk RPG (game) | Cyberpunk | https://www.cyberpunk.net/dlc |
| S5 | Warframe | Digital Extremes | Sci-fi looter action game (game) | Sci-fi | https://wiki.warframe.com/w/Void_Relic |
| S6 | Prey (2017) | Arkane Austin / Bethesda | Sci-fi immersive sim on a space station (game) | Sci-fi | https://bethesda.net/en-NZ/news/prey-typhon-guide |

**Rating note:** S3 and S4 are adult works. Only their **structures** (system announcements, tiered loot, fixer gig chains) are studied here; none of their content, tone or imagery fits a 13+ game and none is proposed.

## 2. Notes per source

### S1 — *Slumrat Rising*
- **Items and equipment:** scavenged and patched gear from the bottom of a stacked city; quality rises as the hero climbs.
- **Classes:** a scrappy fighter who builds a path from very little.
- **NPC personalities:** gang bosses, mentors with debts, rivals who become allies.
- **Bosses:** territory holders the hero must outgrow, one level of the city at a time.
- **Mobs:** street threats and the creatures of the undercity.
- **Mechanics:** **vertical progression**: the city's levels are its tiers.
- **Usable for us:** Neon Spire's region arc already climbs. Make the climb literal: **each region tier is higher in the Spire**, from undercity to towers to orbit, so the next region is visibly "up".

### S2 — *Sigiljack*
- **Items and equipment:** tech and sigils combined; skills feel earned rather than bought.
- **Classes:** a street fighter with progression through skill.
- **NPC personalities:** fixers, crews and corporate agents with clear motives.
- **Bosses:** duels against augmented rivals; dungeon-crawl finales.
- **Mobs:** security units, rival crews, strange things below the streets.
- **Mechanics:** dungeon crawling inside a cyberpunk city.
- **Usable for us:** an undercity **raid region as a dungeon**: tight corridors, security drones, a boss room. The Circuit Adept's skills can be "signal" utility (marks, jams, blinks), never damage spells against killers (classes rule).

### S3 — *Dungeon Crawler Carl* (structure only)
- **Items and equipment:** **tiered loot boxes** (bronze to legendary) awarded for feats, with a short announcement.
- **Classes:** chosen from a menu at a milestone, shaped by earlier choices.
- **NPC personalities:** the system itself as a voice.
- **Bosses:** floor bosses that gate the next floor.
- **Mobs:** each floor has a theme and a family of foes.
- **Mechanics:** **floors as tiers**, achievements with rewards, a running announcer.
- **Usable for us:** our LitRPG popups (D95) are the announcer. Neon Spire can use a **calm station AI voice** for them (helpful, never snarky) and **floor-style region gates**: the next region opens when the boss of the last falls (fits D167 personal unlocks).

### S4 — Cyberpunk 2077 (structure only)
- **Items and equipment:** iconic gear as rewards for finishing a fixer's full gig list.
- **Classes:** builds from attributes plus implants.
- **NPC personalities:** **fixers** hand out gigs per district and remember your record.
- **Bosses:** gang leaders and corporate enforcers, often with a non-lethal option.
- **Mobs:** district gangs with distinct looks, security drones, turrets.
- **Mechanics:** **street reputation** unlocks better gigs; gigs per district.
- **Usable for us:** Vex is already a Fixer. The Neon Syndicate's contracts can be **grouped by district** (one board column per region), with a **district reward** for finishing them all. Implants become **"rigs"**: worn gear (visor, gauntlet, boots), not surgery, to stay gore-free.

### S5 — Warframe
- **Items and equipment:** **relics** with tiers that open into a reward table; vaulted relics rotate out.
- **Classes:** suits with four abilities and clear roles.
- **NPC personalities:** a calm guiding voice; syndicates that oppose each other (helping one costs standing with a rival).
- **Bosses:** assassination targets with weak-point phases.
- **Mobs:** factions of soldiers, machines and infested things (the last not suited to us).
- **Mechanics:** rival syndicates; mods slotted into gear.
- **Usable for us:** **sealed data cores** as a Neon Spire valuable: a tier word on the core tells its band, and opening it at the hub rolls from that band (a reskin of an existing roll, not a new economy). **Rival factions** are D164; keep any standing trade-off soft and slow (contracts for one never remove points from the other).

### S6 — Prey (2017)
- **Items and equipment:** a recycler turns junk into crafting stock; a foam gun builds paths and freezes foes.
- **Classes:** human and alien skill trees.
- **NPC personalities:** survivors scattered through the station; voice logs.
- **Bosses:** a huge roaming threat that patrols the station.
- **Mobs:** **mimics** that pose as objects, then strike.
- **Mechanics:** a station with interlocking decks; airlocks and zero-g outside.
- **Usable for us:** a **derelict station region** with sealed decks; salvage maps to our salvage bench (OT-178). A mimic-like mob must be **related to our cast and readable**: a **Decoy Drone** that sits as a supply crate, with a **blinking status light** as its tell, never a jump scare without warning. A roaming station boss fits the "patrol plus telegraph" boss rules.

## 3. Cross-source findings

1. **Climb is the progression** (S1, S3): Neon Spire's regions should go **up**, and the UI can show the floor.
2. **A fixer with districts** (S4) fits Vex; **a quartermaster with docks and decks** fits K-7.
3. **Tiered sealed rewards** (S3, S5) are readable and fun; reskin our existing rolls rather than add an economy.
4. **Rival factions** (S5, D164) work best with a soft trade-off and slow ranks.
5. **Machines and drones** suit a gore-free Realm: they power down, spark and scatter.

## 4. The bridge: carrying players from megacity to orbit

| Step | Region tier | Faction lead | What carries the player up |
|---|---|---|---|
| 1 | Neon streets (low) | Neon Syndicate | Vex's first district gigs; common rigs; Pocket Cells |
| 2 | Undercity (low to mid) | Neon Syndicate | A dungeon-style region; first data cores; Neon Baton |
| 3 | Corporate towers (mid) | both | The towers hold the **elevator access key**: a quest item the Syndicate steals and the Union needs |
| 4 | Spaceport / orbital elevator (mid to high) | Orbital Salvage Union | The handover: K-7's first dock shifts; the elevator ride is the region's extract |
| 5 | Derelict stations, mech bays, off-world labs (high) | Orbital Salvage Union | Deep salvage, Arc Cutter, sealed decks, the station boss |

The **elevator access key** is the shared beat: both rival factions want it, and the player decides who gets it (a choice of contract, not a loss of points).

## 5. Proposals

### 5.1 Loot tiers

| Proposal | Detail | Fits |
|---|---|---|
| **Sealed data cores** | Three cores, Common, Rare and Epic (plain rarity words, D95). Opening one at the hub rolls a Neon Spire item of that band. Found in raids only: never sold for Robux, never a paid random box | Loot tiers (S3, S5) |
| **Floor-flavoured valuables** | Street: neon sign tube, transit pass; undercity: cracked server blade; towers: corporate keycard; orbit: hull plate fragment, star chart chip | Loot tiers by region band |
| **Rigs, not implants** | Worn gear slots (visor, gauntlet, boots) with small stats; never surgery or body parts | Items, 13+ |
| **No drug framing** | Keep `nano_patch` and `pocket_cell` as patches and cells; no "stims" | 13+ |

### 5.2 Classes

Both classes stay locked until Neon Spire has a map, a base template and an essence (classes.md).

| Proposal | Detail | Fits |
|---|---|---|
| **Circuit Adept: signal utility** | Signature skill drafts: **Jam** (a drone pauses briefly), **Tag** (marks a foe for the team), **Blink Step** (short dash). Utility only | Classes (S2, S4) |
| **Void Salvager: salvage utility** | **Cutter Beam** (opens sealed crates faster), **Mag Boots** (holds ground against knockback), **Tether** (pulls loot from a short distance) | Classes (S6) |
| **Base template** | A shared "Signal" base skill unlocked by the Realm's essence, so either class can pick it up (D104 pattern) | Classes |

### 5.3 Factions and NPCs

| Proposal | Detail | Fits |
|---|---|---|
| **Vex's district board** | Contracts grouped by district; finishing a district's set gives a cosmetic (a neon trim) | Faction, NPCs (S4) |
| **K-7's deck board** | Contracts grouped by station deck; finishing a deck's set gives a cosmetic (a hull decal) | Faction, NPCs |
| **Station AI voice** | A calm, helpful AI reads LitRPG popups in Neon Spire. Never snarky or mocking | NPCs (S3, S5 voice) |
| **Soft rivalry** | A contract for one faction never removes points from the other. The rivalry is flavour, shared beats (the elevator key) and separate shops | Factions, D164, slow progression |
| **Two supporting NPCs** | An undercity tinker (repairs rigs) and a dockmaster at the elevator | NPCs |

### 5.4 Mob and boss rules

| Proposal | Detail | Fits |
|---|---|---|
| **Patrol Drone** | Common mob for streets and towers; scans with a visible cone; sparks and drops when beaten | Mobs |
| **Decoy Drone** | Poses as a supply crate; a blinking status light is its tell; related to the Patrol Drone (D124) | Mobs (S6, readable) |
| **Tower Enforcer (boss, towers)** | Shield phase, then a weak-point phase on its power pack; every slam telegraphed | Bosses (S4, S5) |
| **Hull Crawler (station mob)** | A maintenance bot gone wrong that clings to walls; related to the drone family | Mobs |
| **Deck Warden (boss, stations)** | A large maintenance mech that patrols decks; a long wind-up and a slow turn; sealed doors as arena | Bosses (S6) |
| **No infestation imagery** | Machines only; no flesh, parasites or body horror (horror lives in Lantern's Rest) | 13+, genre lines |

## 6. Recommended direction

Make Neon Spire a **climb**: districts with a fixer at the bottom, decks with a quartermaster at the top, and the elevator key as the bridge. Use **sealed data cores** for readable tiered rewards, **rigs** instead of implants, and a **machine-only** cast so every defeat is gore-free.

## 7. Approval boundary

Everything in sections 4 and 5 is a proposal for a post-launch Realm. Each new item, mob, boss, skill and NPC needs its own owner-approved listing. Nothing here changes code or data.
