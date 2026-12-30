> Part of the [Game Bible](../GAME_BIBLE.md) (revision on the index page). Edit the chunk, then bump the revision and add a decision-log line as section 0 says.

## 2. The core loop

```
 HUB ──deploy──▶ RAID ──search──▶ loot ──extract──▶ STASH ──sell / buy / upgrade──▶ HUB
  ▲                │                                   ▲
  │                └── die / disconnect / Rift collapse: carried items and loadout are lost
                     (at 0:00 the Rift escalates instead of ending the raid, D169; a later collapse ends it)
      (approved, not built yet, D63, D78: a 1-slot Safe Pocket keeps one item through death and MIA, and through leaving mid-raid (D127), any item except legendaries and quest items, swappable mid-raid (D88);
       every raid comes with a free Camp Kit (crowbar, 2 bandages, battery, Zip Soda; cannot be sold or salvaged, D89), for everyone, always;
       loadout protected until the player reaches level 5, while loot found in the raid is still lost (D90); full loss otherwise. Build all three before the tutorial depends on them; they stay free)
  └────────────────────── next raid with better gear ◀──┘
```

1. **Hub:** check the stash, sell at the trader, buy supplies at the General Store, pick a loadout (the items you risk), talk to faction vendors, then go to the **Central Rift Portal** (D178) and open the **Ready-Up panel**: pick a Realm and map and queue Solo, in Duos or in a Party of up to 4. Solo, Fill Off or a full ready party launches at once; Fill On has a 15 to 20 s Launch Now fallback. (Until Hub V2 is switched on, the older gateways with a 10 s countdown are still live.) Before launch the squad's leader picks a **region** and a **rift point** on a Drop Select screen (20 s, defaults to the leader's last drop if it is still valid), and the whole squad drops at that rift point (3.17).
2. **Raid:** the squad teleports to a fresh reserved server of that map and lands at the chosen rift point. Search containers and loot spots, manage backpack slots and weight, use bandages, medkits and batteries, fight, outrun or slip past bosses and mobs, avoid hazards. Each map has one base raid timer of 10 to 12 minutes (D143). At 0:00 **Rift Escalation** (D169, 3.1) makes enemies stronger and loot rarer instead of ending the raid; the Rift collapses later, and anyone still inside loses the haul. How long escalation lasts is an open owner question.
3. **Search:** hold the prompt on a container (1.5 to 4 s by type); it opens, noise is made, loot drops in front of it. Loose loot is picked up with a prompt. Everything is rolled on the server.
4. **Extract:** stand in an extract zone for its countdown (leaving resets it; it makes noise). Rift points are exits too (built: `RiftRules`, see `docs/status.md`); every exit is sealed for the first 60 s (3.17). Success: the carried items go to the stash, XP equals the value carried, back to the hub.
5. **Stash:** what you extracted is safe. You sell it, hand it to quests, or save it for gear and the Convergence.

Source: `docs/design.md` sections 3 to 6, `shared/src/server/RaidManager.luau`, `Extraction.luau`, `HubServer.luau`.

**LitRPG feel, game-wide (D81):** the whole game shows progress in a LitRPG style to raise the reward feel: a visible level-up moment for every class and genre, visible stat gains, damage and XP popups where they fit, boss tier and level labels, with the plain rarity names Common, Uncommon, Rare, Epic and Legendary in every genre (D95; supersedes D93). Level-up: a short raid banner of about 1.2 s and a full stat card in the hub; small damage and XP popups; a Full / Reduced / Off setting (D96). Feedback only; XP rates and slow faction progression are unchanged. `docs/design.md` section 6.

**Delve & Bank (D169, rev 39, owner Dec 21, 2026):** the loop leans out of mandatory hide-and-stealth extraction and into Diablo / RuneScape / LitRPG action progression. The five steps stay, reframed: **rift in, delve** (push deeper into the region and fight for better drops with your class kit), **bank** (extract when your pack is full or the Rift escalates, 3.1). Whatever you have not banked is still lost on death, disconnect or leaving mid-raid, so the risk-reward choice stays. Staying quiet is an optional Rogue / ambush bonus, not a requirement for every class. Lantern's Rest keeps its moody Diablo Act I horror atmosphere without turning the whole game into stealth-horror.

**Viable stealth (D170, rev 40, owner Dec 21, 2026):** staying quiet is no longer only a minor Rogue / ambush bonus. Stealth stays optional, but it is a **full, viable build path** alongside fighting: ambush from crouch or behind, slip past heavy packs with quiet movement and cover, disengage with vanish or smoke-step, level the slow Stealth skill and gear for -Noise, +Ambush Damage and +Crouch Speed (3.1, 3.6, 3.15).
**Minimap and Rift Challenges (D172, D173, rev 42, owner Dec 21, 2026):** while delving, a semi-transparent minimap points to nearby extraction rifts, relevant quest markers and Wits-pinged enemies, and expands into a full map with location names, region borders and locks, and evac points. Optional floating Rift Challenges, color-coded by rarity, offer timed, wave or survival fights for rewards that scale with rarity, adding risk-reward choices on top of banking before the Rift escalates (3.1).
