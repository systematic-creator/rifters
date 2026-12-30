# Weapon scaling, levels and prefixes

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](DECISIONS.md). Building waits for signed-off specs.
>
> - **D302 Conversion keeps saved stats.** *Lead interpretation, pending owner change:* weapon conversion (D224) **never lowers saved stats**. The D49 level clamp **applies only to new upgrades**, not to existing weapons on load. Converted items also stay wieldable by their current owners despite the D199 Combat gate.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D224 One gear system.** **Convert all weapons** to the new gear system. Replaces Bible 3.6's note that existing weapon instances stay as they are. Item ids stay permanent (D15). *Lead interpretation, pending owner change:* the migration must not lose or weaken saved items. *(2026-12-29: see D302.)*
> - **D232 Higher damage cap against mobs.** The combined damage cap is an exception to the caps kept by D169. **Owner decision D380 (2026-12-30):** **+25% against regular enemies (mobs and elites)**; bosses, quest bosses and region bosses stay at **+15%**, and the damage-taken cap is unchanged. D232's earlier "mobs only" wording and pending lead interpretation are superseded by D380.

Weapons are no longer a single catalog stat block. Each weapon **instance** has a
**rarity**, an **item level** (capped by rarity and quality: 40 / 55 / 70 / 85 / 100, plus or minus 3, D49, [`gear.md`](gear.md) section 3) and zero to two **prefixes**, rolled on the server
when it is created. Those fields scale damage and durability, change swing and utility,
and are what the player sees as a name like "Keen Fire Axe".

This is the contract (decision **D33**). > **Now bosses (D67, D69):** the "killers" below are bosses. Elites fall after 1 or 2 knockdowns; bosses, quest bosses and region bosses revive 1, 2 or 3 times. The weapon caps below still hold against one bar.

Weapons stay an escape tool (D14): a single
instance must not empty two knockout bars and must not one-shot a killer. The D31
knockout loop and its caps are unchanged. Owner request t38u; the numbers below are
the defaults already told to the owner, filled in where a choice was needed.

Read this before claiming OT-067 to OT-073. Do not edit in-flight client UI files
(`Device.luau`, `HubHud`, `LoadingScreen`, or the OT-062 / OT-063 / OT-066 grid work)
except the narrow tooltip hook in OT-072 once the grid has landed.

## 1. Why this exists

Today every Fire Axe is identical: `Weapons.luau` is keyed by item id, the stash is a
`{ [itemId]: count }` bag, and durability is remembered only for the current raid
(`Melee.wear`, resets on a new raid). A catalog Fire Axe deals 40 damage with a 1.4 s
swing. Against the Masked Slasher (900 HP, 12 HP/s regen) that is **39 hits to empty
one knockout bar** — the regen during each 1.4 s swing eats 16.8 HP, so the net is
only 23.2 a hit. A Crowbar is worse (107 hits). That is too long for a fight the
owner wants to scale into.

D33 does three things: it gives each weapon a rolled identity, it retunes the Fire Axe
(and the frail Killer Doll) so a basic rare axe is about **19 hits per bar**, and it
puts hard caps on the top end so a level-50 legendary still needs a handful of hits
and a second weapon (or a team) to finish a killer (D31, four bars).

## 2. The three axes

### Rarity (instance, not just the catalog)

Every weapon in `ItemDb` still has a **catalog rarity** (Crowbar common, Fire Axe rare,
Ritual Dagger epic). A dropped or granted instance is **at least** that rarity, and may
roll up depending on the source (section 6). Shop-bought and tutorial weapons stay at
catalog rarity.

| Instance rarity | Damage and max-durability multiplier |
|---|---|
| common | 1.00 |
| uncommon | 1.15 |
| rare | 1.30 |
| epic | 1.50 |
| legendary | 1.75 |

These are the values already offered to the owner (the "in between" uncommon / rare /
epic steps).

### Item level (cap by rarity and quality, D49)

