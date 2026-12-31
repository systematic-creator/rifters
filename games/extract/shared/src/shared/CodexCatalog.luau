--!strict
-- Pure codex catalog (spec 09 sections 4, 6 and 7, D212, D213, D279, D283,
-- D287). Static player-facing data for the Codex: bestiary (namespaces `mob`
-- and `boss`), glossary (namespace `glossary`) and lore journal (namespace
-- `lore`). No requires, no Roblox services and no saves: nothing live loads
-- this yet, and callers pass a built public tag registry (TagRegistry.build
-- on the shared TagData) wherever tags are needed.
--
-- Tags are never duplicated here. A bestiary entry names only its permanent
-- enemy id; its public tags are read live from the registry by `publicTags`,
-- which keeps only the `realm.*`, `creature.*`, `tier.*`, `material.*` and
-- `use.*` families and drops every `internal.*` tag. The Training Dummy
-- carries `internal.noncounting` on the server view and is excluded from
-- this catalog outright, as are creatures of unreleased Realms (Wacky World
-- and Neon Spire have no entries here). Glossary terms are readable from
-- the start with the core terms pinned; lore follows the shared frame in
-- which the origin of the rifts stays unknown (D279).
local CodexCatalog = {}

export type Creature = {
	key: string,
	namespace: string,
	id: string,
	enemyId: string,
	name: string,
	region: string,
	regionName: string,
	description: string,
	behavior: string,
	notes: string,
	loreKey: string,
}

export type GlossaryTerm = {
	key: string,
	namespace: string,
	id: string,
	term: string,
	definition: string,
	pinned: boolean,
	tags: { string },
	related: { string },
}

export type LorePage = {
	key: string,
	namespace: string,
	id: string,
	title: string,
	group: string,
	region: string?,
	enemyId: string?,
	fromStart: boolean,
	body: string,
}

export type Entry = Creature | GlossaryTerm | LorePage

CodexCatalog.Namespaces = table.freeze({ "mob", "boss", "glossary", "lore" })

-- Tag families a bestiary entry may show. Everything else, and every
-- internal tag, stays out of the Codex (spec 09 section 4).
local PUBLIC_TAG_FAMILIES: { [string]: boolean } = {
	realm = true,
	creature = true,
	tier = true,
	material = true,
	use = true,
}

local EXCLUDED_ENEMIES: { [string]: boolean } = {
	training_dummy = true,
}

local function creature(
	namespace: string,
	id: string,
	name: string,
	region: string,
	regionName: string,
	description: string,
	behavior: string,
	notes: string
): Creature
	return table.freeze({
		key = namespace .. ":" .. id,
		namespace = namespace,
		id = id,
		enemyId = id,
		name = name,
		region = region,
		regionName = regionName,
		description = description,
		behavior = behavior,
		notes = notes,
		loreKey = if namespace == "boss" then "lore:boss_" .. id else "",
	})
end

