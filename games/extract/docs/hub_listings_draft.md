# Hub overhaul: draft board listings (UNLISTED)

> **Status:** drafts only. **Not on the board.** The board is paused (Dec 10) until the owner says to resume; at restart the lead turns these into listings with the normal template. Source: [`hub.md`](hub.md) section 7 (approved Dec 15). Every listing: 13+, alcohol-free, primitives only, no invented asset ids, phone and Xbox first, build behind `hubLayoutV2` (hub D6), paste `hub_budget` and `hub_clipping` output.

## Old listings

| Old | Fate | Replaced by |
|---|---|---|
| OT-134 bus, wagon, vault | withdrawn Dec 16 (old-hub listing); relist almost as written | H5 |
| OT-135 rope bridges and faction halls | withdrawn Dec 16; no replacement (the islands are gone) | seams in H3, halls into wedges in H4 |
| OT-136 rift and campfire courtyard | withdrawn Dec 16; rescoped | H6 |
| OT-147 five-slot gateway ring | withdrawn Dec 16; rescoped to 7 gates | H7 |
| OT-214 to OT-219 | still open on the paused board; review below before restart | H1, H3, H8, H9, H13 |

## Drafts

| Id | Title | Size | Scope (files) | Depends on | Acceptance (short) |
|---|---|---|---|---|---|
| H1 | HubDistricts data module and tests | S | new `shared/HubDistricts.luau` (pure), new spec | none | 7 wedges cover 360 degrees once; open or locked from MapList; `forPoint` returns neutral inside 60 studs; seams from boundaries; names 13+ |
| H2 | Budget and clipping tools for the new layout; the `hubLayoutV2` flag | M | `tools/hub_budget.luau`, `tools/hub_clipping.luau`, a Config flag, spec | H1 | new groups (gate ring, seams, districts, Researcher, Homestead); clipping scenes from wedges; flag off by default |
| H3 | District terrain patches and seams | M | `HubTerrain.luau`, a seam builder, spec | H1 | 7 wedges painted at boot (locked too); seams, staples, plank bridges generated; 130 parts or fewer; Neon 40 or fewer; walkable; Researcher seam pad and 2 reserved pads |
| H4 | Faction growth stages into the wedges | M | stage specs, `HubStages`, spec | H1, H3 | stage attributes move from Islands to Districts; all stage tests pass; hidden factions never count |
| H5 | Bus, wagon and vault | M | as OT-134 | none | as OT-134; coordinates unchanged; prompts and panels keep working |
| H6 | Rift pillar, class dais and hearth | M | as OT-136, rescoped | H5 | smaller courtyard; dais stones at 6 to 13 studs; hearth outward; Beacon state on the pillar; ritual at the pillar (D4) |
| H7 | Ring of 7 rift gates | L | gateway builder, `HubLayout`, spec | H2, H6 | 5 lit and 2 dark gates at radius about 26; spoke gaps 8 studs; level-band billboards; gateway clipping checks pass; walk-in and prompt still join |
| H8 | Vendors on wedge axes, landmark seeds, rim bands, fog-line counters | M | booth builder, landmark seeds, torn specs to rim bands | H3, H4 | booths on axes; 5 seeds of 8 parts or fewer; K-7 and Vex counters at the fog line (D1) |
| H9 | Sky bodies re-anchored and per-wedge lighting | M | celestial spec data, new client lighting-zone module | H3 | one Studio measurement of the moon azimuth; no Light objects; brightness floor lifted; phone check |
| H10 | Locked wedges | S | fog banks, silhouettes, blockers | H1, H3 | blockers only while locked; client fade on open; opaque fog (not transparent) |
| H11 | Researcher tent, workbench and guide path | M | tent builder, NPC stub, guide target flag | H3 | tent on the Rustline (formerly Sundown Flats) and Lumenwild seam about 75 studs out; bench 4 studs away; dialog stub until research ships; guide off until then |
| H12 | Class pick panel and tutorial step | M | panel, dais prompt, class pick after the tutorial raid (D65; was a tutorial step before stash), gate glow | the class profile field ([`classes.md`](classes.md)) | Drop Select pattern; two-tap confirm; mandatory (D5); locked genres labelled |
| H13 | Homestead Isle and plots | L | OT-184, OT-185, OT-187 plus the isle moved about 55 studs closer, plot template by owner's class genre, Home button | none of H3 to H12 | 14 plots; plot_budget passes; Home teleport validated; hub max players set to 14 when it ships |
| H14 | Evolved hub re-spec and the switch | L | evolved visuals (seams flare, Tree of Light at the rift), flag flip, delete `HubIslands`, `HubBridges`, `HubTornIslands` | all above | owner phone and Xbox pass first |

H0 is this docs pass (lead, docs only).

## Review of OT-214 to OT-219 against the approved hub

| Listing | Verdict | Changes needed before it reopens |
|---|---|---|
| OT-214 district data and terrain | **Change** | Five sectors around a neutral core become **7 equal wedges** with locked flags from MapList; neutral is the camp inside 60 studs (rift, dais, gate ring), not "the gateway apron and the Beacon"; paint all 7. Split into H1 (data) and H3 (terrain). |
| OT-215 seams | **Small change** | Generate seams for all 7 boundaries; add the Researcher seam pad and two reserved staple pads; budget about 130. Fold into H3. |
| OT-216 plot camp kit | **Keep, small edits** | Fits: plots are separate from the camp layout. Update the Bible link to rev 15 and note the plot template follows the owner's class genre. |
| OT-217 district variants of the camp kit | **Change** | Choose the variant by the **plot owner's class genre**, not by `HubDistricts.forPoint` on the isle (hub section 3). |
| OT-218 landmarks and seeds | **Change** | The "drop rift gate" and gateway-ring trim become the 7-gate ring (H7); the Beacon moves into the pillar (D4); seeds sit on wedge axes. Fold into H8. |
| OT-219 ambience | **Small change** | Hub emitters are limited to the campfire, the rift and the two fog banks: either reuse one of those or get an explicit budget line; share the wedge detection with the H9 lighting module. |
