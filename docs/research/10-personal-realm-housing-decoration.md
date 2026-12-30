# 10 — Personal Realm, housing and decoration: stations, expansions, decor and trophies

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](../../games/extract/docs/DECISIONS.md). Building waits for signed-off specs.
>
> - **D289 Level cap 100 with prestige.** The character level cap **rises from 50 to 100 with the prestige update**, so the D203 gates at 70 and 100 can be reached. From that update this supersedes D60's tier-stepped cap; until then D60 holds. *Design note:* region tiers 8 to 11 still have no maps, so the progression and prestige specs must show how levels 51 to 100 are earned and paced.
> - **D290 Prestige resets all Realm upgrades.** Prestige resets **all Personal Realm upgrades, the Craft and Stash stations included**, and **refunds half their cost**. Higher recipes (D197) and storage upgrades (D231) wait until those stations are rebuilt. *Lead interpretation, pending owner change:* items stored in the Stash are **never lost**; while the Stash is unbuilt they are **withdraw-only** until it is rebuilt. Decorations and themes still stay (D203). *Design note:* the prestige spec must handle beginner protection (D190), the class-change price (D103), stat points and level-gated passive slots (D175) explicitly, say whether skills, trees and region unlocks survive, and define how the half refund is counted and rounded.
> - **D298 Hub crafting services.** *Lead interpretation, pending owner change:* which recipes are **"tier 1" is defined in the crafting spec**. **Salvage and repair stay at the hub.** The crafting spec also settles where Alchemy, level upgrades and quality enhancement happen; until then they stay where they are today.

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D197 Hub crafting is for beginners.** Hub crafting is limited to **beginner / tier 1 recipes**. Higher recipes need the **Personal Realm Craft station**. This replaces the card answer (hub recipes plus small perks later) and narrows D61 and D174's Hub Blacksmith as the station for all gear crafting. Which recipes count as tier 1 is set in the crafting spec. *(2026-12-29: see D298.)*
> - **D201 Resource generators only.** Of the old base generators, keep **capped resource generators only**. Credit generators are dropped. The cap and placement are set in the Personal Realm spec.
> - **D202 Class change resets the theme only.** A class change resets **only the Personal Realm theme**. Replaces the full base reset and 50% refund in D43 and D103; the rest of those rules stays.
> - **D203 One general prestige.** **One general prestige**, tied to the character, replaces Realm (base) prestige and its base tier 5 plus level 20 rule. Prestiges 1 to 5 open at character levels **15, 35, 50, 70 and 100**. Prestige **resets character level and Personal Realm upgrades**. *Lead interpretation, pending owner change:* decorations and themes stay. *Design note:* the live level cap is 50 under D60, so the level 70 and 100 gates wait until that cap rises; see the open items in research 24. *(2026-12-29: see D289.)* *(2026-12-29: see D290.)*
> - **D204 Prestige bonuses.** Each of the first five prestiges offers a **choice of bonuses that stack**. After the fifth, a player may prestige again **any time after level 15** to **swap one earlier bonus**, with no further stacking. Bonuses may raise **XP, skill XP, material yield and Credits**, plus **small combat stats capped at a few percent in total**. Bonuses **never** give FP. *Design note:* small combat bonuses count inside the combined caps (D232) unless the owner says otherwise; exact values come from the spec and simulation.
> - **D205 Theme unlocks.** A Personal Realm theme unlocks **after the player's first extraction in that Realm**. Defines D179's theme unlock.
> - **D206 Free theme switching.** Switching among unlocked themes is **free**.
> - **D250 Phase 2 wing prices.** Phase 2 Personal Realm wings cost **8,000 / 12,000 / 18,000 Credits**, plus matching materials (D183).

