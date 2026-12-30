--!strict
-- Public tag definitions for the universal tag registry (spec 01).
-- Pure data: no requires, no internal tags. Assignments stay empty until
-- the follow-up assignment jobs fill them in.
local function tag(
	label: string,
	description: string,
	types: { string },
	consumers: { string },
	status: string
): { [string]: any }
	return { label = label, description = description, types = types, consumers = consumers, status = status }
end

local itemGearBuild = { "item", "gear", "build" }
local itemGearBuildRecipe = { "item", "gear", "build", "recipe" }
local itemOnly = { "item" }
local itemGearRecipe = { "item", "gear", "recipe" }
local genreTypes = { "item", "enemy", "region", "realm", "quest", "faction", "class" }
local realmTypes = { "item", "enemy", "region", "realm", "quest", "faction", "class", "lore" }
local enemyOnly = { "enemy" }
local questOnly = { "quest" }
local skillOnly = { "skill" }
local buildOnly = { "build" }

local useConsumers = { "inventory_filter", "crafting_cost", "quest_goal" }
local materialConsumers = { "crafting_cost", "regional_supply", "prestige_bonus", "inventory_filter" }
local swapConsumers = { "crafting_cost" }
local sourceConsumers = { "crafting_cost", "regional_supply", "inventory_filter" }
local rarityConsumers = { "inventory_filter" }
local genreConsumers = { "regional_supply", "genre_adapter" }
local realmConsumers = { "regional_supply", "quest_goal", "codex", "inventory_filter" }
local creatureConsumers = { "quest_goal", "codex" }
local tierConsumers = { "quest_goal", "codex" }
local questConsumers = { "quest_filter" }
local roleConsumers = { "prestige_bonus" }
local stationConsumers = { "build_filter" }

