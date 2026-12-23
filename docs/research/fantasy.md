# OT-249 — LitRPG research: Fantasy (Sundered Realm)

**Document type:** Research and original design proposals
**Status:** Research only. Proposals are not decisions: the lead reviews them and sys_owner approves anything before it becomes a decision or a listing.
**Realm:** Sundered Realm (`fantasy`), faction **The Gilded Oath** (Sir Aldric, Oathkeeper)
**Genre direction:** High fantasy: epic, mythic, noble, luminous, serious. No slapstick (that stays in Wacky World).
**Content rating:** Roblox 13+ Moderate. No gore (defeated foes fade into light or dust); alcohol-free (no taverns serving drink, no flagons or goblets; a wayfarers' rest with hearth and stew is fine). Faction progression stays slow.
**Companion docs:** [`rosters/fantasy.md`](../../games/extract/docs/rosters/fantasy.md) (planned cast), [`classes.md`](../../games/extract/docs/classes.md) (Knight, Runecaller, Herbwarden), [`quests-fantasy.md`](quests-fantasy.md) (OT-259 questlines).

---

## 1. Sources

Observations only. Their mechanics and presentation are not proposed canon; no names, characters or text are reused.

| # | Title | Author / studio | Kind | Public source |
|---|---|---|---|---|
| S1 | *Cradle* | Will Wight | Progression fantasy (novels) | https://www.goodreads.com/series/192821 |
| S2 | *He Who Fights with Monsters* | Shirtaloon (Travis Deverell) | LitRPG (web serial, novels, audiobooks) | https://www.audible.com/pd/1774248182 |
| S3 | *The Wandering Inn* | pirateaba | LitRPG web serial | https://wanderinginn.com/ |
| S4 | Elden Ring | FromSoftware / Bandai Namco | Dark-fantasy action RPG (game) | https://www.pcgamer.com/elden-ring-ranni-quest-nokron/ |
| S5 | The Elder Scrolls V: Skyrim | Bethesda Game Studios | Open-world fantasy RPG (game) | https://www.pcgamer.com/the-elder-scrolls-v-skyrim-has-infinite-quests-says-howard |
| S6 | The Legend of Zelda: Tears of the Kingdom | Nintendo | Open-world fantasy adventure (game) | https://play.nintendo.com/news-tips/tips-tricks/hyrule-tips-and-tricks-tears-of-the-kingdom/ |

## 2. Notes per source

### S1 — *Cradle*
- **Items and equipment:** power comes from cultivated resources and earned techniques more than from loot drops; a rare item matters because of what it lets you become.
- **Classes:** clear paths with named stages; a character's path defines their tools.
- **NPC personalities:** mentors with strong, sometimes eccentric convictions; rivals who respect strength.
- **Bosses:** each arc ends in a set-piece trial against a foe one tier above.
- **Mobs:** creatures graded by tier, so danger is legible at a glance.
- **Mechanics:** advancement is the reward; the reader always knows the next threshold.
- **Usable for us:** level bands and tier words ("In range", "Outgrown") already do this. Fantasy can lean into **named ranks** (the Gilded Oath's Squire to Legend ladder) and **trial-style** region bosses.

### S2 — *He Who Fights with Monsters*
- **Items and equipment:** items carry readable descriptions and grades; sets and synergies shape a build.
- **Classes:** essence-based powers with clear roles inside a party.
- **NPC personalities:** a large, opinionated cast; factions and churches with their own agendas.
- **Bosses:** mechanic checks (shields, phases, adds) over damage races.
- **Mobs:** recognisable monster families and threat ranks.
- **Mechanics:** a system voice grades quests and announces results.
- **Usable for us:** our LitRPG popups (D95) are the system voice. Fantasy bosses should be **mechanic checks**: break wards, then strike.

### S3 — *The Wandering Inn*
- **Items and equipment:** everyday tools matter when used cleverly; craftsmanship is respected.
- **Classes:** many non-combat classes alongside fighters.
- **NPC personalities:** grounded townsfolk with routines and long memories.
- **Bosses:** rare, high-stakes, with lasting consequences for a place.
- **Mobs:** local hazards that feel like part of an ecosystem.
- **Mechanics:** slow, earned progression; a home base that grows.
- **Usable for us:** the Herbwarden (a support class) and the homestead plots. A fantasy hub presence can be a **place that grows** (wayfarers' rest, smithy, ward temple). Keep it alcohol-free: an inn here is a hearth and stew, never drink.

### S4 — Elden Ring
- **Items and equipment:** weapons with a single, readable special skill; item descriptions carry the lore.
- **Classes:** starting classes are only a starting point; builds grow from items.
- **NPC personalities:** few words, strong motives, questlines across regions.
- **Bosses:** large, readable telegraphs; arenas with room to dodge; phase changes.
- **Mobs:** knights, spirits and animated statues guard ruins.
- **Mechanics:** exploration rewards curiosity; graces as safe points.
- **Usable for us:** item descriptions as lore (`ItemDb` flavour lines); **telegraphed** knight bosses (the planned Hollow Knight's greatsword windup); statue guardians that wake (the Animated Guardian). We keep quest steps visible, unlike its hidden questlines.

### S5 — The Elder Scrolls V: Skyrim
- **Items and equipment:** smithing and enchanting turn common finds into gear; heraldic shields per hold.
- **Classes:** classless skills that grow with use.
- **NPC personalities:** guilds with distinct leaders and codes; repeatable guild jobs after the main guild line.
- **Bosses:** dragons as roaming, telegraphed set pieces.
- **Mobs:** draugr-style crypt guards, spiders, wolves; region flavour.
- **Mechanics:** radiant (repeatable) guild quests fill time between scripted ones.
- **Usable for us:** this is our faction model: a **scripted questline** plus **repeatable daily and weekly contracts**. Heraldry per region (Ashgrove, Whisperwood, Emberfall) is a cheap identity win. A dragon or wyvern stays grounded or perched, as the roster requires.

### S6 — The Legend of Zelda: Tears of the Kingdom
- **Items and equipment:** fusing found parts onto weapons; durability encourages variety.
- **Classes:** none; tools and abilities unlock with progress.
- **NPC personalities:** warm, earnest townsfolk; sages with clear roles.
- **Bosses:** temple bosses that test the tool you just learned.
- **Mobs:** readable camps of enemies with clear tells.
- **Mechanics:** towers reveal the map; side content tiers; nothing missable.
- **Usable for us:** region rift points and Drop Select are our towers. A boss should **test the region's lesson** (wards in Whisperwood, sentinels that fade in the Keep).

## 3. Cross-source findings

1. **Readable tiers beat raw numbers** (S1, S2, S5). Rarity bands, level bands and named ranks should all be visible.
2. **Lore lives in items** (S4, S5). Short, noble flavour lines on relics, runestones and crests make the Realm feel old without cutscenes.
3. **Bosses are mechanic checks with telegraphs** (S2, S4, S6). It matches our boss rules: telegraph every attack, caps on damage, slow turn rates.
4. **A place that grows** (S3, S5) gives slow progression a visible payoff.
5. **Repeatable contracts plus one scripted line per faction** (S5) is already our quest model; fantasy should follow it, not invent a new one.

## 4. Proposals

Each proposal maps to one of our systems. Mobs and bosses follow the related-creature rule (D124): related to the Realm's existing cast, never copies of the sources.

### 4.1 Loot tiers

| Proposal | Detail | Fits |
|---|---|---|
| **Heraldic valuables per region** | One crest or seal per region: Ashgrove (silver herald token, exists: `silver_herald_token`), Whisperwood (a new "ward-stone shard", uncommon), Emberfall (a new "charter seal", rare) | Loot tiers; regional identity (S5) |
| **Relic flavour lines** | Every fantasy relic gets one noble lore line in `ItemDb` (for example `sovereign_crown_relic`: "Worn by a ruler no chronicle names.") | Lore in items (S4) |
| **Runestone grades** | Keep `wayfarer_runestone` as common and add rarer runestones per band (uncommon "warding", rare "binding"), used later by the Runecaller and salvage | Loot tiers, salvage |
| **No drink props** | `moonwell_draught` stays a restorative, never a drink served at an inn; no goblets (`gilded_relinquary_chalice` is already named "Gilded Reliquary Vessel": keep it a relic, never a drinking cup) | 13+, alcohol-free |

### 4.2 Classes

| Proposal | Detail | Fits |
|---|---|---|
| **Knight: Oath Stance** | A short, telegraphed guard stance that blocks frontal hits (fits "Shield Wall"), so the Knight's defense reads on screen | Classes (S2 roles) |
| **Runecaller: ward-breaking** | The Runecaller's "Rune Mark" also cracks enemy ward sigils faster (utility, not a damage spell), so the class has a clear job in mechanic-check fights | Classes; boss rules (S2, S6) |
| **Herbwarden (post-launch): field tending** | Heals over time from gathered moonleaf; a support role with no slapstick | Classes (S3 non-combat respect) |
| **Named ranks on class panels** | Show the Gilded Oath rank name (Squire to Legend) beside the class level | Classes and factions (S1) |

### 4.3 Faction and NPCs

| Proposal | Detail | Fits |
|---|---|---|
| **Sir Aldric's voice** | Earnest, formal, brief; speaks of oaths and duty; never jokes. One line per contract beat | NPCs (S4 brevity, S5 guild leaders) |
| **Three supporting NPCs (hub flavour only)** | A rune-reader scholar (Whisperwood), a lamp-wright (Emberfall), a herald who announces rank-ups | NPCs; pairs with OT-259 wards |
| **A growing wayfarers' rest** | The fantasy wedge's stages add hearth, banners and a smithy as the faction grows (alcohol-free) | Faction growth stages; homestead plots (S3) |

### 4.4 Mob and boss rules

| Proposal | Detail | Fits |
|---|---|---|
| **Fade tell for spirits** | The Spectral Sentinel fades before it moves; the fade is its tell (already in the roster), kept short and readable on phones | Mob rules |
| **Wake tell for statues** | The Animated Guardian's eyes light one beat before it steps off its plinth | Mob rules (S4) |
| **Thornwarden (new, Whisperwood)** | A slow, shielded ward-spirit of bark and runes; related to the Animated Guardian (warded and slow), not a copy | Mob rules, D124 |
| **Ward-break phase for sorcerers** | The Runebound Sorcerer's ward sigils must be broken (3 sigils) before damage lands; each sigil glows before it fires | Boss rules (S2) |
| **Grounded wyvern only** | The later Wyvern perches and swoops along fixed lanes with a long wind-up; never free flight | Boss rules, roster |
| **Name check** | The planned "Hollow Knight" shares its name with a published game; a distinct name (for example "the Hollow Paladin") avoids confusion | Content and naming |

## 5. Recommended direction

Lean on **readable tiers, item lore, telegraphed mechanic-check bosses and a place that grows**. These fit Rifters' existing systems (rarity bands, level bands, boss caps, faction stages) with almost no new systems, keep the tone high and mythic, and keep faction progression slow.

## 6. Approval boundary

Everything in section 4 is a proposal. New items, mobs, bosses, class skills and hub pieces each need their own owner-approved listing. Nothing here changes code or data.
