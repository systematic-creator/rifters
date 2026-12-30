# Personal Realms balance and safety review (OT-304)

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D192 Phase 1 material total.** Personal Realm Phase 1 costs **285 material units** in total, with the same supply (the regional distribution proposed in research 06). This sets the total under D183 and replaces D182's 570 Scrap Metal; D182's Credit prices stay. The split per purchase is set in the crafting spec. *Design note:* 285 is about twice the 127 units the proposed supply was sized for, so pacing will be slower or drop rates need tuning.
> - **D206 Free theme switching.** Switching among unlocked themes is **free**.

> **Advisory memo, not a decision.** These are recommendations for the lead to weigh. Anything that changes the Game Bible, economy numbers or a decision needs the owner's approval first. **Read against:** Game Bible rev 46; `docs/bible/03-6-quests-and-bases.md` (3.14); `base_plots.md` sections 4 to 13; DECISIONS D174, D179 and D180; `economy.md`; and the code on `main` (Dec 22, 2026): `PlotState.luau`, `PlotRenderer.luau`, `Stash.luau`, `RemoteArgs` and the open OT-189 listing. Companion memo: [`hub-v2-ux-review.md`](hub-v2-ux-review.md) (OT-303).
>
> **Labels:** **[Observed]** means checked in the docs or the code (with the file named). **[Suggestion]** is a recommendation; every number in a suggestion table is a suggestion. **[Assumption]** is something I could not verify from the repository.

## Summary: the biggest risks, ranked

1. **No Personal Realm costs exist yet, and the base economy they would replace was sized for something else (high).**
   - **[Observed]** OT-189 asks for costs "in Credits and crafting materials" but gives no numbers.
   - **[Observed]** `base_plots.md` section 4 prices a full 30-piece template at about **45,000 Credits and 900 components**. It is the game's largest Credit sink, aimed at benchmark B6 (sinks of at least 25 %, about 5 % today).
   - **Risk:** D179's Phase 1 has only **3 Clearing tiers, 2 stations and pedestals**. If those costs are set ad hoc, Phase 1 could become a sink of a few thousand Credits, and B6 would stay unmet until Phase 2.
2. **The profile's `base` block is stored without any sanitizing today (high, before OT-189 ships).**
   - **[Observed]** `Stash.sanitize` copies `raw.base` through untouched ("reserved v8 / v9 blocks pass through untouched").
   - **Risk:** the first listing that writes to `base` must also own its sanitizer and size cap. Otherwise Phase 2's `decorPlaced` list has no enforced limit, and a server bug could grow the record without bound.
3. **Personal stations could make the Hub's public stations obsolete (medium-high).**
   - **What D174 says:** the Hub Blacksmith is "the single station" for Weapon, Armor and Relic work.
   - **What D179 adds:** a personal **Craft** station, and "upgraded personal stations unlock higher-tier recipes or modest efficiency perks".
   - **Risk:** "higher-tier recipes" at home would pull crafting out of the plaza and break the D179 guardrail.
4. **Visiting and the Squad Delve Mirror have no written edge-case rules (medium).** Nothing yet says what happens when privacy changes with visitors inside, when a party changes mid-visit, when the owner leaves, or who may launch from someone else's Mirror.
5. **Physically, the Personal Realm is a place on the hub server (medium).**
   - **[Observed]** The pocket is client-rendered (D179), but the characters inside it are real server characters.
   - **Risk:** the hub anti-cheat checks hovering and teleports. Every entry, exit and visit needs a server move and something solid underneath (see OT-303, finding 2).
6. **Faction cosmetics are well fenced, but "modest efficiency perks" are not yet bounded (low-medium).** Without a written cap, small perks across stations, wings and helpers can add up to real power creep.

## 1. Credit and material sinks, Tiers 1 to 3

### What exists to compare against **[Observed]**