return {
	families = {
		use = { label = "Use", order = 1, types = itemGearBuild },
		material = { label = "Material", order = 2, types = itemGearBuildRecipe },
		swap = { label = "Interchangeable", order = 3, types = itemOnly },
		source = { label = "Source", order = 4, types = itemOnly },
		rarity = { label = "Rarity", order = 5, types = itemGearRecipe },
		genre = { label = "Genre", order = 6, types = genreTypes },
		realm = { label = "Realm", order = 7, types = realmTypes },
		creature = { label = "Creature", order = 8, types = enemyOnly },
		tier = { label = "Threat", order = 9, types = enemyOnly },
		quest = { label = "Quest", order = 10, types = questOnly },
		role = { label = "Role", order = 11, types = skillOnly },
		station = { label = "Station", order = 12, types = buildOnly },
	},
	consumers = {
		crafting_cost = { live = false },
		regional_supply = { live = false },
		quest_goal = { live = false },
		prestige_bonus = { live = false },
		codex = { live = false },
		inventory_filter = { live = false },
		quest_filter = { live = false },
		build_filter = { live = false },
		genre_adapter = { live = false },
		exchange = { live = false },
	},
	tags = {
		["use.gear"] = tag("Gear", "Equippable gear.", itemGearBuild, useConsumers, "active"),
		["use.consumable"] = tag("Consumable", "Used up when applied.", itemGearBuild, useConsumers, "active"),
		["use.material"] = tag("Material", "A crafting material.", itemGearBuild, useConsumers, "active"),
		["use.loot"] = tag("Loot", "Loot kept, sold or salvaged.", itemGearBuild, useConsumers, "active"),
		["use.essence"] = tag("Essence", "A Realm essence.", itemGearBuild, useConsumers, "active"),
		["use.quest"] = tag("Quest Item", "Carried for a quest.", itemGearBuild, useConsumers, "active"),
		["use.decor"] = tag("Decor", "Decorative build piece.", itemGearBuild, useConsumers, "planned"),
		["use.trophy"] = tag("Trophy", "A display trophy.", itemGearBuild, useConsumers, "planned"),
		["material.wood"] = tag(
			"Wood",
			"Timber and wooden materials.",
			itemGearBuildRecipe,
			materialConsumers,
			"active"
		),
		["material.metal"] = tag("Metal", "Common metal and scrap.", itemGearBuildRecipe, materialConsumers, "active"),
		["material.precious_metal"] = tag(
			"Precious Metal",
			"Precious metal, kept apart from common metal.",
			itemGearBuildRecipe,
			materialConsumers,
			"active"
		),
		["material.cloth"] = tag("Cloth", "Cloth and woven fabric.", itemGearBuildRecipe, materialConsumers, "active"),
		["material.leather"] = tag("Leather", "Leather and hide.", itemGearBuildRecipe, materialConsumers, "active"),
		["material.plastic"] = tag("Plastic", "Plastic materials.", itemGearBuildRecipe, materialConsumers, "active"),
		["material.glass"] = tag("Glass", "Glass materials.", itemGearBuildRecipe, materialConsumers, "active"),
		["material.rubber"] = tag("Rubber", "Rubber materials.", itemGearBuildRecipe, materialConsumers, "active"),
		["material.paper"] = tag("Paper", "Paper materials.", itemGearBuildRecipe, materialConsumers, "active"),
		["material.wire"] = tag("Wire", "Wire and cable.", itemGearBuildRecipe, materialConsumers, "active"),
		["material.electronics"] = tag(
			"Electronics",
			"Electronic parts.",
			itemGearBuildRecipe,
			materialConsumers,
			"active"
		),
		["material.mechanical"] = tag(
			"Mechanical",
			"Mechanical parts.",
			itemGearBuildRecipe,
			materialConsumers,
			"active"
		),
		["material.chemical"] = tag(
			"Chemical",
			"Chemical materials.",
			itemGearBuildRecipe,
			materialConsumers,
			"active"
		),
		["material.adhesive"] = tag(
			"Adhesive",
			"Adhesives and tape.",
			itemGearBuildRecipe,
			materialConsumers,
			"active"
		),
		["material.stone"] = tag("Stone", "Stone materials.", itemGearBuildRecipe, materialConsumers, "planned"),
		["swap.wood"] = tag("Wood", "Pays a general Wood cost.", itemOnly, swapConsumers, "active"),
		["swap.metal"] = tag("Metal", "Pays a general Metal cost.", itemOnly, swapConsumers, "active"),
		["swap.precious_metal"] = tag(
			"Precious Metal",
			"Pays a general Precious Metal cost.",
			itemOnly,
			swapConsumers,
			"active"
		),
		["swap.cloth"] = tag("Cloth", "Pays a general Cloth cost.", itemOnly, swapConsumers, "active"),
		["swap.leather"] = tag("Leather", "Pays a general Leather cost.", itemOnly, swapConsumers, "active"),
		["swap.plastic"] = tag("Plastic", "Pays a general Plastic cost.", itemOnly, swapConsumers, "active"),
		["swap.glass"] = tag("Glass", "Pays a general Glass cost.", itemOnly, swapConsumers, "active"),
		["swap.rubber"] = tag("Rubber", "Pays a general Rubber cost.", itemOnly, swapConsumers, "active"),
		["swap.paper"] = tag("Paper", "Pays a general Paper cost.", itemOnly, swapConsumers, "active"),
		["swap.wire"] = tag("Wire", "Pays a general Wire cost.", itemOnly, swapConsumers, "active"),
		["swap.electronics"] = tag(
			"Electronics",
			"Pays a general Electronics cost.",
			itemOnly,
			swapConsumers,
			"active"
		),
		["swap.mechanical"] = tag("Mechanical", "Pays a general Mechanical cost.", itemOnly, swapConsumers, "active"),
		["swap.chemical"] = tag("Chemical", "Pays a general Chemical cost.", itemOnly, swapConsumers, "active"),
		["swap.adhesive"] = tag("Adhesive", "Pays a general Adhesive cost.", itemOnly, swapConsumers, "active"),
		["swap.essence"] = tag("Essence", "Pays a general Essence cost.", itemOnly, swapConsumers, "active"),
		["swap.stone"] = tag("Stone", "Pays a general Stone cost.", itemOnly, swapConsumers, "planned"),
		["source.common"] = tag("Common Source", "Found across Realms.", itemOnly, sourceConsumers, "active"),
		["source.realm"] = tag("Realm Source", "Tied to one Realm.", itemOnly, sourceConsumers, "active"),
		["source.region"] = tag("Region Source", "Tied to one region.", itemOnly, sourceConsumers, "planned"),
		["source.mob"] = tag("Mob Source", "Dropped by one mob kind.", itemOnly, sourceConsumers, "planned"),
		["source.boss"] = tag("Boss Source", "Dropped by one boss.", itemOnly, sourceConsumers, "planned"),
		["rarity.common"] = tag("Common", "Common rarity.", itemGearRecipe, rarityConsumers, "active"),
		["rarity.uncommon"] = tag("Uncommon", "Uncommon rarity.", itemGearRecipe, rarityConsumers, "active"),
		["rarity.rare"] = tag("Rare", "Rare rarity.", itemGearRecipe, rarityConsumers, "active"),
		["rarity.epic"] = tag("Epic", "Epic rarity.", itemGearRecipe, rarityConsumers, "active"),
		["rarity.legendary"] = tag("Legendary", "Legendary rarity.", itemGearRecipe, rarityConsumers, "active"),
		["genre.horror"] = tag("Horror", "From the horror genre.", genreTypes, genreConsumers, "active"),
		["genre.western"] = tag("Western", "From the western genre.", genreTypes, genreConsumers, "active"),
		["genre.postapoc"] = tag(
			"Post-apocalyptic",
			"From the post-apocalyptic genre.",
			genreTypes,
			genreConsumers,
			"active"
		),
		["genre.cartoon"] = tag("Cartoon", "From the cartoon genre.", genreTypes, genreConsumers, "active"),
		["genre.fantasy"] = tag("Fantasy", "From the fantasy genre.", genreTypes, genreConsumers, "active"),
		["genre.scifi"] = tag("Sci-fi", "From the sci-fi genre.", genreTypes, genreConsumers, "active"),
		["genre.cyberpunk"] = tag("Cyberpunk", "From the cyberpunk genre.", genreTypes, genreConsumers, "active"),
		["genre.all"] = tag("Any Realm", "Fits every Realm.", genreTypes, genreConsumers, "active"),
		["realm.lanterns_rest"] = tag(
			"Lantern's Rest",
			"The Lantern's Rest Realm.",
			realmTypes,
			realmConsumers,
			"active"
		),
		["realm.rust_lands"] = tag("Rust Lands", "The Rust Lands Realm.", realmTypes, realmConsumers, "active"),
		["realm.sundered"] = tag("Sundered Realm", "The Sundered Realm.", realmTypes, realmConsumers, "active"),
		["realm.wacky_world"] = tag("Wacky World", "The Wacky World Realm.", realmTypes, realmConsumers, "active"),
		["realm.neon_spire"] = tag("Neon Spire", "The Neon Spire Realm.", realmTypes, realmConsumers, "active"),
		["creature.undead"] = tag(
			"Undead",
			"Undead, including horror spirits.",
			enemyOnly,
			creatureConsumers,
			"active"
		),
		["creature.spirit"] = tag("Spirit", "A spirit creature.", enemyOnly, creatureConsumers, "active"),
		["creature.animal"] = tag("Animal", "An animal creature.", enemyOnly, creatureConsumers, "active"),
		["creature.plant"] = tag("Plant", "A plant creature.", enemyOnly, creatureConsumers, "active"),
		["creature.construct"] = tag(
			"Construct",
			"A built or wound-up creature.",
			enemyOnly,
			creatureConsumers,
			"active"
		),
		["creature.monster"] = tag("Monster", "A monster creature.", enemyOnly, creatureConsumers, "active"),
		["creature.humanoid"] = tag("Humanoid", "A humanoid creature.", enemyOnly, creatureConsumers, "active"),
		["tier.mob"] = tag("Mob", "A regular mob.", enemyOnly, tierConsumers, "active"),
		["tier.elite"] = tag("Elite", "An elite enemy.", enemyOnly, tierConsumers, "active"),
		["tier.boss"] = tag("Boss", "A boss enemy.", enemyOnly, tierConsumers, "active"),
		["tier.region_boss"] = tag("Region Boss", "A region boss.", enemyOnly, tierConsumers, "active"),
		["tier.quest_boss"] = tag("Quest Boss", "A quest boss.", enemyOnly, tierConsumers, "planned"),
		["quest.side"] = tag("Side", "A side quest.", questOnly, questConsumers, "active"),
		["quest.daily"] = tag("Daily", "A daily quest.", questOnly, questConsumers, "active"),
		["quest.weekly"] = tag("Weekly", "A weekly quest.", questOnly, questConsumers, "active"),
		["quest.fight"] = tag("Fight", "A fight quest.", questOnly, questConsumers, "active"),
		["quest.hold"] = tag("Hold", "A hold quest.", questOnly, questConsumers, "active"),
		["quest.survive"] = tag("Survive", "A survive quest.", questOnly, questConsumers, "active"),
		["quest.defend"] = tag("Defend", "A defend quest.", questOnly, questConsumers, "active"),
		["quest.escort"] = tag("Escort", "An escort quest.", questOnly, questConsumers, "active"),
		["quest.gather"] = tag("Gather", "A gather quest.", questOnly, questConsumers, "active"),
		["quest.main"] = tag("Main", "A main quest.", questOnly, questConsumers, "planned"),
		["quest.guide"] = tag("Guide", "A guide quest.", questOnly, questConsumers, "planned"),
		["role.combat"] = tag("Combat", "Combat role.", skillOnly, roleConsumers, "active"),
		["role.stealth"] = tag("Stealth", "Stealth role.", skillOnly, roleConsumers, "active"),
		["role.gathering"] = tag("Gathering", "Gathering role.", skillOnly, roleConsumers, "active"),
		["role.crafting"] = tag("Crafting", "Crafting role.", skillOnly, roleConsumers, "active"),
		["station.crafting"] = tag("Crafting", "A crafting station.", buildOnly, stationConsumers, "active"),
		["station.storage"] = tag("Storage", "A storage station.", buildOnly, stationConsumers, "active"),
		["station.display"] = tag("Display", "A display station.", buildOnly, stationConsumers, "active"),
	},
	realmOf = {
		horror = "realm.lanterns_rest",
		western = "realm.rust_lands",
		postapoc = "realm.rust_lands",
		fantasy = "realm.sundered",
		cartoon = "realm.wacky_world",
		scifi = "realm.neon_spire",
		cyberpunk = "realm.neon_spire",
	},
	regionGenre = {
		slasher_town = "horror",
		forest_cabin = "horror",
		dust_creek = "western",
		rust_junction = "postapoc",
	},
	assign = {
		item = {},
		gear = {},
		build = {},
		recipe = {},
		enemy = {},
		region = {},
		realm = {},
		quest = {},
		faction = {},
		class = {},
		skill = {},
		lore = {},
	},
}