-- Released Realms only: Lantern's Rest (Slasher Town, Forest Cabin) and the
-- Rust Lands (Dust Creek, Rust Junction). Roster: docs/bible/05-roster.md.
local CREATURES: { Creature } = {
	creature(
		"mob",
		"gremlin",
		"Gremlin",
		"slasher_town",
		"Slasher Town",
		"A grey-green scavenger with bright eyes and a sack of stolen trinkets.",
		"Gremlins scurry around loot in packs of three to five, snatch one item and run. Catch the carrier to get the item back.",
		"Townsfolk leave out shiny scraps to keep Gremlins busy. It rarely works for long."
	),
	creature(
		"mob",
		"hollowed",
		"Hollowed Townsfolk",
		"slasher_town",
		"Slasher Town",
		"A pale townsfolk figure that murmurs old closing-time reminders.",
		"Hollowed Townsfolk shamble slowly toward light, then grab and stagger. Keep moving and they lose the trail.",
		"Their murmurs repeat the last ordinary evening in Slasher Town, as if nobody ever told them it ended."
	),
	creature(
		"mob",
		"thornling",
		"Thornling",
		"forest_cabin",
		"Forest Cabin",
		"A crouched stump-shape that darts from the tree line and retreats into the fog.",
		"A Thornling stays still until you pass close, darts in once, then retreats into the fog. Watch the stumps as you walk.",
		"Thornlings grow where the Thornmother has rested. The cabin's old garden stakes are long overgrown."
	),
	creature(
		"mob",
		"glimmer",
		"Glimmer",
		"forest_cabin",
		"Forest Cabin",
		"A pale lantern-light that hums through the clearing and fades when the beam turns bright.",
		"A Glimmer drifts toward players whose light is off or low and drains flashlight battery. A bright beam makes it pop away.",
		"Lantern keepers call Glimmers stray sparks of the Rest itself. They gather where the fog is thickest."
	),
	creature(
		"mob",
		"prospector_husk",
		"Prospector Husk",
		"dust_creek",
		"Dust Creek",
		"A dust-caked miner keeps watch beside the ore road, lantern dim and pickaxe ready.",
		"A Prospector Husk guards one post and swings slowly with knockback. Sidestep the swing; it cannot chase far.",
		"Husks still guard claims nobody will ever file. Their lanterns burn low out of habit, not hope."
	),
	creature(
		"mob",
		"dust_coyote",
		"Dust Coyote",
		"dust_creek",
		"Dust Creek",
		"A dust-grey coyote circles the trail in a pair, eyes bright under the western dusk.",
		"Dust Coyotes circle at a distance in pairs. One darts in while the other keeps circling, so watch both.",
		"Drovers swear Dust Coyotes learned the trails from the first caravans and never forgot a single one."
	),
	creature(
		"boss",
		"masked_slasher",
		"The Masked Slasher",
		"slasher_town",
		"Slasher Town",
		"A silent figure in a pale mask. It watches before it runs.",
		"The Masked Slasher stalks at a distance and freezes when stared at, then chases in fast bursts that turn slowly. Break line of sight at corners.",
		"No record names the face behind the mask. Slasher Town keeps its doors locked a little earlier each year."
	),
	creature(
		"boss",
		"carnival_clown",
		"The Clown",
		"slasher_town",
		"Slasher Town",
		"A grinning carnival clown. You hear it laugh long before it finds you.",
		"The Clown lurches loudly around the carnival and laughs, revealing nearby Rifters. Its territory is small: leave the carnival and it loses interest.",
		"The carnival closed mid-season and never reopened. Somebody still winds the calliope on quiet nights."
	),
	creature(
		"boss",
		"killer_doll",
		"The Killer Doll",
		"slasher_town",
		"Slasher Town",
		"A cracked porcelain doll. It only moves when you look away.",
		"The Killer Doll freezes while watched and crawls fast when unwatched. Keep it in view and back away in turns with your squad.",
		"The toy shop window still shows her price tag. The shopkeeper's ledger ends the same week the town went quiet."
	),
	creature(
		"boss",
		"butcher",
		"The Butcher",
		"slasher_town",
		"Slasher Town",
		"A towering figure in a work apron. Its heavy steps give it away.",
		"The Butcher is slow and heavy with a long, readable lunge around the diner back lot. Bait the lunge, then move past.",
		"The Starlite Diner served its last plate years ago. Something still keeps the back lot swept clean."
	),
	creature(
		"boss",
		"thornmother",
		"The Thornmother",
		"forest_cabin",
		"Forest Cabin",
		"A tall knot of roots and bark that walks between the pines. The Thornlings came from her.",
		"The Thornmother stays still while watched, advances in short root surges, and rears back for a wide root slam. The long windup is your window to move.",
		"Forest Cabin was built to watch her grove, not to fight her. The watchers left their lantern burning."
	),
	creature(
		"boss",
		"phantom_bride",
		"The Phantom Bride",
		"forest_cabin",
		"Forest Cabin",
		"A pale figure in a torn veil. You only see her when she wants you to.",
		"The Phantom Bride is nearly invisible while stalking and blinks short distances with a creak and a shimmer. Track the shimmer, not the shape.",
		"She waits by the marsh path for a procession that never arrived. The bog keeps her bouquet fresh."
	),
	creature(
		"boss",
		"trapper",
		"The Trapper",
		"dust_creek",
		"Dust Creek",
		"A hulking hunter in a rusted mask. Watch where you step.",
		"The Trapper sets traps along its patrol, stalks from far off, and swings with a long readable windup. Watch the ground as much as the hunter.",
		"Every trail into Dust Creek is marked in the Trapper's own tally. Nobody has asked what the tally counts."
	),
	creature(
		"boss",
		"shade",
		"The Shade",
		"dust_creek",
		"Dust Creek",
		"A pale shape with bright eyes. It turns toward a flashlight before you see it.",
		"The Shade sees only Rifters with a lit flashlight. Switch your light off and move slowly to slip its gaze.",
		"Miners left lanterns burning at the pit head for the Shade, so it would watch the light and not the town."
	),
}

