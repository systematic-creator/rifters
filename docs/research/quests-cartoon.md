# OT-257 — Quest research: Cartoon (Wacky World)

**Document type:** Research and original quest proposals
**Status:** Research only. Proposals are not decisions: the lead reviews them and sys_owner approves anything before it becomes a decision or feeds OT-258.
**Realm:** Wacky World (`cartoon`), faction **The Toon Brigade** (vendor Mister Wobble)
**Regions used:** Sprinkle Square (region 1, OT-145, not built yet), Toy Factory Floor and Cloud Docks (later regions planned in `maps_genres.md`)
**Content rating:** Roblox 13+ Moderate. Slapstick is allowed here and only here: cartoon bosses break apart in slapstick (springs, confetti, stuffing), never gore. No weapons that look real, no alcohol.
**Companion doc:** [`docs/research/cartoon.md`](cartoon.md) (OT-248) covers loot, classes, NPCs, mobs and bosses for this Realm; this file covers quests only.

---

## 1. Sources

Observations only. No names, characters, scenarios or text are taken from these works; everything in section 3 is an original take.

| # | Title | Author / studio | Kind | Public source |
|---|---|---|---|---|
| S1 | *Dungeon Crawler Carl* | Matt Dinniman | LitRPG / GameLit (novels) | https://www.goodreads.com/series/309211-dungeon-crawler-carl |
| S2 | *Bofuri: I Don't Want to Get Hurt, so I'll Max Out My Defense* | Yuumikan (illustrated by Koin) | VR MMO light novel, comedic GameLit | https://yenpress.com/9781975322731/bofuri-i-dont-want-to-get-hurt-so-ill-max-out-my-defense-vol-1 |
| S3 | Cuphead | Studio MDHR | 1930s rubber-hose boss-rush (game) | https://www.gameinformer.com/feature/2022/12/27/how-studio-mdhr-builds-a-cuphead-boss |
| S4 | Bendy and the Ink Machine | Kindly Beast | Cartoon-studio horror, item-fetch chapters (game) | https://en.wikipedia.org/wiki/Bendy_and_the_Ink_Machine |
| S5 | Paper Mario: The Thousand-Year Door (Trouble Center) | Intelligent Systems / Nintendo | Papercraft RPG with a side-request board (game) | https://www.nintendo.com/en-gb/News/2024/May/A-beginner-s-guide-to-Paper-Mario-The-Thousand-Year-Door-2573663.html |
| S6 | Dead by Daylight: The Archives / The Rift quests | Behaviour Interactive | Seasonal quest tomes (game) | https://deadbydaylight.com/news/archives-are-changing |

## 2. Notes per source (quest lessons)

### S1 — *Dungeon Crawler Carl*
- **Quest shape:** an audience-driven crawl where *how* you win matters; boxes of loot as visible, theatrical payouts.
- **Lesson for us:** cartoon steps can reward style inside the rules we already have (hold the stage zone while the crowd watches, knock a boss down in front of the Brigade). Tone: we keep the showmanship and drop the violence and adult humour.

### S2 — *Bofuri*
- **Quest shape:** a cheerful VR MMO where an odd build turns quests into comedy; events and guild quests are light-hearted but still have real rules.
- **Lesson for us:** a cartoon quest can be silly in presentation while its objective stays a normal Rifters objective. The joke lives in the beat text and the props, not in special-case mechanics.

### S3 — Cuphead
- **Quest shape:** a collect-the-contracts frame: each boss holds one piece you must bring back; bosses have big, readable, multi-phase patterns and break apart comically.
- **Lesson for us:** "collect the pieces from the Realm's characters" is a clean finale frame (the Mayor's wind-up key, the Jack's crank). Big telegraphs and a slapstick break-apart are exactly our cartoon boss rule.

### S4 — Bendy and the Ink Machine
- **Quest shape:** chapters made of fetch-and-place objectives (gather six items to repair a machine) in a cheerful cartoon world that is wrong underneath.
- **Lesson for us:** matches Wacky World's "bright on the surface, wrong underneath" brief. A scavenge step (find the parts) then a defend step (fix the machine while it is noisy) is a natural two-step pair. We keep the unease light: no horror stingers in cartoon raids.