| Item | Credits | Components | Source |
|---|---|---|---|
| Steady Rifter's income | about 4,735 a day (about 143,000 in 30 days) | about 10 per raid | `economy.md` income table, `base_plots.md` section 5 |
| Basic template, tier 1 | about 2,000 | (part of 900) | `base_plots.md` section 4 |
| Basic template, tier 5 | about 16,000 | (part of 900) | section 4 |
| Full basic template | about 45,000 | about 900 | section 4; tier 5 lands around day 25 to 35 |
| Vault upgrades | 1,500 / 4,000 / 9,000 / 16,000 | some | section 6 |
| Generator daily cap | 300 Credits, 40 components | - | section 5 (caps never rise) |

### Findings

- **[Observation]** Phase 1 has far fewer purchases than the 30-piece template:
  - 2 Clearing upgrades (tier 1 to 2, and 2 to 3);
  - 2 stations;
  - up to 6 pedestals (`PlotState.MaxPedestals = 6`).

  If each step uses the template's per-tier prices, the whole of Phase 1 would cost under 20,000 Credits, about **4 days** of steady income. That is too cheap at the top of Phase 1, given that the sink must last until Phase 2 arrives.
- **[Observation]** Pricing the other way, so that Phase 1 alone carries the 45,000 sink, would put Clearing tier 3 at about 25,000. That is about **5 days** of income for a single purchase, which is too steep for a fresh Rifter's first visible progress.
- **[Suggestion]** Split the job:
  - **Phase 1** carries about **30,000 Credits and 570 components**, spread so the first purchase lands in session 1 or 2.
  - **Phase 2 and 3** (wings, the decor grid and decor, pads, helpers) carry the long tail, toward the template's 45,000 and beyond.
  - Keep generators' caps exactly as section 5 says, so no new faucet is added.

### Suggested Phase 1 costs **[Suggestion]**

| Purchase | Credits | Components | About how long at steady income | Compared with |
|---|---|---|---|---|
| Pocket Clearing tier 1 | free (the starting state) | - | - | template tier 1 (about 2,000) |
| Stash station | 1,500 | 30 | first session | vault step 1 (1,500) |
| Craft station | 3,000 | 60 | day 1 to 2 | template tier 2 |
| Clearing tier 2 | 6,000 | 120 | about day 3 | template tier 3 |
| Trophy pedestal 1 / 2 / 3 / 4 / 5 / 6 | 500 / 750 / 1,000 / 1,500 / 2,000 / 2,500 | 10 each | spread over weeks | decor (section 8) |
| Clearing tier 3 | 12,000 | 300 | about day 7 to 10 | template tier 4 to 5 |
| **Total** | **about 30,750** | **about 570** | | about 68 % of the template's 45,000 |

- **Why these shapes:**
  - The first two purchases cost less than a day, so a new Rifter sees their Realm change on day 1.
  - Clearing tier 3 needs a week, so there is a mid-term goal before Phase 2.
  - Pedestals are cheap and each one has a visible payoff (a trophy on show), and they rise slowly so they stay a long-tail sink.
- **[Suggestion]** Gate **Clearing tier 3** on one D174 skill (for example Smithing 15, the Uncommon threshold) or on one cleared Realm questline. Then it can't be bought with Credits alone in the first two days by a heavy grinder.
- **[Suggestion]** Run `economy_sim` with these numbers (OT-189 already asks for a sink share). Target: Phase 1 brings the total sink share from about 5 % to about **12 to 15 %** for steady players over 30 days. Phase 2 should reach the B6 target of 25 %.
- **[Assumption]** Component income stays at about 10 per raid. If Phase 3's outdoor pads add gathering, component prices for Phase 2 and 3 should be re-run first.

## 2. Phase 1 to 3 pacing alongside Realms, skills and factions

- **[Observation]** D179 rolls out in three phases, and three other progressions run in parallel:
  - **Realms:** each unlocked Realm opens its biome theme for the pocket, anchor and rooms (D163, D166).
  - **Skills:** D174, cap 50; rarity thresholds at 1 / 15 / 35 / 60 / 85.
  - **Faction ranks:** slow, and cosmetic for bases (section 11).
