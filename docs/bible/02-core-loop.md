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
2. **Raid:** the squad teleports to a fresh reserved server of that map and lands at the chosen rift point. Search containers and loot spots, manage backpack slots and weight, use bandages, medkits and batteries, fight, outrun or slip past bosses and mobs, avoid hazards. Each map has one base raid timer of 10 to 12 minutes (D143). At 0:00 **Rift Escalation** (D169, 3.1) makes enemies stronger and loot rarer instead of ending the raid; the Rift collapses later, and anyone still inside loses the haul. *(amended 2026-12-29, D189: a started countdown finishes)* How long escalation lasts is an open owner question. *(resolved 2026-12-29, D188: 6 minutes and 3 tiers after testing)*
3. **Search:** hold the prompt on a container (1.5 to 4 s by type); it opens, noise is made, loot drops in front of it. *(planned, rev 63, D374, D375: noise reach depends on the container, and a Quick Search is faster but louder and can draw nearby mobs to look.)* Loose loot is picked up with a prompt. Everything is rolled on the server.
4. **Extract:** stand in an extract zone for its countdown (leaving resets it; it makes noise). Rift points are exits too (built: `RiftRules`, see `docs/status.md`); every exit is sealed for the first 60 s (3.17). Success: the carried items go to the stash, XP equals the value carried, *(superseded 2026-12-29, D200: XP mixes loot value and raid actions)* back to the hub.
5. **Stash:** what you extracted is safe. You sell it, hand it to quests, or save it for gear and the Convergence.

Source: `docs/design.md` sections 3 to 6, `shared/src/server/RaidManager.luau`, `Extraction.luau`, `HubServer.luau`.

**LitRPG feel, game-wide (D81):** the whole game shows progress in a LitRPG style to raise the reward feel: a visible level-up moment for every class and genre, visible stat gains, damage and XP popups where they fit, boss tier and level labels, with the plain rarity names Common, Uncommon, Rare, Epic and Legendary in every genre (D95; supersedes D93). Level-up: a short raid banner of about 1.2 s and a full stat card in the hub; small damage and XP popups; a Full / Reduced / Off setting (D96). Feedback only; XP rates and slow faction progression are unchanged. `docs/design.md` section 6.

**Delve & Bank (D169, rev 39, owner Dec 21, 2026):** the loop leans out of mandatory hide-and-stealth extraction and into Diablo / RuneScape / LitRPG action progression. The five steps stay, reframed: **rift in, delve** (push deeper into the region and fight for better drops with your class kit), **bank** (extract when your pack is full or the Rift escalates, 3.1). Whatever you have not banked is still lost on death, disconnect or leaving mid-raid, so the risk-reward choice stays. Staying quiet is an optional Rogue / ambush bonus, not a requirement for every class. Lantern's Rest keeps its moody Diablo Act I horror atmosphere without turning the whole game into stealth-horror.

**Viable stealth (D170, rev 40, owner Dec 21, 2026):** staying quiet is no longer only a minor Rogue / ambush bonus. Stealth stays optional, but it is a **full, viable build path** alongside fighting: ambush from crouch or behind, slip past heavy packs with quiet movement and cover, disengage with vanish or smoke-step, level the slow Stealth skill and gear for -Noise, +Ambush Damage and +Crouch Speed (3.1, 3.6, 3.15).
**Minimap and Rift Challenges (D172, D173, rev 42, owner Dec 21, 2026):** while delving, a semi-transparent minimap points to nearby extraction rifts, relevant quest markers and Wits-pinged enemies, and expands into a full map with location names, region borders and locks, and evac points. Optional floating Rift Challenges, color-coded by rarity, offer timed, wave or survival fights for rewards that scale with rarity, adding risk-reward choices on top of banking before the Rift escalates (3.1).

**Owner decisions, rev 51 (2026-12-29).** These win over older text above. Full text: `games/extract/docs/DECISIONS.md`; open conflicts: [research 24](../research/24-owner-decisions-consistency-check.md).

- **D187 Co-op for launch.** Rifters launches as a **co-op PvE** game. PvP may be reconsidered later.
- **D188 Escalation overtime.** Rift Escalation (D169) overtime lasts **6 minutes with 3 tiers**, adopted after testing. Replaces the 15 minutes and 5 tiers set in code.
- **D189 Extraction at collapse.** An extraction countdown that has **already started** still finishes when the Rift collapses.
- **D190 Beginner protection extended.** Loadout protection for **levels 1 to 4** also covers **disconnects and Rift collapse**. Extends D90; loot found in the raid is still lost.
- **D200 Mixed character XP.** Character XP comes from a **mix of loot value and raid actions**, replacing XP equal to extracted value. The mix is set in the progression spec. *(2026-12-29, spec 4 sign-off: raid actions carry more of the per-raid XP than loot value; about 40% loot and 60% actions, D316.)*
- **D208 Post-extraction readout.** After extraction a readout shows **XP by source and amount, extracted loot, quest progress, and FP and skill gains**. It reads **server-written results** only; teleport data is never trusted for value.
- **D220 Invites and parties after launch.** **Friend invites and parties both come after launch.** Keeps D143 and defers D178's invites. *Lead interpretation, pending owner change:* until then co-op squads form only through the matchmaking queue, and D207 and D215 apply to queued squads. *(2026-12-29: see D291.)*
- **D247 Personal container loot.** **Each squad member gets personal loot** from containers. *Design note:* squad loot totals rise, so this needs an economy simulation.
- **D263 Manual queue launch.** A partly filled queue launches **manually only** (Launch Now); there is no automatic launch. *(2026-12-29: see D294.)*
- **D286 Codex progress on failure.** **Bestiary progress survives failed raids**; only lore needs extraction.

**Conflict resolutions, rev 52 (2026-12-29).** These settle the conflicts left open in rev 51 and win over older text above. Full text: `games/extract/docs/DECISIONS.md`; log: [research 24](../research/24-owner-decisions-consistency-check.md).

- **D291 Squad access before parties.** Until parties ship, **every squad member needs region access**. Once parties ship, only the leader does (D215). **Party visits to a Personal Realm (D207) begin when parties ship.** Replaces the lead interpretation in D220 that applied both rules to queued squads. *Design note:* until parties ship, Realms stay Private.
- **D294 Variant queue fallback.** *Lead interpretation, pending owner change:* queue screens **show how many players are waiting** and keep Launch Now easy to find. After a wait, a **variant queue can merge into the normal queue**. The wait length is set in the spec, players see that the merge happened, and merging never launches a partly filled queue on its own (D263).