### S5 — Paper Mario: The Thousand-Year Door (Trouble Center)
- **Quest shape:** a hub board of small, character-driven "troubles", one at a time, each with a funny request and a small reward; more appear as the story advances.
- **Lesson for us:** this is our contract board. Short, character-voiced beats from Mister Wobble ("I need a duck. A rubber one. Don't ask.") give the cartoon board its personality, and lines unlocking with faction rank matches "more troubles appear as you progress".

### S6 — Dead by Daylight: The Archives
- **Quest shape:** quest tomes whose steps unlock short lore entries; later reworked so quests track without being picked first.
- **Lesson for us:** each completed step adds a one-line "funny page" to a Brigade scrapbook (the journal line in the board). Cheap, collectible, and it makes a line feel like an episode.

## 3. Proposed quest chains

All chains use the contract shape in `quests.md` section 3 (`tier = "line"`, one step at a time, rank-gated) and only the bible's objective types: **eliminate, capture (hold a zone / carry an item out), survive while hunted, defend, escort, scavenge, quest boss**. Every beat is 140 characters or fewer.

**Rewards (all chains).** Every step pays the D118 template: about **150 to 250 Credits, 5 to 15 of one material, and 1 item in a Common to Rare band**, inside the contract caps (3 payouts a day, 600 Credits and 120 CP a day). CP per step is the normal contract CP (**15 to 30**). A finale adds **no CP lump**, only a bound unique reward, once per profile. A quest-boss step adds 1 Rift Shard (D109).

**Main questlines (D167).** Chain A is proposed as Sprinkle Square's main questline and Chain B as Toy Factory Floor's: finishing one opens the next Wacky World region for that player (`RegionUnlocks.MainLines`, OT-267). Chains C and D are side lines.

Legend: **[E]** exists in the repo today · **[N]** new, recommended in section 4.

### Chain A — *Wind Down the Mayor* (Sprinkle Square main questline)

Hook: the Wind-Up Mayor has declared a never-ending parade, and the square has not stopped marching for a week.

| Step | Objective | Beat (≤140 chars) | Enemies and encounters |
|---|---|---|---|
| 1 | **Eliminate** 6 Jelly Hecklers [E] in Sprinkle Square | Hecklers are booing the parade into overtime. Wobble them quiet so the Brigade can think. | Jelly Heckler [E] crowds by the fountain |
| 2 | **Scavenge** 4 coil springs [E: `coil_spring`] (carry out) | The Brigade needs springs to build a stop sign big enough for the Mayor. Bring four. | Clockwork Chick [E] pairs in the toy stalls |
| 3 | **Capture: hold** the bandstand zone 30 s | Take the bandstand and play the wrong song. The parade will have to stop and stare. | Hecklers [E]; the Mayor [E] may stomp over |
| 4 | **Survive while hunted** for 2 windows | Now the Mayor wants a word. Keep moving until his key runs down. | Wind-Up Mayor [E] hunts the squad |
| 5 | **Quest boss**: knock down the Wind-Up Mayor [E] (quest-boss variant) | Unwind him for good. Springs everywhere, nobody hurt, parade over. | Wind-Up Mayor [E]; the key-in-back windup is the telegraph |

Finale: bound title **"Parade Stopper"** and the bound cosmetic beam **"Confetti Trail"** (already named for the *Prank Wars* line in `quests.md` section 5). Finishing this line opens the next region (D167). The boss breaks apart into springs and confetti.

### Chain B — *Assembly Line Panic* (Toy Factory Floor main questline)

Hook: the toy factory has started building toys that build more toys, and nobody can find the off switch.

