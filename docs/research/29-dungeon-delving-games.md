# 29 — Dungeon Rifts: dungeon-delving games

**Target file:** `docs/research/29-dungeon-delving-games.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

## Summary

Make Dungeon Rifts a short, readable side mode: two small floors, one optional side room and a final elite or boss, in about 7 to 8 minutes. Players keep their equipped gear and earn modest XP and materials. Extraction raids remain the place for high-value loot and the decision about when to leave. This is research only; building starts after the system builds for specs 5 to 11 merge (D395).

## 1. Basis

Rifters main `1feef6d`, Game Bible rev 67 [1, 2, 3]. Base raids last about 10 to 12 minutes [1]. D395 sets the research direction; lower or different rewards, no gear loss and hosting inside existing places are lead constraints to study, not final owner decisions [2].

Sections 2 and 3 describe published information. Times vary by player and patch. Reasons players return or burn out are my interpretation unless a source is cited. Unverified details are marked.

## 2. Game survey

**Diablo III: Nephalem Rifts and Greater Rifts.** Nephalem Rifts rearrange existing environments and mix monsters across 1 to 10 levels; a wiki description gives roughly 10 to 20 minutes [4]. Greater Rifts ask players to fill a progress meter and defeat a guardian within 15 minutes. Their rewards arrive together at the end, including progress on legendary gems. There is no upper limit to their scaling tiers, and leaderboards rank results [4, 5]. Players can return to climb tiers or farm gems. Repeated runs can become a narrow efficiency grind because the objective rarely changes.

**Hades.** A single-player run fights through rooms of the underworld, gaining temporary powers. Death removes temporary powers and run progress but keeps permanent resources and story progress [6, 7]. Optional difficulty conditions add challenge after a player succeeds [8]. Story and changing power combinations encourage another attempt. Players who dislike losing a whole run's temporary build may still tire of repeating its early encounters.

**Darkest Dungeon.** The player prepares a party of heroes, enters rooms and corridors, and returns to town. Expeditions are short, medium or long; longer ones branch more and require more supplies [9]. Stress carries beyond an expedition, and abandoning one adds stress [10]. Earlier preparation and a tense decision to retreat give expeditions weight. Permanent hero losses and repeated stress management can make the game exhausting; a total party loss also loses collected loot [11]. The source for run duration in minutes was not verified.

**Deep Rock Galactic.** Players enter generated caves with a required objective and an optional secondary objective for extra rewards. Mission length, cave complexity and mutators vary. Success requires completing the primary objective and extracting at least one player. A failed mission still gives 25% of credits, experience and mined minerals [12]. It supports solo play or up to four players [13]. Classes and varied objectives support repeat play; long or complex caves could be harder to fit into a short phone break.

**Dark and Darker.** Players search dungeons and must find an escape. Failing to extract loses loot and non-starting equipment [14]. The developer has adjusted solo and grouped queues around its dungeons [15]. The risk creates strong tension and a reason to seek better gear. That same gear loss can discourage players, which is why this mode is a poor template for a relaxing break.

**Dungeon Quest (Roblox).** Players gather in a lobby, form parties, upgrade equipment, and return there after winning, timing out or losing as a party [16]. The Underworld dungeon has mini-bosses along its rooms and a final boss; listed time limits are 10 minutes on Insane and 11 on Nightmare. Completion gives a random item and currency [17]. Clear level gates and item upgrades encourage replaying for better drops. Repeating the same dungeon for a particular drop can become repetitive.

## 3. Comparison

| Game | Loop and length | Variation and rewards | Players | Death or abandoning |
|---|---|---|---|---|
| Diablo III rifts | Clear areas, defeat guardian; about 10–20 min for Nephalem Rifts per [4]; Greater Rifts timed at 15 min | Random areas, pillars, increasing tiers; loot and gems | Solo and groups; multiplayer Greater Rifts require each player to have a key [4] | A deathless Greater Rift gives an extra gem upgrade attempt [19]; leaving details not verified |
| Hades | Room-by-room escape; duration not verified | Temporary powers, optional difficulty; permanent resources and story | Single-player [6] | Death loses temporary powers, keeps permanent resources [7]; abandoning not separately verified |
| Darkest Dungeon | Prepare, explore, return to town; short, medium or long expeditions | Branches, difficulty, limited supplies; loot and progression | Original game: single-player | Abandoning adds stress; party loss loses heroes and loot [10, 11] |
| Deep Rock Galactic | Primary and optional objectives, then extraction; selectable length | Generated caves, mutators; currency, XP, minerals, assignments | Solo or up to four [13] | Failure retains 25% of some rewards [12]; abandoning not separately verified |
| Dark and Darker | Search, fight, find an escape; duration not verified | Different dungeons and queue types; carried-out loot | Solo and groups [15] | Failed extraction loses loot and non-starting equipment [14] |
| Dungeon Quest | Lobby, dungeon rooms, boss, lobby; example limits 10–11 min | Dungeon themes and difficulties; items and currency | Solo or team [18] | Party defeat or timeout returns players to lobby [16]; individual abandonment not verified |

The cited pages do not establish every departure rule. These gaps do not affect the proposed rules below.

## 4. Transfer to Rifters

**Fits**

- A clear primary objective and one optional secondary objective, as in Deep Rock Galactic.
- A choice between two visible doors, inspired by the varied rewards and rooms of Hades, kept to one choice per run.
- Partial completion credit so a failed run still feels worthwhile, without making failure as rewarding as success.
- A lobby-to-dungeon-to-lobby structure like Dungeon Quest, using the existing hub.
- Reusing Realm art, mobs and bosses to limit building and phone performance costs.

**Does not fit**

- Dark and Darker's full gear loss. The side mode should reduce tension.
- Darkest Dungeon's hero losses, persistent stress and grim imagery, which also conflict with the 13+ mood of a short break.
- Diablo's endless tiers, leaderboards and entry keys. These could turn Dungeon Rifts into the main farming loop.
- Paid extra drops such as Dungeon Quest's extra-item option [17]. Do not add paid dungeon advantages.
- Dungeon loot that replaces regional raid legendaries. Region bosses in raids guard their genre's legendary [1].

**Classes and stealth.** Use existing class kits without dungeon-only classes. Lamplighter, Sexton and Knight can hold space; Drover, Prospector, Scrapper, Wayfarer and Runecaller keep their existing roles. Every required room must be completable by combat or by a simple objective. Optional side passages and cover let stealth players ambush or slip past mobs and collect a small extra cache (D169, D170). Preserve D394 noise rules: bosses and elites investigate nearby search and lure noise, and bosses stay within their arena.

**Rift Challenges.** D173 challenges remain optional encounters that appear inside a raid, with timed defeat, wave or survival objectives. Dungeon Rifts are a separate run started from the hub. Do not spawn Rift Challenges inside the first dungeon, and do not make dungeon completion unlock or replace raid challenges. Keep the minimap and full map rules of D172, showing a simple route through the dungeon.

## 5. Proposed run

All numbers in this section are proposals.

1. **Enter.** At a hub entrance, choose an unlocked Realm and Standard difficulty. Start solo or with a co-op squad of up to four. Every squad member needs access to the chosen region, matching D291. No entry fee or key.
2. **Floor 1, about 3 minutes.** Two connected rooms introduce the mobs. Clear the first room. In the second, either defeat the mobs or activate two marked switches while sneaking past them. A switch action makes noise.
3. **Floor 2, about 2 to 3 minutes.** Choose one of two doors. One leads to an elite fight; the other leads through a quieter side room with one container. Both routes reach the same short rest before the boss. Restore a proposed 30% of maximum health at the rest once.
4. **Final room, about 2 minutes.** Fight one existing boss. Boss health increases by 10% per extra player (D381).
5. **Return.** The server grants rewards once, and an open exit returns everyone to the hub. Show a short readout of XP, skill gains and materials.

One visible modifier applies to each run, shown before entry:

- **Dim Halls:** fewer lights; still leave telegraphs and paths readable.
- **Restless Echoes:** the first floor contains a different mix of the Realm's existing mobs.
- **Side Stores:** adds one optional container, still within the same run reward cap.

The first run for a new dungeon player has no modifier. Do not stack modifiers in the first version.

| Realm | Mobs | Elite choice | Final boss |
|---|---|---|---|
| Lantern's Rest, Slasher Town | Gremlins, Hollowed Townsfolk | Killer Doll or Butcher | Masked Slasher |
| Lantern's Rest, Forest Cabin | Thornlings, Glimmers | Phantom Bride | Thornmother |
| Rust Lands, Dust Creek | Prospector Husks, Dust Coyotes | Shade or Husk Foreman | Trapper |

Start with one Lantern's Rest dungeon and add Rust Lands after testing. Add Sundered Realm only when it is available. Keep Wacky World held until Rust Lands is live, and leave Neon Spire for later.

Existing region bosses revive three times, which may make a two-minute final fight too long. The lead should choose between keeping their normal phases and approving a shorter dungeon version. An initial alternative is to end the run with an elite, such as the Butcher, preserving existing boss rules.

**Failure.** Death or voluntary abandonment keeps equipped gear. Give XP only for completed rooms, with no completion reward, and return the player to the hub. Do not grant FP, legendary drops, region unlocks or main-quest completion. Check all reward amounts with the economy simulation before approval.

## 6. Conflicts found

- Using region bosses unchanged may conflict with the short-session goal because of their revival phases (D69).
- D186 and D395 schedule other system builds first. This mode must wait.
- Raid mobs currently spawn continuously around the squad [1]. A focused dungeon should instead use fixed room encounters, which needs an explicit mode rule.
- Raid failure currently loses some or most loot. A no-loss dungeon creates two different loss rules; the entry screen must state which applies.
- D395's lower rewards and no-loss ideas remain lead constraints until the owner decides.
- D396 has opened an economy redesign. Keep dungeon economy values provisional until that work is considered.

## 7. Recommendations

| Priority | Recommendation |
|---|---|
| 1 | Prototype one short Lantern's Rest dungeon after the required system builds merge. |
| 2 | Use fixed room encounters, one optional branch and one modifier. |
| 3 | Keep gear on failure and keep the best loot in extraction raids. |
| 4 | Keep Rift Challenges exclusive to raids. |
| 5 | Test duration on phone and Xbox with combat and stealth classes before adding Realms. |

## 8. Open questions for the owner

1. **Final encounter:** A (recommended): end with an existing elite in the first version. B: use an existing region boss with all normal phases. C: approve a shortened dungeon version of region bosses. D: let players choose an elite or a longer boss run.
2. **Failure:** A (recommended): keep gear and XP for completed rooms only. B: keep gear but lose all run rewards. C: allow one retry at the final room. D: apply normal raid loss rules.
3. **Modifiers:** A (recommended): one randomly shown modifier per run. B: players choose a modifier. C: no modifiers at first. D: a harder optional tier with two modifiers.

## Sources

1. Rifters Game Bible, rev 67. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/docs/GAME_BIBLE.md> (checked 2026-12-30).
2. Rifters decision log. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/games/extract/docs/DECISIONS.md> (checked 2026-12-30).
3. Rifters specifications. <https://github.com/systematic-creator/rifters/tree/1feef6db1eb630449bed3de71cce6d52411e8930/docs/specs> (checked 2026-12-30).
4. Diablo Wiki, Nephalem Rift (secondary). <https://diablo.fandom.com/wiki/Nephalem_Rift> (checked 2026-12-30).
5. PureDiablo, Greater Rifts in Diablo 3 (secondary). <https://www.purediablo.com/gameinfo/greater-rifts-diablo-3> (checked 2026-12-30).
6. Supergiant Games, Hades FAQ. <https://www.supergiantgames.com/blog/hades-faq/> (checked 2026-12-30).
7. Push Square, Hades guide (secondary). <https://www.pushsquare.com/guides/hades-guide-how-to-play-and-everything-you-need-to-know> (checked 2026-12-30).
8. Hades Wiki, Pact of Punishment (secondary). <https://hades.fandom.com/wiki/Pact_of_Punishment> (checked 2026-12-30).
9. Darkest Dungeon Wiki, Expedition (secondary). <https://darkestdungeon.fandom.com/wiki/Expedition> (checked 2026-12-30).
10. Darkest Dungeon Wiki, Retreating (secondary). <https://darkestdungeon.fandom.com/wiki/Retreating> (checked 2026-12-30).
11. CyberPost, leaving a Darkest Dungeon expedition (secondary). <https://cyberpost.co/can-you-leave-a-dungeon-darkest-dungeon/> (checked 2026-12-30).
12. Deep Rock Galactic official wiki, Missions. <https://deeprockgalactic.wiki.gg/wiki/Missions> (checked 2026-12-30).
13. Deep Rock Galactic official wiki, Multiplayer. <https://deeprockgalactic.wiki.gg/wiki/Multiplayer> (checked 2026-12-30).
14. IGN, Dark and Darker extraction guide (secondary). <https://www.ign.com/wikis/dark-and-darker/How_to_Extract> (checked 2026-12-30).
15. Ironmace, Dark and Darker hotfix 92. <https://store.steampowered.com/news/app/2016590/view/538860320326680802> (checked 2026-12-30).
16. DungeonQuest Roblox Wiki, Lobby (secondary). <https://dungeonquestroblox.fandom.com/wiki/Lobby> (checked 2026-12-30).
17. DungeonQuest Roblox Wiki, The Underworld (secondary). <https://dungeonquestroblox.fandom.com/wiki/The_Underworld> (checked 2026-12-30).
18. DungeonQuest Roblox Wiki, Wave Defence (secondary). <https://dungeonquestroblox.fandom.com/wiki/Wave_Defence> (checked 2026-12-30).
19. Maxroll, Diablo 3 Greater Rift mechanics (secondary). <https://maxroll.gg/d3/resources/greater-rift-explained> (checked 2026-12-30).

Checks skipped: hands-on play of the surveyed games; exact run lengths and abandonment rules where marked unverified; on-device checks on phone and Xbox; economy simulation.
