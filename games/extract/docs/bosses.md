# Bosses: tiers, knockdowns and respawns (formerly "killers")

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](DECISIONS.md). Building waits for signed-off specs.
>
> - **D299 Class strikes and the magic ban.** *Lead interpretation, pending owner change:* class strikes hit **elites only** among boss tiers (D242), and D86's ban on damage spells against bosses still holds. Because elites are a boss tier (D67), only **non-spell strikes** hit them; magic stays utility against every boss tier. *(2026-12-29: see D303. The owner corrected this: class strikes, including spells, can hit elites; the D86 spell ban still applies to bosses, quest bosses and region bosses.)*
> - **D303 Class strikes, including spells, hit elites** (rev 53, 2026-12-29). Class strikes, **including spells**, can hit **elites**. D86's ban on damage spells against bosses still applies to **bosses, quest bosses and region bosses**.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D226 Legendary gear sources.** Legendary gear drops from **region bosses and Legendary Rift Challenges**. Named genre legendaries stay with region bosses (D71).
> - **D234 No numeric boss target.** The numeric boss-difficulty target (a maxed player loses at least 90% of straight fights) is **dropped**. *Lead interpretation, pending owner change:* judge boss difficulty by playtests on phone and Xbox; bosses still stay dangerous.
> - **D242 Class strikes and elites.** Class strikes can hit **elites**, but not higher bosses. *Design note:* D86 still bars damage spells against bosses; see research 24. *(2026-12-29: see D299.)*
> - **D244 No forced boss lures.** **Forced boss lures are removed** and encounters rely on exploration. Replaces D35's timed lure. *Design note:* the combat spec keeps the opt-in "survive while hunted" objective working, since only forced lures were removed.
> - **D245 First enemies.** Build the **Warden and the Rust Junction mobs** first.
> - **D259 Quest bosses later.** Quest bosses (D74) come **later, as optional side-line finales**.

> **Status:** approved design (owner, Dec 16, 2026; D67 to D77, D82, D85, D91, D92, D94, D97 to D101, D105, D106, D108, D109), **docs only**. The code still runs the D31 loop for every killer: 3 knockouts, a final death, then a 5-minute respawn, with no tiers. Built or not: [`status.md`](status.md). The older contracts keep their file names because code comments point at them: [`killers.md`](killers.md) (data and AI), [`killer-knockout.md`](killer-knockout.md) (the live D31 loop) and [`killer-balance.md`](killer-balance.md) (balance audit).

## 1. The change

The owner (Dec 16): "killers" should not be unkillable beings. They are renamed **bosses**, and bosses can be killed. For now there are four tiers; more bosses and categories can be added later.

| Tier | Definition |
|---|---|
| **Elite** | A weaker former killer, usually tied to a small area or a building. **Mainly an advanced variant of a mob type**: a tougher, upgraded version of that mob (D77, amending D67). **Only some elites lead a group of matching mobs**, at a relevant place or moment such as a building, a camp or an event. |
| **Boss** | An average former killer, mostly region-locked, roaming or tied to a larger area or an important location. |
| **Quest boss** | A boss tied to a quest. It spawns while that quest is active and uses the boss rules unless noted. |
| **Region boss** | A powerful former killer. One spawns per region. |

**Advanced versions (D77):** higher-rank bosses can likewise be advanced versions of a lesser mob or an elite.

**Mobs stay a separate, weaker group below elites** (D30: health 15 to 90, at most 10 damage a hit). Today mobs and killers ignore each other; advanced variants and elite leaders are new behaviour (section 9).

**Names.** Docs use boss, elite, quest boss and region boss. The word "killer" leaves player-facing UI, quests and tutorials, but can stay as lore flavour and in names such as **the Killer Doll**. Internal code ids, file names, markers (`EX_KillerSpawn`), remotes and saved fields keep their names for now (D73).

## 2. Roster by tier

Region bosses are marked per region, using the region structure in [`maps_genres.md`](maps_genres.md) section 2. Today each live map is one region. After the horror merge, Slasher Town and Forest Cabin are two regions of one horror map.

