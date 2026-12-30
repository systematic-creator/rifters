# Crafting: modular materials, quality and affixes

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](DECISIONS.md). Building waits for signed-off specs.
>
> - **D298 Hub crafting services.** *Lead interpretation, pending owner change:* which recipes are **"tier 1" is defined in the crafting spec**. **Salvage and repair stay at the hub.** The crafting spec also settles where Alchemy, level upgrades and quality enhancement happen; until then they stay where they are today.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D191 Stone.** Add **Stone** as a common material in every region. A narrow exception to D123's "no new material".
> - **D193 Legendary essences.** Legendary crafting still needs an essence but accepts **any available essence**, so an unreleased Realm's essence (such as Rune Dust) cannot block it.
> - **D194 Hub material exchange.** A fixed, game-run **hub exchange at 2:1 value** is the fallback for missing materials: the player gives twice the value received. This is not player trading. *Design note:* bound booster Cloth, premium items and quest items stay excluded, as research 06 proposed and Bible 14 requires.
> - **D195 Chosen Blacksmith piece.** The player **chooses the Blacksmith piece before paying**, replacing random pieces.
> - **D196 Skill cap 100.** The skill cap is **100**, replacing 50. Epic stays at 60 and Legendary at 85 (D174).
> - **D197 Hub crafting is for beginners.** Hub crafting is limited to **beginner / tier 1 recipes**. Higher recipes need the **Personal Realm Craft station**. This replaces the card answer (hub recipes plus small perks later) and narrows D61 and D174's Hub Blacksmith as the station for all gear crafting. Which recipes count as tier 1 is set in the crafting spec. *(2026-12-29: see D298.)*
> - **D212 One tag registry.** Rifters gets **one general tag registry**, modelled on System Lands but **without gradual discovery**. It is researched and specified **before** the crafting and Personal Realm specs. Details in research 22 stay proposals except where D282 to D284 decide them.
> - **D228 Blacksmith level upgrade cost.** Each Blacksmith item-level upgrade costs **10% of the crafting price**.
> - **D229 Quality enhancement.** The Blacksmith can **enhance gear to the next quality tier**. Cost depends on the current quality. An attempt **can fail**, and failure can **degrade or break** the item; those chances rise with quality. *Lead interpretation, pending owner change:* "break" means broken but repairable (D46), not deleted, and failure protection is never sold for Robux.
> - **D248 Quality beside rarity.** Item quality stays and is **shown beside rarity**.
> - **D282 Material substitution.** Materials substitute **one for one, only among materials tagged interchangeable**. **Precious Metal** stays separate.

> **Rev 50 update (2026-12-29):** D174 (unified crafting) replaces parts of this page. The Researcher handles blueprint and affix discovery: players turn in salvaged gear, schematics or rare drops to unlock Weapon, Armor and Relic recipes and higher-tier affix pools. The Hub Blacksmith, and later the Base Forge, is the single station for salvaging, crafting and upgrading that gear. See [Bible 3.18](../../../docs/bible/03-9-research-crafting-classes.md). Builds cost matching materials (D183).


> **Status:** design only (approved by the owner Dec 13 to 15, 2026). **Code today:** the Hub Blacksmith (`Blacksmith.luau`, `BlacksmithRules.luau`); modular crafting is not built (planned `Materials.luau`, `QualityScale.luau`, `CraftRules.luau`; `Recipes.luau` named in base_plots.md does not exist yet). **Decisions:** D48, D49, D50. **Checked against:** Bible rev 15, main e21d7b7.

## 1. Scope

- **Gear is crafted at the Hub Blacksmith** (D174, replacing the melee-only phase 1 at a temporary hub workbench; [`hub.md`](hub.md)). Base-plot stations take over when plots ship ([`base_plots.md`](base_plots.md) section 7).
- You need a **blueprint** (from research, [`research.md`](research.md)) and materials for each of its slots.
- **No rarity cap on crafted gear** (D48). The old line "crafted weapons are base rarity with no affixes above uncommon (D33)" is removed; D33 never said it.
- Crafted gear is **bound with no trader value** until after the economy sim. Broken crafted gear salvages for 50 % ([`gear.md`](gear.md) section 4).

