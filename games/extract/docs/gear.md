# Gear: durability, repair, level caps and salvage

> **Status:** approved design (owner, Dec 15 and 16, 2026), mostly not built. **Code today:** `WeaponAffix.luau`, `Weapons.luau`, `Salvage.luau`, `Stash.luau`, plus the newer `GearSlots.luau`, `GearAffixes.luau` and `BlacksmithRules.luau` (D169, D174). **Decisions:** D46, D49, D50, D51, D169, D174. **Checked against:** Bible rev 50.
> Replaces the durability rule in [`weapon-scaling.md`](weapon-scaling.md) section 3 and the durability clause of D14. Research is in [`research.md`](research.md), crafting in [`crafting.md`](crafting.md).

## 1. Durability (D46)

- Every weapon instance stores **remaining durability** (hits), as today (profile v5, D33). Max durability still scales with rarity (D33 multipliers) and the Sturdy or Notched prefixes.
- **Wear:** in code each landed hit costs 1 durability (`Melee.luau`). This records current behaviour; the owner may change it. Equipment (phase 2) will lose durability from hits taken. Numbers are tuned by the sims.
- **At 0 the item breaks but is not removed.** A broken item cannot be equipped or used. It stays in the stash marked broken and can be **repaired** or **salvaged** (section 4). This replaces "0 means broken and removed" (weapon-scaling.md) and "the item is used up" (the `Weapons.luau` header comment, which the code task must update).
- **Research** costs durability only when it fails (15 to 45 % of max by tier, [`research.md`](research.md) section 3). An item with less durability than that chunk can still be researched, but if it fails it is **destroyed permanently**, after a warning the player must confirm.

## 2. Repair (D46)

- Repair belongs at the **Hub Blacksmith**, and later the Base Forge (D174 replaced the temporary workbench).
- **Cost:** components that match the item's materials, plus a small Credit fee. The cost scales with **missing durability** and **rarity**. Repairing a **broken** item costs more (draft: **1.5x**).
- Repair never goes above max durability. Repair time uses the Craft stat inside the existing **-30 % craft-time cap** (progression.md section 3.2).
- Repair cost is a **sink**: `economy_sim` must model repair Credits and repair components before tuning is final (C20).

## 3. Weapon level cap by rarity and quality (D49)

The weapon's own level cap depends on rarity, then quality shifts it:

| Rarity | Base cap | Terrible (-3) | Average (0) | Great (+3) |
|---|---|---|---|---|
| Common | 40 | 37 | 40 | 43 |
| Uncommon | 55 | 52 | 55 | 58 |
| Rare | 70 | 67 | 70 | 73 |
| Epic | 85 | 82 | 85 | 88 |
| Legendary | 100 | 97 | 100 | 103 |

Quality offsets: terrible -3, bad -2, poor -1, average 0, decent +1, good +2, great +3 (the 7-step scale, [`glossary.md`](glossary.md)). An instance with **no quality field** (every found or bought weapon today) counts as **average**. Weapon level still adds 2 % per level above 1 (D33), and the damage ceilings still clamp the result (section 5). Base caps are tunable (owner F5).

### 3.1 Migration rule for existing weapons (owner answer Q2, Dec 16: clamp)

- On load, the sanitizer clamps every instance's level to `cap(rarity, quality)`. Existing weapons have no quality, so they clamp to the **average** cap.
- Today the code cap is 50 for every rarity (`Config.WeaponAffix.MaxLevel = 50`). Uncommon and better already sit under their new caps, so **only common weapons at levels 41 to 50 change: they drop to level 40.** Nothing is refunded; the item keeps its uid, prefixes and durability (durability is re-clamped to the new max).
- The same rule applies to bound, FP-bought and crafted items. It runs in the profile migration that introduces gear quality (see the versions table in [`status.md`](status.md)), with a test: a common level 45 loads as level 40, an uncommon level 50 stays 50.
- Docs that say "level 1-50" (D33, weapon-scaling.md, faction-shops.md, anticheat.md) now point here. Code (`MaxLevel`, `clampLevel`, `sanitizeInstance`) changes in a later code task, not in this docs pass.

## 4. Salvage of broken gear (D50)

- **Unbroken** crafted or bound gear still **cannot be salvaged** ([`loot_layers.md`](loot_layers.md) section 3.2 rule 3).
- **Broken crafted gear** salvages for **50 % of the components it was crafted from** (rounded down, at least 1 of the main material). It has no Credit value. This is not a loop: the item had to wear down to 0 first.
- Broken found (unbound) weapons salvage under the normal 60 % value rule.
- Crafted gear stays **bound with no trader value** until after the economy sim (D48).

## 5. Damage ceilings (D51)

- The ceilings stay for now: **110 per hit** and **under 899 total per weapon** (D33, `KillerSchema` tests).
- **Parked for later** (after the economy and encounter sims): per-rarity damage caps (draft 70 / 85 / 100 / 120 / 140 a hit) and **Blueprint Prestige** (ranks 1 to 3 per blueprint, paid in components, an essence and Fusion FP; each rank +1 quality score, +2 weapon level cap, +3 % stats). Nothing here is built or listed.

## 6. New instance fields (spec before code, C9)

*Status (rev 50):* these fields are still planned for catalog weapons. The newer gear pieces are saved separately in `Stash.luau` as `ownedGear` and `equipped`, with `uid`, `slot`, `base`, `rarity`, `itemLevel`, `seed`, `durability` and `affixes`. Gear drops are off (`GearSlots.DropsLive = false`).

| Field | Type | Clamp in `sanitizeInstance` |
|---|---|---|
| `broken` | boolean | true only when durability is 0 |
| `quality` | 0 to 6 (terrible to great) | clamp 0 to 6; missing means average (3) |
| `suffix` | suffix id or nil | drop unknown ids |
| `crafted` | boolean | crafted implies bound |
| `parts` | list of component ids | drop unknown ids; 2 or 3 entries |
| `blueprint` | weapon family id | must be a known family |

Bound items already skip the "catalog rarity +2" clamp, so crafted gear (always bound) can be any rarity. [`anticheat.md`](anticheat.md) lists the clamps.

## 7. Equipment beyond weapons (G12)

D169 adds **Weapon, Armor and Relic** slots (`GearSlots.luau`, three base pieces each), and D174 puts all three at the Hub Blacksmith. The rules on this page apply to them as the two gear systems are brought together.