| Boss (`id`) | Genre | Home | Status | Tier |
|---|---|---|---|---|
| The Killer Doll (`killer_doll`) | horror | Slasher Town, toy shop | live | Elite |
| The Clown (`carnival_clown`) | horror | Slasher Town, carnival | live | Elite |
| The Butcher (`butcher`) | horror | Slasher Town, Starlite Diner back lot | live | Elite |
| The Phantom Bride (`phantom_bride`) | horror | Forest Cabin | live | Elite |
| The Shade (`shade`) | western | Dust Creek | live | Elite |
| The Masked Slasher (`masked_slasher`) | horror | Slasher Town, town-wide roamer | live | **Region boss** of the Slasher Town region (it covered Forest Cabin until the Thornmother, OT-227) |
| The Thornmother (`thornmother`) | horror | Forest Cabin | live (OT-227) | **Region boss** of the Forest Cabin region (D116); a new creature related to the Thornling, not a copy (D124): see "The Thornmother" below |
| The Trapper (`trapper`) | western | Dust Creek, map roamer | live | **Region boss** of the Dust Creek region; first **quest boss** variant (western questline step 5) |
| Runebound Sorcerer (`runebound_sorcerer`) | fantasy | Ashgrove Keep | designed | Boss |
| Hollow Knight (`hollow_knight`) | fantasy | Ashgrove Keep | designed | **Region boss** of Ashgrove Keep; first **quest boss** variant (fantasy questline step 5) |
| Wyvern (`wyvern`) | fantasy | later fantasy region | concept | **Region boss** of a later fantasy region (Whisperwood or Emberfall, open) |
| Warden (`warden`) | post-apoc | Rust Lands | designed | **Region boss** of the Rust Lands region 1 (formerly Rust Junction; merge D120; D130: each region keeps its own region boss) |
| Hound Handler (`hound_handler`) | post-apoc | Rust Lands | designed | Boss |
| Wind-Up Mayor (`windup_mayor`) | cartoon | Wacky World | designed | Boss |
| Jack-in-the-Box (`jack_in_the_box`) | cartoon | Wacky World, big-top lane | designed | Elite |
| Husk Foreman (`husk_foreman`) | western | Dust Creek, mine | designed (D92) | Elite; related to the Prospector Husk: a broad mine overseer with a lantern helm (D134); leads 2 |
| Oathbound Guardian (`oathbound_guardian`) | fantasy | Sundered Realm, Ashgrove Keep armoury court | designed (D92) | Elite; related to the Animated Guardian: a rune-etched knight statue twice a guardian's height (D134); solo |

A quest boss is a **variant** of an existing boss that spawns for a quest, not a new creature. Later categories may add their own entries.

**Open:** regions with no region boss yet: Hollow Asylum and Lakeside Camp (horror), Rimrock Canyon, Deep Mine and Rail Junction (western), Drowned Underpass and Radio Mast Hill (post-apoc), Toy Factory Floor and Cloud Docks (cartoon), and Whisperwood and Emberfall (fantasy, unless the Wyvern takes one). Forest Cabin's region boss is the Thornmother (D116, live since OT-227). Sci-fi and cyberpunk have no maps yet; they share one unified post-launch high-tech world, **Neon Spire** (D163, named D165).

**Rust Lands region bosses (D139, owner Dec 16):** Rimrock Canyon: the Thunderbird; Drowned Underpass: the Sludge Leviathan; Deep Mine: the Tommyknocker King; Radio Mast Hill: the Signal Tyrant; Rail Junction: the Iron Horse Phantom. Each is a new creature related to its region mobs or bosses, not a copy (D124), and 13+: no gore. Dust Creek keeps the Trapper and region 1 the Warden (D130).

## 3. Knockdowns, revivals and phases (D69)

This replaces the flat "3 knockouts, then the fourth deplete" rule of D31. A **knockdown** is the old knockout: health reaches 0, and the boss drops in place for 20 s, harmless.

| Tier | Revivals after a knockdown | Final death on |
|---|---|---|
| Elite | **none**: down for good after 1 or 2 knockdowns | the 1st knockdown if base health is 750 or less; the 2nd if base health is 751 or more (D108) |
| Boss | **1** revival, as a new phase | the 2nd knockdown |
| Quest boss | **2** revivals, each a new phase | the 3rd knockdown |
| Region boss | **3** revivals, each a new phase (the D31 count) | the 4th knockdown |

- **Buffs and caps stay as in D31** unless they conflict: each revival is +15 % move speed and damage and +25 % max HP, cumulative on the base; buffed `runSpeed` at most 19; buffed damage at most 80; base `runSpeed` below the sprint of 20; base damage at most 60.
- Each revival is read as a **new phase**: the stage aura and revive sting from `killer-knockout.md` section 9 carry over, and later tiers may add phase behaviour.
- Stun, weapon durability and the 0.6 s hit invulnerability are unchanged.
- The enemy level changes health, not the knockdown counts (enemy_levels.md section 4.1).
- **Elite knockdowns (D91):** by today's base health, the Killer Doll (500) and the Clown (700) fall on the 1st knockdown; the Phantom Bride (800), the Shade (900) and the Butcher (1100) fall on the 2nd. The rule uses base archetype health, not levelled health. *Superseded by D108:* an elite with **750 base health or less falls on its 1st knockdown**; **751 or more on its 2nd**. Today's elites keep the same knockdowns.

## 4. After the final death (D70, lead default, revisitable)

