# Changelog

Notable changes to Rifters (repo `systematic-creator/rbx-dev-studio`), grouped into versions. Newest first. Dates are America/New_York (ET).

## v0.11 — Map Regions, Sound Portrayal and Lantern's Rest (Dec 24–28, 2026 · PRs #17–#37)

- Batch shipped on the public `systematic-creator/rifters` repo: hub and Character Menu polish, sound portrayal wiring, the first parts of the Wacky World, Emberfall and Rust Lands splits, boss chase subtitles, and the Forest Cabin + Slasher Town join that makes the horror map **Lantern's Rest**.
- Hub and menu polish: hub level-up stat card with the new level, free stat point and XP progress (`OT-316`, PR #17); Character Menu Loadout, Inventory and Skills tabs filled from data the client already has (`OT-313`, PR #18); "boss" instead of "killer" in class kit and weapon affix text (`OT-314`, PR #19); "Boss · Lv N" labels above bosses in raids (`OT-318`, PR #20); a notice when a title unlocks (`OT-317`, PR #21); and "Rifters" instead of "players" in the Convergence ritual line (`OT-315`, PR #22).
- Sound portrayal (`OT-127` split): sound data fixes for the Shade attack, mob cues, pickup and extract tick (`OT-319`, PR #24), server wiring for weapon families, revive, door slam and trap snap (`OT-328`, PR #29), and client wiring for hub clicks, confirmed quests and shops, and local footsteps (`OT-332`, PR #30). The 17 new clips from Part 1 still await upload.
- Boss chase subtitles (`OT-333`, PR #34): each boss chase sound (`chase_butcher`, `chase_calliope`, `chase_music_box`, `chase_slasher`, `chase_choir`, `chase_hum`, `chase_drums`) now shows the existing chase caption "[Chase] Something is after you". `chase_stinger` is unchanged.
- Wacky World Parts 1–3 (`OT-145` split): the unregistered cartoon place project and Sprinkle Square ground plan (`OT-321`, PR #26), the Sprinkle Square landmarks (`OT-329`, PR #32), and loot density, extracts and spawn spread (`OT-335`, PR #33). The map stays unregistered until the lead registers it in `MapList` and creates its place.
- Emberfall Part 1 (`OT-322`, PR #31): Emberfall, Sundered Realm region 3, as a standalone region builder module with the town layout (280 parts, 0 lights, 19 transparent, 0 Neon). The live Sundered Realm build is unchanged; joining it waits on the whole-map budget.
- Rust Lands merge (`OT-225` split): pure Ashfall Union merge rules (`OT-323`, PR #23), the merged ledger and side-by-side shops in the faction rules (`OT-326`, PR #27), and genre matrix data with the averaged Rust Lands values (`OT-330`, PR #28). Nothing live calls the genre matrix yet.
- Horror map merge Part 1 (`OT-320`, PR #25): Forest Cabin as a standalone region builder module inside the Slasher Town place.
- Lantern's Rest, Forest Cabin + Slasher Town join (`OT-334`, `OT-142` Parts 2 and 3, PR #37): Forest Cabin is region 2 of the Slasher Town place, east of the town and linked by the County Road. The merged horror map is named **Lantern's Rest** in `MapList` and on its loading card, and standalone `forest_cabin` is retired from `MapList`; the retired id stays in `legacyIds`, and the internal id stays `slasher_town`. Budget: 4,940 / 4,999 parts, 19 / 21 lights, 48 / 132 transparent, 29 / 29 Neon. `clip_scan`: 0 errors, 8 warnings. `rift_check`: 0 findings. 1,225 / 1,225 tests passing. This finishes the `OT-142` split.

## v0.10 — Hub and UI Polish Batch (Dec 23, 2026 · PRs #10–#15)

- Second batch shipped on the public `systematic-creator/rifters` repo: hub prompt and Ready-Up polish, the Character Menu shell, a saved Popups setting, boss wording in tips, and Rift Challenge markers on the maps.
- Hub pillar prompt labels (`OT-309`, PR #10): on the client only, the class dais prompt, the Delve prompt and the Convergence prompt now get their own labels ("Rift dais: Choose class", "Central Rift: Delve", "Rift pillar: Convergence") and their own bubble offsets, so a Rifter on phone or Xbox can tell them apart and the bubbles do not stack when two are in range. The server prompts, prompt names and the dais hiding from PR #6 are unchanged.
- Character Menu shell (`OT-305`, PR #11): the panel opened by the **Character** button is now the Character Menu, with a tab bar of **Character**, **Loadout**, **Inventory** and **Skills**. Each tab is a 44 px target, the selected tab is marked by an accent underline, and LB / RB step between tabs on a controller. The Character tab keeps the existing Character Sheet pages and paging; the other three tabs show "Coming soon" for now.
- Ready-Up phone layout (`OT-306`, PR #12): on a narrow or short landscape phone, the Ready-Up panel stacks Realm and map cards, then mode and Party Fill, then the roster and status, with Ready (and Launch Now when offered) and Leave pinned in a footer that stays visible while the list scrolls. Wider screens and Xbox keep the two-column layout. Roster actions show only on the selected row, locked Neon Spire cards add "Opens after launch.", and on a controller the default selection is Ready once a map is picked.
- Popups setting (`OT-310`, PR #13): a new saved Settings row, **Popups**, cycles Full, Reduced and Off, with Full as the default (older profiles without the field get Full). Combat popups follow the setting.
- Boss wording (`OT-311`, PR #14): three player-facing lines in the tutorial and loading tips now say "boss" instead of "killer".
- Rift Challenges on the maps (`OT-312`, PR #15): waiting and running Rift Challenges now appear on the minimap and the full map, with the rarity colour, glyph and short label; a running challenge also reads "· Active" and gets a ring on the full map. Won, lost and faded challenges are hidden, and evac, rift and quest pointers keep priority when pointers are capped. Display only.

## v0.09 — Public Rifters Batch: Quest Chains, Hub Move, Rust Junction (Dec 23, 2026 · PRs #1–#8)

- First batch shipped on the public `systematic-creator/rifters` repo: quest chains for four worlds, the Homestead Isle hub move, two hub/raid HUD fixes and a new Rust Lands region.
- Cartoon (Wacky World) quest chains (`OT-258`, PR #1): the Toon Brigade's four questlines, *Wind Down the Mayor*, *Assembly Line Panic*, *Lost and Found* and *High Tea at the Cloud Docks*, brought over from the earlier private-repo work. No cartoon map is registered yet, so these steps are valid but not offered until one exists.
- Rust Lands quest chains (`OT-256`, PR #2): two Dust Creek questlines for the Ashfall Union contract board, *Water for Dust Creek* and *The Assay Ledger*.
- Homestead Isle moved 55 studs closer to the hub (hub D3, PR #3): the 14 plot pads and Rift Anchors sit nearer, so players walk a shorter plank bridge (about 41 studs instead of about 94). Floating debris that would overlap the moved isle or bridge is moved aside.
- Fantasy (Sundered Realm) quest chains (`OT-260`, PR #4): three questlines for The Gilded Oath, *The Fallen Vigil*, *Stones That Remember* and *The Market of Emberfall*. They are offered once a Sundered Realm map is registered.
- Neon Spire quest chains (`OT-262`, PR #5): four questlines, *Static in the Undercity* (Neon Syndicate), *The Elevator Key*, *Dead Decks* and *Lights in the Lab* (Orbital Salvage Union). They are offered once a Neon Spire map is registered.
- Class dais prompt hide (`OT-307`, PR #6): a Rifter who already picked a class no longer sees "Choose class" on the hub dais, so controller players on the walk to the Central Rift get the Delve prompt instead of a prompt that does nothing.
- Rift Escalation HUD (`OT-308`, PR #7): during the escalation after the raid timer ends, the raid HUD now shows the current tier, the countdown to the next tier and the Rift collapse warning, so players can weigh staying for better drops against banking the haul. Display only; no numbers changed.
- Rust Junction (`OT-144`, PR #8): the tier 1 post-apocalyptic region of the Rust Lands, east of Dust Creek and linked to it both ways, with three rift points (Interchange Ramp, Scrapyard Gate, Convoy Halt) and a West Trail field exit. Dust Creek's geometry and rift points are unchanged, and internal ids stay the same.

## v0.08 — Pilot Follow-up & Builder Batch (Dec 20, 2026 · PRs #265, #271–#277, #279)

- The 48-hour pilot (D160, Dec 18 9:22 AM ET → Dec 20 9:22 AM ET) closed and normal production continued with outside builders shipping steadily.
- Morning builder burst from `dev_kestrel`: weapon display names and tooltips (`OT-072`, PR #271), mob loot rules cleanup (`OT-230`, PR #272), economy/killer/encounter sims re-run with the D105 loot shares (`OT-226`, PR #273), level bands at gateways, Drop Select, contracts and the chase banner (`OT-197`, PR #274), and Convergence, ritual and cosmetic-equip analytics (`OT-097`, PR #275).
- The Thornmother, Forest Cabin's region boss (`OT-227`, PR #276), and the Rust Lands item pack (`OT-157`, PR #277).
- `dev_lyra` landed the 5-wedge Neon Spire hub layout data (`OT-231`, PR #265), and raid time of day (`OT-213`, PR #279) merged: each raid picks dawn, day, dusk or night.
- Process follow-up in the internal process docs: a written **first-try merge** definition (outside-builder and lead PRs counted separately; PR-body/formatting-only and behind-main retries do not count) and a **Scope companion-file checklist** for listing authors to cut `pr-gate` Scope retries.
- Still open: `OT-222` short horror day cycle (PR #278) needs to pick up the OT-213 time-of-day start before it can merge.

## v0.07 — Sci-Fi / Cyberpunk World Merge (Dec 19, 2026)

- Game Bible rev 30 → rev 31 (D165, owner, Dec 20, 2026): the unified post-launch Sci-Fi / Cyberpunk world is named **Neon Spire**. The full 5-world roster is **Lantern's Rest** (horror), **Rust Lands** (post-apoc + western), **Sundered Realm** (high fantasy), **Wacky World** (cartoon) and **Neon Spire** (unified Sci-Fi / Cyberpunk, post-launch). Both factions stay separate, the **Orbital Salvage Union** (`scifi`) and the **Neon Syndicate** (`cyberpunk`); internal ids stay unchanged; the hub keeps 1 locked Neon Spire high-tech wedge and 1 dark gate. Docs only; no code or ids changed.
- Game Bible rev 28 → rev 29 (D163, owner, Dec 19, 2026): **Sci-Fi and Cyberpunk merge into one unified post-launch high-tech genre world** (then an unnamed placeholder; named **Neon Spire** in rev 31, D165), so Rifters has **5 genre worlds**: Horror (Lantern's Rest), Rust Lands, Sundered Realm, Wacky World, and the unified Sci-Fi / Cyberpunk world. Its regions progress from the neon megacity and corporate towers (cyberpunk) up through spaceports to derelict stations and off-world labs (sci-fi). Docs only; no code or ids changed.
- Game Bible rev 29 → rev 30 (D164, owner, Dec 19, 2026): follow-up for the unified Sci-Fi / Cyberpunk world. The **Orbital Salvage Union** and **Neon Syndicate** stay **2 separate, rival factions**; the hub gets **1 locked high-tech wedge** and **1 dark gate** (five genre wedges, five world gates). RIFTERS logo (owner left it to the lead, revising D135): outer **R** and **S** in the Rift / Convergence style, inner **I · F · T · E · R** one world each (Rust Lands, Sundered Realm, Wacky World, unified Sci-Fi / Cyberpunk, Horror). Only the world's name stayed open then (named **Neon Spire** in rev 31, D165). Docs only; no code or ids changed.

## v0.06 — Replicable Multi-Builder Scaling (Dec 19, 2026 · PRs #259–#260)

- Onboarded `dev_lyra` as an outside builder and merged its first PR (`OT-223`, PR #259: refreshed backpack economy doc tables verified against `economy_sim.luau`).
- Updated `pr_gate.py`, the PR template, `test_pr_gate.py`, and the internal process docs (PR #260) so `pr-gate.yml` CI is the authoritative check proof, allowing connector-only builders to ship docs and code PRs without local Git auth.

## v0.05 — Research Pipeline & Remaining Rebrand (Dec 19, 2026 · PRs #254–#258)

- Merged the first three LitRPG world research reports: Horror / Lantern's Rest (`OT-246`, PR #254), Rust Lands (`OT-247`, PR #255), and Cartoon / Wacky World (`OT-248`, PR #256).
- Automated the research-to-PR handoff in the internal process docs §7 (PR #257) and `MANAGER.md`.
- Completed remaining player-facing renames in `OT-252` (PR #258: Credits across strings/localization/layout, Ashfall Union factions, Dust Creek → Rust Lands).

## v0.04 — `dev_kestrel` Pilot & First Rebrand Pass (Dec 18, 2026 · PRs #246–#252)

- Tuned `dev_kestrel` workflow limits & branch prefix (`lead/claude-`, 30-min timeout, 25-turn cap) and added WIP Draft PR handoff + usage-stall rerouting rules (PRs #249–#251).
- Shipped the first `dev_kestrel` pilot build: `OT-224` player-facing renames for Credits and Rifters (PR #252).

## v0.03 — Process & Automation Overhaul (Dec 17, 2026 · PRs #242–#245)

- Process Round 1 (D148–D162): combined the internal process docs, required `pr-gate.yml` CI + auto-merge for eligible outside PRs, hourly `board.yml` board bot, `pre_pr.sh`, single-comment heartbeats on pinned issue `#243`, and task-ID spec naming (`ot-NNN-<slug>.spec.luau`).
- Added the `dev_kestrel` GitHub Action builder workflow running on the owner's Claude subscription (PR #245).

## v0.02 — Design Refinement Round 1 (Dec 16, 2026 · PRs #228–#241)

- Locked Game Bible rev 15 → rev 27 (decisions D38–D147): **Rifters** game name, **Credits (`C`)** currency, 6 worlds (merging post-apoc + western into **Rust Lands**), 8 launch classes, **Ashfall Union** faction, **Rustline** hub district, Sheriff Hale & Mara Dusk, boss redesigns (including Thornmother), skill slot unlocks, community goals, and retired old-hub listings.

## v0.01 — Pre-Refinement Foundation (Dec 4–8, 2026 · PRs #1–#225)

- Core extraction loop, hub, and first three maps (Dust Creek, Forest Cabin, Slasher Town).
- Killers, mobs, level scaling, reward taper, loot packs, weapon instances, salvage bench, quests/contracts, economy & encounter sims, backpack sink tuning (`OT-159`), and initial public Roblox release.
