# FACTION CONTRACT

> **Rev 52 addendum (2026-12-29):** these resolutions of the conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md) win over older text on this page, including the rev 51 notes. Full text in [DECISIONS.md](DECISIONS.md). Building waits for signed-off specs.
>
> - **D292 Convergence reward outside the FP cap.** The Convergence's one-time FP reward is a **one-time milestone outside the 600 FP weekly cap** (D209). The D211 check counts **only each player's own faction points** (owner decision **D382**, 2026-12-30); the earlier server-highest Convergence unlock is **superseded by D382**. *Lead interpretation, pending owner change:* the weekly cap applies before the genre multiplier, as D41 does for daily caps.

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D209 Weekly FP cap.** FP is capped at **600 per faction per week**. Rank thresholds stay. *Design note:* under D41 caps apply before the genre multiplier unless the spec and owner settle otherwise. *(2026-12-29: see D292.)*
> - **D210 Genre FP multipliers.** The D41 genre FP multipliers go live **after the FP cap and a simulation**.
> - **D211 Convergence faction requirement.** The Convergence requires **any three factions at rank 4**, replacing every open faction. Hidden factions still never count (D52). *(2026-12-29: see D292.)*
> - **D256 Faction rank cosmetics.** Faction ranks give the **cosmetic rewards proposed in research 09**, especially at rank 4.
> - **D257 Faction rank gear and Credits.** Faction ranks also give **access to better faction loot and gear**, **faction-tied gear rewards** and **Credits on rank up**. *Lead interpretation, pending owner change:* rank-up Credits stay inside the income caps, and these rewards give no FP. *Design note:* D179's cosmetic-only limit still covers Personal Realm rank rewards.

> The player-facing name of the faction currency is **FP** (**Faction Points**). Internal fields and keys are unchanged: spendable balance is still `cp`, lifetime total is still `cpTotal`, and rewards still use `rewards.cp`.