| Step | Objective | Beat (≤140 chars) | Enemies and encounters |
|---|---|---|---|
| 1 | **Eliminate** 8 Clockwork Chicks [E] on the factory floor | The line is laying clockwork chicks by the dozen. Catch eight before they hatch a plan. | Clockwork Chick [E] pairs |
| 2 | **Scavenge** 3 off-switch parts [N] (carry out) | The off switch was taken apart and hidden in the toy bins. Find all three pieces. | Toy Soldier Drone [N]; Clockwork Chicks [E] |
| 3 | **Defend** the switchboard, 3 waves | Rebuild the off switch. It's loud, and every toy on the floor heard that. | Clockwork Chick [E] and Toy Soldier Drone [N] waves |
| 4 | **Escort** the safety inspector ward [N] to the main lever | The inspector has to pull the lever herself. It's the rules. Get her there in one piece. | Jack-in-the-Box [E] ambush near the lever |
| 5 | **Quest boss**: knock down the Foreman Bot [N] | The Foreman won't stop the line. Show him what break time looks like. | Foreman Bot [N] (region boss), telegraphed |

Finale: bound title **"Union Rep"** and a bound cosmetic **"Gear Sparkle"** trail [N]. Finishing this line opens the next region (D167).

### Chain C — *Lost and Found* (side line, Sprinkle Square)

Inspired by the request board (S5) and fetch chapters (S4). No boss; friendly to new players.

| Step | Objective | Beat (≤140 chars) | Enemies and encounters |
|---|---|---|---|
| 1 | **Scavenge** 3 rubber ducks [E: `rubber_duck`] | Mister Wobble needs a duck. Three, actually. Don't ask. | Jelly Hecklers [E] |
| 2 | **Capture: carry out** a patchwork plush [E: `patchwork_plush`] | A kid lost a plush at the big top. Find it before the Jack does. | Jack-in-the-Box [E] lurks by the big top |
| 3 | **Escort** the lost balloon-seller ward [N] to the extract | The balloon seller floated off course. Walk her home and keep her balloons intact. | Clockwork Chicks [E]; Hecklers [E] |
| 4 | **Capture: hold** the lost-and-found booth 30 s | Open the booth for one big giveaway. Hold it while the Brigade hands things back. | Hecklers [E] waves |

Finale: bound title **"Finder of Things"** and a scrapbook page per step. Uses existing items only, except the balloon-seller ward.

### Chain D — *High Tea at the Cloud Docks* (side line, later region: Cloud Docks)

Waits for the Cloud Docks region. A bright, gentle finale for the Realm.

| Step | Objective | Beat (≤140 chars) | Enemies and encounters |
|---|---|---|---|
| 1 | **Scavenge** 4 golden kazoos [E: `golden_kazoo`] | The sky ships only dock for a kazoo chord. Gather four kazoos and practise. | Puffball Gull [N]; Hecklers [E] |
| 2 | **Defend** the mooring post, 3 waves | Hold the mooring while the airship ties up. The gulls think it's lunch. | Puffball Gull [N] waves |
| 3 | **Survive while hunted** for 2 windows | The Jack hitched a ride. Stay clear of its crank until the deckhands catch it. | Jack-in-the-Box [E] hunts the deck |
| 4 | **Quest boss**: knock down Captain Cumulus [N] | The captain won't let anyone off without a duel. Pop the cloud and claim the deck. | Captain Cumulus [N] (region boss), telegraphed |

Finale: bound cosmetic **"Cloud Puff"** beam pulse [N].

## 4. Recommendations (new items, mobs and bosses)

New entries are proposals only and need their own owner-approved listings. Values follow the existing cartoon bands in `ItemDb`.