local function term(
	id: string,
	name: string,
	definition: string,
	pinned: boolean,
	tags: { string },
	related: { string }
): GlossaryTerm
	return table.freeze({
		key = "glossary:" .. id,
		namespace = "glossary",
		id = id,
		term = name,
		definition = definition,
		pinned = pinned,
		tags = table.freeze(tags),
		related = table.freeze(related),
	})
end

-- About thirty public terms (spec 09 section 6). The first seven are the
-- pinned core terms, in pin order; the rest sort alphabetically by term.
local GLOSSARY: { GlossaryTerm } = {
	term(
		"realm",
		"Realm",
		"One of the great domains Rifters delve into, such as Lantern's Rest or the Rust Lands. Each Realm holds one or more regions.",
		true,
		{ "realm.lanterns_rest", "realm.rust_lands" },
		{ "glossary:region", "glossary:rift" }
	),
	term(
		"rift",
		"Rift",
		"A tear between the hub and a Realm. Rifters step through a rift to start a raid and extract through one to bank their haul. Nobody knows where the rifts came from.",
		true,
		{},
		{ "glossary:realm", "glossary:extraction" }
	),
	term(
		"extraction",
		"Extraction",
		"Leaving a raid through an extraction rift with your haul. Only an extracted haul is banked; lore pages are kept only when you extract.",
		true,
		{},
		{ "glossary:rift", "glossary:raid" }
	),
	term(
		"credits",
		"Credits (C)",
		"The game currency, written as Credits or C. Earn Credits from contracts, sales and quests, and spend them at hub vendors.",
		true,
		{},
		{ "glossary:fp", "glossary:stash" }
	),
	term(
		"fp",
		"FP",
		"Faction Points. Earn FP for a faction to raise your standing with it. FP progression is slow by design, and codex rewards never grant FP.",
		true,
		{},
		{ "glossary:faction", "glossary:credits" }
	),
	term(
		"safe_pocket",
		"Safe Pocket",
		"A protected pocket that keeps one full stack through a failed raid. Swap its contents whenever you like before you delve.",
		true,
		{},
		{ "glossary:camp_kit", "glossary:extraction" }
	),
	term(
		"camp_kit",
		"Camp Kit",
		"A free kit every Rifter carries on every raid: a crowbar, bandages, a battery and a drink. It cannot be sold or salvaged.",
		true,
		{},
		{ "glossary:safe_pocket", "glossary:raid" }
	),
	term(
		"affix",
		"Affix",
		"A small bonus rolled on gear, such as extra speed or quieter steps. Discovered affixes appear in your Learned knowledge.",
		false,
		{},
		{ "glossary:gear", "glossary:quality" }
	),
	term(
		"boss",
		"Boss",
		"A powerful enemy that guards a place or a region. Elites are lesser bosses; a region boss rules one region.",
		false,
		{ "tier.boss", "tier.region_boss" },
		{ "glossary:elite", "glossary:mob" }
	),
	term(
		"codex",
		"Codex",
		"This book: the Bestiary, Glossary, Lore journal and Learned knowledge, kept in the Codex tab of the Character Menu.",
		false,
		{},
		{ "glossary:realm" }
	),
	term(
		"convergence",
		"Convergence",
		"A hub ritual at the rift pillar, where Rifters channel the rifts together for a shared reward.",
		false,
		{},
		{ "glossary:rift", "glossary:faction" }
	),
	term(
		"elite",
		"Elite",
		"A lesser boss tied to one building or small area, and a distinct creature in its own right, never a copy of a mob.",
		false,
		{ "tier.elite" },
		{ "glossary:boss" }
	),
	term(
		"essence",
		"Essence",
		"A Realm essence used in crafting and costs. Each Realm flavours its own essence.",
		false,
		{ "use.essence" },
		{ "glossary:material", "glossary:realm" }
	),
	term(
		"faction",
		"Faction",
		"A group that offers contracts and standing in a Realm. Earning FP raises your rank with that faction over time.",
		false,
		{},
		{ "glossary:fp", "glossary:quest" }
	),
	term(
		"gear",
		"Gear",
		"Equippable Weapon, Armor and Relic pieces. Gear carries a rarity and a quality, and can roll affixes.",
		false,
		{ "use.gear" },
		{ "glossary:rarity", "glossary:quality" }
	),
	term(
		"loot",
		"Loot",
		"Items found in a raid. Loot is only yours for good once you extract and bank it.",
		false,
		{ "use.loot" },
		{ "glossary:extraction", "glossary:stash" }
	),
	term(
		"material",
		"Material",
		"A crafting material such as Wood or Metal. Materials pay crafting costs and fill your stash between raids.",
		false,
		{ "use.material", "material.wood", "material.metal" },
		{ "glossary:essence", "glossary:gear" }
	),
	term(
		"mob",
		"Mob",
		"A regular creature of a Realm, below elites and bosses in threat. Mobs fill the regions between the bosses.",
		false,
		{ "tier.mob" },
		{ "glossary:boss", "glossary:elite" }
	),
	term(
		"personal_realm",
		"Personal Realm",
		"Your own private island home, reached through the Rift Anchor. Build it up with materials; it is not a Realm you delve.",
		false,
		{},
		{ "glossary:realm", "glossary:stash" }
	),
	term(
		"prestige",
		"Prestige",
		"A later reset of character level and Personal Realm upgrades in exchange for a chosen lasting bonus.",
		false,
		{},
		{ "glossary:personal_realm", "glossary:xp" }
	),
	term(
		"quality",
		"Quality",
		"How well a gear piece is made, in seven steps from Terrible to Great. Quality sits beside rarity on every item panel.",
		false,
		{},
		{ "glossary:rarity", "glossary:gear" }
	),
	term(
		"quest",
		"Quest",
		"Work offered at the hub: contracts, guide quests and the main questline. Finishing a region's main questline unlocks the next region in that Realm.",
		false,
		{ "quest.daily", "quest.weekly" },
		{ "glossary:faction", "glossary:region" }
	),
	term(
		"raid",
		"Raid",
		"One delve into a Realm: rift in, gather and fight, then extract before the Rift escalates. A failed raid loses the unbanked haul.",
		false,
		{},
		{ "glossary:extraction", "glossary:rift" }
	),
	term(
		"rarity",
		"Rarity",
		"How rare a piece is: Common, Uncommon, Rare, Epic or Legendary, shown with a small shape marker beside its quality.",
		false,
		{ "rarity.common", "rarity.uncommon", "rarity.rare", "rarity.epic", "rarity.legendary" },
		{ "glossary:quality", "glossary:gear" }
	),
	term(
		"region",
		"Region",
		"One area inside a Realm, with its own boss, loot and main questline. Slasher Town and Forest Cabin are regions of Lantern's Rest.",
		false,
		{},
		{ "glossary:realm", "glossary:quest" }
	),
	term(
		"rift_shard",
		"Rift Shard",
		"A shard spent in class trees to unlock skills and bonuses. Not the same as a rift point on a map.",
		false,
		{},
		{ "glossary:rift", "glossary:skill" }
	),
	term(
		"skill",
		"Skill",
		"A learned craft or combat talent that grows with use, from Smithing to Stealth. Skills unlock recipes and higher gear.",
		false,
		{ "role.combat", "role.crafting" },
		{ "glossary:xp", "glossary:gear" }
	),
	term(
		"stash",
		"Stash",
		"Your banked storage at the hub. Only extracted loot reaches the stash; spend Credits and materials from it between raids.",
		false,
		{ "station.storage" },
		{ "glossary:loot", "glossary:credits" }
	),
	term(
		"tag",
		"Tag",
		"A public label on creatures, items and quests, such as a Realm or a creature kind. Codex entries link to tags instead of copying them.",
		false,
		{},
		{ "glossary:realm", "glossary:material" }
	),
	term(
		"xp",
		"XP",
		"Experience that raises your character level and your skills. The extraction readout breaks XP down by source after a raid.",
		false,
		{},
		{ "glossary:skill", "glossary:extraction" }
	),
}

