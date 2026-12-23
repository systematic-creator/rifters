# Hub V2 UX review: navigation and the phone and Xbox flow (OT-303)

> **Advisory memo, not a decision.** These are recommendations for the lead to weigh. Anything that changes the Game Bible or a decision needs the owner's approval first. **Read against:** Game Bible rev 46 (D178, D179, D180), `docs/bible/06-hub.md`, `games/extract/docs/hub.md`, `base_plots.md` section 13, and the code on `main` (Dec 22, 2026), including the open H7 PR #368. **Not covered:** part budgets, transparent parts, lighting values and pinned coordinates, which rev_cobalt has already audited.
>
> **Labels:** **[Observed]** means checked in the docs or the code (with the file named). **[Suggestion]** is a recommendation. **[Assumption]** is something I could not verify from the repository (no Studio session, no device test).

## Summary: the biggest UX risks, ranked

1. **Three X prompts are stacked on the walk from spawn to the Rift (high).**
   - **What:** the class dais prompt, the Delve prompt and the Convergence prompt all sit within 10 studs of each other, on the one straight line from the spawn. The dais prompt never hides, even after the class is picked.
   - **Effect:** a returning Rifter on a controller sees "Choose class" where they expect "Delve".
2. **Moves between the Hub, Homestead Isle and the Personal Realm need a server step that nothing yet provides (high).**
   - **What:** the hub's anti-cheat snaps back any move faster than 100 studs per second. That covers the Home button, the step through a Rift Anchor, and the return from the Personal Realm. None of the current listings owns the server step that would allow these moves (OT-188 forbids server edits).
   - **Effect:** without that step, "instant" travel snaps the player back and adds a flag to their profile.
3. **Homestead Isle is further away than the docs say (medium-high).**
   - **What:** D3 moved the isle about 55 studs closer, but the code still puts it at z 370.
   - **Effect:** the nearest pad is about 21 s on foot and the farthest about 37 s. The Home button is not built yet.
4. **"Rift" names five different things (medium).** The Central Rift, Rift Anchors, the return Rift, rift points (Drop Select) and Rift Challenges or Escalation. New players will struggle to tell from the copy which one an instruction means.
5. **The Quick-Delve Boards could read as separate queues (medium).** They are only safe if they open the very same Ready-Up panel and party, and say so on the board.
6. **The Ready-Up panel is dense on a phone (medium).** It has two columns and up to about 20 rows on the right, and the D-pad route to Ready is long.
7. **Personal Realms can drain the plaza (medium, later).** Phase 2's Squad Delve Mirror lets a party launch from home. Combined with Home-to-Anchor, players could skip the plaza entirely.

## 1. First five minutes

- **[Observed]** The spawn is at `(0, 30)` (`HubLayout.Spawn`), south of the pillar. Three things wait along the line north to the Rift pillar at `(0, 0)`:
  - the class dais's prompt stone, `DaisStone2`, at `(0, 10)` (`HubDressing.courtyard`, `HubClassDais.bind`, 10-stud reach);
  - the Delve prompt on the pillar's south face, at about `(0, 3.4)` (PR #368, 12-stud reach);
  - the Convergence prompt at the pillar's centre (`HubEvolution`, 12-stud reach).

  All three use **X / E**. Roblox's default `OnePerButton` exclusivity shows only one prompt per button, so the one that shows depends on where you stand.
- **[Observed]** The dais prompt is created on the server for everyone and stays **enabled** after the class is picked (`HubClassDais.bind`; `eligible` only refuses the trigger).
  - **Effect:** for every Rifter who already has a class, "Choose class" wins the X button on the 7 studs south of the dais. Pressing it does nothing.
- **[Suggestion, small polish]** Hide the dais prompt on the client once the class is picked (a LocalScript sets `Enabled = false`; the server check stays).
  - **Then:** a returning Rifter sees only **Delve** from the south and **Convergence** from the north.
  - **Touches:** D178 and hub D5. **Benefits:** Xbox most, and phone users who tap the wrong bubble.
- **[Suggestion, small polish]** Give the three prompts distinct `ObjectText`, and use `UIOffset` so the bubbles don't overlap when two show.
  - **Ideal labels:** "Rift dais: Choose class", "Central Rift: Delve" and "Rift pillar: Convergence".
- **[Suggestion]** On the first Hub visit after the tutorial raid, have the guide beam (hub.md section 4) point at the **dais**. After the class pick it should point at the **Central Rift**, not at the wedges. The Ready-Up panel is now the only way to a raid, so the plaza's first lesson is "walk to the violet pillar and press Delve".
- **[Assumption]** Wedge vendors and the camp core read well from the spawn in good lighting. I could not check sightlines on a device; the lighting values belong to the rev_cobalt audit.

