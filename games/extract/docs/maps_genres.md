# Pure-genre maps and rift-storm variants

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](DECISIONS.md). Building waits for signed-off specs.
>
> - **D291 Squad access before parties.** Until parties ship, **every squad member needs region access**. Once parties ship, only the leader does (D215). **Party visits to a Personal Realm (D207) begin when parties ship.** Replaces the lead interpretation in D220 that applied both rules to queued squads. *Design note:* until parties ship, Realms stay Private.
> - **D294 Variant queue fallback.** *Lead interpretation, pending owner change:* queue screens **show how many players are waiting** and keep Launch Now easy to find. After a wait, a **variant queue can merge into the normal queue**. The wait length is set in the spec, players see that the merge happened, and merging never launches a partly filled queue on its own (D263).
> - **D301 Carried squadmates' progress.** *Lead interpretation, pending owner change:* a squadmate carried into a locked region **earns quest progress but no region unlock**. They unlock that region only through their own main questline (D167). If the leader leaves, carried members finish the raid. The quests spec makes sure carried progress cannot by itself grant an unlock.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D185 New places approved.** New Roblox places are approved for **Sundered Realm** and the **Rift Crossroads** tutorial, keeping D79 and D83. The owner creates them in Roblox; APIs cannot create places. No other new place is approved.
> - **D212 One tag registry.** Rifters gets **one general tag registry**, modelled on System Lands but **without gradual discovery**. It is researched and specified **before** the crafting and Personal Realm specs. Details in research 22 stay proposals except where D282 to D284 decide them.
> - **D214 Region locks apply to everyone.** When quest-based region locks (D167) turn on, they apply to **everyone, existing players included** (confirmed by the owner in **D383**, 2026-12-30). Existing players keep no grandfathered access to Forest Cabin or Rust Junction. *Lead default (D383):* each affected existing player sees a friendly **one-time notice** explaining why and pointing to the main questline.
> - **D215 Leader access for squads.** **Only the squad leader** needs region access for the squad to enter. Narrows D167's per-player Drop Select for squads. *(2026-12-29: see D291.)* *(2026-12-29: see D301.)*
> - **D216 New multi-route main questline.** An **entirely new main questline** with **multiple routes to completion** opens the first locked region. Rewards **vary by route** and stay inside the income caps.
> - **D251 Per-region part limits.** Map part limits become **per region, set after phone tests**. Current whole-map limits hold until then.
> - **D272 Community goals.** Community goals use a **global counter with cosmetic rewards**. This needs cross-server storage; targets still need owner approval (D125).
> - **D273 Separate variant queues.** Normal and variant versions of a map have **separate queues**. *Lead interpretation, pending owner change:* show how many players are waiting in each queue. *Design note:* this splits a small player pool, more so with manual-only launch (D263). *(2026-12-29: see D294.)*

> Design and phasing. **Partly built (rev 50):** Lantern's Rest and Rust Lands are registered merged maps; Sundered Realm and Wacky World are built without places. Variants are not built. Approved by the owner on 2026-12-07 (t70u, t71u): each genre gets one dedicated **pure-genre map** with ever-expanding regions; special variant maps (corrupted, fusion, split, chaos) come later. t70u picked the genres: merge Slasher Town and Forest Cabin into one horror map, keep Dust Creek as western, add post-apocalyptic and cartoon; **t71u added fantasy** as a fifth.
> Read [`GAME_BIBLE.md`](../../../docs/GAME_BIBLE.md) sections 4 (maps), 5 (roster), 6 (hub), 7 to 11 (art, audio, UI, content, tech) and the **map contract** in [`places/maps/README.md`](../places/maps/README.md) first. The quest design is in [`quests.md`](quests.md).

## 1. The five genres

Genre ids match the faction ids (`shared/Factions/<id>.luau`). One Realm map can hold more than one genre id: `western` and `postapoc` share the Rust Lands map (`dust_creek`).

