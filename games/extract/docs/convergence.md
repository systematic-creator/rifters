# The Convergence

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](DECISIONS.md). Building waits for signed-off specs.
>
> - **D292 Convergence reward outside the FP cap.** The Convergence's one-time FP reward is a **one-time milestone outside the 600 FP weekly cap** (D209). The D211 check counts **only each player's own faction points** (owner decision **D382**, 2026-12-30); the earlier server-highest Convergence unlock is **superseded by D382**. *Lead interpretation, pending owner change:* the weekly cap applies before the genre multiplier, as D41 does for daily caps.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D211 Convergence faction requirement.** The Convergence requires **any three factions at rank 4**, replacing every open faction. Hidden factions still never count (D52). *(2026-12-29: see D292.)*
> - **D258 New maps mid-Convergence.** If maps are added while a player is in Convergence chapter 1, **any maps count, up to the same number** required when they started.

> **Status:** maintained reference for the Convergence endgame, moved here in Bible rev 50 from the archived [`hub-world.md`](hub-world.md) sections 8 and 9. **Code:** `Evolution.luau`, `EvolutionLoot.luau`, `HubEvolution.luau`, `HubEvolvedSpec.luau`. **Decisions:** D29, D54, D120, D132, D164. Summary: [Bible 3.9](../../../docs/bible/03-5-convergence-light-stash-onboarding.md).

## Current notes (rev 50)

- In Hub V2 the ritual moves into the rift pillar and the Beacon retires (hub D4). References to the Beacon below describe the island hub that is still live.
- The merged Ashfall Union counts as one faction and receives 150 FP once (D132, D136).
- ~~The ritual keeps its two-player minimum in the live game; a waiting notice should tell a lone player what is missing.~~ *(Superseded by D387, rev 63: a solo eligible player can do a longer solo ritual; lead default 90 s solo, 45 s with two or more players.)*
- **Open owner questions:** which factions the unlock requires, and whether an active player's required maps grow when a map is added. The rules below stay as they are until then. *(Resolved 2026-12-29, D211 and D258.)*

## 1. The Convergence quest

> **Current unlock (owner, 2026-12-30, D382):** each player starts the Convergence only with **their own FP** at rank 4 in any three visible factions (D211). The older server-highest unlock described in this document is **superseded by D382**. Hub faction growth stages still use the highest FP present on the server.

### Unlock ("every faction meets a threshold")