- **[Suggestion]** Target milestones for a steady player:

  | Day | Personal Realm | Alongside |
  |---|---|---|
  | 1 | Stash station; first theme (from the class genre) | first Realm cleared |
  | 2 to 3 | Craft station; first pedestal | Smithing / Alchemy reach about 10 |
  | 3 to 5 | Clearing tier 2 | second Realm theme unlocked |
  | 7 to 10 | Clearing tier 3 (gated as in section 1) | Smithing 15 (Uncommon) |
  | 10 to 30 | pedestals 3 to 6, theme recolours | faction rank 2 to 3 frames and banners |
  | Phase 2 | wings (one at a time, each about 8,000 to 15,000), decor | Rare at 35 |
  | Phase 3 | pads and helpers | Epic at 60, the long tail |

- **[Suggestion]** Each **wing** (Phase 2) should cost more than the one before (for example 8,000, 12,000, 18,000) and be capped per Clearing tier: 1 wing at tier 1, 2 at tier 2, 3 at tier 3. Wings can't then outrun the Clearing.
- **[Suggestion]** **NPC helpers** (Phase 3) should save **time, not Credits**. For example, an Herb Tender harvests pads while you raid, still under the daily caps in section 5. Helpers never produce Credits.
- **[Observation]** Theme recolours ("free or cosmetic-only unless the docs give a cost", per OT-189) are a good free choice. Keep **colour changes free**; switching **theme** could cost a small 250 Credits so that it feels like a decision.

## 3. Compact DataStore payload safety

### `ex_plot_state` (replicated, 1 KB or less) **[Observed]**

- `PlotState.MaxBytes = 1024`, and `decode` refuses longer text.
- Ids are 1 to 24 characters of `[%w_]`; pedestals are clamped 0 to 6; featured trophies are deduplicated and at most 2; tiers are clamped.
- `PlotState.maximal()` builds the worst case and a spec checks that it fits.
- **[Observation]** The attribute is safe for Phase 1. Phase 2 fields (wings, privacy) must be added **inside the same 1 KB cap**, with `maximal()` updated and the spec re-run. Placed decor must **never** go in this attribute; only the owner's client needs it, inside the Realm.

### The profile `base` block (8 KB) **[Observed]**

- `Stash.sanitize` passes `raw.base` through untouched today (`Stash.luau`, "reserved v8 / v9 blocks pass through untouched"). Nothing checks its size or keys.
- **[Suggestion, high priority]** The listing that first writes `base` (OT-189) should also add `Stash.cleanBase`, which:
  - drops unknown keys and clamps every number;
  - checks theme and colour ids against `PlotState` (the same `[%w_]{1,24}` rule);
  - caps the encoded block at **8 KB** (it runs `JSONEncode`; if the result is over 8 KB, it trims `decorPlaced` from the end and logs a warning);
  - has a spec that round-trips the worst case.

### Phase 2 `decorPlaced` **[Suggestion]**

- **Size of one entry:** `{ "id": "<24 chars>", "gx": 12, "gz": 12, "rot": 3 }` as JSON is about **55 to 60 bytes** at worst.
  - 100 entries would be about 6 KB, which leaves too little of the 8 KB for everything else.
- **Suggested caps per Clearing tier:** **40 / 60 / 80 entries**, about 4.8 KB at worst, leaving about 3 KB for stations, wings, pedestals and Phase 3.
- **[Suggestion]** Store each entry as one short string, `"id:gx:gz:rot"` (about 32 bytes worst case), which halves the size and keeps the DataStore keys unchanged. Then 80 entries is about 2.6 KB.
- **Validation in `cleanBase`:**
  - drop unknown decor ids (not in the catalog);
  - drop entries whose `gx` or `gz` is outside the grid **of the current tier**;
  - drop `rot` outside 0 to 3;
  - drop a second entry on the same cell;
  - drop entries over the tier's cap.
- **Downgrade path:** if a Rifter loses a tier (none planned, but a future refund or prestige could do it), sanitizing must keep owned decor in a decor box (as `base_plots.md` section 10 does) and never delete it. Only placement is dropped.