| Genre id | Map (working name) | Faction | Mood in one line | Lighting |
|---|---|---|---|---|
| `horror` | **Lantern's Rest** (Slasher Town + Forest Cabin regions; named by the owner, D119) | The Lantern Wake | Moonlit, foggy, quiet; unsettling, not gruesome | `night_fog` |
| `western` | **Dust Creek** (a region of the merged **Rust Lands** Realm, D120) | Ashfall Union (final name, D136); Dust Creek Outfit is lore | Golden-hour ghost town, hot and uneasy | `dusk` |
| `postapoc` | **Rust Junction** (a region of the merged **Rust Lands** Realm, D119, D120) | Ashfall Union (final name, D136); Rust Caravan is lore | Sun-bleached highway ruins and scavenger camps | new `ashen_haze` (lead adds) |
| `cartoon` | **Wacky World** (new) | The Toon Brigade | Bright and goofy on the surface, "wrong" underneath | `daylight` |
| `fantasy` | **Sundered Realm** (new) | The Gilded Oath | High fantasy: a fallen realm of towering citadels, ancient magic and grand heraldry; serious and mythic, never slapstick | new `twilight_glade` (lead adds) |

Fantasy, sci-fi, cyberpunk and the other factions keep their data. Sci-fi and cyberpunk have **no map in this plan**; they follow the same contract later, as **one unified post-launch high-tech Realm**, **Neon Spire** (D163, named D165, section 1.4).

### 1.1 Genre notes

- **Horror.** Mood, never gore (bible 10). Killers: Masked Slasher, Clown, Killer Doll (Slasher Town region), Masked Slasher and Phantom Bride (Forest region); the Butcher joins when placed. Mobs: Gremlins, Hollowed Townsfolk, Thornlings, Glimmers. Loot: house and town items (keepsakes, flashlights, batteries, toys). Audio: wind, distant bell, wood creaks, a warm radio hum, no screams of pain.
- **Western.** Killers: Trapper, Shade. Mobs: Dust Coyotes, Prospector Husks. Loot: Credits, watches, gold bars, mining tools, trail goods (**alcohol-free**: no bottles, kegs or saloon drinks; the saloon is a card room and stage). Audio: wind, creaking signs, spurs, a distant harmonica, rail clatter.
- **Post-apocalyptic (Rust Lands).** Setting: a collapsed highway interchange, a gas station and convenience mart, a scrapyard, a stalled convoy, a bunker hatch, a dry drainage ditch; scavenger camps with tarps and barrel fires (barrels hold fuel, never drink). Killers (working): a **Warden** in welded road-sign armour, a **Hound Handler** with a dog-shaped sound-alike mob pack (the dogs are mobs, not gore). Mobs: Scrapper (small, fast, nuisance), Rustback (slow shielded). Loot: fuel cans, tyres, radios, tools, tin cans, scrap, medical kits. Audio: wind through metal, creaking gantries, cooling-engine ticks, distant horn; no sci-fi beeps. See the [planned Rust Lands roster](rosters/postapoc.md).
- **Cartoon (Wacky World).** Setting: a pastel town square, a candy factory, a toy parade route, a big top, a giant-mushroom park. Killers (working): the **Wind-Up Mayor** (key-in-back windup that **is** the attack telegraph), a **Jack-in-the-Box** ambusher. Mobs: **Jelly Heckler** (wobbly, weak), **Clockwork Chick**. Rating: slapstick stakes only; no blood, no weapons that look real. Loot: carnival junk, plushies, party gear, toy parts. Audio: rubber squeaks, xylophone and slide-whistle hits, music-box fragments (not looped into a stinger), springs. See the [planned cartoon roster](rosters/cartoon.md).
- **Fantasy (Sundered Realm).** **High fantasy:** epic and mythic in scale, with a serious tone — towering spires and citadels, ancient magic, glowing runes and arcane wards, knights and sorcerers, a wyvern or dragon presence, and grand heraldry. Slapstick and satire stay in the cartoon genre; fantasy has none. Setting and regions below. Killers (working): the **Hollow Knight** (a grand fallen paladin in towering plate; the empty helm is a silhouette, not a joke; greatsword windup is the telegraph, slow turn rate), the **Runebound Sorcerer** (visible spell bolts and ward sigils; *revised D82:* the bolt deals damage and marks the player for other bosses, within the 60-per-hit cap), later a **Wyvern** as a grounded or perched presence (not a free-flying boss; it must fit the existing killer states and turn-rate rules). Mobs: **Spectral Sentinel** (halls and walls; fades and reappears as a tell), **Animated Guardian** (slow, shielded, statue-like). Loot: golden relics (the Gilded Oath buys them), Credits, scrolls and tomes, runestones, heraldic shields, swords and bows as melee loot, ritual candles and reagents. Audio: horns, a choir-free orchestral feel, arcane hums, steel clinks, wind around high battlements and ancient woods; no lute, no tavern music. **Alcohol-free**: no taverns serving drink, no flagons, tankards, goblets or wine; a **wayfarers' rest** (hearth, beds and stew pots) may stand inside a walled town; no drink sounds or props. **Gore-free**: mood only, no remains, no blood. See the [planned high-fantasy roster](rosters/fantasy.md).

