# Hub District Expansion Plan (OT-220)

> **Rustline (D144, owner Dec 16):** the merged Rust Lands hub district is named **Rustline**, replacing Sundown Flats and Scrapline. The district rows below keep their original names as the two halves of Rustline; internal ids (`western`, `postapoc`) stay unchanged.

> **District appendix of [`hub.md`](hub.md) (Dec 16, 2026, D54).** The approved hub has **7 equal wedges** (5 lit, sci-fi and cyberpunk fogged and locked) rather than 5 districts, a camp core inside 60 studs, the class dais at the rift, the Researcher's tent on the Rustline (formerly Sundown Flats) and Lumenwild seam, and fog-line counters for the locked factions. *D163 (owner, Dec 19, 2026):* sci-fi and cyberpunk merge into one post-launch high-tech world; the wedges here stay unchanged until the owner decides. *D164 (owner, Dec 19, 2026):* the two locked sci-fi and cyberpunk wedges become **one locked high-tech wedge** with both factions' fog-line counters, and there is **one dark gate** to the unified world, so the hub has **five genre wedges and five world gates**. *D165 (owner, Dec 20, 2026):* the unified world is named **Neon Spire**. Where this page differs, hub.md wins. Section 7's questions are answered there: the hub stays at 14 players and streaming stays at 400 and 96.

## 1. Purpose and limits

This is a documentation-only plan for growing the revision 12 stitched hub. It does not change runtime behavior, move the neutral core, add assets or gameplay systems, or increase the current server and plot limits. Any implementation remains future work and requires owner approval after phone and Xbox profiling.

The five seeds and their current budgets come from [`hub_redesign.md`](hub_redesign.md), sections 11.2 and 11.6. The current hub is the baseline; the figures below are planning envelopes for one district expansion stage, not permission to spend beyond the rev 12 caps.

## 2. The five districts

| District | `HubDistricts` id | Sector | Theme and materials | Current seed landmarks | Streets-stage growth | Full-district growth |
|---|---|---|---|---|---|---|
| Sundown Flats | `western` | 330–42 degrees | Western/Dust Creek; Sand, Sandstone and cracked Ground | Hitching rail, water trough, cattle skull on a post | Vendor slot at the western gateway; dusty main-street frontage and water-tower landmark; wagon-arrival event | Dust town square, expanded main street, rail-side landmark and a western trading event |
| Scrapline | `postapoc` | 42–114 degrees | Post-apocalyptic; Asphalt, Concrete and Rock | Rusted car-door windbreak and rebar fence | Vendor slot near the scrap approach; container street and workshop landmark; salvage-sort event | Scrap workshop, outer gate and repair-yard route; scavenger market event |
| Toonfield | `cartoon` | 114–186 degrees | Cartoon; bright Grass and candy-tinted Sand | Giant mushroom and springboard | Vendor slot beside the bright path; bouncy street and mushroom landmark; safe slapstick race event | Toon theatre/carnival frontage, springboard route and festival event. Slapstick is confined to Toonfield. |
| Hollow Lane | `horror` | 186–258 degrees | Slasher mood; Mud, Ground and cracked Pavement | Tilted streetlight and picket fence; no gore | Vendor slot by the lane entrance; crooked street and porch landmark; lantern-walk event | Connected lane, watch landmark and storm-drain route; suspenseful hide-and-seek event, still 13+ and gore-free |
| Lumenwild | `fantasy` | 258–330 degrees | High fantasy; Grass, LeafyGrass and Slate path stones | Rune stone and lantern-lit living-branch arch | Vendor slot by the fantasy gateway; rune path and branch-arch landmark; constellation-lantern event | Second-ring rune path, living-branch court and oath-pavilion landmark; a high-fantasy gathering event. High fantasy is confined to Lumenwild. |

The sector ranges and landmark descriptions are the rev 12 design values. The gateways sit on sector seams, so no district owns map select. District variants continue to use `HubDistricts.forPoint` for plots and camp kits.

## 3. Growth stages

Every district retains the neutral core and progresses independently.

### Current Patch

This is the rev 12 seed. It keeps the existing patch, route, landmark seed, open outer edge and zero district-exclusive vendor allocation. `outerRadius` remains the current island edge; no second ring is present. No district event is required.

### Streets

This stage extends the seed to a connected street frontage. The data change is an increased `outerRadius`, the same sector identity, one `vendorSlot` reservation, and the stage’s landmark/event descriptors. If a district needs more than one sector or crosses a seam, it uses a second sector entry rather than hard-coded geometry. Two district-style plot reservations are planning placeholders only and do not change the current 14 plot slots.

### Full District

This stage adds the approved outer streets, a major landmark and supporting landmark locations, four to six planned plot positions, and a district event location. It may add a second ring to the district data after an owner decision. The neutral core, inner radius, seams and `HubDistricts.forPoint` lookup remain unchanged.

