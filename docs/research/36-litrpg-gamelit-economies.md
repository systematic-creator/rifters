# 36 — Economy: LitRPG and GameLit economies

**Target file:** `docs/research/36-litrpg-gamelit-economies.md`
**Scope:** Rifters only
**Status:** **This entire report is a proposal pending owner sign-off.**

## Summary

Fiction makes economies appealing when supplies have a clear use, crafting changes what a character can do, and trade connects characters to a community. Rifters can use these ideas through optional supply commissions, visible crafting goals, Personal Realm display cases and cosmetic faction projects. Keep every mechanic usable by solo players. Player trading stays disabled unless sys_owner approves it (D396).

## 1. Basis

Rifters main `1feef6d`, Game Bible rev 67 [1, 2, 3]. D81 gives the whole game a LitRPG feel with visible progress feedback. This report assumes the central registry in research 33 and the optional material barter design in research 34. The interpretations of tension and pleasure in section 2 are my analysis unless a reader source is cited.

## 2. Fiction survey

| Work | Currencies, crafting and trade | Tension and pleasure |
|---|---|---|
| Dungeon Crawler Carl | Crawlers collect gold from monsters and rewards, buy from shops and can trade gold with one another. Shop purchases carry a cut for the showrunners. Much of the best early loot comes from reward boxes [4]. | Scarcity and unusual rewards create excitement. The series also frames rewards as entertainment controlled by outside organizers. |
| Shadow Slave | Different settings use different money. Soul shards serve as currency in the Dream Realm, while citadels mint coins backed by shard reserves. Some coins can themselves be consumed for power [5]. | Using a resource or spending it becomes a meaningful choice. My view: this is appealing only when the choice is easy to understand. |
| Awaken Online | The virtual world connects to real-world income: Jason obtains a streaming contract, and the author's series wiki describes selling looted items on a real-world market [6, 7]. The publisher's description also emphasizes undead crafting [8]. | The connection between play and outside money raises personal stakes. Rifters should not reproduce real-money trading. |
| Ascend Online | Marcus and his companions help develop and defend the town of Aldford. A review describes crafting and combat as rewarded activities, with guilds, local authorities and the game system sharing influence [9]. | Defending the settlement opens new opportunities and resources, linking adventure to community growth [9]. Detailed currency rules were not verified. |
| Sword Art Online | The currency is Cor, earned from monsters, bosses, selling goods and trading. Boss rewards are commonly shared among participants. NPCs buy items at fixed prices [10]. Lisbeth runs a personal smith shop [11]. | Shared boss loot supports cooperation. Player craftspeople give equipment a personal connection to its maker. |
| Log Horizon | Gold comes from monsters and quests and is stored in guild building banks. After players become trapped, access to basic goods remains easy, but hand-made food and inventions create new demand and work for combat and production guilds [12]. | The economy becomes interesting again when crafted goods have qualities people care about. |
| The Wandering Inn | An inn, adventurers and a Merchant's Guild form parts of a wider economy. The Merchant's Guild provides banking, brokerage and contracts [13]. | Small businesses turn everyday needs into stories. Its coercive contracts are unsuitable for Rifters. |
| Spice and Wolf | A travelling merchant, Lawrence, travels between towns buying and selling goods to earn a profit [14]. | Differences between places create a reason to travel and negotiate. This is a fantasy series rather than LitRPG. |

## 3. Crafting markets, shops and guilds

**Crafters.** Log Horizon distinguishes mass, routine production from goods improved through skill and discovery [12]. Sword Art Online gives a blacksmith a recognizable workshop [11]. Rifters already requires crafted items to use materials they visibly contain (D183); showing those materials clearly can give crafted gear the same sense of origin.

**Personal shops.** Lisbeth's shop is a place associated with one craftsperson [11]. The Wandering Inn similarly centers economic activity on a single business. A permanent physical shop would be less useful to a phone player who logs in briefly. An asynchronous display or listing works better.

**Negotiation and barter.** Spice and Wolf builds drama from information and differences in local demand [14]. Shadow Slave's useful currency creates another form of barter choice [5]. In Rifters, fixed offers are easier to review than open-ended haggling.

**Auctions.** Readers discuss auction scenes as moments that reveal both desirable items and the groups competing for them [15]. Auctions also require waiting and repeated attention. Rifters should prefer fixed offers if any trading is approved.

**Guild and faction treasuries.** Log Horizon's Round Table Council joins combat and production guilds, purchases important buildings and collects taxes to fund shared projects. Maintenance costs then strain the guilds [16]. The cooperative project is a useful model; compulsory taxes and maintenance would be poor rules for Rifters.