```
levelMult = 1 + 0.02 * (level - 1)
```

Level 1 is 1.00, level 50 is 1.98. Combined multiplier is `rarityMult * levelMult`,
applied to **damage** and **max durability** (then the caps in section 5). Stun,
range and base swing time do not scale with rarity or level; prefixes can change them.

Level comes from the **source**, not from the player or the client:

| Source | Level band (inclusive, uniform integer roll) | Notes |
|---|---|---|
| World / container loot | `lootLevel` .. `lootLevel + 8` | Map `lootLevel` defaults below |
| Mob drops | `lootLevel` .. `lootLevel + 3` | Low. Rarity may not exceed uncommon (D30: mobs do not drop epic or legendary) |
| Killer final-death loot | `lootLevel + 10` .. `lootLevel + 20` | High |
| Convergence rewards | 40-50 | Highest |
| Faction / hub shop | fixed by the offer's faction tier (1 → 1, 2 → 6, 3 → 12, 4 → 18, 5 → 24) | Catalog rarity, **no prefixes** |
| *D34 note* | General Store weapons are level 1. Faction exclusive offers (`faction-shops.md`) use the tier's shop level (or the offer's own `level`) with the offer's fixed `rarity` and `prefixes` (never rolled), and the instance is `bound` | |
| Tutorial starter Crowbar | 1 | Common, no prefixes |

There is no `lootLevel` on maps today. Defaults, used when the manifest omits the
field: Forest Cabin **1**, Slasher Town **5**, Dust Creek **7**. Later maps set
`manifest.lootLevel` explicitly. A missing or out-of-range value falls back to 1.

### Prefixes

| Instance rarity | Prefixes |
|---|---|
| common | 0 |
| uncommon | 20 % chance of 1, otherwise 0 |
| rare | 60 % chance of 1, otherwise 0 |
| epic | 1 guaranteed |
| legendary | 2 guaranteed, from **different conflict groups** |

Rolled prefixes are unique (never two of the same id). The table is data in the
pure rules module; adding one later should not need a framework rewrite.

| Id | Name | Group | Effect (13+, no gore) | Themes (weight bias) |
|---|---|---|---|---|
| `keen` | Keen | swing | Swing time × 0.85, floored at `MinSwingTime` (0.55 s; still around the 0.6 s hit invulnerability) | any |
| `heavy` | Heavy | stun | Stun × 1.40 | any |
| `sturdy` | Sturdy | durability | Max durability × 1.25, applied before the total-damage cap | any |
| `searing` | Searing | dot | 8 fire damage over 3 s on a killer or mob that was hit. Refresh duration, do not stack ticks. **Cannot empty a knockout bar or kill a killer** (floors the killer at 1 HP); may kill a mob | any |
| `silent` | Silent | noise | Swing noise 30 → 12 studs | any |
| `luminous` | Luminous | light | A 10-stud pale `PointLight` on the grip while held (one light, primitive). Dimmer than a flashlight: it does **not** count as `sightLit` for killer senses | any |
| `swift` | Swift | move | While held, walk +1.5 and sprint +1.5, set on the server so anti-cheat uses the new WalkSpeed. Caps: walk ≤ 14, sprint ≤ 22 | any |
| `hexed` | Hexed | damage | +12 % damage against killers only (not mobs), applied before `MaxWeaponDamage` | horror |
| `warding` | Warding | control | On a killer hit, 20 % slow for 2 s (refresh, no stack) | horror |
| `notched` | Notched | durability | Max durability × 1.15, does not stack with Sturdy (same group) | western |
| `assay` | Assay | value | Trader / faction sale value × 1.25 | western |
| `gilded` | Gilded | value | Sale value × 1.20; a slight gold tint on the grip | fantasy, Convergence |

Theme bias: on a matching-genre map the themed prefixes are twice as likely; they can
still appear elsewhere at normal weight. "Horror" fits Slasher Town and Forest Cabin,
"western" fits Dust Creek. All names and effects are 13+ (burn and light, no blood).

