> Part of the [Game Bible](../GAME_BIBLE.md) (revision on the index page). Edit the chunk, then bump the revision and add a decision-log line as section 0 says.

## 3. Systems (continued)

### 3.5 Containers and searching

- Searchable furniture: drawer, cabinet, crate, locker, toolbox, fridge, safe, cash box, and the opt-in fantasy reliquary chest (`shared/ContainerTypes.luau`, `docs/containers.md`). At most 7 opaque parts each, no Neon, no lights, each with an opened look.
- Placement is map data (`containers` in the manifest) and **sits on an existing `EX_LootSpawn`**: containers move loot indoors, they **add no loot** (economy unchanged).
- Search is a hold on a "Search" prompt (keyboard E, gamepad X, touch tap-and-hold). **The server times the hold** and refuses short, stale or far finishes; one search per container; a 0.75 s per-player cooldown. A finished search rolls the table on the server, opens the model and makes a small noise.
- Client feedback (OT-118): shake and dust while holding, a puff on open, loot pops in. Scales down with graphics level; none on minimal.
- Design intent (owner t57u): houses and shelters should feel lived-in and **searchable**, with realistic layouts that **never block a doorway** (t62u). A test enforces clear doorways on maps that have been reworked.

### 3.6 Loot and rarity

- Item ids are **permanent**; renames go through `ItemDb.Aliases` so nobody's stash disappears (D15). Values sit in rarity bands (tested). Rarities: common, uncommon, rare, epic, legendary; colours in `ItemDb.Rarities` and **only used for loot and loot UI**.
- Each item has a **small part-built world model** (`shared/LootModels.luau`, at most 6 model parts, no Neon, lights, meshes or asset ids) so loot reads as the thing it is, not a glowing cube. Gear drops follow the same rule. Models must stay readable when effects are off on minimal graphics. Items also have generated icons (`art/item-icons/`, `ItemIcons.luau`).
- Loot tables are per map (`defaultLootTable`, `lootTableOverrides`), with horror keepsakes, western goods and generic supplies. Every non-consumable item must be findable somewhere (tested).
- **Loot layers (D55): three world layers** (general, genre, map) **plus two drop-source pools** (mob and boss, the `killer` pool in code, D67) and **base components** (14 components, such as Cloth, Lumber and Scrap Metal, plus 5 genre essences; "Scrap" means Scrap Metal, D123) that items salvage into. Salvage is worth at most 60 % of selling, and nothing bought can be salvaged for profit. `docs/loot_layers.md`.
- **Material-matched costs (D183, rev 50):** stations, upgrades, decorations and other builds cost materials that match what they are made of. The exact split is pending the owner.
- **Regional materials (D184, rev 50):** each region and Realm favours certain materials, so players have a reason to explore. Each Realm also has rarer genre-specific materials, and even rarer materials come from particular regions, mobs or bosses. Tune drops on the composed result of the layers. Today essences come only from salvaging some found items; their boss-table rows have weight 0 (`docs/loot_layers.md`).
- **Boss loot by tier (D71, design):** loot improves from elite to boss to region boss, within the D31 farm caps (shares in D105, checked by the economy sim); region bosses guard their genre's legendary. The western legendary is the **Golden Railroad Spike** (1,250 Credits, D126), guarded by the Trapper (D101). `docs/bosses.md` section 5.
- Loot on the ground gets a rarity-coloured glow (uncommon and up), epic and legendary a short beam (OT-105).
- **Equippable gear and loot rarity (D169, rev 39):** loot shifts from mostly sellable Credits items toward **equippable gear** in three slots: **Weapon**, **Armor** and **Relic**. Gear rolls a rarity tier (**Common, Uncommon, Rare, Epic, Legendary**) and random stat affixes such as **+Crit**, **+Haste**, **+Life on Hit** and **+Realm Damage**, on the server. Gear power feeds into the existing combined caps (3.15). Existing weapon instances, item ids and `ItemDb.Rarities` stay as they are; new gear builds on them.
- **Stealth gear affixes (D170, rev 40):** the Weapon, Armor and Relic affix pool also includes **-Noise**, **+Ambush Damage** and **+Crouch Speed**, so players can gear a dedicated stealth loadout. Stealth affixes stay inside the combined caps (3.15), and bonus rare-cache loot from the Stealth skill (3.15) stays inside the economy caps and slow faction pacing.
- **Resource affixes (D171, rev 41):** loot affixes, consumables and cross-genre items that boost a class resource reference **one shared Resource stat** (for example Max Resource, Resource Regen / Gain) instead of one stat per class flavor, so gear and tonics work for every class without affix bloat. They stay inside the combined caps (3.15).
- **Rift Challenge rewards (D173, rev 42):** optional Rift Challenges pay loot that scales with the challenge's rarity (3.1), inside the combined caps and slow faction pacing (3.15).