**Solo players.** Every proposed Rifters feature below works without another player. NPC traders, the fixed 2:1 hub exchange and self-crafting remain available. Guild features would be cosmetic and optional.

## 4. Reader appeal

Several Reddit discussions ask specifically for stories about merchants, shops and commerce, showing that some readers actively seek economic storylines [17, 18]. A discussion about auctions describes enjoying auctions that introduce desirable purchases and reveal other forces in the story [15]. Conversely, the author of a Reddit post says that repeated complaints about small prices become tiresome, even though bargaining itself can be enjoyable [19]. Another discussion asks how readers feel when a business subplot interrupts an adventure story [20].

These are individual discussions, not a representative survey. My own conclusion is that Rifters should make economic choices brief and meaningful: show what a resource enables, let the player decide, and return to play. Avoid repeated haggle prompts, hidden fees and long lists of price changes.

## 5. Original mechanics for Rifters

| Mechanic | How it works | Fit with current economy |
|---|---|---|
| **Project trail** | Pin one Personal Realm upgrade or recipe. The result screen shows which extracted materials moved that project forward and which remain missing. | Can reuse current inventory and readout data. No new rewards. Recommended first. |
| **Cross-Realm supply commissions** | Existing contract board can offer an optional request for specified materials from one Realm, paying through existing contract rewards. | Share D385's contract board and caps. Do not add FP sources. |
| **Maker's mark** | Crafted gear displays the station and Realm theme used to make it, with a small cosmetic maker record. | Keep crafted gear bound. Purely cosmetic; no extra stats. |
| **Personal Realm showcase** | Display up to three crafted items or recovered keepsakes in the existing Personal Realm. Visitors can view them only under existing visit rules. | Works for solo owners as decoration. A future shop could show the owner's existing Trade Post listings here, without creating separate inventory. |
| **Shared restoration projects** | Factions request voluntary contributions of Credits or common materials to restore a cosmetic part of the hub. | Register as a sink. Reward participation with existing-style cosmetic recognition only. Solo contributions count. |
| **Optional guild workshop fund** | Future guild members voluntarily contribute to a cosmetic guild project. | Later extension requiring owner approval. Contributions are consumed by the project rather than held as transferable treasury funds. |
| **Regional exchange board** | If player trading is approved, show existing fixed barter listings for materials from different Realms. | Uses the proposed Trade Post in the existing hub. Does not replace the 2:1 exchange. |

Do not add new currencies, paid random rewards, mandatory upkeep or guild taxes. Future guilds and Personal Realm shops would use existing places; new Roblox places require owner approval (D185).

## 6. Fit and example messages

Follow D81's visible feedback while keeping plain rarity names. Keep the origin of rifts unknown (D279). Leave out graphic violence, coercive contracts, alcohol and references to selling game items for real money. Use ordinary workshop goods and nonalcoholic supplies.

- Full: "Project trail · Craft station · +4 Lumber · 14 Lumber remaining."
- Reduced: "Craft station: 4 Lumber added."
- Full: "Maker's mark recorded · Hub Blacksmith · your new gear is ready."
- Full: "Restoration project · Lantern plaza · 10 Scrap Metal contributed."
- Reduced: "Contribution saved."
- Off: no popup; show the same information in the result screen or project panel.
- Trade, only if approved: "Trade complete · Sent 6 Scrap Metal · Received 8 Lumber."

These numbers are illustrative examples, not proposed changes to recipe costs.

## 7. Conflicts found

- The fiction often centers on player shops and trading. Bible 3.7, Bible 14 and spec 11 currently prohibit player trading. Most recommendations here work without changing those rules.
- If the owner later approves a Personal Realm shop, proposed Bible 3.7 wording would be: **"Players may exchange eligible banked materials only through the owner-approved hub Trade Post. Personal Realm showcases may display those same listings. Bound items, premium items, quest items and FP cannot be traded."** This would replace the existing prohibition only after sign-off.
- Dungeon Crawler Carl's reward boxes and Awaken Online's real-world sales conflict with Rifters' premium and real-money rules. Do not copy them.
- Spec 03 keeps Personal Realms private until parties ship (D291). Showcases must respect that rule.
- New supply commissions must fit the existing contract caps and cannot add FP (Bible 3.4).
- Prestige resets Personal Realm upgrades while preserving stored items (D290). A showcase must return displayed items or preserve them safely.

## 8. Recommendations