## 3. Instance data, profile v5 and migration

Today `profile.stash`, `profile.loadout`, `raid.items` and every backpack are
**counts** (`{ [itemId]: number }`). Weapons have `stack = 1` but two Crowbars are
still `crowbar = 2`. That cannot store rarity, level or prefixes, and it makes
`UseItem("fire_axe")` ambiguous once two axes differ.

### Shape

Stackable (non-weapon) items stay as counts. Weapons live in a sibling **gear** list.
`Stash.Version` becomes **5**. Profile v4 remains reserved for Convergence
(`hub.evolution`, D29 / OT-043). `sanitize` is additive: a v3 record can jump to v5
(gear added; `hub` left for OT-043); a v4 record keeps `hub` and gains gear. OT-043
must not wipe an unknown `gear` field (existing rule: sanitize never drops a known
field).

```lua
-- profile.gear and raid.gear are arrays of:
{
  uid = "g_01k4ab9c",   -- server-issued, [a-z0-9_], 4-24 chars, unique in the profile
  id = "fire_axe",      -- catalog ItemDb / Weapons id
  rarity = "rare",      -- instance rarity
  level = 12,           -- 1 .. cap(rarity, quality), gear.md section 3
  prefixes = { "keen" },-- 0-2 valid ids, unique groups
  seed = 184726391,     -- the server roll seed (audit); stats are not re-derived from it on load
  durability = 11,      -- remaining hits, 1 .. maxDurability (0 means broken: kept and repairable, D46)
}
```

`profile.loadoutGear` is an array of uids that must all exist in `profile.gear`.
`Stash.beginRaid` **moves** those instances from `profile.gear` to `raid.gear` (same
as counts leaving the stash). A checkpoint clones `raid.gear`. Extract moves them
back to `profile.gear`. Death, MIA and leaving discard `raid.gear`. A crash or
shutdown recover (D18) returns checkpointed gear with the counts, idempotently.

**Durability is now persistent on the instance.** D14 said "durability resets between
raids in v1" because there was nothing to store it on. Once a Sturdy level-20 axe
exists, wiping its wear every raid would make that axis meaningless. **Revised (D46):** breaking no longer
removes the item; it stays broken and repairable ([`gear.md`](gear.md)). Shop-bought and newly dropped weapons start at full max durability.

Computed combat stats (damage, swing, stun, max durability) are **never stored**.
They are derived from `id + rarity + level + prefixes` by the pure module. Sanitize
may clamp or drop fields; it must never raise rarity, level, durability or add a
prefix.

### Migration (existing profiles)

For every weapon id in `stash`, `loadout` or `raid.items` counts, emit that many
instances (stable order: sort ids, then emit 1..n) with:

- catalog rarity, level 1, no prefixes, full catalog durability, a fresh uid, `seed = 0`

Then remove those weapon ids from the count tables. Two stored Crowbars become two
plain common level-1 Crowbars. The tutorial starter kit, if granted after this ships,
is created the same way (not as a count). Idempotent: if `profile.version >= 5` and
`gear` is already a table, do not convert counts again (a later leftover weapon
count is still converted one-for-one so nothing is stranded).

### Remotes (server-authoritative)

The client never sends rarity, level, prefixes, seed or max durability. `Swing`
stays a no-argument request. Pickup prompts are already server-owned: the pickup
part is created by the server with the instance payload (attributes or a
server-side id); `onPickup` copies that payload into the backpack.

Existing remotes that name an `itemId` plus a count need a uid when the item is
gear. Stay inside the 4-argument cap:

