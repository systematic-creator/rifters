# Quests: contracts, objectives and questlines

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](DECISIONS.md). Building waits for signed-off specs.
>
> - **D291 Squad access before parties.** Until parties ship, **every squad member needs region access**. Once parties ship, only the leader does (D215). **Party visits to a Personal Realm (D207) begin when parties ship.** Replaces the lead interpretation in D220 that applied both rules to queued squads. *Design note:* until parties ship, Realms stay Private.
> - **D292 Convergence reward outside the FP cap.** The Convergence's one-time FP reward is a **one-time milestone outside the 600 FP weekly cap** (D209). The D211 check counts **only each player's own faction points** (owner decision **D382**, 2026-12-30); the earlier server-highest Convergence unlock is **superseded by D382**. *Lead interpretation, pending owner change:* the weekly cap applies before the genre multiplier, as D41 does for daily caps.
> - **D301 Carried squadmates' progress.** *Lead interpretation, pending owner change:* a squadmate carried into a locked region **earns quest progress but no region unlock**. They unlock that region only through their own main questline (D167). If the leader leaves, carried members finish the raid. The quests spec makes sure carried progress cannot by itself grant an unlock.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D209 Weekly FP cap.** FP is capped at **600 per faction per week**. Rank thresholds stay. *Design note:* under D41 caps apply before the genre multiplier unless the spec and owner settle otherwise. *(2026-12-29: see D292.)*
> - **D212 One tag registry.** Rifters gets **one general tag registry**, modelled on System Lands but **without gradual discovery**. It is researched and specified **before** the crafting and Personal Realm specs. Details in research 22 stay proposals except where D282 to D284 decide them.
> - **D213 Codex.** Rifters gets a **codex** combining a **bestiary, glossary and lore journal**. *Lead interpretation, pending owner change:* bestiary entries unlock on first encounter and deepen with defeats; lore comes from hidden quests and bosses; entries start short and grow with each region. Details in research 23 stay proposals except where D285 to D288 decide them.
> - **D214 Region locks apply to everyone.** When quest-based region locks (D167) turn on, they apply to **everyone, existing players included** (confirmed by the owner in **D383**, 2026-12-30). Existing players keep no grandfathered access to Forest Cabin or Rust Junction. *Lead default (D383):* each affected existing player sees a friendly **one-time notice** explaining why and pointing to the main questline.
> - **D215 Leader access for squads.** **Only the squad leader** needs region access for the squad to enter. Narrows D167's per-player Drop Select for squads. *(2026-12-29: see D291.)* *(2026-12-29: see D301.)*
> - **D216 New multi-route main questline.** An **entirely new main questline** with **multiple routes to completion** opens the first locked region. Rewards **vary by route** and stay inside the income caps.
> - **D217 Main quests at the reward cap.** Main quests **unlock on claim**, and main claims are **shown first**. Existing caps stay.
> - **D218 Contract rewards.** Offer **more contracts with smaller rewards** inside the income caps, rather than one consolidated daily and weekly payout per faction.
> - **D244 No forced boss lures.** **Forced boss lures are removed** and encounters rely on exploration. Replaces D35's timed lure. *Design note:* the combat spec keeps the opt-in "survive while hunted" objective working, since only forced lures were removed.
> - **D246 Events and challenges.** **One Rift Challenge** may appear alongside a rare event.
> - **D259 Quest bosses later.** Quest bosses (D74) come **later, as optional side-line finales**.
> - **D271 Guide quests.** Advanced hints and refreshers are delivered as **short optional guide quests** framed as "filler" quests.
> - **D272 Community goals.** Community goals use a **global counter with cosmetic rewards**. This needs cross-server storage; targets still need owner approval (D125).
> - **D283 Undead tag.** The **undead** tag covers creatures designed as undead **plus horror spirits**.
> - **D284 Mob kills in tagged quests.** Mob kills **count toward tagged quests after the quest rework**. Until then D143 holds.

> **Rev 50 update (2026-12-29):** main questlines unlock regions (D167) and carry no faction-rank requirement. Mob kills give no quest credit at launch (D143), so launch objectives use capture, scavenge or other approved steps; boss objectives are separate. Region-specific steps count only in that region.


> Design and phasing. **Partly built (rev 50):** the contract board, quest data for five genres and six objective modules exist, but no raid runtime starts the objectives or commits contract progress at extraction yet, and no main questlines are assigned. See [`status.md`](status.md). Approved by the owner on 2026-12-07 (t70u): "active quests/questlines (factions and otherwise) with actual objectives (capture, survive [automatically hunted], eliminate, defend, etc.) and rewards (gear, equipment, money, contribution, etc.) ... rare events or rare quests".
> Read [`GAME_BIBLE.md`](../../../docs/GAME_BIBLE.md) sections 3.3 (bosses, formerly killers, and Pressure), 3.7 (economy), 3.8 (factions) and 3.9 (the Convergence) first. Today's quests are the faction dailies and weeklies in [`factions.md`](factions.md) section 3; this design **extends** them, it does not replace the Convergence quest.

## 1. What the player sees

- **The contract board (hub).** A board in the plaza (placed by the board listing, not today's faction panel) with two tabs: **Faction contracts** (one set per open faction, taken from that faction's vendor) and **Freelance jobs** (no faction; Credits and small item rewards only). The faction panel keeps its shop and sell tabs; its quest tab becomes a link to the same list.
- **Accept up to 3 contracts at a time.** Each shows the objective, the map or genre it needs, the reward, a one-line story beat and any warning ("You will be hunted"). Abandon is free. A contract the squad leader accepts can be shared with the squad (see 6).
- **The raid tracker (HUD).** A small card in the top-left shows the active contract: its title, one line of objective text and a progress bar ("Hold the water tower 14 / 30 s", "Wolves 3 / 6"). It sits inside the TV safe area (`SafeArea`), 5 lines tall at most, never over the compass or the chase banner, and pulses once when progress changes. Gamepad: **hold D-pad Left** (View is reserved for the Roblox menu) expands the card to all active contracts and **LB/RB** page through them; **B** closes. No cursor is needed. Phone: tap the card to expand. Red is reserved for danger, so the card uses the faction accent colour; a failed objective shows grey, not red.
- **Completion** shows a banner at extraction and a claim button at the board (rewards are paid at claim, so a death after extraction cannot lose them).

