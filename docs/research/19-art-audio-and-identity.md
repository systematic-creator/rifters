# 19 — Art, audio, lore and identity: Realm styles, tone and naming

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D213 Codex.** Rifters gets a **codex** combining a **bestiary, glossary and lore journal**. *Lead interpretation, pending owner change:* bestiary entries unlock on first encounter and deepen with defeats; lore comes from hidden quests and bosses; entries start short and grow with each region. Details in research 23 stay proposals except where D285 to D288 decide them.
> - **D277 Audio sources.** Allowed audio is **Pro Sound Effects plus original sounds**, widening D13.
> - **D278 Shared motif.** **Stepped rift shards** are the visual motif shared by all Realms.
> - **D279 Lore frame.** Lore uses a **short shared frame**; the origin of the rifts stays **unknown**.
> - **D280 Rarity markers.** Add **small rarity markers in item panels**, beyond colour.
> - **D281 Music later.** Music comes **after warning, chase and ambient sounds**.

**Target file:** `docs/research/19-art-audio-and-identity.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `31268c8`, Game Bible rev 49, published reports 01–15 and reports 16–18. This report responds to sys_owner's request for a full research pass. New features remain on hold until the pass ends and sys_owner signs off. All new colors, shapes, story details and limits below are proposals unless identified as existing.

## Summary

- Unite the five Realms with one repeated motif: a small set of angular, stepped shards that appears at rifts, on the hub and on the cracked mirror logo.
- Give each Realm its own broad shapes, palette and short musical texture, within existing part, light and audio budgets.
- Fix Thornmother's shared chase and attack sounds first, then add quiet Realm ambience. Keep every unverified sound silent.
- Use one short premise: Rifters leave a safe camp to recover supplies from Realms that the Convergence is drawing together.
- Clean up display names and the glossary without changing any internal ID.

## 1. What ships today versus what the docs say

| Area | Current main | Docs and decisions |
| --- | --- | --- |
| Maps | Only the Lantern's Rest map (`slasher_town`) and the Rust Lands map (`dust_creek`) are registered. Sundered Realm and Wacky World have unregistered map builds [1] | Five Realms; Wacky World waits until Rust Lands is live, and Neon Spire comes after launch [2, 3] |
| Art | Lighting presets cover night fog, dusk, the hub, overcast and daylight. Visual direction defines palettes mainly for the hub, night raids and Dust Creek [4] | Bible 7 requires primitives, readable paths and loot at 20–30 studs, reserved danger red and strict budgets [5] |
| Audio | `Sounds.luau` contains verified Pro Sound Effects clips and original procedural sounds. The newer genre ambience entries were added as silent placeholders [6] | Each boss needs its own chase, footsteps and attack sound. Silence is preferred to a wrong sound [7] |
| Shared enemy sounds | Thornmother still uses the Masked Slasher's chase and attack sounds. The Shade now uses its own `shade_swipe`, although the audio plan still lists it as sharing an attack [8, 9] | Audio plan section 2 lists the remaining gaps [9] |
| Loot cues | Loot glow starts at Uncommon; Epic and Legendary add beams except on lower graphics tiers. On minimal graphics, nearby loot effects are off. A color-blind palette exists [10, 11] | D95 keeps five plain rarity names in every Realm [12] |
| Lore and names | Lore is spread across the pitch, hub, maps and faction entries. The glossary says it was last checked against Bible rev 15 [13, 14] | D112, D164 and D167 set the title, logo and word Realm [12] |

## 2. Reference comparison: verified facts

| Reference | Verified fact | Use for Rifters (opinion) |
| --- | --- | --- |
| Fortnite | Fortnite changed from a darker visual style to a more cartoonish one during development. Its Battle Royale mode periodically adds limited-time content from films, television and music [15, 16] | Keep one consistent construction style underneath temporary variants. Do not use third-party crossover content |
| Kingdom Hearts | Individual worlds follow the look of the films they are based on, and the developers deliberately reduced overlap between those worlds. A separate refuge town serves as a hub [17, 18] | Give each Realm a strong local look and keep the hub as the safe place that connects them. Add the shared Rifters motif so the Realms still feel related |
| Hades | Its store description highlights hand-painted environments and an original score. Several different regions belong to one Underworld, shown from one consistent isometric view [19, 20] | Use one primitive building language and one recurring musical phrase across different environments |
| Roblox audio | The Creator Store offers free-to-use audio. Imported audio requires the legal rights to use it, and uploads pass through moderation [21] | Use only sources already allowed for Rifters, and record the source and license for each clip |

## 3. Style guide per Realm — proposal

**Shared construction.** Build with primitive parts, no unions, stock textured materials in 2–4 tints, and no new textures without owner approval [5, 22]. Give every Realm:
- the same rift motif: three flat, stepped wedges around a tall central opening, used sparingly at rift points;
- the same green extraction column and existing loot cues;
- one warm practical-light color per map, 252, 201, 124, as in the existing palette [4];
- the visible handheld flashlight or headlamp required by D176;
- darker interiors that still preserve the phone-safe minimum ambient light.

Build costs and gathered materials should match what buildings appear to be made of, following report 06. Each region favors different materials while still dropping some of every common material.

| Realm | Palette | Shapes and materials | Lighting | Tone |
| --- | --- | --- | --- | --- |
| **Lantern's Rest** | Existing blue-grey haze 62, 70, 100; dark decay 22, 24, 40. Add muted moss and faded porch paint | Narrow houses, steep roof wedges, vertical pines, crooked fences; WoodPlanks, Brick, Fabric | Keep `night_fog`. Warm porch and cabin windows. Preserve the short day and longer night | Unsettling and quiet. No gore, corpses or blood. Defeated bosses fade or collapse |
| **Rust Lands** | Existing dusty haze 199, 150, 112 and rust 135, 81, 61. Add dry sand and grey-brown steel | Wide, low storefronts, water towers, leaning highway slabs and patched shelters; Sandstone, CorrodedMetal, Concrete | Keep Dust Creek on `dusk`. Use overcast for later highway regions only after an Android check | Dry, tense and resourceful. The former saloon remains a dry-goods and water stop |
| **Sundered Realm** | Cool grey stone, muted ivory, deep blue and forest green | Tall symmetrical citadels, layered arches made from un-unioned blocks, banners and pointed spires; Slate, Rock, Fabric | Use `overcast` as the starting preset; add a separate twilight preset only if needed, in both lighting and visual preset tables | Serious and mythic. Defeats are solemn fades or collapses of armor-like forms, without gore. No jokes or taverns |
| **Wacky World** | Soft pastel blue, mint, lavender and cream, slightly muted on large surfaces | Oversized balls and cylinders, tilted toy houses, rounded stacked hills; Fabric, Plaster, WoodPlanks | Keep `daylight`. Keep large SmoothPlastic areas within the existing size limit | Playful, energetic slapstick. This is the only Realm where defeated bosses break apart comically |
| **Neon Spire** | Orbital steel grey, deep blue-black, cyan accents; reserve some cooler accents for the two rival factions | Grid towers, orbital rings assembled from blocks, service tunnels and clean lab panels; Metal, Concrete, DiamondPlate | Start with `night_fog` and test a brighter fill. Use Neon only for lamps, windows and signs that emit light | Sleek and competitive, with mystery rather than adult crime imagery |

Pastel and other proposed colors above are starting directions, not new required UI colors. Check each palette on Android. Do not use red for decorative accents, and avoid spreading bright loot colors across scenery where they could be mistaken for loot [5]. Neon Spire must stay within the same cap of **29 Neon per raid map**; imply a glowing city with a few emissive windows and ordinary colored panels.

**Hub.** Keep it vibrant, magical and safe, with faction colors as accents [5]. Place one small environmental sample of each Realm in its district. Make the five Realm samples recognizable without adding gates: D178 replaces the gate ring with the Central Rift Portal. Keep the cracked mirror logo and D164's letter styling: outer R and S for the Rift, and I, F, T, E, R for Rust Lands, Sundered Realm, Wacky World, Neon Spire and Lantern's Rest [13].

## 4. Readability — proposal

**Silhouettes.**
- Give every enemy **one landmark part** that is still readable as a black shape on a phone: the Masked Slasher's mask, Thornmother's branching crown, or a proposed broad shield for a fantasy guardian.
- Use size as a supporting cue: mobs are usually compact, elites have an exaggerated feature, and region bosses have a broader or taller overall outline. Do not change hitboxes just to improve appearance.
- Under D124, make higher-tier enemies new creatures related to their mobs. Share a material or shape family, but give the higher tier a different main outline and movement.
- Keep bosses at or below **28 parts** and mobs at or below **18 parts**, and retain Humanoid-compatible named parts for animation [5].
- Separate enemies from scenery by value: put darker enemies against lighter paths where possible, or give them a lighter landmark against dark backgrounds. Keep existing boss labels and tier text [5].

**Danger and safety.** Keep red for danger warnings and damage. Pair every important warning with a pose or shape and a sound, so players who are muted or cannot distinguish colors still receive it. Keep extraction green and its vertical column identical across Realms. Use stepped rift shards only for travel points, so decoration does not look like an exit.

| Rarity | Existing cue | Proposed addition |
| --- | --- | --- |
| Common | Grey; no glow | Item model remains readable; show **Common** in the item panel |
| Uncommon | Green glow | One small chevron beside the rarity word |
| Rare | Blue glow | Two small chevrons beside the rarity word |
| Epic | Purple beam on medium and high graphics | Three small chevrons beside the rarity word |
| Legendary | Orange-gold beam on medium and high graphics | Four small chevrons and the word **Legendary** |

The existing colors and effects are defined in the item and loot code [10, 11]. Keep these small markers in item panels to avoid adding world parts. On minimal graphics, rely on the item model and the existing interaction prompt. Preserve the color-blind palette. Use **Common, Uncommon, Rare, Epic and Legendary** in every Realm under D95; put genre flavor only in item names.

**Proposed review test:** show an Android screenshot and an Xbox view from 20–30 studs away, including low graphics. Ask the reviewer to identify the path, an enemy, a loot item and the exit. Record failures; do not raise any budget to fix them.

## 5. Audio — proposal

Use only free, verified Roblox-licensed **Pro Sound Effects** audio from the Creator Store, following D13, or the original CC0 procedural sounds already provided for in Bible 8 [12, 7]. Roblox also hosts other Creator Store audio, but broader platform availability does not expand Rifters' allowed sources [21]. Record source, license and verification in the existing audio asset record. Upload originals through the existing process and wire them only after moderation. Never copy music or sound from another game.

| Priority | Audio | Proposed treatment | When |
| --- | --- | --- | --- |
| 1 | Enemy attack warnings, chase cues and extraction | Keep these loudest and clearest. Every important cue also has a visual cue or caption | First |
| 2 | Thornmother | Add a low creaking, splitting-wood chase cue and a heavy earth-and-root slam | First |
| 3 | Flashlight and low battery | Keep the existing click and low-battery cue aligned with D176's visible flicker | First |
| 4 | Realm ambience | Fill and crossfade existing genre ambience entries, beginning with Lantern's Rest and Rust Lands | First |
| 5 | Rift arrival, successful extraction and hub | Use one shared short arrival phrase and a resolved return phrase; add a calm hub track | Later |
| 6 | Realm music | Add quiet instrumental loops, one per Realm, without vocals or lyrics | Later |
| 7 | Surface footsteps and decorative accents | Add wood, stone and metal footsteps after all warning cues work; retain the existing limit of 12 mob sounds | Later |

| Realm | Music and ambience direction |
| --- | --- |
| Lantern's Rest | Sparse low tones, night wind and rare distant bells |
| Rust Lands | Dry wind, soft metal resonance and distant harmonica; later, sheet-metal wind |
| Sundered Realm | Slow strings and low horns; no choir, lute or tavern sounds |
| Wacky World | Light xylophone and rubbery accents; comic sounds stay here |
| Neon Spire | Sparse synthesized pulses and steady ventilation; avoid beeps that resemble extraction ticks |

The first four directions extend the existing genre ambience specification, which has no Neon Spire set [23].

Create a **common three-note phrase** as an original motif for rift arrival and return. Reuse that phrase quietly in each Realm's music, changing the instruments. Lower music and ambience while a chase cue plays. When crossing into another region, crossfade ambience over a proposed **2 seconds**. Keep extraction, pickup and UI sounds consistent across the game so players learn them once. If a universal extraction tick sounds wrong for a Realm, use a different verified timbre there while keeping the same rhythm.

Test with phone speakers and Xbox audio. Check that each sound matches its event, and exclude screams of pain, gore and alcohol-themed sounds.

## 6. Lore frame — proposal

**Opening line for the loading screen:** "You are a Rifter. Cross into another Realm, bring something home, and decide when it is time to leave."

**The hub.** A camp of travelers stands around a violet rift pillar between Realms. No one in the camp agrees on who first opened the central rift. Everyone agrees that it leads home. Travelers built shelters from whatever they carried back, and each district keeps something of the Realm its people came from.

**The Realms.** The great convergence is slowly drawing five very different Realms closer together:
- In **Lantern's Rest**, the Lantern Wake keeps lights burning through long nights.
- In the **Rust Lands**, an old rift storm joined a frontier town to ruined highways. The Dust Creek Outfit and the Rust Caravan became the Ashfall Union.
- In **Sundered Realm**, the Gilded Oath guards the memory of a fallen kingdom and its ancient wards.
- In **Wacky World**, the Toon Brigade keeps going through a bright landscape where almost anything can bounce, spring or fall apart.
- In **Neon Spire**, the Orbital Salvage Union and the Neon Syndicate compete over machines that reach from the city into orbit.

**Why go.** Every Realm holds useful materials and relics. Common supplies can be found throughout, while some materials and rarer relics belong mainly to particular regions or the creatures that guard them. The creatures are part of their Realms: some are related to one another, and the greater ones have grown into distinct beings.

**How players progress.** Each journey into a Realm reveals more about it. Finishing a region's main questline opens the next region for that player. The first region of every Realm is open to everyone who can reach that Realm.

**Home and trust.** Rifters can anchor a small, quiet place of their own, a Personal Realm, and furnish it with what they recover.

**The long story.** The factions trust newcomers slowly. As enough of them come to trust the travelers, the camp can attempt the Convergence ritual and steady the central rift. Rift storms sometimes mix parts of Realms; later variants can use this explanation.

**Story delivery.** Tell this through one loading-screen sentence, short lines from existing faction NPCs, and one-line item descriptions. Do not add a voiced cutscene or a required reading step. Keep the origin of the central rift unexplained so later content can expand it.

## 7. Naming — proposal

| Current term and location | Proposed display or documentation term |
| --- | --- |
| **Extract** as the former game title, still recorded as a historical answer in `design.md` section 18 | **Rifters** in current docs and player-facing text; add a note to the historical answer pointing to D112. Keep the verb "extract" and the names of extraction zones [24] |
| **Killer** for general enemies in Bible 3.2, 7 and 8 and some headings | **Boss**, or **enemy** when referring to both bosses and mobs. Keep existing proper names such as Killer Doll unless sys_owner chooses otherwise |
| **Slasher Town** | Keep as the first region of **Lantern's Rest**. Write regions as "Lantern's Rest — Slasher Town" where both levels appear |
| **Rust Lands** for both the Realm and the Dust Creek region in the manifest reported by report 12 | Keep **Rust Lands** for the Realm and show **Dust Creek** for that region |
| **World**, **gateway**, ring of seven rift gates in the glossary and Bible 6 | **Realm** for a genre domain; **Central Rift Portal** for the hub departure point under D178. Keep field exits and rift points distinct |
| **CP** in the audio plan | **FP** in docs and player-facing text. Keep the internal field `cp` |
| **Coins** | **Credits** in player-facing text. Keep `coins` and the Old Coin item |
| Glossary **Elite**: "an advanced variant of a mob type" | "A weaker boss and a distinct creature related to a lesser enemy (D124)" |
| Glossary **Blueprint** | Add a cross-reference to unified crafting, because D174 broadens crafting research beyond the older wording |
| Base, homestead, frontier cabin | **Personal Realm** for the player's home and **Rift Anchor** for its hub entrance |
| Missing glossary entries | Add **XP** (generic experience), **region**, **Personal Realm**, **Rift Anchor**, **Central Rift Portal**, **rift storm** and the five rarity names |

Internal IDs never change: retain `games/extract`, map IDs, `KillerRigs`, `coins`, `cp` and DataStore keys. Leave the Roblox experience titles unchanged until the restart, as D112 and D122 require. Keep the name **Rifters** under D121; the optional descriptive subtitle remains the separate proposal from report 01.

## 8. Conflicts found

1. The glossary was checked against Bible rev 15 and still describes seven hub rift gates and seven wedges, while D164 sets five Realm gates and D178 replaces the gates with one Central Rift Portal.
2. The glossary defines an elite as an advanced variant of a mob, reflecting D77, while D124 requires a higher-tier enemy to be a new, related creature.
3. Bible 7, Bible 8 and Bible 1 still use "killer" for general enemies, while D67 renamed killers to bosses.
4. The audio plan says the Shade shares Thornmother's and the Masked Slasher's attack sound, but current Shade data uses a separate attack sound; Thornmother still shares sounds.
5. D13 limits audio to free Roblox-licensed Pro Sound Effects, while Bible 8 also permits original CC0 procedural sounds and the game already uses them.
6. The genre ambience specification covers four Realms, splitting Rust Lands into two sets, and has no set for Neon Spire.
7. Bible 4 lists lighting moods and a long-standing day-night note, while the visual direction and art rules are split across several preset descriptions; Dust Creek's warm orange haze also sits beside the general rule that fog should be cool.
8. Bible 1 describes the hub as a camp of survivors, while the hub and faction descriptions differ on how many Realms and factions it contains; this report uses five Realms.
9. World loot effects are disabled on minimal graphics, while Bible 7 requires players to read loot at 20–30 studs without a flashlight; minimal-graphics loot readability is unverified.

## 9. Recommendations

| Order | Change |
| --- | --- |
| **First** | Approve the shared rift motif and the five Realm style sheets; check them on Android and Xbox |
| **First** | Correct the audio plan and give Thornmother distinct verified sounds |
| **First** | Update the glossary and player-facing display names, preserving internal IDs |
| **First** | Add the short premise to loading screens and existing NPC lines only after owner approval |
| **First** | Add licensed or approved original ambience for Lantern's Rest and Rust Lands |
| **Later** | Add rarity markers alongside rarity words if phone tests show they help |
| **Later** | Add hub music, Realm music, Neon Spire ambience and surface-specific footsteps |
| **Later** | Prepare Neon Spire lighting and art when that post-launch Realm is scheduled |

## 10. Open questions for the owner

1. **Shared visual motif:** A. Use stepped rift shards at travel points and keep the cracked mirror logo (recommended). B. Use only shared lighting and faction colors. C. Use the player's flashlight as the only recurring motif. D. Keep each Realm completely separate visually.
2. **Lore:** A. Adopt the short frame above and leave the origin of the central rift unexplained (recommended). B. Explain the origin in the tutorial. C. Use only local stories for each Realm. D. Keep all existing lore fragments unchanged.
3. **Audio sources:** A. Confirm D13's verified Pro Sound Effects plus the original CC0 procedural sounds already allowed by Bible 8 (recommended). B. Use only verified Pro Sound Effects from now on and retain existing original clips. C. Use only original sounds for new clips. D. Add another licensed Roblox music source after separate approval.
4. **Slasher Town:** A. Keep Slasher Town as the region name under Lantern's Rest (recommended). B. Rename the region display name to Hollow Lane. C. Rename it to Lantern Town. D. Revisit all region names together later.
5. **Rarity markers:** A. Keep current world effects and add small markers beside rarity words in item panels (recommended). B. Change nothing. C. Add markers in world space as well, within existing budgets. D. Enable rarity effects on minimal graphics after a performance check.
6. **Music timing:** A. Fix warning and chase sounds first, then add ambience and later music (recommended). B. Add hub music first. C. Add all Realm music before more sound effects. D. Use ambience only, without background music.

## Sources

1. games/extract/shared/src/shared/MapList.luau — Rifters repository at 31268c8. <https://github.com/systematic-creator/rifters/blob/31268c8/games/extract/shared/src/shared/MapList.luau> (checked 2026-12-29).
2. docs/bible/04-maps.md — Rifters repository at 31268c8. <https://github.com/systematic-creator/rifters/blob/31268c8/docs/bible/04-maps.md> (checked 2026-12-29).
3. docs/GAME_BIBLE.md — Rifters repository at 31268c8. <https://github.com/systematic-creator/rifters/blob/31268c8/docs/GAME_BIBLE.md> (checked 2026-12-29).
4. studio/docs/visual-direction.md — Rifters repository at 31268c8. <https://github.com/systematic-creator/rifters/blob/31268c8/studio/docs/visual-direction.md> (checked 2026-12-29).
5. docs/bible/07-art.md — Rifters repository at 31268c8. <https://github.com/systematic-creator/rifters/blob/31268c8/docs/bible/07-art.md> (checked 2026-12-29).
6. games/extract/shared/src/shared/Sounds.luau — Rifters repository at 31268c8. <https://github.com/systematic-creator/rifters/blob/31268c8/games/extract/shared/src/shared/Sounds.luau> (checked 2026-12-29).
7. docs/bible/08-audio.md — Rifters repository at 31268c8. <https://github.com/systematic-creator/rifters/blob/31268c8/docs/bible/08-audio.md> (checked 2026-12-29).
8. games/extract/shared/src/shared/Killers/thornmother.luau — Rifters repository at 31268c8. <https://github.com/systematic-creator/rifters/blob/31268c8/games/extract/shared/src/shared/Killers/thornmother.luau> (checked 2026-12-29).
9. games/extract/docs/audio-plan.md — Rifters repository at 31268c8. <https://github.com/systematic-creator/rifters/blob/31268c8/games/extract/docs/audio-plan.md> (checked 2026-12-29).
10. games/extract/shared/src/shared/ItemDb.luau — Rifters repository at 31268c8. <https://github.com/systematic-creator/rifters/blob/31268c8/games/extract/shared/src/shared/ItemDb.luau> (checked 2026-12-29).
11. games/extract/shared/src/client/LootFx.luau — Rifters repository at 31268c8. <https://github.com/systematic-creator/rifters/blob/31268c8/games/extract/shared/src/client/LootFx.luau> (checked 2026-12-29).
12. games/extract/docs/DECISIONS.md — Rifters repository at 31268c8. <https://github.com/systematic-creator/rifters/blob/31268c8/games/extract/docs/DECISIONS.md> (checked 2026-12-29).
13. docs/bible/01-pitch.md — Rifters repository at 31268c8. <https://github.com/systematic-creator/rifters/blob/31268c8/docs/bible/01-pitch.md> (checked 2026-12-29).
14. games/extract/docs/glossary.md — Rifters repository at 31268c8. <https://github.com/systematic-creator/rifters/blob/31268c8/games/extract/docs/glossary.md> (checked 2026-12-29).
15. Fortnite — Wikipedia contributors. <https://en.wikipedia.org/wiki/Fortnite> (checked 2026-12-29).
16. Fortnite Battle Royale — Wikipedia contributors. <https://en.wikipedia.org/wiki/Fortnite_Battle_Royale> (checked 2026-12-29).
17. Kingdom Hearts — Wikipedia contributors. <https://en.wikipedia.org/wiki/Kingdom_Hearts> (checked 2026-12-29).
18. Kingdom Hearts (video game) — Wikipedia contributors. <https://en.wikipedia.org/wiki/Kingdom_Hearts_(video_game)> (checked 2026-12-29).
19. Hades (video game) — Wikipedia contributors. <https://en.wikipedia.org/wiki/Hades_(video_game)> (checked 2026-12-29).
20. Hades — Steam / Supergiant Games. <https://store.steampowered.com/app/1145360/Hades/> (checked 2026-12-29).
21. Audio assets — Roblox. <https://create.roblox.com/docs/audio/assets> (checked 2026-12-29).
22. docs/bible/11-tech-rules.md — Rifters repository at 31268c8. <https://github.com/systematic-creator/rifters/blob/31268c8/docs/bible/11-tech-rules.md> (checked 2026-12-29).
23. games/extract/docs/audio-genres.md — Rifters repository at 31268c8. <https://github.com/systematic-creator/rifters/blob/31268c8/games/extract/docs/audio-genres.md> (checked 2026-12-29).
24. games/extract/docs/design.md — Rifters repository at 31268c8. <https://github.com/systematic-creator/rifters/blob/31268c8/games/extract/docs/design.md> (checked 2026-12-29).

Checks skipped: in-game visual and audio checks on Android and Xbox, live verification of individual audio asset licenses, moderation state of assets, and a full line-by-line search of every player-facing string.