| Remote | Change |
|---|---|
| `UseItem` | Still one string. If it is a gear uid, equip that instance. If it is a weapon catalog id, equip the matching instance with the lowest uid (compat until the grid sends uids). Stackables unchanged |
| `DropItem` | `itemIdOrUid, count`. A uid drops that one instance (`count` ignored). Counts unchanged |
| `Sell` / `FactionSell` | Same: a uid sells that instance at `instanceValue` |
| `SetLoadout` | Keep the count form for stackables. Add a uid form (third argument `uid` + a count of 0/1, or a small `RemoteArgs.shallowTable`) so a specific axe can be packed or unpacked |
| `Buy` / `FactionBuy` | Unchanged arguments; the server **creates** a new instance (catalog rarity, shop level, no prefixes, full durability, fresh seed) |

A malformed uid is `bad_args`. A uid the player does not own is a silent no-op (not
a flag): a stale grid is normal after a sale or a break.

Quest progress (`extract_items`, `deliver_items`) still keys by catalog id: any
instance of that weapon counts as 1. A deliver claim consumes the **lowest-value**
matching instance (ties: lowest uid) unless the player has selected one (v1: lowest
value is enough).

## 4. Rolling (server only)

A pure `rollWeapon(catalogId, source, mapId, lootLevel, rng, config)` returns a
complete instance (except uid, which the server issues). It:

1. Starts at catalog rarity and rolls upgrades by source (clamped at legendary, and
   never below catalog). World: 80 % stay, 18 % +1, 2 % +2. Mobs: stay, cap uncommon.
   Killer final-death: 50 % stay, 35 % +1, 15 % +2. Convergence: if the granted item
   is already legendary, stay; if epic, 50 % chance to upgrade. Shop / tutorial: no
   upgrade.
2. Rolls level uniformly in the source band (section 2).
3. Rolls prefix count from instance rarity, then picks that many prefixes without
   repeating a conflict group, with theme weight bias for the map's genre.
4. Sets durability to `maxDurability` after caps, and stores the seed the rng used
   (or a seed the caller passed in; tests pass a seeded rng).

`LootSpawner` / `LootTables` keep rolling **catalog ids** as they do today. After a
weapon id is chosen, the server calls `rollWeapon` and stamps the pickup with the
instance. Non-weapon loot is unchanged (still counts). Killer final-death and
Convergence grants go through the same helper with their source tags.

## 5. Caps and the 39-hit problem

### What 39 hits is

Simulated with the current Fire Axe (40 damage, 1.4 s) against a stage-0 Masked
Slasher (900 HP, 12 HP/s), using `interval = max(swingTime, KillerHitInvulnerability)`
and regen between hits: **39 hits**. The same axe empties the Killer Doll (380 HP,
4 HP/s) in 11 hits. Catalog D16 still holds because `8 × 40 = 320 < 380`.

Raising damage enough to make a mid-game axe feel good **and** scaling durability by
the same multiplier would break D16 against the Doll, and a raw level-50 legendary
Fire Axe would be `48 × 1.75 × 1.98 ≈ 166` damage if we also retune the base — not a
one-shot of a 900 HP bar, but far too close on a 380 HP Doll, and `durability ×
damage` would exceed several bars.

### Catalog retune (applied in OT-070, with the caps)

| Weapon | Today | After D33 | Why |
|---|---|---|---|
| Fire Axe | 40 dmg, 1.4 s, 8 dur | **48** dmg, **1.15** s, 8 dur | Cuts empty swing-regen; a rare L1 axe lands around 19 hits, not 39 |
| Crowbar | 18 / 0.8 / 14 | **22** / 0.8 / 14 | Still an escape / stun tool, not a knockout weapon |
| Nail Bat, Machete, Ritual Dagger | unchanged | unchanged | Dagger stays a stun tool; the others are mid weapons and scale with rarity/level |

**Killer Doll `health` 380 → 500** (regen stays 4). It remains the frailest killer
(Clown is 700). The catalog Fire Axe product becomes `48 × 8 = 384 < 500`, so D16
still holds on **base** data. The old 380 value existed so a Machete (360) could not
quite solo it; 500 keeps that idea once instances scale.

Killer regen is **not** changed in this pass (a wide D31 retune is out of scope).
The feel improvement comes from the Fire Axe retune plus rarity/level.

