# Faction shops and the General Store

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](DECISIONS.md). Building waits for signed-off specs.
>
> - **D300 Bound items stay with their owner.** *Lead interpretation, pending owner change:* **bound items cannot be picked up by squadmates**, and neither can premium items (D181). Ordinary items and gear still pass under D221. *Design note:* crafted gear counts as bound today, so this covers it too.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D221 Dropped items.** **Any squadmate can pick up** items a player drops, as today. This is an exception, inside a raid, to the no-transfer rule; there is still no trading system. *(2026-12-29: see D300.)*
> - **D256 Faction rank cosmetics.** Faction ranks give the **cosmetic rewards proposed in research 09**, especially at rank 4.
> - **D257 Faction rank gear and Credits.** Faction ranks also give **access to better faction loot and gear**, **faction-tied gear rewards** and **Credits on rank up**. *Lead interpretation, pending owner change:* rank-up Credits stay inside the income caps, and these rewards give no FP. *Design note:* D179's cosmetic-only limit still covers Personal Realm rank rewards.

Decision **D34** (owner request t46u): *"Each faction shop should have genre specific gear that can only be bought through contribution rather than the generic gear (which should be in a general store)."*

This doc supersedes the shop parts of [`factions.md`](factions.md) (section 1 `shop` fields and section 2 shop and price rules), the "Faction / hub shop" row of [`weapon-scaling.md`](weapon-scaling.md) section 2, and the "no new weapon ids" line of its section 10. Everything else in those docs stands: tiers, quests, selling genre loot for FP, the D33 caps, the D32 UI style.

Read it before claiming OT-074 to OT-083. All numbers are defaults the owner can change; section 11 lists the ones most likely to be tweaked.

## 1. Summary

- **One General Store** in the hub sells all *generic* gear for **Credits**: supplies, the four generic melee weapons and the backpack upgrade. It is the existing "Shop" stall, rebuilt and renamed.
- **Each faction shop sells only genre gear, priced only in that faction's FP** (faction points), never Credits, and gated by that faction's rank (tier). Four offers per faction: a utility consumable, a flashlight beam colour, a signature weapon and a "masterwork" version of that weapon.
- Faction gear is **exclusive**: it never appears in loot tables, mob drops, killer drops or Convergence rewards. FP-bought weapons are **bound** (cannot be sold, so FP cannot be turned into Credits).
- FP stays **per faction** (existing behaviour). Nothing already owned is taken away, and the generic gear the faction shops used to sell moves to the General Store at the same Credit prices.

## 2. Audit of the current state (main at 278efb5)

### 2.1 Factions (7, all `status = "open"`)

| Order | Id | Name | NPC (title) | Home map | Booth (x, z) | Island | Rank names (lifetime FP 0 / 100 / 300 / 800 / 2000) |
|---|---|---|---|---|---|---|---|
| 1 | `horror` | The Lantern Wake | Old Vesper (Lantern Keeper) | slasher_town | (-88, -45) | (-172, 6, -231) | Stranger, Night Owl, Lantern Bearer, Grave Warden, Midnight Elder |
| 2 | `fantasy` | The Gilded Oath | Sir Aldric (Oathkeeper) | none yet | (-88, -15) | (-290, 12, -63) | Squire, Knight, Spellblade, Champion, Legend |
| 3 | `scifi` | Orbital Salvage Union | Unit K-7 (Salvage Quartermaster) | none yet | (-88, 15) | (-290, 12, 93) | Drifter, Scrapper, Rigger, Salvage Chief, Void Captain |
| 4 | `cartoon` | The Toon Brigade | Mister Wobble (Prop Master) | none yet | (-88, 45) | (-172, 6, 261) | Stagehand, Stand-In, Scene Stealer, Headliner, Showstopper |
| 5 | `postapoc` | Rust Caravan | Mara Dusk (Caravan Boss) | none yet | (88, -30) | (230, 8, -178) | Wayfarer, Scrap Runner, Rig Hand, Convoy Guard, Road Captain |
| 6 | `western` | Dust Creek Outfit | Sheriff Hale (Trail Boss) | dust_creek | (88, 0) | (300, 14, 15) | Drifter, Trail Hand, Deputy, Trail Marshal, Frontier Legend |
| 7 | `cyberpunk` | Neon Syndicate | Vex (Fixer) | none yet | (88, 30) | (230, 8, 208) | Unknown Signal, Runner, Relay, Signal Broker, Neon Insider |

