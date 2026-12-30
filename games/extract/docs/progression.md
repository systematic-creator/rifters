# Progression: levels, stats and skills

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](DECISIONS.md). Building waits for signed-off specs.
>
> - **D289 Level cap 100 with prestige.** The character level cap **rises from 50 to 100 with the prestige update**, so the D203 gates at 70 and 100 can be reached. From that update this supersedes D60's tier-stepped cap; until then D60 holds. *Design note:* region tiers 8 to 11 still have no maps, so the progression and prestige specs must show how levels 51 to 100 are earned and paced.
> - **D290 Prestige resets all Realm upgrades.** Prestige resets **all Personal Realm upgrades, the Craft and Stash stations included**, and **refunds half their cost**. Higher recipes (D197) and storage upgrades (D231) wait until those stations are rebuilt. *Lead interpretation, pending owner change:* items stored in the Stash are **never lost**; while the Stash is unbuilt they are **withdraw-only** until it is rebuilt. Decorations and themes still stay (D203). *Design note:* the prestige spec must handle beginner protection (D190), the class-change price (D103), stat points and level-gated passive slots (D175) explicitly, say whether skills, trees and region unlocks survive, and define how the half refund is counted and rounded.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D196 Skill cap 100.** The skill cap is **100**, replacing 50. Epic stays at 60 and Legendary at 85 (D174).
> - **D198 Skill curve.** The skill curve stays as it is through level 50 and **flattens only after level 50**.
> - **D199 Combat skill gates gear.** **Combat skill limits which gear a player can wield**, up to Legendary at 85.
> - **D200 Mixed character XP.** Character XP comes from a **mix of loot value and raid actions**, replacing XP equal to extracted value. The mix is set in the progression spec.
> - **D203 One general prestige.** **One general prestige**, tied to the character, replaces Realm (base) prestige and its base tier 5 plus level 20 rule. Prestiges 1 to 5 open at character levels **15, 35, 50, 70 and 100**. Prestige **resets character level and Personal Realm upgrades**. *Lead interpretation, pending owner change:* decorations and themes stay. *Design note:* the live level cap is 50 under D60, so the level 70 and 100 gates wait until that cap rises; see the open items in research 24. *(2026-12-29: see D289.)* *(2026-12-29: see D290.)*
> - **D204 Prestige bonuses.** Each of the first five prestiges offers a **choice of bonuses that stack**. After the fifth, a player may prestige again **any time after level 15** to **swap one earlier bonus**, with no further stacking. Bonuses may raise **XP, skill XP, material yield and Credits**, plus **small combat stats capped at a few percent in total**. Bonuses **never** give FP. *Design note:* small combat bonuses count inside the combined caps (D232) unless the owner says otherwise; exact values come from the spec and simulation.
> - **D208 Post-extraction readout.** After extraction a readout shows **XP by source and amount, extracted loot, quest progress, and FP and skill gains**. It reads **server-written results** only; teleport data is never trusted for value.
> - **D232 Higher damage cap against mobs.** The combined damage cap is an exception to the caps kept by D169. **Owner decision D380 (2026-12-30):** **+25% against regular enemies (mobs and elites)**; bosses, quest bosses and region bosses stay at **+15%**, and the damage-taken cap is unchanged. D232's earlier "mobs only" wording and pending lead interpretation are superseded by D380.
> - **D233 Ambush limit.** Ambush damage has a **separate limit of up to 1.75x**, outside the combined damage cap. Replaces Bible 3.2's placement of ambush inside the combined caps.
> - **D234 No numeric boss target.** The numeric boss-difficulty target (a maxed player loses at least 90% of straight fights) is **dropped**. *Lead interpretation, pending owner change:* judge boss difficulty by playtests on phone and Xbox; bosses still stay dangerous.
> - **D238 Later boosters.** Later boosters are **Tier I only, with daily caps**. The cap values are set in the Robux spec.
> - **D240 Free boosters and cosmetics.** Every player gets **one free tier I XP booster and one free tier I resource booster each week**, plus **one free cosmetic each month**.

> **Revised Dec 16, 2026 (D38, D39, D42, D45; D64 and D66 later the same day).** Levels rise in steps toward 100 on a new curve; stat points come from the class; skills come from class trees paid in Rift Shards, with 4 active slots on the hold-LB menu. Classes, trees, affinity and the genre matrix: [`classes.md`](classes.md). Controls: [`controls.md`](controls.md). Older text below that conflicts with this note is superseded.

