# Hub: the frontier camp (approved overhaul)

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](DECISIONS.md). Building waits for signed-off specs.
>
> - **D291 Squad access before parties.** Until parties ship, **every squad member needs region access**. Once parties ship, only the leader does (D215). **Party visits to a Personal Realm (D207) begin when parties ship.** Replaces the lead interpretation in D220 that applied both rules to queued squads. *Design note:* until parties ship, Realms stay Private.
> - **D294 Variant queue fallback.** *Lead interpretation, pending owner change:* queue screens **show how many players are waiting** and keep Launch Now easy to find. After a wait, a **variant queue can merge into the normal queue**. The wait length is set in the spec, players see that the merge happened, and merging never launches a partly filled queue on its own (D263).
> - **D295 Neon fallback.** *Lead interpretation, pending owner change:* the per-group Neon limit (D252) is **verified in phone tests**. If it is over budget, the hub **falls back to the whole-hub limit**.
> - **D298 Hub crafting services.** *Lead interpretation, pending owner change:* which recipes are **"tier 1" is defined in the crafting spec**. **Salvage and repair stay at the hub.** The crafting spec also settles where Alchemy, level upgrades and quality enhancement happen; until then they stay where they are today.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D197 Hub crafting is for beginners.** Hub crafting is limited to **beginner / tier 1 recipes**. Higher recipes need the **Personal Realm Craft station**. This replaces the card answer (hub recipes plus small perks later) and narrows D61 and D174's Hub Blacksmith as the station for all gear crafting. Which recipes count as tier 1 is set in the crafting spec. *(2026-12-29: see D298.)*
> - **D219 Class pick waits for the new hub.** The required class pick (D65) **waits for the new hub** (Hub V2).
> - **D220 Invites and parties after launch.** **Friend invites and parties both come after launch.** Keeps D143 and defers D178's invites. *Lead interpretation, pending owner change:* until then co-op squads form only through the matchmaking queue, and D207 and D215 apply to queued squads. *(2026-12-29: see D291.)*
> - **D252 Hub Neon per group.** The hub's **40-Neon limit applies per group**, as `hub_budget` counts it, replacing the whole-hub reading. *Design note:* watch phone performance. *(2026-12-29: see D295.)*
> - **D263 Manual queue launch.** A partly filled queue launches **manually only** (Launch Now); there is no automatic launch. *(2026-12-29: see D294.)*

> **Status:** approved design (owner, Dec 15, 2026, hub decisions D1 to D6; decision log D54). **The new layout is built but switched off** (`Config.Hub.LayoutV2 = false`); the live hub is still the island layout. **Code today:** `HubLayout`, `HubDistricts`, `PartyQueue`, `HubRiftPortalBoot`, `PlotService`. **Checked against:** Bible rev 50.
> **Replaces** [`hub-world.md`](hub-world.md) (archived; Convergence rules now live in [`convergence.md`](convergence.md)) and [`hub_redesign.md`](hub_redesign.md) (superseded; its plaza coordinates for the bus, wagon, vault, board and courtyard are still the reference). [`hub_districts.md`](hub_districts.md) is the **district appendix** of this page. Draft board listings: [`hub_listings_draft.md`](hub_listings_draft.md) (unlisted).

## 1. The idea

One camp built where five Realms meet. The rift in the centre is the **one Central Rift Portal** (D178). Every service is a short walk from spawn. Each Realm has a **wedge** of its own with its faction vendor and a body in the sky above it. Sci-fi and cyberpunk share one post-launch Realm, **Neon Spire** (D163, D165), and one locked wedge that holds both the Orbital Salvage Union and Neon Syndicate counters once unlocked (D164, D180). The hub has **five wedges**. Ids (`scifi`, `cyberpunk`) stay unchanged.

| Today in main | New hub |
|---|---|
| 7 faction islands 300 studs out, 7 rope bridges | Gone. Five wedges on the one island, joined by seams |
| 3 gateways in a row at the north edge | One Central Rift Portal with a Ready-Up panel (D178) |
| Stalls, booths, the old courtyard | Bus, wagon, vault and a rift courtyard |
| 50 players per server | **14 players**, one Homestead plot each (owner, Dec 7; set in Creator Hub when plots ship, OT-185) |
| Island growth stages, the Beacon at the north edge | Stages move into the wedges (D2); the Convergence ritual moves into the rift pillar (D4) |