local function lore(
	id: string,
	title: string,
	group: string,
	region: string?,
	enemyId: string?,
	fromStart: boolean,
	body: string
): LorePage
	return table.freeze({
		key = "lore:" .. id,
		namespace = "lore",
		id = id,
		title = title,
		group = group,
		region = region,
		enemyId = enemyId,
		fromStart = fromStart,
		body = body,
	})
end

-- Hub first, then released Realms, their regions and their bosses (spec 09
-- section 7). Rust Junction has no region boss yet, so it has a region page
-- and no boss page. Hidden-quest pages are never listed here.
local LORE: { LorePage } = {
	lore(
		"hub_intro",
		"The Hub and the Rifts",
		"hub",
		nil,
		nil,
		true,
		"Rifters gather at the hub between delves. The rifts opened within living memory, and nobody knows where they came from or who, if anyone, opened them. What is known is simpler: step through, gather what the Realm offers, and extract before the Rift escalates. This journal keeps what Rifters have learned, one extracted page at a time."
	),
	lore(
		"realm_lanterns_rest",
		"Lantern's Rest",
		"realm",
		nil,
		nil,
		false,
		"Lantern's Rest is a Realm of night roads, porch lights and fog. Its towns keep their lanterns lit against a dark that listens. Extract from any of its regions to keep this page."
	),
	lore(
		"realm_rust_lands",
		"The Rust Lands",
		"realm",
		nil,
		nil,
		false,
		"The Rust Lands bake under a long dusk: gold-rush towns, scrapyards and rail lines left to the dust. Everything here is patched, traded or guarded. Extract from any of its regions to keep this page."
	),
	lore(
		"slasher_town",
		"Slasher Town",
		"region",
		"slasher_town",
		nil,
		false,
		"A small town gone quiet after dark: a diner, a toy shop, a closed carnival and a cornfield edge. The porch lights still burn. Nobody admits who lights them."
	),
	lore(
		"forest_cabin",
		"Forest Cabin",
		"region",
		"forest_cabin",
		nil,
		false,
		"A foggy pine forest around an abandoned cabin, a campsite and a bog. One warm cabin window faces the trees, in case the Thornmother ever looks back."
	),
	lore(
		"dust_creek",
		"Dust Creek",
		"region",
		"dust_creek",
		nil,
		false,
		"An abandoned gold-rush town at golden hour: bank, depot, chapel and mine under long shadows. The town clock stopped at dusk and never started again."
	),
	lore(
		"rust_junction",
		"Rust Junction",
		"region",
		"rust_junction",
		nil,
		false,
		"A collapsed highway interchange of stalled convoys, a scrapyard and scavenger camps. The Rust Lands end here, in ash and bent signs pointing home."
	),
	lore(
		"boss_masked_slasher",
		"The Masked Slasher",
		"boss",
		"slasher_town",
		"masked_slasher",
		false,
		"Defeat the Masked Slasher for good and extract to keep this page. Slasher Town's doors lock earlier each year, and still the mask is seen on Elm Street."
	),
	lore(
		"boss_carnival_clown",
		"The Clown",
		"boss",
		"slasher_town",
		"carnival_clown",
		false,
		"Defeat the Clown for good and extract to keep this page. The calliope plays on quiet nights, always one verse short of the chorus."
	),
	lore(
		"boss_killer_doll",
		"The Killer Doll",
		"boss",
		"slasher_town",
		"killer_doll",
		false,
		"Defeat the Killer Doll for good and extract to keep this page. Her price tag never faded, and the toy shop ledger simply stops."
	),
	lore(
		"boss_butcher",
		"The Butcher",
		"boss",
		"slasher_town",
		"butcher",
		false,
		"Defeat the Butcher for good and extract to keep this page. The diner back lot is still swept clean every morning. Nobody has seen who sweeps it."
	),
	lore(
		"boss_thornmother",
		"The Thornmother",
		"boss",
		"forest_cabin",
		"thornmother",
		false,
		"Defeat the Thornmother for good and extract to keep this page. The cabin watchers left a lantern burning in the window. It has never gone out."
	),
	lore(
		"boss_phantom_bride",
		"The Phantom Bride",
		"boss",
		"forest_cabin",
		"phantom_bride",
		false,
		"Defeat the Phantom Bride for good and extract to keep this page. She still waits by the marsh path, and the bog still keeps her bouquet fresh."
	),
	lore(
		"boss_trapper",
		"The Trapper",
		"boss",
		"dust_creek",
		"trapper",
		false,
		"Defeat the Trapper for good and extract to keep this page. Every trail into Dust Creek carries the Trapper's tally marks. The count only ever grows."
	),
	lore(
		"boss_shade",
		"The Shade",
		"boss",
		"dust_creek",
		"shade",
		false,
		"Defeat the Shade for good and extract to keep this page. Miners left lanterns at the pit head so the Shade would watch the light, and not the town."
	),
}