All seven use the same thresholds and `cpPerCoin = 0.2`. Forest Cabin is a second horror map. `MapList` calls Dust Creek's theme `adventure`; its faction is `western`.

### 2.2 What each faction shop sells today (Credits, plus FP on some offers)

Every offer costs Credits. The FP column is an *extra* cost on a few offers.

| Faction | Offers (Credit price, tier; `+FP`) |
|---|---|
| horror | Bandage 30 T1, Battery 40 T1, Crowbar 110 T1, Medkit 110 T2, Nail Bat 180 T2, Machete 240 T3, Fire Axe 460 T3 +40 FP, Ritual Dagger 1400 T5 +200 FP |
| fantasy | the same eight as horror, same prices |
| scifi | Bandage 30 T1, Crowbar 110 T1, Medkit 110 T2, Nail Bat 150 T2, Machete 220 T3, Fire Axe 440 T4 +50 FP |
| cartoon | Bandage 30 T1, Battery 40 T1, Canned Food 30 T1, Crowbar 105 T2, Nail Bat 180 T3, Medkit 100 T4 +35 FP |
| postapoc | Bandage 28 T1, Battery 38 T1, Crowbar 100 T1, Nail Bat 175 T2, Medkit 105 T3, Fire Axe 470 T4 +80 FP |
| western | Bandage 28 T1, Battery 38 T1, Medkit 110 T2, Crowbar 108 T2, Machete 245 T3, Fire Axe 480 T5 +125 FP |
| cyberpunk | Bandage 29 T1, Battery 36 T1, Crowbar 105 T2, Nail Bat 180 T2, Machete 240 T3, Medkit 95 T5 +35 FP |

Findings:

1. **The shops are generic.** Seven shops sell the same few items (bandage, battery, crowbar, nail bat, machete, medkit, fire axe) at slightly different prices and tiers. Scifi even renames them ("hatch pry bar", "cable cutter", "station fire axe") but they are the same catalog ids. Nothing is faction-specific except the Ritual Dagger, which Horror *and* Fantasy both sell.
2. **The hub already has a generic shop.** `Shop.luau` (hub "Shop" stall at (0, -21), `world.shop`, the Buy remote) sells Battery 40, Bandage 30, Medkit 120 and the backpack upgrade (500 + 500 per level, max level 4). It sells no weapons, so players buy weapons only from faction vendors.
3. **FP is per faction.** `profile.factions[id] = { cp, cpTotal, quests }`. `cp` is spendable, `cpTotal` is lifetime and alone sets the tier; spending never lowers a tier. `Faction.buy` takes Credits first and FP second, so FP is a surcharge, not a currency.
4. **Genre items exist only as loot.** ItemDb has 42 items: 5 weapons, 15 `horror`, 8 `western`, 14 generic (materials, supplies, valuables, consumables). Fantasy, Sci-Fi, Cartoon, Post-Apoc and Cyberpunk have no genre-specific item of their own. All 42 now have icons (`ItemIcons.luau`, OT-065).
5. **There is no flashlight item.** The flashlight is built into every character (Light button, `Flashlight.luau`, 180 s battery). The only light *items* are Battery (recharge) and, with D33, the Luminous prefix.
6. **Weapons are instances** (D33, profile v5): rarity, a level capped by rarity (D49, [`gear.md`](gear.md)), up to two prefixes, durability on the instance. A faction-shop weapon is catalog rarity at the offer tier's shop level (1 / 6 / 12 / 18 / 24), no prefixes, and its Credit price is multiplied by that level's multiplier. Hard caps: 110 damage, at least 5 hits to empty a bar, under 900 total damage per instance.
7. **FP income** (`economy.md`, steady player, all open factions pooled): about 212 FP per raid, 1060 per day, 60 % from quests, 40 % from selling genre loot (0.2 FP per Credit). The tier-5 gate (2000 FP) is reached on day 7 to 15 in most factions (Toon Brigade day 19-26). Those tables predate Fantasy and Sci-Fi opening and do not split FP by faction.
8. **Credits pile up.** The sim ends a 30-day run with 125 000+ Credits unspent. The General Store is a Credit sink, but a thin one; this is a known gap, not solved here.

### 2.3 Hub layout (main island, `HubLayout.Structures`)

> The approved hub moves each vendor to its wedge axis and the two locked factions to fog-line counters (hub D1, [`hub.md`](hub.md) section 3). The positions below are today's island hub.

