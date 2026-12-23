# OT-259 — Quest research: Fantasy (Sundered Realm)

**Document type:** Research and original quest proposals
**Status:** Research only. Proposals are not decisions: the lead reviews them and sys_owner approves anything before it becomes a decision or feeds OT-260.
**Realm:** Sundered Realm (`fantasy`), faction **The Gilded Oath** (vendor Sir Aldric)
**Regions used:** Ashgrove Keep (region 1, OT-148; region boss the Hollow Knight, D68), Whisperwood (OT-172) and Emberfall (OT-173), all waiting on OT-229
**Content rating:** Roblox 13+ Moderate. High fantasy: noble, luminous, mythic. Defeated foes fade into light or dust, mood only. No slapstick, no gore, no alcohol, no taverns serving drink (a wayfarers' rest with hearth and stew is fine).
**Companion docs:** [`rosters/fantasy.md`](../../games/extract/docs/rosters/fantasy.md) is the planned cast; `quests.md` section 5 has the existing *Oathkeeper's Errand* line.

---

## 1. Sources

Observations only. No names, characters, scenarios or text are taken from these works; everything in section 3 is an original take.

| # | Title | Author / studio | Kind | Public source |
|---|---|---|---|---|
| S1 | *Cradle* | Will Wight | Progression fantasy (novels, 12 books) | https://www.goodreads.com/series/192821 |
| S2 | *The Wandering Inn* | pirateaba | LitRPG web serial | https://wanderinginn.com/ |
| S3 | *He Who Fights with Monsters* | Shirtaloon (Travis Deverell) | LitRPG (novels) | no single official page checked in this session |
| S4 | The Legend of Zelda: Tears of the Kingdom | Nintendo | Open-world fantasy adventure (game) | https://play.nintendo.com/news-tips/tips-tricks/hyrule-tips-and-tricks-tears-of-the-kingdom/ |
| S5 | Elden Ring | FromSoftware / Bandai Namco | Open-world dark fantasy action RPG (game) | https://www.pcgamer.com/elden-ring-ranni-quest-nokron/ |

## 2. Notes per source (quest lessons)

### S1 — *Cradle*
- **Quest shape:** steady advancement through clear tiers; every arc ends with a trial that proves the new tier.
- **Rewards:** power is earned slowly, and the reader always knows the next threshold.
- **Lesson for us:** a fantasy questline should read as a **rite of advancement**: each step a trial, the finale a vow. That fits slow faction progression: the reward is recognition (a crest, a title), not a CP lump.

### S2 — *The Wandering Inn*
- **Quest shape:** small, personal requests from a cast of townsfolk that build a living place over time; ordinary tasks matter.
- **Lesson for us:** not every step needs a monster. Escorting a lamp-wright, carrying a ward scroll to a temple, or holding a market square while traders set up gives Emberfall a lived-in feel. The wayfarers' rest is a hub of hearth and stew, never drink.

### S3 — *He Who Fights with Monsters*
- **Quest shape:** a system that grades and frames quests; group roles and clear threat tiers; mechanic checks over attrition.
- **Lesson for us:** a quest-boss step should be a **mechanic check** (break the ward sigils, then strike), which suits the Runebound Sorcerer's visible sigils and our telegraph rules.

### S4 — The Legend of Zelda: Tears of the Kingdom
- **Quest shape:** a tiered quest log (one-step side quests, multi-step side adventures, main quests); towers that reveal the map; side content unlocking as the story advances; nothing missable.
- **Lesson for us:** match the tiers we already have (daily, weekly, line). "Light the ward stones to reveal the woods" is a strong verb for Whisperwood (capture: hold a zone). Never missable is right for questlines: steps wait, they do not expire (`quests.md`).

### S5 — Elden Ring
- **Quest shape:** long NPC questlines spread across regions, culminating in a unique reward; no quest log, so steps are easy to lose.
- **Lesson for us:** keep the mythic weight and cross-region arc (a line that starts in the Keep and ends in Emberfall) but **always show the next step** on the board and in the tracker. Our tracker already does this; the lesson is not to hide steps.

## 3. Proposed quest chains

All chains use the contract shape in `quests.md` section 3 (`tier = "line"`, one step at a time, rank-gated) and only the bible's objective types: **eliminate, capture (hold a zone / carry an item out), survive while hunted, defend, escort, scavenge, quest boss**. Every beat is 140 characters or fewer.

**Rewards (all chains).** Every step pays the D118 template: about **150 to 250 Credits, 5 to 15 of one material, and 1 item in a Common to Rare band**, inside the contract caps (3 payouts a day, 600 Credits and 120 CP a day). CP per step is the normal contract CP (**15 to 30**). A finale adds **no CP lump**, only a bound unique reward, once per profile. A quest-boss step adds 1 Rift Shard (D109).

**Main questlines (D167).** Chain A is proposed as Ashgrove Keep's main questline and Chain B as Whisperwood's: finishing one opens the next Sundered Realm region for that player (`RegionUnlocks.MainLines`, OT-267). Chain C is a side line for Emberfall; Chain D is a cross-region side line.

Legend: **[E]** exists in the repo data today · **[P]** planned in `rosters/fantasy.md` but not in data yet · **[N]** new, recommended in section 4.

### Chain A — *The Fallen Vigil* (Ashgrove Keep main questline)

Hook: the Keep's last paladin swore to hold the gate forever, and still does, long after the order fell.

| Step | Objective | Beat (≤140 chars) | Enemies and encounters |
|---|---|---|---|
| 1 | **Eliminate** 6 Spectral Sentinels [P] in the great hall | The hall's sentinels still keep a watch that ended long ago. Release six of them. | Spectral Sentinel [P] (fades and reappears) |
| 2 | **Scavenge** 3 ward scrolls [E: `ward_scroll`] (carry out) | Sir Aldric needs the Keep's own wards to read its oath. Bring three scrolls home. | Animated Guardian [P] in the armoury |
| 3 | **Capture: hold** the rune-warded chapel 30 s | Relight the chapel runes. The oath remembers light, and so will the Keep. | Sentinels [P]; the Hollow Knight [P] may answer |
| 4 | **Survive while hunted** for 2 windows | The Hollow Knight heard the chapel ring. Stay ahead of the greatsword until dawn. | Hollow Knight [P] hunts the squad |
| 5 | **Quest boss**: defeat the Hollow Knight [P] (quest-boss variant) | Release the last paladin from the vow. Let the empty helm rest in light. | Hollow Knight [P]; the greatsword windup is the telegraph |

Finale: the existing **Oath Gold** beam (named in `quests.md` section 5) or a bound **"Vigil Crest"** [N] heraldic cosmetic, plus a bound title **"Vigil Keeper"**. Finishing this line opens Whisperwood (D167). The boss fades into motes of light.

### Chain B — *Stones That Remember* (Whisperwood main questline)

Hook: the ward-stones in the ancient woods are going dark, and the woods are forgetting the roads between them.

| Step | Objective | Beat (≤140 chars) | Enemies and encounters |
|---|---|---|---|
| 1 | **Scavenge** 4 moonleaf resin [E: `moonleaf_resin`] | The stones drink moonleaf resin. Gather four measures from the old trees. | Thornwarden [N] patrols |
| 2 | **Capture: hold** the first standing stone 30 s | Wake the first stone. Its runes will show the way to the others. | Thornwardens [N]; Spectral Sentinels [P] |
| 3 | **Escort** the rune-reader ward [N] to the forgotten watchtower | The rune-reader can read the stones' map from the tower. See her safely there. | Thornwardens [N]; a Runebound Sorcerer [P] roams |
| 4 | **Defend** the watchtower ward, 3 waves | Hold the tower while the reader binds the stones together again. | Thornwarden [N] waves; Animated Guardian [P] |
| 5 | **Quest boss**: defeat the Runebound Sorcerer [P] | The Sorcerer drains the stones for his own wards. Break his sigils, then end it. | Runebound Sorcerer [P]: break 3 ward sigils, then strike |

Finale: bound title **"Stonewarden"** and a bound **"Runelight"** trail cosmetic [N]. Finishing this line opens Emberfall (D167).

### Chain C — *The Market of Emberfall* (side line, Emberfall)

A gentler, civic line inspired by S2: the walled town comes back to life.

| Step | Objective | Beat (≤140 chars) | Enemies and encounters |
|---|---|---|---|
| 1 | **Eliminate** 6 mobs in the bannered market | Something prowls the empty market at night. Clear it so the traders return. | Spectral Sentinels [P]; Thornwardens [N] |
| 2 | **Capture: hold** the market square 30 s | Raise the banners and hold the square while the first stalls go up. | Market raiders (any Emberfall mob) |
| 3 | **Escort** the lamp-wright ward [N] to the ward temple | The temple lamps need a lamp-wright. Walk her through the gate-keep safely. | Animated Guardians [P] at the gate-keep |
| 4 | **Capture: carry out** the town charter [N] | Emberfall's charter was locked in the gate-keep. Carry it to the Gilded Oath. | Oathbound Guardian [P] (launch elite) |

Finale: bound title **"Friend of Emberfall"** and a heraldic banner cosmetic for the player's homestead plot [N] (owner approval needed).

### Chain D — *The Wyvern's Oath* (cross-region side line, later)

Waits for the Wyvern (planned "later only" in `rosters/fantasy.md`). A mythic arc across all three regions, inspired by long cross-region questlines (S5), with every step shown on the board.

| Step | Objective | Beat (≤140 chars) | Enemies and encounters |
|---|---|---|---|
| 1 | **Scavenge** 3 sun-scales [N] in Ashgrove Keep | Sun-bright scales lie on the battlements. Something old roosts above the Keep. | Spectral Sentinels [P] |
| 2 | **Capture: hold** the high watchtower in Whisperwood 30 s | Light the high watchtower so the old wyvern sees an oath-sign, not a threat. | Thornwardens [N] |
| 3 | **Survive while hunted** in Emberfall for 2 windows | The wyvern tests whoever lit the sign. Survive its passes over the walls. | Wyvern [P] as a perched or grounded presence |
| 4 | **Quest boss**: face the perched Wyvern [P] | Prove the oath at the wyvern's perch. It yields, and the sky over the Realm clears. | Wyvern [P], grounded, telegraphed |

Finale: bound **"Wyvern-Sworn"** title and a sky-gold beam [N]. Note: the roster keeps the Wyvern grounded or perched, so no free-flying fight.

## 4. Recommendations (new items, mobs and bosses)

New entries are proposals only and need their own owner-approved listings. Values follow the fantasy bands in `ItemDb`.

| Id (suggested) | Kind | Role | Rarity / value band | Region | Why it fits this Realm |
|---|---|---|---|---|---|
| `thornwarden` | Mob | Woodland ward-spirit of bark and runes; slow, shielded flank attacks | Common mob, woodland family | Whisperwood | Whisperwood has no mob in the roster yet; related to the Animated Guardian (warded and slow) per the D124 rule |
| `rune_reader` | Escort ward (NPC config) | Chain B step 3 | n/a | Whisperwood | A scholar who reads the stones; noble, not comic |
| `lamp_wright` | Escort ward (NPC config) | Chain C step 3 | n/a | Emberfall | Civic, luminous, fits the ward temple |
| `town_charter` | Quest item (bound) | Chain C step 4 carry-out | Quest, 0 C | Emberfall | A heraldic document, mythic tone |
| `sun_scale` | Quest item (bound) | Chain D step 1 scavenge | Quest, 0 C | Ashgrove Keep | Foreshadows the Wyvern without a fight |
| `vigil_crest` | Cosmetic (bound) | Chain A finale | Unique | n/a | Heraldry is a core fantasy pillar |
| `trail_runelight` | Cosmetic trail (bound) | Chain B finale | Unique | n/a | Glowing runes |
| Titles "Vigil Keeper", "Stonewarden", "Friend of Emberfall", "Wyvern-Sworn" | Titles | Finales | Unique | n/a | Recognition rather than power |

**Already in the repo data and used above [E]:**
- **Items:** `ward_scroll`, `moonleaf_resin`.
- **Cosmetic:** "Oath Gold", named in `quests.md`; its cosmetic listing is still new.
- **Objective types:** all seven exist.

**Planned but not in data yet [P]:** the Hollow Knight, the Runebound Sorcerer, the Spectral Sentinel, the Animated Guardian, the Oathbound Guardian and the Wyvern (`rosters/fantasy.md`). Chains A and B can only ship after these killers and mobs are in data and Ashgrove Keep is built (OT-148, waiting on OT-229).

## 5. Systems touched

| Chain / recommendation | Quests | Factions | Items | Mobs | Bosses | Economy |
|---|---|---|---|---|---|---|
| A *The Fallen Vigil* | 5-step line; Ashgrove Keep main questline (D167) | Gilded Oath CP, 15 to 30 per step | `ward_scroll` [E] | Spectral Sentinel, Animated Guardian [P] | Hollow Knight quest-boss variant [P] | Template rewards inside the caps; +1 Rift Shard |
| B *Stones That Remember* | 5-step line; Whisperwood main questline (D167) | Gilded Oath CP | `moonleaf_resin` [E]; `rune_reader` ward [N] | `thornwarden` [N] | Runebound Sorcerer [P] | As above |
| C *The Market of Emberfall* | 4-step side line | Gilded Oath CP | `town_charter` [N]; `lamp_wright` ward [N] | Emberfall mobs | Oathbound Guardian elite [P] | As above |
| D *The Wyvern's Oath* | 4-step cross-region side line (later) | Gilded Oath CP | `sun_scale` [N] | Thornwarden, Sentinels | Wyvern [P] (grounded) | As above; +1 Rift Shard |
| Finale cosmetics and titles | Finale rewards, once per profile | none (no CP lump) | Bound cosmetics [N] | none | none | No Credit value; owner-approved listings |
| Region unlocks | Chains A and B as main questlines | none | none | none | none | Unlocks give no CP (D167) |

## 6. Open questions for the lead

1. Chain A overlaps the existing *Oathkeeper's Errand* line (`quests.md` section 5), which also ends against the Hollow Knight. Merge them, or keep *Oathkeeper's Errand* as the Gilded Oath's general line and make Chain A the Keep's main questline?
2. **Name check:** the repo's planned boss is called the "Hollow Knight", which is also the title of a well-known published game (Team Cherry). Consider a distinct name before it ships (for example "the Hollow Paladin"); this doc keeps the repo's working name.
3. Titles are not a system yet. If they are out, finales fall back to bound cosmetics only.