## 2. Objective types

Every objective is **server-authoritative** and built on a system that already exists. Phase column: 1 launches with the contract board; 2 and 3 follow.

| Type | Player goal | Built on | Phase |
|---|---|---|---|
| **Quest boss** (D74, design) | Defeat the quest boss, which spawns while the contract is active, then extract. Quest bosses use the boss rules: 2 revivals, each a new phase; dead for the rest of the raid after the final death. It spawns anywhere in the region and replaces the region's region boss for that raid (D100); its reward is the normal contract reward plus 1 Rift Shard (D109). First uses: the Trapper (western questline step 5) and the Hollow Knight (fantasy questline step 5) | `KillerKnockout`, `KillerAI` spawn | later |
| **Eliminate** | Defeat N mobs of a family, N mobs of any kind, or knock out / finish a named killer | `MobCredit` (the same credit as `drive_off`), `KillerKnockout` (3 knockouts = final death), `Melee.swing` | **1** |
| **Capture** | A: hold a zone for N seconds, or B: carry a marked item to extract | `Zones` (new `EX_QuestZone` marker, like `EX_Hazard`), `LootSpawner` (spawns the item), `Extraction` | **1** |
| **Survive while hunted** | Stay alive N seconds while a killer is locked onto you | `Config.Pressure` / `KillerPressure` (the lure), `KillerAI` | 2 |
| **Defend** | Keep a beacon or generator alive for N waves of mobs | `MobDirector` wave spawns, `Zones`, a health attribute on a part | 2 |
| **Escort** | Walk a ward NPC from A to the extract | `MobSteering` follow logic, `Extraction` | 3 |
| **Scavenge** | Find N of a marked item type in containers | `Containers`, `LootSpawner`, `ItemDb` | 2 |

Rules for every type:

