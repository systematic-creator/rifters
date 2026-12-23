# OT-253 — Quest research: Horror (Lantern's Rest)

**Document type:** Research and original quest proposals
**Status:** Research only. Proposals are not decisions: the lead reviews them and sys_owner approves anything before it becomes a decision or feeds OT-254.
**Realm:** Lantern's Rest (`horror`), faction **The Lantern Wake** (vendor Old Vesper)
**Regions used:** Slasher Town (region 1, live), Forest Cabin (region 2, live), Hollow Asylum and Lakeside Camp (later regions planned in `maps_genres.md`, not built)
**Content rating:** Roblox 13+ Moderate. Mood, never gore: no blood, wounds, corpses or body parts; jump scares sparingly; bosses telegraph attacks; alcohol-free.
**Companion doc:** [`docs/research/horror.md`](horror.md) (OT-246) covers loot, classes, NPCs, mobs and bosses for this Realm; this file covers quests only and does not repeat it.

---

## 1. Sources

Observations only. No names, characters, scenarios or text are taken from these works; everything in section 3 is an original take.

| # | Title | Author / studio | Kind | Public source |
|---|---|---|---|---|
| S1 | *The Game at Carousel* | Rob M. Lastrel | Horror LitRPG (novels) | https://audible.ca/topic/audiobooks-horror-litrpg |
| S2 | *Dungeon Crawler Carl* | Matt Dinniman | LitRPG / GameLit (novels) | https://www.goodreads.com/series/309211-dungeon-crawler-carl |
| S3 | *Spirit Core* | Jonathan Brooks | Paranormal LitRPG, dungeon core (novels) | https://audible.ca/series/Spirit-Core-Series-Audiobooks/B07ZWF88M2 |
| S4 | *All His Angels Are Starving* | Tess C. Foxes | Survival horror LitRPG (novels) | https://audible.ca/topic/audiobooks-horror-litrpg |
| S5 | Phasmophobia | Kinetic Games | Co-op investigation horror (game) | https://en.wikipedia.org/wiki/Phasmophobia_(video_game) |
| S6 | Lethal Company | Zeekerss | Co-op scavenge-and-extract horror (game) | https://store.steampowered.com/app/1966720/Lethal_Company/ |
| S7 | Dead by Daylight: The Archives / The Rift quests | Behaviour Interactive | Asymmetric horror, quest and lore tomes (game) | https://deadbydaylight.com/news/welcome-to-the-archives · https://deadbydaylight.com/news/archives-are-changing |
| S8 | Alan Wake 2 | Remedy Entertainment | Light-based survival horror, case solving (game) | https://store.epicgames.com/news/alan-wake-2-guide-to-surviving-the-horrors-within |

## 2. Notes per source (quest lessons)

