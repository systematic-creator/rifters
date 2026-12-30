> Part of the [Game Bible](../GAME_BIBLE.md) (revision on the index page). Edit the chunk, then bump the revision and add a decision-log line as section 0 says.

## 5. The boss and mob roster

The look of each is in its data file (`look = { height, body, mask, eyes, weapon }`) and, for upgraded ones, its rig under `shared/src/shared/KillerRigs/`. Tiers (D67, D68) are in the **Tier** column; the design is `games/extract/docs/bosses.md`. **Silhouette first, then colour, then detail**: each should be recognisable at 20 to 30 studs at night and never be mistaken for another.

### Bosses (formerly killers)

| Boss (`id`) | Map | Tier | Look | How it plays | Health · run · hit |
|---|---|---|---|---|---|
| **The Masked Slasher** (`masked_slasher`) | Slasher Town | **Region boss** (Slasher Town) | 6.4 tall; long dark coat, pale mask, a real knife; **no glowing eyes** (hard to see in the dark). Detailed rig on `main`. | Stalks first (keeps 18 to 34 studs, freezes when stared at), then chases with 25-speed bursts that turn slowly (a corner shakes it), lunge 0.45 s windup. Silent footsteps when stalking. | 900 · 17 · 40 |
| **Thornmother** (`thornmother`) | Forest Cabin (built, D116) | **Region boss** of the Forest Cabin region | A new creature related to the Thornling, not a copy or reskin: a large root-and-bark forest creature of its own design, with an eerie forest tone; about 1400 health (tunable); root slam (D124) | Stays still while watched, then advances heavily with short root surges; a wide root slam with a 0.9 s windup. | 1400 · 14 · 40 |
| **The Clown** (`carnival_clown`) | Slasher Town (carnival) | Elite | *Approved look (D133):* a stilt-walking carnival barker, related to the Hollowed. *Built:* 6.8; faded red costume, white face paint, **glowing yellow eyes** (it wants to be seen), oversized purple mallet | Loud, not sneaky: erratic lurches (23), a **laugh that reveals survivors within 60 studs**. Small territory. | 700 · 15 · 30 (swipe) |
| **The Killer Doll** (`killer_doll`) | Slasher Town (toy shop) | Elite | *Approved look (D133):* a wind-up porcelain ballerina, related to the Gremlin. *Built:* 2.5, crawls; faded pink dress, porcelain face, glassy blue eyes, sewing scissors | **Freezes while watched**; a music box plays nearby. Weak hits, relentless. | 500 · 17 · 15 |
| **The Butcher** (`butcher`) | Slasher Town (Starlite Diner back lot) | Elite | *Approved look (D133):* a cleaver-armed meat-hook hulk in an apron, related to the Hollowed. *Built:* 8.8, huge; apron, dull mask, long cleaver | Slow and heavy: long telegraphed lunge, an 80-stud territory around the diner, heavy footfall. | 1100 · 13 · 58 (windup 1.05 s) |
| **The Phantom Bride** (`phantom_bride`) | Forest Cabin | Elite | *Approved look (D134):* a mist-wreathed mourner risen from the marsh. *Built:* 6.6; faded white dress and veil, cold blue glowing eyes, withered bouquet | Nearly invisible while stalking; **short blinks** with a creak and a shimmer. | 800 · 13 · 35 |
| **The Trapper** (`trapper`) | Dust Creek | **Region boss** (Dust Creek); quest boss variant | 7; worn leather, rusted metal mask, heavy iron hook | Patient: sets **bear traps** along its patrol (slow and hurt, at most 20 each, at most 6 out), stalks from far, long readable windup. | 1000 · 14 · 35 |
| **The Shade** (`shade`) | Dust Creek | Elite | *Approved look (D134):* a long-limbed dusk stalker with coyote-bone charms. *Built:* 6.1; a pale shape with bright eyes, **no weapon** | **Sees only survivors with a lit flashlight**; turns toward a light before you see it. | 900 · 18 · 30 |
| **Husk Foreman** (`husk_foreman`) | Dust Creek, mine (planned) | Elite (D92) | A broad mine overseer with a lantern helm, related to the Prospector Husk (D134); leads 2 Prospector Husks | Heavy telegraphed swing; its Husks guard the mine with it | tunable draft: 850 · 12 · 28; falls on its 2nd knockdown (D108) |
| **Oathbound Guardian** (`oathbound_guardian`) | Sundered Realm, Ashgrove Keep (planned) | Elite (D92) | A rune-etched knight statue twice a guardian's height, related to the Animated Guardian (D134); fights solo | Slow, deliberate shield slam with a readable windup | tunable draft: 950 · 10 · 32; falls on its 2nd knockdown (D108) |

