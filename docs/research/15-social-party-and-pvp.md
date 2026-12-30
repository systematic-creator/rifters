# 15 — Social play, parties and PvP rules for a 13+ audience

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](../../games/extract/docs/DECISIONS.md). Building waits for signed-off specs.
>
> - **D291 Squad access before parties.** Until parties ship, **every squad member needs region access**. Once parties ship, only the leader does (D215). **Party visits to a Personal Realm (D207) begin when parties ship.** Replaces the lead interpretation in D220 that applied both rules to queued squads. *Design note:* until parties ship, Realms stay Private.
> - **D294 Variant queue fallback.** *Lead interpretation, pending owner change:* queue screens **show how many players are waiting** and keep Launch Now easy to find. After a wait, a **variant queue can merge into the normal queue**. The wait length is set in the spec, players see that the merge happened, and merging never launches a partly filled queue on its own (D263).
> - **D300 Bound items stay with their owner.** *Lead interpretation, pending owner change:* **bound items cannot be picked up by squadmates**, and neither can premium items (D181). Ordinary items and gear still pass under D221. *Design note:* crafted gear counts as bound today, so this covers it too.

> **Owner decisions (rev 51, 2026-12-29):** the questions below were answered in D185 to D288. Where this report differs, the decisions win. Everything else here stays a proposal until a spec is signed off. See [DECISIONS.md](../../games/extract/docs/DECISIONS.md) and [research 24](24-owner-decisions-consistency-check.md).
>
> - **D187 Co-op for launch.** Rifters launches as a **co-op PvE** game. PvP may be reconsidered later.
> - **D207 Default visit privacy.** By default, **party members can visit** a Personal Realm (the Party setting of D179's Phase 2 privacy). *(2026-12-29: see D291.)*
> - **D220 Invites and parties after launch.** **Friend invites and parties both come after launch.** Keeps D143 and defers D178's invites. *Lead interpretation, pending owner change:* until then co-op squads form only through the matchmaking queue, and D207 and D215 apply to queued squads. *(2026-12-29: see D291.)*
> - **D221 Dropped items.** **Any squadmate can pick up** items a player drops, as today. This is an exception, inside a raid, to the no-transfer rule; there is still no trading system. *(2026-12-29: see D300.)*
> - **D263 Manual queue launch.** A partly filled queue launches **manually only** (Launch Now); there is no automatic launch. *(2026-12-29: see D294.)*
> - **D264 Squad revive later.** **Test one free squad revive later.** Revives are never sold.

**Target file:** `docs/research/15-social-party-and-pvp.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

**Versions read:** Rifters main `1538e3d`, Game Bible rev 49, published reports 01–12 and reports 13–14. This report responds to sys_owner's request for a full research pass. New features remain on hold until the pass ends and sys_owner signs off. All new numbers below are proposals.

## Summary

- Keep Rifters cooperative PvE everywhere. Write that policy down, with no damage between players, theft or trading.
- Enable the existing central portal queue after adding access checks for every member, invite protections and protection against handing items over by dropping them.
- Use same-hub invites and Party Fill at launch. Retain D143's post-launch timing for friend parties; ask sys_owner to confirm how D178's friend-invite control fits.
- Add six fixed callouts with visual and sound cues. Consider a limited, free revive only later.
- Solo players must always be able to start without waiting.

## 1. What ships today versus what the docs say

| Area | Current main | Docs and decisions |
| --- | --- | --- |
| Raid servers | Every teleport to a map creates a fresh reserved server for the players sent together [1] | Bible 2 describes one reserved server per squad. `design.md` still says squads share the server [2, 3] |
| Parties | The old hub gateways remain active because `Config.Hub.LayoutV2` is false. The central portal and its queue start only when that flag is on [4, 5] | D178 specifies one central portal and a Ready-Up panel with Solo, Duos and Party up to 4 [6] |
| Invites | The server invites only players in the same hub; invites expire after 30 seconds. The panel also offers Roblox's friend-invite prompt after checking whether the sender may use it [7, 8, 9] | D143 puts friend parties after launch. D178 lists invites for hub players and friends [6, 10] |
| Progress | Party map selection checks whether the map is registered, without checking each member's personal region unlocks [7, 8] | D167 makes region unlocks personal. Report 12 proposes requiring access for every member [6, 11] |
| Combat and death | Melee weapons target killers and mobs. A player whose health reaches zero finishes the raid as died. There is no player downed state today [12, 13, 14] | D10: 13+, no gore. No dedicated written PvP policy was found [15, 6] |
| Loot | The top damage dealer owns a mob drop for 10 seconds; searched containers reserve loot for the searcher for the same period. A player-dropped item is created without an owner reservation, and the code anticipates a squadmate collecting it [14, 16, 5, 13] | No trading, gifting or Robux transfers between players [17, 3] |
| Communication | Ready-Up has a local Mute control. Report 14 found no player-ping or revive binding [9] | D178 says Mute silences Rifters pings and callouts and points to Roblox for text and voice [10] |
| Visits | D179 describes a separate, client-rendered Personal Realm for each player [6] | Visits with Open, Party and Private settings arrive in Phase 2 [6, 18] |

## 2. Reference comparison: verified facts

| Reference | Verified fact | Use for Rifters (opinion) |
| --- | --- | --- |
| Deep Rock Galactic | Teams have up to 4 players. The host chooses public or private sessions and can remove players before the end of the mission. Another player can be muted [19] | Keep public fill and private parties clearly separate. Allow removal in the hub |
| Deep Rock Galactic | Every class has a pointer that marks objects. A downed teammate is revived by standing nearby and holding the interact control [20, 21] | Use contextual fixed callouts. If revives are added, make them a nearby hold action |
| Monster Hunter Wilds | Friends gather in a lobby and form a party; starting a quest sends party members invitations. A player can call for help during a hunt. Players can communicate using shoutouts and stickers [22, 23, 24] | Reuse party invitations for another quest, but do not copy mid-hunt joining into Rifters raids |
| Monster Hunter Wilds | A defeated hunter can be carried back and return to the hunt, unless the quest's failure limit is reached [25] | Rifters should preserve extraction risk rather than offer repeated respawns |
| Sea of Thieves | Safer Seas puts one crew on its own server. It began with 30% of gold and reputation and a rank cap of 40; the published update raised rewards to 100% and lowered the cap to 25. Some progression remains in the other mode [26] | Splitting modes divides players and creates two progression systems. Rifters already starts from private co-op servers |
| Fallout 76 | Pacifist mode prevents initiating PvP, but claiming a workshop can flag the player as hostile despite the setting [27] | A toggle with exceptions is hard to explain to younger players. Keep all Rifters spaces safe |
| Roblox | Community Standards prohibit harassment, bullying, stalking, extortion and revealing personal information. Players can report or block through Roblox [28, 29] | Use platform reporting and give players immediate in-game ways to mute and leave |
| Roblox | Parents can manage communication, content maturity and spending. Roblox notes that experience-chat settings do not apply to chat features creators build independently [30] | Do not create a custom channel that bypasses platform communication settings |
| Roblox | Content maturity rules treat social hangouts, private spaces and free-form creation differently by age [31] | Recheck the content questionnaire before enabling home visits |

## 3. Parties — proposal

**Forming.** Use the D178 central portal. Solo is 1 player, Duos up to 2 and Party up to 4, never above the map's cap. Keep the current default, Solo with Fill Off, so nobody is placed with strangers unexpectedly. Offer the Duos and Party choices directly beside it. Only the leader selects the map, mode and fill, invites, promotes or removes members, preserving existing permissions [8].

An invitation must always be accepted. If the recipient is already in another party, accepting switches parties; show that consequence before accepting. Keep the 30-second invite expiry. Confirm Leave and Remove on both phone and Xbox, addressing the accidental squad exit found in report 14.

**Friends.** Read D143 and D178 together: build the D178 roster control, enable hub-player invites at launch, and hide the friend-invite button until after launch. Turning friend parties on earlier is an owner option in section 11. When friend parties are enabled, use only Roblox's invitation prompt and its eligibility check [32]. The platform prompt invites someone to the experience; it does not itself add them to the current Rifters party, because the party server accepts only same-hub players [7]. After launch, have the server place an eligible invited friend in the sender's hub when space allows, then send a normal party invitation. Never put that friend directly into an active raid. If the hub is full, tell both players and leave the friend free to play elsewhere.

**Filling.** Current fill groups whole parties that chose the same map and mode in the same hub, oldest first [8]. Add the starting region to that matching key, and skip any group with a member who lacks access or who is on another member's avoid list. Keep each preformed party intact. Fill Off means no strangers are added. A filled squad receives no bonus or penalty for containing strangers.

**Leadership across a filled squad.** Before launch, the oldest queued party's leader becomes the raid leader. This leader chooses time-specific quest precedence and region crossings under existing rules. If that leader extracts, dies or disconnects, pass leadership to the next remaining player in roster order. Leadership changes never alter the raid's already chosen time of day.

**Mixed progress.** Adopt report 12: everyone must have unlocked the starting region and any region the squad crosses into. Recheck on the server before saving any deployment. Show a locked destination with its requirement and the number of members still missing access, without displaying anyone's full profile or quest history. Offer the first region of that Realm as a fallback, but let the leader confirm it.

Different levels may play together. Show the region's recommended band and a plain-language warning when a member is below it; do not add a hard level gate. Keep enemy levels mostly tied to the region, with only the existing small squad-average adjustment [33]. Apply existing reward taper rules separately to each player, keeping the taper off on the highest live tier under D142. Preserve existing players' access to Forest Cabin and Rust Junction, as report 12 proposes. Show the squad's quest-determined time stage before launch when one applies, and reset Ready if the leader changes the destination or that time stage changes.

**Drop-in.** Keep the raid closed once it launches. The quest design already assumes no mid-raid joining [34]. Fix boss health from the players who started the raid: solo 1.00, two 1.25, three 1.50, four 1.75, only for bosses, quest bosses and region bosses (D85) [35]. If someone leaves, do not recalculate health mid-fight. Do not add reconnection that restores items already lost on disconnect. Players who loaded during the initial deployment grace period are part of the starting squad.

**Failed deployment.** Today, if one player's save fails, the remaining saved players are still sent [7]. For a preformed party, roll back the whole deployment before teleporting if any member cannot deploy, and return everyone to Ready-Up. For filled groups, remove only the affected player before launch if the remaining players can still enter; if that person belonged to a larger preformed party, return that whole party to the hub. This needs coordination across saves and is therefore a change to test carefully before enabling the portal.

**Return and replay.** Players currently return to the hub individually, and launching dissolves the hub party [1, 7]. Later, return players who extract together to the same hub. Offer a fixed **Play again** button on the results screen for that previous squad; each person must accept. A player who dies should not make teammates wait. Until this exists, teammates can invite one another again if they meet in the same hub.
## 4. Co-op — proposal

**Revives.** Keep current death rules at first: death ends that player's raid, with the existing Safe Pocket, Camp Kit and beginner loadout protection [36]. Later, consider a free **Help Up**. When a boss or hazard would defeat a player and another squad member is still standing, the player folds into a small light marker for 15 seconds. A teammate holds Use within 8 studs for 3 seconds. Damage to the helper, or leaving range, cancels the attempt. The helped player returns with 40% health. Allow one Help Up per player per raid. A solo player, or the last standing player, follows current death rules. If nobody helps in time, apply normal death and loss. Mobs still cannot take a player below 15 health and must ignore downed players, as D143 and the mob design require [14, 6]. Give no XP, Credits or FP for helping, and never sell a revive [17]. Phone users get the same action through the existing Use button. If the owner prefers to preserve today's stakes, skip Help Up.

**Pings.** Add six fixed callouts: **Come here**, **Danger**, **Loot here**, **Need help**, **Let's extract** and **Thanks**. Send them only to the sender's squad. Show a distinct shape and short text, plus a captioned sound. One marker per sender is active at a time and lasts 6 seconds. Limit each sender to one callout every 2 seconds; the server rejects unknown values. Callouts do not reveal hidden enemies or change Wits detection.

Put the callout choices in the raid Character Menu proposed by report 14, on both phone and Xbox, rather than adding another combat button. Keep existing D58 controls. Mute carries from Ready-Up into the raid and hides both markers and sounds. No new typed text, custom phrases or voice feature is proposed [15].

**Shared credit.** Once contract objectives are connected as proposed in report 13, share progress only among players who accepted their own copy of that contract [34]. Each player must extract successfully and claim their own reward, within their own caps. Do not force a contract on anyone. Main questline credit applies only to a member who has accepted that step; finishing another player's step does not unlock a region for someone who did not complete it. Keep mob kills from giving quest credit or FP at launch (D143).

Keep the boss knockdown pot split among living contributors by damage, paid subject to extraction [37]. Show each player their own credit on the results screen. Do not add a squad FP bonus, so faction progression stays slow.

**Loot.** Keep separate inventories and separate extraction: each player chooses when to leave through an existing extraction point [38]. World loot and searched containers remain first-come. Keep the 10-second reservation for the player who searched or earned a drop, and show a lock shape with a countdown to other players [5]. After that, anyone in the squad may collect unclaimed world loot. Do not duplicate loot for every player; run the economy simulation before changing any distribution. Mob loot remains capped at 150 Credits per player per raid under D143. Regional material preferences stay as previously proposed, with every region still dropping some of each common material.

**No transfers.** Change items discarded by a player so only that player can pick them up again. Otherwise discard them permanently after a confirmation. Use one consistent rule for ordinary items, gear and bound rewards. Automatic removal at the end of the raid remains. This extends report 09's recommendation for faction rewards to every item [39]. Never allow trading, gifting, shared stashes or transferring Credits between players.

## 5. PvP — proposal

| Option | Rating and safety | Balance and population | Monetization |
| --- | --- | --- | --- |
| **A. Never: cooperative PvE only** | Preserves D10. A 13+ player cannot be attacked or robbed by another player | Keep one balance model and one progression path. All players who want a squad share the same queues | Keep D181 and Bible 14 unchanged |
| **B. No PvP now; reconsider after launch** | Same protection while the policy holds, but players are not promised a permanent rule | Collect data on raids, leaving and reports. Any later change needs a new owner decision and rating review | No immediate change |
| **C. Optional combat toggle in shared raids** | Players could encounter attacks or confusing exceptions. It would also require putting different squads on one server | Players with different levels and gear could fight each other. Winners could pressure losers over loot | Premium kits and boosters would need a separate competitive review |
| **D. Separate opt-in PvP mode** | Everyone would consent before entry and no main-raid inventory would be at risk. Harassment and pressure to join would still be possible | Requires matched equipment, separate tuning and another queue, which is especially costly with few players. Reusing an existing map would still need a separate instance; a new place would need owner approval | Premium kits, armor and boosters must have no effect there. Cosmetic-only rewards would limit pressure to participate |

**Recommendation: A.** Write a short policy: Rifters is cooperative PvE; players cannot damage, steal from or trade with other players in the hub, raids or Personal Realms. Option B is the fallback if sys_owner does not want to close the question permanently. Even a non-graphic opt-in duel would change how combat is portrayed, so any move toward C or D should include a new content questionnaire [31, 15]. Do not add a PvP mode, arena or new place.

If players want a friendly contest, a later option is to show each squad its own time for defeating a boss, without extra rewards. It is not needed for launch.

## 6. Safety — proposal

**Griefing.** Prevent teammates from blocking narrow doorways and extraction points by disabling collisions between player characters. Test this on phone and Xbox before release; whether current characters collide was not verified in a live session. No player can force another to start a risky event, abandon an item or stay in a raid.

Allow the leader to remove a member **before launch only**. During a raid, removing someone could destroy that person's haul. Keep each player's extraction, inventory and contract choice independent. A removed hub player stays in the hub and can decline further invites.

**Invites and muting.** Add a Ready-Up preference, **Invites: everyone in this hub / no one**. After a decline, that sender waits 60 seconds before inviting the same player again, without telling the sender anything beyond the existing decline. Keep the server's current request limits [7]. Extend Mute into raids. Later, add an **Avoid** choice that lasts only while the player remains on that hub server: avoided players are not combined by that hub's Party Fill and cannot send that player Rifters invitations there. For lasting blocks, use Roblox's own block feature [29].

**Reporting.** Add a fixed **Safety** card to Ready-Up, the raid Character Menu and the results screen. It says: mute the player here; use Roblox Report to report harassment; never share personal information; no player can ask you for items or Robux in exchange for rewards. Explain how to open Roblox's in-experience report menu [29]. Do not add a free-text report form. Rifters anti-cheat continues to flag without automatic bans (D19) [6, 40].

**Conduct rules.** A short fixed list in the same card: do not harass, spam callouts, pressure others for items or purchases, or ask for personal information. Show it only when opened, plus one dismissible hint before the first filled squad, so the hub stays calm.

**Visits.** Phase 1 Personal Realms remain private. When D179 Phase 2 adds visits, default every home to **Private**. **Party** admits only the owner's current party. **Open** admits other players in the same hub. All three D179 choices remain available; the owner must deliberately choose Open.

- The owner must be present. Allow up to 3 visitors, four people in total.
- The server checks access on entry and whenever privacy or party membership changes. Return visitors who no longer qualify to the hub immediately.
- Visitors only look. They cannot use stations, edit decorations, collect resources or see the owner's stash, Credits or purchases, consistent with reports 10 and 11 [18, 41].
- A visitor may always choose **Leave**. The owner may remove one visitor or return everyone to the hub.
- For visitors, the Squad Delve Mirror may show the owner's party invitation, but it must not add the visitor automatically or change another party's settings. Keep main grouping in the hub plaza.
- Use fixed decoration choices only. No custom signs, drawings or uploaded images without asking.
- Before enabling visits, have sys_owner review the content questionnaire, because isolated personal spaces used for social visits may affect the rating. Whether Roblox would classify these visits as a social hangout is **unverified** [31].

## 7. Low population — proposal

1. **Solo always works.** Every main quest step should be completable alone. Solo launches immediately and never waits for fill.
2. **Keep queues broad.** Do not split queues by class, device, exact level or skill. Show the starting regions as the easiest places to find a squad.
3. **Keep the 18-second fallback.** After 18 seconds, Launch Now is available, within D178's 15–20 seconds [8, 6]. Make the button and the number of players found obvious. Manual launch currently lets a partial group wait indefinitely if no leader presses it. Propose an automatic launch at **30 seconds**, with a visible warning from 25 seconds and a chance to cancel Ready. Every remaining player must still be ready and eligible.
4. **Optional flexible destination later.** Let a player select **Any starting region** before queuing. Match exact choices first. If none are found after 10 seconds, combine flexible players with another compatible queue and use its starting region. Only include destinations the player explicitly allowed and unlocked. Duos and Party remain separate unless a single Duos player also opts to accept a larger Party squad.
5. **Bring parties back together.** Prefer returning a group that extracts together to one hub. Keep the hub target of 14 players [33]. Do not move solo hub players between servers against their choice.
6. **Cross-hub fill only if needed.** Report 11 covers general performance and server checks but gives no matchmaking cost estimate [41]. Same-hub fill needs no cross-server queue. Roblox memory stores have memory and request quotas [42]. A later bridge should write small entries only while a player is queued, expire them automatically, and fall back to same-hub launch if the service fails. Measure requests before enabling it; no monetary cost was verified here.
7. **Measure a few outcomes.** Use existing analytics where possible: time from Ready to launch, squad size at launch, share of fill queues that launch with one player, and failed deployments. Review after the first week. If more than one in four fill queues launches alone, try flexible destinations before adding a cross-hub service.
## 8. Social rules table — proposal

| Topic | Proposed rule | When |
| --- | --- | --- |
| Forming | Central portal; Solo 1, Duos 2, Party up to 4; every invitation requires acceptance | First |
| Friends | Hub invites and Party Fill at launch; friend parties after launch under D143, unless sys_owner decides otherwise | First / later |
| Filling | Same map, region and mode; keep preformed parties intact; Fill Off admits no strangers | First |
| Mixed progress | Every member needs access to the region; levels only produce warnings | First |
| Drop-in | No new players or reconnects after the raid starts | First |
| Bosses | D85 scaling from the starting squad; no change when a member leaves | First |
| Revives | Current death rules first; later, one free Help Up per player per squad raid | Later |
| Communication | Six fixed callouts; individual Mute continues into raids; no new text or voice | First |
| Credit | Shared only for accepted contracts; personal extraction, claims, unlocks and caps; no mob-kill quest credit at launch | First |
| Loot | Separate inventories and extraction; existing 10-second world-loot reservation | First |
| Transfers | No trading or gifting; manually discarded items cannot be collected by teammates | First |
| PvP | None in any Rifters space | First |
| Removal and reporting | Leader removal in the hub only; Safety card points to Roblox reporting and blocking | First |
| Visits | Phase 2; Private by default; Party and Open available; owner present; visitors look only | Later |
| Low population | Immediate Solo; 18-second Launch Now; proposed automatic partial launch at 30 seconds | First, subject to owner choice |

## 9. Conflicts found

1. `design.md` says squads share a raid server, while Bible 2 and the current teleport code give each squad its own reserved server.
2. D143 defers friend parties until after launch, while D178 includes friend invites in the Ready-Up panel; the panel already exposes a Roblox friend-invite button.
3. Party map selection checks only that a map is registered, not each member's personal unlocks, which must be checked before D167 region gates are enabled.
4. Design and premium rules prohibit trading between players, but manually dropped raid items can be picked up by a squadmate.
5. D178 describes Mute for Rifters pings and callouts; the panel stores a local mute, but no raid player-ping system was found (see also report 14).
6. Party deployment sends the players whose saves succeeded even if another member of the same party failed to save.
7. Bible 2 still describes joining squads through gateway prompts and a 10-second countdown, while D178 replaces the gateway ring with one central portal.
8. Gap: D179 introduces visits to isolated, client-rendered Personal Realms in Phase 2 but does not specify a default privacy setting or a content-rating review for shared private spaces.

## 10. Recommendations

| Order | Change |
| --- | --- |
| **First** | Record the cooperative PvE policy and reconcile the server, friend-invite and portal documentation |
| **First** | Before enabling Hub V2: add per-member region checks, region-aware fill, leave and removal confirmations, invite preferences and a rollback policy for failed deployments |
| **First** | Stop manually discarded items from transferring to other players; show who has reserved world loot |
| **First** | Add six fixed callouts, raid Mute and the Safety card; disable collisions between player characters after testing |
| **First** | Decide whether partial fill queues should launch automatically after 30 seconds |
| **Later** | Enable friend parties, return groups to the same hub and offer Play again |
| **Later** | Add Phase 2 visits after the content review, using Private as the default |
| **Later** | Consider Help Up, flexible destinations and cross-hub fill after collecting play data and measuring costs |

## 11. Open questions for the owner

1. **PvP policy:** A. Write a permanent cooperative PvE policy (recommended). B. Keep PvE for launch and reconsider later. C. Consider a separate opt-in mode later. D. Consider an optional PvP toggle in shared raids.
2. **Friend parties:** A. Hub invites at launch and friend parties after launch, combining D143 and D178 (recommended). **Option that changes a decision:** B. Enable friend invites at launch as well, changing D143. C. Launch with gateway squads only and delay all invites. D. Enable friend parties after launch, but never allow strangers through Party Fill; this would change D178.
3. **Mixed progress:** A. Every member must have unlocked the region (recommended). B. The leader's access allows temporary entry without unlocking the region. C. Each player may cross borders individually. D. Only friends may receive temporary access.
4. **Partial fill queues:** A. Keep Launch Now at 18 seconds and automatically launch at 30 seconds (recommended). B. Keep only the current manual Launch Now. C. Automatically launch immediately when the 18-second period ends. D. Cancel the queue at 30 seconds and return players to Ready-Up.
5. **Player discards:** A. Only the player who discarded an item can retrieve it (recommended). B. Discarding deletes the item after confirmation. C. Keep current dropping for ordinary items only; this would need an explicit exception to the no-transfer rule. D. Keep current dropping for all items; this would change the no-transfer rule.
6. **Revives:** A. Test one limited free Help Up per player later (recommended). B. Never add player revives. C. Add Help Up at launch. D. Add unlimited free Help Ups; this would substantially reduce extraction risk.
7. **Visit default:** A. Private (recommended). B. Party. C. Open to the same hub. D. Delay all visits beyond Phase 2.
8. **New places:** A. Use existing places only (recommended). B. Reconsider a separate PvP place only after a new owner decision. C. Consider a dedicated social place later. D. Build a separate PvP place now.

## Sources

1. games/extract/shared/src/server/Teleport.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/server/Teleport.luau> (checked 2026-12-29).
2. docs/bible/02-core-loop.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/bible/02-core-loop.md> (checked 2026-12-29).
3. games/extract/docs/design.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/docs/design.md> (checked 2026-12-29).
4. games/extract/places/hub/src/server/HubRiftPortalBoot.server.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/places/hub/src/server/HubRiftPortalBoot.server.luau> (checked 2026-12-29).
5. games/extract/shared/src/shared/Config.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/shared/Config.luau> (checked 2026-12-29).
6. games/extract/docs/DECISIONS.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/docs/DECISIONS.md> (checked 2026-12-29).
7. games/extract/shared/src/server/PartyQueue.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/server/PartyQueue.luau> (checked 2026-12-29).
8. games/extract/shared/src/shared/PartyQueueRules.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/shared/PartyQueueRules.luau> (checked 2026-12-29).
9. games/extract/places/hub/src/client/ReadyUpPanel.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/places/hub/src/client/ReadyUpPanel.luau> (checked 2026-12-29).
10. docs/bible/09-ui.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/bible/09-ui.md> (checked 2026-12-29).
11. docs/research/12-maps-realms-and-hub.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/research/12-maps-realms-and-hub.md> (checked 2026-12-29).
12. games/extract/shared/src/server/Melee.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/server/Melee.luau> (checked 2026-12-29).
13. games/extract/shared/src/server/RaidManager.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/server/RaidManager.luau> (checked 2026-12-29).
14. games/extract/docs/mobs.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/docs/mobs.md> (checked 2026-12-29).
15. docs/bible/10-content-rules.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/bible/10-content-rules.md> (checked 2026-12-29).
16. games/extract/shared/src/server/Containers.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/server/Containers.luau> (checked 2026-12-29).
17. docs/bible/14-premium-purchases.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/bible/14-premium-purchases.md> (checked 2026-12-29).
18. docs/research/10-personal-realm-housing-decoration.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/research/10-personal-realm-housing-decoration.md> (checked 2026-12-29).
19. Deep Rock Galactic: Multiplayer — Official Deep Rock Galactic Wiki. <https://deeprockgalactic.wiki.gg/wiki/Multiplayer> (checked 2026-12-29).
20. Deep Rock Galactic: Laser Pointer — Official Deep Rock Galactic Wiki. <https://deeprockgalactic.wiki.gg/wiki/Laser_Pointer> (checked 2026-12-29).
21. Deep Rock Galactic: Health — Deep Rock Galactic Wiki (community). <https://deeprockgalactic.fandom.com/wiki/Health> (checked 2026-12-29).
22. How can I play multiplayer with my friends? — Capcom Monster Hunter Wilds support. <https://www.monsterhunter.com/support/wilds/faq/detail/014> (checked 2026-12-29).
23. Monster Hunter Wilds: Tips — Capcom official online manual. <https://manual.capcom.com/ps5/page/15/1/> (checked 2026-12-29).
24. Monster Hunter Wilds: Multiplayer — Capcom official online manual. <https://manual.capcom.com/ps5/page/7/5> (checked 2026-12-29). Checked through the search excerpt.
25. What Happens When You Die — Game8. <https://game8.co/games/Monster-Hunter-Wilds/archives/498751> (checked 2026-12-29).
26. Sea of Thieves: Safer Seas Mode Brings Single-Crew Servers to Sea of Thieves — Sea of Thieves Steam news, including the later rewards update. <https://store.steampowered.com/news/app/1172620/view/3892862241159685344> (checked 2026-12-29).
27. How does pacifist mode work in Fallout 76? — Bethesda Support. <https://help.bethesda.net/app/answers/detail/a_id/44182> (checked 2026-12-29).
28. Roblox Community Standards — Roblox. <https://about.roblox.com/community-standards> (checked 2026-12-29).
29. Reporting and blocking — Roblox. <https://about.roblox.com/reporting-and-blocking> (checked 2026-12-29).
30. Parental Controls — Roblox. <https://about.roblox.com/parental-controls> (checked 2026-12-29).
31. Content Maturity Ratings — Roblox Support. <https://en.help.roblox.com/hc/en-us/articles/8862768451604-Content-Maturity-Labels> (checked 2026-12-29).
32. Player invite prompts — Roblox Creator Docs. <https://create.roblox.com/docs/production/promotion/invite-prompts> (checked 2026-12-29).
33. docs/bible/03-7-levels-and-enemy-levels.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/bible/03-7-levels-and-enemy-levels.md> (checked 2026-12-29).
34. games/extract/docs/quests.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/docs/quests.md> (checked 2026-12-29).
35. games/extract/docs/bosses.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/docs/bosses.md> (checked 2026-12-29).
36. docs/bible/03-5-convergence-light-stash-onboarding.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/bible/03-5-convergence-light-stash-onboarding.md> (checked 2026-12-29).
37. games/extract/shared/src/server/KillerLoot.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/server/KillerLoot.luau> (checked 2026-12-29).
38. games/extract/shared/src/server/Extraction.luau — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/games/extract/shared/src/server/Extraction.luau> (checked 2026-12-29).
39. docs/research/09-factions-and-fp-pacing.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/research/09-factions-and-fp-pacing.md> (checked 2026-12-29).
40. docs/bible/11-tech-rules.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/bible/11-tech-rules.md> (checked 2026-12-29).
41. docs/research/11-performance-saves-and-tech.md — Rifters repository at 1538e3d. <https://github.com/systematic-creator/rifters/blob/1538e3d/docs/research/11-performance-saves-and-tech.md> (checked 2026-12-29).
42. Memory stores — Roblox Creator Docs. <https://create.roblox.com/docs/cloud-services/memory-stores> (checked 2026-12-29).

Checks skipped: live Roblox sessions, published server settings, phone and Xbox playtests, player collision in a live session, the submitted content maturity questionnaire, and measured cross-hub matchmaking cost; Monster Hunter communication was checked through a search excerpt of Capcom's manual.
