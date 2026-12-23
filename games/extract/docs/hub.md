# Hub: the frontier camp (approved overhaul)

> **Status:** approved design (owner, Dec 15, 2026, hub decisions D1 to D6; decision log D54). **Nothing of the new layout is built**; the live hub is still the island layout behind the future `hubLayoutV2` flag. **Code today:** `HubWorld`, `HubLayout`, `HubIslands`, `HubBridges`, `HubTornIslands`, `HubStages`, celestial bodies. **Checked against:** Bible rev 15, main e21d7b7.
> **Replaces** [`hub-world.md`](hub-world.md) (archived; its Convergence rules, sections 8 and 9, still hold) and [`hub_redesign.md`](hub_redesign.md) (superseded; its plaza coordinates for the bus, wagon, vault, board and courtyard are still the reference). [`hub_districts.md`](hub_districts.md) is the **district appendix** of this page. Draft board listings: [`hub_listings_draft.md`](hub_listings_draft.md) (unlisted).

## 1. The idea

One camp built where seven worlds were stitched together. The rift sits in the centre with a **ring of 7 rift gates** (5 lit, 2 dark). Every service is a short walk from spawn. Each genre has a **wedge** of its own world with its faction vendor and a body in the sky above it. Sci-fi and cyberpunk are fogged and locked until their maps exist. *D163 (owner, Dec 19, 2026):* the two genres merge into one post-launch high-tech world (five genre worlds in all); the hub layout here is unchanged until the owner decides how the locked wedges and gates change. *D164 (owner, Dec 19, 2026):* the two locked wedges become **one locked high-tech wedge** holding both the Orbital Salvage Union and Neon Syndicate counters at the fog line, and the two dark gates become **one dark gate** to the unified world, so the hub has **five genre wedges and five world gates**. Ids (`scifi`, `cyberpunk`) stay unchanged. *D165 (owner, Dec 20, 2026):* the unified world is named **Neon Spire** (the locked Neon Spire high-tech wedge).

| Today in main | New hub |
|---|---|
| 7 faction islands 300 studs out, 7 rope bridges | Gone. Seven wedges on the one island, joined by seams |
| 3 gateways in a row at the north edge | 7 rift gates in a ring around the rift: 5 lit, 2 dark |
| Stalls, booths, the old courtyard | Bus, wagon, vault and a rift courtyard |
| 50 players per server | **14 players**, one Homestead plot each (owner, Dec 7; set in Creator Hub when plots ship, OT-185) |
| Island growth stages, the Beacon at the north edge | Stages move into the wedges (D2); the Convergence ritual moves into the rift pillar (D4) |

## 2. Locked decisions (owner, Dec 15)

- **D1** Locked-wedge vendors (Unit K-7, Vex) keep a counter at the fog line, so their shops and CP spending stay available.
- **D2** Faction growth stages 1 to 5 (highest CP present) and the Convergence evolution stay, moved into the wedges; the "every open faction at rank 4" unlock does not change. Hidden factions never count.
- **D3** Homestead Isle moves about 55 studs closer, and a Home button teleports to your plot (validated).
- **D4** The Convergence ritual moves into the rift pillar; the Beacon retires.
- **D5** The class pick is mandatory (one screen, two taps); the tutorial stays skippable; the 30-day class change rule stays. *Timing revised (owner, Dec 16, D65):* the pick comes **after a guided, semi-scripted tutorial raid**, not at first start. The tutorial raid uses a small, dedicated tutorial map (D83), Rift Crossroads, with one small corner per launch genre (D87), about 5 minutes and skippable from the start (D94).
- **D6** Build behind `hubLayoutV2` and switch once, after the owner's phone and Xbox check; then delete the island code.

## 3. Layout (north up, wedges clockwise, studs from the rift centre)