## 2. Walking distances

- **[Observed]** `HubLayout.Homestead` still puts the isle at **z 370**, the old position. D3 ("about 55 studs closer") and hub.md section 3's "nearest plot about 16 s" assume it moved.
  - **Route at WalkSpeed 12:** spawn to the bridge foot at `(0, 158)` is about 128 studs; the bridge to the isle edge at z 246 is about 88 studs; the edge to the nearest pad is about 40 studs.
  - **Result:** about **256 studs, 21 s**. The farthest pad on the far side of the ring is about **450 studs, 37 s**.
- **[Suggestion, decision for the lead]** Either move the isle as D3 says (the bridge then shrinks to about 33 studs and the nearest pad to about 16 s), or update D3 and hub.md to the real numbers.
- **[Suggestion]** Number pads so the **first-assigned slots sit nearest the bridge**. `PlotService.pick` takes the lowest free slot unless a friend is nearby; slots 1 and 14 flank the bridge gap, so this already holds for the first two players. Consider ordering by walking distance, not by slot index.
- **[Observation]** Inside the plaza (radius 60 core, wedges 60 to 140), hub.md's walk times (vendors 10 to 11 s) are fine on a phone. Only the isle is long.
- **[Suggestion, small polish]** A one-tap "Back to the Plaza" on the isle commons signpost, using the same validated server move as Home, would make the isle a cul-de-sac players don't mind visiting.

## 3. Signage and readability (phone and Xbox)

