> Part of the [Game Bible](../GAME_BIBLE.md) (revision on the index page). Edit the chunk, then bump the revision and add a decision-log line as section 0 says.

## 3. Systems (continued)

### 3.5 Containers and searching

- Searchable furniture: drawer, cabinet, crate, locker, toolbox, fridge, safe, cash box, and the opt-in fantasy reliquary chest (`shared/ContainerTypes.luau`, `docs/containers.md`). At most 7 opaque parts each, no Neon, no lights, each with an opened look.
- Placement is map data (`containers` in the manifest) and **sits on an existing `EX_LootSpawn`**: containers move loot indoors, they **add no loot** (economy unchanged).
- Search is a hold on a "Search" prompt (keyboard E, gamepad X, touch tap-and-hold). **The server times the hold** and refuses short, stale or far finishes; one search per container; *(amended 2026-12-29, D247: personal loot per squad member)* a 0.75 s per-player cooldown. A finished search rolls the table on the server, opens the model and makes a small noise.
- Client feedback (OT-118): shake and dust while holding, a puff on open, loot pops in. Scales down with graphics level; none on minimal.
- Design intent (owner t57u): houses and shelters should feel lived-in and **searchable**, with realistic layouts that **never block a doorway** (t62u). A test enforces clear doorways on maps that have been reworked.

**Owner decisions, rev 51 (2026-12-29).** These win over older text above. Full text: `games/extract/docs/DECISIONS.md`; open conflicts: [research 24](../research/24-owner-decisions-consistency-check.md).

- **D247 Personal container loot.** **Each squad member gets personal loot** from containers. *Design note:* squad loot totals rise, so this needs an economy simulation.

### 3.6 Loot and rarity

- Item ids are **permanent**; renames go through `ItemDb.Aliases` so nobody's stash disappears (D15). Values sit in rarity bands (tested). Rarities: common, uncommon, rare, epic, legendary; colours in `ItemDb.Rarities` and **only used for loot and loot UI**.
- Each item has a **small part-built world model** (`shared/LootModels.luau`, at most 6 model parts, no Neon, lights, meshes or asset ids) so loot reads as the thing it is, not a glowing cube. Gear drops follow the same rule. Models must stay readable when effects are off on minimal graphics. Items also have generated icons (`art/item-icons/`, `ItemIcons.luau`).
- Loot tables are per map (`defaultLootTable`, `lootTableOverrides`), with horror keepsakes, western goods and generic supplies. Every non-consumable item must be findable somewhere (tested).
- **Loot layers (D55): three world layers** (general, genre, map) **plus two drop-source pools** (mob and boss, the `killer` pool in code, D67) and **base components** (14 components, *(amended 2026-12-29, D191: Stone added)* such as Cloth, Lumber and Scrap Metal, plus 5 genre essences; "Scrap" means Scrap Metal, D123) that items salvage into. Salvage is worth at most 60 % of selling, and nothing bought can be salvaged for profit. `docs/loot_layers.md`.
- **Material-matched costs (D183, rev 50):** stations, upgrades, decorations and other builds cost materials that match what they are made of. The exact split is pending the owner. *(amended 2026-12-29, D192: 285 units for Phase 1; split per build in the crafting spec)*
- **Regional materials (D184, rev 50):** each region and Realm favours certain materials, so players have a reason to explore. Each Realm also has rarer genre-specific materials, and even rarer materials come from particular regions, mobs or bosses. Tune drops on the composed result of the layers. Today essences come only from salvaging some found items; their boss-table rows have weight 0 (`docs/loot_layers.md`).
- **Boss loot by tier (D71, design):** loot improves from elite to boss to region boss, within the D31 farm caps (shares in D105, checked by the economy sim); region bosses guard their genre's legendary. The western legendary is the **Golden Railroad Spike** (1,250 Credits, D126), guarded by the Trapper (D101). `docs/bosses.md` section 5.
- Loot on the ground gets a rarity-coloured glow (uncommon and up), epic and legendary a short beam (OT-105).
- **Equippable gear and loot rarity (D169, rev 39):** loot shifts from mostly sellable Credits items toward **equippable gear** in three slots: **Weapon**, **Armor** and **Relic**. Gear rolls a rarity tier (**Common, Uncommon, Rare, Epic, Legendary**) and random stat affixes such as **+Crit**, **+Haste**, **+Life on Hit** and **+Realm Damage**, on the server. Gear power feeds into the existing combined caps (3.15). Existing weapon instances, item ids and `ItemDb.Rarities` stay as they are; new gear builds on them. *(superseded 2026-12-29, D224: weapons convert; ids stay)*
- **Stealth gear affixes (D170, rev 40):** the Weapon, Armor and Relic affix pool also includes **-Noise**, **+Ambush Damage** and **+Crouch Speed**, so players can gear a dedicated stealth loadout. Stealth affixes stay inside the combined caps (3.15), *(amended 2026-12-29, D233: ambush has its own limit)* and bonus rare-cache loot from the Stealth skill (3.15) stays inside the economy caps and slow faction pacing.
- **Resource affixes (D171, rev 41):** loot affixes, consumables and cross-genre items that boost a class resource reference **one shared Resource stat** (for example Max Resource, Resource Regen / Gain) instead of one stat per class flavor, so gear and tonics work for every class without affix bloat. They stay inside the combined caps (3.15).
- **Rift Challenge rewards (D173, rev 42):** optional Rift Challenges pay loot that scales with the challenge's rarity (3.1), inside the combined caps and slow faction pacing (3.15).

