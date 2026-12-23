# OT-255 — Quest research: the Rust Lands (merged post-apocalyptic and western)

**Document type:** Research and original quest proposals
**Status:** Research only. Proposals are not decisions: the lead reviews them and sys_owner approves anything before it becomes a decision or feeds OT-256.
**Realm:** the Rust Lands, one genre, Realm and faction merged from post-apocalyptic and western (D120). Faction: the **Ashfall Union** (D136), vendors **Sheriff Hale** (Trail Boss) and **Mara Dusk**; ranks Drifter, Trail Hand, Deputy, Trail Marshal, Frontier Legend. The Dust Creek Outfit and the Rust Caravan remain as lore.
**Regions used:** **Dust Creek** (abandoned gold-rush town at golden hour; registered map today) and **Rust Lands region 1** (collapsed highway interchange, gas station, scrapyard, stalled convoy and bunker; OT-144).
**Content rating:** Roblox 13+ Moderate. Frontier and scavenger grit, uneasy but never gory. **No alcohol anywhere:** no bottles, kegs or barrels that read as drink, never "whiskey" or "beer". The saloon is a **dry-goods and water stop** (the existing `saloon_token` stays a dry-goods token). Player-facing names are Rifters and Credits. Faction progression stays slow.
**Companion docs:** [`rust-lands.md`](rust-lands.md) (OT-247, LitRPG research), [`rosters/postapoc.md`](../../games/extract/docs/rosters/postapoc.md) (the planned region 1 cast), `quests.md` §5 (the existing *The Long Way to Boot Hill* and *Fuel Run* lines).

---

## 1. Sources

Observations only. No names, characters, scenarios or text are taken from these works; everything in section 3 is an original take.

| # | Title | Author / studio | Kind | Public source |
|---|---|---|---|---|
| S1 | *The System Apocalypse* | Tao Wong | Post-apocalyptic LitRPG (novels) | https://starlitpublishing.com/pages/the-system-apocalypse |
| S2 | Red Dead Redemption 2 | Rockstar Games | Open-world western (game) | https://www.rockstargames.com/reddeadredemption2 |
| S3 | Wasteland 3 | inXile Entertainment | Post-apocalyptic tactical RPG (game) | https://inxile-entertainment.com/games/wasteland-3 |
| S4 | Fallout 76 | Bethesda Game Studios | Online post-apocalyptic RPG (game) | https://fallout.bethesda.net/en-US/games/fallout-76 |
| S5 | Death Stranding | Kojima Productions | Delivery and traversal adventure (game) | https://kojimaproductions.jp/DS-20million-porters |
| S6 | Weird West | WolfEye Studios / Devolver Digital | Western action RPG with a strange edge (game) | https://www.xbox.com/en-AU/games/store/weird-west/9P8JGTJTQQF4 |

**Rating note:** S2 to S6 are games rated for older players. Only their **quest structures** are studied here; their violence, substances and tone are not proposed.

## 2. Notes per source (quest lessons)

### S1 — *The System Apocalypse*
- **Quest shape:** survivors rebuild a town after the world changes; quests come from the town's needs (walls, power, supply).
- **Lesson for us:** a line that **rebuilds something** (a water pump, a radio mast) gives slow progression a visible payoff and suits the Ashfall Union's "union of survivors" identity.

### S2 — Red Dead Redemption 2
- **Quest shape:** a lawman's errands that grow from small favours into a showdown; bounty posters; chases on the trail; the camp as a hub that reacts.
- **Lesson for us:** Sheriff Hale's lines read as **notices and errands** that build to a **quest boss** at sundown. Chases map to **survive while hunted**.

### S3 — Wasteland 3
- **Quest shape:** factions with competing asks; radio calls that start missions; a convoy that must get through.
- **Lesson for us:** a **shortwave call** is a good hook (the existing `shortwave_radio` item). Convoy work maps to **escort** and **defend**.