### Instance caps (all after prefixes)

| Cap | Value | Why |
|---|---|---|
| `MaxWeaponDamage` | **110** | After rarity, level and Hexed. A stage-0 Doll (500 HP) still takes **5** hits at this cap (with its 4 HP/s regen and a 1.15 s swing). Nothing one-shots a killer |
| Minimum hits to empty any **stage-0** bar | **5** | Includes the Doll. Tests fail a stat block that would do it in 4 |
| One instance's **total** damage (`maxDurability × hitDamage`) | **< 900** (Masked Slasher base health) | One weapon cannot empty two knockout bars. If the scaled durability would exceed this, durability is clamped down. A legendary Fire Axe at the damage cap therefore has at most 8 hits of life (`floor(899 / 110)`) |
| Catalog D16 | still `baseDurability × baseDamage <` each killer's **base** health | Escape-tool rule for the unscaled data files |
| D31 | unchanged | Buffed killer `runSpeed` cap 19, buffed killer damage cap 80. Weapon caps do not relax those |
| Searing | cannot take a killer to 0 | DoT is pressure and anti-regen, not a hidden knockout |
| Swift | walk ≤ 14, sprint ≤ 22, server-set | Anti-cheat keeps using the server WalkSpeed |

### Hits-per-bar targets

Reference: Masked Slasher stage 0, 900 HP, 12 HP/s, no prefixes, Fire Axe unless
noted, after the catalog retune and caps. These are the numbers OT-070's tests
should land on (allow ±1 hit for rounding).

| Weapon profile | Effective damage | Hits to empty the bar | Role |
|---|---|---|---|
| Common L1 Crowbar (starter / shop T1) | 22 | ~73 | Escape and stun, not a knockout plan |
| Uncommon L1 Nail Bat or Machete | ~28-39 | ~28-40 | Last-resort mid weapons |
| **Rare L1 Fire Axe** (shop T3, catalog floor) | 62 | **19** (was 39) | The "I brought an axe" baseline |
| Rare L10-15 Fire Axe (town world / early killer band) | 74-80 | **14-15** | Typical found axe |
| Epic L20-25 Fire Axe (killer final-death band) | 99-107 | **10-11** | A serious fight tool |
| Legendary L30-50 Fire Axe (top killer / Convergence) | 110 (cap) | **9-10** | Ceiling. Further level mostly buys value, leftover durability up to the 900 total cap, and prefixes |
| Floor vs the Doll (500 HP) at the damage cap | 110 | **5** | Hard floor |

Past the damage cap, two legendary axes of different levels are distinguished by
**prefixes**, remaining durability (clamped), and sale value, not by more raw
damage. That is accepted: it is what keeps the Doll and the "one bar per
weapon" rule intact.

D16 vs a **full D31 finish** (about 4 950 HP of Slasher bars) is never in reach of
one instance. A team, several weapons, or several lives of the same killer are
required to finish.

## 6. Pricing

```
instanceValue = round(item.value * rarityMult * levelMult * prefixValueMult)
```

`prefixValueMult` starts at 1, then Assay × 1.25 and/or Gilded × 1.20 (they are in
the same conflict group, so at most one applies). Other prefixes do not change
price.

- The **trader** pays `instanceValue`.
- A **faction sale** uses `instanceValue` for Credits and for FP (`cpPerCoin`).
- A **hub / faction shop** creates a catalog-rarity, no-prefix instance at the
  offer's shop level. The Credit price is `round(offer.price * levelMult(shopLevel))`.
  Existing offer prices stay as the level-1 baseline and already meet the "weapons
  at least 2× sell value" rule at level 1; the level multiply keeps shop axes from
  undercutting found ones. FP prices are unchanged (they already gate the dagger).