local byKey: { [string]: Entry } = {}
local creatureByEnemyId: { [string]: Creature } = {}
for _, entry in CREATURES do
	byKey[entry.key] = entry
	creatureByEnemyId[entry.enemyId] = entry
end
for _, entry in GLOSSARY do
	byKey[entry.key] = entry
end
for _, entry in LORE do
	byKey[entry.key] = entry
end
table.freeze(CREATURES)
table.freeze(GLOSSARY)
table.freeze(LORE)

local function familyOf(tagId: string): string
	return string.match(tagId, "^([^%.]+)%.") or ""
end

-- One catalog entry by its permanent key (`mob:gremlin`, `boss:trapper`,
-- `glossary:fp`, `lore:hub_intro`), or nil for an unknown key.
function CodexCatalog.get(key: any): Entry?
	if type(key) ~= "string" then
		return nil
	end
	return byKey[key]
end

-- Every entry in one namespace, in catalog order. An unknown namespace
-- gives an empty list.
function CodexCatalog.entries(namespace: any): { Entry }
	local out: { Entry } = {}
	if namespace == "mob" or namespace == "boss" then
		for _, entry in CREATURES do
			if entry.namespace == namespace then
				table.insert(out, entry)
			end
		end
	elseif namespace == "glossary" then
		for _, entry in GLOSSARY do
			table.insert(out, entry)
		end
	elseif namespace == "lore" then
		for _, entry in LORE do
			table.insert(out, entry)
		end
	end
	return out