**Target file:** `docs/research/10-personal-realm-housing-decoration.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `0926c82`, Game Bible rev 49, the open Personal Realm progression change at `56576e3`, and reports 01–09 of this research pass. This report responds to sys_owner's request for a full research pass. New features remain on hold until the pass ends and sys_owner signs off. All new numbers and names below are proposals.

## Summary

- Keep D179's three phases and the approved Phase 1 prices: **30,750 Credits** in total, with the Stash station bought by the player.
- Drop the old Credit generators and fixed class templates. Keep storage upgrades separate, and defer optional prestige until its threshold fits the new Realm.
- Keep the D43 class-change reset unless sys_owner changes that decision, and explain it clearly before a player confirms.
- Unlock themes by available Realms, not by plot slot. Use free visual switching between unlocked themes.
- Ship **12 craftable decorations and 6 earned trophies or keepsakes**, all cosmetic. Charge only materials visible in each build.
- Decorate on the D179 4-stud grid, with no more than **600 client parts** inside one Personal Realm on any device (proposed).

## 1. What ships today versus what the docs say

| Area | Ships today | Docs and decisions |
| --- | --- | --- |
| Entrance | `PlotRenderer.luau` draws client-only Rift Anchors and dioramas. A frame and diorama together use **32 to 48 parts** in the five base themes; all 14 pads at their largest measured **672** | D179 and D180: about 20–30 primitives for the diorama, client-only; client plot view caps of 900 on phones and 1,200 on Xbox and PC |
| Interior | `PersonalRealmClient.luau` lets only the owner enter. `PersonalRealmTemplates.luau` builds clearings **48, 64 and 80** studs wide. Offline counts are **29, 33 and 37** parts when empty and **50, 54 and 58** with both stations, six pedestals and the two trophies the template can currently display | D179 Phase 1: expandable clearing, modular cabin, Stash, Craft and Trophy Pedestals. Bible 3.14 still opens with the tycoon base |
| Buying | Main has only salvage on `BaseAction`. The open progression change adds purchases, all charged in Scrap Metal, and lets a new owner get the slot's fixture theme | sys_owner, 2026-12-29: Phase 1 totals 30,750 Credits; costs match materials |
| Themes | Seven theme IDs map to five Realms. The open change allows any theme for free | D179: unlocking a Realm unlocks its theme. D40's class template is older |
| Decor and trophies | No placement grid or trophy awards found. Trophy display in the interior renders only the featured list, which holds at most two | `PlotState` allows six pedestals; D179 adds the grid in Phase 2 |
| Saved data | `Stash.sanitize` copies `raw.base` through unchanged | `base_plots.md`: sanitize the block and keep it under 8 KB |

## 2. Reference comparison — verified facts

| Game | Verified fact | Use for Rifters (opinion) |
| --- | --- | --- |
| Animal Crossing: New Horizons | Players first move furniture by carrying it; after upgrading from the tent they get a cursor tool that moves and rotates items. [1] | Start Phase 1 with fixed stations, then add a cursor grid |
| Disney Dreamlight Valley | Furniture mode can group several pieces into a preset and place them together. Indoor and outdoor items are restricted to matching spaces. [2] | Label items indoor, outdoor or both; save presets only later |
| Warframe | Orbiter and dojo decoration has a basic mode with fewer options and an advanced mode. The Orbiter connects to a smaller craft that takes players into missions. [3, 4] | Keep one simple placement mode; the Squad Delve Mirror can link home to raids |
| Fallout 76 | Placement previews show allowed and blocked ground. Removed objects can be stored and placed again without paying for the materials. [5] | Show a placement preview; store removed decor for free |
| Final Fantasy XIV | Apartments limit indoor furniture, and interiors allow wallpaper, flooring and lighting changes. Some player homes are demolished after long owner absence. [6] | Use themes as finishes; never remove a Personal Realm for absence |
| Welcome to Bloxburg | A December 2026 update fixed mobile objects shifting when rotated and added a touch marker showing where an object will go, including behind walls. [7] | Keep the selected cell fixed during rotation and show a ground marker |
| Adopt Me! | Players can store furniture and retrieve it, and Edit Mode has undo. Furniture is capped at 4,000 pieces to reduce lag. [8] | Add storage and undo; use a much smaller cap suited to Rifters |

## 3. Legacy reconciliation — proposal

| Legacy feature | Action | Reason and transition |
| --- | --- | --- |
| Outdoor cabins, 30-piece tycoon build pads, old 45,000-Credit template | **Drop** | D179 replaces the outdoor plot. Keep the isle, 14 slots, assignment and internal IDs |
| Class-fixed templates and advanced templates | **Drop** as templates | Themes follow Realms under D179. Reuse favorite looks later as cosmetic skins only |
| Credit generators | **Drop** | D179 does not include them. They would require changing freelance-job Credit payouts. Keep freelance rewards as they are |
| Resource generators | **Drop** as generators | Raids should remain the main source of materials. Phase 3 patches may supply small, bounded amounts after simulation |
| Stash and equipment storage | **Keep, changed** | Use report 07's separate general, material and equipment storage at 1,500 / 4,000 / 9,000 / 16,000 Credits. Sell upgrades at the hub as well as at the personal Stash. Use matching materials for visible upgrades. Keep overflow permanently; remove the 72-hour automatic sale |
| Personal Stash station | **Keep** | Players buy it for 1,500 Credits. It opens the same inventory as the free hub stash and adds no capacity by itself |
| Class change | **Keep D43 and D103** | Once every 30 days, for 500 × level Credits up to 25,000; first change free within 7 days. The base fully resets and refunds 50% of Credits and components spent. Show the exact reset and refund before confirmation |
| Prestige | **Defer** | The old threshold is base tier 5 and level 20, and Personal Realms have only three clearing tiers. Keep it optional and available only after sys_owner maps that threshold. Report 08's existing threshold remains until then |
| Loadout bench | **Keep, changed** | Character Menu saves loadouts. A class milestone can unlock a loadout stand, as D179 allows |
| Faction, trophy and decor rewards | **Keep, changed** | Cosmetic only; no FP for building; faction progression stays slow |
| Free 7-day template swap | **Keep retired** | D43 already replaced it |

For a class-change reset, the free tier 1 clearing remains. Stash contents and storage upgrades stay, consistent with `classes.md`. Keep permanent boss trophies, class keepsakes, faction unlocks and Realm themes as unlocked collection entries. Purchased decor is included in the reset and refund at 50%. Round fractional material refunds down per material and record the actual amounts paid, so a refund cannot exceed what the player spent. Reset the active theme only if it is no longer available; otherwise retain it as a cosmetic choice. The confirmation screen must state all of this.

**Clearly marked option for sys_owner:** stop resetting the Personal Realm on a class change. Under D179 the home no longer depends on class, so losing a decorated home makes changing class much less attractive. This would require changing D43 and D103 and is not the default recommendation.

## 4. Phases and stations — proposal

### Phase 1

Every player receives a free tier 1 clearing, basic cabin, Rift Anchor and return rift. Keep the free hub stash and hub crafting available.

| Purchase | Credits, unchanged | Materials from report 06 | Function |
| --- | ---: | --- | --- |
| Pocket Clearing tier 1 | Free | None | Starting island, 48 × 48 studs |
| Stash station | 1,500 | 8 Lumber + 2 Scrap Metal | Access the shared stash, sort items and prepare loadouts. No extra capacity |
| Craft station | 3,000 | 12 Lumber + 4 Scrap Metal + 2 Mechanical Parts | The tied crafting station required by D61. Makes consumables, basic Alchemy and, in Phase 2, decorations |
| Pocket Clearing tier 2 | 6,000 | 14 Lumber + 10 Stone | 64 × 64 island and a wider cabin |
| Pocket Clearing tier 3 | 12,000 | 27 Lumber + 18 Stone | 80 × 80 island and a wider cabin. Do not add a skill or quest gate before sign-off |
| Trophy Pedestals, six | 500 / 750 / 1,000 / 1,500 / 2,000 / 2,500 | Each 4 Stone + 1 Precious Metal | Display earned trophies. Choose up to two earned trophies for the exterior diorama |
| **Total** | **30,750** | **127 units** | |

Weapon, armor and Relic work stays at the hub Blacksmith (D174). Every personal recipe must also be available at the hub. Major vendors, faction turn-ins and social matchmaking stay in Hub Plaza.

### Phase 2

Add the decor grid, wings, visit privacy and the Squad Delve Mirror together.

| Item | Proposed Credits | Proposed materials and visible construction | Function |
| --- | ---: | --- | --- |
| Alchemist's Room, first wing | 8,000 | 20 Lumber + 8 Stone: wooden room on a slate floor | Makes heals, wards and Resource tonics from the hub Alchemy list |
| Gallery Room, second wing | 12,000 | 18 Lumber + 8 Stone + 2 Glass: wooden room, stone floor, glass windows | Extra decorative space; counts toward the same total decor limit |
| Base Forge, third wing | 18,000 | 16 Stone + 10 Scrap Metal + 2 Mechanical Parts | Same gear recipes as the hub Blacksmith, including its rarity ceiling |
| Squad Delve Mirror | Included free with Phase 2 | None; server-granted glass mirror in a stone frame | Opens the existing Ready-Up panel with the same party permissions |

Buy wings in this order and allow at most one per clearing tier, so the third requires clearing tier 3. Each wing can take the skin of any unlocked Realm. Keep the visible construction materials the same in every skin and change only colors and small accents, so each wing has one matching recipe. Later skin changes are free.

Allow a later optional Craft upgrade that adds one queue slot or reduces crafting time by at most 10%, never more. Do not unlock recipes only at home. Until that upgrade is tested, ship no station efficiency perks.

Visitors can look but cannot use stations, edit decor or take items. Detailed visiting rules belong to report 15.

### Phase 3

| Item | Proposed Credits | Proposed materials | Function |
| --- | ---: | --- | --- |
| Wooden planter patch, up to 3 | 2,000 each | 6 Lumber | Grow plants for a small Foraging and Alchemy activity. Revisit adding Herbs here, as report 06 deferred them |
| Stone water planter, up to 1 | 2,500 | 6 Stone | Water garden decoration and growing patch; water only |
| Fenced pet yard | 4,000 | 12 Lumber | Display earned pets. A selected pet can appear in the exterior diorama |
| Helper bench | 5,000 | 10 Lumber + 2 Scrap Metal + 2 Mechanical Parts | Home for one cosmetic non-combat helper |

Start Phase 3 with cosmetic growth only. If production is added later, give each patch at most **1 material per successful extraction**, with a combined cap of **6 per day**, replacing rather than adding to existing material income. Run the economy simulation first. Helpers collect or tidy; they never create Credits or FP.

## 5. Themes — proposal

| Realm | Existing theme IDs | Unlock |
| --- | --- | --- |
| Lantern's Rest | `horror` | Default for every new player once the Realm is available |
| Rust Lands | `western`, `postapoc` | When Rust Lands is released and available to the player |
| Sundered Realm | `fantasy` | When that Realm is released and available |
| Wacky World | `cartoon` | When that Realm is released and available |
| Neon Spire | `scifi`, `cyberpunk` | When that Realm is released and available |

Keep all internal IDs. Show current Realm names instead of the older names stored in `PlotState.RealmName`.

1. A Realm with two variants unlocks both. Both variants share the same function.
2. Following D179, unlock the theme as soon as the Realm itself is unlocked. Do not require a further quest or extraction. For a held Realm, do not grant the theme.
3. Save the starting theme on first assignment. If Lantern's Rest is ever unavailable, start with another available Realm theme.
4. Switching unlocked themes and choosing a preset color are free and visual only. Prices stay fixed to one construction recipe per item, following report 06. Keep the cabin visibly wooden with a stone roof and foundation in every theme, changing colors and small accents.
5. The server derives unlocks from the player's progress and the release state. Reject a locked theme even if the client requests it.
6. Saved themes that are not unlocked: switch the displayed theme to an available one and tell the player. Do not remove any purchases.
7. Previewing a theme or color is local until the player presses Apply. Applying an island theme changes the island, its exterior anchor and rooms that have no separate wing skin.

## 6. Starter decor and trophy catalog — proposal

Decor arrives in Phase 2. Small, medium and large pieces use report 07's prices of **250 / 750 / 1,500 Credits** and report 06's **3 / 6 / 12** material units. Bound booster Cloth may be used for the Cloth recipes. All pieces are bound.

| Piece | Made of | Material cost | Credits | Favorable source | Size and parts limit |
| --- | --- | --- | ---: | --- | --- |
| Trail bench | Wood | 6 Lumber | 750 | Slasher Town, Forest Cabin | 2 × 1 cells; 4 parts |
| Patchwork floor mat | Cloth | 3 Cloth | 250 | Slasher Town | 1 × 1; 2 |
| Paper map frame | Wood, paper, glass | 1 Lumber + 1 Paper + 1 Glass | 250 | Slasher Town | 1 × 1; 3 |
| Iron-cage lantern | Metal and glass | 3 Scrap Metal + 3 Glass | 750 | Scrap Metal in both Rust Lands regions; Glass in every region | 1 × 1; 4 |
| Leather reading chair | Leather and wood | 7 Leather + 5 Lumber | 1,500 | Forest Cabin, Dust Creek | 2 × 2; 6 |
| Round stone table | Stone | 12 Stone | 1,500 | Forest Cabin, Dust Creek | 2 × 2; 4 |
| Low stone border | Stone | 3 Stone | 250 | Forest Cabin, Dust Creek | 1 × 1; 2 |
| Clockwork ornament | Mechanical parts | 2 Mechanical Parts + 1 Scrap Metal | 250 | Rust Junction | 1 × 1; 4 |
| Soft star cushion | Cloth | 3 Cloth | 250 | Slasher Town | 1 × 1; 3 |
| Brass model rail | Precious Metal | 2 Precious Metal + 1 Prospector's Brass | 250 | Dust Creek; requires Rust Lands | 1 × 1; 4 |
| Dim lantern sculpture | Glass and metal with dark glowing inlay | 3 Glass + 2 Scrap Metal + 1 Lantern Ash | 750 | Lantern's Rest | 1 × 1; 4 |
| Neon display panel | Electronics, glass and plastic | 4 Electronics + 4 Glass + 4 Plastic | 1,500 | Rust Junction; held for Neon Spire | 2 × 1; 4 |

Hold the Neon display panel until Neon Spire ships. The other purchased pieces can be crafted from materials available in the released regions, with the fixed hub exchange from report 06 as a fallback. Region floors mean every region still gives some common materials.

| Earned display | Proposed source | Appearance | Cost to display |
| --- | --- | --- | --- |
| Pale mask replica | Final defeat of the Masked Slasher, then extract | White stone mask, peaceful display object | Free |
| Twisted branch carving | Final defeat of Thornmother, then extract | Wooden twisted branch | Free |
| Rusted trap replica | Final defeat of the Trapper, then extract | Closed metal trap, no blood | Free |
| Wayfinder's compass | Complete any Rift Challenge and extract; first completion only | Precious-metal compass | Free |
| Faction banner | Rank 3, 100 FP, as in report 09 | Cloth banner | FP only |
| Class keepsake | Class milestone, proposed character level 10 | Small stone figurine with the class emblem | Free |

Grant each trophy once, as a permanent bound unlock. Duplicate awards give no extra power and need no inventory entry. Trophies give no stats, and boss trophies never gate Personal Realm progression. Display up to six trophies inside, one per pedestal, and choose up to two for the outside. Use preset pictures only: no custom text, uploaded images or player trading.

Base upgrades, decor and prestige stay earned. Do not sell any of these for Robux.

## 7. Placement UX and limits — proposal

### Controls

Open a **Decorate** view through the existing Personal Realm or Character Menu. Use an angled, steady overhead camera.

| Action | Touch | Xbox |
| --- | --- | --- |
| Choose an item | Tap a catalog icon with a short name | Move through the catalog with the D-pad; A selects |
| Choose position | Tap a cell; drag only if the finger started on the preview | Left stick or D-pad moves one cell; hold to repeat |
| Rotate | Tap **Rotate**; 90 degrees | Y rotates 90 degrees |
| Place | Tap **Place** | A places |
| Move or store | Tap a placed item, then **Move** or **Store** | Select the item, A picks it up; X stores the held item |
| Catalog pages and areas | Tap tabs | LB / RB |
| Undo | Tap **Undo** | Dedicated on-screen Undo button reachable from the toolbar |
| Cancel or leave | Tap **Cancel** or **Done** | B cancels the held item; B again exits |

Use large buttons of at least 44 px, keep controls inside the TV safe area, and register these bindings in `Controls.luau`. Show a thick outlined footprint plus the words **Can place** or a reason such as **Blocks the return rift**; never rely only on color. Rotation keeps the anchor cell stable.

Reserve a clear path at least one cell wide between the arrival point, stations and return rift, and block cells occupied by stations, walls and pedestals. Expand the island outward without moving existing cells. When the cabin expands into decorated cells, return affected decor to storage and tell the player before purchase.

### Limits — proposed

| Clearing tier | Grid | Placed decor |
| --- | --- | ---: |
| 1 | 12 × 12 cells | 20 |
| 2 | 16 × 16 cells | 30 |
| 3 | 20 × 20 cells, plus wings | 40 |

- Interior client budget: **600 parts** on phone, Xbox and PC. Reserve 100 for the island, cabin, stations and trophies; 180 for wings and Phase 3 pads and helpers; **300 for decor**; and 20 for the preview.
- Decor limits: at most 6 parts per piece. The parts meter counts every part; reject placement when either the item count or the part budget is full.
- No dynamic lights or particle emitters on decor. Use opaque Neon for glow. Anchor all parts, disable shadows and touch events, and disable collision for rugs so players do not trip over them.
- While inside, remove or hide the exterior anchors on that client and rebuild them on return.
- Keep exterior anchors client-only under D180. Do not add server parts to the decor budget. The server still needs a solid floor for each occupied pocket; count those floors against the hub budget before enabling entry.
- Before Phase 1 ships, replace client-only entry and return with one server-validated move. The current client moves the character itself to a pocket 4,096 studs up.

### Saving

Keep D179's `{id, gx, gz, rot}` entries. Add a wing or area index only if wings do not share the island coordinates. Forty maximum-size entries measured **2,321 bytes** as JSON offline.

| Saved part | Proposed maximum |
| --- | ---: |
| Placed decor | 2.5 KB |
| Owned decor counts, trophies, wings and unlocks | 2 KB |
| Rest of the base block, including paid-cost ledger | 1.5 KB |
| Whole base block | 6 KB target, 8 KB hard limit |

Store owned decor as counts by catalog ID. Limit ownership to a proposed **5 copies per craftable piece**. Validate and reject a purchase or placement before taking anything if it would exceed a limit. Move retired or unknown items into a preserved storage list rather than silently deleting them, contrary to the older instruction to drop unknown IDs. Save a layout when the player confirms an edit or leaves decor mode, and on disconnect. Undo can restore the last **10** placement edits (proposed) during that session; it does not reverse purchases.

Use the existing `BaseAction` remote. The server checks ownership, location, integers, bounds, overlap, reserved cells and limits. Keep decor out of the 1 KB exterior attribute, whose current maximum is **76 bytes**.

## 8. Conflicts found

1. Bible 3.14 and `base_plots.md` sections 1–12 retain the tycoon base, generators and class templates, while D179 replaces the plot and the introduction to `base_plots.md` says the older economy rules still apply.
2. D43 and D103 reset the whole base on a class change, although D179 ties the Personal Realm theme to unlocked Realms rather than class.
3. Prestige requires base tier 5, but Personal Realm clearings have only three tiers.
4. The open Personal Realm progression change assigns new owners a theme from their plot slot and allows every theme for free; D179 ties themes to unlocked Realms. D179 cites D163 and D166 for Realm unlocking, but neither decision defines that unlock.
5. `PlotState.RealmName` uses older names such as Hollow Lane and Rustline instead of the current Realm names.
6. The interior template displays only the two featured trophies, although a player can buy six pedestals.
7. Personal Realm entry and return are moved by the client on a client-only floor; server authority requires a validated server move and a server-side floor.
8. `Stash.sanitize` does not check the base block. The planned sanitizer drops unknown decor IDs, which could lose items if a catalog entry is retired.
9. The old 72-hour overflow sale conflicts with report 07 and Bible 3.11, which preserve extracted loot.
10. D179 allows personal stations to unlock higher-tier recipes, while the Personal Realm review recommends no home-only recipes and D174 makes the Blacksmith the gear station.
11. Report 06 makes theme changes free and visual only; the Personal Realm review suggests charging 250 Credits to switch themes.
12. D179's pocket scale and wings are not covered by a written interior part budget; the existing 900 and 1,200 client caps were written for the outdoor plots.

## 9. Recommendations

| Change | Timing |
| --- | --- |
| Approve the legacy table and update the older base descriptions after sign-off | First |
| Enforce Realm-based theme unlocks and matching material costs before the progression change ships | First |
| Add server-validated entry, return and floors, and sanitize the base block | First |
| Show all purchased pedestal trophies and record amounts paid for class-change refunds | First |
| Add the 12 decorations, six earned displays and grid controls | Phase 2 |
| Add wings, privacy and the Squad Delve Mirror | Phase 2 |
| Add planters, pet yard and helpers | Phase 3 |
| Bring back prestige after its threshold is remapped | Later |
| Consider grouped decoration presets or station efficiency perks | Later |

## 10. Open questions for the owner

1. **Generators:** A. Drop Credit and resource generators and keep freelance rewards (recommended). B. Keep only capped resource generators. C. Keep both capped generator types. D. Turn generators into cosmetic decorations.
2. **Class change, which would change D43 and D103 in options B–D:** A. Keep the full reset and 50% refund, with a clear confirmation (recommended under current decisions). B. Keep the entire Personal Realm unchanged. C. Reset the theme only. D. Let the player choose whether to reset.
3. **Prestige:** A. Defer it and ask for a new Personal Realm threshold later (recommended). B. Allow it after all Phase 2 content and level 20. C. Replace it with cosmetic milestones that reset nothing. D. Remove prestige.
4. **Theme changes:** A. Free switching among unlocked Realm themes (recommended). B. Free colors, 250 Credits per theme switch. C. Unlock each theme only after the first extraction there. D. Allow one free switch per day.
5. **Phase 2 wings:** A. Three wings at 8,000 / 12,000 / 18,000 Credits (recommended). B. All wings at 8,000. C. Only cosmetic wings in Phase 2. D. Delay wings until after decoration playtests.

## Sources

1. How to move and rotate furniture in Animal Crossing: New Horizons — Polygon. <https://www.polygon.com/animal-crossing-new-horizons-switch-acnh-guide/2020/3/20/21188535/furniture-move-rotate/> (checked 2026-12-29). Secondary guide.
2. Developed Decorating Walkthrough, Disney Dreamlight Valley — IGN. <https://www.ign.com/wikis/disney-dreamlight-valley/Developed_Decorating_Walkthrough> (checked 2026-12-29). Secondary guide.
3. Decoration Mode — WARFRAME Wiki contributors. <https://wiki.warframe.com/w/Decorations/Decoration_Mode> (checked 2026-12-29). Community wiki.
4. Landing Craft — WARFRAME Wiki contributors. <https://wiki.warframe.com/w/Landing_Craft> (checked 2026-12-29). Community wiki.
5. How does the C.A.M.P. work in Fallout 76? — Bethesda Support. <https://help.bethesda.net/app/answers/detail/a_id/44208/~/how-does-the-c.a.m.p.-work-in-fallout-76%25253F> (checked 2026-12-29).
6. Housing — Final Fantasy XIV Wiki contributors. <https://ffxiv.consolegameswiki.com/wiki/Housing> (checked 2026-12-29). Community wiki.
7. Update 1.47.0 — Build Mode UI — Welcome to Bloxburg. <https://heybloxburg.com/news/update-1-47-0-build-mode-ui/> (checked 2026-12-29).
8. House Decorating — Uplift Games. <https://upliftgames.zendesk.com/hc/en-us/articles/39529041000724-House-Decorating> (checked 2026-12-29).

Checks skipped: phone and Xbox playtests; in-game hub collision and frame-rate measurement; live player save data; economy simulation of the proposed Phase 2 and Phase 3 prices.
