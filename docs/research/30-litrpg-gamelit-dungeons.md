# 30 — Dungeon Rifts: LitRPG and GameLit dungeons

**Target file:** `docs/research/30-litrpg-gamelit-dungeons.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

## Summary

LitRPG and GameLit stories make dungeons memorable through a clear entrance, a sequence of distinct challenges, a recognizable guardian and rewards that show progress. Rifters can use those general patterns with its own Realms, creatures and short system messages. Keep the origin of the rifts unknown (D279), keep extraction as the core loop, and leave out the violence, alcohol and adult humour found in some of the source stories.

## 1. Basis

Rifters main `1feef6d`, Game Bible rev 67 [1, 2, 3]. This report builds on the short-run proposal in research 29. The survey describes broad premises and limits plot detail. Secondary wiki descriptions are marked in Sources. Rifters adaptations are original proposals.

## 2. Novel survey

**Dungeon Crawler Carl.** Survivors descend through a vast dungeon built as an intergalactic broadcast. They encounter creatures, choose classes and gain gear, experience and attributes as they go deeper [4]. A series guide describes 18 floors [5]. The dungeon is also the setting for the wider struggle to survive, so individual encounters and the main story are tightly joined.

**Solo Leveling.** Gates open into dungeons containing monsters and, generally, a boss. Defeating the boss closes the gate. Gates and hunters share a ranking system, which tells readers how dangerous an entrance is [6, 7]. The wider society organizes hunting around these gates, while the protagonist's personal System gives him quests and rewards [8].

**The Wandering Inn.** The dungeon beneath Liscor is a persistent place beneath a living community. Its upper areas include resetting trapped rooms and a labyrinth, with a larger inner city farther down [9]. Adventurers and the nearby town connect dungeon exploration to everyday life. Its history is part of that world's lore; Rifters should not copy that approach of explaining where its portals came from.

**Defiance of the Fall.** The protagonist enters a System-governed multiverse and progresses through classes and skills [10]. Incursions bring invaders to Earth, and closing them is a wider challenge [11]. A tutorial rates performance and awards titles [12]. These are System challenges rather than only conventional multi-floor dungeons; they connect repeated combat challenges to the safety of the surrounding world.

**He Who Fights with Monsters.** The protagonist becomes an adventurer in another world and progresses through a combination of game-like abilities and cultivation [13]. Pocket dimensions attached to that world host trials and conflicts [14]. Quests name an objective and a reward, tying smaller adventures to the protagonist's training and relationships [15].

**Sufficiently Advanced Magic.** A tower contains shifting rooms, traps and monsters. Surviving its trials grants a magical attunement, and reaching the top is associated with a legendary reward [16]. The climb is personal because the protagonist follows his missing brother. A review discusses how preparation, allies and ingenuity matter alongside combat [16].

## 3. Tropes and rewards

| Trope | Example | Rifters adaptation |
|---|---|---|
| Visible entrance with a stated danger level | Ranked gates in Solo Leveling [7] | Show Realm, recommended level and run length before entry. |
| Floor with one distinct rule | Trapped rooms followed by a labyrinth in The Wandering Inn [9] | Give each of two short floors one simple rule. |
| Rooms that change between visits | Shifting tower in Sufficiently Advanced Magic [16] | Swap a small number of handcrafted room arrangements. |
| Guardian that ends the challenge | Boss closes a Solo Leveling gate [6] | End each run with an existing elite or boss. |
| Dungeon tied to a community | Liscor's dungeon [9] | Let hub factions comment on a completed dungeon without adding mandatory FP grinds. |
| Dramatic final reveal | Anticipation praised in coverage of Dungeon Crawler Carl [4] | Show a readable boss silhouette or hear an environmental cue before entering the final room. |

**Rewards.** The surveyed works use gear, experience, attributes, quest rewards, abilities and titles [4, 8, 12, 15, 16]. In a reader discussion, one fan specifically valued knowing exactly what loot was received, including its usefulness or value [17]. Another discussion of notifications favours larger displays for major achievements and condensed information for many small ones [18].

For Rifters, use existing XP and skill progress, a small amount of common materials, and occasional cosmetic titles. Show every reward by name and amount. Keep rare regional gear mainly in extraction raids. Do not copy random loot-box rewards or paid random items.

**System messages.** Readers do not all want the same amount of detail. One reader discussion criticizes notifications that merely state obvious things [19]. Make each Rifters message tell the player something useful: a new objective, a change in danger or a reward earned.

## 4. Tone and rating

Dungeon Crawler Carl includes graphic violence, strong language and substance use [20]. Some other surveyed dungeons include disturbing monster designs [9]. Solo Leveling also includes quests involving killing humans [8]. None of those elements should transfer.

Follow Bible 10 [3]: no alcohol or alcohol-related props, no controlled substances, no gore, no sexual content and no strong profanity. Defeated enemies fade or collapse. Use unrealistic violence against monsters, readable telegraphs and an escape route. Keep the hub calm. Theme Rust Lands dungeons around mines, workshops and dry storage, without depicting drinking. Do not mock players in failure messages.

Use only general storytelling patterns. Do not copy characters, named dungeons, logos, distinctive system voices or passages from these works.

## 5. Proposal for the five Realms

Use the same short structure in every Realm: entry, first floor, second floor with an optional side room, final encounter and return to the hub. Each Realm changes the setting and enemies, not the basic rules.

| Realm | Proposed setting and floor ideas | Enemies and final encounter | Availability |
|---|---|---|---|
| Lantern's Rest | An old cinema with foggy screening rooms; second floor is a pine-filled passage behind the stage | Gremlins and Hollowed Townsfolk; Butcher or Masked Slasher | First dungeon |
| Rust Lands | A dry mine leading into a workshop beneath a collapsed highway | Prospector Husks and Dust Coyotes; Shade or Trapper | Second dungeon |
| Sundered Realm | Rune-lit halls where lighting two lanterns opens the next passage | Existing Sundered Realm enemies; Oathbound Guardian or Hollow Knight | When the Realm is available |
| Wacky World | A closed toy parade route with oversized moving props and harmless slapstick | Use existing released Wacky World content when available | Held until Rust Lands is live |
| Neon Spire | A maintenance passage between glowing signs, with alternating light and shadow | To be chosen when that Realm is designed | Post-launch |

Connect dungeons to the wider story through small observations: a lantern left by a previous traveller, a workshop note, or a faction's comment in the hub. Never explain who or what created the rifts (D279). Dungeon completion does not unlock raid regions.

Save bestiary encounters using existing Codex rules. If a dungeon awards a lore page, commit it only after successful completion and return, consistent with D286's distinction between encounters and extracted lore.

**Original example messages.** All reward values below are illustrative proposals.

| Event | Message | Full | Reduced | Off |
|---|---|---|---|---|
| Enter | Floor 1 of 2 | Short banner | Objective line only | Objective line only |
| Room cleared | Room clear · +20 XP | Small XP popup | Merge into one XP popup | No popup; include in results |
| Optional route | Side room: quiet passage | Short banner | Objective line only | Objective line only |
| Final encounter | Butcher · Elite | Show boss label and short banner | Boss label only | Persistent boss label only, as essential information |
| First clear | First clear: Lantern's Rest | Hub summary | Hub summary | Hub summary, opened as the normal result screen |
| Reward | +3 Scrap Metal | Hub summary | Hub summary | Hub summary |
| Title | Title earned: Quiet Footsteps | One hub notice | Hub summary | Hub summary |
| Failed run | Run ended. Your gear is safe. | Result screen | Result screen | Result screen |

The longest messages above should still be checked at large text sizes. Keep popups within D96 limits and never pause combat. Off removes celebratory popups, while persistent objectives, boss warnings and the final result remain available.

## 6. Conflicts found

- Solo Leveling and Defiance of the Fall eventually explain their supernatural systems. Rifters must leave rift origins unknown (D279).
- Random reward boxes are common in some LitRPG stories, but paid random items are prohibited in Rifters (Bible 10 and 14).
- Some novel titles grant permanent combat bonuses. Any Rifters dungeon title should be cosmetic unless the owner approves a progression effect.
- D286 refers to extraction for lore. Dungeon Rifts needs an explicit equivalent: a successful dungeon completion returns the player to the hub.
- Using region bosses unchanged may exceed the short run length because bosses revive. Research 29 recommends starting with an existing elite.
- D396 may change the economy. Treat all reward examples as placeholders for later simulation.

## 7. Recommendations

| Priority | Recommendation |
|---|---|
| 1 | Build the first dungeon around one clear entrance, two distinct floors and one guardian. |
| 2 | Use short, specific messages under the existing Popups setting. |
| 3 | Award predictable, modest rewards and cosmetic titles. |
| 4 | Write small observational lore snippets that preserve the unknown origin of rifts. |
| 5 | Review every message and environmental prop against Bible 10. |

## 8. Open questions for the owner

1. **System voice:** A (recommended): neutral, clear messages across all Realms. B: slightly different wording in each Realm. C: a recurring fictional messenger. D: minimal messages showing only numbers and objectives.
2. **Dungeon lore:** A (recommended): short optional lore pages for the existing Codex. B: environmental objects only. C: hub dialogue only. D: no new lore.
3. **First-clear rewards:** A (recommended): a cosmetic title for the first clear of each Realm's dungeon. B: a small bonus of common materials. C: both. D: no first-clear reward.

## Sources

1. Rifters Game Bible, rev 67. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/docs/GAME_BIBLE.md> (checked 2026-12-30).
2. Rifters decision log. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/games/extract/docs/DECISIONS.md> (checked 2026-12-30).
3. Rifters specifications. <https://github.com/systematic-creator/rifters/tree/1feef6db1eb630449bed3de71cce6d52411e8930/docs/specs> (checked 2026-12-30).
4. Wikipedia, Dungeon Crawler Carl. <https://en.wikipedia.org/wiki/Dungeon_Crawler_Carl> (checked 2026-12-30).
5. The Crawler's Cookbook, series introduction (secondary). <https://crawlerscookbook.com/what-is-dcc/> (checked 2026-12-30).
6. Solo Leveling Wiki, Dungeons (secondary). <https://solo-leveling.fandom.com/wiki/Dungeons> (checked 2026-12-30).
7. CBR, Solo Leveling gates explained (secondary). <https://www.cbr.com/solo-leveling-gates-explained/> (checked 2026-12-30).
8. GameRant, Solo Leveling System abilities (secondary). <https://www.gamerant.com/solo-leveling-all-abilities-sung-jinwoo-system/> (checked 2026-12-30).
9. The Wandering Inn Wiki, Liscor's Dungeon (secondary). <https://wiki.wanderinginn.com/Liscor%27s_Dungeon> (checked 2026-12-30).
10. Aethon Books, Defiance of the Fall. <https://aethonbooks.com/book/defiance-of-the-fall/> (checked 2026-12-30).
11. Defiance of the Fall Wiki, Incursions (secondary). <https://defiance-of-the-fall.fandom.com/wiki/Incursions> (checked 2026-12-30).
12. Defiance of the Fall Wiki, Tutorial (secondary). <https://defiance-of-the-fall.fandom.com/wiki/Tutorial> (checked 2026-12-30).
13. Wikipedia, He Who Fights with Monsters. <https://en.wikipedia.org/wiki/He_Who_Fights_with_Monsters> (checked 2026-12-30).
14. Chewy Bits, astral spaces in He Who Fights with Monsters (secondary). <https://chewybits.com/he-who-fights-with-monsters/astral-spaces-explained/> (checked 2026-12-30).
15. He Who Fights with Monsters Wiki, Quest System (secondary). <https://he-who-fights-with-monsters.fandom.com/wiki/Quest_System> (checked 2026-12-30).
16. Fantasy-Faction, review of Sufficiently Advanced Magic. <https://fantasy-faction.com/2018/sufficiently-advanced-magic-by-andrew-rowe-spfbo-review/> (checked 2026-12-30).
17. Reddit r/litrpg, Favorite LitRPG Tropes. <https://www.reddit.com/r/litrpg/comments/103g381/favorite_litrpg_tropes/> (checked 2026-12-30).
18. Reddit r/royalroad, LitRPG notifications. <https://www.reddit.com/r/royalroad/comments/1w2r02p/a_quickish_breakdown_of_litrpg_notifications/> (checked 2026-12-30).
19. Reddit r/litrpg, discussion of obvious system notifications. <https://www.reddit.com/r/litrpg/comments/1on948j/system_notification_obvious_observation> (checked 2026-12-30).
20. Common Sense Media, Dungeon Crawler Carl review. <https://www.commonsensemedia.org/book-reviews/dungeon-crawler-carl> (checked 2026-12-30).

Checks skipped: full reading of the novels; every fan discussion about these works; on-device checks of message length on phone and Xbox.