end

-- All released bestiary creatures: mobs first, then bosses and elites.
function CodexCatalog.creatures(): { Creature }
	local out: { Creature } = {}
	for _, entry in CREATURES do
		table.insert(out, entry)
	end
	return out
end

-- The bestiary entry for a permanent enemy id, or nil. The Training Dummy
-- and creatures of unreleased Realms have no entry.
function CodexCatalog.byEnemyId(enemyId: any): Creature?
	if type(enemyId) ~= "string" then
		return nil
	end
	return creatureByEnemyId[enemyId]
end

-- True when an enemy id must never appear in the Codex: the Training Dummy
-- (`internal.noncounting`) or any id carrying an internal marker.
function CodexCatalog.isExcluded(enemyId: any): boolean
	if type(enemyId) ~= "string" then
		return true
	end
	if EXCLUDED_ENEMIES[enemyId] then
		return true
	end
	return string.sub(enemyId, 1, 9) == "internal."
end

-- Glossary in display order: the pinned core terms first, in pin order,
-- then the remaining terms alphabetically (spec 09 section 6, D287).
function CodexCatalog.glossary(): { GlossaryTerm }
	local pinned: { GlossaryTerm } = {}
	local rest: { GlossaryTerm } = {}
	for _, entry in GLOSSARY do
		if entry.pinned then
			table.insert(pinned, entry)
		else
			table.insert(rest, entry)
		end
	end
	table.sort(rest, function(a: GlossaryTerm, b: GlossaryTerm): boolean
		return a.term < b.term
	end)
	local out: { GlossaryTerm } = {}
	for _, entry in pinned do
		table.insert(out, entry)
	end
	for _, entry in rest do
		table.insert(out, entry)
	end
	return out