### S1 — *The Game at Carousel*
- **Quest shape:** survival depends on learning the rules of a horror scenario and playing a role inside it, not on raw strength.
- **Progression:** knowledge carries over; each scenario teaches a rule the next one assumes.
- **Lesson for us:** a questline step can *teach a rule* of a threat (it hates light, it follows sound) and the next step can rely on it. Our killers already have readable rules (the Shade turns toward light, the Doll's music box), so steps can point at them.

### S2 — *Dungeon Crawler Carl*
- **Quest shape:** an audience-driven crawl; quests and achievements reward *how* you survive, with boxes of loot as visible payouts.
- **Rewards:** frequent small rewards with rarer, flashier ones at milestones.
- **Lesson for us:** a finale should feel like a show-stopper (a title and a cosmetic), while the steps pay small and steady, as our caps require. Tone note: its comedy and violence do not fit 13+ horror; we take only the payout rhythm.

### S3 — *Spirit Core*
- **Quest shape:** a haunted place that grows; the protagonist shapes the haunting over time.
- **Lesson for us:** a questline can be about a *place* that changes as you progress (a lamp relit, a chapel bell re-hung). In Rifters that change can live in the banner text and the quest marker set, without new map geometry.

### S4 — *All His Angels Are Starving*
- **Quest shape:** a trapped group, escalating survival rounds, rules revealed under pressure.
- **Lesson for us:** escalation inside a line (step 1 calm, last step hunted) maps directly onto our objective types: eliminate and scavenge early, survive-while-hunted and quest boss late.

### S5 — Phasmophobia
- **Quest shape:** each contract has one main goal (identify the ghost) plus small optional objectives that pay extra; equipment gathers evidence.
- **Lesson for us:** a step can be a *gather evidence* run: carry two or three clue items out (capture: carry out), each found by a readable tell. It rewards careful play instead of fighting, which suits the Lantern Wake.

### S6 — Lethal Company
- **Quest shape:** a quota of scrap value per cycle; scrap must physically leave with you; greed is the risk.
- **Lesson for us:** this is Rifters' extract loop already. A scavenge step with a count and an extract requirement ("bring 4 lantern wicks out") feels right; failing to extract loses the progress, which keeps the tension honest.

### S7 — Dead by Daylight: The Archives
- **Quest shape:** tomes of challenges that unlock lore entries (memories, logs); later reworked into always-active quests you do not have to pick before a match.
- **Lesson for us:** each completed step unlocks a short *lore entry* (one banner line, plus a journal line in the board). Our contracts already have a story beat per step; collecting them into a journal is a cheap way to make lines feel like chapters.

### S8 — Alan Wake 2
- **Quest shape:** light is a tool against darkness; safe havens of light; case boards that turn clues into deductions that open new areas.
- **Lesson for us:** "relight the lamps" is the natural verb for the Lantern Wake. Capture (hold a zone) steps can be framed as relighting a lamp; a step that opens a later region fits D167 (finishing a region's main questline opens the next region).

## 3. Proposed quest chains

All chains use the contract shape in `quests.md` section 3 (`tier = "line"`, one step offered at a time, rank-gated) and the objective types in the bible: **eliminate, capture (hold a zone / carry an item out), survive while hunted, defend, escort, scavenge, quest boss**. Each beat is 140 characters or fewer.

**Rewards (all chains).** Every step pays the D118 template: about **150 to 250 Credits, 5 to 15 of one material, and 1 item in a Common to Rare band**, inside the contract caps (3 payouts a day, 600 Credits and 120 CP a day). CP per step stays at the normal contract CP (**15 to 30**); a finale adds **no CP lump**, only a bound unique reward, once per profile. A quest-boss step adds 1 Rift Shard (D109).

**Main questlines (D167).** D167 unlocks a Realm's next region when a player finishes the current region's **main questline**. Chain A is proposed as Slasher Town's main questline and Chain B as Forest Cabin's; Chains C and D are side lines. This maps onto `RegionUnlocks.MainLines` (OT-267) once Lantern's Rest has a second region.

Legend: **[E]** exists in the repo today · **[N]** new, recommended in section 4.

### Chain A — *Lamplighter's Round* (Slasher Town main questline)

Hook: the Wake's street lamps have gone dark one by one; Old Vesper wants them lit before the town forgets them.

| Step | Objective | Beat (≤140 chars) | Enemies and encounters |
|---|---|---|---|
| 1 | **Eliminate** 6 Gremlins [E] in Slasher Town | Gremlins chewed the lamp wiring on Elm Street. Thin them out so the Wake can work. | Gremlin [E] packs near the bus stop |
| 2 | **Scavenge** 4 lantern wicks [N] (carry out) | The lamps need wicks. Search the hardware drawers and bring four out. | Hollowed Townsfolk [E] wander the side streets |
| 3 | **Capture: hold** the Main and Elm lamp zone 30 s | Light the first lamp and hold it. Light carries, and something will notice. | Hollowed [E]; the Masked Slasher [E] may roam near |
| 4 | **Survive while hunted** for 2 windows | The lamp drew the Masked Slasher. Keep moving until the Wake signals all clear. | Masked Slasher [E] hunts the lamp-lighter |
| 5 | **Quest boss**: knock down the Masked Slasher [E] (quest-boss variant) | End the hunt. The Slasher's mask stays down, and the street stays lit. | Masked Slasher [E], telegraphed attacks |

Finale: bound title **"Lamplighter"** and a bound cosmetic beam **"Street-Lamp Amber"** [N] (a warmer variant of the existing `beam_amber`). Finishing this line opens the next region for that player (D167).

Rewards by step: steps 1 to 4 use the template; step 2's item roll favours **horror valuables already in ItemDb** (`polaroid_photo`, `cassette_tape`, `carnival_ticket_stub`) [E]; step 5 adds 1 Rift Shard.

### Chain B — *The Bramble Vigil* (Forest Cabin main questline)

Hook: the trail lanterns into the woods keep going out, and the Thornmother's roots are pushing toward the cabin.

| Step | Objective | Beat (≤140 chars) | Enemies and encounters |
|---|---|---|---|
| 1 | **Eliminate** 6 Thornlings [E] on the cabin trail | Thornlings choked the trail again. Cut back six so the lanterns can pass. | Thornling [E] clusters along the trail |
| 2 | **Capture: carry out** the cabin's ledger of lights [N] | The keeper logged every lamp she lit. Find her ledger in the cabin and get it out. | Glimmer [E] orbs drift near the cabin |
| 3 | **Defend** the trailhead lantern post, 3 waves | Hold the post while the Wake refills the lantern. Three waves come from the trees. | Thornling [E] waves, a Glimmer [E] in wave 3 |
| 4 | **Escort** the lantern-bearer ward [N] to the clearing rift | The bearer carries the flame deeper in. Keep them lit until the clearing. | Thornlings [E]; the Phantom Bride [E] may roam |
| 5 | **Quest boss**: knock down the Thornmother [E] | The roots lead to her. Put the Thornmother down so the trail stays open. | Thornmother [E] (region boss), telegraphed |

Finale: bound title **"Keeper of the Vigil"** and a bound cosmetic **"Bramble Lantern"** trail [N]. Finishing this line opens the next horror region (D167).

### Chain C — *Echoes on the Tape* (side line, Slasher Town, investigation)

Inspired by evidence-gathering (S5) and lore entries (S7). Quiet, careful steps; no boss.

| Step | Objective | Beat (≤140 chars) | Enemies and encounters |
|---|---|---|---|
| 1 | **Scavenge** 3 unmarked VHS tapes [E: `unmarked_vhs_tape`] (carry out) | Someone taped the carnival at night. Old Vesper wants every copy. | Gremlins [E], the Clown [E] at the carnival |
| 2 | **Capture: hold** the projection booth zone 30 s | Play the tape where it was filmed. Hold the booth while it runs. | The Clown [E] is drawn by the projector light |
| 3 | **Capture: carry out** a cursed film reel [E: `cursed_film_reel`] | The tape points to one reel. It belongs with the Wake, not the carnival. | Hollowed [E]; Killer Doll [E] music box nearby |
| 4 | **Survive while hunted** for 2 windows | The reel is heard as well as seen. Keep moving until it goes quiet. | Killer Doll [E] hunts the carrier |

Finale: bound title **"Archivist of the Wake"** and a journal entry per step (lore lines in the board). No new items needed; uses existing valuables.

### Chain D — *Bells for the Lost* (side line, later region: Hollow Asylum)

Waits for the Hollow Asylum region. Inspired by a place that changes as you progress (S3) and escalating rounds (S4).

| Step | Objective | Beat (≤140 chars) | Enemies and encounters |
|---|---|---|---|
| 1 | **Scavenge** 5 bell clappers [N] | The asylum chapel bells were stripped. Find the clappers and bring them home. | Hollowed [E]; Asylum Wanderer [N] |
| 2 | **Defend** the chapel stair, 3 waves | Hold the stair while the Wake re-hangs the bells. They will come for the noise. | Asylum Wanderer [N] waves |
| 3 | **Escort** the bell-ringer ward [N] to the tower | The bell-ringer needs the tower. Keep them safe up the long stair. | Asylum Wanderer [N]; Glimmer [E] |
| 4 | **Quest boss**: knock down the Matron of Keys [N] | The Matron locked the tower long ago. Take her keys and let the bells ring. | Matron of Keys [N] (region boss), telegraphed |

Finale: bound cosmetic **"Chapel Bell Chime"** [N] (a sound-only emote or beam pulse; owner approval needed).

## 4. Recommendations (new items, mobs and bosses)

New entries are proposals only and need their own owner-approved listings. Values follow the existing bands in `ItemDb` (horror valuables run from about 25 to 300 Credits).

| Id (suggested) | Kind | Role | Rarity / value band | Region | Why it fits |
|---|---|---|---|---|---|
| `lantern_wick` | Quest item (bound, no sell value) | Chain A step 2 scavenge target | Quest, 0 C | Slasher Town | The Wake relights lamps; a wick is a mundane, 13+ object |
| `ledger_of_lights` | Quest item (bound) | Chain B step 2 carry-out | Quest, 0 C | Forest Cabin | A keeper's log is an investigation beat, no gore |
| `bell_clapper` | Quest item (bound) | Chain D step 1 scavenge target | Quest, 0 C | Hollow Asylum | A chapel bell part; ties the asylum to the Wake's lights and sounds |
| `lantern_bearer` | Escort ward (NPC config) | Chain B step 4 escort | n/a | Forest Cabin | Reuses the escort ward rules; a lantern carrier is on-theme |
| `bell_ringer` | Escort ward (NPC config) | Chain D step 3 escort | n/a | Hollow Asylum | As above |
| `asylum_wanderer` | Mob | Mid mob for the asylum (shuffling, avoids light) | Common mob, horror family | Hollow Asylum | A related creature to the Hollowed (D124 rule), not a copy |
| `matron_of_keys` | Boss (region boss) | Asylum region boss; telegraphed key-ring sweep | Region boss | Hollow Asylum | Original, 13+; jangling keys are a readable telegraph |
| `beam_streetlamp` | Cosmetic beam (bound) | Chain A finale | Unique | n/a | A warm variant of `beam_amber` [E] |
| `trail_bramble_lantern` | Cosmetic trail (bound) | Chain B finale | Unique | n/a | Fits the cabin trail and the Thornmother |
| Titles "Lamplighter", "Keeper of the Vigil", "Archivist of the Wake" | Titles | Finales | Unique | n/a | Cheap, readable rewards with no power |

**Already in the repo and used above [E]:**
- **Mobs:** Gremlin, Hollowed Townsfolk, Thornling, Glimmer.
- **Killers:** Masked Slasher, Clown, Killer Doll, Phantom Bride, Thornmother.
- **Items:** `unmarked_vhs_tape`, `cursed_film_reel`, `polaroid_photo`, `cassette_tape`, `carnival_ticket_stub`.
- **Cosmetics:** `beam_amber`.
- **Objective types:** all seven exist in `quests.md` section 2.

## 5. Systems touched

| Chain / recommendation | Quests | Factions | Items | Mobs | Bosses | Economy |
|---|---|---|---|---|---|---|
| A *Lamplighter's Round* | 5-step line; main questline for Slasher Town (D167) | Lantern Wake CP, 15 to 30 per step | `lantern_wick` [N]; existing valuables in rolls | Gremlin, Hollowed | Masked Slasher quest-boss variant | Template rewards inside the caps; +1 Rift Shard |
| B *The Bramble Vigil* | 5-step line; main questline for Forest Cabin (D167) | Lantern Wake CP | `ledger_of_lights` [N]; `lantern_bearer` ward | Thornling, Glimmer | Thornmother | As above |
| C *Echoes on the Tape* | 4-step side line | Lantern Wake CP | Existing tapes and reel only | Gremlin, Hollowed | Clown, Killer Doll as hunters | As above; no new items |
| D *Bells for the Lost* | 4-step side line (waits for the asylum) | Lantern Wake CP | `bell_clapper` [N]; `bell_ringer` ward | `asylum_wanderer` [N] | `matron_of_keys` [N] | As above; +1 Rift Shard |
| Finale cosmetics and titles | Finale rewards, once per profile | none (no CP lump) | Bound cosmetics [N] | none | none | No Credit value; owner-approved listings |
| Region unlocks | Chains A and B as main questlines | none | none | none | none | Unlocks give no CP (D167) |

## 6. Open questions for the lead

1. Should Chain A replace the existing *Keep the Light* line in `quests.md` section 5 (they share the lamp theme), or should *Keep the Light* become the Slasher Town main questline and Chain A a side line?
2. Titles are not a system yet. If titles are out, finales fall back to bound cosmetics only.
3. Quest-boss variants of the Masked Slasher and the Thornmother need the D74 quest-boss rules; confirm that both are allowed as quest bosses.