Worked values (Fire Axe catalog `value = 140`): rare L1 → 182; rare L15 → 233;
epic L25 → 311; legendary L50 → 485 (plus Gilded, 582). Still under a Gold Bar
(500) until the very top, and well under a day's Credit income (~4 300-5 100). A
Ritual Dagger at legendary L50 is about 1 455, in legendary-item territory. OT-073
must re-run the economy sim and flag a >10 % Credits/raid rise or a median tier-day
shift of more than 1 (same bands as the knockout pass).

Shop and trader UIs show the **instance** price, not the catalog price.

## 7. Display (for the grid inventory)

OT-063 is building a rarity-coloured slot grid and an inspect popup
(`docs/ui-style.md`, D32). This work provides a **pure display helper** so that
grid can show instanced weapons without inventing names or colours.

```lua
WeaponAffix.display(instance, itemDb, config) -> {
  title = "Keen Fire Axe",     -- prefixes in roll order, then the catalog name
  rarity = "rare",             -- instance rarity
  color = { 80, 140, 255 },    -- ItemDb.Rarities[rarity].color (D32 tokens)
  level = 12,
  short = "Keen Axe L12",      -- for the raid weapon chip
  lines = {
    "Damage 58",
    "Stun 60",
    "Swing 1.00s",
    "Durability 7/11",
    "Keen: 15% faster swings",
    "Value 233C",
  },
}
```