## 2. Locked decisions (owner, Dec 15)

- **D1** Locked-wedge vendors (Unit K-7, Vex) keep a counter at the fog line, so their shops and FP spending stay available. *Replaced (D180):* both vendors stay hidden until Neon Spire unlocks.
- **D2** Faction growth stages 1 to 5 (highest FP present) and the Convergence evolution stay, moved into the wedges; the "every open faction at rank 4" unlock is superseded: the Convergence needs any three visible factions at rank 4 (D211), counting only each player's own FP (D382). Hidden factions never count.
- **D3** Homestead Isle moves about 55 studs closer, and a Home button teleports to your plot (validated).
- **D4** The Convergence ritual moves into the rift pillar; the Beacon retires.
- **D5** The class pick is mandatory (one screen, two taps); the tutorial stays skippable; the 30-day class change rule stays. *Timing revised (owner, Dec 16, D65):* the pick comes **after a guided, semi-scripted tutorial raid**, not at first start. The tutorial raid uses a small, dedicated tutorial map (D83), Rift Crossroads, with one small corner per launch genre (D87), about 5 minutes and skippable from the start (D94).
- **D6** Build behind `hubLayoutV2` and switch once, after the owner's phone and Xbox check; then delete the island code.

## 3. Layout (north up, wedges clockwise, studs from the rift centre)

Five wedges (D131, D164; the original plan had seven of about 51 degrees): **Toonfield** (cartoon), **Neon Spire** (locked), **Hollow Lane** (horror), **Rustline** (Rust Lands, merged from Scrapline and Sundown Flats, D144), **Lumenwild** (high fantasy). **Rust Lands merge (D120, D131):** the Scrapline (post-apoc) and Sundown Flats (western) wedges become **one Rust Lands wedge** with one vendor of the Ashfall Union (final name, D136). The vendor is Sheriff Hale, with Mara Dusk beside him (D137). The merged district is named **Rustline** (D144), replacing Sundown Flats and Scrapline. Ids (`postapoc`, `western`) stay unchanged. The camp core stays inside 60 studs; districts run from 60 to about 140 on the existing main island (flat to 115, rim near 150).

| Zone | What |
|---|---|
| Rift | Dark-rock pillar with violet Neon crystal, 6 wide, up to 26 tall, slow pulse; mirrors the Convergence state and hosts the ritual. Class dais stones at 6 to 13 studs. |
| Central Rift Portal | *D178 (owner, Dec 22, 2026):* this gate ring is replaced by **one Single Central Rift Portal** at the central Rift pillar; interacting with it opens the **Delve / Ready-Up Panel** (Realm and map cards; Solo, Duos or Party up to 4; Party Fill; a 4-slot roster with Invite, Kick / Promote Leader, Ready and Mute). Solo, Fill Off or a full ready party launches immediately via ReserveServer; Fill On pairs queued players in the same Hub first, with a 15 to 20 s Launch Now fallback. H7 builds this. *Historical gate-ring design, no longer used:* each gate frames a 6 x 9 opening with a diorama, a squad billboard with the level band, and a queue zone, as today's gateways work. Lit: horror (broken house doorway), western (plank frame, swing doors, cattle skull, **no bar**), post-apoc (container door), cartoon (mushroom door), fantasy (ruined arch, rune keystone). Sci-fi and cyberpunk: dark, sealed, "Opening soon". A gate lights when its genre has a registered map. |
| Camp (radius 38 to 60) | Spawn pad south; vault stash behind it; General Store bus west; Trader wagon east; contract board by the vault; salvage bench by the wagon; a hearth with benches (cooks beans, boils water). Coordinates as OT-134 and OT-136. |
| Wedges | Toonfield: bright, slapstick lives only here, Candy Aurora. Hollow Lane: mood not gore, Old Vesper (starter kit), Shattered Moon. Rustline (formerly Scrapline and Sundown Flats, D144): Sheriff Hale with Mara Dusk beside him (D137), Scrap Moon, `ashen_haze` preset still to add. The Rustline counter is a **trail-canteen counter, not a bar**; Dust Moon. Lumenwild: high fantasy, serious and mythic, Sir Aldric, the Crown of the Sundered Realm is the key light. |
| Locked wedge (Neon Spire) | Fog bank, a few unlit silhouettes, invisible blockers. Its vendors stay hidden until unlock (D180). |
| Seams | Rift-scar fissures with teal Neon edges, iron staples and plank bridges. **The Researcher's tent** sits on the Rustline (formerly Sundown Flats) and Lumenwild seam about 75 studs out, for Bob the Researcher (D180); gear crafting is at the Hub Blacksmith (D174). Two more seams carry bare staple pads for the other hidden factions. |
| Homestead Isle | Terrain isle, radius 120, 14 lots on a ring of radius 90 (36 x 36 each) and a commons, about 55 studs closer than the old z 370. Each plot shows its owner's **class genre template**. Road leaves through the Hollow Lane and Rustline (formerly Scrapline) seam, behind the vault. |