Spawn (0, 30). Trader stall (-30, -21), **Shop stall (0, -21)**, Stash stall (30, -21), all half-size 6 x 2.5. Deploy pads at z = -60, boards at z = -67.5 (lifted 13 studs on two posts so the General Store does not hide them; a console on each pad takes the prompt), Beacon at (0, -105) with 20 studs clear. Faction booths on the west (orders 1-4, x = -88) and east (orders 5-7, x = 88). Courtyard at z = 78.

## 3. The General Store

**Where:** the existing Shop stall at **(0, -21)**, centre of the plaza on the walk from spawn to the deploy pads, between the Trader and the Stash. It is neutral ground: not on a faction side, and it keeps the existing "Supplies" prompt. The stall grows to a small shopfront (half-size 8 x 4, awning, shelf props, sign "GENERAL STORE") with a **neutral clerk NPC, Hollis (Store Clerk)**. It stays clear of both neighbours (they are at x = +-30, half-size 6) and of the Beacon zone (z = -105).

**What it sells (Credits only, no rank gate):** weapons come as D33 shop instances at **level 1**, catalog rarity, no prefixes. Prices are the current level-1 prices (nothing gets dearer or cheaper):

| Section | Offer | Price | Notes |
|---|---|---|---|
| Supplies | Battery | 40 | recharges the flashlight (180 s) |
| Supplies | Bandage | 30 | heal 25 |
| Supplies | Canned Food | 30 | |
| Supplies | Medkit | 120 | heal 75 |
| Gear | Crowbar | 110 | common, 22 dmg |
| Gear | Bat with Nails | 180 | uncommon |
| Gear | Machete | 240 | uncommon |
| Gear | Fire Axe | 460 | rare L1: 62 damage, 19 hits per Masked Slasher bar. The "I brought an axe" baseline |
| Bags | Backpack upgrade | 500, +500 per level | existing rule, max level 4 |

Generic means: sold here, found in the world, usable by everyone. The Ritual Dagger is no longer sold for Credits: Lantern Wake sells a bound, fixed-roll version for FP (section 4). Found daggers (loot tables, Convergence) are unchanged: random, unbound and sellable.

Rules: every price is above the trader value and weapons cost at least 2x their value (the existing contract). A weapon bought here can be sold back at its instance value, so the Credit loss is the usual 60 %+ round trip. The stock list is **data** in `Shop.luau`, so a later rotation or an extra section is a data change.

Tools such as the flashlight: there is no item to sell. The Battery is the flashlight's only consumable. A buyable flashlight upgrade would be a new design (not in D34).

## 4. Faction shops: exclusive gear for FP

### 4.1 Rules

1. **Currency:** the faction's own FP balance (`profile.factions[id].cp`). No Credit price (`price` is removed from faction offers). FP from one faction cannot buy another faction's gear.
2. **Gate:** the faction rank. The offer's `tier` must be at most the tier given by lifetime `cpTotal`. Spending FP does not lower the rank.
3. **Four offers per faction:** a T2 utility consumable, a T2 beam colour (cosmetic), a T3 signature weapon (rare, L12), a T5 masterwork of the same weapon (epic, L24, one fixed signature prefix). Tier 4 is left free for later offers.
4. **D33 weapons are deterministic:** a FP purchase makes an instance with the offer's fixed `rarity` (the rarity floor, never rolled upward), the offer's `level` (default: the shop level of its tier) and the offer's fixed `prefixes` (never random: no gambling mechanic). Full durability, a fresh uid, `bound = true`.
5. **Exclusive:** items with `exclusiveTo = "<factionId>"` in ItemDb are never in a loot table, mob drop, killer or knockout drop, or Convergence reward (a test walks all of them), and never a quest `items` entry. **One exception:** the Ritual Dagger id stays in the loot tables (rare world loot and Convergence); only the faction's bound Warding L24 instance is exclusive.
6. **Bound:** a FP-bought weapon cannot be sold to the trader or any faction (`bound = true` on the instance). Dropping it in a raid is allowed; a squadmate who picks it up gets a bound instance too. Consumables are stackable and sellable, but each has a trader value of **at most 35 % of its FP price** (tested), so FP cannot be turned into meaningful Credits.
7. **No Credit overlap:** the General Store sells no FP items and faction shops sell no Credit items.

### 4.2 Existing items: generic or genre?

| Item | Verdict | Why |
|---|---|---|
| Crowbar, Machete, Bat with Nails, Fire Axe | **generic** | sold by every faction today, found in every map; they go to the General Store |
| Battery, Bandage, Medkit, Canned Food | **generic** | supplies; General Store |
| Ritual Dagger | **genre (horror) item, stays lootable** | occult item; today shared by Horror and Fantasy for no reason. Lantern Wake keeps it as its T5 offer (FP only, bound, fixed Warding); Fantasy loses it. The id remains in loot tables |
| The 15 horror and 8 western loot items | **genre loot** | sell for FP (`sellItems`), not gear; unchanged |