- Progress counts **only inside a raid on a map the contract names** (or any map of the contract's genre, via `MapList` genre). Hub activity never counts.
- Contracts complete **at extraction**, like `drive_off` today ("report back alive"). Death, time-out and disconnect pay nothing, and a carried quest item is lost like any loot.
- No objective may require the player to do something unsafe on purpose (stand in a hazard, hit another player). There is no player-versus-player objective.
- A contract never changes a killer's damage, speed or telegraph rules (bible 3.3).

### 2.1 Eliminate (phase 1)

Variants: `mob_family` (N of `gremlin`, `dust_coyote`...), `mob_any`, `killer_knockout` (knock out the named killer once; needs a squad member to land the third knockout hit, credit goes to everyone who damaged it in the window). Reuses `MobCredit`; no new combat code. Mob spawns are already continuous (bible 3.4), so a quest never needs special spawns, only a target count that fits a 10 to 12 minute raid (4 to 8 mobs).

### 2.2 Capture (phase 1)

- **Hold a zone:** a map places 1 to 3 `EX_QuestZone` markers (radius 6 to 14, with an `id` attribute). A contract names a zone id or "any zone". The server counts seconds while **at least one quest-holding squad member is inside and alive**; leaving pauses (it does not reset). Holding a zone makes noise like extraction does (`Noise`), so it draws killers and is a real risk.
- **Carry a marked item:** the server spawns one **quest item** (a bound, unsellable item with no stash value) at a map-defined `EX_QuestItem` marker or in a loot spot, shows a tracker beacon to the holder only, and completes when its carrier extracts with it. It drops like normal loot on death (a squad mate can pick it up and finish the contract for the holder's whole squad). It does not take backpack weight beyond 2.

### 2.3 Survive while hunted (phase 2)

A hunted contract uses `KillerPressure`'s lure, but **locked to the contract holder**. It must not ruin the squad's raid:

- **Opt-in only, and the whole squad sees it.** A "hunted" contract carries a warning; when a squad leader accepts it for the squad, every member gets a confirm. Anyone can decline and just doesn't share it.
- **Hunt windows, not constant pursuit:** up to 3 windows of `Config.Pressure.LureSeconds` (45 s) each, at least 60 s apart, and a total hunted time of 35 percent of the raid or less. The killer targets the holder only: the lure goal follows the holder, never another player, and the killer is the map's normal roaming killer (no extra killer, no new stats).
- **Safety valves:** the window ends early if the holder is knocked out, reaches an extract or is farther than `MinRoamRadius` x 1.5 from every other player (it never drags a killer into a lone straggler's squad); no window starts in the last 90 s of the raid or while another killer is already hunting.
- **Success:** the holder is alive when the last window ends **and** extracts. A squad mate being hunted instead earns them nothing, but they are never penalised.

**Implemented (OT-163).** The rules are in `Shared/Quests/init.luau` (`Quests.Hunt`, `huntProblems`, `huntProgress`, `huntStep`), the raid side is `Server/QuestObjectives/SurviveHunted.luau`, and the one hook into pressure is `KillerPressure.setHunt` (no provider means pressure is unchanged). How the rules above are applied:

- **The contract:** kind `survive`, variant `hunted`, `warn = "hunted"` (validation refuses a survive contract without the warning). `target.count` is the number of windows to survive: 1 to 3 for a daily, up to 9 for a weekly.
- **Windows:** at most 3 per raid of `Config.Pressure.LureSeconds`, at least 60 s apart, none before `Config.Pressure.FirstSeconds`, none starting in the last 90 s, and the total at most 35 percent of the raid. One holder per window: the holder with the fewest windows so far, then the lowest user id. Squad mates who did not accept their own copy of a shared contract are never holders, so they are never hunted.
- **Ending a window:**
  - It counts (one `hunt_survived` event for the holder) only if a killer was actually lured onto them, at the end of the window or when the holder reaches an extract.
  - Being downed or leaving ends it and fails the holder for the rest of the raid.
  - Straying farther than `MinRoamRadius` x 1.5 from every other raider ends it without credit. A solo holder is never a straggler.
  - No window starts while a killer is already hunting (`KillerPressure.HuntBusy`).
- **Progress:** as for every contract, progress is committed only when the holder extracts, so dying after a window still loses it. A daily asking for 2 windows may be finished over two raids.
- **Contracts:** non-test questlines in `Shared/Quests/contracts/` now use this objective, beside the `hunted_fixture` test pool. It pays nothing in raids until objectives are wired into the raid runtime; check rewards with `economy_sim`.

### 2.4 Defend, escort, scavenge (phases 2 and 3)

- **Defend:** a beacon or generator part with a health attribute; 3 waves of 4 to 6 mobs from `MobDirector`, each telegraphed with a banner and a rift sound. The beacon is repaired by holding its prompt. Waves spawn at the existing 40 to 110 stud ring but only toward the objective. No killer is added.
**Defend implemented (OT-164).** The rules are in `Shared/Quests/init.luau` (`Quests.Defend`, `defendProblems`, `defendProgress`, `newDefense`, `defendStep`, `defendRepair`, `defendSpawnPoints`), and the raid side is `Server/QuestObjectives/Defend.luau`.

- **The contract:** kind `defend`, `target.count` is the number of defenses (1 to 3). It must name its maps, because the beacon stands at a map's `EX_QuestDefend` site. It has no family, killer, zone or items.
- **The beacon:** a primitive post (3 parts, no lights or Neon) with a `Health` attribute (100). Its prompt **Repair** (hold 2 s, X on a controller, E on a keyboard) adds 20 health and is enabled only while a defense runs.
- **A defense:**
  - A holder walking within 24 studs of the beacon starts it.
  - There are 3 waves of 4, 5 and 6 mobs.
  - Each wave is telegraphed 6 s ahead with a message ("Wave 1 of 3 is coming for the beacon") and an existing raid sound. The sound key is `door_slam`, since no rift sound exists yet.
  - Waves are 20 s apart.
  - A wave uses the map's own mob families through `MobDirector`: a separate director in manual mode whose markers are points 40 to 110 studs from the squad, within a 120 degree arc on the far side of the beacon. Mobs come through the objective, never from behind.
  - A wave is over when its mobs are dead, when nothing of it is left 30 s after it started, or at 90 s (the line held).
- **The beacon's health:**
  - Each mob within 10 studs takes 2 health a second.
  - During a wave, no holder within 40 studs takes another 1 a second.
  - At 0 health the defense fails for this raid: no progress, and the contract stays active.
- **Success:** after the third wave, one `defend_held` event is reported for the holders. As with every contract, it is shared with each squad member who holds the contract and banked only when they extract. A lost raid banks nothing.
- **Wiring (the lead's, in the raid boot):** call `Defend.start({ mapId, site, raiders, isActive, mobs })` once, after the raid's `MobDirector`. `site` is the `EX_QuestDefend` marker and `mobs` is the context passed to `MobDirector.start`.
- **Contracts:** non-test questlines in `Shared/Quests/contracts/` now use this objective, beside the `defend_fixture` test pool. It pays nothing in raids until objectives are wired into the raid runtime; check rewards with `economy_sim`.

- **Escort:** a slow ward NPC (walks at 10, below player walk speed 12) follows the nearest holder with `MobSteering`; if it is left behind more than 40 studs it waits. It cannot die in phase 3 (it hides and the quest fails softly) to avoid frustration.

**Escort implemented (OT-165).** The rules are in `Shared/Quests/init.luau` (`Quests.Escort`, `escortProblems`, `escortProgress`, `newEscort`, `escortStep`). The raid side is `Server/QuestObjectives/Escort.luau`, and the NPC is built by `EscortWard.luau` next to it.

- **The contract:** kind `escort`, `target = { count, to }`.
  - `to` is `"marker"` (the map's `EX_QuestEscortEnd`) or `"extract"` (any extract zone, **and any rift point**, `rift_points.md`; a sealed rift counts for delivery, the extraction itself needs it open). `EX_QuestEscortEnd`, `EX_QuestZone` and `EX_QuestItem` stay at least 30 studs from every rift point, and defend waves never spawn inside a rift's 40-stud clearance.
  - `count` is 1 to 2 escorts.
  - It must name its maps, because the ward starts at a map's `EX_QuestEscortStart`. It has no family, killer, zone or items.
- **The ward:** a hooded traveller built from 5 primitive parts plus the root.
  - It is 2.6 studs wide, so it never blocks a 4 stud doorway, and about 5.5 studs tall with a "Ward" name tag, so it reads at 20 studs.
  - It is slate blue, never red. It has no meshes, asset ids, lights or drink props.
  - It cannot be hurt: an invisible `ForceField`, a locked Dead state, and health reset on any change. Killers (`targets()`) and mobs (`alivePlayers`) only target players, and melee only hits killers and mobs, so nothing chases or hits it.
- **Following:**
  - A holder within 12 studs starts the escort.
  - The ward then walks at 10 (below the player's 12) toward the nearest holder with `MobSteering`, and stops 6 studs short.
  - If every holder is more than 40 studs away it waits, and the holders get "The ward stopped. Go back for it.".
  - After 90 s of waiting (for example when every holder is downed or gone) it hides, and the escort fails softly for this raid: no progress, and the contract stays active.
- **Success:** the ward within 10 studs of a goal reports one `escort_delivered` event for the holders. As with every contract, it is banked only when a holder extracts.
- **Wiring (the lead's, in the raid boot):** call `Escort.start({ mapId, start, finish, extracts, raiders, isActive })` once.
- **Contracts:** non-test questlines in `Shared/Quests/contracts/` now use this objective, beside the `escort_fixture` test pool. It pays nothing in raids until objectives are wired into the raid runtime; check rewards with `economy_sim`.
- **Scavenge:** N of a marked item type from containers in the raid; items are real, rolled by the server, and the contract counts them at extraction (like `extract_items`).

**Scavenge implemented (OT-166).** The rules are in `Shared/Quests/init.luau` (`Quests.Scavenge`, `soldItems`, `scavengeProblems`, `scavengeProgress`, `newFinds`, `scavengeTake`, `scavengeGive`, `scavengeLeave`), and the raid side is `Server/QuestObjectives/Scavenge.luau`.

- **The contract:** kind `scavenge`, `target = { items = { itemId, ... }, count = N }`. It names 1 to 4 existing `ItemDb` ids. Validation refuses:
  - weapons (they are instances);
  - repeated or unknown ids;
  - a family, killer or zone filter;
  - **anything the General Store or a faction shop sells**, so there is never a buy-then-deliver loop. `QuestService` passes the sold list (`Quests.soldItems(Shop, factions)`) to every pool.
- **What counts:** only loot found in this raid and carried out.
  - One ledger per raid server adds what raiders take from the world: loot spots, containers, mob and killer drops.
  - It subtracts what they drop or use, and what a raider carries out or loses when downed.
  - An extracting raider is credited `min(carried, ledger)` per item.
  - Effects:
    - A loadout item never entered the ledger, so stash items never count.
    - Handing one to a squad mate is a drop and a pick-up, which nets to nothing.
    - The raid is never credited more of an item than its raiders found.
- **Sharing and banking:** the credit is one `scavenge_extracted` event. It is reported before `QuestService.onExtract`, so it is committed in the same save. As with every contract, it goes to each squad member who holds the contract, and each of them banks it when they extract. A lost raid banks nothing.
- **Wiring (the lead's, in the raid boot):**
  - `Scavenge.start()`;
  - `onTaken` after a pick-up;
  - `onGiven` after a drop or a use;
  - `onExtract(player, carried)` before `QuestService.onExtract`;
  - `onLost(player, carried)` on any other end.
- **Contracts:** non-test questlines in `Shared/Quests/contracts/` now use this objective, beside the `scavenge_fixture` test pool. It pays nothing in raids until objectives are wired into the raid runtime; check rewards with `economy_sim`.

## 3. Contract data

Pure data in `shared/src/shared/Quests/` (one file per quest pool, like `Factions/`): `contracts/<pool>.luau`. A contract:

```
{ id = "western_coyote_cull", kind = "eliminate", variant = "mob_family",
  target = { family = "dust_coyote", count = 6 },
  scope = { genre = "western" },            -- or { maps = { "dust_creek" } }
  faction = "western", rank = 1,            -- minimum faction rank (nil for freelance)
  tier = "daily" | "weekly" | "line",       -- how it is offered (see 5)
  reward = { coins = 90, cp = 25, items = { { id = "bandage", count = 2 } } },
  story = "The coyotes took Hale's mare. He wants them thinned out.",
  warn = nil }                              -- "hunted" etc.
```

`Quests.luau` (pure rules, no Roblox services) validates pools, picks the offer for a day or week (the same deterministic UTC rotation as `Faction.luau`, same for everyone), and tracks progress through small pure functions so every rule has a test. A pool whose maps, items or mobs do not exist is simply not offered (the same rule faction quests use today).

## 4. Rewards and the economy

- **Reward kinds:** Credits, faction points (FP), existing **gear and equipment** (items from `ItemDb`; never new items inside a quest PR), consumables, and for questline finales a **bound unique reward**: a cosmetic beam (the `Cosmetics` system) or an existing bound item. New unique items or cosmetics are separate, owner-approved listings. Nothing is bought with Robux; quests never sell power.
- **Semi-random rewards (D110):** rewards for quests and contracts, and rewards generally, are semi-random and shown as a range line, for example "Reward: 200C, 10 Scrap, 1 Common-Rare item" ("Scrap" means the existing Scrap Metal, `scrap_metal`; D123). Structure: a **fixed Credits range**, a **material range**, and an **item roll with a rarity band**. Pools are keyed by **quest type x genre x rarity**. *Confirmed (D118):* about 150 to 250C, 5 to 15 of one material, and 1 item in a Common to Rare band is the **reward template for all quest types**, scaled per pool by quest type, genre and rarity. The numbers stay tunable drafts. A quest boss contract pays its pool reward plus 1 Rift Shard (D109). Boss loot by tier (D105) is separate. "Scrap" means the existing `scrap_metal` (Scrap Metal); settled by D123. The caps and swap rule below still apply, and the economy sim checks the drafts at restart.
- **Rewards replace income, not add to it.** Contracts launch as a **swap**: each open faction's quest rotation gives up slots to contracts of **equal or lower** total value (daily 3 becomes 2 plus 1 contract; weekly 2 becomes 1 plus 1 contract), and freelance jobs pay out of a fixed budget instead of a new faucet. The economy sim (`tools/economy_sim.luau`) gets a contracts model and **must show** for every archetype (cautious, steady, greedy) in the PR:
  - total Credit income per day within +3 percent of the baseline in `docs/economy.md` (about 4,800 Credits per day for a steady player at OT-061);
  - total FP per day per faction **not above** the baseline; and **no tier reached earlier than today** (the current pace, the top tier in about 7 to 26 days depending on the faction, is the fastest acceptable; the owner wants faction progression slow);
  - quests (all sources together) at most half of all Credit income (benchmark B8, which is about 38 to 45 percent today), so every new open faction cuts the per-faction slots further;
  - no buy-then-deliver loop (a contract never asks for an item the faction or General Store sells for less).
- **Caps (server, per profile, UTC):** at most 3 contract payouts per day and 12 per week; at most 600 Credits and 120 FP from contracts per day (before the swap is subtracted). **These caps apply before the class genre multiplier** (D41, [`classes.md`](classes.md) section 5): an own-genre class can reach 132 FP and 660 Credits, a 0.60 pairing 72 FP and 360 Credits; `economy_sim` must be re-run for this before tuning is final; gear rewards at most 1 per week; questline finale rewards once per profile; freelance jobs at most 2 per day. Caps live in `Config.Quests` and are checked in the same save that pays.
- **Faction contribution** from quests follows `Faction.luau` (lifetime FP sets rank, spending never lowers it). Quest FP never bypasses the rank pace: questlines add no extra FP beyond their steps' normal contract FP, and a finale gives an item, not a FP lump.

## 5. Questlines (3 to 5 steps)

A questline is an ordered chain of contracts from one faction vendor; a step unlocks at a faction rank, only one step is offered at a time, and each step has a short story beat (two lines in the board and one banner on completion). Tone is 13+: tension and mystery, never gore. Steps marked P1/P2/P3 use the phase of their objective type; **phase 1 ships steps made only of eliminate and capture**, the other steps appear when their type does.

| Faction (vendor) | Line | Steps (objective · beat) | Unique finale |
|---|---|---|---|
| **The Lantern Wake** (horror, Old Vesper) | *Keep the Light* | 1 Eliminate 6 Hollowed (P1) · the town stopped answering the lanterns. 2 Capture: hold a street lamp zone 30 s (P1) · relight the first lamp. 3 Capture: carry the Wake's lantern core out (P1) · it must not stay out here. 4 Survive hunted: 2 windows (P2) · whatever hunts the lamp follows it. | Bound cosmetic beam "Wake Lantern" (new cosmetic listing) |
| **Dust Creek Outfit** (western, Sheriff Hale) | *The Long Way to Boot Hill* | 1 Eliminate 6 Dust Coyotes (P1) · they took Hale's mare. 2 Capture: hold the water tower zone (P1) · a lookout for the road. 3 Capture: carry the town ledger out of the depot (P1) · proof someone is running the Trapper. 4 Defend the freight shed generator, 3 waves (P2) · the Outfit holds the line. 5 Quest boss: defeat the Trapper (D74; was "eliminate / knock out the Trapper once", P1) · end of the road. | Bound cosmetic beam "Marshal's Star" |
| **Rust Caravan** (post-apoc, Mara Dusk) | *Fuel Run* | 1 Scavenge 4 fuel cans (P2) · the caravan is dry. 2 Capture: hold the pump yard 30 s (P1) · the convoy needs a stop. 3 Eliminate 8 mobs of any kind (P1) · clear the road. 4 Escort the tanker ward to the extract (P3) · the long way home. | Bound existing gear piece chosen by the listing (a convoy-themed rarity at most rare) |
| **The Toon Brigade** (cartoon, Mister Wobble) | *Prank Wars* | 1 Scavenge 5 carnival junk (P2) · the Brigade needs props. 2 Capture: hold the big top zone (P1) · stage the show. 3 Eliminate 6 wind-up mobs (P1) · hecklers. 4 Defend the stage generator, 3 waves (P2) · the finale. | Bound cosmetic beam "Confetti Trail" |
| **The Gilded Oath** (fantasy, Sir Aldric) | *The Oathkeeper's Errand* | 1 Eliminate 5 mobs in the keep (P1) · clear the gate. 2 Capture: hold the standing stones zone (P1) · renew the ward. 3 Capture: carry the oath relic out (P1) · it must reach the hall. 4 Defend the ward stones, 3 waves (P2) · hold until dawn. 5 Survive hunted by the Hollow Knight (P2) · the oath is tested. *(A Hollow Knight quest boss variant is planned as the first fantasy quest boss, D68, D74.)* | Bound cosmetic beam "Oath Gold" |

**Rust Lands merge (D120):** the Dust Creek Outfit and Rust Caravan questlines above become questlines of one Rust Lands faction; the faction is the **Ashfall Union** (final name, D136); the Dust Creek Outfit and the Rust Caravan remain as lore. Contracts keyed by `genre = "western"` or `"postapoc"` keep those ids until a code task.

Fantasy, Rust Caravan and the Toon Brigade lines wait for their pure genre map ([`maps_genres.md`](maps_genres.md)); until a map of the genre exists those lines are simply not offered. Fantasy, sci-fi and cyberpunk factions without a map keep today's quests.

## 6. Squads

- **Shared progress:** when a squad leader shares a contract, every member who accepts holds their own copy, and **all squad members' actions count for everyone's progress** (kills credit everyone who damaged the mob in the window; zone time counts if anyone holding it is inside; the carried item counts when any holder extracts with it). Nobody has to "do the objective themselves".
- Each player is paid **their own** reward once, on their own claim, within their own caps. Joining mid-raid is not possible, so no late-joiner rules are needed.
- A member who leaves, dies or declines only loses their own copy.

## 7. Rare events and hidden quests

> OT-168 (design only, rev 36). This section replaces the phase-2 sketch that was here. It is detailed enough that an implementation listing can start without a design question. Nothing in it is in code yet. Numbers are tunable drafts; the rules marked **(rule)** are not.

### 7.1 What is fixed for every event and hidden quest (rule)

- **The server decides everything.** It rolls events at raid start, spawns event mobs, and places tells and finds. The client only shows banners, chips and the sky. Nothing a client sends starts, extends or ends an event.
- **At most one event per raid.** Events never stack with each other. Each one fits inside the existing caps: `Config.Mobs.MaxAlive` (20), the map's mob budget, the part and light budgets, and the boss rules (telegraphed attacks, damage caps, speed rules).
- **The economy stays flat.** An event changes **what** you find and **how the raid feels**, never **how much** you earn:
  - loot swaps are value-matched through `LootLayers.compose` (OT-179), so each spot keeps its expected value;
  - extra event mobs drop nothing;
  - hidden-quest rewards are paid inside the existing contract caps (section 4).
  - `economy_sim` gets an events model. With every event at its live chance, it must show Credits and FP per day **not above** the baseline (within +1 %), and **no faction tier earlier** than today.
- **No pay-to-win, no Robux.** Nothing about an event can be bought, boosted or rerolled.
- **No community counter and no new DataStore.** Events are rolled per raid server and kept in no store. D167's repurposed community goals are a separate, owner-approved system; an event never reads or feeds one. Hidden-quest state lives only in the existing `profile.quests.hidden` block (section 8).
- **Content rules never relax.** Events stay 13+ (mood, not gore; a red moon is a sky colour, **no blood anywhere**), alcohol-free, readable on a phone at Brightness 0 (night exposure is never below the map's baseline, and ambient stays below `FlashlightRules.AmbientLift`), and phone and Xbox first (banners inside the safe area, no input needed).
- **Fantasy stays serious.** In the Sundered Realm, events use only serious, high-fantasy-compatible visitors and wording (7.4): no slapstick mobs and no joke copy.
- **Never a gate (D166 guardrail).** No required objective, questline step, region unlock (D167) or progression boss needs an event or a hidden quest. Both are optional extras.

### 7.2 Rolling an event

- **When:** once, at raid start on the raid server, right after the time of day is settled (OT-213 pick, then the OT-265 quest override). Raids are closed after launch (section 6); a member arriving within the deploy grace sees the event that is already running.
- **Seed:** `TimeOfDay.seedFrom(game.JobId, os.time())` with a fixed salt (for example `bxor(seed, 0x5EED0E7E)`), so the event roll is independent of the time-of-day roll and testable offline.
- **Order:** Blood Moon first, then Rift Surge. The first that rolls wins; otherwise no event.
- **Eligibility:** a map with no `genre` (the hub, test places) never rolls. A map may opt out per manifest with `events = false` (for tutorial regions).
- **Chances** (`Config.Events`, tunable; the overall rate stays near the old sketch's 3 % and 1.5 %):

| Event | Can roll when | Chance when eligible | About this share of all raids |
|---|---|---:|---:|
| Blood Moon | the raid's stage is `dusk` or `night` (on horror maps: always, see 7.3) | 7.5 % | 3 % |
| Rift Surge | any stage, if the map has at least 3 open loot spots more than 40 studs from every rift point | 1.5 % | 1.5 % |

- **A time-specific quest (OT-265) can set the stage to night, which makes a Blood Moon possible but never certain.** The chance stays 7.5 %, so nobody can farm it.
- **Analytics:** one `rare_event` row per raid server, `{ event = "blood_moon" | "rift_surge", map = <mapId>, stage = <timeOfDay> }`. No user data beyond the existing event rules.

### 7.3 Blood Moon

**What the player notices**

- **Sky:**
  - a low, large, deep red-orange moon;
  - a warm red-violet tint on `OutdoorAmbient` and the fog colour.
  - It is applied as a `blood_moon` overlay on top of the time-of-day look (the `TimeOfDay.Looks` pattern) and stays inside the `LightingPresets` and `VisualPresets` ranges. Brightness and exposure are never lower than that map's night look.
- **Banner:** "Blood Moon rising" with a red moon icon, top centre for 4 seconds when the raid begins, plus a sound cue (`event_blood_moon`, `id = nil` until the lead uploads one). A small red moon chip stays on the raid tracker.
- **Behaviour:** mobs come out more often and bosses hunt sooner. Everything stays telegraphed and under the same caps.

**Duration**

- The whole raid. On horror maps with the day cycle (OT-222), the overlay and the mob and boss changes apply only while `DayCycle.phaseAt` is `dusk` or `night`. During `dawn` and `day` the chip shows "Blood Moon at nightfall" and nothing else changes. So a horror raid always rolls at the same 7.5 % and the event follows the cycle.

**Rules while it is up**

| What | Change | Cap |
|---|---|---|
| Mob spawn interval (`MobDirector` respawn timers) | × 0.67 (mobs about 1.5× as often) | `MaxAlive` and the map's mob budget unchanged |
| Mob loot chance (`MobLoot`) | × 0.67 for every mob | mob loot per minute stays the same (flat economy) |
| Boss lures (`Config.Pressure.IntervalSeconds`, `EngagedDelay`) | × 0.8 (lures about 20 % more often) | `FirstSeconds`, `LureSeconds`, speed, damage and windups unchanged; the knockout pot unchanged |
| Loot mix | `LootLayers.compose(..., { event = "blood_moon" })` shifts weight toward the **genre** layer (target 38 %, the top of `loot_layers.md` section 1.1's range) | value per roll held exactly (OT-179's settle step) |

**Genre rules**

- Horror (Lantern's Rest): full effect.
- Rust Lands: the moon is a dust-red "harvest moon"; the same rules apply.
- Wacky World: the event is called **"Jelly Moon"** (a bright magenta moon with a candy tint) and uses the same rules. The copy is silly, not scary.
- Sundered Realm: called **"Crimson Eclipse"**, with serious copy and the same rules.

### 7.4 Rift Surge

**What the player notices**

- **Banner:** "Rift Surge: something crossed over", top centre for 4 seconds when the first pulse fires, plus a violet chip on the tracker with the number of pulses left.
- **Pulse:** every 90 s, a soft violet ring expands from one open loot spot (one client-side part, no light, faded out in 2 s) with a low hum (`event_rift_pulse`, `id = nil` until uploaded). Visitors from another Realm step out of the ring.
- **Surge cache:** on the first pulse, the nearest existing container or loot spot to the ring gets a violet outline. Its loot is the map's composed table with the **off-genre layer allowed** (other Realms' items), value-matched.

**Duration**

- **When:** 4 pulses, starting between raid minute 3 and 5 (seeded), so about 6 minutes.
- **No pulse:**
  - in the deploy grace;
  - in the last 2 minutes of the raid;
  - within 40 studs of a rift point or an extract;
  - within 25 studs of a player.

**Rules**

| What | Rule |
|---|---|
| Visitors per pulse | 3 to 5, only up to the room left under `MaxAlive` and the mob budget (a pulse with no room spawns nothing and is not repeated) |
| Visitor kinds | Mobs of a **different** Realm, picked by the tone table below, at the map's level band (enemy levels unchanged) |
| Visitor loot | **None** (they carry no loot table during a surge), so the economy stays flat |
| Visitor behaviour | Their own data behaviour, leashed 30 studs around the ring; after 120 s they walk back into the ring and despawn |
| Bosses | Never. A surge never brings a boss, elite or quest boss |
| Surge cache | Replaces that spot's roll; the same count of rolls; off-genre items allowed in the mix; expected value held (OT-179) |

**Who can cross into which Realm (tone table, the resolver in [`maps_genres.md`](maps_genres.md) section 5)**

| Raid Realm (map genre) | Visitors allowed (current roster) | Never |
|---|---|---|
| Lantern's Rest (`horror`) | Dust Coyote, Prospector Husk, Clockwork Chick, Jelly Heckler | none extra |
| Rust Lands (`western`, later `postapoc`) | Thornling, Gremlin, Hollowed Townsfolk, Clockwork Chick | none extra |
| Wacky World (`cartoon`) | Dust Coyote, Gremlin, Glimmer | Hollowed Townsfolk and Thornling (too grim for Wacky World) |
| Sundered Realm (`fantasy`) | Dust Coyote, Prospector Husk, Thornling, Glimmer | every `cartoon` mob (fantasy stays serious) |

- Planned rosters join the table only once they are in data: post-apoc Scrap Hound and Rustback, and fantasy Spectral Sentinel and Animated Guardian.
- A mob tagged `all` (the Training Dummy) never crosses.
- The table lives in one pure data module, so the lead can tune it.

### 7.5 Hidden quests

**Discovery: an in-world tell, never a hidden UI button**

- **Tell:** in about **1 raid in 40** (2.5 %, server-rolled at raid start with its own salt, independent of events), one existing container in the raid gets a **tell**. Which tell depends on the Realm:
  - Lantern's Rest: a chalk mark;
  - Rust Lands: a tied red ribbon;
  - Wacky World: a painted star;
  - Sundered Realm: a carved rune.
  - The tell is one small decal-free part that fits the container's style.
- **Find:** the first player to search that container gets the **hidden starter**, a bound quest item (`exclusiveTo = "quest"`, `bound = true`, like today's `quest_item`). It can't be sold, traded or stashed, so it can't be farmed or sold.
- **Start:** on extraction, the server sees the starter in the extracted items. It removes the starter and adds the quest to `profile.quests.hidden` as `{ step = 1, found = true }`. At the board, a **Hidden** card shows its story and step, using the existing `QuestState` snapshot. There is no new remote and no use-from-backpack action.
- **Death or MIA:** the starter is lost like any other carried item, and the tell may appear again in a later raid.

**Rules (all in `Config.Quests` or the hidden pool)**

- **At most 1 hidden quest in progress** per profile. While one is in progress, tells still appear but don't give a starter to that player.
- **Each hidden quest pays once per profile ever** (`found = true` stays as a marker). The block keeps at most 10 entries (section 8).
- **Steps:** 2 to 3 per quest, using the existing objective kinds (eliminate, capture, survive while hunted, defend, escort, scavenge), on the Realm's maps. No step needs an event or a time stage. A step may *prefer* a stage in its story but never require one (D166 guardrail).
- **Rewards replace income:**
  - the finale pays the **D118 template** (150 to 250C, 5 to 15 of one material, 1 Common-to-Rare item);
  - it counts as **one contract payout** against the daily and weekly caps and the 600C and 120 FP day caps;
  - no FP lump: FP is at most the daily contract FP;
  - plus one **named existing item** (below), handed over once.
  - New cosmetics for hidden quests are a separate, owner-approved listing.
- **13+:** quiet mysteries only. No gore, no alcohol, no real-world harm, nothing that frightens younger players more than a raid already does.

**Starter pool (examples for the implementation listing)**

The three starters are new bound quest items, named as suggested ids. Every reward item already exists.

| Realm | Starter (new, bound) | Steps | Named reward (exists) |
|---|---|---|---|
| Lantern's Rest | `torn_ticket_letter` ("Torn Letter", a carnival note) | 1 Scavenge 2 `carnival_ticket_stub` in Slasher Town · 2 Survive one hunt in Forest Cabin · 3 Capture: hold the carousel ring 30 s | `carnival_ticket_stub` ×3 and an uncommon horror item from the pool |
| Rust Lands | `ledger_page` ("Loose Ledger Page") | 1 Scavenge 3 `prospector_pan` at Dust Creek · 2 Escort the assayer's ward to the extract | `sealed_assay_ledger` (epic; counts inside the weekly gear-and-value checks) |
| Wacky World | `wind_up_note` ("Wind-Up Note") | 1 Eliminate 6 Clockwork Chicks · 2 Defend the music box 60 s · 3 Capture: carry the key out | `wind_up_key` |

Sundered Realm and Neon Spire starters come with their maps (OT-148 and later) and their research listings (OT-259, OT-261).

### 7.6 What the implementation listing builds

The data shapes and owners, so the implementation listing (or listings: events, then hidden quests) can quote them:

- `Config.Events = { BloodMoon = { chance = 0.075, stages = { "dusk", "night" }, spawnFactor = 0.67, lootChanceFactor = 0.67, lureFactor = 0.8, genreTarget = 0.38 }, RiftSurge = { chance = 0.015, pulses = 4, pulseSeconds = 90, startMinute = { 3, 5 }, perPulse = { 3, 5 }, leash = 30, lifeSeconds = 120 }, HiddenTell = { chance = 0.025 } }`.
- `shared/RaidEvents.luau` (new, pure):
  - `roll(seed, mapEntry, stage)` returns an event id or nil;
  - `visitors(mapGenre, mobRegistry)` uses the tone table;
  - `active(event, genre, cyclePhase)` decides whether the effects apply now;
  - `banner(event, genre)` returns the Strings key.
- **Server hooks:**
  - `RaidManager`: roll and announce, and set the `EX_RaidEvent` Lighting attribute;
  - `MobDirector`: the factors and surge spawns;
  - `KillerPressure`: the lure factor;
  - `Containers` and `LootSpawner`: pass `event` to `LootLayers.compose`;
  - `QuestService`: the hidden-starter conversion on extract.
- **Client:** a banner and a chip in `RaidHud`, which reads `EX_RaidEvent`.
- **Strings:** event names per Realm.
- **Sounds:** two new keys with `id = nil` until the lead uploads.
- **Tests:**
  - the roll is deterministic with a seed and its odds hold over many seeds;
  - never two events in one raid;
  - every cap is unchanged (MaxAlive, budgets, boss speed and damage);
  - visitors follow the tone table, and fantasy never gets cartoon visitors;
  - visitors carry no loot;
  - value per spot is held under both events;
  - hidden quests: one at a time, each pays once, inside the contract caps;
  - no step needs an event or a time stage.

**Changes from the old sketch:**
- The bonus "event contract" (for example "Survive the Blood Moon") is **dropped**: accepting it mid-raid would need a new remote, and it would add a Credit faucet.
- Hidden starters come from a visible **tell** instead of a blind 0.5 % drop, so they don't depend on the pending OT-099 rare-drop decision.

## 8. Server authority, DataStore and remotes

- **Authority:** the map server owns progress; the client only displays it. Objective checks read server state (positions, health, `MobCredit`, inventory); nothing the client sends is believed. Progress is written in the **same save as extraction** (as `drive_off` is today).
- **Profile v7 (`Stash.Version` 6 to 7):** one new block, sanitized in `Stash.sanitize` with a v6 to v7 migration that adds an empty block:

```
profile.quests = {
  active = { ["<contractId>@<offerKey>"] = { acceptedAt = n, progress = { n | {k=v} }, state = "active"|"ready"|"claimed", shared = bool } },
  lines  = { ["<lineId>"] = { step = n, doneSteps = { n }, claimed = bool } },
  hidden = { ["<questId>"] = { step = n, found = bool } },
  caps   = { day = <utc day>, dayPaid = n, dayCoins = n, dayCp = n, dayFreelance = n, week = <utc week>, weekPaid = n, weekGear = n },
}
```

  At most 3 `active` and 10 `hidden` entries; every number is range-clamped and unknown keys are dropped (the way `hub.evolution` is). Caps reset by comparing `day`/`week`, never by a timer.
- **Remotes kept minimal:** **at most one new client-to-server remote**, `QuestAction`, taking **one table** `{ action = "accept" | "abandon" | "claim" | "share", id = string }`, validated by `RemoteArgs`, rate limited like the faction remotes, with a written reason in the PR (see the tech rules). **One new server-to-client** snapshot, `QuestState`, carrying display data only (title, objective text, progress numbers). In-raid progress updates ride on a **player attribute** (`ex_quest`, a short string) read by the HUD, so no per-event remote exists. No new remote is needed for hold-zone, carry-item or kills.
- **Analytics:** `contract_accept`, `contract_complete`, `contract_claim`, `line_step`, `rare_event` in `AnalyticsEvents.luau`, with the same privacy rules as today's events.

## 9. Phases and listings

| Phase | What ships | Listing |
|---|---|---|
| **1** | `Quests.luau` + `QuestService`, profile v7, caps, remotes; the contract board and HUD tracker; **eliminate** and **capture**; faction contracts for the horror and western factions on today's maps; the economy sim run | OT-137 (framework), OT-138 (board and tracker), OT-139 (eliminate), OT-140 (capture) |
| 2 | Survive hunted, defend, scavenge; freelance jobs; first full questlines; rare events (Blood Moon, Rift Surge) and hidden quests (spec: section 7, OT-168) | later listings, after phase 1 is on `main` |
| 3 | Escort; questlines for the post-apoc, cartoon and fantasy factions as their maps open; a rare-quest content pass | later |

**Phase 1 status (OT-137 framework).** In place: the rules in `Shared/Quests/init.luau` (a folder module, since Rojo cannot hold a `Quests.luau` and a `Quests/` folder side by side), the data pools in `Shared/Quests/contracts/` (pools for five genres plus test pools), `Config.Quests`, profile v7 (`Stash.cleanQuests`), `QuestService` (server), `QuestClient` (the one sender of `QuestAction`), the `QuestAction` and `QuestState` remotes, and the economy sim's contracts model. *Update (rev 50):* the board (OT-138) is live. Still open: wiring objectives into raids and the live rotation swap. Original note: the faction rotation swap (`Quests.swappedRotation`) is applied to `Faction.luau` in the same change that first makes contracts claimable, so income never drops before contracts can replace it; the five analytics events wait for a listing that may edit the analytics catalogue test's file list (that test requires every catalogue event to be logged from `RaidManager`, `HubServer` or `Onboarding`).

**Contract prices (from the sim, `Sim.contractPrices`).** Credits: at most the replaced slot's average reward times the share of those slots players claim today. FP: at most what removing a faction's slots costs it per week, all of it on the **daily** contract (a weekly FP lump on day one reaches tiers early even when the week's total is lower; weekly contracts pay Credits, and gear within `WeekGear`). Pools in OT-139 and OT-140 price their contracts at or below the table the sim prints, and the sim run in their PRs must still show Credits within +3 percent, no faction's FP per day above the baseline, and no tier earlier.

Phase 1 acceptance: a player can accept an eliminate contract at the board, see it on the tracker in a raid on the **Xbox safe area and a phone**, finish it, extract, claim it, and the economy sim shows nothing got faster.

## 10. Levels and contracts (t80u, design only)

A contract has an optional `levelBand = { min, max }` that **defaults to its region's band** ([`enemy_levels.md`](enemy_levels.md) section 2). The contract board and the raid tracker show "Rec. Lv min to max" and a chip when you are under-levelled (amber) or far above (grey); nothing blocks accepting. A contract's Credits, XP, FP and component rewards are multiplied by `taper(d)` for a player `d` levels above **its** band (a tier-1 contract at level 30 pays 25 %), and gear or blueprint rewards are not offered more than 14 levels above the band. Hunted contracts use the normal killer at its rolled level. Caps, the swap and the economy rules in section 4 are unchanged.