## 4. Data-driven implementation contract

The future implementation must keep district identity in the shared `HubDistricts` data module. The fields used by this plan are the district id/name and theme metadata, sector boundaries, `innerRadius`, `outerRadius`, the stage/variant data, and `vendorSlot`. Growth changes the data values; it does not add district-specific geometry branches.

At each stage:

- **Current Patch:** keep the existing `outerRadius`, sector entry and `vendorSlot` reservation state.
- **Streets:** increase `outerRadius`; add the street/landmark/event variant and the district’s reserved `vendorSlot`.
- **Full District:** increase `outerRadius` again or add a second-ring sector entry; update the stage variant and any additional `vendorSlot` values only after approval.

Terrain, seams, plot variants and future district vendors read the same data. A point is assigned by `HubDistricts.forPoint(point, centre)`, which uses the sector and radius data; that lookup must remain the authority for plot style and seam ownership. No implementation should hard-code `Sundown Flats`, `Scrapline`, or another district name in geometry code.

## 5. Per-stage budget and streaming envelope

The rev 12 reference is the current `hub_budget` output and `hub_redesign.md` section 11.6: approximately **3,016 of the 3,200 part cap**, **47 lights**, **134 transparent items of 150**, and the documented **120-or-fewer seam parts**, **80-or-fewer district-landmark additions**, **40-full/8-shell parts per plot kit**, and no new lights for the plot kit. The rev 12 budget numbers must not be raised by this plan.

The following are proposed *maximum additions for one district stage*, measured against that baseline. They are owner questions if the cumulative total, transparency, lights or any platform profile exceeds the existing cap.

| Stage | Additional parts target | Additional lights target | Transparent / emitters | Streaming proposal |
|---|---:|---:|---|---|
| Current Patch | 0; remain within the rev 12 totals above | 0; remain at 47 | No new transparency; existing emitter gates | Keep `StreamingEnabled`, target radius 400 and minimum radius 96 |
| Streets | Up to 24 for one district’s streets and landmark, inside the 184 parts of documented headroom | Up to 0 new lights; use existing lighting and emissive materials | 0 new transparent items; emitters remain quality/distance gated | Proposed target radius 512, minimum 96; validate on phone and Xbox |
| Full District | Up to 48 for one district’s approved expansion, still inside the documented headroom after all existing work; anything above is an owner question | Up to 0 new lights; no increase to 47 | 0 new transparent items; no unprofiled emitters | Proposed target radius 640, minimum 128; validate memory, frame time and streaming churn |

These are not five simultaneous allowances: expanding several districts must fit the same existing caps. The five district landmark additions, seams, hub ambience and Homestead Isle totals already consume the rev 12 projection. If a proposed district cannot fit without raising 3,200 parts, 47 lights, 150 transparent items, or the documented group limits, implementation stops for an owner decision rather than silently raising a number.

Phone and Xbox checks for every stage: measure frame time and memory with StreamingEnabled, verify no new lights or transparent parts slipped in, confirm the core and nearest gateway remain visible, and check that far district props stream without client `WaitForChild` assumptions. The lead should run the existing `hub_budget` and place builds before approval.

## 6. Homestead Isle and plot limits

This plan does not change Homestead Isle’s 14 plot slots, the plot budget of 300 full-detail parts and 24 shell parts, or the current player/server limits. “Reserved plot” means a future data/design position only; it is not a runtime allocation.

## 7. Server size and owner questions

The approved hub size is 14 players (owner, Dec 7); the Creator Hub change from today's 50 happens with OT-185. A hub larger than 14 would require owner approval and a separate technical investigation covering replication and server memory, plot allocation, matchmaking, StreamingEnabled behavior, phone/Xbox frame time, and whether the neutral core remains legible. This plan makes no decision about a larger server and does not assume extra plots.

The following questions remain open:

- Which district gets the first Streets-stage expansion, and what profiling threshold promotes it to Full District?
- Are the proposed 512/640 streaming targets acceptable, or should each district have a different radius?
- Can a chosen expansion fit the existing 3,200-part, 47-light and transparency limits after the complete rev 12 hub is built?
- Should any district receive more than one `vendorSlot`, and what service would it provide?
- Is a second ring approved for any district, and if so, which sector data and seam rules govern it?
- Is a server larger than 14 players desired? If yes, what target count and plot policy should a future investigation evaluate?

## 8. Scope guardrails

This plan does not move the neutral core, change current runtime behavior, increase player or plot limits, add gameplay systems, invent asset identifiers, or hard-code district geometry. It is 13+, alcohol-free and gore-free: Toonfield alone uses slapstick, Lumenwild alone uses high-fantasy styling, and Hollow Lane remains mood-only without gore.
