# 03 — Combat, classes and stealth: kits, resources, skill trees and power caps

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](../../games/extract/docs/DECISIONS.md). Building waits for signed-off specs.
>
> - **D299 Class strikes and the magic ban.** *Lead interpretation, pending owner change:* class strikes hit **elites only** among boss tiers (D242), and D86's ban on damage spells against bosses still holds. Because elites are a boss tier (D67), only **non-spell strikes** hit them; magic stays utility against every boss tier. *(2026-12-29: see D303. The owner corrected this: class strikes, including spells, can hit elites; the D86 spell ban still applies to bosses, quest bosses and region bosses.)*
> - **D303 Class strikes, including spells, hit elites** (rev 53, 2026-12-29). Class strikes, **including spells**, can hit **elites**. D86's ban on damage spells against bosses still applies to **bosses, quest bosses and region bosses**.

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D219 Class pick waits for the new hub.** The required class pick (D65) **waits for the new hub** (Hub V2).
> - **D232 Higher damage cap against mobs.** The combined damage cap is **raised against mobs only**, an exception to the caps kept by D169. *Lead interpretation, pending owner change:* +25% against mobs; bosses stay at +15% and the damage-taken cap is unchanged.
> - **D233 Ambush limit.** Ambush damage has a **separate limit of up to 1.75x**, outside the combined damage cap. Replaces Bible 3.2's placement of ambush inside the combined caps.
> - **D234 No numeric boss target.** The numeric boss-difficulty target (a maxed player loses at least 90% of straight fights) is **dropped**. *Lead interpretation, pending owner change:* judge boss difficulty by playtests on phone and Xbox; bosses still stay dangerous.
> - **D242 Class strikes and elites.** Class strikes can hit **elites**, but not higher bosses. *Design note:* D86 still bars damage spells against bosses; see research 24. *(2026-12-29: see D299.)*
> - **D243 Vanish slot.** Vanish becomes a **replaceable skill** that takes a skill slot, instead of a separate control.