## 1.2 The Rust Lands merge (D120, owner Dec 16)

The owner merged the **post-apocalyptic and western genres into one genre, world and faction, the Rust Lands**: the two overlap well, and neither alone is enough for a faction or world. There were then **six genre worlds**: horror (Lantern's Rest), the Rust Lands, cartoon (Wacky World), fantasy (Sundered Realm), and sci-fi and cyberpunk later. *Rev 29 (D163):* sci-fi and cyberpunk have since merged into one world, so there are now **five genre worlds** (section 1.4).

**Lore hook (lead draft):** long before the first rift opened for players, a rift storm fused the frontier of Dust Creek with the broken highways beyond it. The gold-rush town and the collapsed interchange now share one dust-blown land, and the Dust Creek Outfit and the Rust Caravan became one people of scavengers and trail hands, the **Ashfall Union** (final faction name, D136; provisionally Rust Riders, D128).

**What joins the Rust Lands:**

- **Regions:** Dust Creek (existing) and the former post-apoc region 1, plus the planned Rimrock Canyon, Deep Mine, Rail Junction, Drowned Underpass and Radio Mast Hill. Region tiers stay per region.
- **Bosses:** the Trapper (Dust Creek region boss), the Shade and the Husk Foreman (western elites); the Warden (region boss) and the Hound Handler (boss) from the post-apoc roster.
- **Mobs:** Prospector Husk, Dust Coyote, Scrapper, Rustback and Scrap Hound.
- **Legendary:** the Golden Railroad Spike (D101, D126) becomes the Rust Lands legendary.
- **Loot:** western and post-apoc genre items both belong to the Rust Lands genre layer.
- **Classes:** the western classes (Drover, Prospector) and post-apoc classes (Scrapper, Wayfarer) become classes of one genre.
- **Ids:** `western`, `postapoc` and `dust_creek` stay unchanged until a code task.

**Settled in batch 6:** the faction is the **Ashfall Union** (final name, D136; formerly the provisional Rust Riders; the Dust Creek Outfit and the Rust Caravan are lore, D128); all four classes launch: Drover, Prospector, Scrapper and Wayfarer (D129); each region keeps its own region boss, the Trapper in Dust Creek and the Warden in region 1 (D130); one merged hub wedge, gate and vendor (D131); existing players' western and post-apoc progress is added together at the code merge (D132). **Settled in batch 7:** the final faction name is the **Ashfall Union** (D136); the vendor is Sheriff Hale, with Mara Dusk beside him (D137); region tiers and the remaining region bosses are set (D138, D139). **Settled in batch 8:** the merged district is Rustline (D144); the genre matrix uses averaged values (D145, `classes.md` section 5).

### 1.4 The Sci-Fi / Cyberpunk merge (D163, owner Dec 19, 2026)

The owner merged the **Sci-Fi and Cyberpunk genres into one unified post-launch high-tech genre world**, for the same reason as the Rust Lands merge: the two overlap as high-tech genres, and the modular region design lets both fantasies live inside one world. The world was an unnamed placeholder until the owner named it **Neon Spire** (D165). There are now **five genre worlds**: Horror (Lantern's Rest), the Rust Lands (post-apoc + western), Sundered Realm (high fantasy), Wacky World (cartoon) and the unified Sci-Fi / Cyberpunk world.

**Region arc (working direction):** the Realm's ever-expanding modular regions progress naturally from the lower tiers, gritty neon megacity streets, the undercity and corporate towers (cyberpunk), up through a spaceport or orbital elevator into the higher tiers, derelict stations, mech bays and off-world labs (sci-fi). Region names, tiers and bosses are not designed yet; the unified research listing OT-250 on the internal board feeds them.

**Settled (D164, owner Dec 19, 2026):** the Orbital Salvage Union (`scifi`) and the Neon Syndicate (`cyberpunk`) **stay two separate, rival factions** inside the one Realm, unlike the Rust Lands factions. The hub's two locked sci-fi and cyberpunk wedges become **one locked high-tech wedge** with both factions' fog-line counters, and its two dark gates become **one dark gate** to the world, for **five genre wedges and five world gates**. The RIFTERS logo styling is updated for five worlds (D164, revising D135). Faction ids and data files stay unchanged.

**Named (D165, owner Dec 20, 2026):** the unified Realm is **Neon Spire**. The full five-Realm roster is **Lantern's Rest** (horror), the **Rust Lands** (post-apoc + western), **Sundered Realm** (high fantasy), **Wacky World** (cartoon) and **Neon Spire** (unified Sci-Fi / Cyberpunk, post-launch). Both factions stay separate, and faction ids and data files stay unchanged.

### 1.3 Rust Lands tiers and region bosses (D138, D139, owner Dec 16)

| Region | Tier | Region boss |
|---|---|---|
| Dust Creek | 1 | The Trapper (D130) |
| Rust Lands region 1 (formerly Rust Junction) | 1 | The Warden (D130) |
| Rimrock Canyon | 2 | The Thunderbird |
| Drowned Underpass | 2 | The Sludge Leviathan |
| Deep Mine | 3 | The Tommyknocker King |
| Radio Mast Hill | 3 | The Signal Tyrant |
| Rail Junction | 4 | The Iron Horse Phantom |

The five new region bosses are new creatures related to the mobs or bosses of their region, not copies (D124), and 13+: no gore. Community-goal targets for later regions (D140): 25,000, 75,000 and 150,000 server-wide extractions, then +100,000 for each later region. *Superseded for region unlocks (D167, owner Dec 20, 2026):* later regions now unlock per player by finishing the previous region's main questline; community goals become optional server-wide bonus events or cosmetics.

## 2. Regions: self-contained, expanding modules

A map is a **list of regions**. A region is a module that can be built, budgeted, tested, streamed and unlocked on its own.

| Genre | Region 1 (first, phase 1) | Planned later regions (names are working titles) |
|---|---|---|
| horror | **Slasher Town** (existing) and **Forest Cabin** (existing) as the first two regions | Hollow Asylum, Lakeside Camp |
| western (Rust Lands) | **Dust Creek** (existing, tier 1, D138) | Rimrock Canyon (tier 2), Deep Mine (tier 3), Rail Junction (tier 4) |
| postapoc (Rust Lands) | **Rust Lands** region 1, tier 1 (D138; formerly Rust Junction): interchange, gas station, scrapyard, convoy, bunker | Drowned Underpass (tier 2), Radio Mast Hill (tier 3) |
| cartoon | **Wacky World**: town square, candy factory, big top, mushroom park | Toy Factory Floor, Cloud Docks |
| fantasy | **Ashgrove Keep**: a fallen high citadel with towering spires, shattered curtain walls, a great hall, a rune-warded chapel, armoury, bannered courtyard and crypt stairs (mood only, no remains) | **Whisperwood** (ancient ward-woods: huge trees, standing stones with glowing runes, a forgotten watchtower), **Emberfall** (a grander walled town: high walls, a gate-keep, bannered market, a ward temple, and a wayfarers' rest) |
| Neon Spire: sci-fi / cyberpunk (unified, post-launch, D163, D165) | not designed yet: lower tiers are the neon megacity, undercity and corporate towers | not designed yet: spaceport or orbital elevator, then derelict stations, mech bays and off-world labs |

### 2.1 The region contract (framework, lead-reviewed)

- **A region is geometry plus data.** A builder `places/maps/<map>/src/map/regions/<region>.luau` exports `build(parent: Instance, origin: Vector3, ctx)`, which builds everything under a folder `Regions/<regionId>` at an **origin**: **nothing in a region may use an absolute world coordinate**, so a region can be moved or reused (variants need that). The map's manifest gets a `regions` block:

```
regions = {
  { id = "slasher_town", name = "Slasher Town", genre = "horror",
    origin = { 0, 0, 0 }, size = { 400, 400 },          -- footprint, studs
    neighbors = { "forest_cabin" }, entry = "EX_RegionEntry:slasher_town",
    raidSeconds = 720,                                   -- not read; the map-level timer applies
    budget = { parts = 4000, lights = 14, transparent = 90, neon = 20 },
    unlock = { kind = "open" },                          -- see 2.3
    tier = 1, levelBand = { 1, 8 },                      -- enemy level band (enemy_levels.md); optional, tier defaults to 1
    killers = { ... }, mobs = { ... } },                 -- region-scoped, so identity is preserved
}
```

- **Per-region budgets.** Today a whole map has fewer than 5,000 parts, at most 21 lights, 132 transparent and 29 Neon (`tools/map_budget.luau`). The contract moves those caps to **each region** (the numbers above are proposals; the lead confirms them in the region-contract listing, and **no agent edits a cap to make work fit**) and adds a **streamed-window cap**: what a phone loads at once (the region you are in plus any neighbour inside the streaming radius) must stay under the old single-map cap times 1.5. `map_budget` reports per region and for the window.
- **StreamingEnabled friendly.** Each map place turns `Workspace.StreamingEnabled` on in its project file with a target radius suited to phones (about 256 studs; the lead tunes it on a phone). Rules that make a region safe to stream: gameplay markers (spawns, extracts, loot spots, zones, killer spawns) are read **on the server only**, which sees everything; client code never `WaitForChild`s a far object; props sit in per-region models; big landmarks that must always be visible (a tower on the horizon) are marked `Persistent`. `tools/clip_scan.luau` and `studio/tools/smoke_places.py` learn to check each region.
- **Self-contained:** a region carries its own markers, its own loot spots (at least 4), its own extract (at least 1), its own spawns and its own interiors, and works if its neighbours are not loaded.
- **Tests preserved.** The contract is additive: `Manifest.regions` is optional, so a map without it is a one-region map and every current manifest test passes unchanged.

- **Rift points (t86u):** each region also lists **2 to 8 rift points** in `rifts = { { id, name, blurb?, default? }, ... }`, marked by `EX_RiftPoint` zones. They are the squad's **drop points** (chosen on the Drop Select screen in the hub) and **exfils**. A region's `entry` marker becomes optional once it has rifts (a drop uses the default rift; walking in from a trail uses `EX_RegionEntry`). Contract, placement rules and flow: [`rift_points.md`](rift_points.md).
- **Level bands (t80u):** each region has an optional `tier` (default 1) and `levelBand` (default: the tier's band; starter regions are 1 to 8). Enemies in a region roll their levels from its band. Bands are validated by `LevelBands.luau`, shown at gateways, region trails and the contract board, and designed to scale to many regions and many maps. Full design: [`enemy_levels.md`](enemy_levels.md). `MapList` entries also get a `tier`. *Status (OT-191): in code.* `ManifestSchema` accepts and validates `tier` and `levelBand` on each region (or at the top of a map without `regions`); `MapList` entries carry `tier` (the lowest tier among the map's open regions, `ManifestSchema.entryTier`); `Regions.bandOf(mapId, regionId, manifest?)` gives the band to the server and the UI. Every map today is tier 1, band 1 to 8.

### 2.2 How a raid uses regions

A raid is played in **one entry region and, if the squad wants, its neighbours** (a trail, road or gate joins neighbours). **The squad chooses its entry region and rift point** (t86u): after the gateway countdown the leader picks one of the map's unlocked regions and a rift point in it on the Drop Select screen ([`rift_points.md`](rift_points.md) section 4); the pick is validated again on the map server, and the default is the map's default region and that region's default rift. Exits are the entry region's rift points, any open rift in a neighbour you walked to, and the old extract zones (now "field exits"). The default for phase 1 is the raid timer of the entry region and extracts in every region the squad can reach. *Confirmed (D106):* squads can cross into neighbouring regions during a raid. *Resolved (D113):* regions unlock by community goals, with targets approved by the owner. *Replaced (D167):* finishing a region's main questline unlocks the next region in that Realm for that player. *Resolved (D114, D115):* each reachable region keeps its own region boss and a quest boss replaces only its own region's region boss; a squad can extract in any reachable unlocked region; neighbouring regions stream in near borders. The squad cannot enter a locked region.

### 2.3 Unlocking regions

`unlock` is one of:

- `{ kind = "open" }`: always available (today's maps);
- `{ kind = "date", utc = "2027-01-15" }`: opens for everyone on a date, set by the lead;
- *(Historical, superseded for regions by D167; kept for optional community goals.)* `{ kind = "community", metric = "extractions", target = 50000 }`: opens when **all players together** pass a target (a global counter in a DataStore, updated by the map servers in batches, with a hub banner showing progress). Community unlocks need an owner approval of each target and of the counter's storage, because they are server-wide data. **D113 and D125:** regions unlock by community goals; the goal counts **server-wide extractions**, and a **hub banner shows progress**. Targets, approved by the owner (D140): 25,000, 75,000 and 150,000 server-wide extractions, then +100,000 for each later region.

**D167 (owner, Dec 20, 2026):** region unlocks are **personal**. Finishing a region's **main questline** unlocks the **next region in that Realm** for that player; the first region of each Realm is open. The `community` unlock kind no longer gates regions. The community goal system stays for **optional server-wide bonus events or cosmetics** (targets and storage still need owner approval). Each genre's domain is called a **Realm** in docs and player-facing copy, so a Realm can hold several worlds later; ids are unchanged.

Lore reason: the rift's pull grows as the worlds collide, and new regions come into reach as it grows. *(D167: for each player, pushing deeper into a Realm's story opens the way.)*

*(Historical: before D167, the `community` kind opened later regions for everyone.)*

## 3. Genre tags: variants as config

Everything that makes a place feel like its genre gets a **genre tag** so a region or variant can be assembled from config instead of rebuilt:

| Content | Where it lives | Tag |
|---|---|---|
| Mobs and killers | `Mobs/<id>.luau`, `Killers/<id>.luau` | `genres = { "horror" }` |
| Loot items, containers, loot tables | `ItemDb`, `ContainerTypes`, `LootTables` | `genres` per item, per container type and per table row |
| Props and building kits | `PropBuilder` kinds, map prop tables | `genre` per prop kind |
| Lighting and sky | `LightingPresets`, `VisualPresets` | `genre` per preset |
| Audio | `Sounds.luau` (ambience, footsteps, mob sets) | a side table `SoundGenres` |

A shared pure module `shared/src/shared/GenreTags.luau` owns the genre list, the tag helpers and the **resolver** (`pick(kind, genres, rng)` returns a matching entry). Tags are data only and tested for: every mob, killer, loot table, preset and sound belongs to at least one genre; no tag names an unknown genre; and the mob budget, map budget and clip tools are unchanged. Untagged content counts as `all` until tagged (so work can land in pieces).

**Loot layers (t77u):** the item `genres` tags drive the **genre layer** of every loot roll, and a new optional `maps` field the **map layer**; see [`loot_layers.md`](loot_layers.md). A variant's genre mix picks its genre loot the same way.

## 4. Rift-storm variants (later)

> Lore: the **Convergence** keeps pulling the worlds closer; every so often a **rift storm** tears one genre over another. A storm is a rotating **featured map**, one per week, shown in the hub for that week.

**Why rotating, not permanent:** players are few, and every extra permanent queue splits squads. The five pure maps stay open all the time; **one** featured variant is open for a week at a time (chosen by UTC week from a list in `Config`, with the lead able to pin one). A featured map queues through a single extra gateway ("Rift Storm", planned with the hub, bible 6) that appears only while a storm is active.

**Order of work:** corrupted, then split, then fusion, then chaos. All variants are **mostly config** because of the genre tags and region modules (one Roblox place, `rift_storm`, hosts any variant by loading regions by config and applying a genre mix):

| Variant | What it is | How it is built from config |
|---|---|---|
| **Corrupted** | One genre overtaken by another (for example horror with fantasy rot: "Blighted Keep") | A pure region + a **corruption** value 0 to 1 per area: props, mobs, loot, lighting and sound swap to the invader's tags as corruption rises (tendrils of the invader genre grow from `EX_RiftSeam` markers). |
| **Split** | Two genres share a map: two halves, a visible seam | Two regions from two pure maps placed side by side by origin, with a seam region joining them; each half keeps its own tags. |
| **Fusion** | Two genres blended everywhere | One region where each prop, mob and loot roll picks a genre by a **mix ratio** (for example 60 : 40); lighting is a blend of the two presets. |
| **Chaos** | Several genres at random | Each region or zone picks a random genre each raid from the five (no repeats in a row, at most 3 genres per raid). |

Each genre in a variant follows its own notes in section 1.1: **fantasy** swaps especially well in corruption and fusion (citadels and ward-woods take on another genre's props easily), and its no-alcohol, no-gore and no-slapstick rules apply in every variant; a variant never relaxes a content rule (bible 10).

Rules for variants: killers and mobs keep their normal rules (bible 3.3 and 3.4); each variant has its own **map budget check** run on its resolved content; the rating rules are the strictest of the genres mixed; faction `survive_raids` quests count a storm raid for the **base** genre.

## 5. Rare events across genres

The Rift Surge event in [`quests.md`](quests.md) section 7.4 uses the genre tags. It spawns a few mobs of a **different** Realm from the map's, chosen by one **resolver**: a mob is a candidate when its `genres` tag differs from the map's genre and is not `all`. A per-Realm **tone table** then filters the candidates, so a visitor never breaks the host Realm's tone:

- a horror raid might see a Dust Coyote or a Jelly Heckler;
- a western raid might see a Thornling or a Gremlin;
- a cartoon raid gets only mild visitors (Dust Coyote, Gremlin, Glimmer), never the Hollowed or a Thornling;
- the Sundered Realm stays serious and high-fantasy, so it gets no cartoon mobs.

Fusion variants use the same resolver. A surge is the small taste of what storms are: visitors carry no loot, never include a boss, and leave after two minutes. The table and its rules are in `quests.md` section 7.4. Planned rosters (post-apoc, fantasy) join it once they are in data.

## 6. Migration plan: Slasher Town and Forest Cabin become one horror map

**Status (rev 50):** the merge is live. `MapList` registers `slasher_town` as Lantern's Rest with both regions, and `forest_cabin` is a legacy id. The Thornmother is Forest Cabin's region boss, and the map uses one 720 s timer. The old separate place is still kept. The table below is the original plan.

Principle: **nothing existing is removed until the owner has played the merged map.** Every step lands as its own reviewed PR and keeps CI green.

| Step | Change | Safety |
|---|---|---|
| **M0 (this doc)** | Plan only. | None needed. |
| **M1: region contract** (OT-141) | Add `regions` to `ManifestSchema` (optional), the per-region budget in `map_budget`, a `genre` and `legacyIds` field to `MapList`, `SquadState` keyed by **map id plus region id**, `TeleportData` carries `regionId` (default `mapId`), and describes `slasher_town` as a one-region map (`regions` of 1) with **no behaviour change**. | No existing test or manifest changes; `MapList` keeps all three ids. |
| **M2: Forest Cabin becomes region 2** (OT-142) | In the **Slasher Town place** (`places/maps/slasher_town`) add `regions/forest_cabin.luau`: the **same build code, interiors, shelters and markers** moved under the region builder at an east origin, joined to Slasher Town by a road through the cornfield edge. The manifest lists both regions with their own killers and mobs (Slasher Town keeps Masked Slasher, Clown, Doll; the Forest region keeps Masked Slasher and Phantom Bride, Thornlings and Glimmers), timers (720 s and 600 s) and extracts. The old `forest_cabin` place and its tests stay **published and registered** for rollback. | The existing Forest Cabin build tests keep running against the retained place; new tests cover the region build, and the doorway-clear and interior-layout tests (OT-128 and the Forest Cabin interiors) run on both. |
| **M3: switch the hub** (with the gateway listing OT-147) | The horror gateway queues the horror map (region chosen by the squad leader, default the entry region). The Forest Cabin gateway is retired; its twisted-tree arch becomes part of the horror gateway frame. | Done only after M2 is merged and the owner has played the merged horror map. |
| **M4: archive** (later, owner-approved) | Remove `forest_cabin` from `MapList` and stop publishing its place. | Keeps `legacyIds` so old profiles and quests still resolve. |

**Content preserved (nothing is dropped):** Forest Cabin's cabin, shed, campsite, bog, shelters, interiors and the two doors and hatch test; Slasher Town's 8 houses, diner, toy shop, hardware store, sheriff, carnival and Funhouse, cornfield; all killers, mobs, loot spots (36 in Slasher Town), sounds and tutorial hooks.

**Existing tests:** the test guard forbids editing or removing them. M1 and M2 only **add** tests. Test names that mention `forest_cabin` or `slasher_town` keep working because both ids stay registered until M4.

**Matchmaking and saves:** the hub queue key becomes `mapId`+`regionId` (horror regions share one squad queue and a squad leader picks the region); `TeleportData` gains `regionId`; faction quests use `MapList` theme or genre (`survive_raids` already works by genre) so they keep resolving; `profile.raid.checkpointAt` and analytics keep `mapId` and add `regionId`. A profile never stores a region id as a key, so M4 needs no profile migration.

## 7. Hub impact

Replaced by the approved hub overhaul ([`hub.md`](hub.md), D54): five Realm wedges (D131, D164) around **one Central Rift Portal** (D178), where locked Realms show as locked cards. Neon Spire (D163, D165) is the locked wedge, and its vendors stay hidden until it unlocks (D180).

## 8. Phases and listings

| Phase | What | Listing |
|---|---|---|
| **1** | Region contract (M1); horror merge M2; genre tagging; post-apoc, cartoon region 1; the western island; the five-slot gateway ring | OT-141, OT-142, OT-143, OT-144, OT-145, OT-146, OT-147 |
| **1, launch** | Fantasy region 1 (Ashgrove Keep) and the fantasy island. **D79 (owner, Dec 16): build Sundered Realm for launch**, because fantasy classes are in at launch (D65). Region boss of Ashgrove Keep: the **Hollow Knight** (D68). | OT-148, OT-149 |
| 2 | Second regions per genre; a lead-owned `rift_storm` place; the corrupted variant; personal region unlocks by main questlines (D167) | later |
| 3 | Split, fusion, then chaos | later |

New places (post-apoc, cartoon, fantasy, `rift_storm`) need a Roblox place created and a `PlaceIds` entry, which is the **lead and owner's** step. Map listings build the map in its folder; the lead registers it when it merges (the map contract).