Every boss with data on `main` has a rig. The rig contract (every custom rig): a `Humanoid` and `HumanoidRootPart` (the only colliding part), parts named `Head` and `Weapon`, glowing eye parts named `Eye` (Neon), the `EX_Killer` tag, attribute `Killer = <id>`, `HipHeight` 2, **at most 28 parts**, no lights, unions, meshes, decals or asset ids. Hook: `KillerRigs.build` called from `KillerAI.buildModel`; an unknown archetype falls back to the stock block body.

### Mobs

| Mob (`id`) | Map | Look | Behavior | Health · hit |
|---|---|---|---|---|
| **Gremlin** (`gremlin`) | Slasher Town | 2.6, grey-green pest with ears and a sack | `pack_thief`: a pack of 3 to 5 scurries around loot, snatches one item and runs; killing it returns the item | 30 · 3 |
| **Hollowed Townsfolk** (`hollowed`) | Slasher Town | 5, pale vacant townsfolk with a lantern, murmuring closing-time lines | `shambler`: slow, drawn to light, grabs and staggers | 90 · 6 |
| **Thornling** (`thornling`) | Forest Cabin | 1.8, crouched root-and-twig imp that looks like a stump | `ambusher`: still until you pass within 8 studs, darts in, retreats into the fog | 40 · 7 |
| **Glimmer** (`glimmer`) | Forest Cabin | 1.2, a drifting lantern-light orb, no footsteps | `drifter`: floats at players with the light off or low, **drains flashlight battery**, pops away | 20 · 0 (drain) |
| **Prospector Husk** (`prospector_husk`) | Dust Creek | 3.8, dust-caked miner with a lantern and pickaxe | `guard`: bound to a post, slow heavy swing with knockback (sidestep it) | 80 · 9 |
| **Dust Coyote** (`dust_coyote`) | Dust Creek | 1.7, dust-grey pair with glowing eyes and a tail | `circler`: circles at 14 studs, one darts in while the other keeps circling | 35 · 5 |

Mob rigs are primitive shape families built from `look` data in `MobRuntime.buildRig`. Detailed per-mob models (OT-124 to OT-126) add a `MobRigs/<id>.luau` builder through a `MobRigs.build(data)` hook; the contract is `Humanoid` + `HumanoidRootPart` (only colliding part), a `Body` and a `Head`, eye parts named `Eye`, at most 18 parts, `HipHeight = height * 0.35`. **Tone:** creepy and strange, never gory, and never a portrayal of real conditions (the Hollowed are "vacant townsfolk", not a medical depiction).

**Cartoon roster (OT-153):** Wacky World pairs the Wind-Up Mayor (boss) and Jack-in-the-Box (elite) with the Jelly Heckler and Clockwork Chick. Jack-in-the-Box is a lanky spring-limbed jester (D134). All four are in data with authored rigs and are placed on the unregistered `cartoon` map, so they are built but not released. [Roster brief](../../games/extract/docs/rosters/cartoon.md).

**Planned post-apocalyptic roster (OT-152, not in code):** Rust Lands has the Warden (region boss), Hound Handler (boss), Scrapper, Rustback and Scrap Hound. Later region bosses (D139): the Thunderbird (Rimrock Canyon), the Tommyknocker King (Deep Mine), the Iron Horse Phantom (Rail Junction), the Sludge Leviathan (Drowned Underpass) and the Signal Tyrant (Radio Mast Hill). [Roster brief](../../games/extract/docs/rosters/postapoc.md).

**Planned fantasy roster (high fantasy, not in code yet):** Sundered Realm uses the **Hollow Knight** (a grand fallen paladin; region boss of Ashgrove Keep, and a quest boss variant) and the **Runebound Sorcerer** (boss), with **Spectral Sentinels** and **Animated Guardians**; a **Wyvern** is a later grounded or perched presence (region boss of a later fantasy region). The [OT-154 roster brief](../../games/extract/docs/rosters/fantasy.md) sets their silhouettes, encounter bands and readable tells; *Revised (D82):* the Sorcerer's ward bolt **deals damage and marks the player for other bosses**, within the 60-per-hit cap: 24 damage and an 8 s revealing mark, with +15 % on the next bolt (D99). No slapstick, no gore, no alcohol.

**Neon Spire (unified post-launch Sci-Fi / Cyberpunk Realm, D163; named D165):** no roster yet. Boss, elite and mob proposals come from the unified research listing OT-250 and the quest research OT-261 on the internal board, and stay proposals until the lead and the owner approve them.

**Owner decisions, rev 51 (2026-12-29).** These win over older text above. Full text: `games/extract/docs/DECISIONS.md`; open conflicts: [research 24](../research/24-owner-decisions-consistency-check.md).

- **D245 First enemies.** Build the **Warden and the Rust Junction mobs** first.
- **D283 Undead tag.** The **undead** tag covers creatures designed as undead **plus horror spirits**.