### 4.3 The offers (28 in all)

FP prices are per unit for consumables. Weapons use the new catalog ids in section 4.4; the Ritual Dagger is the existing id.

| Faction | T2 utility (FP each) | T2 beam colour (FP) | T3 signature weapon (FP) | T5 masterwork (FP) |
|---|---|---|---|---|
| The Lantern Wake (horror) | Vigil Tonic: heal 100 (25) | Lantern Amber (150) | Sexton's Spade (350) | Ritual Dagger, epic L24, **Warding** (1500) |
| The Gilded Oath (fantasy) | Moonwell Draught: heal 60 (20) | Moonsilver (150) | Oath Blade (350) | Oath Blade, epic L24, **Luminous** (1500) |
| Orbital Salvage Union (scifi) | Nano Patch: heal 50, light, stacks to 4 (15) | Ion Cyan (150) | Arc Cutter (350) | Arc Cutter, epic L24, **Searing** (1500) |
| The Toon Brigade (cartoon) | Zip Soda: refills sprint stamina (15) | Bubblegum (150) | Squeak Mallet (350) | Squeak Mallet, epic L24, **Heavy** (1500) |
| Rust Caravan (postapoc) | Road Rations: heal 35, stacks to 5 (15) | Ember Orange (150) | Road Hook (350) | Road Hook, epic L24, **Swift** (1500) |
| Dust Creek Outfit (western) | Trail Canteen: heal 40, stacks to 4 (15) | Mine-Lamp Gold (150) | Prospector's Pick (350) | Prospector's Pick, epic L24, **Keen** (1500) |
| Neon Syndicate (cyberpunk) | Pocket Cell: recharges 90 s of flashlight, light, stacks to 6 (15) | Neon Magenta (150) | Neon Baton (350) | Neon Baton, epic L24, **Silent** (1500) |

Horror's masterwork reuses the existing Ritual Dagger (a different weapon from its T3 Sexton's Spade, unlike the other six); Horror therefore has one fewer new weapon id.

### 4.4 New catalog items