### S4 — Fallout 76
- **Quest shape:** public events where everyone holds a point or repairs a machine; scrap as a quest input.
- **Lesson for us:** **defend** a pump or generator while it runs, and **scavenge** ordinary scrap with a purpose (fuel cans, spare tyres, toolkits already exist).

### S5 — Death Stranding
- **Quest shape:** carrying cargo across a broken land; bandits who want your cargo; reconnecting outposts one by one.
- **Lesson for us:** **capture: carry out** steps are the heart of the Rust Lands: carry something fragile home while being hunted. "Reconnect the outposts" is a strong line spine.

### S6 — Weird West
- **Quest shape:** ordinary frontier jobs with a strange edge; posse members with their own stories.
- **Lesson for us:** a little unease (a husk in the mine, a voice on the radio) suits the Rust Lands, but it stays **uneasy, never horror** (horror lives in Lantern's Rest) and never gory.

## 3. Proposed quest chains

All chains use the contract shape in `quests.md` section 3 (`tier = "line"`, one step at a time, rank-gated) and only the Bible's objective types: **eliminate, capture (hold a zone / carry an item out), survive while hunted, defend, escort, scavenge, quest boss**. Every beat is 140 characters or fewer.

**Rewards (all chains).** Every step pays the D118 template: about **150 to 250 Credits, 5 to 15 of one material, and 1 item in a Common to Rare band**, inside the contract caps (3 payouts a day, 600 Credits and 120 CP a day). CP per step is the normal contract CP (**15 to 30**) to the Ashfall Union. A finale adds **no CP lump**, only a bound unique reward, once per profile. A quest-boss step adds 1 Rift Shard (D109).

**Main questlines (D167).** Chain A is proposed as Dust Creek's main questline and Chain B as region 1's. Chains C and D are side lines. The existing *The Long Way to Boot Hill* (Dust Creek, ends against the Trapper) and *Fuel Run* (region 1) stay as the faction's general lines; §6 asks how they relate.

Legend: **[E]** exists in the repo data today · **[P]** planned in `rosters/postapoc.md`, not in data · **[N]** new, recommended in section 4.

### Chain A — *Water for Dust Creek* (Hale; Dust Creek main questline)

Hook: the town's well ran dry the year the miners left. Hale thinks the old pump can be made to run again.

| Step | Objective | Beat (≤140 chars) | Enemies and region |
|---|---|---|---|
| 1 | **Scavenge** 3 scrap toolkits [E: `scrap_toolkit`] | The old pump needs tools nobody owns anymore. Find three toolkits in town. | Dust Coyotes [E]; Dust Creek |
| 2 | **Capture: hold** the water tower 30 s | Hold the water tower while Hale checks the pipes. Coyotes circle at dusk. | Dust Coyotes [E]; Dust Creek |
| 3 | **Capture: carry out** the pump valve [N] from the mine | The pump valve was left in the mine office. Carry it out before the husks wake. | Prospector Husks [E]; Dust Creek mine |
| 4 | **Defend** the town pump, 3 waves | The pump coughs to life. Hold the square while the first water comes up. | Dust Coyotes, Prospector Husks [E] |
| 5 | **Quest boss**: defeat the Trapper [E] (quest-boss variant) | The Trapper wants the town empty. Watch the snare, then stand your ground. | The Trapper [E]; telegraphed snare |

Finale: bound title **"Well-Keeper"** and a bound **water-tower** plot decoration [N]. Finishing this line opens the next Rust Lands region (D167). Overlaps *The Long Way to Boot Hill*, which also ends against the Trapper (see §6).

### Chain B — *The Silent Interchange* (Mara Dusk; region 1 main questline)

Hook: a shortwave voice keeps calling from the bunker under the interchange. Mara wants to know who is still down there.

| Step | Objective | Beat (≤140 chars) | Enemies and region |
|---|---|---|---|
| 1 | **Scavenge** 2 shortwave radios [E: `shortwave_radio`] | Mara needs two working radios to triangulate the voice. Strip them from cars. | Scrappers [P]; stalled convoy |
| 2 | **Capture: hold** the overpass relay 30 s | Raise an antenna on the overpass and hold it while the signal locks on. | Scrap Hounds [P]; interchange |
| 3 | **Survive while hunted** for 2 windows | The Hound Handler heard the antenna go up. Keep moving until the hounds tire. | Hound Handler [P], Scrap Hounds [P] |
| 4 | **Escort** the radio operator ward [N] to the bunker door | The operator can open the bunker's old lock. Get them to the door safely. | Rustbacks [P] at the bunker approach |
| 5 | **Quest boss**: defeat the Warden [P] (quest-boss variant) | The Warden guards the bunker. Step clear of the plate shove, then strike. | Warden [P]; telegraphed shove |

Finale: bound title **"Signal Finder"** and a bound **antenna** plot decoration [N]. Inside the bunker the voice turns out to be an old automated beacon, still asking for help (uneasy, not horror). Finishing this line opens the next region (D167).

### Chain C — *The Convoy Home* (Mara Dusk; side line, region 1 to Dust Creek)

Inspired by S3 and S5: a stalled convoy has supplies for Dust Creek, if someone can bring them in.

| Step | Objective | Beat (≤140 chars) | Enemies and region |
|---|---|---|---|
| 1 | **Scavenge** 4 spare tyres [E: `spare_tyre`] | The lead truck sits on rims. Find four spare tyres in the scrapyard. | Scrappers [P]; scrapyard |
| 2 | **Scavenge** 3 fuel cans [E: `fuel_can`] | Tyres are on. Now the tank: three fuel cans from the gas station. | Rustbacks [P]; gas station |
| 3 | **Defend** the convoy, 3 waves | The engine turns over and everything nearby hears it. Hold until it warms up. | Scrap Hound waves [P] |
| 4 | **Escort** the supply truck ward [N] to the extract | Bring the truck to the extract. Dust Creek has waited a long time for this. | Scrap Hounds [P]; Hound Handler [P] may roam |

Finale: bound title **"Convoy Hand"** and a bound **trail-dust** trail cosmetic [N]. Shares steps with *Fuel Run*; the lead may merge them (§6).

### Chain D — *The Assay Ledger* (Hale; side line, Dust Creek)

A short mystery: someone stamped false claims in the assay office before the town emptied.

| Step | Objective | Beat (≤140 chars) | Enemies and region |
|---|---|---|---|
| 1 | **Scavenge** 3 prospector pans [E: `prospector_pan`] | Each pan is stamped with a claim number. Bring three so Hale can match them. | Dust Coyotes [E]; creek bed |
| 2 | **Capture: hold** the assay office 30 s | Hold the assay office while Hale reads the claim books by lantern light. | Prospector Husks [E]; Dust Creek |
| 3 | **Capture: carry out** the sealed assay ledger [E: `sealed_assay_ledger`] | The real ledger is in the safe. Carry it out before anyone else finds it. | Prospector Husks [E]; the Trapper [E] may answer |
| 4 | **Eliminate** 8 mobs on the road out | Word got out. Clear the road so the ledger reaches the Union intact. | Dust Coyotes, Prospector Husks [E] |

Finale: bound title **"Claim Keeper"** and the existing **"Marshal's Star"** beam if *The Long Way to Boot Hill* has not already granted it, otherwise a bound **deputy-star** badge [N].

## 4. Recommendations (new items, mobs and bosses)

New entries are proposals only and need their own owner-approved listings. Values follow the existing `western` and `postapoc` bands in `ItemDb`.

| Id (suggested) | Kind | Role | Rarity / value band | Region | Why it fits this Realm |
|---|---|---|---|---|---|
| `pump_valve` | Quest item (bound) | Chain A step 3 carry-out | Quest, 0 C | Dust Creek mine | Water is the frontier's real treasure; no drink beyond water |
| `radio_operator` | Escort ward (NPC config) | Chain B step 4 | n/a | Region 1 bunker | A survivor with a skill, not a fighter |
| `supply_truck` | Escort ward (vehicle config) | Chain C step 4 | n/a | Region 1 to extract | Convoy work is the post-apoc half's core fantasy |
| `trapper_questboss` | Quest-boss variant | Chain A finale | Quest-boss tuning of the existing Trapper | Dust Creek | Already a D74 plan; reuses an existing killer |
| `warden_questboss` | Quest-boss variant | Chain B finale | Quest-boss tuning of the planned Warden | Region 1 | The roster's region boss shape, telegraphed |
| Plot decorations: water tower, antenna | Bound homestead cosmetics | Finales A and B | Unique | n/a | Pairs with homestead plots; rebuilding as reward |
| Cosmetics: trail-dust trail, deputy-star badge | Bound cosmetics | Finales C and D | Unique | n/a | Frontier identity |
| Titles: "Well-Keeper", "Signal Finder", "Convoy Hand", "Claim Keeper" | Titles | Finales | Unique | n/a | Recognition rather than power |

**Already in the repo data [E]:**
- **Items:** `scrap_toolkit`, `shortwave_radio`, `spare_tyre`, `fuel_can`, `prospector_pan`, `sealed_assay_ledger`.
- **Killer:** the Trapper. **Mobs:** Dust Coyote, Prospector Husk.
- **Cosmetic:** "Marshal's Star" (named in `quests.md` §5).
- **Objective types:** all seven exist.

**Planned but not in data yet [P]:** the Warden, the Hound Handler, the Scrapper, the Rustback and the Scrap Hound (`rosters/postapoc.md`). Chains B and C can only ship after region 1 (OT-144) and its cast are built.

## 5. Systems touched

| Chain / recommendation | Quests | Factions | Items | Mobs | Bosses | Economy |
|---|---|---|---|---|---|---|
| A *Water for Dust Creek* | 5-step line; Dust Creek main questline (D167) | Ashfall Union CP, 15 to 30 per step | `scrap_toolkit` [E]; `pump_valve` [N] | Dust Coyote, Prospector Husk [E] | Trapper quest-boss variant [E] | Template rewards inside the caps; +1 Rift Shard |
| B *The Silent Interchange* | 5-step line; region 1 main questline (D167) | Ashfall Union CP | `shortwave_radio` [E]; `radio_operator` ward [N] | Scrapper, Scrap Hound, Rustback [P] | Hound Handler hunt, Warden quest boss [P] | As above; +1 Rift Shard |
| C *The Convoy Home* | 4-step side line | Ashfall Union CP | `spare_tyre`, `fuel_can` [E]; `supply_truck` ward [N] | Scrapper, Rustback, Scrap Hound [P] | Hound Handler roams [P] | As above |
| D *The Assay Ledger* | 4-step side line | Ashfall Union CP | `prospector_pan`, `sealed_assay_ledger` [E] | Dust Coyote, Prospector Husk [E] | Trapper may answer [E] | As above |
| Finale cosmetics and titles | Finale rewards, once per profile | none (no CP lump) | Bound cosmetics and plot decorations [N] | none | none | No Credit value; owner-approved listings |

## 6. Open questions for the lead

1. **Overlap with existing lines:** Chain A and *The Long Way to Boot Hill* both end against the Trapper; Chain C and *Fuel Run* share fuel and convoy steps. Keep the existing lines as the faction's general lines and make A and B the region main lines, or merge them?
2. **Vendors:** Chains A and D are written for Sheriff Hale and Chains B and C for Mara Dusk. Is that split right now that both vendors sit under one Ashfall Union?
3. **Plot decorations** as finale rewards need the homestead build system (OT-189). Until then, finales fall back to bound cosmetics and titles.
4. Titles are not a system yet. If they are out, finales fall back to bound cosmetics only.