| Priority | Recommendation |
|---|---|
| 1 | Add Project trail as an information feature with no new income. |
| 2 | Add cosmetic maker's marks and Personal Realm showcases. |
| 3 | Use existing contracts for any new supply commissions. |
| 4 | Consider voluntary cosmetic restoration projects as Credit and material sinks. |
| 5 | Defer player shops and guild funds until the owner reviews trading. |

## 9. Open questions for the owner

1. **First mechanic:** A (recommended): Project trail. B: maker's marks. C: Personal Realm showcase. D: restoration projects.
2. **Community projects:** A (recommended): voluntary contributions for cosmetic hub changes. B: contributions limited to an individual's Personal Realm. C: future guild-only projects. D: no community contribution system.
3. **Personal Realm shops:** A (recommended): display-only showcases, later mirroring approved Trade Post listings. B: separate Personal Realm shops. C: display-only permanently. D: no showcases.
4. **Supply commissions:** A (recommended): include them within existing contract limits. B: create a separate commission system. C: offer NPC barter commissions only. D: do not add commissions.

## Sources

1. Rifters Game Bible, rev 67. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/docs/GAME_BIBLE.md> (checked 2026-12-30).
2. Rifters decision log. <https://github.com/systematic-creator/rifters/blob/1feef6db1eb630449bed3de71cce6d52411e8930/games/extract/docs/DECISIONS.md> (checked 2026-12-30).
3. Rifters specifications. <https://github.com/systematic-creator/rifters/tree/1feef6db1eb630449bed3de71cce6d52411e8930/docs/specs> (checked 2026-12-30).
4. Dungeon Crawler Carl Wiki, Gold (secondary). <https://dungeon-crawler-carl.fandom.com/wiki/Gold> (checked 2026-12-30).
5. Shadow Slave Wiki, Currency (secondary). <https://shadowslave.fandom.com/wiki/Currency> (checked 2026-12-30).
6. Awaken Online Wiki, Precipice. <https://wiki.travisbagwell.com/books/precipice> (checked 2026-12-30).
7. Awaken Online Wiki, Jason Rhodes. <https://wiki.travisbagwell.com/characters/jason-rhodes> (checked 2026-12-30).
8. Aethon Books, Awaken Online: Precipice. <https://aethonbooks.com/book/awaken-online-precipice/> (checked 2026-12-30).
9. Canecto, review of Ascend Online. <https://canecto.com/review-of-ascend-online-by-luke-chmilenko/> (checked 2026-12-30).
10. Sword Art Online Wiki, Cor (secondary). <https://swordartonline.fandom.com/wiki/Cor> (checked 2026-12-30).
11. Sword Art Online Wiki, Lisbeth's Smith Shop (secondary). <https://swordartonline.fandom.com/wiki/Lisbeth%27s_Smith_Shop> (checked 2026-12-30).
12. Log Horizon Wiki, Gold (secondary). <https://log-horizon.fandom.com/wiki/Gold> (checked 2026-12-30).
13. The Wandering Inn Wiki, Merchant's Guild (secondary). <https://wiki.wanderinginn.com/Merchant%27s_Guild> (checked 2026-12-30).
14. Spice and Wolf Wiki, Kraft Lawrence (secondary). <https://community.fandom.com/wiki/w:c:spiceandwolf:Kraft_Lawrence> (checked 2026-12-30).
15. Reddit r/litrpg, discussion of auctions in stories. <https://www.reddit.com/r/litrpg/comments/14aiyc5/i_love_when_stories_do_that_that_they_at_several/> (checked 2026-12-30).
16. Log Horizon Wiki, Round Table Alliance (secondary). <https://log-horizon.fandom.com/wiki/Round_Table_Alliance> (checked 2026-12-30).
17. Reddit r/litrpg, stories with commerce and economies. <https://www.reddit.com/r/litrpg/comments/1r37fj5/stories_with_awesome_commerceeconomies> (checked 2026-12-30).
18. Reddit r/litrpg, business and trade based plots. <https://www.reddit.com/r/litrpg/comments/13jz09e/stories_that_have_businesseconomytrade_based_plot/> (checked 2026-12-30).
19. Reddit r/litrpg, bargaining and haggling. <https://www.reddit.com/r/litrpg/comments/uhwvi7/barteringhaggling_is_fun_but_penny_pinching_is/> (checked 2026-12-30).
20. Reddit r/litrpg, main characters running a business. <https://www.reddit.com/r/litrpg/comments/1r7km5t/how_do_you_feel_about_the_mc_running_a_business/> (checked 2026-12-30).

Checks skipped: reading complete novels; verifying detailed currency rules in Awaken Online and Ascend Online; player testing.