> Design and phasing (phase 6 of the base plan). **Partly built:** `LevelCurve`, `SkillLevels`, `SkillXp`, `ClassKits` (see [`status.md`](status.md)). The owner's direction (t77u, 2026-12-07): player levels, basic stats that each affect several areas (looting, combat, survival, running, crafting, magic and so on), and active and passive skills earned through quests, choices at level thresholds and base unlocks (each template's unique skills, weapons and equipment are free after the first purchase).
> Read [`GAME_BIBLE.md`](../../../docs/GAME_BIBLE.md) sections 3.1 to 3.4 (movement, combat, killers, mobs) and [`killer-balance.md`](killer-balance.md) first. Bases are in [`base_plots.md`](base_plots.md).

## 1. Rules that bound everything on this page

1. **Small, capped bonuses.** Every bonus from stats, skills, template unlocks and equipment adds into one **combined cap per effect** (section 3.2). Nothing stacks past it.
2. **Killers stay dangerous at every level.** Stats and skills never change a killer's speed, telegraphs, turn rates or the knockout loop (3 knockouts to finish, D31; *design D69:* knockdowns scale with tier). **No stat raises sprint top speed.** *Revised (rev 8, t80u):* a killer's **health, damage per hit (at most 60), senses and cooldowns now scale with its level** ([`enemy_levels.md`](enemy_levels.md) section 4), and the straight-fight target is by band: a maxed-for-band player (level = the band's max, all earned stat points, best skills and weapon) **loses at least 90 % of straight fights** to a killer of that band, at least **75 %** at 10 levels above the band and at least **60 %** at 20 above (the small "outgrown edge", enemy_levels.md section 6.1, is capped at +10 % damage dealt and -10 % taken and is separate from the stat caps below). Escaping, doors, darkness and squads stay the way to win, and knockouts stay possible at every level.
3. **Mobs stay weak by rule** (bible 3.4), and stats do not make mob damage or mob health matter more or less than the caps allow.
4. **No pay-to-win.** Premium purchases follow D181 and [Bible 14](../../../docs/bible/14-premium-purchases.md), which allow capped character-XP boosters. Levels, stat points, skills, skill XP and respecs are never sold.
5. **Slow.** Levels come mainly from raiding; every other XP source together is capped at 25 % of raid XP.
6. **Phone and Xbox first.** At most 4 active skills equipped, on the hold-LB menu (D45, [`controls.md`](controls.md)); all menus follow the Xbox focus rules (bible 9).

## 2. Levels and XP

- **Curve (D38):** XP to go from level n to n+1 = `round(80 x n^1.2)`: level 10 at 5,137 XP, 25 at 41,374, 50 at 194,435, 75 at 477,968, 100 at 903,381 (tunable: scaling the 80 scales every row). The code uses this curve (`LevelCurve.luau`). Level is derived from XP.
- **Cap in steps (owner answer Q1, Dec 16):** the **live cap stays 50**. It rises by 10 for each new region tier from tier 6 up: `cap = max(50, 10 x highest live tier)`, so tier 6 regions open 60, tier 7 70, tier 8 80, tier 9 90 and tier 10 100 (the top band, tier 11 at 94 to 105, stays capped at 100). **Decided (owner, Dec 16, D60):** only **tiers 6 and up** raise the cap; tiers 2 to 5 do not. **The taper is permanently off on the highest live tier** (D64, D142), so tier 1 pays full rewards while it is the highest ([`enemy_levels.md`](enemy_levels.md) section 6.2). Levels above 50 stay in scope (D66).
- **XP sources:** the value you extract (as today; about 4,800 a day for a steady player), plus **contracts** (a fixed XP per contract), **questline steps**, **first-time milestones** (first extraction on each map, first finish of each boss, formerly killer) and **crafting and building** (small). All non-raid XP together is capped at **25 %** of the player's raid XP per week.
- **Pacing for a steady player (about 4,800 XP a day):** level 10 about day 1, level 25 about day 9, level 50 about day 41, level 75 about day 100, level 100 about day 188. The level number already shows in the hub; it becomes meaningful only through stat points and skill choices.

### 2.1 Outgrowing regions (t80u)

Level is also what moves a player along the region ladder ([`enemy_levels.md`](enemy_levels.md)): each region has a **level band** (starter regions 1 to 8, then 7 to 16, 15 to 25, and so on) shown at the Central Rift Portal, trails and the contract board. Enemies take their level from the band (only Rift Escalation raises it above), nudged very slightly by the squad's average level. Below the highest live tier, a player more than 2 levels above a band earns tapered rewards (about half at 10 levels above, a quarter from 15) and gets a small edge (5 % at 10 above, 10 % at 20 above), so players are pushed on to the next regions instead of farming the starter ones.

**Owner-confirmed (2026-12-07):** magic exists in **every genre** as "rift arts" and is **strongest in high fantasy**; the **prestige threshold is base tier 5 plus level 20**; the hub server size of **14** is approved.

### 2.2 Visible level-up moment (D81, game-wide)

Every class and genre gets a **visible level-up moment**: the new level, the stat points gained and where they went, shown clearly. Level-up stat gains, XP popups where they fit and boss tier and level labels give LitRPG-style visible numbers feedback. **How it shows (D96):** in a raid, a short top-centre banner of about 1.2 s that never blocks the view or slows time; in the hub, a full stat card listing the stat gains, the free point and any newly opened slot. Damage and XP popups stay small and capped for phones. A Popups setting offers Full, Reduced or Off. This is feedback only: the XP curve, stat caps and slow faction progression are unchanged. See `design.md` section 6 (LitRPG feel).

## 3. Stats

Six stats. **Revised (D39):** each class gives **2 or 3 raw points per level** (1 free, the rest auto-placed by class weights, [`classes.md`](classes.md) section 3). Raw points become a **0 to 10 rating**, `rating = 10 x points / (points + 15)`, and every effect below reads the rating, so the combined caps in 3.2 hold at level 100. The old "1 point every 2 levels, 28 at most" and the 500 x level respec are retired; a class change (D43) refunds free points.

### 3.1 What each stat touches (per rating point, rating 0 to 10)

| Stat | Combat | Survival | Running | Looting | Crafting | Magic |
|---|---|---|---|---|---|---|
| **Might** | melee damage +1 % | knockback taken -2 % | | carry weight +0.5 | heavy recipes (armory) time -2 % | |
| **Agility** | swing recovery -1 % | | stamina +0.15 s, regen +2 %; doors open 2 % faster | | | |
| **Vigor** | | max health +1; healing items +2 %; hazard damage -2 % | stamina regen after a hit +2 % | | | |
| **Wits** | minimap detection range grows (D172); telegraphs never change | | footstep noise -2 % | search time -2 %; search noise radius -2 % | salvage preview shows essence chance | |
| **Craft** | | bandage and medkit crafting -3 % time | | | craft time -3 %; component cost -1 % | rune recipes unlock at 4 and 8 |
| **Arcana** | ward strength +3 % | | | battery drain -1 % | essence recipes at 6 | skill cooldowns -2 %; magic skill potency +3 % |

Each stat touches at least three systems, so no stat is a single dial.

### 3.2 Combined caps (all sources: stats, skills, template unlocks, equipment)

| Effect | Cap | Today's base |
|---|---|---|
| Melee damage dealt | **+15 %** | weapon damage (`weapon-scaling.md`) |
| Damage taken from killers | **-10 %** (wards count separately, see section 4) | at most 60 a hit |
| Max health | **+15** | 100 |
| Stamina duration | **+25 %** (6 s to 7.5 s) | 6 s |
| Sprint top speed | **+0** | 20 |
| Search time | **-25 %** | 1.5 to 4 s by container |
| Active skill cooldowns | **-20 %** | per skill |
| Carry weight | **+6** | 20 to 38 by backpack level |
| Craft time and component costs | **-30 %** and **-10 %** | per recipe |
| Salvage yield | never above the 60 % rule in [`loot_layers.md`](loot_layers.md) section 3.2 | |

A shared pure module `shared/src/shared/StatRules.luau` is the only place that adds bonuses, and it clamps every effect to these caps. A test checks that no combination of stat points, skills and unlocks breaks a cap.

## 4. Skills

**Active skills (D45):** at most **4 equipped**. Controller: the **hold-LB menu**: while LB is held in a raid, **A, X, B and Y** cast slots 1 to 4 and revert on release ([`controls.md`](controls.md) section 2, which lists the conflicts: A is jump, X is every prompt, Y is the bag; Xbox test needed). Drop stays on RS click; no skill is on R3 or RB. Keyboard: **Q, R, Z, X** for slots 1 to 4. Touch: **one Skills button**, tap for slot 1, hold about 0.25 s to fan out slots 2 to 4. **Active slots 1 to 3 start filled at level 1 and slot 4 is the Movement slot** (D175, replacing D62's unlock levels 1, 5, 15 and 25). Every active skill is server-validated and has a visible or audible tell. The baseline for cooldowns is the short class-kit range in `ClassKits.luau`, about **10 to 40 s** (D169); the 60 to 150 s values in the table below are the older plan.

**Passive skills:** up to **4 equipped**, with slots opening at levels 5, 15, 25 and 35.

The skills below are the first entries of the **general pools** in the class trees ([`classes.md`](classes.md) section 4). The "Source" column is the old plan and is superseded by the trees (D42), except the base-template skills: unlocking one adds it to your general pool for free (C13, settled by D104).

| Skill | Kind | Effect | Source |
|---|---|---|---|
| Second Wind | active | refill stamina; 90 s | level choice (5) |
| Decoy Flare | active | throw a noise decoy that mobs and killers investigate; 120 s | level choice (10) |
| Field Dressing | active | heal 15 over 5 s without an item; 150 s | level choice (15) |
| Rune Mark (magic) | active | mark one container to show its best rarity before searching; 90 s | level choice (20), Arcana 4+ |
| Wisp Light (magic) | active | a small light orb follows you for 30 s (counts as a lit flashlight for killers); 120 s | questline finale |
| **Ward** (magic) | active | absorb the next 15 damage within 8 s; 150 s (a ward is its own effect, not part of the -10 % cap; one ward at a time) | Warden's Bastion unlock |
| **Bounce Back** | active | a short hop of 6 studs; 60 s; validated server-side against the anti-cheat speed rule | Toon Clubhouse unlock |
| **Jury-Rig** | active | finish one container search instantly; 120 s | Scrapyard Bunker unlock |
| Light Step | passive | footstep noise -10 % | level choice (5) |
| Pack Mule | passive | carry weight +2 | level choice (10) |
| Scavenger's Eye | passive | ground loot glow visible 25 % farther | level choice (15) |
| Quick Hands | passive | search time -5 % | contract blueprint |
| Tinkerer | passive | craft time -10 % | level choice (20) |
| **Steady Light** | passive | battery lasts 15 % longer | Lantern Wake Safehouse unlock |
| **Trail Grit** | passive | stamina regen +10 % | Frontier Homestead unlock |

Every skill's numbers go through `StatRules` and its combined caps. **Magic** exists in every genre as "rift arts" (the Convergence explains it); high fantasy is where it is strongest and most visible. Magic effects are glows, runes and motes of light: **no gore, no damage spells against killers** in this phase.

### 4.1 Where skills come from

- **Class trees (D42):** tiers I to V open at levels 1, 15, 35, 60 and 85; ranks are bought with **Rift Shards** (1 per level, plus rare quest and event rewards). This replaces the level-threshold picks.
- **Quests:** questline finales and some contracts give a skill, Rift Shards (rare) or a recipe ([`quests.md`](quests.md)); weapon blueprints come only from research (D47).
- **Base unlocks (free after the first purchase):** each template's unique skill, weapon and equipment is bought once at its unique station ([`base_plots.md`](base_plots.md) section 7). After that the skill stays learned and can be equipped at no cost **even after a prestige or a template swap**, and the weapon and equipment can be re-claimed free from the base locker at most once per real day.

## 5. Factions and contracts

Faction progression is **unchanged**: ranks come from FP as today and do not give stats or skills. Contracts and questlines give XP (inside the 25 % cap), recipes and skills. The class genre multiplier (D41) applies to FP, and to Credits and XP from that genre's contracts and raids on its maps only (D59), after the daily caps. Prestige gives base-only bonuses, never stats.

## 6. Data and authority

- **Profile v12 (planned; v8 and v9 were skipped, D56, [`status.md`](status.md)):** `profile.progress = { class = id, classChangedAt = t, points = { might, agility, vigor, wits, craft, arcana }, free = n, tree = { [nodeId] = rank }, shards = { earned, spent }, skills = { active = { id, id, id, id }, passive = { id, id, id, id } }, proficiency = { [category] = rank }, weekXp = { week = n, nonRaid = n } }`. XP stays where it is today. Sanitized, clamped and migrated like every other block.
- **Remotes:** skills use **one** new client-to-server remote, `UseSkill` (one argument, the slot number), validated and rate-limited; stat and skill choices go through the hub with `BaseAction`-style validation (a `progress` action on the same request remote, so no extra remote is needed).
- **Server authority:** the server applies every bonus (damage, health, stamina, search time) through `StatRules`; the client shows numbers only.

## 7. Checks before anything here ships

- `tools/encounter_sim.luau`: the straight-fight targets by band in section 1 and `enemy_levels.md` section 8.
- `tools/killer_balance.luau` and `tools/economy_sim.luau`: killer speeds unchanged (levels scale health, damage, senses and cooldowns only), and Credits per day within +3 % in tier 1 (search speed and carry weight raise loot per raid a little, so the sim must include them).
- A UI check on a phone and an Xbox: the hold-LB menu, the four skill slots and their cooldowns inside the safe area; the flashlight toggles on L3 (D58).
- `tools/economy_sim.luau` re-run for the genre multiplier on Credits and XP (D41) with a 1.10 and a 0.60 class, before tuning is final.