Seven equal wedges of about 51 degrees: **Toonfield** (cartoon, axis 0), sci-fi (locked), cyberpunk (locked), **Hollow Lane** (horror), **Rustline** (Rust Lands, merged from Scrapline and Sundown Flats, D144), **Lumenwild** (high fantasy). **Rust Lands merge (D120, D131):** the Scrapline (post-apoc) and Sundown Flats (western) wedges become **one Rust Lands wedge** with one rift gate and one vendor of the Ashfall Union (final name, D136). The vendor is Sheriff Hale, with Mara Dusk beside him (D137). The merged district is named **Rustline** (D144), replacing Sundown Flats and Scrapline. Ids (`postapoc`, `western`) stay unchanged. The camp core stays inside 60 studs; districts run from 60 to about 140 on the existing main island (flat to 115, rim near 150).

| Zone | What |
|---|---|
| Rift | Dark-rock pillar with violet Neon crystal, 6 wide, up to 26 tall, slow pulse; mirrors the Convergence state and hosts the ritual. Class dais stones at 6 to 13 studs. |
| Rift gates (radius about 26) | *D178 (owner, Dec 22, 2026):* this gate ring is replaced by **one Single Central Rift Portal** at the central Rift pillar; interacting with it opens the **Delve / Ready-Up Panel** (Realm and map cards; Solo, Duos or Party up to 4; Party Fill; a 4-slot roster with Invite, Kick / Promote Leader, Ready and Mute). Solo, Fill Off or a full ready party launches immediately via ReserveServer; Fill On pairs queued players in the same Hub first, with a 15 to 20 s Launch Now fallback. H7 builds this. The earlier gate-ring design below is kept for history: | Each gate frames a 6 x 9 opening with a diorama, a squad billboard with the level band, and a queue zone, as today's gateways work. Lit: horror (broken house doorway), western (plank frame, swing doors, cattle skull, **no bar**), post-apoc (container door), cartoon (mushroom door), fantasy (ruined arch, rune keystone). Sci-fi and cyberpunk: dark, sealed, "Opening soon". A gate lights when its genre has a registered map. |
| Camp (radius 38 to 60) | Spawn pad south; vault stash behind it; General Store bus west; Trader wagon east; contract board by the vault; salvage bench by the wagon; a hearth with benches (cooks beans, boils water). Coordinates as OT-134 and OT-136. |
| Wedges | Toonfield: bright, slapstick lives only here, Candy Aurora. Hollow Lane: mood not gore, Old Vesper (starter kit), Shattered Moon. Rustline (formerly Scrapline and Sundown Flats, D144): Sheriff Hale with Mara Dusk beside him (D137), Scrap Moon, `ashen_haze` preset still to add. The Rustline counter is a **trail-canteen counter, not a bar**; Dust Moon. Lumenwild: high fantasy, serious and mythic, Sir Aldric, the Crown of the Sundered Realm is the key light. |
| Locked wedges | Fog bank, a few unlit silhouettes, invisible blockers behind the faction counters (D1). District names still open. |
| Seams | Rift-scar fissures with teal Neon edges, iron staples and plank bridges. **The Researcher's tent** sits on the Rustline (formerly Sundown Flats) and Lumenwild seam about 75 studs out, with a temporary workbench 4 studs away. Two more seams carry bare staple pads for the other hidden factions. |
| Homestead Isle | Terrain isle, radius 120, 14 lots on a ring of radius 90 (36 x 36 each) and a commons, about 55 studs closer than the old z 370. Each plot shows its owner's **class genre template**. Road leaves through the Hollow Lane and Rustline (formerly Scrapline) seam, behind the vault. |

Walk times at 12 studs a second: stash 1 s, board 2 s, rift and dais 3 s, salvage bench and Old Vesper 5 s, store and trader 6 s, Researcher 8 s, farthest lit vendor 10 to 11 s, nearest plot about 16 s (or the Home button).

## 4. Player flows

- **Class pick (revised, D65):** after the hub tour and a **guided, semi-scripted tutorial raid**, back in the hub, the player picks a class **at the dais (required)** before the first regular raid; launch classes are horror, western and fantasy. *Old first-start flow, for history:* spawn facing the rift; the tutorial beam points at the rift; **pick a class at the dais (required)**: genre cards (5 open, 2 locked "Opens with its map"), that genre's classes, a preview of stat gain, affinities and base template; confirm with two taps; your genre's gate glows. Then stash, Old Vesper, rift gates ("gateways" in copy becomes "rift gates"), first raid.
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
