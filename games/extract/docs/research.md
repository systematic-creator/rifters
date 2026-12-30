# Research: the Researcher, slots and blueprints

> **Rev 50 update (2026-12-29):** D174 (unified crafting) replaces parts of this page. The Researcher handles blueprint and affix discovery: players turn in salvaged gear, schematics or rare drops to unlock Weapon, Armor and Relic recipes and higher-tier affix pools. The Hub Blacksmith, and later the Base Forge, is the single station for salvaging, crafting and upgrading that gear. See [Bible 3.18](../../../docs/bible/03-9-research-crafting-classes.md).


> **Status:** design only (approved by the owner Dec 13 to 15, 2026). **Code today:** none (planned `ResearchRules.luau`, a `research` profile block). **Decisions:** D47, D52, D53. **Checked against:** Bible rev 15, main e21d7b7.
> Gear rules are in [`gear.md`](gear.md), crafting in [`crafting.md`](crafting.md), the tent's place in the hub in [`hub.md`](hub.md).

## 1. The Researcher

- A hooded NPC in a tent on the seam between Rustline (formerly Sundown Flats) and Lumenwild ([`hub.md`](hub.md) section 3). He belongs to **Fusion**, the first of three hidden factions ([`factions.md`](factions.md) section 6). He tells the player he works for Fusion **after 3 successful researches**.
- **Guidance:** after the first extraction that brings back gear the player has not researched, the server sets a guide target, a toast says the find looks worth studying, and the beam leads to the tent (at most 3 times; it clears when the player talks to him). Until research ships, he only says "come back soon" and the guide stays off.

## 2. Research slots

| Slot | Unlock | State |
|---|---|---|
| 1 | Base | build in phase 1 |
| 2 | Fusion contribution rank (draft: rank 2) | build in phase 1 |
| 3 | Premium | **on hold** (D53) |
| Speed-ups | Premium currency | **on hold** (D53) |

Slots are a list in the data, so a third slot needs no migration later. No purchase path, Robux field or UI is built. D7 (no paid boosts) stands until the owner amends it.

## 3. Time, fail odds and durability loss (approved draft, the sim tunes it)

| Tier (rarity) | Time | Fail odds | Durability lost on fail |
|---|---|---|---|
| Common | 10 min | 5 % | 15 % of max |
| Uncommon | 30 min | 10 % | 20 % of max |
| Rare | 2 h | 18 % | 25 % of max |
| Epic | 6 h | 28 % | 35 % of max |
| Legendary | 16 h | 40 % | 45 % of max |

- The server stores `doneAt = now + duration` and research **keeps running offline** (server time only).
- Fail odds never go below 2 % or above 40 % after modifiers. Time can shrink with the Craft stat inside the -30 % craft-time cap.
- **Success:** a permanent blueprint for that weapon family, and the item comes back **unharmed**.
- **Fail:** the item comes back with the chunk of durability lost.
- **Too worn:** if the item's durability is below its chunk, research is still allowed after the prompt "This item is too worn. If this research fails, it will be permanently destroyed." The player must confirm. Items with enough durability skip the prompt.

### 3.1 Mitigations (approved set)

| Id | Effect |
|---|---|
| M1 Safe first | The first research of each weapon family at common tier cannot fail. |
| M2 Pity counter | Each failure adds 3 points of protection to the next research of that tier, up to 12. Resets on success. |
| M5 Repair credit | On a fail the durability chunk is 25 % smaller (a rare fail costs 19 % instead of 25 %). The smaller chunk also sets the "too worn" line. |
| M7 Class affinity | Great or good affinity for the item's category: -3 or -2 points of fail odds; bad or terrible: +1 or +2. |

M3 (essence stabilizer), M4 (duplicate study) and M6 (Fusion perk) are optional later additions.

## 4. Blueprints

- **Blueprints are discovered through the Researcher** (D174 widened D47's research-only rule to salvaged gear, schematics and rare drops), one per weapon family, and are **permanent** (never consumed). The blueprint keeps the best tier researched.
- Contracts and questlines **no longer give blueprints** (C14). Where base_plots.md and quests.md promised "blueprints", they now give **recipes** (station recipes for consumables and decor) or materials. See [`glossary.md`](glossary.md).
- What can be researched: found, unbound weapon instances. Faction-bought and other bound items cannot be researched (draft). Phase 1 is melee only.

## 5. Data (profile, see the versions table in [`status.md`](status.md))

- `research = { slots = { { uid, tier, startedAt, doneAt } }, blueprints = { [familyId] = { tier, prestige } }, pity = { [tier] = n }, successes = n }`
- `fusion = { cp, spent, revealed, day = { key, cp } }`
- A record from an older version gets empty blueprints, no research and zero Fusion FP.
- Actions go through the existing hub request pattern (`research_start`, `research_collect`), rate-limited and validated on the server. No new remote.

## 6. Fusion FP (D52)

Small FP per successful research and per rare-material hand-in, **capped at 60 a day**, spent **only at the Researcher** on special gear. Fusion FP is **not** multiplied by the class genre matrix, never counts toward the seven factions' ranks, hub stages or the Convergence unlock.

## 7. Checks before it ships

- Lune tests for the timer, the fail roll with each mitigation, the durability chunk and the too-worn destruction path (with the prompt confirmed).
- `economy_sim`: research failures and repairs as sinks; Credits per day in tier 1 within +3 %.
- A phone and Xbox check of the research panel and the warning prompt.