| Id (suggested) | Kind | Role | Rarity / value band | Region | Why it fits this Realm |
|---|---|---|---|---|---|
| `off_switch_part` | Quest item (bound, no sell value) | Chain B step 2 scavenge target | Quest, 0 C | Toy Factory Floor | A fetch-and-place beat (S4) with a joke built in |
| `safety_inspector` | Escort ward (NPC config) | Chain B step 4 | n/a | Toy Factory Floor | A rule-follower in a lawless factory: comedy through contrast |
| `balloon_seller` | Escort ward (NPC config) | Chain C step 3 | n/a | Sprinkle Square | Gentle, readable, and her balloons show where she is |
| `toy_soldier_drone` | Mob | Marching wind-up toy that patrols in lines | Common mob, toy family | Toy Factory Floor | Related to the Clockwork Chick (D124 rule): another wind-up toy, not a copy |
| `puffball_gull` | Mob | Swooping cloud gull that steals small items | Common mob, sky family | Cloud Docks | A mild, slapstick pest; a cartoon cousin of pack-thief behaviour |
| `foreman_bot` | Boss (region boss) | Toy factory boss; telegraphed conveyor sweeps | Region boss | Toy Factory Floor | Breaks apart into gears and bolts; no real weapons |
| `captain_cumulus` | Boss (region boss) | Sky captain made of cloud; telegraphed gust and rain-drop slaps | Region boss | Cloud Docks | Pops into a harmless drizzle when beaten |
| `trail_gear_sparkle` | Cosmetic trail (bound) | Chain B finale | Unique | n/a | Fits the factory |
| `beam_cloud_puff` | Cosmetic beam (bound) | Chain D finale | Unique | n/a | Fits the sky docks |
| Titles "Parade Stopper", "Union Rep", "Finder of Things" | Titles | Finales | Unique | n/a | Cheap, readable rewards with no power |

**Already in the repo and used above [E]:**
- **Killers:** Wind-Up Mayor, Jack-in-the-Box (both in data, not placed yet).
- **Mobs:** Jelly Heckler, Clockwork Chick.
- **Items:** `coil_spring`, `rubber_duck`, `patchwork_plush`, `golden_kazoo`.
- **Finale cosmetic:** "Confetti Trail", already named in `quests.md`; its cosmetic listing is still new.
- **Objective types:** all seven exist.
- **Existing quest content to keep apart:** the hidden quest `wind_up_note` (`quests.md` section 7) already uses `wind_up_key`, so Chain A avoids that item.

## 5. Systems touched

| Chain / recommendation | Quests | Factions | Items | Mobs | Bosses | Economy |
|---|---|---|---|---|---|---|
| A *Wind Down the Mayor* | 5-step line; Sprinkle Square main questline (D167) | Toon Brigade CP, 15 to 30 per step | `coil_spring` [E] | Jelly Heckler, Clockwork Chick | Wind-Up Mayor quest-boss variant | Template rewards inside the caps; +1 Rift Shard |
| B *Assembly Line Panic* | 5-step line; Toy Factory Floor main questline (D167) | Toon Brigade CP | `off_switch_part` [N]; `safety_inspector` ward | Clockwork Chick, `toy_soldier_drone` [N] | `foreman_bot` [N]; Jack-in-the-Box ambush | As above |
| C *Lost and Found* | 4-step side line | Toon Brigade CP | `rubber_duck`, `patchwork_plush` [E]; `balloon_seller` ward | Jelly Heckler, Clockwork Chick | Jack-in-the-Box as a hazard | As above; no new items |
| D *High Tea at the Cloud Docks* | 4-step side line (waits for Cloud Docks) | Toon Brigade CP | `golden_kazoo` [E] | `puffball_gull` [N] | `captain_cumulus` [N] | As above; +1 Rift Shard |
| Finale cosmetics and titles | Finale rewards, once per profile | none (no CP lump) | Bound cosmetics [N] | none | none | No Credit value; owner-approved listings |
| Region unlocks | Chains A and B as main questlines | none | none | none | none | Unlocks give no CP (D167) |

## 6. Open questions for the lead

1. Chain A overlaps the existing *Prank Wars* line (`quests.md` section 5). Should *Prank Wars* stay the Brigade's general line and Chain A become Sprinkle Square's main questline, or should they merge?
2. Titles are not a system yet. If they are out, finales fall back to bound cosmetics only.
3. The Wind-Up Mayor as a quest boss needs the D74 quest-boss rules confirmed for a cartoon killer that breaks apart in slapstick.