- **[Suggestion, copy]** Reserve the bare word **"Rift"** for raids, and give each of the other features its own player-facing name:

  | Feature | Suggested name |
  |---|---|
  | Central Rift Portal | "Central Rift" (prompt and panel title, as PR #368 does) |
  | Rift Anchor | "Realm Gate" or "Anchor" |
  | Return Rift | "Return to the Hub" |
  | Rift points (Drop Select) | "drop points" |

  Internal ids stay. **Touches:** D178, D179, D167 (naming). **Benefits:** new players.
- **[Observed]** The PR #368 Ready-Up panel is a 760 by 520 panel with two columns: Realm cards on the left, and party and actions on the right. Every button is 44 px and every text is at least 12. `SafeArea.centered` scales it to fit, so on a 640-pixel-wide phone the two columns get narrow.
- **[Suggestion, small polish]** Below about 700 px of safe width, stack the panel: Realm and map first, then mode and fill, then roster and Ready. Pin **Ready** and **Launch Now** to a footer that is always visible and is the default selection once a map is picked.
  - **Xbox:** the D-pad then reaches Ready in one press instead of stepping through up to 4 roster rows of Kick, Lead and Mute.
- **[Suggestion]** Show the roster's member actions (Kick, Lead, Mute) only when a row is selected. On a controller, that makes the roster four rows, not four rows of three buttons each.
- **[Suggestion]** A locked Realm card should say **when** it opens, not only why. "Neon Spire: opens after launch" beats "Opens when its first map arrives". **Touches:** D180 (Neon Spire post-launch).
- **[Assumption]** The Rift Anchor frames (PR #367) read at TV distance; that needs the owner's Xbox check. Their prompt's `ObjectText` already says "Your Realm: <name>" or "<name>'s Realm".

## 4. Central Rift Portal vs the wedge Quick-Delve Boards (D178, D180)

- **[Observation]** D180 adds a Realm Bounty / Quick-Delve Board in each unlocked wedge, which opens the Ready-Up panel with that Realm pre-selected, and conduit seams running into the pillar. If a board opens the **same panel, party and queue**, it is a shortcut. If it looks like its own gate, it brings back the ring-of-gates confusion D178 removed.
- **[Suggestion, small polish]**
  - Title each board "Quick Delve: <Realm>".
  - Open exactly the panel the Central Rift opens, with the same party, just with that Realm's card selected and scrolled into view.
  - Show the same "Filling 2 of 4" line as the portal.
  - Never start a separate queue. A party member can stand at any board, so pressing Ready from a board joins the leader's party, not a new one.
- **[Suggestion]** Make the conduit seams **pulse toward the pillar** while anyone in that Realm's wedge is queued. It costs nothing to read, and makes the centre feel like the one place raids start.
- **[Observed]** PR #368 builds only the Central Rift. A board needs to open the panel pre-selected, which means a server call like `PartyQueue.open(player)` plus a pre-selected map id. That is a small extension when H8 or a follow-up adds the boards.

## 5. Home to Rift Anchor, and back from the Personal Realm (D180, D179)

- **[Observed]** The hub runs `AntiCheat.start()` from `HubServer`. Its teleport check (`Config.AntiCheat.TeleportMaxSpeed = 100` studs/s) snaps back any instant move and adds a `teleport` flag to the profile. Only the server can move a player safely: `PivotTo` followed by `AntiCheat.allowTeleport(player)`.
  - **Home:** D3 already says "validated"; it is not built yet (no Home button in `HubHud`).
  - **Personal Realm:** OT-188's step-through and return are described as client-only, which the anti-cheat will undo. Its Scope also forbids server edits. I released OT-188 for this reason and noted it on PR #367.
- **[Suggestion, design change, small]** Add one validated server request for the three moves (Home, enter Realm, leave Realm). It checks the player's own slot and a cooldown, then moves them with the anti-cheat grace.
  - The pocket island can stay client-rendered. The server would only need an invisible collidable floor for each occupied pocket, or would anchor the character, so the hover check is satisfied.
  - **Touches:** D179, D180, hub D3. **Benefits:** every player, and no false anti-cheat flags.
- **[Suggestion]** Return from the Personal Realm to the **Rift Anchor**, as D179 says. Return from a **raid** to the **plaza spawn**, not to the anchor, so the post-raid stash, sell and buy loop (hub.md section 4) keeps players crossing the plaza.
- **[Suggestion]** On a phone, put Home in the HUD's top bar, away from the movement thumb, with a 1 s "Teleporting home..." fade instead of a loading screen. On a controller, give it a long press of the View button or a HUD entry. It should be reachable without opening the menu.

## 6. Keeping the Hub Plaza lively and social

- **[Observation]** D179's guardrail keeps vendors, faction turn-ins and matchmaking in the plaza. Two features pull the other way:
  - Phase 2's **Squad Delve Mirror** opens the Ready-Up panel from home.
  - **Home** skips the plaza on the way back.
- **[Suggestion, design change]** Keep the Squad Delve Mirror, but have it show the same queue as the plaza, and show plaza activity at the Central Rift. For example, a small billboard over the pillar: "3 Rifters filling for Rustline". A plaza that visibly has queues draws people back.
- **[Suggestion]** Faction turn-ins and contract hand-ins stay plaza-only, as D179 already says. Also keep **claiming Rift Challenge or contract rewards** in the plaza (the contract board), not in the Personal Realm, so every player passes it at least once per session.
- **[Suggestion]** Default **Party Fill** to On for **Party** mode in lobbies under about 8 players (PR #368 starts every party Solo with Fill Off). More same-Hub merges mean more shared raids. Launch Now after 18 s keeps it from stalling.
- **[Assumption]** At 14 players per server, the plaza feels busy only if most players come back to it between raids. That depends on raid length and on how often Home is used, which needs live telemetry. Suggested analytics event: `hub_route` (`plaza` / `home` / `realm`) per return from a raid.

## Prioritized recommendations

| # | Recommendation | Touches | Benefits | Kind |
|---|---|---|---|---|
| 1 | Hide the class dais prompt for Rifters who already picked; give the pillar's three prompts distinct labels and `UIOffset` | D178, hub D5 | Xbox, phone, returning players | Small polish |
| 2 | One validated server move for Home, enter Realm and leave Realm (anti-cheat grace, hidden floor or anchor for the pocket); reopen OT-188 with that hook in Scope or as a prerequisite | D179, D180, hub D3 | Everyone; no false anti-cheat flags | Design change (small) |
| 3 | Move Homestead Isle as D3 says, or correct D3 and hub.md to the real 21 to 37 s | hub D3, D180 (Home) | Phone | Decision |
| 4 | Quick-Delve Boards open the same panel and party, titled "Quick Delve: <Realm>", never a separate queue | D178, D180 | New players | Small polish |
| 5 | Stacked Ready-Up layout under about 700 px, with a pinned Ready / Launch Now footer; roster actions only on the selected row | D178 (bible 09-ui) | Phone, Xbox | Small polish |
| 6 | Player-facing names: "Rift" for raids only; Realm Gate or Anchor, Return to the Hub, drop points | D167, D178, D179 | New players | Copy change |
| 7 | Raids return to the plaza spawn; a queue billboard over the Central Rift; rewards claimed in the plaza | D179 guardrail | Social play | Small polish |
| 8 | Party Fill on by default for Party mode in small lobbies | D178 | Low-population servers | Tuning |
| 9 | Locked Realm cards say when they open | D180 | New players | Copy |
| 10 | A `hub_route` analytics event to see whether the plaza stays the hub | D179 guardrail | Lead and owner | Telemetry |

13+, no alcohol and no gore throughout. Player-facing names in this memo are Rifters, Realms and Credits.