end

-- Every glossary term is readable from the start (D287): no unlock gate.
function CodexCatalog.isReadable(entry: any): boolean
	return type(entry) == "table" and entry.namespace == "glossary" and byKey[entry.key] == entry
end

-- Lore pages in journal order: Hub, then Realms, regions and bosses.
function CodexCatalog.lore(): { LorePage }
	local out: { LorePage } = {}
	for _, entry in LORE do
		table.insert(out, entry)
	end
	return out
end

-- The lore page linked to a bestiary creature, or nil.
function CodexCatalog.loreFor(entry: any): LorePage?
	if type(entry) ~= "table" or type(entry.loreKey) ~= "string" then
		return nil
	end
	local page = byKey[entry.loreKey]
	if type(page) == "table" and page.namespace == "lore" then
		return page :: LorePage
	end
	return nil
end

-- Public tags for a bestiary entry, read live from the passed registry
-- (TagRegistry.build on the shared TagData). Only the realm, creature,
-- tier, material and use families survive; internal tags never appear,
-- whether the registry could serve them or not. Returns a sorted list;
-- an excluded or unknown creature gives an empty list.
function CodexCatalog.publicTags(registry: any, entry: any): { string }
	local creatureEntry: Creature? = nil
	if type(entry) == "string" then
		local found = byKey[entry]
		if type(found) == "table" and (found.namespace == "mob" or found.namespace == "boss") then
			creatureEntry = found :: Creature
		end
	elseif type(entry) == "table" and (entry.namespace == "mob" or entry.namespace == "boss") then
		creatureEntry = creatureByEnemyId[entry.enemyId]
	end
	if creatureEntry == nil or CodexCatalog.isExcluded(creatureEntry.enemyId) then
		return {}
	end
	if type(registry) ~= "table" or type(registry.tagsOf) ~= "function" then
		return {}
	end
	local out: { string } = {}
	for _, tagId in registry.tagsOf("enemy", creatureEntry.enemyId) do
		if type(tagId) == "string" and PUBLIC_TAG_FAMILIES[familyOf(tagId)] then
			table.insert(out, tagId)
		end
	end
	table.sort(out)
	return out
end

-- The `realm.*` tag of a bestiary entry, from the registry, or nil.
function CodexCatalog.realmTag(registry: any, entry: any): string?
	for _, tagId in CodexCatalog.publicTags(registry, entry) do
		if familyOf(tagId) == "realm" then
			return tagId
		end
	end
	return nil
end

-- A glossary term's linked public tags, filtered through the registry:
-- only tags the registry serves as active, and never an internal tag.
function CodexCatalog.glossaryTags(registry: any, entry: any): { string }
	if type(entry) ~= "table" or entry.namespace ~= "glossary" or type(entry.tags) ~= "table" then
		return {}
	end
	if type(registry) ~= "table" or type(registry.get) ~= "function" then
		return {}
	end
	local out: { string } = {}
	for _, tagId in entry.tags do
		if type(tagId) == "string" and familyOf(tagId) ~= "internal" then
			local def = registry.get(tagId)
			if type(def) == "table" and def.status == "active" then
				table.insert(out, tagId)
			end
		end
	end
	table.sort(out)
	return out
end

return table.freeze(CodexCatalog)