**Owner decisions, rev 51 (2026-12-29).** These win over older text above. Full text: `games/extract/docs/DECISIONS.md`; open conflicts: [research 24](../research/24-owner-decisions-consistency-check.md).

- **D191 Stone.** Add **Stone** as a common material in every region. A narrow exception to D123's "no new material".
- **D192 Phase 1 material total.** Personal Realm Phase 1 costs **285 material units** in total, with the same supply (the regional distribution proposed in research 06). This sets the total under D183 and replaces D182's 570 Scrap Metal; D182's Credit prices stay. The split per purchase is set in the crafting spec. *Design note:* 285 is about twice the 127 units the proposed supply was sized for, so pacing will be slower or drop rates need tuning.
- **D199 Combat skill gates gear.** **Combat skill limits which gear a player can wield**, up to Legendary at 85. *(2026-12-29, spec 4 sign-off: the gate also applies to gear already wielded, which is unequipped, D320.)*
- **D221 Dropped items.** **Any squadmate can pick up** items a player drops, as today. This is an exception, inside a raid, to the no-transfer rule; there is still no trading system. *(2026-12-29: see D300.)*
- **D224 One gear system.** **Convert all weapons** to the new gear system. Replaces Bible 3.6's note that existing weapon instances stay as they are. Item ids stay permanent (D15). *Lead interpretation, pending owner change:* the migration must not lose or weaken saved items. *(2026-12-29: see D302.)*
- **D225 Gear drops on top.** Gear drops are **added on top of current loot**. *Design note:* needs an economy simulation.
- **D226 Legendary gear sources.** Legendary gear drops from **region bosses and Legendary Rift Challenges**. Named genre legendaries stay with region bosses (D71).
- **D227 0.1% Legendary chance.** Some Legendary loot also has a **0.1% chance on loot generation or gear drops**. Which items and sources qualify is an open item (research 24). *(2026-12-29: see D293.)*
- **D233 Ambush limit.** Ambush damage has a **separate limit of up to 1.75x**, outside the combined damage cap. Replaces Bible 3.2's placement of ambush inside the combined caps.
- **D248 Quality beside rarity.** Item quality stays and is **shown beside rarity**.
- **D280 Rarity markers.** Add **small rarity markers in item panels**, beyond colour.

**Conflict resolutions, rev 52 (2026-12-29).** These settle the conflicts left open in rev 51 and win over older text above. Full text: `games/extract/docs/DECISIONS.md`; log: [research 24](../research/24-owner-decisions-consistency-check.md).

- **D293 Reach of the 0.1% Legendary roll.** The 0.1% random Legendary roll (D227) covers **containers and elite or boss gear drops, not common mobs**. *Lead interpretation, pending owner change:* it rolls once per container and once per elite or boss gear drop, draws from a chosen pool of Legendary gear set in the loot spec, leaves named genre legendaries with region bosses (D71, D226), and excludes the tutorial.
- **D297 Income balanced by simulation.** *Lead interpretation, pending owner change:* all new loot, material and Credit sources and the D230 sinks are **simulated together and balanced by the economy simulation**. The lead may scale amounts inside the existing caps; D182's Credit prices stay final. Older "added rewards replace income" rules give way where a later decision adds income on top, such as D225.
- **D300 Bound items stay with their owner.** *Lead interpretation, pending owner change:* **bound items cannot be picked up by squadmates**, and neither can premium items (D181). Ordinary items and gear still pass under D221. *Design note:* crafted gear counts as bound today, so this covers it too.
- **D302 Conversion keeps saved stats.** *Lead interpretation, pending owner change:* weapon conversion (D224) **never lowers saved stats**. The D49 level clamp **applies only to new upgrades**, not to existing weapons on load. Converted items also stay wieldable by their current owners despite the D199 Combat gate. *(2026-12-29, spec 4 sign-off: the owner decided the Combat gate also applies to gear already wielded, which is unequipped, D320; the lead default keeps it in the inventory, shown as locked, D321.)*