Factions are the NPC vendors of the Rifters hub. Players see **six factions in five Realms**:
The Lantern Wake (Lantern's Rest), the Ashfall Union (Rust Lands, D136), The Gilded Oath
(Sundered Realm), The Toon Brigade (Wacky World), and the Orbital Salvage Union and Neon
Syndicate (Neon Spire, D164). The RIFTERS logo gives one inner letter to each Realm (D164).
Underneath are **seven genre data records**: Horror, Fantasy, Sci-Fi, Cartoon,
Post-Apocalyptic, Western, Cyberpunk. `western` and `postapoc` together form the Ashfall
Union (`RustLandsMerge.luau`). The shared rules, the hub booth builder and
the UI do the rest, so completing a faction is a data-only PR.

| Piece | File | Owner | Pure (Lune-tested) |
|---|---|---|---|
| Faction data | `shared/src/shared/Factions/<id>.luau` | faction PR | yes |
| Schema (what is allowed) | `shared/src/shared/FactionSchema.luau` | lead agent | yes |
| Rules (tiers, FP, shop, sell, quests, rotation) | `shared/src/shared/Faction.luau` | lead agent | yes |
| Loader (runtime) | `shared/src/shared/FactionRegistry.luau` | lead agent | no |
| Hub booth + NPC (built from the data) | `places/hub/src/server/FactionBooths.luau` | lead agent | build tested in Lune |
| Server remotes | `shared/src/server/HubServer.luau` (`FactionBuy`, `FactionSell`, `FactionClaim`) | lead agent | no |
| Raid progress (extract, survive, drive off) | `shared/src/server/RaidManager.luau` | lead agent | no |
| UI (shop, sell, quest board) | `shared/src/client/FactionPanel.luau` (opened from `HubHud`) | lead agent | no |

> **D34 (`faction-shops.md`) supersedes the shop parts of this doc.** Faction shops now sell
> only genre-exclusive gear for FP (no `price`, no Credits), gated by rank; generic gear is sold by
> the Credit-priced General Store (`Shop.luau`). Where section 1's `shop` fields or section 2's
> shop and price rules disagree with `faction-shops.md`, the new doc wins. Tiers, FP rules for
> selling genre loot, quests, rotation and the sell side are unchanged. Offers in the
> examples below that name Credit prices describe the shops **until OT-078 and OT-079 land**.

All seven records are implemented and open as data. Use `horror.luau` as the template.

## 1. Fields

Faction files start with `--!nonstrict` and assign one table to `local faction: { [string]: any }`,
then `return faction` (copy `horror.luau`). `FactionSchema.validate` checks every field at
server start (an invalid faction is skipped with a warning) and in the tests (CI fails).

```lua
local faction: { [string]: any } = {
	id = "horror",              -- lowercase a-z0-9_, equals the file name
	name = "The Lantern Wake",  -- 1-40 chars
	genre = "horror",           -- horror | fantasy | scifi | cartoon | postapoc | western | cyberpunk
	status = "open",            -- "open" (complete) | "stub" (booth only)
	order = 1,                  -- 1-7: booth slot in the hub (fixed per genre, do not change)
	description = "...",        -- 1-200 chars
	homeMap = "slasher_town",   -- optional: a MapList id
	npc = {
		name = "Old Vesper", title = "Lantern Keeper",   -- 1-30 chars each
		greeting = "...",                              -- up to 120 chars
		body = { r, g, b }, head = { r, g, b }, accent = { r, g, b },
		hat = "hood",  -- none | hood | wide_hat | top_hat | helmet | cap | crown | antenna
	},
	booth = {
		sign = "HORROR",        -- 1-16 chars
		color = { r, g, b }, accent = { r, g, b },
		material = "WoodPlanks", -- Wood | WoodPlanks | Metal | DiamondPlate | Brick | Concrete |
		                         -- Fabric | Neon | SmoothPlastic | Slate | Sand | Ice | Glass
	},
	tiers = {                   -- exactly 5; first at 0 FP; FP thresholds strictly ascending
		{ name = "Stranger", cp = 0 }, { name = "Night Owl", cp = 100 }, ...
	},
	cpPerCoin = 0.2,            -- 0-1: FP earned per Credit when selling a genre item here
	sellItems = { "cassette_tape", ... },  -- ItemDb ids this vendor buys (trader price + FP)
	shop = {
		{ id = "horror_crowbar", itemId = "crowbar", price = 110, tier = 1 },
		{ id = "horror_fire_axe", itemId = "fire_axe", price = 460, tier = 3, cpPrice = 40 },
	},
	rotation = { daily = 3, weekly = 2 },  -- quests on offer per day (0-5) and per week (0-3)
	quests = {
		{
			id = "lost_footage",           -- unique snake_case within the faction
			name = "Lost Footage",         -- 1-40 chars
			text = "...",                  -- 1-160 chars, says exactly what to do
			rotation = "daily",            -- "daily" | "weekly"
			kind = "extract_items",        -- see section 3
			items = { "cassette_tape", "unmarked_vhs_tape" },  -- extract_items / deliver_items
			count = 2,                     -- 1-100
			maps = nil,                    -- survive_raids only: MapList ids (default: maps of the genre)
			rewards = { coins = 120, cp = 30, items = { battery = 2 } },  -- Credits 0-5000, cp 0-1000, items 1-20 each
		},
	},
}
return faction
```

## 2. Economy rules (checked by `FactionSchema` and the tests)

- Every shop `price` is **above the item's trader value** (no buy/sell loop).
  **Weapons cost at least 2x their value.** Rarer weapons sit at higher tiers. Under D33, a shop weapon is catalog rarity at a tier-based item level with no prefixes, and the Credit price is `offer.price × levelMult` (`docs/weapon-scaling.md`).
- **Tiers** come from lifetime FP (`cpTotal`); exactly 5, the first at 0 FP, each later
  threshold at least 50 FP above the last (Horror uses 0/100/300/800/2000). `cpPrice`
  spends FP from the balance (`cp`) but never lowers the tier. Use `cpPrice` sparingly,
  for the best offers.
- Selling a `sellItems` item pays exactly the trader's price, plus `floor(value x cpPerCoin)` FP.
  Keep `cpPerCoin` at 0.2 unless the lead agent agrees otherwise.
- Quest rewards: dailies about 60-150 Credits and 20-40 FP; weeklies about 400-700 Credits and
  150-300 FP (tests allow a little slack: daily 40-250 / 10-80, weekly 300-1000 / 80-400).
  A deliver quest should pay at least the trader value of what it takes, or give FP that
  makes up for it.
- **No buy-then-deliver loop.** A `deliver_items` quest must not accept an item sold in
  **this** faction's shop, or in **any other** open faction's shop. Buying a shop item and
  turning it in for Credits or FP that beat the purchase price (even once per daily/weekly
  period) would be free money. Ask for genre loot the shops do not sell (Horror delivers
  tapes, tokens, music boxes, relics; it sells supplies and weapons). `FactionSchema`
  rejects a same-shop loop; the tests also reject a loop across factions. Opening a stub
  does **not** require editing the tests: a faction may be a `stub` or a fully `open`
  faction that passes this contract.
- An **open** faction sells at least 4 offers, buys at least 1 genre item and has at least
  6 quests (aim for 6-10, both rotations).
- Use **existing ItemDb items only**. Need new genre items? Propose them in the PR (name,
  rarity, value in the band, weight, where they drop); the lead agent adds them to
  `ItemDb` and the loot tables.

## 3. Quest kinds

| Kind | Progress | Where |
|---|---|---|
| `extract_items` | extract with N of `items` (summed) | map server, at extraction |
| `deliver_items` | have N of `items` in the stash; claiming **takes them** | hub, at claim |
| `survive_raids` | extract N times from a map of the genre (`MapList` theme = `genre`) or from `maps` | map server, at extraction |
| `drive_off` | finish N killers (final death after 3 knockouts; see `docs/killer-knockout.md`). Counted only if you extract. Knockouts do not count. *Design (D67, D75):* player-facing text says **defeat N bosses**, counted once per final death, with normal contract FP; faction progression stays slow and the D59 multiplier is unchanged. The internal kind `drive_off` stays for now. | map server, at extraction |

- Death, MIA and leaving count for nothing ("report back alive").
- **Rotation:** each day (UTC) the faction offers `rotation.daily` daily quests, each week
  `rotation.weekly` weekly quests: a deterministic pick from the lists, the same for every
  player. A finished quest can still be claimed during the next day/week; older progress
  is pruned.
- A quest whose items do not exist, or a `survive_raids` quest with no map of the genre yet,
  is simply not offered (so a faction can list quests for maps that are coming).
- Progress is stored as `profile.factions[id].quests["<questId>@d<day>"]` (or `@w<week>`).

## 4. Completing a stub faction (one PR per faction)

*Historical (rev 50):* no stubs remain. These steps describe how the six later records were filled in.

1. Branch `out/<task-id>-<slug>` from latest `main` (see the internal board).
2. Edit **only** `shared/src/shared/Factions/<id>.luau`: set `status = "open"`, fill
   `sellItems`, `shop`, `quests`; tune `npc`, `booth`, `tiers`, `description`. Keep `id`,
   `genre` and `order`.
3. Run the checks: `stylua --check games`, `selene games`, `studio/tools/typecheck.sh`,
   `lune run games/extract/tests/run.luau` (the faction tests validate every open
   faction automatically; do not edit the tests).
4. Open a PR to `main` naming the task id. Describe new items or maps you would like.

Do **not** edit `Faction`, `FactionSchema`, `FactionRegistry`, `FactionBooths`, `HubWorld`,
`HubServer`, `HubHud`, `FactionPanel`, `ItemDb`, loot tables, other factions, maps or CI. Need a new quest kind, a new
hat or material, or a bigger booth? Describe it in the PR; the lead agent adds it.

## 5. Safety and tone

13+: stylized, no gore, no real-world hate symbols, no real brands, no gambling
mechanics (no paid or random rewards). Credits and FP are earned in game only.

Faction quest progress remains separate from the persistent Convergence quest: the latter's profile-v4 `hub.evolution` chapters, tribute and ritual rules are defined in [`convergence.md`](convergence.md).

## 6. Hidden factions (D52)

- There are **three hidden factions** outside the genre factions. They have **no hub booth**, no genre and no booth slot (`FactionSchema` stays seven genres; hidden factions get their own type and ledger). Only **Fusion** is designed; the other two are unnamed, with bare staple pads reserved on two hub seams ([`hub.md`](hub.md) section 3).
- **Fusion** is the Researcher's faction ([`research.md`](research.md)). It is **revealed after 3 successful researches**, when he says he works for a group called Fusion.
- **Fusion FP** is a separate ledger (`profile.fusion = { cp, spent, revealed }`): small FP per successful research and per rare-material hand-in, **capped at 60 a day**, spent **only at the Researcher** on special gear (and later Blueprint Prestige).
- Fusion FP is **never multiplied** by the class genre matrix and **never counts** toward the seven factions' ranks, hub growth stages or the Convergence unlock (`HubStages` and `Evolution` read only the seven genre factions).
- **Name clash:** "fusion" is also a later map variant in maps_genres.md. Different thing ([`glossary.md`](glossary.md)).