### Growth across phases **[Suggestion]**

| Field | Phase | Worst-case bytes (suggested) |
|---|---|---|
| theme, colour, tier, stations, pedestals, featured | 1 | about 250 |
| `decorPlaced` (80 short strings) | 2 | about 2,600 |
| wings (3 × id and skin) | 2 | about 200 |
| privacy, mirror settings | 2 | about 40 |
| pads (6 × crop or pen id and timers) | 3 | about 400 |
| helpers (3 × id, level and timer) | 3 | about 200 |
| **Total** | | **about 3.7 KB of 8 KB** |

- **[Suggestion]** Add a spec that encodes this worst case and asserts it is under **6 KB**, leaving 2 KB headroom for later phases.

## 4. Faction prestige, with no power creep

- **[Observed]** Faction ranks feed bases **cosmetically**:
  - `base_plots.md` section 11: "faction ranks unlock that genre's decor";
  - D179 section 13.5: "signature Rift frames, banners and room skins, prestige and cosmetic only";
  - faction CP rules are unchanged, and a template grants no CP.
- **[Observation]** That is well fenced. The risk is in **personal stations**:
  - D179 allows "higher-tier recipes or modest efficiency perks";
  - D174 makes the Hub Blacksmith the single station for Weapon, Armor and Relic work.
- **[Suggestion]** Write these rules into `base_plots.md` section 13.5 (owner approval needed):
  - **Personal Craft** makes only **consumables and Alchemy** (bandages, tonics, D171 resource tonics). **Weapon, Armor and Relic** crafting, salvaging and upgrading stay at the **Hub Blacksmith** until the Base Forge is designed, and the Base Forge never exceeds the Blacksmith's rarity ceiling.
  - **No recipe exists only at home.** Every personal recipe can also be made in the Hub.
  - **Efficiency perks are capped in total:**
    - at most one extra craft-queue slot from personal stations (section 7 already allows a second slot after an upgrade);
    - at most **10 % less crafting time**;
    - never more yield, rarity, quality or Credits.
  - **Stash station** gives remote access to the stash inside the Realm, **not** more capacity. Capacity stays on the vault tiers in section 6, which keeps them a sink.
- **[Observation]** Trophy pedestals and featured trophies are pure show (stored ids, no stats). Keep them that way: a trophy never gives a buff.
- **[Observed]** The prestige shop in section 10 already rules out combat, stats and Credit caps. Any Personal Realm prestige perk should come under the same rule.

## 5. Edge cases and exploits

Each row gives the scenario, the safe behaviour and a suggested fix. All moves into and out of a Realm go through **one validated server move** (see OT-303 finding 2), because the hub anti-cheat undoes client-only moves.