Two prefixes are written back-to-back: "Keen Heavy Fire Axe". The inspect popup
(OT-063's item popup, restyled in OT-072 once the grid has merged) shows the title
in the rarity colour, a level chip, the stat lines, and the prefix lines. The
slot itself uses the instance rarity tint, the item icon (OT-065, catalog id), and
no count badge (weapons never stack). The raid weapon chip uses `short`.

OT-072 is the only listing allowed to touch `InventoryGrid.luau` / the weapon chip,
and only after OT-063 has merged. It must not rewrite the grid, and must not edit
`Device.luau`, `LoadingScreen`, or an in-flight `HubHud`.

## 8. Melee, durability and prefix runtime

`Melee` looks up stats with `WeaponAffix.stats(instance, Weapons, config)` (damage,
stun, swingTime, range, maxDurability, noiseRadius, moveBonus, lightRadius, dot,
slow). Wear is applied to `instance.durability`, published on the player
(`Weapon`, `WeaponUid`, `WeaponDurability`, `WeaponLevel`, `WeaponRarity`) for the
chip. Breaking removes that instance from `raid.gear` (not "one fire_axe from a
count").

Prefix effects that are just numbers (Keen, Heavy, Sturdy, Notched, Hexed, Assay,
Gilded) live entirely in the pure module. Runtime effects (Searing, Silent,
Luminous, Swift, Warding) are OT-071: server DoT and slow, `Noise.emit` radius,
one grip light, server WalkSpeed while equipped. No new remotes. No uploaded
assets.

## 9. Anti-exploit

- Every roll and every stat is server-side. The client cannot name a rarity, a
  level, a prefix or a seed that the server will trust.
- Sanitize clamps level to 1-50, rarity to a known value **at least** the catalog
  floor and **no higher than stored**, prefixes to known ids in different groups
  (drop extras), durability to 1..computed max, uid charset and uniqueness. A
  tampered record is weakened or dropped, never improved.
- Pickup range, prompt cooldowns and `Swing` validation are unchanged (D19).
- Swift's higher sprint is the server WalkSpeed; do not special-case anti-cheat
  tolerances.
- Seed is stored for audit and for tests; a later rules change must **not**
  rewrite existing instances from their seed.

## 10. What does not change

- The five catalog weapons and their ids. No new ItemDb weapon ids in this pass. (D34 later adds seven faction-exclusive weapon ids; see `faction-shops.md`.)
- `Swing` as a no-argument request. Stun immunity and "no stun-lock".
- The D31 knockout loop, quest drive-off rules, and killer buff caps.
- Stackable loot, mob loot rarity rules (no epic/legendary from mobs), and
  non-weapon counts.
- Profile v4 / Convergence shape (OT-043).

## 11. Implementation order

1. **OT-067** (high) — pure `WeaponAffix` (or `WeaponScaling`) module, `Config.WeaponAffix`, tests (multipliers, caps, rolls, display, value, migration of a counts bag in isolation).
2. **OT-068** (high) — profile v5, `gear` on stash / loadout / raid, sanitize migration, trader and shop pricing, remotes that take a uid.
3. **OT-069** — server rolling at loot spawn, killer and Convergence grants, pickup payload.
4. **OT-070** — Melee and durability use instance stats; catalog retune (Fire Axe, Crowbar, Doll health); hits-per-bar tests.
5. **OT-071** — runtime prefix effects (DoT, light, move, noise, slow).
6. **OT-072** — tooltip / title / weapon chip hook into the grid, after OT-063.
7. **OT-073** — economy sim pass and a paste into `economy.md`.

## 12. Config.WeaponAffix keys

Later tasks must not rename these:

```
RarityMult = { common = 1.00, uncommon = 1.15, rare = 1.30, epic = 1.50, legendary = 1.75 }
LevelBonusPerLevel = 0.02
MinLevel = 1
MaxLevel = 50
MaxWeaponDamage = 110
MinHitsPerBar = 5
MaxInstanceTotalDamage = 899   -- < Masked Slasher base health
MinSwingTime = 0.55
PrefixChance = { common = 0, uncommon = 0.20, rare = 0.60, epic = 1, legendary = 2 }
-- uncommon/rare chances are "chance of 1"; epic/legendary are guaranteed counts
ShopLevelByTier = { 1, 6, 12, 18, 24 }
DefaultLootLevel = { forest_cabin = 1, slasher_town = 5, dust_creek = 7 }
MobLevelExtra = 3
WorldLevelExtra = 8
KillerLevelPad = 10
KillerLevelExtra = 20
ConvergenceLevelMin = 40
ConvergenceLevelMax = 50
KeenSwingMult = 0.85
HeavyStunMult = 1.40
SturdyDurabilityMult = 1.25
NotchedDurabilityMult = 1.15
HexedKillerDamageMult = 1.12
SearingDamage = 8
SearingSeconds = 3
WardingSlowFactor = 0.80
WardingSeconds = 2
SilentNoise = 12
LuminousRadius = 10
SwiftWalk = 1.5
SwiftSprint = 1.5
SwiftWalkCap = 14
SwiftSprintCap = 22
AssayValueMult = 1.25
GildedValueMult = 1.20
WorldUpgradeStay = 0.80
WorldUpgradePlus1 = 0.18
KillerUpgradeStay = 0.50
KillerUpgradePlus1 = 0.35
ConvergenceEpicUpgrade = 0.50
```

(`WorldUpgradePlus2` and `KillerUpgradePlus2` are 1 minus the two listed chances.)

## 13. Open questions

1. **Killer Doll at 500.** Needed so the Fire Axe retune and the 110 damage cap still
   honour "min 5 hits" and catalog D16. Confirm, or keep 380 and accept a lower
   damage cap (which flattens epic/legendary earlier).
2. **Persistent durability.** The default is to keep remaining hits on the instance
   across raids. Revert to "full repair between raids" if that feels better in
   playtest (simpler, weaker Sturdy).
3. **Should stun scale with rarity/level?** The default is no (Heavy is the stun
   axis) so a high-level Crowbar does not become a Ritual Dagger.
4. **OT-043 vs v5.** If Convergence lands first as v4, v5 is additive. If v5 lands
   first, OT-043 must keep `gear`. Flag a conflict in the PR if sanitize order is
   messy.

Resolved with the owner (t38u and the approved defaults): rarity multipliers
1.00 / 1.15 / 1.30 / 1.50 / 1.75; level 1-50 at +2 % per level; prefix counts as
in section 2; the seven example prefixes plus the themed set above; hard caps so
weapons stay an escape tool under D14 and D31.