- **Superseded decision (documented, D29; superseded by D211 and D382):** the unlock check is **server-present, the same "highest on server" rule** as the stages, not persistent data. It is true when **every open faction is at stage 4 or higher** on this server *and* at least `MinOpenFactions = 5` factions are open. That means: someone present has 800+ FP in each faction (one dedicated player, or a group covering the factions). With five open factions this is about a week of play for one steady player (economy.md), sooner for a group.
- Why not persistent: a persistent check (any player ever) would evolve a server nobody here has earned, and ignores who is actually in the hub. The same rule as the stages is easy to explain: "the island shows what the people on it have built".
- The result is `workspace.HubWorld.ConvergenceReady`. The 7 Beacon pillars light up one by one as each faction reaches stage 4 (a stub's pillar stays dark with a "SOON" plate). When all lit, the Beacon opens.
- **Approved faction roster (D120, D164):** six non-hidden factions across five Realms. Rust Lands has one, the Ashfall Union; Neon Spire has two, the Orbital Salvage Union and Neon Syndicate. The unlock still checks **every open faction**, not every Realm; hidden factions do not count. The old seven-faction roster above describes the legacy hub, not a new unlock threshold.

### The quest (per-player, persistent, co-op ritual)

State is stored in the profile (**profile v4**, `hub.evolution`, sanitized in `Stash.sanitize` like v3 was) and handled by a pure `Evolution.luau`:

```
profile.hub = { evolution = {
  state = "locked" | "active" | "done",
  chapters = { three_fronts = { [mapId] = true }, hold_the_line = <count>, tribute = <bool> },
  startedAt = <os.time>, doneAt = <os.time> | nil,
} }
```

| Step | Where | What the player does | Stored |
|---|---|---|---|
| **Start** | Hub, the Beacon (a prompt) | Only offered while `ConvergenceReady` is true. "Begin the Convergence". The state becomes `active`. After that the player can work on chapters on any server, ready or not. | `state = "active"` |
| **Chapter 1: Three Fronts** | Map raids | Extract alive at least once from **every registered map** (`MapList`: two today; data-driven, a new map adds a part automatically). | `three_fronts[mapId] = true` on extraction |
| **Chapter 2: Hold the Line** | Map raids | Defeat 8 bosses in total (a **final death**, not a knockdown; D69, D75; counted only on extraction, like `drive_off` quests; see `docs/killer-knockout.md`). | `hold_the_line = min(8, n)` |
| **Chapter 3: Tribute** | Hub, the Beacon panel | Pay **20,000 Credits** and hand in **3 items of rarity rare or better** (any rare, epic or legendary from the stash). The panel shows exactly what will be taken before the player confirms. | `tribute = true` |
| **Chapter 4: The Ritual** | Hub, the Beacon ring | **Co-op:** at least `MinRitualPlayers` players with chapters 1-3 done stand in the ring while `ConvergenceReady` stays true. A 45-second charge runs only while the count is met and ready; if either fails, progress holds, and it drains slowly (10 per cent a second) once the condition has been broken for 10 seconds. Three "surges" (at 33, 66 and 100 per cent) fire visual pulses. A player who is not in the ring is not counted and not rewarded. | none until completion |
| **Complete** | Hub | Every qualifying player inside the ring at the end gets the rewards, `state = "done"`, saved immediately. The island evolves (section 2). | `state = "done"`, `doneAt` |

- **Why this uses existing mechanics:** chapters 1 and 2 hook the same place `Faction.recordRaid` already runs at extraction, and chapter 3 is a Credit and stash sink (economy.md found that Credits stop mattering by day 2 and a player sits on 126 000 to 145 000 Credits after 30 days; 20 000 Credits is about four days of income and is the first real sink).
- `MinRitualPlayers = 2` in the live game. It is **1** on the Dev experience (`game.GameId == 10781154263`), set in `Config.Hub.Evolution`.
- A finished player can still join rituals for others (stands in the ring, adds to the count, gets no second reward).
- The quest appears in the hub HUD as a pinned objective with a progress line ("Three Fronts 1/2").
- Remote: one client->server event `EvolutionAction(action: string)`, `action` one of `"start"`, `"tribute"`, validated with `RemoteArgs`, rate-limited. Ring presence is read on the server from character positions (no remote). Result via the existing `Message` event and an `EvolutionState` field added to `HubState`.
- The `RitualState` attribute on `HubWorld` is one of `"idle"`, `"charging"`, `"paused"`, `"complete"` and clients show the charge bar from `RitualProgress` (0-1, rounded to 0.02, updated every 0.5 s).

### Rewards (epic and legendary, from existing rarity tiers)

A pure `EvolutionLoot.luau` (same shape as `LootTables`) rolled **once per qualifying player**:

- **1 legendary** (guaranteed), chosen by weight among the legendary items in `ItemDb` (Strange Idol, Cursed Film Reel, and any later ones).
- **2 epic** (guaranteed), chosen among epic items (Gemstone, Gold Bar, Cracked Mask, ...).
- **+150 FP in every open faction** (about one to two days of one faction's income; it can move a player into the next tier but is small).
- The items go to the stash (capped by `StashItemCap`), and the quest never repeats. All items already exist, so no new items or assets are needed. A unique "Convergence Core" trophy item is an open question.
- Rewards are granted by the server in one profile update with the `state = "done"` write, so a crash cannot give one without the other.

### Server-side "evolved" state

- `HubWorld.Evolved = true` on this server when **any present player's `evolution.state == "done"`**, or when a ritual completes here. Checked in the same 2-second loop. Once true, it stays true for the life of the server (a ratchet: the transformation never reverses because the completer left).
- A player who finished the quest therefore always sees the evolved island on any server they join, and a player who has not finished sees it only on a server where someone who has is present. They do not see their own quest as complete.
- **Late joiners and ceremony:** the transformation sequence (section 2) plays only for players present at the moment; later joiners get the final state immediately.

## 2. The evolved island

The Convergence changes the whole hub from "grassy floating plains" to "a living, glowing garden in the void". Everything below is built by the same code paths (stage-style part specs plus one small terrain write), triggered by the `Evolved` attribute. Budgets: at most 320 extra parts (owner decision, Dec 6: raised from 250 so all 60 crystal clusters fit; the hub peaks at about 1,840 of 3,200), at most 8 extra lights. The parts are data in `Shared/HubEvolvedSpec` (`parts`), measured by `tools/hub_budget.luau`; the bridge restyle adds no parts.

| Element | Evolved look | How |
|---|---|---|
| **Sky** | Stars brighter (`StarCount 5000` and Bloom intensity +0.15), an **aurora**: three large semi-transparent Neon curtains (Parts, Transparency 0.85, slow client sine sway, teal to violet) high above, a larger moon, atmosphere colour shifts violet. | Client `HubEvolvedFx` |
| **Main island** | Grows by about 25 studs in radius: a ring of new terrain (`Terrain:FillBlock`/`WriteVoxels` in 4 chunks, one time) with a `Grass` top, and **crystal bloom**: 60 glowing Neon crystal clusters (3 to 5 wedge parts each, cyan, violet, white) scattered on the hills and rim. Flower fields: low parts (0.3 thick discs) in pink and white on the plains. | Server `HubEvolved` |
| **The Beacon** | The ring plinth becomes the **Tree of Light**: a trunk of stacked cylinders, a canopy of 30 translucent Neon spheres in the 7 faction colours, a slow rising mote emitter (client) and a soft light. The seven pillars rise from the ring and merge into the trunk. | Server `HubEvolved`, client emitter |
| **Faction islands** | Each HQ gets its **crown crystal** (a faceted Neon crystal in the faction accent above the socket from `hub-world.md` section 6, 6 to 10 parts); a faction that is stage 5 gets a full halo ring, other stages just a faint glow so the island still reads as progress. The islands move **10 per cent closer** (once, in world space: the island terrain is rewritten at the new place in one write and the island model translated by the same offset in the same frame, players standing on it carried along; an island also drops if its shorter bridge would pass 9 degrees; bridges re-anchor between the same main-island end and the moved landing) so the cluster feels tighter. Terrain cannot tween, so the islands step in one after another rather than slide. | Server + client |
| **Bridges** | Become **light bridges**: deck parts to Glass with a Neon edge strip in the faction colour, rails to thin Neon. Same collision. | Server swaps materials |
| **Debris** | Floating chunks gain small glowing crystals and drift slightly faster. | Client |
| **Ground** | Soft light veins on the paved plaza (Neon strips in the plaza's cracks). | Server |
| **Sound** | A single chime-and-hum looped ambient (`Sounds.luau` entry, verified asset) while evolved. Not in OT-045 (no asset ids allowed there); needs a verified sound first. | Client |

**Transformation sequence** (about 12 seconds, played for players present at completion): the three ritual surges each flash the pillars; at 100 per cent the Tree of Light rises, the sky shifts, crystals pop in across the island in a wave from the Beacon outward (at most 60 parts per animation tick, 0.2 s tick), islands slide in, and the camera gets a slow tilt-up for the ritual players only (client). Controls stay enabled. The loading screen rule (the island is always playable within 8 s of join) is not affected.
