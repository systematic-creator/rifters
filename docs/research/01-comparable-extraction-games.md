# 01 — Comparable extraction games: what works, what fails, and where Rifters fits

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D186 Build in parallel after research.** After the research pass, build **loss protection and clearer raids**, **Sundered Realm** and **premium purchases** in parallel, each from its signed-off spec. Purchases stay disabled under D181.

**Target file:** `docs/research/01-comparable-extraction-games.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `02fbffc`, Game Bible rev 49. This report responds to sys_owner's request for a full research pass. All new features remain on hold until the pass is complete and sys_owner signs off.

## Summary

- Position Rifters as a **cooperative action-loot extraction game across five Realms**, with horror as the mood of one Realm rather than the label for the whole game.
- Keep the full scope (D66). First improve the existing loop: loss protection, a clear raid ending, and the public description.
- Other games show that a short, readable choice between leaving and staying, plus a way to recover after a loss, matters more than the severity of the loss.
- Keep the name **Rifters** under D121, always with a descriptive subtitle. The similar Roblox game DRIFTERS still exists and is the same genre.
- Any new Rifters wording or number proposed below is a proposal.

## 1. What ships today versus what the docs say

| Area | Built code on main | Documents |
| --- | --- | --- |
| Maps | `games/extract/shared/src/shared/MapList.luau` registers two maps for up to 4 players: Lantern's Rest (Slasher Town and Forest Cabin) and Rust Lands (Dust Creek and Rust Junction) | Bible 4 lists three separate maps and five planned Realms. Bible 1 says merges publish the hub and three maps |
| Loop | `RaidManager.luau` saves extracted loot; death, disconnect and the final Rift collapse lose carried items. When the raid clock ends, `RiftEscalation.luau` raises difficulty instead | Bible 2 describes Delve & Bank (D169), but its diagram still says a time-out loses everything |
| Loss protection | No Safe Pocket, free Camp Kit or starting loadout protection found in game code | Bible 3.11 and D63, D78, D88–D90 approve all three |
| Combat and classes | `ClassSkills.luau` implements class skills and dodging | Bible 1 sets active class combat with optional, viable stealth |
| Pitch and status | The two registered maps already use Realm names | Bible 1 still opens with "a horror-leaning extraction game". `games/extract/docs/status.md` dates from an earlier snapshot |

Existing research in `docs/research/` covers each Realm's content, quests and premium purchases. This report adds a cross-game baseline.

## 2. Comparison table — verified facts

"Not verified" means no reliable source was found for that cell. Steam percentages below are the share of positive English-language user reviews on the date checked. Roblox percentages are calculated from the like and dislike counts returned by Roblox search that day; both change over time.

| Game | Raid length | Squad size | PvE or PvP | Lost on death | Meta progression | Reception |
| --- | --- | --- | --- | --- | --- | --- |
| **ARC Raiders** | Up to 30 min; some conditions 40 [1] | Solo, 2 or 3 [1] | PvPvE [1] | Equipment and collected materials, except in a safe pocket [1] | Perks, skills, outpost, crafting, quests [1] | 81% positive [2]. Some players objected to cosmetic prices; the studio reduced them [3] |
| **Escape from Tarkov** | 20–50 min by map [4] | Alone or with teammates; map up to 14 players [4] | PvPvE, plus a separate PvE mode [4] | Everything except secure-container items; insured items may return [4] | Hideout facilities give bonuses and crafting [4] | 64% positive [5] |
| **Hunt: Showdown 1896** | Not verified for its main mode; separate battle-royale mode is 15 min [6] | Solo or up to 3 [6] | PvPvE [6, 7] | Bounty mode: the store describes death as losing everything [7] | Not verified in detail | No reliable summary recorded in this check |
| **Dark and Darker** | The environment grows more dangerous until remaining players die; exact time not verified [8] | Friends can play together; exact size not verified [8] | PvPvE [8] | All carried possessions and equipment [8] | Class-based play [8] | Steam users criticized its free-to-play tier in 2024 [8] |
| **Deep Rock Galactic** | No fixed raid clock verified; missions have three length settings [9] | 1–4 [9] | Co-op PvE [9] | A failed mission still returns 25% of credits, experience and mined minerals [10] | Weapons, equipment upgrades, perks, cosmetics [9] | 97% positive [11] |
| **Helldivers 2** | Not verified here | Up to 4 [12] | Co-op PvE [12] | Not verified here | Weapons, support equipment, ship upgrades from samples [12] | Generally favorable critic reviews [12] |
| **Lethal Company** | Each planet day ends at midnight [13] | Up to 4 [13] | Co-op PvE [13] | A team wipe loses all collected scrap; missing a quota ends the run [13] | Crew sells scrap for credits; quota rises every three days [13] | 97% positive [14] |
| **Escape from Duckov** | No fixed raid clock verified [15] | Single-player [15] | PvE [16] | Carried items drop; one chance to recover them before another death [17] | Hideout, gear upgrades, quests [15] | 93% positive [16] |
| **Diablo IV** | Not extraction; persistent open world and dungeons [18] | Multiplayer; exact party size not verified | Mainly PvE; Hardcore mode available [18] | Normal-mode details not verified | Classes, equipment, seasonal content [18] | Generally positive critic reviews [18] |
| **DRIFTERS** (Roblox) | Not verified | Server maximum 12 [19] | PvPvE [19] | Not verified from an official source | Crafting, augments, base upgrades, battle pass [19] | 133 likes and 50 dislikes, about 73% positive [20] |
| **Dead Rails** (Roblox) | Journey-based; exact length not verified | Server maximum 16 [21] | Co-op survival [21] | Not verified | Not verified [21] | About 92.5% positive [22] |
| **DOORS** (Roblox) | Room-by-room floors; no fixed clock verified [23] | Lobby server maximum 50; run size not verified [21] | Co-op horror [23] | Players learn through deaths, as the game's own description advises [21] | Achievements and modifiers after completing the game [23] | About 93.1% positive [24] |
| **99 Nights in the Forest** (Roblox) | Survival nights around a campfire [23] | Server maximum 25 [21] | Co-op survival [21] | Not verified | Camp building and defenses [23] | About 90.6% positive; two awards at the 2025 Roblox Innovation Awards [25, 23] |

Server maximums are not squad sizes. No reliable, specific evidence was found about how these four Roblox games are received on phones. They were not tested on a phone or Xbox for this report.

### Reading the comparison

The successful co-op games in this sample make the shared objective easy to explain: finish a job and escape, sell scrap to meet a quota, or keep a campfire alive [9, 13, 23]. The harsher extraction games add conflict with other players and loss of almost everything carried [4, 8]. Rifters already combines a simple objective with meaningful loss, without PvP.

## 3. Failures and turnarounds

**Verified:**
- **The Cycle: Frontier** closed in September 2023. Its developer said the game was not financially viable, named cheating as the most important problem, and said efforts to make it more approachable came after many players had left [26]. (Older source, 2023.)
- **Marauders**, an early-access extraction game from 2022, had its last major content update in 2024 and then long periods without updates [27].
- **Dark and Darker** was removed from Steam in March 2023 after a copyright complaint. It later returned as free-to-play, where some players criticized the limits of the free tier [8].
- **Marathon** was delayed indefinitely in June 2025 and launched in March 2026; it reportedly missed sales expectations within two months [28].
- **Escape from Tarkov** received mostly negative Steam reviews around its 1.0 Steam release because of server outages and long queues. It also faced criticism over a 2024 premium edition [4].
- **ARC Raiders** responded to complaints about cosmetic prices by lowering prices and refunding the difference [3]. **The Cycle: Frontier** made its game more approachable and saw only a modest increase [26].

**Opinion:** Rifters should keep saves and rewards server-authoritative, let free players reach every system, publish original content, and maintain a small set of reliable maps before adding more interruptions such as profile resets. DRIFTERS currently announces that its profiles will reset before beta [19]; Rifters should avoid surprise resets.

## 4. Identity

**Facts:** Rifters has five planned Realms: Lantern's Rest, Rust Lands, Sundered Realm, Wacky World and Neon Spire. D169 keeps extraction as the wrapper and moves the game toward active combat, gear and long-term progression. Stealth is optional but fully viable (D170). Lantern's Rest keeps a moody horror atmosphere.

**Recommendation:** change the opening pitch. **Proposed pitch:** "Rifters is a 13+ cooperative action-loot extraction game for Roblox. Enter one of five Realms, fight or sneak through its dangers, and choose when to bank your loot." Mention Lantern's Rest as the dark, atmospheric Realm.

This differs from the surveyed games in four ways:
1. It is PvE only, unlike most of the extraction shooters above.
2. Its 10–12 minute standard raids are shorter than the verified 20–50 minute raids of ARC Raiders and Escape from Tarkov [1, 4].
3. Five distinct genres share one set of classes and progression rules.
4. It is designed first for phones and Xbox.

Until other Realms are playable, public copy should describe only the Realms players can enter, or clearly mark the rest as coming later.

## 5. Name — input only; D121 remains in force

**Verified:**
- DRIFTERS is still listed on Roblox as an early-access PvPvE extraction shooter with crafting, base upgrades and a dark mystery premise. Its public data shows 76,124 visits. It was created in August 2026 and last updated in December 2026 [19].
- Roblox search for "Rifters" and "Rifter" returned no title containing either word. Other Roblox games use "Drifters" in their titles, including Mall Drifters and Mini Drifters [29, 20].
- The Google Play game **Rifters** is still listed and is a turn-based creature-collection RPG. Its description also uses rifts [30].

**Opinion:** the clash is still limited in scale on Roblox today, but DRIFTERS overlaps in genre and in some themes. Keep Rifters and use a consistent subtitle, for example **Rifters: Delve & Bank** or **Rifters — Co-op Loot Extraction**, subject to the owner's final naming decision. Repeat the check immediately before changing the Roblox title. This is not a trademark or legal clearance.

## 6. Lessons by system — proposals

- **02 Core loop and pacing:** give players a clear, early choice to leave; make the final moments noisy and readable, as in Deep Rock Galactic's return to the escape pod [9].
- **03 Combat, classes and stealth:** give each class a distinct job that remains useful solo [9]. Keep combat and stealth equally able to earn loot.
- **04 Mobs and bosses:** vary pressure within a raid and keep escape possible; do not make every encounter mandatory.
- **05 Loot and gear:** frequent, understandable gear upgrades support action-loot play [18]. Show what is at risk before deployment.
- **06 Crafting and materials:** tie crafting materials to extracted loot, with a few clear uses [4].
- **07 Credits, shops and stash:** make stash limits understandable and never sell storage that free players need [4].
- **08 Progression:** keep long-term progress safe when a raid fails, so a loss costs items rather than the whole character.
- **09 Factions:** use shared goals for optional events, similar to Helldivers 2's community orders, without speeding up FP [12].
- **10 Personal Realm:** show visible upgrades in the player's own space, as Duckov's bunker does [15].
- **11 Performance and saves:** prioritize reliable saves and entry to the game; Tarkov's launch problems show the cost of unavailable servers [4].
- **12 Maps and hub:** give each Realm a distinct look while keeping exits and routes readable on a small screen.
- **13 Quests:** offer optional secondary objectives that add a risk-reward choice [9].
- **14 Phone and Xbox:** test actually on both devices; store descriptions do not establish mobile quality.
- **15 Social play and PvP:** keep Rifters PvE. A squad can share danger and rewards without sharing or trading items.
- **16 Onboarding:** DOORS expects players to learn by dying [21]. Rifters should teach the first extraction directly, because a death here removes items.
- **17 Retention and endgame:** maintain regular updates to existing content; long silence hurt Marauders [27].
- **18 Premium purchases:** remain within Bible 14: cosmetics first, fixed kits later, no FP boosters. ARC Raiders' paid currency buys cosmetics and premium passes [31].
- **19 Art and audio:** use original designs; the Dark and Darker dispute illustrates the risk of unclear asset ownership [8].

## 7. Conflicts found

1. Bible 1 opens with "horror-leaning", while D169 and the rest of Bible 1 describe action-loot progression.
2. `games/extract/docs/design.md` §1 tells players to stay away from whatever hunts there, lists older map concepts, and gives raids as 5–15 minutes. Bible 1 gives 10–12 minutes.
3. Bible 4 lists three separate maps and says Forest Cabin will become a region later; `MapList.luau` already joins it to Lantern's Rest. Current priority says Rust Lands is blocked, while the Dust Creek map is already displayed as Rust Lands.
4. `games/extract/docs/design.md` describes Dev as private and puts PC before console; Bible 1 says Dev is playable by the public and puts Xbox second.
5. Approved loss protection is absent from code.
6. Bible 2's diagram says running out of time loses carried items; built escalation continues the raid for up to 15 more minutes.
7. `games/extract/docs/status.md` is outdated. The Bible's current priority names purchase-foundation work as next, while sys_owner's newer direction holds new features until this research pass ends.

## 8. Recommendations

Ordering below is sequencing only. It does not remove anything from the full scope (D66).

| Order | Recommendation — proposal | When | Depends on |
| --- | --- | --- | --- |
| 1 | Adopt the broader pitch and align Bible 1 and the design document | First | sys_owner approval |
| 2 | Refresh the status record from current code, so later research and builds start from the same facts | First | Lead |
| 3 | Build the approved Safe Pocket, Camp Kit and loadout protection | First after the hold | Existing decisions |
| 4 | Write the public description and test it with new players on phone and Xbox | First after the hold | Name and subtitle decision |
| 5 | Keep the name Rifters with a descriptive subtitle | Before the title changes | D121 |
| 6 | Run a small comparison playtest focused on whether players understand when to extract | After loss protection | Docs 02 and 16 |
| 7 | Present all five Realms together in marketing | Later, as the Realms open | Realm releases |

## 9. Open questions for the owner

1. **Opening pitch:** A. Describe Rifters as a co-op action-loot extraction game, with horror in Lantern's Rest (recommended). B. Describe it as a dark adventure across five Realms. C. Keep "horror-leaning". D. Use different descriptions in different places.
2. **Name:** A. Keep Rifters with a descriptive subtitle (recommended). B. Keep Rifters without a subtitle. C. Add a subtitle only to the Roblox title. D. Reopen the naming decision.
3. **First work after the research hold:** A. Loss protection and clarity of the existing raid (recommended). B. Bring Sundered Realm forward first. C. Resume premium purchase work first. D. Work on all of these in parallel.

## Sources

1. ARC Raiders — Wikipedia contributors. <https://en.wikipedia.org/wiki/Arc_Raiders> (checked 2026-12-29).
2. ARC Raiders on Steam — Embark Studios / Steam. <https://store.steampowered.com/app/1808500/> (checked 2026-12-29).
3. Arc Raiders' Cosmetics Just Got Cheaper After Community Backlash — TheGamer. <https://www.thegamer.com/arc-raiders-price-reduction-cosmetics-duo-queue/> (checked 2026-12-29). Published 2025-11-13; older.
4. Escape from Tarkov — Wikipedia contributors. <https://en.wikipedia.org/wiki/Escape_from_Tarkov> (checked 2026-12-29).
5. Escape from Tarkov on Steam — Battlestate Games / Steam. <https://store.steampowered.com/app/3932890/> (checked 2026-12-29).
6. Hunt: Showdown — Wikipedia contributors. <https://en.wikipedia.org/wiki/Hunt:_Showdown> (checked 2026-12-29).
7. Steam: Hunt: Showdown 1896 — Crytek / Steam. <https://store.steampowered.com/app/594650/> (checked 2026-12-29).
8. Dark and Darker — Wikipedia contributors. <https://en.wikipedia.org/wiki/Dark_and_Darker> (checked 2026-12-29).
9. Deep Rock Galactic — Wikipedia contributors. <https://en.wikipedia.org/wiki/Deep_Rock_Galactic> (checked 2026-12-29).
10. Missions — Official Deep Rock Galactic Wiki. <https://deeprockgalactic.wiki.gg/wiki/Missions> (checked 2026-12-29).
11. Deep Rock Galactic on Steam — Ghost Ship Games / Steam. <https://store.steampowered.com/app/548430/> (checked 2026-12-29).
12. Helldivers 2 — Wikipedia contributors. <https://en.wikipedia.org/wiki/Helldivers_2> (checked 2026-12-29).
13. Lethal Company — Wikipedia contributors. <https://en.wikipedia.org/wiki/Lethal_Company> (checked 2026-12-29).
14. Lethal Company on Steam — Zeekerss / Steam. <https://store.steampowered.com/app/1966720/> (checked 2026-12-29).
15. Escape from Duckov — Wikipedia contributors. <https://en.wikipedia.org/wiki/Escape_from_Duckov> (checked 2026-12-29).
16. Escape From Duckov on Steam — Team Soda / Steam. <https://store.steampowered.com/app/3167020/> (checked 2026-12-29).
17. 12 Things I Wish I Knew Before Playing Escape From Duckov — Kotaku. <https://kotaku.com/escape-from-duckov-guide-tips-weapon-mods-storm-2000639589> (checked 2026-12-29). Published 2025-10-29; older.
18. Diablo IV — Wikipedia contributors. <https://en.wikipedia.org/wiki/Diablo_IV> (checked 2026-12-29).
19. Roblox public game data: DRIFTERS - Early Access — Roblox / Drifters Official. <https://games.roblox.com/v1/games?universeIds=10746828442> (checked 2026-12-29).
20. Roblox search results for "DRIFTERS" — Roblox. <https://apis.roblox.com/search-api/omni-search?searchQuery=DRIFTERS&sessionId=1234&pageType=all> (checked 2026-12-29).
21. Roblox public game data: Dead Rails, DOORS and 99 Nights in the Forest — Roblox. <https://games.roblox.com/v1/games?universeIds=7018190066,2440500124,7326934954> (checked 2026-12-29).
22. Roblox search results for "Dead Rails" — Roblox. <https://apis.roblox.com/search-api/omni-search?searchQuery=Dead%20Rails&sessionId=1234&pageType=all> (checked 2026-12-29).
23. List of Roblox games — Wikipedia contributors. <https://en.wikipedia.org/wiki/List_of_Roblox_games> (checked 2026-12-29).
24. Roblox search results for "DOORS" — Roblox. <https://apis.roblox.com/search-api/omni-search?searchQuery=DOORS&sessionId=1234&pageType=all> (checked 2026-12-29).
25. Roblox search results for "99 Nights" — Roblox. <https://apis.roblox.com/search-api/omni-search?searchQuery=99%20Nights&sessionId=1234&pageType=all> (checked 2026-12-29).
26. Yager Announces the Cycle: Frontier Shutdown, Points Finger at Cheaters — IGN. <https://www.ign.com/articles/yager-announces-the-cycle-frontier-shutdown-points-finger-at-cheaters> (checked 2026-12-29). Published 2023-06-28; older.
27. Whatever happened to PvPvE extraction FPS Marauders? — Massively Overpowered. <https://massivelyop.com/2026/11/28/whatever-happened-to-pvpve-extraction-fps-marauders/> (checked 2026-12-29). Published 2026-11-28.
28. Marathon — Wikipedia contributors. <https://en.wikipedia.org/wiki/Marathon_(2026_video_game)> (checked 2026-12-29).
29. Roblox search results for "Rifters" — Roblox. <https://apis.roblox.com/search-api/omni-search?searchQuery=Rifters&sessionId=1234&pageType=all> (checked 2026-12-29).
30. Rifters — Google Play. <https://play.google.com/store/apps/details?id=com.dks.rifters&hl=en_US> (checked 2026-12-29).
31. Raider Tokens — ARC Raiders Wiki. <https://arcraiders.wiki/wiki/Raider_Tokens> (checked 2026-12-29).

Checks skipped: live play of other games and of Rifters on phone or Xbox; phone-specific reception data; unverified comparison-table cells marked above; trademark database search; automated tests and builds (documentation only).
