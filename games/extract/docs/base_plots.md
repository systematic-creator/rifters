# Base plots: the player's genre base at the hub

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](DECISIONS.md). Building waits for signed-off specs.
>
> - **D289 Level cap 100 with prestige.** The character level cap **rises from 50 to 100 with the prestige update**, so the D203 gates at 70 and 100 can be reached. From that update this supersedes D60's tier-stepped cap; until then D60 holds. *Design note:* region tiers 8 to 11 still have no maps, so the progression and prestige specs must show how levels 51 to 100 are earned and paced.
> - **D290 Prestige resets all Realm upgrades.** Prestige resets **all Personal Realm upgrades, the Craft and Stash stations included**, and **refunds half their cost**. Higher recipes (D197) and storage upgrades (D231) wait until those stations are rebuilt. *Lead interpretation, pending owner change:* items stored in the Stash are **never lost**; while the Stash is unbuilt they are **withdraw-only** until it is rebuilt. Decorations and themes still stay (D203). *Design note:* the prestige spec must handle beginner protection (D190), the class-change price (D103), stat points and level-gated passive slots (D175) explicitly, say whether skills, trees and region unlocks survive, and define how the half refund is counted and rounded.
> - **D291 Squad access before parties.** Until parties ship, **every squad member needs region access**. Once parties ship, only the leader does (D215). **Party visits to a Personal Realm (D207) begin when parties ship.** Replaces the lead interpretation in D220 that applied both rules to queued squads. *Design note:* until parties ship, Realms stay Private.
> - **D298 Hub crafting services.** *Lead interpretation, pending owner change:* which recipes are **"tier 1" is defined in the crafting spec**. **Salvage and repair stay at the hub.** The crafting spec also settles where Alchemy, level upgrades and quality enhancement happen; until then they stay where they are today.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D192 Phase 1 material total.** Personal Realm Phase 1 costs **285 material units** in total, with the same supply (the regional distribution proposed in research 06). This sets the total under D183 and replaces D182's 570 Scrap Metal; D182's Credit prices stay. The split per purchase is set in the crafting spec. *Design note:* 285 is about twice the 127 units the proposed supply was sized for, so pacing will be slower or drop rates need tuning.
> - **D197 Hub crafting is for beginners.** Hub crafting is limited to **beginner / tier 1 recipes**. Higher recipes need the **Personal Realm Craft station**. This replaces the card answer (hub recipes plus small perks later) and narrows D61 and D174's Hub Blacksmith as the station for all gear crafting. Which recipes count as tier 1 is set in the crafting spec. *(2026-12-29: see D298.)*
> - **D201 Resource generators only.** Of the old base generators, keep **capped resource generators only**. Credit generators are dropped. The cap and placement are set in the Personal Realm spec.
> - **D202 Class change resets the theme only.** A class change resets **only the Personal Realm theme**. Replaces the full base reset and 50% refund in D43 and D103; the rest of those rules stays.
> - **D203 One general prestige.** **One general prestige**, tied to the character, replaces Realm (base) prestige and its base tier 5 plus level 20 rule. Prestiges 1 to 5 open at character levels **15, 35, 50, 70 and 100**. Prestige **resets character level and Personal Realm upgrades**. *Lead interpretation, pending owner change:* decorations and themes stay. *Design note:* the live level cap is 50 under D60, so the level 70 and 100 gates wait until that cap rises; see the open items in research 24. *(2026-12-29: see D289.)* *(2026-12-29: see D290.)*
> - **D204 Prestige bonuses.** Each of the first five prestiges offers a **choice of bonuses that stack**. After the fifth, a player may prestige again **any time after level 15** to **swap one earlier bonus**, with no further stacking. Bonuses may raise **XP, skill XP, material yield and Credits**, plus **small combat stats capped at a few percent in total**. Bonuses **never** give FP. *Design note:* small combat bonuses count inside the combined caps (D232) unless the owner says otherwise; exact values come from the spec and simulation.
> - **D205 Theme unlocks.** A Personal Realm theme unlocks **after the player's first extraction in that Realm**. Defines D179's theme unlock.
> - **D206 Free theme switching.** Switching among unlocked themes is **free**.
> - **D207 Default visit privacy.** By default, **party members can visit** a Personal Realm (the Party setting of D179's Phase 2 privacy). *(2026-12-29: see D291.)*
> - **D231 Storage upgrades need the home Stash.** **Storage upgrades require the Personal Realm Stash.**
> - **D249 Materials tab.** Stored materials go in a **separate materials tab**.
> - **D250 Phase 2 wing prices.** Phase 2 Personal Realm wings cost **8,000 / 12,000 / 18,000 Credits**, plus matching materials (D183).
> - **D253 Interior part limit.** The Personal Realm interior part limit is **set after phone tests**.

> Design and phasing. **No gameplay code exists yet.** The owner's direction (t77u, 2026-12-07): a personal plot at the hub for every player on the server, a tycoon-style base built in the template of the player's **class genre** (revised Dec 16, D40; first planned as a genre picked when the plot is assigned), with resource and money generation, crafting stations that use base components, an expanding stash and equipment storage with upgradable caps (to prevent over-hoarding), loadout building and themed decor. Base progress carries across servers and appears when the player joins. A **prestige** after a threshold resets the base for a new template choice and prestige points; a **no-bonus reset** allows a template swap; **advanced templates** have prerequisites.
> Read [`GAME_BIBLE.md`](../../../docs/GAME_BIBLE.md) sections 3.7 (economy), 3.8 (factions), 3.11 (stash and saving), 6 (hub), 9 (UI) and 11 (tech) first, then [`loot_layers.md`](loot_layers.md) (components) and [`progression.md`](progression.md) (levels, stats, skills).

**Owner-confirmed (2026-12-07):** hub server size **14**; prestige at **base tier 5 plus level 20**; magic in every genre, strongest in high fantasy ([`progression.md`](progression.md)).

> **Pivot (D179, Bible rev 45, owner Dec 22, 2026): Personal Realms and customizable Rift Anchors.** The outdoor frontier-cabin plot described below is replaced. Each of the **14 Homestead Isle plot pads** (OT-184) becomes a customizable **Rift Anchor** backed by a shallow recessed **diorama pocket**, and the player's base is a **Personal Realm**: a client-rendered private pocket island reached by stepping through the Rift. Plot assignment (OT-185) and the internal ids and attributes (`ex_plot_owner`, `ex_plot_state`, `HubHomestead.luau`) stay unchanged. See [section 13](#13-personal-realms-and-rift-anchors-d179-bible-rev-45). Where sections 2.1, 3, 4, 8 and 12 describe the outdoor 300-part cabin, its LOD shells or the Frontier Homestead build MVP, section 13 wins; the economy, stash caps, crafting, faction and no-Robux rules stay in force unless section 13 says otherwise.

## 1. Decisions in one place

| Question | Decision |
|---|---|
| Where plots go | A new **Homestead Isle** over a bridge, its road leaving the camp through the Hollow Lane and Rustline (formerly Scrapline) seam behind the vault, about 55 studs closer than first planned, with a Home button (hub D3, [`hub.md`](hub.md) section 3), with **14 plot slots** in a ring. |
| Hub capacity | **Hub server size goes from 50 to 14** (one plot per player). Plots are **rendered on the client** from a compact replicated plot state, with LOD. Server-built hub parts: about **2,921 of 3,200** estimated with the approved camp and the isle ([`hub.md`](hub.md) section 5; `hub_budget` output is the one source). The 14-player cap is the target; the Creator Hub change happens with OT-185. |
| Plot detail on screen | Own plot always full detail (at most 300 parts); 1 other plot at full detail on phones, 2 on Xbox and PC (the ones you stand on or next to); every other plot is an **LOD shell of 24 parts or fewer**; nothing beyond 400 studs. |
| Money from bases | **Slow, capped, activity-gated.** At most **300 Credits a day** from all generators (about 6 % of a steady player's 4,778 a day), banked for at most **8 hours** offline. Generator Credits **replace** the Credit payouts of freelance jobs, so total Credits per day stay within +3 % of the baseline. |
| Anti-hoarding | **Stash capacity in weight units** (400 at the start, 1,600 at most) and **equipment storage in slots** (8 at the start, 24 at most), upgraded with Credits and components. Nothing is ever deleted: overflow goes to a crate. |
| Crafted items | **Bound**: no trader value. Unbroken crafted gear cannot be salvaged; **broken** crafted gear salvages for 50 % of its components (D50). **No rarity cap** (D48, [`crafting.md`](crafting.md)). Crafting is never a Credit faucet. |
| Prestige | Available at **base tier 5 and player level 20**. Resets the build, keeps stash, storage tiers, unlocks, levels and faction progress, gives prestige points for **base-only** bonuses. |
| Template | Follows the **class genre** (D40); the class adds decor variables ([`classes.md`](classes.md) section 7). A **class change** (once per 30 days, for Credits) fully resets the base and refunds 50 % of its value (D43). The free 7-day template swap is retired. |
| Money | **No Robux** for anything here. Robux cosmetics are deferred and the owner decides on all monetisation. Never pay-to-win. |

## 2. The Homestead Isle and plot slots

- **Where:** a terrain island (no parts, like the main island) of radius 120 centred about 55 studs closer than the first plan of (0, -4, 370) (hub D3; the exact anchor comes with H13 in [`hub.md`](hub.md)). A plank bridge about 100 studs long (40 parts or fewer) runs from the main island's south rim behind the vault (z about 150) to the isle (z about 250). Clearances checked against the cartoon island (-172, 6, 261, r 50) and the cyberpunk island (230, 8, 208, r 50) by `hub_clipping`.
- **Slots:** 14 plots on a ring of radius 90 around the isle centre, 40 studs apart. Each plot is a **36 x 36 build area** with a 40-stud height limit, a low border, a name sign and a "Claim" or "Visit" prompt. A small **commons** in the centre (a signpost, a map board of who is where, and a salvage bench) keeps the isle social.
- **Server-built parts:** at most 6 per slot (border, sign, prompt anchor) plus the commons (60 or fewer) and the bridge (40): about **184 parts**, which takes the hub from its 2,584 peak (hub_budget "Hub peak steady total" on 2026-12-07) to about **2,768 of 3,200**. 0 new lights; the commons gets at most 1 shadowless PointLight from the hub's existing allowance.
- **Assignment:** when a player joins a hub server, the server gives them a free slot (next to a friend's slot if one is in the server, otherwise the lowest free slot) and sets the slot's `ex_plot_owner` attribute. On leave the slot clears after 5 s. A player owns **one** base; the slot is just where it appears on this server.

### 2.1 Hub capacity: why 14 and how it is checked

The hub cannot hold 50 personal bases. Fifty plots would not fit on any layout that keeps the plaza, the gateways and the faction islands readable, and a phone cannot draw them. **The hub's server size drops from 50 to 14**, matching the 14 slots, so every player on a server always has a plot. Squads are 4 per map, so 14 hub players still fill raids; friends join through Roblox's normal "join friend" flow. Changing server size is a place setting in Creator Hub: the **lead** prepares it. **The owner approved the size of 14 on 2026-12-07**; the Creator Hub change itself is still made by the lead when plots ship.

Plots are **drawn on the client**: the server replicates each slot's plot state (template, built pieces as a bitset, generator levels, decor sockets) as one compact string attribute of 1 KB or less on the slot part, and a client `PlotRenderer` builds it locally. The server never builds 14 bases. LOD rules:

| Plot | Detail | Parts at most |
|---|---|---|
| Your own | full, always | 300 |
| One you stand on or within 30 studs of (1 on phone, 2 on Xbox and PC, nearest first) | full | 300 each |
| Every other plot within 400 studs | **LOD shell**: the template's silhouette at its tier | 24 each |
| Beyond 400 studs | not drawn (StreamingEnabled is already on in the hub) | 0 |

Worst case on top of the hub: phone **300 + 300 + 12 x 24 = 888 parts**, Xbox and PC **300 + 600 + 11 x 24 = 1,164 parts**. **Budget check plan:** a new `tools/plot_budget.luau` checks every template at every tier (parts 300 or fewer, LOD shell 24 or fewer, Neon 8 or fewer, transparent 6 or fewer, 0 lights, 0 emitters except 1 on your own plot, everything inside the 36 x 36 x 40 box) and computes the worst-case client view per device class (**900 phone, 1,200 Xbox and PC caps**). `tools/hub_budget.luau` gets a **Homestead** group (server parts 200 or fewer). `tools/hub_clipping.luau` gets Homestead scenes with all 14 plots at tier 5 in mixed templates. All three run in CI.

## 3. Templates

> **Revised Dec 16 (D40, D43):** the template is the player's **class genre**, with class decor variables ([`classes.md`](classes.md) section 7). Where this section says the player picks a genre, read "the class decides".

The player picks a template when the plot is first assigned (after the tutorial's first raid, so a new player is not asked before they know the game). The five basic templates match the five pure genres; each has its own look, generators, one unique station and its unique unlocks. They are **equal in economy**: the same caps, rates and costs, only the flavour differs.

| Template | Genre | Look | Generators (resource / Credit) | Unique station | Unique unlocks (free after the first purchase, section 7) |
|---|---|---|---|---|---|
| **Lantern Wake Safehouse** | horror | A boarded farmhouse with a porch, warm lamps, a root cellar and a crooked fence | Candle Works (chemicals, paper) / Collection Box (Credits) | Lamplighter's Desk (flashlight and battery work) | Skill *Steady Light*; equipment *Hooded Lantern*; weapon *Wake Hook* |
| **Frontier Homestead** | western | A ranch house, a windmill, a corral and a water tank | Windmill Mill (lumber, leather) / Assay Shed (Credits) | Smithy (metal tools) | Skill *Trail Grit*; equipment *Duster Coat*; weapon *Ranch Hatchet* |
| **Scrapyard Bunker** | post-apoc | Shipping-container walls, a tarp roof, rebar, a hand-cranked radio mast | Scrap Press (scrap, rubber) / Barter Hatch (Credits) | Tinker Bench (wire and electronics) | Skill *Jury-Rig*; equipment *Filter Hood*; weapon *Rebar Spear* |
| **Toon Clubhouse** | cartoon | An oversized treehouse with a slide, a rubber-hose mailbox and a gizmo shed | Gizmo Factory (plastic, rubber) / Piggy Bank (Credits) | Gadget Lab (springs and toys) | Skill *Bounce Back*; equipment *Spring Boots*; weapon *Boing Mallet* |
| **Warden's Bastion** | high fantasy | A stone watchtower with heraldic banners, a rune circle and a herb garden | Rune Well (rune dust, slowly) and Herb Garden (cloth, chemicals) / Tithe Chest (Credits) | Enchanter's Table (wards and runes) | Skill *Ward*; equipment *Runed Lantern*; weapon *Warden's Glaive* |

Content rules (bible 10) apply to every piece: **no alcohol** (no stills, barrels of drink, taverns, bars or bottles of spirits; a western ranch has a water tank, a fantasy keep has a herb garden), **no gore**, mood not shock. Primitives only, no invented asset ids.

### 3.1 Advanced templates (prerequisites)

| Advanced template | Prerequisites | Flavour |
|---|---|---|
| **Iron Caravan** | Prestiged the Scrapyard Bunker once; Rust Caravan rank 3 | A parked convoy base |
| **Gilded Citadel** | Prestiged the Warden's Bastion once; Gilded Oath rank 3 | A white-stone high-fantasy keep |
| **Rift Outpost** | Prestiged two different templates | A camp built around a shard of the rift |
| **Convergence Sanctum** | Prestiged all five basic templates; the Convergence completed | The endgame base, on a floating rift fragment |

Advanced templates are **cosmetic and flavour upgrades**, not stronger: the same economy caps, plus one extra decor socket set and their own unique unlocks.

## 4. Tycoon building

- **Build pads:** a template is **30 pieces in 5 tiers** (6 per tier). Each buildable piece shows as a pad with a ghost outline and a "Build" prompt (X on a controller, tap on a phone) with its cost. A piece unlocks the next pads, tycoon-style; a tier completes when its 6 pieces are built.
- **Costs:** Credits plus components. A full basic template costs about **45,000 Credits and 900 components** over the 5 tiers (tier 1 about 2,000 Credits, tier 5 about 16,000). For a steady player (about 143,000 Credits in 30 days) that is about 30 % of a month's income, so **tier 5 lands around day 25 to 35** and the build is the game's largest Credit sink (benchmark B6 asks for sinks of at least 25 %, today about 5 %).
- **Pieces by tier (every template):** tier 1 the foundation, a vault, the salvage bench, a workbench; tier 2 walls, a resource generator, the loadout bench; tier 3 the medical station, the armory, the Credit generator; tier 4 the unique station, a second resource generator, decor sockets; tier 5 the landmark (windmill, watchtower, radio mast...), storage upgrades and the prestige altar.
- **Server owns it:** building is a `BaseAction` request (section 9); the server checks cost, order and ownership, then saves. The client renders.

## 5. Generators: capped, slow, activity-gated

- **Fuel:** a generator only runs while it has **fuel time**. Each **successful extraction** adds 2 hours of fuel, up to a bank of **8 hours**. A player who does not raid stops producing after 8 hours, and nothing is earned beyond that while offline.
- **Hopper:** output accumulates in a hopper that holds at most 8 hours of output; a full hopper stops the generator. The player collects at the plot (no remote collection).
- **Rates at the top level, per hour of fuel:** a resource generator makes about 3 components of its kinds; the Credit generator makes about 38 Credits. **Daily caps per profile (UTC) across all generators: 300 Credits and 40 components.** A steady player finds about 10 components per raid and earns about 956 Credits per raid, so a day of generators is worth about a third of one raid in Credits.
- **Replacement, not addition:** when the Credit generator ships, **freelance jobs stop paying Credits** and pay components and XP instead (they had a fixed Credit budget in [`quests.md`](quests.md) section 4). The economy sim must show every archetype's total Credits per day within **+3 %** of the baseline in `economy.md` and FP unchanged.
- Generators are upgraded with Credits and components (3 levels each); the caps never rise with levels or prestige, only the time it takes to reach them falls.

## 6. Stash and equipment caps (the anti-hoarding lever)

- **Stash capacity is weight, not item count.** Today the stash has a per-item cap of 9,999 and no total. The base adds a **vault** whose tier sets a capacity in weight units: **400, 700, 1,000, 1,300, 1,600**. Components and stacks count by weight.
- **Equipment storage** (weapon instances and equipment) is a separate rack: **8, 12, 16, 20, 24 slots**.
- **Upgrades** cost Credits and components (a sink): about 1,500, 4,000, 9,000 and 16,000 Credits for the four steps.
- **Never delete:** if an extraction would go over the cap, the extra goes to an **overflow crate** and stays there until the player chooses what to do (Bible 3.11). The player sells, salvages, crafts with it or upgrades. Nothing is sold automatically. A raid never fails because the stash is full.
- **Migration:** when profile v8 lands, every player's vault tier is set to the smallest tier that holds their current stash (up to the top); anything still above 1,600 goes to a **read-only archive** they can sell or salvage from but never add to. Nobody loses an item.

## 7. Crafting stations and recipes

| Station | Tier | Example recipes (components) |
|---|---|---|
| Workbench | 1 | Bandage (2 cloth, 1 chemicals); Battery (1 wire, 1 chemicals, 1 scrap); Duct tape (1 plastic, 1 cloth) |
| Medical station | 3 | Medkit (3 cloth, 2 chemicals, 1 plastic) |
| Armory | 3 | Crowbar (4 scrap, 1 rubber); Machete (5 scrap, 1 leather, 1 lumber); weapon repair later |
| Template station | 4 | The template's unique unlocks and genre recipes that use its essence |

- **Crafted items are bound:** no trader value, can be used, equipped or stored. Unbroken crafted gear cannot be salvaged; broken crafted gear returns 50 % of its components (D50). **No rarity cap** (D48): rarity, quality, prefix and suffix come from the blueprint and the materials ([`crafting.md`](crafting.md)).
- **Recipes** come from the station tier, from **recipes** given by contracts and questlines (weapon **blueprints** come only from research, D47, [`research.md`](research.md)), and from the template. They are data in `shared/src/shared/Recipes.luau`.
- **Crafting time:** 30 s to 5 minutes, one queue slot (two after an upgrade); it runs while the player is in the hub. **Where you craft (D61, C15 resolved):** at the hub, and at your personal base once a tied crafter (crafting station) has been built there ([`crafting.md`](crafting.md) section 4). Craft queue slots are separate from the research slots.
- **Template unlocks (free after the first purchase):** each template's unique skill, weapon and equipment is bought **once** at its station (Credits, components and that genre's essence). After that, the player can re-claim the weapon and equipment **free** from the base locker at most once per real day if they lost it in a raid (bound, unsellable, unsalvageable, so it is not a free item farm), and the skill stays learned (see [`progression.md`](progression.md) section 4). Unlocks are kept through prestige and template swaps.

## 8. Loadout bench and decor

- **Loadout bench:** 3 saved loadouts (5 after an upgrade). Applying one moves items from the stash into the raid loadout through the same server path as `SetLoadout`. Gamepad: LB/RB pick a preset, A applies.
- **Decor:** fixed **decor sockets** (12 at tier 1 up to 40 at tier 5) instead of free placement, so it works with a controller and stays inside the budget. Each decor piece is 12 parts or fewer. Decor is bought with Credits and components, earned from questlines and faction ranks (cosmetic only), and always genre-themed. No Robux.

## 9. Persistence, remotes and authority

- **Profile v8 (`Stash.Version` 7 to 8):** one `base` block, sanitized in `Stash.sanitize` with a v7 to v8 migration that adds an empty base (no template yet) and sets the vault tier (section 6). It follows the player across every server and place in the universe through the existing DataStore record and session lock; the base appears on whatever slot the player gets.

```
profile.base = {
  template = nil | "horror" | "western" | "postapoc" | "cartoon" | "fantasy" | "<advanced id>",
  chosenAt = n, lastSwapAt = n,
  pieces = "<bitset of built piece indices>",            -- 30 pieces per template
  generators = { [id] = { level = n, fuelUntil = n, hopper = { [component] = n }, coins = n } },
  stations = { [id] = n }, craftQueue = { { recipe, doneAt } },
  vault = { stashTier = n, gearTier = n }, overflow = { items = {...}, expiresAt = n }, archive = { ... },
  caps = { day = n, coins = n, components = n },
  loadouts = { { name, items = { [itemId] = n } } },      -- at most 5
  decor = { [socket] = decorId }, decorOwned = { [decorId] = true },
  unlocks = { [unlockId] = true },                         -- template skills, weapons, equipment
  prestige = { count = n, points = n, perks = { [perkId] = rank }, history = { { template, at } } },
}
```

  Every field is clamped and unknown keys are dropped, as with `quests`. The block stays under 8 KB. A test migrates v7 profiles, checks the vault migration and round-trips the block.
- **Remotes:** **one** new client-to-server remote, `BaseAction`, with one table argument (`{ action = "choose" | "build" | "upgrade" | "collect" | "craft" | "salvage" | "decor" | "loadout" | "prestige" | "swap", ... }`), validated by `RemoteArgs` and rate-limited. Phase 1's hub salvage bench uses the same remote with `action = "salvage"`. **No server-to-client remote:** plot state rides on the slot attribute and the player's own numbers on `HubState`.
- **Authority:** the server checks every action (ownership, distance to the plot, costs, caps, order) and writes the result in one save. Generators are computed from timestamps on the server at collection, never ticked on the client.

## 10. Prestige, the prestige shop and the template swap

- **Threshold:** the base is at **tier 5** (all 30 pieces) and the player is **level 20** or higher ([`progression.md`](progression.md)).
- **Prestige resets:** built pieces, generator and station levels, decor placement (decor owned goes to a decor box and is kept) and the craft queue. **Keeps:** stash items, vault and rack tiers (so nobody is pushed into overflow), loadouts, template unlocks, level, stats, skills, faction FP and ranks, quests and the Convergence.
- **Prestige points:** 1 per prestige, plus 1 the first time each template is prestiged.
- **Prestige shop (base-only, each capped):**

| Perk | Per rank | Max ranks |
|---|---|---|
| Efficient Generators (reach the daily cap sooner; the cap itself never rises) | +5 % rate | 3 |
| Builder's Discount (piece Credit costs) | -5 % | 3 |
| Extra Decor Sockets | +4 | 3 |
| Deep Hopper (more offline buffer, still under the daily cap) | +2 h | 2 |
| Head Start (start a new template with tier 1 built) | - | 1 |
| Plot banners and frames | cosmetic | - |

  **No combat, stat or Credit-cap bonus is ever in the shop.**
- **Retired (D43): the template swap.** The class change replaces it ([`classes.md`](classes.md) section 6: once per 30 days, full base reset, 50 % refund). Old rule, for history: **Template swap (no bonus):** at any time, at most once every 7 days, the player resets the base like a prestige but gets **no prestige points** and needs no threshold; they then pick any template whose prerequisites they meet. The first swap within 48 hours of the first choice refunds every Credit and component (to forgive a wrong first pick).
- Advanced templates (section 3.1) open on the template choice screen once their prerequisites are met.

## 11. How bases connect to factions and contracts

- **Faction progression stays exactly as it is.** FP still comes only from faction quests, contracts and genre sales, ranks keep their thresholds, and **a template grants no FP**. Picking a template does not lock or favour a faction.
- **Factions feed bases cosmetically:** faction ranks unlock that genre's decor and are prerequisites for some advanced templates.
- **Contracts feed bases:** freelance jobs pay components and recipes (instead of Credits once generators ship); questline finales can give a template decor or recipe; contracts can ask for crafted items only if they are not bound (none are today), so crafting never shortcuts a contract.
- **Bases feed raids** only through items: crafted supplies, the loadout bench and template unlocks, all bound.

## 12. Phased rollout (this page, loot layers and progression)

| Phase | What ships | Listings |
|---|---|---|
| **1** | Components, salvage at a hub bench, the five loot layers and their migration, killer loot pools, genre loot packs, the economy sim models | OT-176 to OT-182 |
| **2** | Profile v8 `base` block (lead sign-off), the hub server size (lead and owner), the Homestead Isle and slots, plot assignment, the client plot renderer with LOD and `plot_budget`, the build system MVP with **one template (Frontier Homestead)**, the vault caps and overflow. Generator and station pieces are visual only until phase 4 | OT-183 to OT-189 (startable parts); later listings for the rest |
| 3 | The other four basic templates | later |
| 4 | Crafting stations and recipes, the loadout bench, decor sockets, generators with the freelance-Credit swap | later |
| 5 | Prestige, the prestige shop, the template swap, advanced templates | later |
| 6 | Levels, stats and skills ([`progression.md`](progression.md)) | later |

## 13. Personal Realms and Rift Anchors (D179, Bible rev 45)

**Owner-approved direction (t272u, t273u, t274u, Dec 22, 2026):** the entrance and exterior of a player's base is a semi-customizable rift through which players in the Hub can partly see the owner's Personal Realm; the inside of the rift is that Personal Realm, which can grow in size, gain outside plots (future pet ranch, farming and so on) and other features. This is the **single system from Day 1**, not a mid or late-game upgrade of outdoor cabins: only the isle pads (OT-184) and plot assignment (OT-185) are built, so no built work is thrown away.

### 13.1 Homestead Isle exterior: the Rift Anchor and recessed diorama

- **Pads unchanged:** the isle, its 14 slots on a ring of radius 90, the commons and bridge (section 2, OT-184) and slot assignment with `ex_plot_owner` (OT-185) stay as they are.
- **Rift Anchor:** each pad shows a cracked rift frame that the owner styles by **Realm theme, tier and color**, with a "Visit" or "Enter" prompt.
- **Recessed diorama pocket:** behind the frame, a shallow pocket of about **20 to 30 primitives** shows a slice of the owner's Personal Realm: its biome, its sky glow and **1 or 2 featured trophies or pets**. Walking past it on the isle reads as peering through a tear into someone's world.
- **Client-only (D180, rev 46):** the 14 Rift Anchor frames and their recessed dioramas are drawn **client-only** by `PlotRenderer.luau` under `workspace.PlotRender`. They count against the client plot view budgets in section 2.1, **not** against Homestead Isle's 200-part server cap (145 of 200 used, 55 left) or the Hub's 3,200 server part cap.
- **No live cameras:** `ViewportFrame` live views are not used, because 14 of them would hurt phone frame rates and `ViewportFrame` does not render full world lighting. The diorama keeps the Hub within its **3,200 server part budget** and the client plot view budgets in section 2.1.
- An unclaimed pad shows a dormant, dim rift frame.

### 13.2 Interior: the client-rendered Personal Realm

- **Entry:** stepping through a Rift Anchor teleports the player instantly (**no loading screen**) to a **client-rendered private pocket island**, placed far from or high above the Hub map and isolated from the other players' plots. The server keeps the authoritative state; the client draws the pocket.
- **Growth:** the pocket starts as a small **Pocket Clearing** with a basic cabin and expands outward in tiers. Later tiers add wings and outdoor yards.
- **Return:** leaving the pocket returns the player to their Rift Anchor on Homestead Isle (the Home button, hub D3, teleports straight to the player's own Rift Anchor pad, skipping the roughly 16-second bridge run on phone; D180).

### 13.3 Three-phase rollout

| Phase | What ships |
|---|---|
| **1 (launch / H13)** | Customizable Rift Anchor and diorama on Homestead Isle; expandable Pocket Clearing (tiers 1 to 3); modular cabin with functional stations (**Stash**, **Craft**); **Trophy Pedestals**. |
| **2** | Coarse **4-stud (4 x 4) decor grid** (90 degree rotation, a simple parts meter, phone and Xbox friendly); **mix-and-match Realm wings** (each attached room can carry its own Realm skin and function); visit privacy (**`Open`** / **`Party`** / **`Private`**); indoor **Squad Delve Mirror** that opens the D178 Ready-Up / Party Queue from home. The grid replaces the fixed decor sockets of section 8 inside the Personal Realm. |
| **3** | **Outdoor utility pads** (herb and crop patches for Foraging and Alchemy, pet ranch pens) and **base NPC helpers** (small non-combat helpers such as a Tinker, Herb Tender or Scribe). |

### 13.4 Compact save schema (Phase 2 decor)

Placed decor is saved as a list of small entries inside the profile `base` block (section 9), capped per tier:

```
decorPlaced = { { id = decorId, gx = n, gz = n, rot = 0 | 1 | 2 | 3 }, ... }   -- rot in 90 degree steps; count capped per tier
```

Unknown ids and out-of-grid cells are dropped in `Stash.sanitize`. The cap keeps the placed-decor payload **well under a few KB**, inside the 8 KB limit for the `base` block. The DataStore record and keys do not change.

### 13.5 How the Personal Realm connects to other systems

- **Delve & Bank (D169):** raids drop blueprints, Realm decor and boss trophies alongside gear. Bringing a trophy home through the Rift gives every extraction a permanent visual payoff, and the Personal Realm is the prep loop: stash, craft, then delve.
- **Realms and main questlines (D163, D166):** unlocking a Realm unlocks its biome theme (Hollow Lane, Rustline, Lumenwild, Toonfield, Neon Spire) for the pocket island, the Rift Anchor frame and modular rooms.
- **Crafting and skills (D174, cap 50):** gathering and crafting feed station upgrades and expansions. Upgraded personal stations unlock higher-tier recipes or modest efficiency perks, while the Hub's public stations stay usable by everyone. Later, outdoor pads feed skills: herb and crop patches for Foraging and Alchemy, pens for future pets.
- **Factions and Credits sink:** slow faction ranks unlock signature Rift frames, banners and room skins, prestige and cosmetic only, with no power creep. Island expansions, extra wings and vendor decor give late-game Credits a lasting sink. Faction FP rules (section 11) are unchanged.
- **Rift Challenges (D173), bosses and classes:** boss kills and hard Rift Challenges drop trophy pieces that can be mounted inside, and 1 or 2 can be showcased in the exterior diorama. Class milestones unlock a signature keepsake or a loadout stand for alternate gear sets.
- **Hub and party queue (D178):** owners choose `Open`, `Party` or `Private` access; friends step through the Rift into the same pocket, and the Squad Delve Mirror opens the Ready-Up panel.

### 13.6 Guardrail: keep the Hub alive

Major vendors (Sheriff Hale, Mara Dusk), faction turn-ins and social matchmaking stay in the **Hub Plaza**. Players visit their Personal Realm to prep, craft and show off, not to leave the Hub for good.

### 13.6a Hub V2 peer-review polish (D180, Bible rev 46)

- **Launch order:** Personal Realms Phase 1 (H13; OT-187 to OT-189) does **not** gate the V2 Hub. `LayoutV2 = true` (H14) flips as soon as H7 (OT-237) and H8 (PR #361) land.
- **Transparent parts:** V2 is at 131 of 150 transparent server parts before H7 and H8, so Rift Anchor and diorama visuals stay client-only and use opaque `Neon` with `SurfaceLight` or `ParticleEmitter` where glow is needed, not server transparent parts.

### 13.7 Board impact

- **OT-184** (isle and pads) and **OT-185** (plot assignment) stay valid.
- **OT-187** (client plot renderer), **OT-188** (Frontier Homestead template) and **OT-189** (build system MVP) describe the old outdoor cabin system and need a rewrite against this section before they are built.

### Phase 1 prices and materials (D182, D183, rev 50)

**Personal Realm Phase 1 prices (D179).** Stash 1,500 Credits and 30 Scrap Metal; Craft station 3,000 and 60; Pocket Clearing tier 2 6,000 and 120; tier 3 12,000 and 300; six Trophy Pedestals at 500, 750, 1,000, 1,500, 2,000 and 2,500 Credits with 10 Scrap Metal each. Totals: **30,750 Credits and 570 Scrap Metal**. Players **buy the Stash** like the other stations. **The Credit prices are final.** The Scrap Metal amounts are what shipped; the replacement material split under D183 is pending owner approval.

**Builds cost matching materials.** Craft stations, upgrades, decorations and other builds cost materials that match what they are made of: a wooden item does not cost Cloth or Scrap Metal. This replaces the all-Scrap-Metal costs of D182. Which materials and how many each build costs is pending owner approval.
