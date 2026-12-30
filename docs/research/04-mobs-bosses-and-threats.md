# 04 — Mobs, bosses and threats: tiers, rosters, pressure and enemy scaling

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D235 Shared mob limit.** Each map has **one shared mob limit** for ambient and challenge mobs.
> - **D244 No forced boss lures.** **Forced boss lures are removed** and encounters rely on exploration. Replaces D35's timed lure. *Design note:* the combat spec keeps the opt-in "survive while hunted" objective working, since only forced lures were removed.
> - **D245 First enemies.** Build the **Warden and the Rust Junction mobs** first.

**Target file:** `docs/research/04-mobs-bosses-and-threats.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `02fbffc`, Game Bible rev 49, and the first three reports of this research pass. This report responds to sys_owner's request for a full research pass. New features remain on hold until the pass ends and sys_owner signs off. All new numbers and names below are proposals.

## Summary

- Implement the approved tier-specific knockdowns, respawns and squad scaling first. Every boss still runs the old D31 loop.
- Keep mobs weak and unable to kill a player alone (D30). Keep the living-mob limits, but count ambient, follower and challenge mobs against **one shared budget**.
- Keep D35 pressure, and coordinate it with challenges, boss fights and extraction so threats do not all pile onto one player.
- Rust Junction is live but has no region boss of its own in the map data. Fill that gap, then build the fantasy roster before Sundered Realm opens.
- Keep existing level scaling and time-of-day rules until the first tier 2 region opens.

## 1. What ships today versus what the docs say

Paths below are relative to `games/extract/` unless noted.

| Area | Built code | Documents |
| --- | --- | --- |
| Knockdowns | `shared/src/shared/KillerKnockout.luau` and `Config.Knockout`: every boss can be knocked out three times for 20 s each and dies on the fourth deplete; respawn is 300 s | D69, D70, D108: elites fall after one or two knockdowns; bosses revive once, quest bosses twice, region bosses three times. Only elites respawn |
| Squad scaling | No application of boss health by squad size found | D72, D85: +25% health per extra player, except elites and mobs |
| Leaders | No leader and follower groups found in the boss AI | D92, D97, D98 define leaders, followers and scattering |
| Mobs | Six behavior types. At most 3 mobs attack one target. Mobs cannot take a player below 15 health. Lantern's Rest caps ambient mobs at 14, Rust Lands at 10 | D30 and Bible 3.4 match these basics |
| Challenges | Up to 6 challenge mobs alive at once, counted separately by the challenge server (`RiftChallengeServer.luau`). Its elite is a copied mob with ×1.6 health and ×1.2 damage | D124: higher-tier enemies are new, related creatures, not copies |
| Roster | Thornmother has data and is placed in Forest Cabin. Wacky World enemies have data and entries in an unregistered cartoon map. The unregistered Sundered Realm map uses horror stand-ins | Bible 5 still leaves Thornmother's behavior and stats open. Bible 15 says Wacky World has no roster data |

## 2. Reference comparison — verified facts

| Game | Verified mechanics | Lesson for Rifters (proposal) |
| --- | --- | --- |
| **Diablo IV** | Elites receive random affixes and are accompanied by weaker minions. An elite can have up to 4 affixes [1] | Use small leader groups, but keep Rifters elites as distinct creatures under D124 |
| **Deep Rock Galactic** | Swarms temporarily increase spawning. Their delays depend on difficulty, and some swarm conditions suppress them while certain large enemies are alive. Player actions can also trigger swarms [2] | Separate automatic pressure from player-started challenges, and avoid overlapping major threats |
| **Monster Hunter Rise** | One large monster visibly shows its enraged state. Its stronger attacks have visible or audible warnings, and some leave openings for the player [3] | Make each revival a visibly different phase with readable attacks |
| **Left 4 Dead 2** | An automated director changes the situation according to player performance [4]. In the series' first game, the director controls pacing, enemies and items using each player's situation [5] | Vary pressure by the squad's condition, without changing enemy speed or telegraphs |

## 3. Tiers — proposal

Keep the four tiers from D67. All bosses remain killable. Follow D124, D133 and D134: a higher-tier creature is related to a lower one but has its own design.

| Tier | Final death | Respawn (D70) | Health by squad: 1 / 2 / 3 / 4 players (D85) | Proposed role |
| --- | --- | --- | --- | --- |
| Mob | One health bar | Ambient respawn | 1 / 1 / 1 / 1 | Teach attacks, guard loot, provide short fights |
| Elite | 1 knockdown at 750 base health or less; 2 at 751 or more | 5 minutes | 1 / 1 / 1 / 1 | Optional guard of a building or cache; some lead 2–3 mobs |
| Boss | 2 knockdowns (one revival) | None in that raid | 1 / 1.25 / 1.5 / 1.75 | Roaming pressure |
| Quest boss | 3 knockdowns (two revivals) | None in that raid | 1 / 1.25 / 1.5 / 1.75 | Replaces only its own region's region boss (D100, D114) |
| Region boss | 4 knockdowns (three revivals) | None in that raid | 1 / 1.25 / 1.5 / 1.75 | Optional climax; guards the genre legendary (D71) |

- Keep the existing 20 s knockout initially. Three knockouts alone take 60 s in a region-boss fight, which limits the 80–120 s target proposed in the combat report. Measure the fight before changing it. **Owner option:** shorten later knockouts to 10 s.
- Make revival phases differ by showing a distinct pose or glow and by choosing among the boss's existing attacks. Do not change the approved revival limits.
- Fix squad scaling from the number of players at deployment, consistent with how enemy levels use the starting squad. Do not shrink health when a player leaves.
- Build leader groups from the existing mob budget. When a leader falls, followers scatter for 10 s and then act normally (D98).
- Replace challenge elite copies with a visibly different, distantly related design, or label the current ones clearly as a different, lower-rank threat. Keep challenge mobs subject to mob limits; check that the ×1.2 damage does not exceed the mob cap.
- Keep the legendary challenge boss as an exceptional encounter that disappears after one knockdown. Show a distinct label so players do not confuse it with the region's persistent boss.
- Changing knockdown counts changes knockout payouts in Credits and FP. Run the encounter and economy simulations before release, and preserve the existing payout caps.

## 4. Mobs — proposal

Keep D30's mob rules. The 15-health floor makes solo exploration and stealth mistakes recoverable, while bosses remain the lethal threat. **Owner option:** allow selected elite-led mobs or late-tier mobs to kill players; this would change D30.

| Setting | Current | Proposed |
| --- | --- | --- |
| Ambient alive cap | Lantern's Rest 14; Rust Lands 10; Forest Cabin region data lists 8 | Keep map values |
| Config ceiling | `MaxAlive` is 20; default is 14 | Use 20 as a **combined** ceiling for all mobs on a map |
| Combined alive mobs | Ambient cap plus up to 6 challenge mobs | Ambient and challenge mobs share the map's cap. Start this by delaying ambient spawns during a challenge |
| Raid total | Lantern's Rest 36; Rust Lands 26; Forest Cabin region data lists 20 | Keep initially; measure how often ambient spawning exhausts the budget before the raid ends |
| Attackers per player | At most 3 | Keep 3 |
| Pack size | Gremlins 3–5; Dust Coyotes 2; most others single | Keep existing packs. New packs: **1–2** for guards, **2–3** for circlers and ambushers, **3–5** for weak swarmers |

Proposed roles use the six existing behaviors:

- **Blocker** (guard, shambler): slow, heavy, avoidable by stepping aside.
- **Flanker** (circler, ambusher): pressures a player who stands still.
- **Disruptor** (pack thief, drifter): steals an item or drains a flashlight.
- Give each live region at least two roles. Where a region has only two mob types, add a third role later rather than adding many similar creatures.

The director reads the top-level map mob settings. Make per-region mob settings consistent: either remove unused regional cap values or document that only the map-wide value applies. Do not add the regional caps together.

If phone performance allows it, test whether squads need more ambient mobs. Do not raise the cap merely because a squad is larger; preserve the current rule that mobs do not scale with squad size unless sys_owner decides otherwise.

## 5. Director and pressure — proposal

Keep D35's lure timing: first at 70–90 s, then every 80–110 s. Lures already stay within a boss's territory reach and skip luring when a boss is close to a player. Add coordination rather than replacing the system.

| Priority | Event | Proposed director rule |
| --- | --- | --- |
| 1 | Player extracting or arriving | Keep arrival hush. Do not start a new lure toward a player who is already in an extraction countdown; an existing pursuer may continue |
| 2 | Boss already fighting the squad | Keep the current rule that suppresses another lure. Delay new ambient spawns near that fight |
| 3 | Rift Challenge running | Keep one challenge at a time. Postpone a due lure until **15 s** after the challenge ends. A nearby boss may still hear challenge noise |
| 4 | D35 lure | Apply after the delays above. Never send a boss beyond its leash. A leashed boss returns home without spawning a replacement |
| 5 | Ambient mobs | Spawn in the existing 40–110 stud ring, out of sight, at most one spawn event every 5 s, within the shared budget |
| 6 | Rift Escalation | Keep added levels and rarer loot for newly spawned enemies. Do not add a separate lure or raise the alive cap |

Additional proposed rules:
- If every living player is below **40 health**, postpone the next lure by **20 s**, once. Always leave an escape route, as Bible 10 requires.
- After a boss fight ends, allow **15 s** before the next scheduled lure affects the same player.
- Stealth players should be able to hear or see an approaching boss. A lure brings a boss toward an area; it should not reveal a hidden player directly.
- Give territorial elites and mobs leashes under D168. Use the existing territory radii and mob senses as starting points; record any new value after a playtest.
- Use the shorter escalation proposed in the core-loop report if sys_owner approves it. These director rules also work with the current escalation.
- Log overlaps: number of times a player faced two bosses, a boss during a challenge, or a boss during extraction, and the resulting deaths.

## 6. Rosters — proposal

| Realm and region | Current state | Region boss | Proposed next step |
| --- | --- | --- | --- |
| **Lantern's Rest — Slasher Town** (live) | Masked Slasher; Clown, Killer Doll, Butcher; Gremlin, Hollowed | Masked Slasher | Add leader groups. Update horror descriptions to match D133 |
| **Lantern's Rest — Forest Cabin** (live) | Thornmother, Phantom Bride; Thornling, Glimmer | Thornmother | Update Bible 5 and 15 to describe the built Thornmother |
| **Lantern's Rest — Hollow Asylum, Lakeside Camp** (planned) | No region boss recorded | Missing | Design original region bosses before opening these regions |
| **Rust Lands — Dust Creek** (live) | Trapper, Shade; Prospector Husk, Dust Coyote | Trapper | Add Husk Foreman (D92, D134) |
| **Rust Lands — Rust Junction** (live) | The shared map lists only the Trapper and Shade, and Prospector Husk and Dust Coyote mobs | Warden approved, not built | **First roster priority:** build the Warden and at least one approved Rust Lands mob, such as Scrap Hound; then Hound Handler |
| **Rust Lands — later regions** (planned) | D139 names five region bosses | Thunderbird, Tommyknocker King, Iron Horse Phantom, Sludge Leviathan, Signal Tyrant | Build with each region, following D138 tiers |
| **Sundered Realm — Ashgrove Keep** (unregistered map) | Horror stand-ins | Hollow Knight approved, not built | Build Hollow Knight, Runebound Sorcerer, Oathbound Guardian, Spectral Sentinel and Animated Guardian before release |
| **Sundered Realm — Whisperwood, Emberfall** (planned) | Unregistered Whisperwood uses the Masked Slasher as a stand-in | Missing; Wyvern is a later fantasy region boss | Assign the Wyvern to one region and design or assign another boss for the remaining one |
| **Wacky World — Sprinkle Square** (unregistered map) | Wind-Up Mayor, Jack-in-the-Box, Jelly Heckler, Clockwork Chick listed in the map | Missing | Wind-Up Mayor is a boss, not a region boss. Designate or create a region boss before release |
| **Wacky World — Toy Factory Floor, Cloud Docks** (planned) | No region boss recorded | Missing | Design later, after Rust Lands and the Wacky World hold are resolved |
| **Neon Spire** (planned) | No roster in Bible 5 | Missing | Use the machine-only proposals in the existing Neon Spire research as a starting point |

Before any new map opens, require at least **two mobs with different roles, one elite and one region boss** in its first region (proposed minimum). No new places are proposed here.

## 7. Scaling and hazards — proposal

- Keep level bands and the current scaling: per level, bosses gain 3% health and 1% damage; mobs gain 3% health and 2% damage, within clamps. Keep speed and telegraphs unchanged.
- Every live region is tier 1. Sundered Realm's unregistered Whisperwood is listed as tier 2; D138 plans Rust Lands tiers 2–4. Open one tier 2 region first and test it before opening higher tiers.
- Escalation adds levels to newly spawned enemies and can exceed the region's normal band. Record this as an explicit exception in Bible 3.16. Show an escalation mark beside those enemies' levels.
- Keep current time-of-day rules: dusk and night increase mob awareness by 15% and 25%, with smaller changes to ambush behavior; bosses are unchanged. Keep the bonus cache at dusk or night, with a 35% chance in an eligible raid.
- Show a one-line description of the current time effect on the loading card. Do not gate required progression behind a random time (D166).
- Hazard zones damage players every 0.5 s and default to 5 damage per second if no value is set. Check every placed hazard for an explicit value.
- Propose visible edges for every hazard, using shape and motion as well as color. Keep hazards at least **15 studs** from drop points and out of extraction zones (proposed).
- Propose a hazard ceiling of **10 damage per second** for new hazards (proposed). Do not stack escalation onto hazards.
- Later, give each Realm one recognizable hazard: for example, flickering mist in Lantern's Rest, hot ash vents in Rust Lands, unstable rune tiles in Sundered Realm, bouncy or slippery floors in Wacky World, and sparking floor panels in Neon Spire. Avoid gore and alcohol.

## 8. Conflicts found

1. The built knockout loop is still D31, contrary to D69, D70 and D108.
2. Approved squad health scaling (D85) and elite leader groups (D97, D98) were not found in code.
3. D77 originally called elites advanced variants of mobs. D124 refined this to new related creatures. Challenge elites are still copies of mobs.
4. Bible 5 lists Thornmother's behavior and stats as open, while code and the Lantern's Rest map include it.
5. Bible 5 retains older visual descriptions for several elites; D133 and D134 define newer ones.
6. Bible 15 says Wacky World roster entries have no models or registry data; the data exists, and Bible 5 says so.
7. Bible 15 lists five Rust Lands regions as lacking region bosses, although D139 named bosses for them. It also lists leader and follower questions as open, although D97 and D98 settled them.
8. Rust Junction has an approved region boss, the Warden (D130), but the live map does not place it. D114 says each reachable region keeps its own region boss.
9. Bible 3.16 says enemies never leave their region's level band; escalation can place new enemies above it.
10. The ambient mob cap and the challenge mob cap are separate, so more mobs can be alive than the map's stated cap.
11. Bible 3.3 says boss damage per hit is at most 60; revival buffs allow up to 80 (D69).
12. Forest Cabin and Slasher Town region data specify separate mob caps, but the mob director reads the top-level map settings.

## 9. Recommendations

| Change | When |
| --- | --- |
| Tier-specific knockdowns and respawns, with economy simulation | First |
| Boss squad scaling | First |
| Shared mob budget across ambient and challenge spawns | First |
| Correct the roster and gaps documents | First |
| Coordinate lures with challenges, boss fights and extraction | First |
| Build Warden and Rust Junction mobs | Next |
| Build elite leader groups and follower scattering | Next |
| Build fantasy roster before Sundered Realm opens | Next |
| Improve hazard visibility and assign Realm-specific hazards | Later |
| Add tier 2 regions and remaining region bosses | Later |

## 10. Open questions for the owner

1. **Mob lethality:** A. Keep the 15-health floor for all mobs (recommended). B. Allow mobs to kill during escalation only. C. Allow mobs to kill in higher-tier regions. D. Allow all mobs to kill.
2. **Combined mob budget:** A. Share each map's current cap among all mobs (recommended). B. Allow ambient mobs plus a small reserved challenge allowance, up to 20 total. C. Raise the overall cap after a phone test. D. Keep the current separate limits.
3. **Challenge elites:** A. Use distinct related creatures and rename any temporary copies so players can tell them apart (recommended). B. Remove challenge elites and use named elites from the map. C. Keep the current copies as an exception to D124. D. Remove elite enemies from challenges.
4. **Pressure coordination:** A. Keep D35 timing and postpone lures during major fights and extraction (recommended). B. Keep current pressure unchanged. C. Remove forced lures and rely on exploration. D. Increase pressure during escalation.
5. **First roster addition:** A. Warden and Rust Junction mobs (recommended). B. Sundered Realm roster. C. Husk Foreman. D. Wacky World region boss.

## Sources

1. Elites — Diablo 4 — Fextralife. <https://diablo4.wiki.fextralife.com/Elites> (checked 2026-12-29). Secondary wiki.
2. Swarm — Official Deep Rock Galactic Wiki. <https://deeprockgalactic.wiki.gg/wiki/Swarm> (checked 2026-12-29).
3. Rathalos — Monster Hunter Rise — Fextralife. <https://monsterhunterrise.wiki.fextralife.com/Rathalos> (checked 2026-12-29). Secondary wiki.
4. Left 4 Dead 2 — Wikipedia contributors. <https://en.wikipedia.org/wiki/Left_4_Dead_2> (checked 2026-12-29).
5. Left 4 Dead — Wikipedia contributors. <https://en.wikipedia.org/wiki/Left_4_Dead> (checked 2026-12-29).

Checks skipped: phone and Xbox playtests; encounter and economy simulations; automated tests and builds (documentation only); inspection of every placed hazard in the maps.