## 2. Blueprint slots and materials

- A blueprint has **2 or 3 slots** (never fewer than 2), each with preferred and accepted material tags (for example a fire axe: head prefers metal, accepts stone; haft prefers wood, accepts bone).
- Every one of the 19 components (14 components plus 5 genre essences) gets a **material trait**: tags, grade (0 common, 1 uncommon, 2 rare), a stat lean and a **tied effect** (a prefix or suffix id). Sci-fi and cyberpunk have no essence yet (they share one unified post-launch world, Neon Spire, D163, D165).

| Material | Slot use | Tied effect (draft) |
|---|---|---|
| scrap_metal | head | Heavy |
| lumber | haft | Sturdy |
| leather | grip | Keen |
| rubber | grip | Silent |
| chemicals | edge treatment | Searing |
| glass | trim | Luminous |
| essence_lantern_ash | core | Hexed (horror) |
| essence_brass | core | Notched or Assay (western) |
| essence_rune_dust | core | Gilded (fantasy) |
| precious_metal | trim | Gilded or value |

## 3. The outcome roll

1. **Compatibility per slot:** +1 preferred tag, 0 accepted, -1 clash. An essence whose genre is hostile to the blueprint's genre scores -1 (the genre matrix in [`classes.md`](classes.md) section 5).
2. **Quality score** = 3 (average) + material grade (rounded mean, 0 to 2) + compatibility (capped -2 to +2) + class affinity shift (-1 to +1) + roll (-1 at 20 %, 0 at 60 %, +1 at 20 %), clamped to 0 to 6: terrible, bad, poor, average, decent, good, great.
3. **Prefix:** the tied effect of the main slot's material, if its compatibility is not negative.
4. **Suffix:** the tied effect of a second slot's material, only at decent quality or better and only if it differs from the prefix. Suffix names are still to be written.
5. **Rarity:** the blueprint tier sets it. A great result with grade 1 or better in every slot goes up one step. The ladder stays the five D33 rarities.
6. **Stats:** D33 rarity multiplier, 3 % per quality step from average (draft), prefix and suffix, then the damage ceilings ([`gear.md`](gear.md) section 5). The weapon level cap follows rarity and quality ([`gear.md`](gear.md) section 3).

The seed makes the result repeatable, so the bench previews the range before you craft.

## 4. Craft time, queue and where you craft

- Craft time is 30 s to 5 minutes. Craft **queue slots** (1, then 2 after a workbench upgrade) are separate from the 1 to 3 **research slots**.
- **Where you craft (owner, Dec 16, D61; audit C15 resolved):** crafting is allowed **at the hub** (the Hub Blacksmith, D174) and **at a player's personal base once a tied crafter (crafting station) has been built there** ([`base_plots.md`](base_plots.md) section 7). Research still runs offline by `doneAt`; crafting time keeps the base_plots rule unless the owner changes it.

## 5. Checks before it ships

- Lune tests for the quality score, prefix and suffix rules, the rarity step-up and the level cap by rarity and quality.
- `economy_sim` and `encounter_sim`: crafted gear in archetype kits, material use as a component sink. Crafted gear is bound, so it adds no Credit faucet.

## 6. Unified crafting and the skill rarity ladder (D174, Bible rev 42)

- **Researcher = blueprints and affix discovery:** players turn in salvaged gear, schematics or rare drops to unlock new Weapon, Armor and Relic recipes (blueprints) and higher-tier affix pools. The Researcher is not a second crafting bench.
- **Hub Blacksmith = the single gear station:** all Weapon, Armor and Relic salvaging, crafting and upgrading happens at the Hub Blacksmith, paid in Credits and components; the Base Forge takes the same role at bases later. This replaces the phase 1 temporary workbench by the tent (section 1) as the place players craft gear.
- **Skill rarity ladder:** Smithing and Alchemy levels map directly to the 5 gear rarities: **Common at 1, Uncommon at 15, Rare at 35, Epic at 60, Legendary at 85**, plus higher upgrade caps, replacing the earlier "gear tiers 2 to 6" wording. Alchemy follows the same ladder for heals, wards and D171 Resource tonics.