**Target file:** `docs/research/03-combat-classes-and-stealth.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `02fbffc`, Game Bible rev 49, and the first two reports of this research pass. This report responds to sys_owner's request for a full research pass. New features remain on hold until the pass ends and sys_owner signs off. All new numbers, names and timings below are proposals.

## Summary

- Keep **melee weapons and no guns**. Use class skills, morphs and utility magic to make the classes feel different.
- First fixes: connect dodge invulnerability to damage, open all four active slots at level 1 (D175), let basic hits build class resources, and make class selection work in the current hub.
- Keep the **eight launch classes** (D129) and the remaining five draft classes for later updates.
- Keep the existing **combined caps**, as D169 requires, unless sys_owner chooses a change. Give builds distinct abilities so upgrades still feel meaningful.
- Keep stealth available to every class. Add clear detection cues and connect stealth actions to Stealth XP and rewards.

## 1. What ships today versus what the docs say

Paths below are relative to `games/extract/` unless noted.

| Area | Built code | Documents |
| --- | --- | --- |
| Kits | Eight kits in `shared/src/shared/ClassKits.luau`, each with three skills drawn from four effect types: strike, heal, stamina and decoy. Strikes deal 8–18 damage and hit mobs only. Every strike is an area around the player | Bible 3.2: active kits with short-cooldown skills. Bible 3.2 also still calls weapons escape tools |
| Slots | `ClassKits.SlotLevels` opens slots at levels 1, 5, 15 and 25 | D62 records those levels. The later D175 fills slots 1–3 at level 1 and reserves slot 4 for Movement |
| Dodge | `DodgeRules.luau`: 10 studs in 0.25 s, 3 s cooldown, 1.5 stamina. The server marks `Dodging` for 0.2 s; no damage code reads it | D169: dodge with a brief invulnerability window |
| Resources | `ClassResources.luau` implements all three resource families. Build & Spend gains come from skill strikes and dodges; no basic-melee gain was found | D171: Build & Spend builds from landing hits, dodging or parrying |
| Class choice | `ClassProfile.luau` supports a saved choice. `ClassPickPanel.luau` does not mount unless `Config.Hub.LayoutV2` is on; it is off | Class choice is mandatory before regular raids |
| Trees | No class trees, Rift Shards or class change found | D42, D43, D45, D103, D175 |
| Gear | `GearAffixes.luau` rolls affixes with caps; no combat application of those totals was found | D169 and D170: gear and stealth affixes |
| Stealth | Crouch, ambush and a separate Vanish action exist (`StealthRules.luau`, `Stealth.luau`). Stealth unlocks are listed, but `SkillLevels.Awards` defines only search and kill awards | D170: full stealth build path with slow Stealth leveling |

## 2. Reference comparison — verified facts

| Game | Verified mechanics | Lesson for Rifters (proposal) |
| --- | --- | --- |
| **Diablo IV** | Skill trees customize abilities [1]. A report from before release describes free basic skills, often generating resources, and stronger skills that spend a class resource. Passives can change how other skills work [2] | Let the free basic attack feed resource pools |
| **Path of Exile 2** | Active skill gems perform abilities; support gems modify them. It also has a passive tree and a dodge roll [3] | Use a small number of morphs instead of a very large tree |
| **Hades** | A dash briefly makes the player intangible. During a run, the player chooses between effects that change attacks or other abilities [4]. Attack windups give a moment to decide where to dash [5] | Make dodge protection real and keep windups readable |
| **Warframe** | Abilities mostly spend limited energy. On Xbox, four abilities share the right bumper [6, 7] | Keep abilities in one consistent menu, and leave frequent dodges on a direct button |
| **Mark of the Ninja** | Noise is drawn as an expanding circle. Suspicious guards show a question mark and search. Passing enemies unseen earns points [8] | Show noise and suspicion, and reward avoiding enemies |
| **Metal Gear Solid V** | The same open world allows stealth or direct combat, and players have decoys [9]. A guide says hiding lets an alert calm down and guards return to patrol [10] | Let detection subside after a successful escape |

## 3. Combat model — proposal

| Rule | Current | Recommended |
| --- | --- | --- |
| Basic attack | Equipped melee weapon. Crowbar: 22 damage, 0.8 s between swings, range 6 (`Weapons.luau`) | Keep melee. No guns. Validate every hit on the server |
| Ranged | No ranged weapons; ranged affinity is dormant (D44) | Keep dormant for now. **Owner option later:** non-firearm thrown tools with short range and automatic target selection on phone, using existing skill slots |
| Magic | Utility magic; no damage spells against bosses (D86) | Keep magic as wards, marks, light and decoys. Existing Rune Pulse may still hurt mobs |
| Skills | Five decoys and four stamina skills across the roster; effects overlap | Keep IDs. Use morphs to distinguish classes, as in section 5 |
| Bosses | Basic melee hits bosses; class strikes never do | Keep strike skills off bosses for now, preserving boss danger. Revisit only if sys_owner chooses an alternative in section 4 |
| Dodge | Movement only | Mob and boss attacks miss during the existing 0.2 s window. Keep hazards damaging players initially. Show a distinct visual cue when a dodge avoids an attack |
| Healing | Bandage 25 health, medkit 75 (`ItemDb.luau`); skill heals 10–15 over time | Keep values. Do not add automatic regeneration during combat. Show remaining healing supplies near the health bar |
| Readability | Windup, strike and recovery animations (D168) | Pair animations with a simple shape on the ground for area attacks, using primitive parts. Target at least **0.5 s** of warning for any new attack; leave existing telegraphs unchanged (Bible 3.15) |

Time-to-kill targets for a solo player with a suitable weapon, against an enemy in the same level band (proposed):

| Enemy | Basis in current data | Proposed target |
| --- | --- | --- |
| Common mob | Level-5 mob health is 15–90 (Bible 3.4). A base crowbar needs 1 to 5 hits: at most about 3.2 s from first to last hit | **1–4 s** |
| Elite | Two knockdowns at most (D69) | **15–25 s** |
| Boss | Revives once (D69) | **30–45 s**, including the 20 s knockout |
| Quest boss | Revives twice | **50–70 s** |
| Region boss | Revives three times | **80–120 s** |

These are playtest targets, not measured results. A boss with one knockout needs at least 20 s for that knockout alone; a region boss needs at least 60 s. Three knockouts leave little room in a region-boss fight within 2 minutes, so measure before changing anything. Keep existing boss health scaling for squads (D72, D85).

Rift Challenges are only one way to earn loot. Do not require any class to fight a boss to extract, consistent with the second report's timeline.

## 4. Power caps

The Bible's stated reason for the 90% target predates D169: bosses were meant to dominate their region (Bible rev 8). D169 kept the combined caps. Therefore the default recommendation retains them. Use new behaviors, morphs and stealth options to provide progression.

| Effect (all sources combined) | Current | Recommended default | Clearly marked owner option |
| --- | --- | --- | --- |
| Damage dealt | +15% | Keep +15% | +25% |
| Damage taken from bosses | −10% | Keep −10% | −15% |
| Max health | +15, from a base of 100 | Keep +15 | Keep +15 |
| Stamina | +25% | Keep | Keep |
| Sprint speed | +0 | Keep | Keep |
| Search time | −25% | Keep | Keep |
| Cooldowns | −20% | Keep | Keep |
| Weapon damage ceilings | 110 per hit and under 899 per weapon (D51) | Keep D51 | Keep D51 |
| Crits | 10% chance, ×1.5 damage (`PopupRules.luau`) | Keep | Keep |
| Ambush | Mob ×1.5, up to ×1.75; boss ×1.2, or ×1.3 for the Wayfarer | Record as a separate, single opening-hit rule, then apply the final weapon ceiling | Same |
| Gear-only caps in code | Crit 10, haste 10, life on hit 5, noise 25%, ambush 25, crouch speed 20 | Record these draft caps in the Bible after review, counting each inside any applicable combined cap | Same |
| Resource bonuses | +25% each for maximum, regeneration and gain | Record in the Bible | Same |
| Boss test | A player maxed for the band loses at least 90% of straight fights (75% at 10 levels above, 60% at 20 above) | Keep this simulation target, and add a separate playtest in which the player dodges according to telegraphs | Replace the 90% target with a test based on skilled play |

D51 and the boss rules need one shared order of operations: weapon damage, combined bonuses, crit or ambush, then the final ceiling. If both a crit and an ambush apply, propose using only the ambush multiplier, so they do not multiply together.

If sys_owner later allows class strikes to affect bosses, propose that physical strikes deal reduced damage, never stun bosses, and count toward the minimum of 5 hits per health bar. Keep D86's ban on damage spells against bosses. Run the encounter simulation before adopting any change.

## 5. Classes

The 13-class draft (D40) is the full roster. D86 named six launch classes; D129 added the Scrapper and Wayfarer, giving the eight kits now in code. Treat **D129 as the current launch lineup**. Existing internal IDs stay unchanged.

| Class | Realm | Availability | Resource (D171) | Current kit | Proposed distinction, mainly through morphs |
| --- | --- | --- | --- | --- | --- |
| Lamplighter | Lantern's Rest | Launch | Lumens, Steady Regen | Strike, decoy, heal | Scout: morph decoy to reveal nearby enemies briefly |
| Sexton | Lantern's Rest | Launch | Resolve, Build & Spend | Strike, decoy, heal | Front line: morph sweep into a wider arc |
| Drover | Rust Lands | Launch | Grit, Build & Spend | Strike with stun, stamina, decoy | Crowd control: morph stamina skill to restore stamina and reduce noise briefly |
| Prospector | Rust Lands | Launch | Charges | Strong strike, decoy, heal | Explorer: morph decoy to reveal the rarity of one nearby container |
| Scrapper | Rust Lands | Launch | Torque, Build & Spend | Strike, heal, stamina | Salvager: morph heal into a choice between more healing and repairing a little weapon durability |
| Wayfarer | Rust Lands | Launch | Focus, Charges | Strike with longest stun, decoy, stamina | Stealth specialist; keep its existing ambush bonus |
| Knight | Sundered Realm | Launch | Valor, Build & Spend | Strike, heal, stamina | Guardian: morph stamina skill into a short ward |
| Runecaller | Sundered Realm | Launch | Mana, Steady Regen | Strike, decoy, heal | Rift arts: morph decoy into a light that marks enemies |
| Herbwarden | Sundered Realm | First update (D86) | Verdance, Steady Regen | No kit yet | Support and foraging |
| Prankster | Wacky World | When its map exists | Gags, Charges | No kit yet | Distraction and slapstick control |
| Gizmo Tinker | Wacky World | When its map exists | Cells, Charges | No kit yet | Gadgets and repair |
| Void Salvager | Neon Spire | Locked pending map and owner decision | Pulse, Charges | No kit yet | Scavenging and safe retreat |
| Circuit Adept | Neon Spire | Locked pending map and owner decision | Volt, Steady Regen | No kit yet | Detection and short control |

Every class should remain playable alone. Support skills must still give the caster a self effect.

Resources: keep the three families. Steady pools hold 100 and regain 4 per second; Build & Spend pools start at 30 of 100; Charges pools start with 3 pips and regain one every 12 s.

- Give Build & Spend pools **6 resource per landed basic melee hit** (proposed), including hits on bosses, so fighting a boss does not starve these classes. Avoid granting resources from a missed swing.
- Also give Build & Spend classes **6 resource per unseen container search** (proposed), once per container, so stealth builds can use their skills.
- Show why a skill failed: not enough resource, or cooldown.
- Keep stat growth as D39. Classes receive either 2 or 3 points per level; compare their playtest results before considering any change, because the combined caps limit the difference.
- Allow the existing class picker to open from the current hub without switching on the entire new hub layout. Later build class change under D43 and D103.

## 6. Trees and slots — proposal

Apply D175 as the newer decision. Keep D62's controls where they do not conflict.

| Slot | Opens | Equipped at level 1 | Phone | Xbox | Keyboard |
| --- | --- | --- | --- | --- | --- |
| Active 1 | 1 | First signature skill | Tap Skills | Hold LB + face button | Q |
| Active 2 | 1 | Second signature skill | Hold Skills, fan out | Hold LB + face button | R |
| Active 3 | 1 | Third signature skill | Hold Skills, fan out | Hold LB + face button | Z |
| Active 4: Movement | 1 | Dodge | Existing Dodge button | Existing Dodge button (B) | C for Dodge; X remains an alternate skill input |
| Passives 1–4 | 5, 15, 25, 35 | Empty | Passive list in character menu | Same | Same |

The control details belong to the controls report. Test that Dodge remains a single press on every device, since waiting to open a menu makes dodging late.

| Tree tier | Character level | Proposed contents | Base cost per rank |
| --- | --- | --- | --- |
| I | 1 | General and class passives for fighting and stealth; first alternate skills; first movement alternative | 1 |
| II | 15 | Skill ranks and first morphs; additional movement skills | 2 |
| III | 35 | Second morph choices, resource interactions | 3 |
| IV | 60 | Advanced morphs for later level caps | 4 |
| V | 85 | Final specialization choices | 6 |

- **Rift Shards:** 1 per level (D42), plus rare quest and event rewards, drafted at about 15 in `docs/classes.md`. Grant level shards only when the level increases, once, on the server. Give the same one-time level awards retroactively to existing players.
- Do not sell Rift Shards for Robux. Do not tie them to faction FP.
- **Limited purchases:** a full tree is designed to cost about 416, and a maxed player should buy about 28% of one tree (D42). Keep adding free base-template skills to the general pool (D104).
- The live level cap is 50, so build tiers I–III first. Tier I must include useful passives because the first passive slot opens at level 5.
- **Morphs:** propose at most **two choices per skill**, and only one equipped morph at a time. A player can always return to the original signature skill for free.
- **Movement:** moving skills replace Dodge in slot 4. Give each one at least the default dodge's protection, or fall back to Dodge, so equipping one never removes the ability to dodge. Use simple movement that collides with walls at first.
- Allow swapping equipped, already unlocked skills in the hub for free. Resetting purchased tree choices follows the existing class-change rules; any separate respec needs an owner decision.

## 7. Stealth — proposal

| Element | Current | Recommended |
| --- | --- | --- |
| Crouch | 55% of walk speed; footstep noise 35%; sight range 60% | Keep initially |
| Ambush | Unaware enemy, from crouch or behind: mob ×1.5, Wayfarer ×1.75; boss ×1.2, Wayfarer ×1.3 | Extend the stealth bonus to other classes through a tree passive, under the same ×1.75 maximum |
| Detection | Minimap pings nearby, chasing or attacking enemies | Add a small two-stage icon above nearby suspicious enemies: **noticing**, then **alert**. Show a brief ring for the player's own noise while crouched |
| Vanish | Every class can use a separate Vanish action: 2.5 s, cooldown 30 s. Mobs forget the player for 4 s; a boss chase breaks for 2 s | Keep the current action for every class for now. When trees arrive, add stealth passives that any class can buy, and migrate Vanish into a skill slot only after sys_owner approves |
| Vanish ending | The checked Vanish code ends it after 2.5 s | End Vanish when the player attacks or uses a damaging skill; keep extraction noisy |
| Rewards | Stealth unlocks at skill levels 10, 20, 30, 40 and 50 | Award Stealth XP now |

Balance between fighting and stealth:
- Award **6 Stealth XP** (proposed) for a container searched while crouched and unseen, once per container and in addition to the normal search XP.
- Award **12 Stealth XP** (proposed) for an ambush or for slipping past a pack, once per enemy or pack per raid. Do not reward repeated crouching or triggering the same enemy.
- Compare with Combat's current **15 XP per credited mob kill**. Both remain slow skills.
- Fighting gives mob drops, capped at 150 Credits per player per raid (D143). Stealth saves time, health and weapon durability and reaches deeper containers. Keep the approved bonus rare-cache loot (D170), but give a smaller early benefit, because the first rare-cache bonus is at Stealth level 40. Proposal: from **Stealth level 5**, the first **2** unseen container searches per raid have a **5%** chance of one extra common or uncommon item, within existing loot caps.
- No extra FP from stealth or combat.
- In squads, an enemy alerts on the player it detects first; do not automatically reveal every squadmate. Test this on the server.
- Track extraction rate, banked value and deaths for stealth, combat and mixed raids. If stealth raids bank less than **80%** or more than **120%** of combat raids of similar length (proposed), adjust.

## 8. Conflicts found

1. Bible 3.2 still calls weapons "escape tools, not a way to farm bosses", while D169 makes fighting a central part of delving.
2. D62 and `ClassKits.luau` open active slots at levels 1, 5, 15 and 25; D175 opens the full kit at level 1. Bible 3.15 and `docs/classes.md` section 4 still repeat D62.
3. D169 keeps the combined caps of +15% damage, while D170 adds ambush multipliers up to ×1.75 in code. The documents do not say how these combine.
4. D171 says hitting enemies builds resources; the code's Build & Spend pools gain from skill strikes and dodges, not basic melee.
5. D86 and the D129 roster are both written in `docs/classes.md`. The later eight-class lineup is explained there, but Bible 3.19 still summarizes it in a way that can be read as six.
6. `docs/classes.md` opens by saying no class code exists, although kits and class storage do.
7. Fantasy classes launch although `MapList.luau` registers only Lantern's Rest and Rust Lands.
8. `docs/progression.md` says every active skill has a cooldown of 60–150 s; `ClassKits.luau` sets 10–40 s.
9. D169 says dodge has invulnerability; the dodge window is only marked in code.
10. D170 defines Stealth XP and stealth gear affixes; no Stealth XP award or combat use of gear affixes was found. D170 describes vanish as a tool for a stealth build, while current code gives every class a separate Vanish control.
11. Bible 3.15 describes combined caps applying to all sources, while `docs/progression.md` says wards count separately. Additional gear caps exist only in code.
12. The class picker requires the new hub layout, which is disabled.

## 9. Recommendations

| Change | When | Reason |
| --- | --- | --- |
| Connect the dodge window to mob and boss damage | First | Fulfills D169 |
| Open all active slots at level 1 | First | Follows D175 |
| Make the class picker available in the current hub | First | Players otherwise receive only the default kit |
| Let basic hits build resources | First | Follows D171 |
| Add Stealth XP and detection cues | First | Makes D170 playable |
| Apply gear affixes through one shared cap calculation | First | Connects loot to progression |
| Build tree tiers I–III, Rift Shards and class change | Next | Adds lasting build choices |
| Add morphs that distinguish overlapping kits | Next | Keeps existing IDs and starter kits |
| Add later classes and tree tiers IV–V | Later | Depends on maps and level caps |
| Consider ranged tools or higher caps | Only after owner decision | Changes existing owner decisions |

## 10. Open questions for the owner

1. **Power caps:** A. Keep current caps and clarify the separate ambush rule (recommended). B. Raise damage to +25% and damage reduction to −15%, changing D169's retained caps. C. Raise only damage against mobs. D. Remove percentage caps and rely only on weapon ceilings.
2. **Boss difficulty:** A. Keep the 90% straight-fight test and add a skilled dodging playtest (recommended). B. Lower the straight-fight loss target to 70%. C. Keep 90% only for region bosses. D. Remove the numerical target.
3. **Skills against bosses:** A. Keep class strikes limited to mobs (recommended). B. Allow physical strikes against bosses at reduced damage, with no stun. C. Allow all strikes, including magic, against bosses, changing D86. D. Allow strikes only against elites.
4. **Ranged combat:** A. Keep melee only (recommended). B. Later add short-range thrown tools. C. Add ranged weapons as a findable category. D. Allow attacks of any range for some classes.
5. **Vanish in skill trees:** A. Keep the current separate Vanish control for every class until trees are tested (recommended). B. Move Vanish into slots 1–3 as a replaceable skill. C. Move Vanish into the Movement slot. D. Limit Vanish to the Wayfarer and later stealth classes.
6. **Class picker:** A. Offer the picker in the current hub now (recommended). B. Wait for the new hub layout. C. Add the picker to the Ready-Up screen. D. Offer both the current hub and the Ready-Up screen.

## Sources

1. Diablo IV — Wikipedia contributors. <https://en.wikipedia.org/wiki/Diablo_IV> (checked 2026-12-29).
2. Blizzard shares details on classes and skills in Diablo IV — RPG Site. <https://www.rpgsite.net/news/14093-blizzard-shares-details-on-classes-and-skills-in-diablo-iv> (checked 2026-12-29). Secondary report; older.
3. Path of Exile 2 — Wikipedia contributors. <https://en.wikipedia.org/wiki/Path_of_Exile_2> (checked 2026-12-29).
4. Hades — Wikipedia contributors. <https://en.wikipedia.org/wiki/Hades_(video_game)> (checked 2026-12-29).
5. How Video Games Telegraph Enemy Attacks — Goomba Stomp Magazine. <https://goombastomp.com/how-video-games-tell-you-an-attack-is-coming/> (checked 2026-12-29). Secondary article.
6. Abilities — WARFRAME Wiki. <https://wiki.warframe.com/w/Abilities> (checked 2026-12-29).
7. Controls — WARFRAME Wiki. <https://wiki.warframe.com/w/Controls> (checked 2026-12-29).
8. Mark of the Ninja — Wikipedia contributors. <https://en.wikipedia.org/wiki/Mark_of_the_Ninja> (checked 2026-12-29).
9. Metal Gear Solid V: The Phantom Pain — Wikipedia contributors. <https://en.wikipedia.org/wiki/Metal_Gear_Solid_V:_The_Phantom_Pain> (checked 2026-12-29).
10. MGS 5 The Phantom Pain: Enemies' states of alert — Gamepressure.com. <https://www.gamepressure.com/mgs5thephantompain/enemies-states-of-alert/z27b18> (checked 2026-12-29). Secondary guide; older.

Checks skipped: phone and Xbox playtests; combat and economy simulations; automated tests and builds (documentation only); live-server behavior.