All weapons are `category = "weapon"`, `use = "equip"`, `stack = 1`, `exclusiveTo = <faction>`. Base stats obey catalog D16 (`damage x durability` is under the weakest killer's 500 HP). Values sit outside the rarity bands like the other weapons; trader value matters only for `bound` gear's *display* value.

| Id | Name | Faction | Catalog rarity | Value | Weight | Damage | Stun | Swing | Range | Durability |
|---|---|---|---|---|---|---|---|---|---|---|
| `sexton_spade` | Sexton's Spade | horror | rare | 130 | 4 | 36 | 70 | 1.10 | 6.5 | 10 |
| `oath_blade` | Oath Blade | fantasy | uncommon | 110 | 2 | 32 | 34 | 0.80 | 6.5 | 12 |
| `arc_cutter` | Arc Cutter | scifi | uncommon | 115 | 3 | 30 | 50 | 0.90 | 5.5 | 9 |
| `squeak_mallet` | Squeak Mallet | cartoon | uncommon | 100 | 3 | 28 | 80 | 1.20 | 6.0 | 8 |
| `road_hook` | Road Hook | postapoc | uncommon | 105 | 4 | 34 | 40 | 1.00 | 7.0 | 10 |
| `prospectors_pick` | Prospector's Pick | western | uncommon | 120 | 4 | 40 | 45 | 1.15 | 6.0 | 9 |
| `neon_baton` | Neon Baton | cyberpunk | uncommon | 115 | 2 | 26 | 95 | 0.70 | 6.0 | 10 |

Grip parts are primitive (colour and size only); the implementing task picks them. No gore, no real brands: a spade, a sword, a cutting torch, a foam mallet, an iron hook, a pick, a stun baton.

| Consumable id | Name | Faction | Use | Value | Weight | Stack | FP |
|---|---|---|---|---|---|---|---|
| `vigil_tonic` | Vigil Tonic | horror | heal 100 | 5 | 1 | 2 | 25 |
| `moonwell_draught` | Moonwell Draught | fantasy | heal 60 | 5 | 0.4 | 3 | 20 |
| `nano_patch` | Nano Patch | scifi | heal 50 | 5 | 0.3 | 4 | 15 |
| `zip_soda` | Zip Soda | cartoon | **stamina** (new use kind: refill sprint stamina) | 5 | 0.5 | 3 | 15 |
| `road_rations` | Road Rations | postapoc | heal 35 | 5 | 0.5 | 5 | 15 |
| `trail_canteen` | Trail Canteen | western | heal 40 | 5 | 1 | 4 | 15 |
| `pocket_cell` | Pocket Cell | cyberpunk | battery 90 | 5 | 0.3 | 6 | 15 |

All are `common` (value 5 is the common band's floor; 5 is at most 35 % of every price above). `stamina` is the only new `use` kind. The existing `battery` and `heal` kinds already take an `amount`.

### 4.5 Computed stat lines (from `WeaponAffix.stats`, the real D33 module and caps)

Hits are to empty a stage-0 Masked Slasher bar (900 HP, 12 HP/s) and the Killer Doll (500 HP, 4 HP/s). "Total" is damage x durability and must stay under 900.

| Gear | Rarity, level, prefix | Damage | Stun | Swing | Durability | Total | Hits: Slasher / Doll |
|---|---|---|---|---|---|---|---|
| General Crowbar | common L1 | 22 | 30 | 0.80 | 14 | 308 | 72 / 27 |
| General Bat with Nails | uncommon L1 | 28 | 40 | 1.00 | 12 | 336 | 56 / 21 |
| General Machete | uncommon L1 | 35 | 26 | 0.70 | 14 | 490 | 34 / 16 |
| General Fire Axe | rare L1 | 62 | 60 | 1.15 | 10 | 620 | 19 / 9 |
| Sexton's Spade | rare L12 | 57 | 70 | 1.10 | 15 | 855 | 21 / 10 |
| Ritual Dagger | epic L24, Warding | 48 | 100 | 0.90 | 9 | 432 | 24 / 12 |
| Oath Blade | rare L12 | 51 | 34 | 0.80 | 17 | 867 | 22 / 11 |
| Oath Blade | epic L24, Luminous | 70 | 34 | 0.80 | 12 | 840 | 15 / 8 |
| Arc Cutter | rare L12 | 48 | 50 | 0.90 | 14 | 672 | 24 / 12 |
| Arc Cutter | epic L24, Searing | 66 | 50 | 0.90 | 13 | 858 | 17 / 8 |
| Squeak Mallet | rare L12 | 44 | 80 | 1.20 | 13 | 572 | 30 / 13 |
| Squeak Mallet | epic L24, Heavy | 61 | 112 | 1.20 | 14 | 854 | 20 / 9 |
| Road Hook | rare L12 | 54 | 40 | 1.00 | 16 | 864 | 22 / 10 |
| Road Hook | epic L24, Swift | 74 | 40 | 1.00 | 12 | 888 | 15 / 8 |
| Prospector's Pick | rare L12 | 63 | 45 | 1.15 | 14 | 882 | 19 / 9 |
| Prospector's Pick | epic L24, Keen | 88 | 45 | 0.98 | 10 | 880 | 12 / 6 |
| Neon Baton | rare L12 | 41 | 95 | 0.70 | 16 | 656 | 28 / 14 |
| Neon Baton | epic L24, Silent | 57 | 95 | 0.70 | 15 | 855 | 19 / 10 |

Reading it:

- Every line is inside the D33 caps: damage at most 110, at least 6 hits on the Doll (floor 5), total under 900. For reference a found epic L24 Fire Axe does 105 damage in 10 hits.
- The T3 weapons are **sidegrades** to the General Fire Axe, not upgrades: they trade raw damage for a stun, swing, range or durability niche (the Baton and Mallet stun, the Pick hits hardest, the Spade and Oath Blade last longest). The masterwork is the real step up and carries the signature prefix, which no other source gives deterministically.
- The T5 prefixes were picked so the D33 caps do not nullify them. Sturdy and Notched do nothing at these levels because the 899 total-damage cap already binds, so Post-Apoc gets Swift and Western gets Keen.
- Best case, the Prospector's Pick masterwork empties a Slasher bar in 12 hits and the Doll in 6. A full D31 knockout (four bars) still needs a squad or several weapons, as D33 requires.

### 4.6 Beam colours (cosmetics)

There is no cosmetic system yet; this is the minimal one. A cosmetic is pure data in a new `Cosmetics.luau`: `{ id, name, faction, kind = "beam", color = {r, g, b} }`. Owning one unlocks it for good; the player equips one beam colour at a time. It recolours the flashlight (server SpotLight `Color` and the client beam) and changes nothing else: same range, brightness and noise. Each colour must keep at least one RGB channel at 200 or more so a tint cannot make the beam dim (tested). Default is `255, 244, 205`.

| Id | Name | Faction | RGB |
|---|---|---|---|
| `beam_amber` | Lantern Amber | horror | 255, 190, 95 |
| `beam_moonsilver` | Moonsilver | fantasy | 200, 220, 255 |
| `beam_ion` | Ion Cyan | scifi | 110, 230, 255 |
| `beam_bubblegum` | Bubblegum | cartoon | 255, 140, 200 |
| `beam_ember` | Ember Orange | postapoc | 255, 140, 60 |
| `beam_minelamp` | Mine-Lamp Gold | western | 255, 215, 120 |
| `beam_magenta` | Neon Magenta | cyberpunk | 255, 70, 220 |

Cosmetic ids are permanent (the D15 rule). Cosmetics are free to the owner of the FP, never Robux (D7 holds: paid items need the owner's approval).

## 5. FP economics

### 5.1 Earn rate

FP is earned per faction from (a) that faction's daily and weekly quests (about 20-40 FP per daily, 150-300 per weekly) and (b) selling that faction's `sellItems` to its vendor (0.2 FP per Credit). The pooled steady rate is about 212 FP per raid across all factions, but a player who puts a raid's loot into one faction earns less than that in it. The sim does not split by faction, so this doc plans on a **conservative 40 FP per raid in the faction you are working on**, 5 raids a day (a steady player; economy.md), and shows 80 FP as a generous case.

### 5.2 Raids per item

Cumulative means a player who buys in the order tint, weapon, masterwork. FP spent comes out of the same balance that earned the rank, so the rank thresholds and the price both have to be met.

| Offer | Price (FP) | Rank gate (lifetime FP) | Raids at 40 FP | Raids at 80 FP |
|---|---|---|---|---|
| Consumable (each) | 15-25 | T2 (100) | under 1 | under 1 |
| Beam colour | 150 | T2 (100) | 4 | 2 |
| Signature weapon | 350 | T3 (300) | 9 (13 cumulative) | 5 (7 cumulative) |
| Masterwork | 1500 | T5 (2000) | 38 (50 cumulative, gate-bound) | 19 (25 cumulative, gate-bound) |
| Whole faction set (about 2 000 FP plus consumables) | | | about 50 raids, about 10 days | about 25 raids, about 5 days |

- The **rank gate, not the price, controls the masterwork**: tier 5 needs 2000 lifetime FP, so the whole set is a 10-day goal per faction at 40 FP a raid and a 5-day goal at 80. The sim's tier-5 day (7-11) agrees with the first figure.
- A player whose raids feed one faction at a time needs about **70 days** (7 x 10) for every masterwork. That is the long tail the FP-only rule is meant to create.
- Consumables at 15-25 FP are a small repeatable sink: one extract's worth of FP buys 2-3 of them.
- **Flag:** if the real focused rate is much above 80 FP a raid, the set is cheap. OT-083 re-runs `economy_sim.luau` with per-faction focused play and reports raids per item; if it comes out under 25 raids for a full set, raise the masterwork price first (data change only).

### 5.3 Credits

Faction shops no longer take Credits. Credit demand is the General Store only (kits, weapons, bags). With Credits already piling up (section 2.2, point 8) this is not worse than today. OT-083 notes the effect and the owner can ask for a real Credit sink later (repair, insurance, store restocking).

## 6. Server flow and anti-exploit

Everything is server-authoritative; the client sends ids only.

| Step | Rule |
|---|---|
| `FactionBuy(factionId, offerId, count)` | unchanged signature and arguments (`RemoteArgs.id`, count 1-20). Unknown faction or offer: silent no-op. `count` is forced to 1 for weapons and cosmetics |
| Rank | `Faction.tierOf(faction, standing.cpTotal) >= offer.tier`, else a message ("Needs Deputy standing (rank 3)") |
| Payment | `standing.cp >= cpPrice x count`, else "Not enough faction points". Only this faction's FP. Credits are never touched. One atomic profile mutation, no yield between check and spend |
| Weapon | stash must have room (`MaxGear`); the server builds the instance (`Stash.exclusiveGear`: offer rarity, level, prefixes; fresh uid and seed; `bound = true`). The client cannot name any of those |
| Consumable | added to `profile.stash` with the stash cap, like today |
| Cosmetic | if already owned: "Already owned" and **no charge**; else mark owned and spend FP |
| Equip | `CosmeticEquip(cosmeticId or "")`: owned ids only, hub only; an unowned id is a silent no-op |
| Sell | `Sell` and `FactionSell` reject a bound uid ("Bound to you") |
| Quests | no `deliver_items` or `extract_items` entry may name an exclusive item (schema and test) |
| Loot | a test fails if any exclusive id is reachable from `LootTables`, `MobLoot`, `KillerKnockout` loot or `EvolutionLoot` |
| Rate limit | the remote keeps its 0.25 s limit; analytics `shop_buy` records the FP spent |
| Refunds | none. FP is spent on purchase |

Sanitize keeps `bound` and never raises rarity, level or prefixes (D33). An unknown cosmetic id is dropped on load.

## 7. Data shape

Faction offer (`Factions/<id>.luau`, validated by `FactionSchema`). An open faction's offers must have `cpPrice` and must not have `price`:

```lua
shop = {
  { id = "horror_vigil_tonic", itemId = "vigil_tonic", cpPrice = 25, tier = 2 },
  { id = "horror_beam_amber", cosmeticId = "beam_amber", cpPrice = 150, tier = 2 },
  { id = "horror_sexton_spade", itemId = "sexton_spade", cpPrice = 350, tier = 3, rarity = "rare", level = 12 },
  { id = "horror_ritual_dagger", itemId = "ritual_dagger", cpPrice = 1500, tier = 5,
    rarity = "epic", level = 24, prefixes = { "warding" } },
}
```

Rules: exactly one of `itemId` or `cosmeticId`; `cpPrice` is a whole number 1-5000; `rarity` (optional) is a D33 rarity at least the catalog rarity; `level` (optional) 1 to the rarity cap (D49), default `ShopLevelByTier[tier]`; `prefixes` (optional) valid D33 ids from different conflict groups, at most the rarity's count (rare 1, epic 1, legendary 2); `itemId` must have `exclusiveTo == faction.id`, with one allowlisted exception (`ritual_dagger` for `horror`); a `cosmeticId` must have `faction == faction.id`. An open faction needs at least 4 offers.

General Store (`Shop.luau`): `{ id, section = "supplies" | "gear" | "bags", kind = "item" | "backpack", itemId, price }` with `price` only. Existing offer ids (`buy_battery`, `buy_bandage`, `buy_medkit`, `backpack_upgrade`) stay; new ids `buy_canned_food`, `buy_crowbar`, `buy_nail_bat`, `buy_machete`, `buy_fire_axe`.

`ItemDb` gains the optional field `exclusiveTo: string?`. `Faction.view` offers gain `kind`, `cpPrice`, `rarity`, `level`, `prefixes`, `owned`, `locked`, `tierName`.

## 8. Migration

- **Owned items stay.** Faction offers are not recorded in the profile, so retiring the old coin offers needs no profile edit. Every crowbar, axe, dagger and medkit a player owns keeps working and keeps selling. Old found or bought Ritual Daggers stay unbound and sellable. Fantasy's old coin dagger offer is retired the same way (nothing owned is lost).
- **Unspent FP stays** and now buys the new gear. Ranks (`cpTotal`) are untouched.
- The Credit offers faction shops used to sell are the General Store's offers at the same level-1 prices, so nothing becomes unobtainable. The Fire Axe's old FP surcharges (40-125) disappear.
- **Profile version 5 to 6, only because of two additive fields:** `profile.cosmetics = { owned = { [id] = true }, beam = "<id>" | nil }` and an optional `bound = true` on gear instances. A v5 record loads unchanged (`cosmetics` defaults empty, `bound` absent means unbound). `sanitize` must keep `bound` and `cosmetics` (it never drops a known field, per D33) and must never add a `bound`-free copy of a bound instance. OT-043 / Convergence `hub.evolution` is unaffected. If the owner drops cosmetics, there is no bump: `bound` alone is an optional field.
- Retired offer ids (for analytics queries only): all current `<faction>_bandage`, `_battery`, `_crowbar`, `_nail_bat`, `_machete`, `_medkit`, `_fire_axe`, `_ritual_dagger`, `_canned_food`, `_pry_bar`, `_spike_bar`, `_cable_cutter`, `_emergency_axe`.
- Order of landing: the General Store (OT-074, OT-075) lands **before** the faction data (OT-078, OT-079), so there is never a window with no generic gear for sale. Until then both can sell the same items.

## 9. UI (D32, `docs/ui-style.md`)

- **Both shops are a grid of offer cards**, no rows: card = icon (the item icon from `ItemIcons`; a colour swatch drawn from the cosmetic's RGB for beam colours), a rarity-coloured 1.5 px stroke for weapons, a name caption (max 11, two lines, truncated), a price chip. Slot 64 on phone, 72 tablet. One panel at a time, transparent, inside `InputMode.panelRect`.
- **General Store:** the existing Shop tab, renamed **Store**, with three short headings (Supplies, Gear, Bags). The price chip uses the Credit icon.
- **Faction panel** keeps its three tabs (Shop, Sell, Quests). Shop shows a header chip row: rank name, `FP` balance, and "next rank at N FP". The price chip is `FP` + number (a `cp` glyph once uploaded, text until then).
- **Locked cards** stay visible: 50 % dimmed, caption "Rank 3: Deputy". An affordable-but-locked card says the rank, a ranked-but-unaffordable card says "Need N more FP". Both are non-tappable except to open the detail.
- **Detail bar** (tap a card): weapons show `WeaponAffix.display` lines for the would-be instance (title like "Luminous Oath Blade", level chip, damage, stun, swing, durability, prefix line); consumables show their effect; beam colours show a swatch. Primary action is one `Go` button: Buy (FP price), Equip, Equipped or Owned. A bound weapon shows a "Bound" chip.
- No new modal. The buy result goes through the single status line (a toast replaces itself).

## 10. Icons

14 new items need icons (7 weapons, 7 consumables), as 256 x 256 transparent PNGs in the style of `art/item-icons`, uploaded by the lead through Open Cloud like OT-065, then filled into `ItemIcons.luau` (leave `nil` until approved; the initials fallback stays). Also one UI glyph, `cp` (a FP chip), in the `art/ui-icons` pattern. Beam colours need no art (swatches). Board: **OT-082**.

## 11. Board

| Id | Title | Priority | Depends on |
|---|---|---|---|
| OT-074 | General Store data and server split | High | none |
| OT-075 | General Store booth and clerk in the hub | Medium | none |
| OT-076 | Exclusive item, weapon and cosmetic data | High | none |
| OT-077 | FP purchase flow, rank gating, bound gear and cosmetics | High | OT-076 |
| OT-078 | Faction exclusive offers: Lantern Wake, Gilded Oath, Salvage Union, Toon Brigade | Medium | OT-074, OT-076, OT-077 |
| OT-079 | Faction exclusive offers: Rust Caravan, Dust Creek, Neon Syndicate | Medium | OT-074, OT-076, OT-077 |
| OT-080 | Store and faction shop offer-card grids | Medium | OT-062, OT-074, OT-077 |
| OT-081 | Beam colour runtime and equip | Low | OT-077 |
| OT-082 | Icons for the 14 new items and the FP glyph | Medium | OT-076 |
| OT-083 | Faction-shop economy sim pass | Low | OT-077, OT-078, OT-079 |

**Rust Lands merge (D141, owner Dec 16):** the Ashfall Union faction shop keeps both old shops lists side by side, the Dust Creek Outfit list and the Rust Caravan list, not combined into one list.

## 12. Open defaults the owner can change

1. **Where the General Store sits** (0, -21): the existing shop stall, centre plaza.
2. **No rank gate at the General Store**, level-1 weapons only. A gate (by player level or raids) would be a data change.
3. **Faction gear is FP only**, no Credits at all. If a hybrid is wanted later, `price` can come back as an optional field.
4. **FP stays per faction** (existing). The alternative, one pooled FP currency, would also let any faction's gear be bought with any FP; it would need a profile migration and would break the "each faction needs its own work" feel.
5. **Prices:** beam colour 150, signature weapon 350, masterwork 1500, consumables 15-25 FP. Planning rate 40 FP a raid (OT-083 checks it).
6. **Masterwork prefixes:** Warding, Luminous, Searing, Heavy, Swift, Keen, Silent (one per faction).
7. **Bound weapons:** FP-bought weapons cannot be sold. Alternative: sellable at a 35 % cap, which would let FP become Credits.
8. **Death loses the gear** like any other weapon (extraction rule). A bound 1500-FP masterwork lost on death hurts; an insurance or "stash-only trophy" rule can follow if playtests say so.
9. **Cosmetics are beam colours only** (7). Backpack skins, hub emotes and grip tints are later (D7: no Robux).
10. **Four offers per faction**, tier 4 unused for now. Stages and the Convergence are unaffected (the islands retire in the approved hub, [`hub.md`](hub.md)).
11. **Zip Soda adds one new `use` kind** (`stamina`); everything else reuses `heal` and `battery`.