Walk times at 12 studs a second: stash 1 s, board 2 s, rift and dais 3 s, salvage bench and Old Vesper 5 s, store and trader 6 s, Researcher 8 s, farthest lit vendor 10 to 11 s, nearest plot about 16 s (or the Home button).

## 4. Player flows

- **Class pick (revised, D65):** after the hub tour and a **guided, semi-scripted tutorial raid**, back in the hub, the player picks a class **at the dais (required)** before the first regular raid; the eight launch classes are from horror, Rust Lands and fantasy (D86, D129). *Old first-start flow, for history:* spawn facing the rift; the tutorial beam points at the rift; **pick a class at the dais (required)**: genre cards (5 open, 2 locked "Opens with its map"), that genre's classes, a preview of stat gain, affinities and base template; confirm with two taps; your genre's gate glows. Then stash, Old Vesper, rift gates ("gateways" in copy becomes "rift gates"), first raid. Current copy says "Central Rift Portal" (D178).
- **Back from a raid:** stash, sell, buy, then the Researcher if carrying unresearched gear (the guide in [`research.md`](research.md) section 1), then the plot.

## 5. Budget

Measured on main: 2,647 of 3,200 parts, 134 of 150 transparent, 47 lights. Estimated new total **2,921 of 3,200** including the Homestead Isle (about 279 headroom); `hub_budget` measures after each PR and is the one source for this number (C21). Removed: bridges 280, torn islands 447, old stalls 49, 3 gateways 93, old courtyard 95. Transparent about 70, lights about 40. The Bible's "40 Neon max" against hub_budget's reported 685 needs fixing in the docs or the tool (open).

## 6. Technical notes

- **Layout as data:** a `HubDistricts` module (not built) holds 7 wedge records (id, order, axis, rotation, open or locked from `MapList`); seams are generated from the boundaries.
- **Streaming:** keep target radius 400 and minimum 96 (spec 27); hub_districts.md's 512 and 640 proposals are not needed.
- **Phone and Xbox:** everything anchored, CastShadow off under 4 studs, no new lights, emitters only at the campfire, the rift and the two fog banks (rate 8 or less, quality gated), no per-frame loops; gate sight-line checks in hub_clipping stay.
- **Per-wedge lighting:** a client module tweens Ambient, OutdoorAmbient, ColorShift and fog colour by camera wedge over about 1.5 s; tints are offsets from `hub_void`; lifts the brightness floor.
- **Celestial bodies:** the Crown stays on the moon direction (the real light); the wedge ring rotates so Lumenwild sits under it; the Dust and Scrap moons stop orbiting.
- **Class pick UI:** a modal on the Drop Select pattern; one validated, rate-limited remote writing the class system's profile field ([`classes.md`](classes.md)).
- **Rollout:** `hubLayoutV2` server flag (D6).

## 7. Build order (H0 to H14)

H0 docs pass (this PR) · H1 HubDistricts data · H2 budget and clipping tools, the flag · H3 terrain and seams · H4 stages into wedges · H5 bus, wagon, vault · H6 rift pillar, dais, hearth · H7 single Central Rift Portal and Ready-Up / Party Queue (D178; formerly the ring of rift gates) · H8 vendors, landmark seeds, rim bands, fog-line counters · H9 sky bodies and per-wedge lighting · H10 locked wedges · H11 Researcher tent, workbench, guide path · H12 class pick panel and tutorial step · H13 Homestead Isle and plots · H14 evolved hub re-spec and the switch. Draft listings with scope and dependencies: [`hub_listings_draft.md`](hub_listings_draft.md).