| Tier | After the final death |
|---|---|
| Elite | **Respawns after 5 minutes** at its spawn, at base power (as D31). |
| Boss, quest boss, region boss | **Stays dead for the rest of the raid.** It returns in the next raid. |

The owner skipped this question, so this is the lead's default and can be revisited.

### The Thornmother (OT-227)

Forest Cabin's region boss (D116): the old root the Thornlings grew from. Data: `shared/src/shared/Killers/thornmother.luau`; spawn: Forest Cabin's `EX_KillerSpawn` (territory 200, the whole map), in place of the Masked Slasher.

- **Related, not copied (D124):** the Thornling's bark brown body, moss green face and amber eyes, but 9 studs tall and slow. 13+: roots and bark, no gore.
- **Plays like this:** she stands still while watched (a tree among the pines), then comes on slowly (run 14, below the Masked Slasher's 17). Her **root slam** is a wide sweep (40 damage, 6.5 studs) with the longest telegraph of any region boss (0.9 s) and a long recovery (1.6 s). Short **root surges** (the `burst` ability, at 19, still below sprint speed) close the gap between slams.
- **Numbers:** 1400 health (tunable), hard to stagger (stun threshold 140, 2 s stuns, 10 s immunity). Levels, squad-size health (+10 % per extra player, D381; ~~+25 %~~ superseded) and the 3 revivals apply as for every region boss.
- **Audio:** verified sounds only. Her footsteps are the Thornling's `mob_thorn_creak`; the chase and slam reuse `chase_slasher` and `killer_lunge`.
- **Loot:** today every killer's finish grants the map's D31 final loot (`LootTables.killer_forest_cabin`), an epic or 25 % of the time a legendary. That already meets the D105 region-boss share (an epic guaranteed). The D105 shares are not wired into the game yet; the economy sim models her as a region boss (`Sim.BossTiers`).
- **Checks:** killer_balance passes at every level. The OT-198 duels meet every target (section 8.1 of [`enemy_levels.md`](enemy_levels.md)), and forest_cabin passes map_budget.
- **Not yet:** a dedicated rig (`KillerRigs`). Until one exists she uses KillerAI's stock body in her colours and height.

## 5. Loot by tier (D71)

Loot improves with tier, within the existing D31 farm caps (6 knockout payouts, 2 final-loot grants, 144 Credits and 24 FP per player per raid) and the spawn-camp rules.

| Tier | Loot on the final death (D105) |
|---|---|
| Elite | 1 roll, **15 % rare** |
| Boss | a **rare is guaranteed**, **20 % epic** |
| Quest boss | an **epic is guaranteed** |
| Region boss | an **epic is guaranteed**, plus a **10 % roll for the genre legendary**; it **guards its genre's legendary** |

The D105 shares replace the earlier proposal. **Checked by the economy sim (OT-226, Dec 20):** see [`economy.md`](economy.md) section 14.

- **Expected value per finish:** about 20 Credits for an elite, 195 to 200 for a boss, 440 to 447 for a quest boss and 563 to 567 for a region boss. Today's D31 grant is about 637 for every killer.
- **On today's maps** (5 elites and 2 region bosses), finish loot falls about 60 %. Credits per raid fall 0.5 to 3.2 %, FP is unchanged, and no faction tier moves earlier.
- Nothing breaks the faction-pace targets. The lower boss income is flagged for the lead, and no shares were tuned. **Western legendary (D101):** the **Golden Railroad Spike**, guarded by the Trapper (round-1 proposal: value 1250). It is a new item id for a later item pass; `strange_idol` stays the generic legendary. The knockdown pot (24 Credits and 4 FP) is unchanged.

## 6. Health and squad size (D72)

- **Squad-size health scaling applies to bosses, quest bosses and region bosses only**, not to elites or mobs. The multiplier is **+10 % health per extra squad member** (D381; ~~+25 %, D85~~ superseded): solo 1.00, two players 1.10, three 1.20, four 1.30.
- **Enemy-level scaling is unchanged** (enemy_levels.md section 4): health, damage, senses and cooldowns by level; never speed or telegraphs.

## 7. Quests, contracts and factions

- **Quest bosses are a new contract type** (D74): the quest boss spawns while the contract is active, and the contract completes by defeating it and extracting. First uses: the Trapper (western questline step 5) and the Hollow Knight (fantasy questline step 5).
- **Quest boss contracts (D100):** the quest boss **spawns anywhere in the region**, not at a fixed arena, and **replaces the region's region boss for that raid**, so there are never two of the same boss. Only squads holding the contract meet it. **Crossing regions (D114):** each reachable region keeps its own region boss; a quest boss replaces only its own region's region boss. **Reward (D109):** the normal contract reward plus **1 Rift Shard**.
- **Faction credit (D75, lead default):** "drive-off" becomes **"defeat"**, counted once per final death, for faction quests and Convergence Chapter 2. Normal contract FP; **faction progression stays slow**; the D59 genre multiplier is unchanged. The internal quest kind `drive_off` stays for now.
- The eliminate variant `killer_knockout` (knock out a named killer) keeps working; its player text changes to boss wording.

## 8. Tone and tutorial (D76)

- Deaths **fade or collapse, with no gore**: no blood, wounds or bodies (Bible 10). Cartoon bosses **break apart in slapstick**; fantasy deaths stay mythic (for example a hollow suit of armour falling still, runes going dark).
- The **guided, semi-scripted tutorial raid** (D65) teaches **one elite fight**, on a **small, dedicated tutorial map** (D83), **Rift Crossroads** (D87), about 5 minutes and skippable from the start (D94).

## 9. Advanced variants and elite leaders (D67, D77)

An elite is mainly an **advanced variant of a mob type**: a tougher, upgraded version of that mob. **Related, not copied (D124, refines D77):** a higher-tier enemy is a **new creature related to, or based on, the mob it represents**, not a copy or reskin of it; and the other way round where it applies, a mob can derive from a boss. Only some elites also lead a group of matching mobs, for example a group of thematically matching mobs at a building, a camp or an event. Higher-rank bosses can likewise be advanced versions of a lesser mob or an elite.

**New launch elites (D92):**

| Elite | Genre and home | Advanced from | Leads | Tunable draft numbers |
|---|---|---|---|---|
| Husk Foreman (`husk_foreman`) | western, Dust Creek mine | Prospector Husk | 2 Prospector Husks | 850 health, run speed 12, 28 damage; falls on its 2nd knockdown (D91) |
| Oathbound Guardian (`oathbound_guardian`) | fantasy, Ashgrove Keep armoury court | Animated Guardian | solo | 950 health, run speed 10, 32 damage; falls on its 2nd knockdown (D91) |

Tone: the Husk Foreman is dusty frontier; the Oathbound Guardian is serious, mythic high fantasy. No gore: deaths fade or collapse (D76).

**Elite pairings and leaders (D97):**

The copy-style source-mob pairings of D97 are **replaced** by new related creature concepts (D133, D134, under D124). Leader groups and follower counts are unchanged.

| Elite | New related creature (D133, D134) | Leads |
|---|---|---|
| Killer Doll | A wind-up porcelain ballerina (related to the Gremlin) | 2 to 3 Gremlins (toy shop) |
| Clown | A stilt-walking carnival barker (related to the Hollowed) | 2 to 3 Hollowed (carnival) |
| Phantom Bride | A mist-wreathed mourner risen from the marsh (related to the Glimmer) | 2 to 3 Glimmers (Forest Cabin marsh) |
| Jack-in-the-Box | A lanky spring-limbed jester (related to the Clockwork Chick) | 2 to 3 Clockwork Chicks |
| Butcher | A cleaver-armed meat-hook hulk in an apron (related to the Hollowed) | solo |
| Shade | A long-limbed dusk stalker with coyote-bone charms (related to the Dust Coyote) | solo |
| Husk Foreman (D92) | A broad mine overseer with a lantern helm (related to the Prospector Husk) | 2 Prospector Husks |
| Oathbound Guardian (D92) | A rune-etched knight statue twice a guardian's height (related to the Animated Guardian) | solo |

**Followers when the leader falls (D98):** they **scatter for 10 s**, then **behave as normal mobs**. They are not removed and stay loot sources under the mob rules.

## 10. Code follow-ups (later, after the pause)

1. Player-facing strings: "{name} is down! It isn't finished.", "{name} is finished. Take what it dropped.", "{name} cut you. Run!", "Knockout reward…", the "Drive off a killer…" faction quest texts, `Tutorial.luau` and `LoadingTips.luau`. Internal ids may get aliases later; saved fields stay.
2. Tiers in data: a tier field per archetype, knockdown counts per tier, no revival for elites, phase revivals.
3. Respawn by tier (elites after 5 minutes; others stay dead for the raid).
4. Squad-size health for bosses, quest bosses and region bosses (+10 % per extra player, D381; supersedes D85's +25 %).
5. Loot by tier, the region-boss legendary, and the western legendary, the Golden Railroad Spike (D101).
6. The quest boss contract type: spawns anywhere in the region and replaces the region boss for that raid (D100).
7. Defeat credit wording and faction quest text.
8. Advanced mob variants for elites and higher-rank bosses, and elite leaders with their mob groups (D77).
9. Tutorial raid on a small, dedicated tutorial map: one elite fight (D83).
10. Re-run `killer_balance.luau`, `encounter_sim.luau` and `economy_sim.luau` once the numbers are set.