| # | Scenario | Expected safe behaviour | Suggested fix |
|---|---|---|---|
| E1 | The owner switches to **Private** while visitors are inside | Visitors get a 5 s notice ("<owner> closed their Realm"), then return to the **owner's Rift Anchor** with a server move. No items or progress are lost. | On a privacy change, the server lists visitors who no longer qualify and moves them after 5 s with anti-cheat grace. |
| E2 | Switching to **Party** with a non-party visitor inside | Same as E1 for non-party visitors; party members stay. | The same check, applied to party membership. |
| E3 | A visitor **leaves the owner's party** mid-visit (kicked, or leaves) in Party mode | Returned to the anchor as in E1. | Re-run the check on every `PartyQueue` change event (leave, kick, dissolve). |
| E4 | The **owner leaves the server** (or disconnects) | All visitors return to the **plaza spawn** (the anchor goes dormant when the slot clears). | Hook `PlayerRemoving` for the owner: move visitors first, then clear `ex_plot_state`. |
| E5 | The owner **rejoins** quickly | They may get another slot; old visitors are not pulled back. | None needed; the slot comes from `PlotService`. |
| E6 | **Privacy flip-flopping** (Open, Private, Open) to grief visitors | Limited by a cooldown. | Rate-limit privacy changes (one every 10 s); an E1 eviction is not undone by switching back within that window. |
| E7 | A visitor **enters at the same moment** as Private is set | The server decides by its own order: if the change is first, the entry is refused. | Check privacy inside the move request, not on the client. |
| E8 | A visitor **interacts with the owner's stations** (Stash, Craft, pedestals) | Refused: they see the stations but can't use them. | Every `BaseAction` checks that the player owns the Realm they stand in. |
| E9 | **Two Realms overlap** in world space (pockets placed far away) | Never; each slot has its own fixed pocket position. | Pocket position = a function of the slot index (for example `y = 2,000 + slot × 400`), checked by a spec for spacing. |
| E10 | A character **stands on nothing** at the pocket (client-only floor) | The hover check would flag them. | A server-side invisible floor for each **occupied** pocket, or anchor the character's root while inside. |
| M1 | A **non-party visitor** in an Open Realm uses the **Squad Delve Mirror** | Opens the panel read-only: they can see the queue but not ready or launch for the owner's party. | The Mirror calls `PartyQueue.open(player)`; all actions keep the existing leader and member checks. |
| M2 | A **party member who isn't the leader** uses the Mirror in someone else's Realm | Same rights as at the Central Rift: Ready and Leave yes; mode, map and Launch Now only for the leader. | No new rules; the Mirror is a second door to the same panel. |
| M3 | **Queue abuse:** spamming Ready or Leave from the Mirror | Same rate limit as the portal (0.15 s and a flood flag in `PartyQueue`). | Use the same `PartyQueue.onRequest`; never a second remote. |
| M4 | **Launch from a Realm:** players are at pocket coordinates when the teleport fires | The teleport works from anywhere; no change needed. If the teleport fails, they stay where they are. | `Teleport.toMap` already cancels on failure (OT-237). Make sure the raid return puts them at the plaza spawn, not the pocket. |
| M5 | **Mirror without the plaza:** a whole party launches from home every time | Allowed, but the plaza stays where queues show (D179 guardrail). | See OT-303 section 6: the queue billboard at the Central Rift, and rewards claimed in the plaza. |

## Prioritized recommendations

| # | Recommendation | Touches | Kind |
|---|---|---|---|
| 1 | Add `Stash.cleanBase` (key allowlist, clamps, an 8 KB cap with a decor trim) in the same PR that first writes `base` (OT-189) | D179, `base_plots.md` sections 9 and 13.4 | Safety (required) |
| 2 | Adopt Phase 1 costs of about 30,000 Credits and about 570 components with a day-1 first purchase (table in section 1); run `economy_sim` for the sink share | D179, `base_plots.md` section 4, B6 | Balance (owner approval) |
| 3 | Personal Craft is limited to consumables and Alchemy; weapons, armor and relics stay at the Hub Blacksmith; no home-only recipe; efficiency perks capped at one queue slot and 10 % time | D174, D179 | Design guardrail |
| 4 | One validated server move for every Realm entry, exit, eviction and visit, plus an invisible floor for each occupied pocket | D179, hub D3, OT-303 | Safety (required for Phase 1) |
| 5 | Edge-case rules E1 to E10 and M1 to M5, written into `base_plots.md` section 13 before Phase 2 | D179 Phase 2 | Spec |
| 6 | `decorPlaced` capped at 40 / 60 / 80 per tier and stored as short strings, sanitized against the tier's grid | `base_plots.md` section 13.4 | Data |
| 7 | Gate Clearing tier 3 on one skill or questline milestone, as well as Credits | D174, D179 | Pacing |
| 8 | Wings cost more each and are capped per Clearing tier (1 / 2 / 3) | D179 Phase 2 | Pacing |
| 9 | Helpers save time, never make Credits, and stay under the daily caps in section 5 | D179 Phase 3 | Guardrail |
| 10 | A worst-case size spec for the `base` block (under 6 KB) that each phase updates | `base_plots.md` section 9 | Test |

No Robux anywhere; faction progression stays slow and cosmetic; internal ids, attributes and DataStore keys stay unchanged. Player-facing names in this memo are Rifters, Realms and Credits.
