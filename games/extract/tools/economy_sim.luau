--!strict
-- Hub economy simulation (OT-025). Run from the repo root:
--   lune run games/extract/tools/economy_sim.luau
-- Deterministic: a seeded PRNG, a fixed start day, no clock. It reports and changes
-- nothing; games/extract/docs/economy.md holds the reading and the proposed bands.
--
-- It loads ItemDb, LootTables, every map (manifest + Build, run against Lune's Roblox API to
-- count the real loot spots), the hub Shop, Faction, every open faction and the Config
-- backpack limits, then plays PLAYERS players of each archetype for DAYS days, using the
-- real game rules (Inventory, Weighted, Faction.recordRaid / claim / sell, Stash.capacity).
--
-- The tests load this file as a module: `luau.load(src)("module")` returns `Sim` without
-- running anything (they run a smaller population).

-- ASSUMPTIONS (also in docs/economy.md, section 1). Change them here, not in the code.
export type Archetype = {
	id: string,
	text: string,
	raidMinutes: number?, -- nil: the whole raid
	spots: number,
	fillLimit: number,
	extract: number,
	driveOff: number, -- valid final finish chance; a finish includes three knockouts
	knockout: number, -- chance of scoring 1-3 knockouts without a finish
	kit: { string },
	mobKills: number, -- mob kills per raid when mobs are simulated (OT-050); 0 without mobs
}

local ASSUMPTIONS: { [string]: any, archetypes: { Archetype } } = {
	PLAYERS = 300, -- per archetype (script mode)
	FULL_PLAYERS = 1000, -- legacy pooled cohort: pass --full
	DAYS = 30,
	FOCUS_PLAYERS = 210, -- multiple of seven for a balanced starting shop
	SEED = 20261204,
	MINUTES_PER_DAY = 60, -- one play session a day
	HUB_MINUTES = 2, -- between raids: sell, claim, buy, queue
	MOB_AGE_SECONDS = 30, -- a simulated mob is always killed after the 10 s spawn-camp guard
	MOB_PLAYERS = 300, -- players per archetype in the baseline-vs-mobs comparison (script mode)
	SALVAGE_SHARE = 0.25, -- OT-177: share of trader-bound items salvaged in the salvage model
	-- Region tiers, level loot and the taper (OT-199, docs/enemy_levels.md section 7). Every raid
	-- is played on today's maps with their regions set to one tier; enemies roll levels in that
	-- tier's band and the player is in-band (or OFFSET levels above the band's max). Enemies and
	-- the player both scale with level, so kills per raid hold; the extra risk of a higher tier is
	-- modelled as TIER_EXTRACT_DROP fewer extractions per tier above 1 (0.02: a steady player
	-- extracts 75 % in tier 1, 69 % in tier 4). The loot-only runs drop it (an upper bound).
	TIER_EXTRACT_DROP = 0.02,
	TIER_PLAYERS = 200, -- players per archetype in the in-band tier runs (script mode)
	TIER_OFFSET_PLAYERS = 100, -- players per archetype in each level-offset run (script mode)
	TIER_OFFSETS = { 5, 10, 15 }, -- levels above the band's max in the offset table
	TIER_LIMITS = { 0, 0.12, 0.24, 0.36 }, -- Credits/day over tier 1 at most (section 7)
	TAPER_LEVEL = 30, -- the taper scenario: a level-30 player in a tier 1 region
	-- Weapon instances (OT-073, docs/weapon-scaling.md D33). A found weapon is sold for the
	-- expected WeaponAffix.instanceValue of a "world" roll on the map it was found on (the
	-- manifest's lootLevel, else Config.WeaponAffix.DefaultLootLevel): rarity upgrades, the
	-- level band and the Assay / Gilded chance all enter only as that average, from
	-- WEAPON_ROLL_SAMPLES seeded rolls per weapon and map. No player keeps a weapon for its
	-- stats: every found weapon is sold like other loot. A shop weapon costs
	-- WeaponAffix.shopPrice (the offer price times the tier's shop level multiplier).
	WEAPON_ROLL_SAMPLES = 4000,
	WEAPON_PLAYERS = 300, -- players per archetype in the catalog-vs-instance comparison (script mode)
	-- Genre matrix (OT-331, classes.md section 5): every class genre in ClassKits (the default
	-- Rifter is `none`) plays the contracts swap with the matrix applied, against `none`.
	MATRIX_PLAYERS = 100, -- players per archetype in each class genre run (script mode)
	MATRIX_CLASSES = { "none", "horror", "western", "postapoc", "fantasy" },
	MATRIX_CREDITS_LIMIT = 0.03, -- Credits/day in tier 1 at most this much over `none`
	-- Every archetype plays solo, picks a registered map at random each raid, and keeps a
	-- loot item only if it fits the backpack (no swapping). Death loses everything carried.
	archetypes = {
		{
			id = "cautious",
			text = "extracts early, carries little",
			raidMinutes = 6, -- leaves well before the timer
			spots = 8, -- loot spots searched per raid
			fillLimit = 0.5, -- stops looting at half the backpack weight
			extract = 0.9, -- chance to extract (else dies)
			driveOff = 0.01, -- cautious finish chance; a finish is rarer than a retreat
			knockout = 0.20, -- modest chance of 1-3 knockouts without a finish
			kit = {}, -- hub shop offers bought before every raid
			mobKills = 2,
		},
		{
			id = "steady",
			text = "fills the bag",
			raidMinutes = 10,
			spots = 14,
			fillLimit = 1,
			extract = 0.75,
			driveOff = 0.08,
			knockout = 0.30,
			kit = { "buy_bandage" },
			mobKills = 6,
		},
		{
			id = "greedy",
			text = "always stays to the end, dies more often",
			raidMinutes = nil, -- the whole raid (the map's raidSeconds)
			spots = 22,
			fillLimit = 1,
			extract = 0.6,
			driveOff = 0.15,
			knockout = 0.40,
			kit = { "buy_bandage", "buy_battery" },
			mobKills = 8,
		},
	},
}

-- Loot of the mobs in docs/mobs.md, section 9 (existing ItemDb ids only). Used for a map that
-- has no mob in its manifest yet, so the comparison works before the map tasks land. A map
-- whose manifest lists mobs (and whose Mobs/<id>.luau exists) uses those instead.
local function lootOf(chance: number, entries: { { any } }): any
	local rows = {}
	for _, e in entries do
		table.insert(rows, { item = e[1], weight = e[2], min = 1, max = e[3] or 1 })
	end
	return { chance = chance, table = { rolls = 1, entries = rows } }
end
-- Most of each table is items only the trader buys (canned_food, battery, bandage and so on):
-- every genre item is bought by exactly one faction at the same CP per coin, so a table full
-- of cloth or scrap would speed up Cartoon or Post-Apoc alone (the sim showed 2 days).
local DESIGN_MOBS: { [string]: { { mob: any, weight: number } } } = {
	slasher_town = {
		{
			weight = 5,
			mob = {
				id = "gremlin",
				loot = lootOf(
					0.6,
					{ { "canned_food", 3, 2 }, { "battery", 2 }, { "scrap_metal", 1 }, { "carnival_token", 1 } }
				),
			},
		},
		{
			weight = 3,
			mob = {
				id = "hollowed",
				loot = lootOf(0.7, {
					{ "canned_food", 2, 2 },
					{ "bandage", 2 },
					{ "cassette_tape", 1 },
					{ "cloth", 1 },
					{ "faded_playbill", 1 },
				}),
			},
		},
	},
	forest_cabin = {
		{
			weight = 3,
			mob = {
				id = "thornling",
				loot = lootOf(0.55, {
					{ "canned_food", 3 },
					{ "bandage", 1 },
					{ "weathered_horseshoe", 1 },
					{ "cloth", 1 },
					{ "scrap_metal", 1 },
				}),
			},
		},
		{
			weight = 2,
			mob = { id = "glimmer", loot = lootOf(0.5, { { "battery", 3 }, { "canned_food", 1 }, { "cloth", 1 } }) },
		},
	},
	dust_creek = {
		{
			weight = 2,
			mob = {
				id = "prospector_husk",
				loot = lootOf(
					0.7,
					{ { "prospector_pan", 2 }, { "mine_lantern", 1 }, { "old_coin", 1 }, { "canned_food", 3 } }
				),
			},
		},
		{
			weight = 3,
			mob = {
				id = "dust_coyote",
				loot = lootOf(0.5, { { "canned_food", 3 }, { "bandage", 1 }, { "saloon_token", 2 }, { "cloth", 1 } }),
			},
		},
	},
}

local Sim = {}
Sim.ASSUMPTIONS = ASSUMPTIONS

-- Loading ----------------------------------------------------------------------------------
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local GAME = "games/extract"
local SHARED = GAME .. "/shared/src/shared/"

local function loadModule(path: string, env: { [string]: any }?): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end

local buildEnv = {
	Instance = roblox.Instance,
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	CFrame = roblox.CFrame,
	Color3 = roblox.Color3,
	BrickColor = roblox.BrickColor,
	UDim = roblox.UDim,
	UDim2 = roblox.UDim2,
	NumberRange = roblox.NumberRange,
	NumberSequence = roblox.NumberSequence,
	ColorSequence = roblox.ColorSequence,
	Enum = roblox.Enum,
	math = math,
	table = table,
	string = string,
	ipairs = ipairs,
	pairs = pairs,
	next = next,
	type = type,
	typeof = typeof,
	tostring = tostring,
	tonumber = tonumber,
	select = select,
	error = error,
	assert = assert,
	print = print,
	warn = print,
}

-- The PRNG is defined below; Sim.load needs it for the weapon averages.
local rng: (seed: number) -> () -> number

-- Expected instance value of every weapon found on a map (a "world" roll), averaged over
-- WEAPON_ROLL_SAMPLES rolls. The seeds come from the sim's own PRNG, spread over the whole
-- seed range (consecutive small seeds would give correlated first draws).
function Sim.expectedWeaponValues(data: any, mapId: string, lootLevel: number?): { [string]: number }
	local cfg = data.Config.WeaponAffix
	local out = {}
	for _, id in data.weaponIds do
		local seeds = rng(ASSUMPTIONS.SEED + 31337)
		local sum = 0
		for _ = 1, ASSUMPTIONS.WEAPON_ROLL_SAMPLES do
			local seed = 1 + math.floor(seeds() * 2147483645)
			local inst =
				data.WeaponAffix.rollWeapon(id, "world", mapId, lootLevel, seed, cfg, data.ItemDb, data.Weapons)
			sum += data.WeaponAffix.instanceValue(inst, data.ItemDb, cfg)
		end
		out[id] = sum / ASSUMPTIONS.WEAPON_ROLL_SAMPLES
	end
	return out
end

-- What a shop offer costs, and the instance it gives (catalog rarity, the tier's shop level,
-- no prefixes) sells back for. Non-weapons, and every offer with `catalog`, use the offer
-- price and the catalog value.
function Sim.offerPrice(data: any, o: any, catalog: boolean?): (number, number)
	local item = if o.itemId then data.ItemDb.get(o.itemId) else nil
	if o.price == nil then
		return 0, if item and not data.Weapons[o.itemId] then item.value else 0
	end
	if catalog or not data.Weapons[o.itemId] then
		return o.price, item.value
	end
	local cfg = data.Config.WeaponAffix
	local tier = o.tier or 1
	local inst = { id = o.itemId, rarity = item.rarity, level = data.WeaponAffix.shopLevel(tier, cfg), prefixes = {} }
	return data.WeaponAffix.shopPrice(o.price, tier, cfg), data.WeaponAffix.instanceValue(inst, data.ItemDb, cfg)
end

function Sim.load(): any
	local data: any = {}
	data.Config = loadModule(SHARED .. "Config.luau")
	data.ItemDb = loadModule(SHARED .. "ItemDb.luau")
	data.LootTables = loadModule(SHARED .. "LootTables.luau")
	data.ContainerRules = loadModule(SHARED .. "ContainerRules.luau")
	data.Weighted = loadModule(SHARED .. "Weighted.luau")
	data.Inventory = loadModule(SHARED .. "Inventory.luau")
	data.Stash = loadModule(SHARED .. "Stash.luau")
	data.Quests = loadModule(SHARED .. "Quests/init.luau")
	data.Shop = loadModule(SHARED .. "Shop.luau")
	data.MapList = loadModule(SHARED .. "MapList.luau")
	data.Faction = loadModule(SHARED .. "Faction.luau")
	data.Merge = loadModule(SHARED .. "RustLandsMerge.luau")
	data.Weapons = loadModule(SHARED .. "Weapons.luau")
	data.WeaponAffix = loadModule(SHARED .. "WeaponAffix.luau")
	local gearDeps =
		{ Config = data.Config, ItemDb = data.ItemDb, Weapons = data.Weapons, WeaponAffix = data.WeaponAffix }
	data.FocusStash = loadModule(SHARED .. "Stash.luau", {
		script = { Parent = { Config = "Config", ItemDb = "ItemDb", Weapons = "Weapons", WeaponAffix = "WeaponAffix" } },
		require = function(name: string)
			return assert(gearDeps[name], name)
		end,
	})
	data.weaponIds = {}
	for id in data.Weapons do
		table.insert(data.weaponIds, id)
	end
	table.sort(data.weaponIds)
	-- pure mob loot rules; they require their siblings through script.Parent
	local function sibling(name: string, value: any): { [string]: any }
		local env = table.clone(buildEnv)
		env.script = { Parent = { [name] = name } }
		env.require = function()
			return value
		end
		return env
	end
	data.BaseRules =
		loadModule(SHARED .. "BaseRules.luau", sibling("PlotState", loadModule(SHARED .. "PlotState.luau")))
	data.MobRules = loadModule(SHARED .. "MobRules.luau", sibling("Weighted", data.Weighted))
	data.MobCredit = loadModule(SHARED .. "MobCredit.luau", sibling("MobRules", data.MobRules))
	data.Salvage = loadModule(SHARED .. "Salvage.luau", sibling("ItemDb", data.ItemDb)) -- OT-177
	-- OT-199: the level rules and the tier factors (the real modules, through script.Parent)
	local function siblings(values: { [string]: any }): { [string]: any }
		local env = table.clone(buildEnv)
		local names = {}
		for name in values do
			names[name] = name
		end
		env.script = { Parent = names }
		env.require = function(name: any)
			return assert(values[name], tostring(name))
		end
		return env
	end
	data.EnemyLevel = loadModule(SHARED .. "EnemyLevel.luau", siblings({ Config = data.Config }))
	data.LevelBands = loadModule(SHARED .. "LevelBands.luau", siblings({ Config = data.Config }))
	local containerTypes = loadModule(SHARED .. "ContainerTypes.luau")
	local function lootLayers(itemDb: any): any
		return loadModule(
			SHARED .. "LootLayers.luau",
			siblings({
				ItemDb = itemDb,
				LootTables = data.LootTables,
				MapList = data.MapList,
				ContainerTypes = containerTypes,
			})
		)
	end
	data.LootLayers = lootLayers(data.ItemDb)
	-- the server's RewardTaper: its pure rules only (forPlayer and regionBand are never called)
	local taperEnv = siblings({
		EnemyLevel = data.EnemyLevel,
		LevelBands = data.LevelBands,
		ManifestSchema = {},
	})
	taperEnv.game = {
		GetService = function()
			return {
				WaitForChild = function()
					return {
						WaitForChild = function(_, name: string)
							return name
						end,
					}
				end,
			}
		end,
	}
	data.RewardTaper = loadModule(GAME .. "/shared/src/server/RewardTaper.luau", taperEnv)
	-- Memoise the quest rotation per faction and day/week (pure; it only depends on the
	-- periods). Faction's own functions call it through the module table, so they use it too.
	local active = data.Faction.activeQuests
	local cache: { [string]: any } = {}
	data.Faction.activeQuests = function(f: any, now: number, itemDb: any, mapList: any): any
		-- the rotation counts are in the key: the contracts model swaps them (Sim.withContracts)
		local r = f.rotation or {}
		local key = `{f.id}:{r.daily or 0}:{r.weekly or 0}:{data.Faction.period("daily", now)}:{data.Faction.period(
			"weekly",
			now
		)}`
		local hit = cache[key]
		if not hit then
			hit = active(f, now, itemDb, mapList)
			cache[key] = hit
		end
		return hit
	end
	-- factions
	local factions = {}
	local names = fs.readDir(SHARED .. "Factions")
	table.sort(names)
	for _, name in names do
		if string.match(name, "%.luau$") then
			table.insert(factions, loadModule(SHARED .. "Factions/" .. name))
		end
	end
	table.sort(factions, function(a, b)
		return a.order < b.order
	end)
	data.factions = factions
	data.open = {}
	for _, f in factions do
		if f.status == "open" then
			table.insert(data.open, f)
		end
	end
	-- maps: count loot spots per table from the real Build
	data.maps = {}
	for _, entry in data.MapList do
		local dir = GAME .. "/places/maps/" .. entry.id
		local manifest = loadModule(dir .. "/src/map/Manifest.luau")
		local build = loadModule(dir .. "/src/map/Build.luau", buildEnv)
		local root = roblox.Instance.new("Folder")
		build(root, manifest)
		local tables = table.clone(data.LootTables)
		for n, t in manifest.lootTableOverrides or {} do
			tables[n] = t
		end
		local spots = {}
		local positions = {}
		for _, inst in root:GetDescendants() do
			if inst:HasTag("EX_LootSpawn") then
				local t = inst:GetAttribute("LootTable") or manifest.defaultLootTable or "common_room"
				table.insert(spots, t)
				local p = inst.CFrame.Position
				table.insert(positions, { x = p.X, y = p.Y, z = p.Z, lootTable = t })
			end
		end
		-- Lootable containers (t57u) wrap loot spots: a spot behind a container keeps its table
		-- unless the placement names its own, so containers add no loot spots of their own.
		local matched = data.ContainerRules.match(manifest.containers, positions)
		for i, placement in manifest.containers or {} do
			local s = matched[i]
			if s then
				spots[s] = data.ContainerRules.lootTableFor(placement, positions[s], manifest)
			end
		end
		-- OT-334 / OT-142 Part 3: a retired standalone map that is now a region (listed in
		-- legacyIds) stays its own raid destination in this model, with that region's loot
		-- spots, mobs and timer. Other later regions stay inside the parent map's spot pool,
		-- as Dust Creek already does with Rust Junction.
		local legacy: { [string]: boolean } = {}
		for _, id in entry.legacyIds or {} do
			legacy[id] = true
		end
		local splitRegions = nil
		if manifest.regions and entry.regions and #entry.regions > 1 then
			local chosen = {}
			for _, reg in manifest.regions do
				if reg.id == entry.id or legacy[reg.id] then
					table.insert(chosen, reg)
				end
			end
			if #chosen > 1 then
				splitRegions = chosen
			end
		end
		local regionSpots: { [string]: { string } }? = nil
		if splitRegions then
			regionSpots = {}
			for _, reg in splitRegions do
				regionSpots[reg.id] = {}
			end
			for i, t in spots do
				local best, bestD = splitRegions[1], math.huge
				for _, reg in manifest.regions do
					local dx = positions[i].x - reg.origin[1]
					local dz = positions[i].z - reg.origin[3]
					local dd = dx * dx + dz * dz
					if dd < bestD then
						best, bestD = reg, dd
					end
				end
				local bucket = regionSpots[best.id]
				if bucket == nil then
					-- a region that is not its own destination stays with the default region
					bucket = regionSpots[splitRegions[1].id]
				end
				table.insert(bucket, t)
			end
		end
		table.sort(spots)
		-- mobs: the manifest's pool when the mob files exist, else the design mix above
		local mobMix: { { mob: any, weight: number } } = {}
		for _, spawn in (manifest.mobs and manifest.mobs.spawns) or {} do
			local path = SHARED .. "Mobs/" .. spawn.mob .. ".luau"
			if fs.isFile(path) then
				local mob = loadModule(path)
				if mob.loot then
					table.insert(mobMix, { mob = mob, weight = spawn.weight })
				end
			end
		end
		local mobSource = "manifest"
		if #mobMix == 0 then
			mobMix, mobSource = DESIGN_MOBS[entry.id] or {}, "design"
		end
		if splitRegions and regionSpots then
			for _, reg in splitRegions do
				local rs = regionSpots[reg.id]
				table.sort(rs)
				local mm: { { mob: any, weight: number } } = {}
				for _, spawn in (reg.mobs and reg.mobs.spawns) or {} do
					local path = SHARED .. "Mobs/" .. spawn.mob .. ".luau"
					if fs.isFile(path) then
						local mob = loadModule(path)
						if mob.loot then
							table.insert(mm, { mob = mob, weight = spawn.weight })
						end
					end
				end
				if #mm == 0 then
					mm = mobMix
				end
				table.insert(data.maps, {
					id = reg.id,
					raidSeconds = reg.raidSeconds or manifest.raidSeconds,
					lootLevel = manifest.lootLevel,
					weaponValue = Sim.expectedWeaponValues(data, entry.id, manifest.lootLevel),
					genre = entry.genre, -- OT-331: the content genre of a raid on this map
					tables = tables,
					spots = rs,
					mobMix = mm,
					mobSource = mobSource,
					killers = reg.killers or manifest.killers or {},
				})
			end
		else
			table.insert(data.maps, {
				id = entry.id,
				raidSeconds = manifest.raidSeconds,
				lootLevel = manifest.lootLevel,
				weaponValue = Sim.expectedWeaponValues(data, entry.id, manifest.lootLevel),
				genre = entry.genre,
				tables = tables,
				spots = spots,
				mobMix = mobMix,
				mobSource = mobSource,
				killers = manifest.killers or {},
			})
		end
	end
	-- who buys what: the open faction with the best CP rate (ties: lowest order)
	data.buyer = {}
	for _, f in data.open do
		for _, id in f.sellItems or {} do
			local b = data.buyer[id]
			if not b or f.cpPerCoin > b.cpPerCoin then
				data.buyer[id] = f
			end
		end
	end
	-- OT-199 proposal: LootLayers with the general items an open faction buys for CP held at
	-- their tier-1 value like the genre layer (the game scales them; see Sim.withTiers). Only
	-- the layer changes: the view gives those items no genres, so layerOf calls them "off".
	data.factionGeneral = {}
	for id in data.buyer do
		local item = data.ItemDb.get(id)
		if item and (table.find(item.genres or {}, "all") or item.category == "component") then
			data.factionGeneral[id] = true
		end
	end
	local heldDb = table.clone(data.ItemDb)
	heldDb.get = function(id: string): any
		local item = data.ItemDb.get(id)
		if item and data.factionGeneral[id] then
			item = table.clone(item)
			item.genres = {}
			item.category = "faction_general"
		end
		return item
	end
	data.LootLayersHeld = lootLayers(heldDb)
	return data
end

-- PRNG (Park-Miller, like the tests) -------------------------------------------------------
function rng(seed: number): () -> number
	local state = seed % 2147483647
	if state <= 0 then
		state += 2147483646
	end
	return function()
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
end

-- One player -------------------------------------------------------------------------------
local T0 = 20400 * 86400 -- a fixed Monday-aligned start (no clock)

local function newTotals(): any
	return {
		raids = 0,
		extracted = 0,
		minutes = 0,
		lootValueExtracted = 0, -- trader value of what came home
		lootValueLost = 0, -- trader value carried by players who died (a sink)
		mobValueExtracted = 0, -- trader value of mob drops that came home (included in lootValueExtracted)
		mobKills = 0,
		coinsTrader = 0, -- selling to the hub trader
		coinsFaction = 0, -- selling genre items to a faction
		coinsQuests = 0,
		cpSelling = 0,
		cpQuests = 0,
		questClaims = {}, -- claimed quests by "<faction>:<rotation>" (prices the contracts model)
		coinsContracts = 0, -- OT-137 contracts model only (Sim.withContracts)
		cpContracts = 0,
		coinsKit = 0, -- hub shop purchases before raids
		coinsBackpack = 0, -- backpack upgrades
		storeSpend = {}, -- coins by General Store section
		questItemsValue = 0, -- trader value of items handed in to deliver quests
		weaponCoins = 0, -- coins from selling found weapons (instance prices unless catalog)
		weaponExtraCoins = 0, -- the part of weaponCoins above the catalog value
		knockouts = 0,
		knockoutCoins = 0,
		salvagedItems = 0, -- OT-177 salvage model only (Sim.withSalvage): items broken down
		salvageValue = 0, -- their trader value (the coins given up)
		componentsMade = 0, -- components the bench gave for them (kept for bases, not sold)
		knockoutCp = 0,
		finishLootValue = 0,
		coinsMatrix = 0, -- OT-331 class genre runs only (Sim.withClassGenre): Credits the matrix adds (or takes)
		cpMatrix = 0, -- the same for CP
		matrix = {}, -- per content genre: raw and multiplied Credits, CP and XP (class genre runs only)
	}
end

-- Expected solo top-damager value from the OT-059 final-loot tables: 75% epic and 25%
-- legendary, averaged across the three maps (horror and Dust Creek are both about 637).
local FINAL_LOOT_VALUE = 637

-- Boss loot by tier (D105, docs/bosses.md section 5): design, not in the game yet. The game
-- still grants the D31 final loot above; Sim.withBossTiers swaps in the D105 shares so the
-- report shows what they would do to income and faction pace before they are built (OT-226).
-- Tiers of the killers on the live maps (bosses.md section 2). A manifest killer missing here
-- fails the OT-226 spec, so a new boss gets a tier before it changes the economy.
Sim.BossTiers = table.freeze({
	killer_doll = "elite",
	carnival_clown = "elite",
	butcher = "elite",
	phantom_bride = "elite",
	shade = "elite",
	masked_slasher = "region_boss",
	trapper = "region_boss",
	thornmother = "region_boss", -- OT-227: Forest Cabin's region boss (D116)
})
-- D105 shares: an elite makes 1 roll with a 15 % rare (nothing from the boss table
-- otherwise); a boss drops a rare, upgraded to an epic 20 % of the time; a quest boss drops
-- an epic; a region boss drops an epic plus a 10 % roll for the genre legendary.
Sim.D105 = table.freeze({ EliteRare = 0.15, BossEpic = 0.20, RegionLegendary = 0.10 })
Sim.TierOrder = table.freeze({ "elite", "boss", "quest_boss", "region_boss" })

local function averageValue(itemDb: any, ids: { string }?): number?
	if not ids or #ids == 0 then
		return nil
	end
	local total = 0
	for _, id in ids do
		total += itemDb.get(id).value
	end
	return total / #ids
end

-- The map's boss table (LootTables killer_<map>; `lesser` holds its rares).
local function bossTable(data: any, mapId: string): any
	return data.LootTables[if mapId == "dust_creek" then "killer_dust_creek" else `killer_{mapId}`]
end

-- Expected final-loot value per tier on a map under D105, from the averages of the map's boss
-- table (each item equally likely, as KillerKnockout's pick). No legendary: the epic stands in.
function Sim.bossTierValues(data: any, mapId: string): { [string]: number }
	local t = bossTable(data, mapId)
	local rare = averageValue(data.ItemDb, t.lesser) or 0
	local epic = averageValue(data.ItemDb, t.epic) or rare
	local legendary = averageValue(data.ItemDb, t.legendary) or epic
	local d = Sim.D105
	return {
		elite = d.EliteRare * rare,
		boss = (1 - d.BossEpic) * rare + d.BossEpic * epic,
		quest_boss = epic,
		region_boss = epic + d.RegionLegendary * legendary,
	}
end

-- The live D31 grant for the solo top damager (KillerKnockout.rollFinalLoot): an epic, or a
-- legendary with Config.Knockout.LegendaryChanceTop. FINAL_LOOT_VALUE is its three-map average.
function Sim.d31FinishValue(data: any, mapId: string): number
	local t = bossTable(data, mapId)
	local epic = averageValue(data.ItemDb, t.epic) or 0
	local legendary = averageValue(data.ItemDb, t.legendary) or epic
	local top = data.Config.Knockout.LegendaryChanceTop
	return (1 - top) * epic + top * legendary
end

-- Expected D105 value of one finish on a map: every killer in its manifest is equally likely
-- to be the one finished (an assumption: elites fall faster, region bosses are rarer).
function Sim.bossFinishValue(data: any, map: any): number
	local values = Sim.bossTierValues(data, map.id)
	local total, n = 0, 0
	for _, k in map.killers do
		local tier = assert(Sim.BossTiers[k.archetype], `no D105 tier for killer {k.archetype}`)
		local count = k.count or 1
		total += values[tier] * count
		n += count
	end
	return if n > 0 then total / n else 0
end
local KNOCKOUT_COINS = 24
local KNOCKOUT_CP = 4
local FOCUS_MIN_RAIDS = 25
local FOCUS_MAX_DAYS = 15

-- Genre matrix (OT-331, classes.md section 5, D41, D59, D145) ----------------------------------
-- What the matrix multiplies, by income source (owner, Dec 16): Credits and XP from a genre's
-- contracts and from raids on that genre's maps, and faction contribution. Faction quests are
-- counted as that faction's contracts (an assumption: the sim's quest rotation stands in for
-- the contract board). Trader prices (and the coins a faction pays for an item) are never
-- multiplied, nor is final loot (an item worth its trader value), nor Fusion CP (not modelled).
Sim.MatrixSources = table.freeze({
	raid_coins = true, -- knockout Credits from a raid on that genre's map
	raid_xp = true, -- XP from a raid on that genre's map (the extracted value, Stash.extract)
	knockout_cp = true, -- knockout CP from a raid on that genre's map
	contract = true, -- Credits and CP from that genre's contracts, as paid inside the day caps
	quest = true, -- Credits and CP from that genre faction's quests
	sell_cp = true, -- CP for selling genre items to that genre's faction
	trader = false, -- trader and faction coin prices: never
	finish_loot = false, -- final loot: an item, sold at its trader value
	fusion = false, -- Fusion CP: never
})

-- The factor for one source: the matrix value of the class genre against the content genre
-- (GenreMatrix.multiplier, which gives the D145 Rust Lands values), or 1 for a source the
-- matrix does not touch and for the default Rifter (`none`).
function Sim.matrixFactor(GenreMatrix: any, classGenre: string?, source: string, contentGenre: string?): number
	if Sim.MatrixSources[source] ~= true or classGenre == nil or classGenre == "none" then
		return 1
	end
	return GenreMatrix.multiplier(classGenre, contentGenre)
end

-- One amount after the matrix: the cap applies first (owner, Dec 13), then the multiplier,
-- kept to whole numbers as the game pays them. `min(raw, 120) x 1.10` is 132, x 0.60 is 72.
function Sim.matrixAmount(raw: number, cap: number?, factor: number): number
	local capped = math.min(raw, cap or math.huge)
	if factor == 1 then
		return capped -- a factor of 1 changes nothing, not even the rounding
	end
	return math.floor(capped * factor + 1e-9)
end

local function matrixRow(totals: any, genre: string?): any
	local key = genre or "none"
	local row = totals.matrix[key]
	if not row then
		row = { creditsBefore = 0, creditsAfter = 0, cpBefore = 0, cpAfter = 0, xpBefore = 0, xpAfter = 0 }
		totals.matrix[key] = row
	end
	return row
end

-- Pays the matrix's share of Credits and CP the game rules just paid (`coins`, `cp`, already
-- inside every cap): the difference goes to the profile and, for CP, to the faction's standing
-- (it can be negative for a weak pairing, which Faction.addCp refuses, so it is applied here).
-- Records the raw and multiplied amounts by content genre. Nothing happens outside a class
-- genre run.
local function matrixPay(
	data: any,
	profile: any,
	totals: any,
	source: string,
	genre: string?,
	coins: number,
	cp: number,
	factionId: string?
)
	local class = data.classGenre
	if class == nil then
		return
	end
	local factor = Sim.matrixFactor(data.GenreMatrix, class, source, genre)
	local coinsAfter = Sim.matrixAmount(coins, nil, factor)
	local cpAfter = Sim.matrixAmount(cp, nil, factor)
	local row = matrixRow(totals, genre)
	row.creditsBefore += coins
	row.creditsAfter += coinsAfter
	row.cpBefore += cp
	row.cpAfter += cpAfter
	profile.coins += coinsAfter - coins
	totals.coinsMatrix += coinsAfter - coins
	totals.cpMatrix += cpAfter - cp
	if factionId and cpAfter ~= cp then
		local s = data.Faction.standing(profile, factionId)
		s.cp += cpAfter - cp
		s.cpTotal += cpAfter - cp
	end
end

-- XP from an extraction (the extracted value, as Stash.extract): recorded only, the sim keeps
-- no level.
local function matrixXp(data: any, totals: any, genre: string?, xp: number)
	local class = data.classGenre
	if class == nil then
		return
	end
	local row = matrixRow(totals, genre)
	row.xpBefore += xp
	row.xpAfter += Sim.matrixAmount(xp, nil, Sim.matrixFactor(data.GenreMatrix, class, "raid_xp", genre))
end

-- Contracts (OT-137, docs/quests.md section 4) -----------------------------------------------
-- The launch swap: every open faction's quest rotation gives up Config.Quests.Offers slots
-- (Quests.swappedRotation, daily 3 -> 2 and weekly 2 -> 1) and offers that many contracts
-- instead. Contracts are priced so they replace income, never add to it (Sim.contractPrices):
--   coins: what the replaced slot paid in the baseline (its average reward times the share of
--     those slots players claimed);
--   CP: what taking the slots away cost each faction per day in the `removed` run (the swap
--     with no contracts; a delivery quest's net CP is less than its reward, since the items
--     it takes would have been sold for CP), so a faction's contracts give back at most that
--     even when every one of them is claimed, all of it on the daily contract (a weekly CP
--     lump on day one reaches tiers early even when the week's total is lower);
-- both within the per-contract limits Quests.validate enforces. A contract is finished by
-- the first extraction after it is accepted (an upper bound: real eliminate and capture
-- targets take more). Accept, commit, the caps and the claim run through the real Quests
-- rules. Opt in: the default runs are the baseline.
function Sim.contractPrices(
	data: any,
	base: any,
	removed: any
): { [string]: { coins: number, cp: number, rate: number } }
	local Config = data.Config
	local claims: { [string]: number } = {}
	for _, a in base.archetypes do
		for slot, n in a.totals.questClaims do
			claims[slot] = (claims[slot] or 0) + n
		end
	end
	local players = base.players * #base.archetypes
	local out = {}
	for _, avg in Sim.questAverages(data) do
		local f
		for _, o in data.open do
			if o.id == avg.faction then
				f = o
			end
		end
		-- CP per week the swap took from this faction (the smallest across archetypes)
		local cpWeek = math.huge
		for i, a in base.archetypes do
			local drop = (a.cpPerDayByFaction[f.id] or 0) - (removed.archetypes[i].cpPerDayByFaction[f.id] or 0)
			cpWeek = math.min(cpWeek, math.max(0, drop) * 7)
		end
		for _, tier in { "daily", "weekly" } do
			local periods = if tier == "daily" then base.days else base.days / 7
			local slots = (f.rotation and f.rotation[tier] or 0) * players * periods
			local claimed = claims[`{avg.faction}:{tier}`] or 0
			-- OT-514: the Union's one shared rotation, claimed on either record
			if data.Merge.isMergedId(f.id) then
				slots = data.Faction.ashfallCount(f, tier) * players * periods
				claimed = 0
				for _, id in data.Merge.Ids do
					claimed += claims[`{id}:{tier}`] or 0
				end
			end
			local rate = math.min(1, claimed / math.max(1, slots))
			-- the CP goes on the seven dailies: a weekly lump paid on day one reaches tiers
			-- early even when the week's total is lower (the weekly contract pays coins)
			local cp = if tier == "daily" then cpWeek / 7 else 0
			out[`{avg.faction}:{tier}`] = {
				coins = math.min(Config.Quests.MaxRewardCoins, math.floor(avg[tier .. "Coins"] * rate)),
				cp = math.min(Config.Quests.MaxRewardCp, math.floor(cp)),
				rate = rate,
			}
		end
	end
	return out
end

-- OT-514 (D132, D347, spec 07 section 11): the Ashfall Union's two records are one faction.
-- Its ranks, CP per day and contracts are reported once, under the first record's id
-- (RustLandsMerge.Ids[1]); every other faction is its own unit.
function Sim.unitId(data: any, id: string): string
	return if data.Merge.isMergedId(id) then data.Merge.Ids[1] else id
end

-- A faction's standing for ranks and shop checks: the combined Union ledger for the Ashfall
-- records (as Faction.buy and the hub do, RustLandsMerge.combinedStanding), else its own.
function Sim.unitStanding(data: any, profile: any, f: any): (number, number, number)
	if data.Merge.isMergedId(f.id) then
		local merged = data.Merge.combinedStanding(profile.factions)
		return merged.cp, merged.cpTotal, merged.tier
	end
	local s = profile.factions[f.id] or { cp = 0, cpTotal = 0 }
	return s.cp, s.cpTotal, data.Faction.tierOf(f, s.cpTotal)
end

-- The swapped rotation; with `prices` (Sim.contractPrices) also the contracts.
function Sim.withContracts(data: any, prices: { [string]: any }?): any
	local Quests, Config = data.Quests, data.Config
	local out = table.clone(data)
	local swapped: { [string]: any } = {}
	out.factions = {}
	for _, f in data.factions do
		local copy = f
		if f.status == "open" then
			copy = table.clone(f)
			copy.rotation = Quests.swappedRotation(f, Config)
		end
		swapped[f.id] = copy
		table.insert(out.factions, copy)
	end
	out.open = {}
	for _, f in data.open do
		table.insert(out.open, swapped[f.id])
	end
	out.buyer = {}
	for id, f in data.buyer do
		out.buyer[id] = swapped[f.id]
	end
	local everyMap = {}
	for _, m in data.MapList do
		table.insert(everyMap, m.id)
	end
	out.contracts = if prices then {} else nil
	out.contractById = {}
	out.factionById = swapped
	for _, f in (if prices then data.open else {}) :: { any } do
		-- OT-514: the Union's contracts are offered once, on its first record
		if Sim.unitId(data, f.id) ~= f.id then
			continue
		end
		for _, tier in { "daily", "weekly" } do
			local price = (prices :: any)[`{f.id}:{tier}`]
			local c = {
				id = `{f.id}_{tier}_contract`,
				faction = f.id,
				tier = tier,
				rank = 1,
				target = { kind = "eliminate", count = 1 },
				scope = { maps = everyMap }, -- every map counts (an upper bound)
				reward = { coins = price.coins, cp = price.cp },
			}
			table.insert(out.contracts, c)
			out.contractById[c.id] = c
		end
	end
	return out
end

-- One hub visit: commit the raid (mapId nil when the player did not extract), claim what is
-- ready inside the caps, then accept the most valuable current offers up to the open limit.
function Sim.contractStep(data: any, profile: any, now: number, mapId: string?, totals: any)
	local Quests, Config, Faction = data.Quests, data.Config, data.Faction
	local block = Quests.block(profile)
	Quests.prune(block, now)
	local function contractOf(key: string): any
		local id = Quests.parseKey(key)
		return if id then data.contractById[id] else nil
	end
	if mapId then
		local progress, byKey = {}, {}
		for key, e in block.active do
			local c = contractOf(key)
			if c and e.state == "active" then
				progress[key] = c.target.count
				byKey[key] = c
			end
		end
		Quests.commitRaid(block, progress, byKey, mapId, data.MapList)
	end
	local ready = {}
	for key, e in block.active do
		if e.state == "ready" then
			table.insert(ready, key)
		end
	end
	table.sort(ready)
	for _, key in ready do
		local ok, _, paid = Quests.claim(profile, key, contractOf(key), now, Config, data.ItemDb, Config.StashItemCap)
		if ok then
			totals.coinsContracts += paid.coins
			totals.cpContracts += paid.cp
			local c = contractOf(key)
			local f = data.factionById[c.faction]
			matrixPay(data, profile, totals, "contract", f and f.genre, paid.coins, paid.cp, c.faction)
		end
	end
	local offers = {}
	for _, f in data.open do
		for _, o in Quests.offers(data.contracts, f.id, now, Config.Quests.Offers) do
			if o.current then
				table.insert(offers, o)
			end
		end
	end
	table.sort(offers, function(a: any, b: any): boolean
		local va = a.contract.reward.coins + a.contract.reward.cp
		local vb = b.contract.reward.coins + b.contract.reward.cp
		return if va == vb then a.key < b.key else va > vb
	end)
	for _, o in offers do
		local f = data.factionById[o.contract.faction]
		local _, _, tier = Sim.unitStanding(data, profile, f)
		Quests.accept(block, o, now, Config, tier)
	end
end

local function playPlayer(
	data: any,
	arche: any,
	days: number,
	random: () -> number,
	totals: any,
	track: any,
	mobRandom: (() -> number)?,
	catalogWeapons: boolean?
)
	local Config, ItemDb, Inventory, Faction, Weighted =
		data.Config, data.ItemDb, data.Inventory, data.Faction, data.Weighted
	local profile: any = { coins = Config.StartingCoins, stash = {}, factions = {}, backpackLevel = 1 }
	local focus = track.focus
	assert(not (focus and data.classGenre), "the genre matrix model (OT-331) is not run with focused players")
	if focus then
		profile = data.FocusStash.defaultProfile(Config)
		profile.stash = {} -- same start as the pooled simulation
	end
	local noFaction = {}
	-- coins above the catalog value that the weapons of each id in the stash will sell for
	local weaponExtra: { [string]: number } = {}
	local cap = Config.StashItemCap
	local shopById = {}
	for _, o in data.Shop do
		shopById[o.id] = o
	end
	local backpack = shopById.backpack_upgrade
	local tiers = data.tierModel -- OT-199 (nil: today's tier 1 maps)
	local extractChance = arche.extract - (if tiers then tiers.extractDrop else 0)
	for day = 0, days - 1 do
		local minutesLeft = ASSUMPTIONS.MINUTES_PER_DAY
		local now = T0 + day * 86400 + 18 * 3600 -- an evening session
		while true do
			local map = data.maps[1 + math.floor(random() * #data.maps)]
			local raidMinutes = arche.raidMinutes or map.raidSeconds / 60
			if minutesLeft < raidMinutes + ASSUMPTIONS.HUB_MINUTES then
				break
			end
			minutesLeft -= raidMinutes + ASSUMPTIONS.HUB_MINUTES
			totals.minutes += raidMinutes + ASSUMPTIONS.HUB_MINUTES
			now += math.floor((raidMinutes + ASSUMPTIONS.HUB_MINUTES) * 60)
			local target = if focus and focus.remaining > 0 then focus.order[focus.index] else nil
			local route = if target then focus.byFaction[target.id] else nil
			local sample = if target then focus.samples[target.id] else nil
			if target and not sample then
				sample = { firstDay = day + 1, raids = 0, cp = 0, purchases = {} }
				focus.samples[target.id] = sample
			end
			local questFactions = if route then route.quests elseif focus then noFaction else data.open
			local cpBeforeRaid = if target then Faction.standing(profile, target.id).cpTotal else 0
			if data.contracts and not focus then
				Sim.contractStep(data, profile, now, nil, totals) -- accept at the board before the raid
			end
			-- kit
			for _, offerId in arche.kit do
				local o = shopById[offerId]
				if o and profile.coins >= o.price then
					profile.coins -= o.price
					totals.coinsKit += o.price
					totals.storeSpend[o.section] = (totals.storeSpend[o.section] or 0) + o.price
				end
			end
			-- raid: search spots, keep what fits
			totals.raids += 1
			if sample then
				sample.raids += 1
			end
			local inv = Inventory.new(data.Stash.capacity(profile.backpackLevel, Config))
			local maxW = inv.capacity.maxWeight * arche.fillLimit
			for _ = 1, arche.spots do
				if Inventory.weight(inv, ItemDb) >= maxW then
					break
				end
				local t = map.spots[1 + math.floor(random() * #map.spots)]
				for _, r in Weighted.roll(map.tables[t], random) do
					Inventory.add(inv, ItemDb, r.item, r.count)
				end
			end
			-- mob kills (OT-050): the real MobCredit rules with this raid's book; what fits the bag
			local mobValue = 0
			if mobRandom and #map.mobMix > 0 then
				local book = data.MobCredit.newBook()
				local totalWeight = 0
				for _, m in map.mobMix do
					totalWeight += m.weight
				end
				for k = 1, arche.mobKills do
					local pick = mobRandom() * totalWeight
					local mob = map.mobMix[#map.mobMix].mob
					for _, m in map.mobMix do
						pick -= m.weight
						if pick < 0 then
							mob = m.mob
							break
						end
					end
					totals.mobKills += 1
					if tiers then
						-- the mob's level in the tier's band (seeded by the raid, so no draw moves)
						local level = data.EnemyLevel.roll(`{arche.id}:{totals.raids}`, tiers.band, nil, "mob", k)
						mob = Sim.tierMob(data, tiers, mob, data.EnemyLevel.lootTier(level))
					end
					local outcome = data.MobCredit.resolveKill(
						book,
						mob,
						ASSUMPTIONS.MOB_AGE_SECONDS,
						ItemDb,
						mobRandom,
						Config.Mobs
					)
					for _, d in outcome.drops do
						local added = Inventory.add(inv, ItemDb, d.item, d.count)
						mobValue += added * ItemDb.get(d.item).value
					end
				end
			end
			-- found weapons are worth their expected instance value on this map
			local extraById: { [string]: number } = {}
			local carriedExtra = 0
			if not catalogWeapons then
				for id, n in inv.items do
					local v = map.weaponValue[id]
					if v then
						extraById[id] = n * (v - ItemDb.get(id).value)
						carriedExtra += extraById[id]
					end
				end
			end
			local carriedValue = Inventory.value(inv.items, ItemDb) + carriedExtra
			local finish = random() < arche.driveOff
			local knockouts = if finish
				then 3
				else if random() < arche.knockout then 1 + math.floor(random() * 3) else 0
			totals.knockouts += knockouts
			local extractedMap: string? = nil
			if random() >= extractChance then
				totals.lootValueLost += carriedValue
			else
				totals.extracted += 1
				extractedMap = map.id
				local pendingCoins = knockouts * KNOCKOUT_COINS
				local pendingCp = knockouts * KNOCKOUT_CP
				local finishLoot = if finish
					then (if data.finishValue then data.finishValue[map.id] else FINAL_LOOT_VALUE)
					else 0
				if tiers and tiers.taper < 1 then
					-- the taper keeps finish loot with chance t (RewardTaper.keep); the sim takes its
					-- expected value so no draw moves
					finishLoot *= tiers.taper
				end
				totals.knockoutCoins += pendingCoins
				totals.knockoutCp += pendingCp
				totals.finishLootValue += finishLoot
				totals.lootValueExtracted += carriedValue + finishLoot
				profile.coins += pendingCoins + finishLoot
				totals.coinsTrader += pendingCoins + finishLoot
				totals.mobValueExtracted += mobValue
				-- OT-331 (class genre runs only): the matrix on this raid's knockouts and XP
				matrixPay(data, profile, totals, "raid_coins", map.genre, pendingCoins, 0)
				matrixPay(data, profile, totals, "knockout_cp", map.genre, 0, pendingCp)
				matrixXp(data, totals, map.genre, carriedValue)
				for id, n in inv.items do
					profile.stash[id] = math.min(cap, (profile.stash[id] or 0) + n)
				end
				for id, extra in extraById do
					weaponExtra[id] = (weaponExtra[id] or 0) + extra
				end
				if target and target.id == (if map.id == "dust_creek" then "western" else "horror") then
					Faction.addCp(Faction.standing(profile, target.id), pendingCp)
				end
				local driveOffs = if finish then 1 else 0
				Faction.recordRaid(
					profile,
					if focus then questFactions else data.factions,
					{ mapId = map.id, result = "extracted", carried = inv.items, driveOffs = driveOffs },
					now,
					ItemDb,
					data.MapList
				)
			end
			-- hub: claim every finished quest (deliveries take stash items first)
			local weaponsBefore: { [string]: number } = {}
			for id in weaponExtra do
				weaponsBefore[id] = profile.stash[id] or 0
			end
			local keepForDelivery: { [string]: number } = {}
			for _, f in questFactions do
				local standing = Faction.standing(profile, f.id)
				for _, a in Faction.activeQuests(f, now, ItemDb, data.MapList) do
					local q = a.quest
					local entry = standing.quests[a.key]
					local claimed = false
					-- Most claims are already made or still incomplete. Skip their
					-- repeated inventory valuations and claim lookups, not the real claim.
					if not (entry and entry.claimed) and Faction.progressOf(profile, f, a) >= q.count then
						local before = profile.coins
						local cpBefore = standing.cpTotal
						local stashValue = Inventory.value(profile.stash, ItemDb)
						claimed = Faction.claim(profile, f, a.key, now, ItemDb, data.MapList, cap)
						if claimed then
							local slot = `{f.id}:{q.rotation}`
							totals.questClaims[slot] = (totals.questClaims[slot] or 0) + 1
							totals.coinsQuests += profile.coins - before
							totals.cpQuests += standing.cpTotal - cpBefore
							local handedIn = stashValue - Inventory.value(profile.stash, ItemDb)
							if handedIn > 0 then
								totals.questItemsValue += handedIn
							end
							matrixPay(
								data,
								profile,
								totals,
								"quest",
								f.genre,
								profile.coins - before,
								standing.cpTotal - cpBefore,
								f.id
							)
						end
					end
					if not claimed and a.current and q.kind == "deliver_items" then
						for _, id in q.items do
							keepForDelivery[id] = math.max(keepForDelivery[id] or 0, q.count)
						end
					end
				end
			end
			-- a weapon handed in to a quest takes its share of the extra with it
			for id, before in weaponsBefore do
				local now_ = profile.stash[id] or 0
				if now_ < before then
					weaponExtra[id] = if now_ > 0 then weaponExtra[id] * now_ / before else nil
				end
			end
			if data.contracts and not focus then
				Sim.contractStep(data, profile, now, extractedMap, totals)
			end
			-- sell everything else: genre items to the best faction, the rest to the trader
			local ids = {}
			for id in profile.stash do
				table.insert(ids, id)
			end
			table.sort(ids)
			for _, id in ids do
				local n = (profile.stash[id] or 0) - (keepForDelivery[id] or 0)
				if n > 0 then
					local f = if route then route.buyer[id] elseif focus then nil else data.buyer[id]
					local extra = 0
					if weaponExtra[id] then
						local have = profile.stash[id]
						extra = math.round(weaponExtra[id] * n / have)
						weaponExtra[id] = if n >= have then nil else weaponExtra[id] * (have - n) / have
					end
					if data.Weapons[id] then
						totals.weaponCoins += ItemDb.get(id).value * n + extra
						totals.weaponExtraCoins += extra
					end
					if f and extra > 0 then
						error(`faction {f.id} buys weapon {id}: price it as an instance in the sim`)
					end
					profile.coins += extra
					totals.coinsTrader += extra
					if f then
						local coins, cp = Faction.sell(profile, f, id, n, ItemDb)
						totals.coinsFaction += coins
						totals.cpSelling += cp
						matrixPay(data, profile, totals, "sell_cp", f.genre, 0, cp, f.id)
					else
						-- OT-177 salvage model: a share of what would go to the trader is broken
						-- into components instead (kept for building; never sold)
						local share = data.salvageShare
						if share and not data.Weapons[id] and data.Salvage.canSalvage(id) then
							local gives, per = data.Salvage.yield(id)
							local k = math.floor(n * share / per) * per
							if gives and k > 0 then
								profile.stash[id] -= k
								n -= k
								totals.salvagedItems += k
								totals.salvageValue += ItemDb.get(id).value * k
								for _, c in gives do
									totals.componentsMade += c * k / per
								end
							end
						end
						local value = ItemDb.get(id).value * n
						profile.stash[id] -= n
						if profile.stash[id] <= 0 then
							profile.stash[id] = nil
						end
						profile.coins += value
						totals.coinsTrader += value
					end
				end
			end
			-- backpack upgrade as soon as affordable
			if backpack and profile.backpackLevel < Config.Backpack.MaxLevel then
				local price = backpack.price + (backpack.priceStep or 0) * (profile.backpackLevel - 1)
				if profile.coins >= price then
					profile.coins -= price
					totals.coinsBackpack += price
					totals.storeSpend[backpack.section] = (totals.storeSpend[backpack.section] or 0) + price
					profile.backpackLevel += 1
				end
			end
			if target and sample then
				local standing = Faction.standing(profile, target.id)
				sample.cp += standing.cpTotal - cpBeforeRaid
				for i = #sample.purchases + 1, #route.offers do
					local offer = route.offers[i]
					if Faction.tierOf(target, standing.cpTotal) < offer.tier or standing.cp < offer.cpPrice then
						break
					end
					local bought, reason = Faction.buy(profile, target, offer.id, 1, ItemDb, cap, data.FocusStash)
					assert(bought, offer.id .. ": " .. tostring(reason))
					sample.purchases[i] = { day = day + 2 - sample.firstDay, raid = sample.raids }
				end
				if #sample.purchases == #route.offers then
					focus.remaining -= 1
					focus.index = focus.index % #focus.order + 1
				end
			end
		end
		if focus then
			continue
		end
		-- end of day: milestones (first day reached)
		for _, f in data.open do
			-- OT-514: the Union's ranks and shop checks use its combined ledger, one rank row
			local cpNow, _, tier = Sim.unitStanding(data, profile, f)
			for t = 1, tier do
				local key = `{Sim.unitId(data, f.id)}#{t}`
				if track.tier[key] == nil then
					track.tier[key] = day + 1
				end
			end
			for _, o in f.shop do
				local key = `{f.id}:{o.id}`
				if
					track.offer[key] == nil
					and tier >= o.tier
					and profile.coins >= Sim.offerPrice(data, o, catalogWeapons)
					and cpNow >= (o.cpPrice or 0)
				then
					track.offer[key] = day + 1
				end
			end
		end
	end
	return profile
end

-- Population -------------------------------------------------------------------------------
local function median(list: { number }): number?
	if #list == 0 then
		return nil
	end
	table.sort(list)
	return list[math.floor((#list + 1) / 2)]
end

local function mean(list: { number }): number?
	if #list == 0 then
		return nil
	end
	local total = 0
	for _, v in list do
		total += v
	end
	return total / #list
end

-- `withMobs` adds the per-raid mob kills (own random stream; every other draw is unchanged) of each archetype (off by default: the tables in
-- docs/economy.md sections 3-5 are the no-mob baseline).
-- `catalogWeapons` prices found and shop weapons at their catalog value and offer price, as
-- before weapon instances (D33); the default prices them as instances.
function Sim.run(data: any, players: number, days: number, withMobs: boolean?, catalogWeapons: boolean?): any
	local report: any = {
		players = players,
		days = days,
		mobs = withMobs == true,
		catalogWeapons = catalogWeapons == true,
		archetypes = {},
	}
	for ai, arche in ASSUMPTIONS.archetypes do
		local totals = newTotals()
		local tierDays: { [string]: { number } } = {}
		local offerDays: { [string]: { number } } = {}
		local reachedTier: { [string]: number } = {}
		local reachedOffer: { [string]: number } = {}
		local realmSpend = 0
		local finalCoins = 0
		local cpByFaction: { [string]: number } = {}
		for p = 1, players do
			local random = rng(ASSUMPTIONS.SEED + ai * 1000003 + p * 7919)
			local track: { tier: { [string]: number }, offer: { [string]: number } } = { tier = {}, offer = {} }
			-- mobs draw from their own stream, so the raid, loot and death draws are identical with
			-- and without them and the comparison shows only the effect of the mob loot
			local mobRandom = if withMobs then rng(ASSUMPTIONS.SEED + ai * 1000003 + p * 7919 + 424243) else nil
			local profile = playPlayer(data, arche, days, random, totals, track, mobRandom, catalogWeapons)
			-- End-of-run scenario, assuming materials on hand. Leave baseline income and purchases intact.
			local balance = profile.coins
			for _, upgrade in data.BaseRules.Upgrades do
				if balance < upgrade.coins then
					continue
				end
				balance -= upgrade.coins
				realmSpend += upgrade.coins
			end
			finalCoins += profile.coins
			for id, s in profile.factions do
				local unit = Sim.unitId(data, id) -- OT-514: the Union's two records add up
				cpByFaction[unit] = (cpByFaction[unit] or 0) + s.cpTotal
			end
			for key, d in track.tier do
				tierDays[key] = tierDays[key] or {}
				table.insert(tierDays[key], d)
				reachedTier[key] = (reachedTier[key] or 0) + 1
			end
			for key, d in track.offer do
				offerDays[key] = offerDays[key] or {}
				table.insert(offerDays[key], d)
				reachedOffer[key] = (reachedOffer[key] or 0) + 1
			end
		end
		local n = players
		local hours = totals.minutes / 60
		local coinsIn = totals.coinsTrader
			+ totals.coinsFaction
			+ totals.coinsQuests
			+ totals.coinsContracts
			+ totals.coinsMatrix
		local cpIn = totals.cpSelling + totals.cpQuests + totals.knockoutCp + totals.cpContracts + totals.cpMatrix
		local coinsOut = totals.coinsKit + totals.coinsBackpack
		local a: any = {
			id = arche.id,
			text = arche.text,
			totals = totals,
			raidsPerDay = totals.raids / n / days,
			extractRate = totals.extracted / math.max(1, totals.raids),
			mobShare = totals.mobValueExtracted / math.max(1, totals.lootValueExtracted - totals.mobValueExtracted),
			mobValuePerRaid = totals.mobValueExtracted / math.max(1, totals.raids),
			coinsPerRaid = coinsIn / math.max(1, totals.raids),
			weaponShare = totals.weaponCoins / math.max(1, coinsIn),
			weaponExtraShare = totals.weaponExtraCoins / math.max(1, coinsIn),
			knockoutsPerRaid = totals.knockouts / math.max(1, totals.raids),
			knockoutCoinShare = totals.knockoutCoins / math.max(1, coinsIn),
			finishLootPerRaid = totals.finishLootValue / math.max(1, totals.raids),
			coinsPerHour = coinsIn / math.max(1e-9, hours),
			coinsPerDay = coinsIn / n / days,
			cpPerRaid = cpIn / math.max(1, totals.raids),
			cpPerHour = cpIn / math.max(1e-9, hours),
			cpPerDay = cpIn / n / days,
			coinsIn = coinsIn / n,
			cpIn = cpIn / n,
			coinsOut = coinsOut / n,
			finalCoins = finalCoins / n,
			realmSpend = realmSpend / n,
			realmShare = realmSpend / math.max(1, coinsIn),
			cpPerDayByFaction = {},
			tiers = {},
			offers = {},
		}
		for id, total in cpByFaction do
			a.cpPerDayByFaction[id] = total / n / days
		end
		-- median day to reach each tier / afford each offer, among players who did (the
		-- share that did is reported next to it); nil = nobody in DAYS days
		for _, f in data.open do
			-- OT-514: one rank row per Union rank, under its first record
			for t, tierInfo in if Sim.unitId(data, f.id) == f.id then f.tiers else {} do
				local key = `{f.id}#{t}`
				table.insert(a.tiers, {
					faction = f.id,
					tier = t,
					name = tierInfo.name,
					cp = tierInfo.cp,
					day = median(tierDays[key] or {}),
					mean = mean(tierDays[key] or {}), -- OT-199: a finer pace measure than the median
					share = (reachedTier[key] or 0) / n,
				})
			end
			for _, o in f.shop do
				local key = `{f.id}:{o.id}`
				table.insert(a.offers, {
					faction = f.id,
					offer = o.id,
					tier = o.tier,
					price = (Sim.offerPrice(data, o, catalogWeapons)),
					cpPrice = o.cpPrice or 0,
					day = median(offerDays[key] or {}),
					share = (reachedOffer[key] or 0) / n,
				})
			end
		end
		table.insert(report.archetypes, a)
	end
	return report
end

-- OT-177: the salvage model. A share of the items each player would sell to the trader
-- (never genre items sold to a faction, and never weapons) is salvaged instead; the components
-- are kept for bases and crafting, so their coins are given up (loot_layers.md section 3.3).
-- The same data with the D105 boss loot by tier in place of the D31 final loot (OT-226).
function Sim.withBossTiers(data: any): any
	local out = table.clone(data)
	out.finishValue = {}
	for _, map in data.maps do
		out.finishValue[map.id] = Sim.bossFinishValue(data, map)
	end
	return out
end

-- Live D31 final loot against D105 for the same players and draws: finish loot and Credits per
-- raid, CP per raid, the most days any tier or offer (reached by most in both) moves earlier,
-- and how many are newly reached by most.
function Sim.compareBossTiers(base: any, tiered: any): { any }
	local out = {}
	for i, a in base.archetypes do
		local b = tiered.archetypes[i]
		local earlier, crossed = 0, 0
		for _, key in { "tiers", "offers" } do
			for j, row in a[key] do
				local other = b[key][j]
				if row.share >= 0.5 and other.share >= 0.5 and row.day ~= nil and other.day ~= nil then
					earlier = math.max(earlier, row.day - other.day)
				elseif row.share < 0.5 and other.share >= 0.5 then
					crossed += 1
				end
			end
		end
		table.insert(out, {
			id = a.id,
			finishesPerRaid = ASSUMPTIONS.archetypes[i].driveOff,
			finishLootBefore = a.finishLootPerRaid,
			finishLootAfter = b.finishLootPerRaid,
			coinsPerRaidBefore = a.coinsPerRaid,
			coinsPerRaidAfter = b.coinsPerRaid,
			cpPerRaidBefore = a.cpPerRaid,
			cpPerRaidAfter = b.cpPerRaid,
			earlierDays = earlier,
			crossed = crossed,
		})
	end
	return out
end

function Sim.withSalvage(data: any, share: number): any
	local out = table.clone(data)
	out.salvageShare = share
	return out
end

-- Region tiers, level loot and the taper (OT-199) ------------------------------------------
-- The same data with every region at `tier` and the player `offset` levels above the band's
-- max (0: in-band). Container spots take the region factor RF(T) in the general and component
-- layers (LootLayers.scaleValue holds the genre layer at its tier-1 value); mobs roll a level in
-- the band and drop their pool at that loot tier (LootLayers.levelTable); the taper raises the
-- empty weight of both (RewardTaper.lootTable) and keeps finish loot with chance t. Knockout
-- coins, faction quests and item values never scale. `extractDrop` overrides
-- TIER_EXTRACT_DROP (0 for the loot-only upper bound). `holdFactionItems` uses the proposed
-- LootLayers that also holds the general items a faction buys (data.LootLayersHeld).
function Sim.withTiers(data: any, tier: number, offset: number?, extractDrop: number?, holdFactionItems: boolean?): any
	local band = assert(data.LevelBands.bandFor(tier), `no band for tier {tier}`)
	local d = offset or 0
	local drop = if extractDrop == nil then ASSUMPTIONS.TIER_EXTRACT_DROP else extractDrop
	local model = {
		tier = tier,
		offset = d,
		band = band,
		taper = data.EnemyLevel.taper(d),
		extractDrop = drop * (tier - 1),
		mobTables = {},
		lootLayers = if holdFactionItems then data.LootLayersHeld else data.LootLayers,
	}
	local LootLayers = model.lootLayers
	local factor = LootLayers.regionFactor(tier)
	local out = table.clone(data)
	out.tierModel = model
	out.maps = {}
	for _, map in data.maps do
		local m = table.clone(map)
		m.tables = table.clone(map.tables)
		local genre = LootLayers.genreOf(map.id) or ""
		for _, name in map.spots do
			if m.tables[name] == map.tables[name] then
				local t = LootLayers.scaleValue(map.tables[name], factor, nil, genre, map.id)
				m.tables[name] = data.RewardTaper.lootTable(t, model.taper)
			end
		end
		table.insert(out.maps, m)
	end
	return out
end

-- A mob at a loot tier under the model's taper (cached per mob and tier).
function Sim.tierMob(data: any, model: any, mob: any, lootTier: number): any
	local byTier = model.mobTables[mob]
	if byTier == nil then
		byTier = {}
		model.mobTables[mob] = byTier
	end
	local hit = byTier[lootTier]
	if hit then
		return hit
	end
	local out = mob
	if type(mob.loot) == "table" and type(mob.loot.table) == "table" then
		local pool = model.lootLayers.levelTable(mob.loot.table, lootTier)
		pool = data.RewardTaper.lootTable(pool, model.taper)
		if pool ~= mob.loot.table then
			out = table.clone(mob)
			out.loot = table.clone(mob.loot)
			out.loot.table = pool
		end
	end
	byTier[lootTier] = out
	return out
end

-- How many days earlier any faction tier or offer is reached in `b` than in `a` (median day,
-- compared where at least half reach it in both; negative: later), and how many most players
-- reach only in `b`.
local function paceShift(a: any, b: any): (number, number)
	local earlier, crossed = -math.huge, 0
	for _, key in { "tiers", "offers" } do
		for j, row in a[key] do
			local other = b[key][j]
			if row.share >= 0.5 and other.share >= 0.5 and row.day ~= nil and other.day ~= nil then
				earlier = math.max(earlier, row.day - other.day)
			elseif row.share < 0.5 and other.share >= 0.5 then
				crossed += 1
			end
		end
	end
	return if earlier == -math.huge then 0 else earlier, crossed
end

-- One tier run against the tier 1 in-band run of the same players and draws, per archetype:
-- Credits and CP per day and their change, the extraction rate, the loot the taper covers
-- (extracted loot value per day) and the faction pace shift.
function Sim.compareTiers(base: any, run: any): { any }
	local out = {}
	for i, a in base.archetypes do
		local b = run.archetypes[i]
		local earlier, crossed = paceShift(a, b)
		-- the faction tier reached earliest on average (mean day; reached by most in both), and the
		-- largest rise of one faction's CP/day
		local tierShift, tierKey = -math.huge, nil
		for j, row in a.tiers do
			local other = b.tiers[j]
			if row.share >= 0.5 and other.share >= 0.5 and row.mean and other.mean and row.tier > 1 then
				if row.mean - other.mean > tierShift then
					tierShift, tierKey = row.mean - other.mean, `{row.faction} {row.tier}`
				end
			end
		end
		local cpRise, cpFaction = -math.huge, nil
		for id, v in a.cpPerDayByFaction do
			local w = b.cpPerDayByFaction[id] or 0
			if v > 0 and w / v - 1 > cpRise then
				cpRise, cpFaction = w / v - 1, id
			end
		end
		table.insert(out, {
			tierShift = if tierKey then tierShift else 0,
			tierKey = tierKey,
			cpRise = if cpFaction then cpRise else 0,
			cpFaction = cpFaction,
			id = a.id,
			coinsBase = a.coinsPerDay,
			coins = b.coinsPerDay,
			change = b.coinsPerDay / a.coinsPerDay - 1,
			cpBase = a.cpPerDay,
			cp = b.cpPerDay,
			extractRate = b.extractRate,
			lootBase = a.totals.lootValueExtracted / base.players / base.days,
			loot = b.totals.lootValueExtracted / run.players / run.days,
			earlierDays = earlier,
			crossed = crossed,
		})
	end
	return out
end

-- Every run the OT-199 report needs: tier 1 to 4 in-band (with mobs) and loot-only, each tier at
-- each offset in `offsets`, and the taper scenario (TAPER_LEVEL in a tier 1 region).
function Sim.runTiers(data: any, players: number, offsetPlayers: number, days: number, offsets: { number }): any
	local res: any = {
		players = players,
		offsetPlayers = offsetPlayers,
		days = days,
		tiers = {},
		offsets = offsets,
		offsetTaper = {},
		factionGeneral = data.factionGeneral,
	}
	for _, d in offsets do
		res.offsetTaper[d] = data.EnemyLevel.taper(d)
	end
	local base = Sim.run(Sim.withTiers(data, 1, 0), players, days, true)
	local offsetBase = if offsetPlayers == players
		then base
		else Sim.run(Sim.withTiers(data, 1, 0), offsetPlayers, days, true)
	for tier = 1, 4 do
		local inBand = if tier == 1 then base else Sim.run(Sim.withTiers(data, tier, 0), players, days, true)
		local row: any = {
			tier = tier,
			band = data.LevelBands.bandFor(tier),
			regionFactor = data.LootLayers.regionFactor(tier),
			limit = ASSUMPTIONS.TIER_LIMITS[tier],
			inBand = Sim.compareTiers(base, inBand),
			lootOnly = if tier == 1
				then Sim.compareTiers(base, base)
				else Sim.compareTiers(base, Sim.run(Sim.withTiers(data, tier, 0, 0), players, days, true)),
			held = if tier == 1
				then Sim.compareTiers(base, base)
				else Sim.compareTiers(base, Sim.run(Sim.withTiers(data, tier, 0, nil, true), players, days, true)),
			offsets = {},
		}
		local ref = if offsetPlayers == players
			then inBand
			else Sim.run(Sim.withTiers(data, tier, 0), offsetPlayers, days, true)
		for _, d in offsets do
			row.offsets[d] = Sim.compareTiers(ref, Sim.run(Sim.withTiers(data, tier, d), offsetPlayers, days, true))
		end
		table.insert(res.tiers, row)
	end
	local level = ASSUMPTIONS.TAPER_LEVEL
	local d = level - data.LevelBands.bandFor(1).max
	res.taper = {
		level = level,
		offset = d,
		factor = data.EnemyLevel.taper(d),
		rows = Sim.compareTiers(offsetBase, Sim.run(Sim.withTiers(data, 1, d), offsetPlayers, days, true)),
	}
	return res
end

function Sim.compareSalvage(base: any, salvaged: any): { any }
	local out = {}
	for i, a in base.archetypes do
		local b = salvaged.archetypes[i]
		local n, days = base.players, base.days
		table.insert(out, {
			id = a.id,
			coinsBefore = a.coinsPerDay,
			coinsAfter = b.coinsPerDay,
			cpBefore = a.cpPerDay,
			cpAfter = b.cpPerDay,
			salvagedPerDay = b.totals.salvagedItems / n / days,
			componentsPerDay = b.totals.componentsMade / n / days,
			coinsGivenUpPerDay = b.totals.salvageValue / n / days,
		})
	end
	return out
end

-- A player only works on one shop per raid. Cyclic starting points balance early
-- and late faction exposure without changing the archetype, gear budget or seed.
function Sim.runFocused(data: any, players: number, days: number): any
	local report: any = { players = players, days = days, archetypes = {} }
	local order = {}
	local byFaction = {}
	for i, f in data.open do
		order[i] = f
		local offers = {}
		for _, o in f.shop do
			if o.cpPrice and o.price == nil then
				if o.cosmeticId then
					offers[1] = o
				elseif o.itemId and data.Weapons[o.itemId] then
					offers[if o.tier == 5 then 3 else 2] = o
				end
			end
		end
		assert(offers[1] and offers[2] and offers[3], f.id .. " needs a beam, signature and masterwork")
		byFaction[f.id] = { offers = offers, quests = { f }, buyer = {} }
		for _, id in f.sellItems do
			byFaction[f.id].buyer[id] = f
		end
	end
	assert(#order > 0 and players > 0 and days > 0, "focused run requires factions, players and days")
	for ai, arche in ASSUMPTIONS.archetypes do
		local totals = newTotals()
		local perFaction = {}
		local finalCoins = 0
		for _, f in order do
			perFaction[f.id] = {
				raids = 0,
				cp = 0,
				starts = 0,
				startsWithTime = 0,
				finishedOnTime = 0,
				buys = { { days = {}, raids = {} }, { days = {}, raids = {} }, { days = {}, raids = {} } },
				finishDays = {},
			}
		end
		for p = 1, players do
			local track: any = {
				tier = {},
				offer = {},
				focus = {
					index = 1 + (p - 1) % #order,
					remaining = #order,
					order = order,
					byFaction = byFaction,
					samples = {},
				},
			}
			local profile =
				playPlayer(data, arche, days, rng(ASSUMPTIONS.SEED + ai * 1000003 + p * 7919), totals, track)
			finalCoins += profile.coins
			for id, sample in track.focus.samples do
				local row = perFaction[id]
				row.starts += 1
				row.raids += sample.raids
				row.cp += sample.cp
				if days - sample.firstDay + 1 >= FOCUS_MAX_DAYS then
					row.startsWithTime += 1
					local finish = sample.purchases[3]
					if finish and finish.day <= FOCUS_MAX_DAYS then
						row.finishedOnTime += 1
					end
				end
				for j, purchase in sample.purchases do
					table.insert(row.buys[j].days, purchase.day)
					table.insert(row.buys[j].raids, purchase.raid)
					if j == 3 then
						table.insert(row.finishDays, sample.firstDay + purchase.day - 1)
					end
				end
			end
		end
		local rows = {}
		for _, f in order do
			local row = perFaction[f.id]
			local milestones: { any } = {}
			for j, purchase in row.buys do
				milestones[j] = { day = median(purchase.days), raid = median(purchase.raids), reached = #purchase.days }
			end
			local full = milestones[3]
			local tooFast = full.raid ~= nil and full.raid < FOCUS_MIN_RAIDS
			local tooSlow = (full.day ~= nil and full.day > FOCUS_MAX_DAYS)
				or (row.startsWithTime > 0 and row.finishedOnTime * 2 < row.startsWithTime)
			table.insert(rows, {
				id = f.id,
				starts = row.starts,
				raids = row.raids,
				cp = row.cp,
				cpPerRaid = row.cp / math.max(1, row.raids),
				buys = milestones,
				finishDay = median(row.finishDays),
				startsWithTime = row.startsWithTime,
				finishedOnTime = row.finishedOnTime,
				tooFast = tooFast,
				tooSlow = tooSlow,
			})
		end
		local coinsIn = totals.coinsTrader + totals.coinsFaction + totals.coinsQuests
		table.insert(report.archetypes, {
			id = arche.id,
			factions = rows,
			totals = totals,
			coinsIn = coinsIn / players,
			finalCoins = finalCoins / players,
		})
	end
	return report
end

-- Static checks (no simulation) ------------------------------------------------------------

-- Every way to buy an item (hub shop and open faction shops) against every way to sell it
-- back (trader value, or a faction that buys it for coins + CP).
-- Weapons are priced as instances (Sim.offerPrice) unless `catalog`.
function Sim.roundTrips(data: any, catalog: boolean?): { any }
	local out = {}
	local function sellBack(o: any): (number, number, string, number)
		local price, value = Sim.offerPrice(data, o, catalog)
		local f = data.buyer[o.itemId]
		if f then
			return value, math.floor(value * f.cpPerCoin), f.id, price
		end
		return value, 0, "trader", price
	end
	for _, o in data.Shop do
		if o.kind == "item" then
			local coins, cp, to, price = sellBack(o)
			table.insert(out, {
				shop = "hub",
				offer = o.id,
				item = o.itemId or o.cosmeticId,
				price = price,
				cpPrice = 0,
				sellCoins = coins,
				sellCp = cp,
				sellTo = to,
				coinLoss = price - coins,
			})
		end
	end
	for _, f in data.open do
		for _, o in f.shop do
			local coins, cp, to, price = sellBack(o)
			table.insert(out, {
				shop = f.id,
				offer = o.id,
				item = o.itemId or o.cosmeticId,
				price = price,
				cpPrice = o.cpPrice or 0,
				sellCoins = coins,
				sellCp = cp,
				sellTo = to,
				coinLoss = price - coins,
			})
		end
	end
	return out
end

-- Average daily and weekly rewards per open faction.
function Sim.questAverages(data: any): { any }
	local out = {}
	for _, f in data.open do
		local acc = {
			daily = { n = 0, coins = 0, cp = 0 },
			weekly = { n = 0, coins = 0, cp = 0 },
		}
		for _, q in f.quests or {} do
			local r = q.rewards or {}
			local a = acc[q.rotation]
			if a then
				a.n += 1
				a.coins += r.coins or 0
				a.cp += r.cp or 0
			end
		end
		table.insert(out, {
			faction = f.id,
			dailyCoins = acc.daily.coins / math.max(1, acc.daily.n),
			dailyCp = acc.daily.cp / math.max(1, acc.daily.n),
			weeklyCoins = acc.weekly.coins / math.max(1, acc.weekly.n),
			weeklyCp = acc.weekly.cp / math.max(1, acc.weekly.n),
			dailies = acc.daily.n,
			weeklies = acc.weekly.n,
		})
	end
	return out
end

-- Baseline (no mobs) against the same players with mob kills (OT-050), same population and
-- the same raid draws. `earlierDays` is the most days any tier or offer is reached earlier
-- with mobs (change in the median day among the players who reached it). A median is only
-- compared when most players (at least half) reach it in both runs; `crossed` counts the
-- tiers and offers that most players reach only because of mobs.
function Sim.compareMobs(base: any, withMobs: any): { any }
	local out = {}
	for i, a in base.archetypes do
		local b = withMobs.archetypes[i]
		local earlier, crossed = 0, 0
		for _, key in { "tiers", "offers" } do
			for j, row in a[key] do
				local other = b[key][j]
				if row.share >= 0.5 and other.share >= 0.5 and row.day ~= nil and other.day ~= nil then
					earlier = math.max(earlier, row.day - other.day)
				elseif row.share < 0.5 and other.share >= 0.5 then
					crossed += 1
				end
			end
		end
		table.insert(out, {
			id = a.id,
			mobKills = ASSUMPTIONS.archetypes[i].mobKills,
			coinsPerRaidBase = a.coinsPerRaid,
			coinsPerRaidMobs = b.coinsPerRaid,
			mobValuePerRaid = b.mobValuePerRaid,
			mobShare = b.mobShare,
			cpPerRaidBase = a.cpPerRaid,
			cpPerRaidMobs = b.cpPerRaid,
			earlierDays = earlier,
			crossed = crossed,
		})
	end
	return out
end

-- Catalog prices against instance prices (D33) for the same players and draws: coins/raid,
-- the share of coin income from found weapons, and the largest shift of a median tier day
-- (either way; only where most players reach the tier in both runs).
function Sim.compareWeapons(catalog: any, instances: any): { any }
	local out = {}
	for i, a in catalog.archetypes do
		local b = instances.archetypes[i]
		local shift = 0
		for j, row in a.tiers do
			local other = b.tiers[j]
			if row.share >= 0.5 and other.share >= 0.5 and row.day ~= nil and other.day ~= nil then
				shift = math.max(shift, math.abs(row.day - other.day))
			end
		end
		table.insert(out, {
			id = a.id,
			coinsPerRaidCatalog = a.coinsPerRaid,
			coinsPerRaidInstances = b.coinsPerRaid,
			rise = b.coinsPerRaid / math.max(1e-9, a.coinsPerRaid) - 1,
			weaponShare = b.weaponShare,
			weaponExtraShare = b.weaponExtraShare,
			cpPerRaidCatalog = a.cpPerRaid,
			cpPerRaidInstances = b.cpPerRaid,
			tierShift = shift,
		})
	end
	return out
end

-- Report as Markdown -----------------------------------------------------------------------
local function f0(v: number?): string
	return if v == nil then "-" else string.format("%.0f", v)
end
local function f1(v: number?): string
	return if v == nil then "-" else string.format("%.1f", v)
end
local function f2(v: number?): string
	return if v then string.format("%.2f", v) else "-"
end

local function pct(v: number): string
	return string.format("%.0f%%", v * 100)
end
local function dayCell(day: number?, share: number): string
	if day == nil then
		return "never"
	end
	if share < 0.995 then
		return `{day} ({pct(share)})`
	end
	return tostring(day)
end

function Sim.format(data: any, report: any): string
	local out = {}
	local function line(s: string)
		table.insert(out, s)
	end
	line(`## Simulation: {report.players} players per archetype, {report.days} days`)
	line("")
	line("### Income per archetype")
	line("")
	line(
		"| Archetype | Raids/day | Extract | Credits/raid | Credits/hour | Credits/day | CP/raid | CP/hour | CP/day | KOs/raid | Finish loot/raid | KO Credit share |"
	)
	line("|---|---|---|---|---|---|---|---|---|---|---|---|")
	for _, a in report.archetypes do
		line(
			`| {a.id} | {f1(a.raidsPerDay)} | {pct(a.extractRate)} | {f0(a.coinsPerRaid)} | {f0(a.coinsPerHour)} | {f0(
				a.coinsPerDay
			)} | {f1(a.cpPerRaid)} | {f0(a.cpPerHour)} | {f0(a.cpPerDay)} | {f1(a.knockoutsPerRaid)} | {f0(
				a.finishLootPerRaid
			)} | {pct(a.knockoutCoinShare)} |`
		)
	end
	line("")
	line(`### Sources and sinks (per player, {report.days} days)`)
	line("")
	line(
		"| Archetype | Trader coins | Faction sale coins | Quest coins | CP from selling | CP from quests | Kit (hub shop) | Backpack upgrades | Loot lost on death | Items handed to quests | Coins left |"
	)
	line("|---|---|---|---|---|---|---|---|---|---|---|")
	for _, a in report.archetypes do
		local t, n = a.totals, report.players
		line(
			`| {a.id} | {f0(t.coinsTrader / n)} | {f0(t.coinsFaction / n)} | {f0(t.coinsQuests / n)} | {f0(
				t.cpSelling / n
			)} | {f0(t.cpQuests / n)} | {f0(t.coinsKit / n)} | {f0(t.coinsBackpack / n)} | {f0(t.lootValueLost / n)} | {f0(
				t.questItemsValue / n
			)} | {f0(a.finalCoins)} |`
		)
	end
	line("")
	line("### Personal Realm sink share of earned Credits (end-of-run purchases with materials available)")
	for _, a in report.archetypes do
		line(
			`- {a.id}: {f0(a.realmSpend)} Credits ({pct(a.realmShare)}), {f0(a.finalCoins - a.realmSpend)} left. Credits/day unchanged at {f0(
				a.coinsPerDay
			)}.`
		)
	end
	line("")
	line("### Day a tier is reached (median; share of players in brackets if not all)")
	line("")
	local header = { "Faction", "Tier", "CP" }
	for _, a in report.archetypes do
		table.insert(header, a.id)
	end
	line("| " .. table.concat(header, " | ") .. " |")
	line("|" .. string.rep("---|", #header))
	for i, row in report.archetypes[1].tiers do
		if row.tier > 1 then
			local cells = { row.faction, `{row.tier} {row.name}`, tostring(row.cp) }
			for _, a in report.archetypes do
				local r = a.tiers[i]
				table.insert(cells, dayCell(r.day, r.share))
			end
			line("| " .. table.concat(cells, " | ") .. " |")
		end
	end
	line("")
	line("### Day a faction offer is affordable (tier, coins and CP all met; median)")
	line("")
	header = { "Faction", "Offer", "Tier", "Price", "CP price" }
	for _, a in report.archetypes do
		table.insert(header, a.id)
	end
	line("| " .. table.concat(header, " | ") .. " |")
	line("|" .. string.rep("---|", #header))
	for i, row in report.archetypes[1].offers do
		local cells = { row.faction, row.offer, tostring(row.tier), tostring(row.price), tostring(row.cpPrice) }
		for _, a in report.archetypes do
			local r = a.offers[i]
			table.insert(cells, dayCell(r.day, r.share))
		end
		line("| " .. table.concat(cells, " | ") .. " |")
	end
	line("")
	line("### Buy-then-sell round trips (every shop item)")
	line("")
	line("| Shop | Offer | Item | Price | CP price | Sells back for | CP back | To | Coin loss |")
	line("|---|---|---|---|---|---|---|---|---|")
	for _, r in Sim.roundTrips(data) do
		line(
			`| {r.shop} | {r.offer} | {r.item} | {r.price} | {r.cpPrice} | {r.sellCoins} | {r.sellCp} | {r.sellTo} | {r.coinLoss} |`
		)
	end
	line("")
	line("### Quest reward averages")
	line("")
	line("| Faction | Dailies | Avg daily coins | Avg daily CP | Weeklies | Avg weekly coins | Avg weekly CP |")
	line("|---|---|---|---|---|---|---|")
	for _, q in Sim.questAverages(data) do
		line(
			`| {q.faction} | {q.dailies} | {f0(q.dailyCoins)} | {f0(q.dailyCp)} | {q.weeklies} | {f0(q.weeklyCoins)} | {f0(
				q.weeklyCp
			)} |`
		)
	end
	return table.concat(out, "\n")
end

function Sim.formatWeapons(data: any, rows: { any }, players: number, days: number): string
	local out = {
		`## Weapon instances: {players} players per archetype, {days} days (catalog vs instance prices)`,
		"",
		"### Expected value of a found weapon (world roll, average of seeded rolls)",
		"",
	}
	local header = { "Weapon", "Catalog value" }
	for _, m in data.maps do
		table.insert(header, `{m.id} (level {m.lootLevel or data.Config.WeaponAffix.DefaultLootLevel[m.id] or 1})`)
	end
	table.insert(out, "| " .. table.concat(header, " | ") .. " |")
	table.insert(out, "|" .. string.rep("---|", #header))
	for _, id in data.weaponIds do
		local item = data.ItemDb.get(id)
		local cells = { `{id} ({item.rarity})`, tostring(item.value) }
		for _, m in data.maps do
			local v = m.weaponValue[id]
			table.insert(cells, `{f0(v)} (x{string.format("%.2f", v / item.value)})`)
		end
		table.insert(out, "| " .. table.concat(cells, " | ") .. " |")
	end
	table.insert(out, "")
	table.insert(out, "### Shop weapon prices (offer price x the tier's shop level)")
	table.insert(out, "")
	table.insert(out, "| Shop | Offer | Item | Tier | Shop level | Offer price | Instance price | Sells back for |")
	table.insert(out, "|---|---|---|---|---|---|---|---|")
	local cfg = data.Config.WeaponAffix
	for _, f in data.open do
		for _, o in f.shop do
			if data.Weapons[o.itemId] then
				local price, value = Sim.offerPrice(data, o)
				table.insert(
					out,
					`| {f.id} | {o.id} | {o.itemId} | {o.tier} | {data.WeaponAffix.shopLevel(o.tier, cfg)} | {o.price or 0} | {price} | {value} |`
				)
			end
		end
	end
	table.insert(out, "")
	table.insert(out, "### Income")
	table.insert(out, "")
	table.insert(
		out,
		"| Archetype | Credits/raid catalog | Credits/raid instances | Change | Weapon share of Credit income | Of which above catalog | CP/raid catalog | CP/raid instances | Largest tier-day shift |"
	)
	table.insert(out, "|---|---|---|---|---|---|---|---|---|")
	for _, r in rows do
		table.insert(
			out,
			`| {r.id} | {f0(r.coinsPerRaidCatalog)} | {f0(r.coinsPerRaidInstances)} | {string.format(
				"%+.1f%%",
				r.rise * 100
			)} | {string.format("%.1f%%", r.weaponShare * 100)} | {string.format("%.1f%%", r.weaponExtraShare * 100)} | {f1(
				r.cpPerRaidCatalog
			)} | {f1(r.cpPerRaidInstances)} | {r.tierShift} |`
		)
	end
	return table.concat(out, "\n")
end

function Sim.formatMobs(rows: { any }, players: number, days: number): string
	local out = {
		`## Mob loot: {players} players per archetype, {days} days (baseline vs mob kills)`,
		"",
		"| Archetype | Mob kills/raid | Credits/raid without | Credits/raid with | Mob loot value/raid | Mob share of loot | CP/raid without | CP/raid with | Tier/offer earlier by (days) | Newly reached by most |",
		"|---|---|---|---|---|---|---|---|---|---|",
	}
	for _, r in rows do
		table.insert(
			out,
			`| {r.id} | {r.mobKills} | {f0(r.coinsPerRaidBase)} | {f0(r.coinsPerRaidMobs)} | {f1(r.mobValuePerRaid)} | {pct(
				r.mobShare
			)} | {f1(r.cpPerRaidBase)} | {f1(r.cpPerRaidMobs)} | {r.earlierDays} | {r.crossed} |`
		)
	end
	return table.concat(out, "\n")
end

function Sim.formatFocused(data: any, focused: any, pooled: any): string
	local lines = {
		`### Focused faction rewards ({focused.players} players per archetype, {focused.days} days)`,
		"",
		"Day/raid pairs count from the first raid focused on that faction. Medians are among buyers; the completion column shows how many finished out of those who started.",
		"",
		"| Archetype | Faction | CP per focused raid | Beam day/raid | Signature day/raid | Masterwork / full set day/raid | Full set calendar day | Completed / started | Steady pacing flag |",
		"|---|---|---:|---|---|---|---:|---:|---|",
	}
	local function pair(p: any): string
		return if p.day then `{p.day}/{p.raid}` else "-"
	end
	for _, a in focused.archetypes do
		for _, r in a.factions do
			local notes = {}
			if a.id == "steady" then
				if r.tooFast then
					table.insert(notes, "<25 raids")
				end
				if r.tooSlow then
					table.insert(notes, ">15 days")
				end
			end
			local flag = if #notes > 0 then table.concat(notes, ", ") else "-"
			table.insert(
				lines,
				`| {a.id} | {r.id} | {f1(r.cpPerRaid)} | {pair(r.buys[1])} | {pair(r.buys[2])} | {pair(r.buys[3])} | {f0(
					r.finishDay
				)} | {r.buys[3].reached}/{r.starts} | {flag} |`
			)
		end
	end
	table.insert(lines, "")
	table.insert(lines, `### General Store spend and coin balance (average per player, day {focused.days})`)
	table.insert(lines, "")
	local sections = {}
	local used = {}
	for _, o in data.Shop do
		if not used[o.section] then
			used[o.section] = true
			table.insert(sections, o.section)
		end
	end
	table.sort(sections)
	local header = { "Mode", "Archetype" }
	for _, section in sections do
		table.insert(header, section)
	end
	table.insert(header, "Gross + starting coins")
	table.insert(header, "Coins left")
	table.insert(lines, "| " .. table.concat(header, " | ") .. " |")
	table.insert(lines, "|" .. string.rep("---|", #header))
	for _, group in { { id = "pooled", report = pooled }, { id = "focused", report = focused } } do
		for _, a in group.report.archetypes do
			local cells = { group.id, a.id }
			for _, section in sections do
				table.insert(cells, f0((a.totals.storeSpend[section] or 0) / group.report.players))
			end
			table.insert(cells, f0(a.coinsIn + data.Config.StartingCoins))
			table.insert(cells, f0(a.finalCoins))
			table.insert(lines, "| " .. table.concat(cells, " | ") .. " |")
		end
	end
	table.insert(lines, "")
	table.insert(lines, "### General Store coin round trips")
	table.insert(lines, "")
	table.insert(lines, "| Section | Offer | Coin cost | Resale coins | Net coin loss |")
	table.insert(lines, "|---|---|---:|---:|---:|")
	local resale = {}
	for _, r in Sim.roundTrips(data) do
		if r.shop == "hub" then
			resale[r.offer] = r
		end
	end
	for _, offer in data.Shop do
		local r = resale[offer.id]
		if r then
			table.insert(lines, `| {offer.section} | {offer.id} | {r.price} | {r.sellCoins} | {r.coinLoss} |`)
		else
			local maxPrice = offer.price + (offer.priceStep or 0) * math.max(0, data.Config.Backpack.MaxLevel - 2)
			table.insert(
				lines,
				`| {offer.section} | {offer.id} | {offer.price}-{maxPrice} | 0 (not resellable) | {offer.price}-{maxPrice} |`
			)
		end
	end
	return table.concat(lines, "\n")
end

-- Baseline against the contracts swap (Sim.withContracts), same players and draws. Per
-- archetype: total coins and CP per day, the largest per-faction CP/day rise, the quest share
-- of coin income (quests and contracts together, benchmark B8), and `earlierDays`, the most days
-- any tier is reached earlier (median day, compared where at least half reach it in both).
function Sim.compareContracts(base: any, swap: any): { any }
	local out = {}
	for i, b in base.archetypes do
		local s = swap.archetypes[i]
		local cpRise, cpRiseFaction = -math.huge, nil
		for id, v in s.cpPerDayByFaction do
			local rise = v - (b.cpPerDayByFaction[id] or 0)
			if rise > cpRise then
				cpRise, cpRiseFaction = rise, id
			end
		end
		local earlier = 0
		for t, bt in b.tiers do
			local st = s.tiers[t]
			if bt.day and st.day and bt.share >= 0.5 and st.share >= 0.5 then
				earlier = math.max(earlier, bt.day - st.day)
			end
		end
		local function questShare(a: any, players: number): number
			local t = a.totals
			return (t.coinsQuests + t.coinsContracts) / math.max(1, a.coinsIn * players)
		end
		table.insert(out, {
			id = b.id,
			coinsBefore = b.coinsPerDay,
			coinsAfter = s.coinsPerDay,
			coinsChange = s.coinsPerDay / math.max(1e-9, b.coinsPerDay) - 1,
			cpBefore = b.cpPerDay,
			cpAfter = s.cpPerDay,
			contractCoins = s.totals.coinsContracts / swap.players / swap.days,
			contractCp = s.totals.cpContracts / swap.players / swap.days,
			cpRise = if cpRiseFaction then cpRise else 0,
			cpRiseFaction = cpRiseFaction,
			shareBefore = questShare(b, base.players),
			shareAfter = questShare(s, swap.players),
			earlierDays = earlier,
		})
	end
	return out
end

function Sim.formatBossTiers(data: any, rows: { any }, players: number, days: number): string
	local out = {
		`## Boss loot by tier (D105): {players} players per archetype, {days} days (live D31 final loot vs D105)`,
		"",
		"Expected value of one finish, from each map's boss table (Credits; every manifest killer equally likely):",
		"",
		"| Map | Killers (tier) | D31 now (top damager) | Elite | Boss | Quest boss | Region boss | D105 map average |",
		"|---|---|---|---|---|---|---|---|",
	}
	for _, map in data.maps do
		local v = Sim.bossTierValues(data, map.id)
		local names = {}
		for _, k in map.killers do
			table.insert(names, `{k.archetype} ({(string.gsub(Sim.BossTiers[k.archetype] or "?", "_", " "))})`)
		end
		table.insert(
			out,
			`| {map.id} | {table.concat(names, ", ")} | {f0(Sim.d31FinishValue(data, map.id))} | {f0(v.elite)} | {f0(
				v.boss
			)} | {f0(v.quest_boss)} | {f0(v.region_boss)} | {f0(Sim.bossFinishValue(data, map))} |`
		)
	end
	table.insert(out, "")
	table.insert(
		out,
		"| Archetype | Finishes/raid | Finish loot/raid D31 | Finish loot/raid D105 | Credits/raid D31 | Credits/raid D105 | CP/raid D31 | CP/raid D105 | Tier/offer earlier by (days) | Newly reached by most |"
	)
	table.insert(out, "|---|---|---|---|---|---|---|---|---|---|")
	for _, r in rows do
		table.insert(
			out,
			`| {r.id} | {f2(r.finishesPerRaid)} | {f1(r.finishLootBefore)} | {f1(r.finishLootAfter)} | {f0(
				r.coinsPerRaidBefore
			)} | {f0(r.coinsPerRaidAfter)} | {f1(r.cpPerRaidBefore)} | {f1(r.cpPerRaidAfter)} | {r.earlierDays} | {r.crossed} |`
		)
	end
	return table.concat(out, "\n")
end

function Sim.formatSalvage(rows: { any }, share: number, players: number, days: number): string
	local out = {
		`## Salvage: {players} players per archetype, {days} days ({pct(share)} of trader-bound items salvaged)`,
		"",
		"| Archetype | Coins/day before | Coins/day after | CP/day before | CP/day after | Items salvaged/day | Components/day | Coins given up/day |",
		"|---|---|---|---|---|---|---|---|",
	}
	for _, r in rows do
		table.insert(
			out,
			`| {r.id} | {f0(r.coinsBefore)} | {f0(r.coinsAfter)} | {f1(r.cpBefore)} | {f1(r.cpAfter)} | {f1(
				r.salvagedPerDay
			)} | {f1(r.componentsPerDay)} | {f0(r.coinsGivenUpPerDay)} |`
		)
	end
	return table.concat(out, "\n")
end

function Sim.formatContracts(data: any, prices: any, rows: { any }, players: number, days: number): string
	local lines = {
		`## Contracts swap (OT-137): {players} players per archetype, {days} days`,
		"",
		"Each open faction gives up one daily and one weekly quest slot for one daily and one weekly contract, each finished by the next extraction (an upper bound), inside the Config.Quests caps. Coins: the replaced slot's average reward times the share of those slots claimed in the baseline. CP: what removing the slots cost the faction per week (the smallest drop across archetypes), spread over the seven daily contracts; the weekly contract pays coins only.",
		"",
		"| Archetype | Coins/day before | Coins/day after | Change | CP/day before | CP/day after | Contracts coins/day | Contracts CP/day | Largest faction CP/day rise | Quest share of coins before | after | Tiers earlier (days) |",
		"| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |",
	}
	for _, r in rows do
		table.insert(
			lines,
			`| {r.id} | {f0(r.coinsBefore)} | {f0(r.coinsAfter)} | {string.format("%+.1f%%", r.coinsChange * 100)} | {f1(
				r.cpBefore
			)} | {f1(r.cpAfter)} | {f0(r.contractCoins)} | {f1(r.contractCp)} | {f1(r.cpRise)} ({r.cpRiseFaction or "-"}) | {pct(
				r.shareBefore
			)} | {pct(r.shareAfter)} | {r.earlierDays} |`
		)
	end
	table.insert(lines, "")
	table.insert(
		lines,
		"| Faction | Daily contract coins | CP | Replaced daily slots claimed | Weekly contract coins | CP | Replaced weekly slots claimed |"
	)
	table.insert(lines, "| --- | --- | --- | --- | --- | --- | --- |")
	for _, f in data.open do
		local d, w = prices[`{f.id}:daily`], prices[`{f.id}:weekly`]
		table.insert(lines, `| {f.id} | {d.coins} | {d.cp} | {pct(d.rate)} | {w.coins} | {w.cp} | {pct(w.rate)} |`)
	end
	return table.concat(lines, "\n")
end

function Sim.formatTiers(res: any): string
	local lines = {
		`## Region tiers, level loot and the taper (OT-199): {res.players} players per archetype, {res.days} days, with mobs`,
		"",
		`Every raid is on today's maps with every region at the tier; the player is in-band unless an offset is given. Extractions fall by {pct(
			ASSUMPTIONS.TIER_EXTRACT_DROP
		)} per tier above 1; "loot only" leaves them unchanged (an upper bound). Changes are against tier 1 in-band, same players and draws.`,
		"",
		"### Steady player by tier (in-band)",
		"",
		"| Tier | Band | Container factor | Credits/day | Change | Limit | Loot only | CP/day | Extracted | Tier/offer earlier by (days) | Newly reached by most |",
		"| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |",
	}
	local function steady(rows: { any }): any
		for _, r in rows do
			if r.id == "steady" then
				return r
			end
		end
		return rows[1]
	end
	local function signed(v: number): string
		return string.format("%+.1f%%", v * 100)
	end
	for _, t in res.tiers do
		local s, l = steady(t.inBand), steady(t.lootOnly)
		table.insert(
			lines,
			`| {t.tier} | {t.band.min}-{t.band.max} | {f2(t.regionFactor)} | {f0(s.coins)} | {signed(s.change)} | {if t.tier
					== 1
				then "-"
				else "+" .. pct(t.limit)} | {signed(l.change)} | {f1(s.cp)} | {pct(s.extractRate)} | {s.earlierDays} | {s.crossed} |`
		)
	end
	table.insert(lines, "")
	table.insert(lines, "### Every archetype by tier (in-band): Credits/day change, and the faction pace")
	table.insert(lines, "")
	local held = {}
	for id in res.factionGeneral do
		table.insert(held, id)
	end
	table.sort(held)
	table.insert(
		lines,
		`"Held" is the proposal: LootLayers also holds the general items an open faction buys for CP ({table.concat(
			held,
			", "
		)}) at their tier-1 value, like the genre layer.`
	)
	table.insert(lines, "")
	table.insert(
		lines,
		"| Tier | Archetype | Credits/day | Change | Loot only | CP/day | Change | Largest faction CP/day change | Faction tier earliest (mean days earlier) | Median tier/offer earlier (days) | Held: Credits | Held: CP | Held: largest faction CP/day | Held: faction tier earliest (mean days) |"
	)
	table.insert(lines, "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |")
	for _, t in res.tiers do
		if t.tier > 1 then
			for i, r in t.inBand do
				table.insert(
					lines,
					`| {t.tier} | {r.id} | {f0(r.coins)} | {signed(r.change)} | {signed(t.lootOnly[i].change)} | {f1(
						r.cp
					)} | {signed(r.cp / r.cpBase - 1)} | {signed(r.cpRise)} ({r.cpFaction or "-"}) | {f1(
						r.tierShift
					)} ({r.tierKey or "-"}) | {r.earlierDays} | {signed(t.held[i].change)} | {signed(
						t.held[i].cp / t.held[i].cpBase - 1
					)} | {signed(t.held[i].cpRise)} ({t.held[i].cpFaction or "-"}) | {f1(t.held[i].tierShift)} ({t.held[i].tierKey or "-"}) |`
				)
			end
		end
	end
	table.insert(lines, "")
	table.insert(
		lines,
		`### By level offset (steady player, {res.offsetPlayers} players per archetype): Credits/day and extracted loot/day as a share of in-band`
	)
	table.insert(lines, "")
	local header = { "Tier" }
	for _, d in res.offsets do
		table.insert(header, `+{d} (taper {pct(res.offsetTaper[d])}) Credits`)
		table.insert(header, `+{d} loot`)
	end
	table.insert(lines, "| " .. table.concat(header, " | ") .. " |")
	table.insert(lines, "|" .. string.rep(" --- |", #header))
	for _, t in res.tiers do
		local cells = { tostring(t.tier) }
		for _, d in res.offsets do
			local s = steady(t.offsets[d])
			table.insert(cells, pct(s.coins / s.coinsBase))
			table.insert(cells, pct(s.loot / s.lootBase))
		end
		table.insert(lines, "| " .. table.concat(cells, " | ") .. " |")
	end
	local tp = res.taper
	table.insert(lines, "")
	table.insert(
		lines,
		`### Taper scenario: a level-{tp.level} player in a tier 1 region ({tp.offset} levels above the band, taper {pct(
			tp.factor
		)})`
	)
	table.insert(lines, "")
	table.insert(
		lines,
		"| Archetype | Credits/day in-band | Credits/day | Share | Loot/day in-band | Loot/day | Share | CP/day in-band | CP/day |"
	)
	table.insert(lines, "| --- | --- | --- | --- | --- | --- | --- | --- | --- |")
	for _, r in tp.rows do
		table.insert(
			lines,
			`| {r.id} | {f0(r.coinsBase)} | {f0(r.coins)} | {pct(r.coins / r.coinsBase)} | {f0(r.lootBase)} | {f0(
				r.loot
			)} | {pct(r.loot / r.lootBase)} | {f1(r.cpBase)} | {f1(r.cp)} |`
		)
	end
	return table.concat(lines, "\n")
end

-- Genre matrix report (OT-331) --------------------------------------------------------------
-- The same data for a player of one class genre: the matrix applies to the sources in
-- Sim.MatrixSources (see matrixPay). `none` (the default Rifter) gets 1 everywhere, so its run
-- is the run without the matrix, draw for draw. Never changes `data`.
function Sim.withClassGenre(data: any, classGenre: string): any
	local out = table.clone(data)
	out.classGenre = classGenre
	out.GenreMatrix = data.GenreMatrix or loadModule(SHARED .. "GenreMatrix.luau")
	return out
end

-- One run per class genre in `classes` on `data` (script mode: the contracts swap, so contract
-- rewards are in play), each against the `none` run of the same players and draws.
function Sim.runMatrix(data: any, players: number, days: number, classes: { string }): any
	local res: any = { players = players, days = days, classes = {}, runs = {} }
	res.before = Sim.run(Sim.withClassGenre(data, "none"), players, days)
	res.GenreMatrix = loadModule(SHARED .. "GenreMatrix.luau")
	for _, g in classes do
		table.insert(res.classes, g)
		res.runs[g] = if g == "none" then res.before else Sim.run(Sim.withClassGenre(data, g), players, days)
	end
	return res
end

local function matrixTotals(a: any): any
	local t = { creditsBefore = 0, creditsAfter = 0, cpBefore = 0, cpAfter = 0, xpBefore = 0, xpAfter = 0 }
	for _, row in a.totals.matrix do
		for k, v in row do
			t[k] += v
		end
	end
	return t
end

local function change(before: number, after: number): number
	return if before > 0 then after / before - 1 else 0
end

-- Per class genre and archetype: Credits, CP and XP per day without the matrix (`none`) and
-- with it, the classes.md section 5 checks (Credits/day at most MATRIX_CREDITS_LIMIT over
-- `none`; no faction's tier 5 reached earlier by most players), and the matrix-affected income
-- by content genre (raw and multiplied in the same run).
function Sim.compareMatrix(res: any): any
	local out: any = { players = res.players, days = res.days, classes = res.classes, rows = {}, byGenre = {} }
	out.GenreMatrix = res.GenreMatrix
	local perDay = res.players * res.days
	for _, g in res.classes do
		local run = res.runs[g]
		for i, a in run.archetypes do
			local b = res.before.archetypes[i]
			local ta, tb = matrixTotals(a), matrixTotals(b)
			local earlier = {}
			for k, t in a.tiers do
				local tBefore = b.tiers[k]
				if t.tier == 5 and t.share >= 0.5 then
					if tBefore.share < 0.5 or (t.day :: number) < (tBefore.day :: number) then
						local was = if tBefore.share >= 0.5 then `day {tBefore.day}` else "not by most"
						table.insert(earlier, `{t.faction} ({was} -> day {t.day})`)
					end
				end
			end
			local creditsChange = change(b.coinsPerDay, a.coinsPerDay)
			table.insert(out.rows, {
				class = g,
				archetype = a.id,
				creditsBefore = b.coinsPerDay,
				creditsAfter = a.coinsPerDay,
				creditsChange = creditsChange,
				cpBefore = b.cpPerDay,
				cpAfter = a.cpPerDay,
				cpChange = change(b.cpPerDay, a.cpPerDay),
				xpBefore = tb.xpAfter / perDay,
				xpAfter = ta.xpAfter / perDay,
				xpChange = change(tb.xpAfter, ta.xpAfter),
				creditsOk = creditsChange <= ASSUMPTIONS.MATRIX_CREDITS_LIMIT + 1e-9,
				tier5Earlier = earlier,
			})
			if a.id == "steady" then
				local genres = {}
				for genre in a.totals.matrix do
					table.insert(genres, genre)
				end
				table.sort(genres)
				for _, genre in genres do
					local row = a.totals.matrix[genre]
					table.insert(out.byGenre, {
						class = g,
						genre = genre,
						factor = res.GenreMatrix.multiplier(g, genre),
						creditsBefore = row.creditsBefore / perDay,
						creditsAfter = row.creditsAfter / perDay,
						cpBefore = row.cpBefore / perDay,
						cpAfter = row.cpAfter / perDay,
						xpBefore = row.xpBefore / perDay,
						xpAfter = row.xpAfter / perDay,
					})
				end
			end
		end
	end
	return out
end

local function signed(v: number): string
	return (if v >= 0 then "+" else "") .. string.format("%.1f%%", v * 100)
end

local function m3(v: number): string
	-- two decimals, three when the third is not 0 (1.10, 0.60, 1.025)
	local text = string.format("%.3f", v)
	return if string.sub(text, -1) == "0" then string.sub(text, 1, -2) else text
end

function Sim.formatMatrix(cmp: any): string
	local GenreMatrix = cmp.GenreMatrix
	local lines = {
		`## Genre matrix (OT-331): {cmp.players} players per archetype, {cmp.days} days, contracts swap (before: the default Rifter, no matrix; after: the class genre's matrix applied)`,
		"",
		"Report only: no live Credits, XP or CP change. Multiplied (D59): Credits and CP from a genre's contracts and its faction's quests, knockout Credits and CP and XP (the extracted value) from raids on that genre's maps, and the CP for selling genre items to that genre's faction. Never multiplied: trader prices and the coins a faction pays for an item, final loot (an item at trader value) and Fusion CP (not in the sim). The contract day caps (Config.Quests.DayCoins and DayCp) apply to the raw reward first, then the multiplier (whole numbers). The default Rifter (`none`) gets 1. Today's maps are all region tier 1.",
		"",
		"### Multipliers used (GenreMatrix.multiplier: class genre against content genre; western and postapoc are the Rust Lands, D145)",
		"",
	}
	local header = "| Class genre |"
	local rule = "|---|"
	for _, genre in GenreMatrix.Genres do
		header ..= ` {genre} |`
		rule ..= "---|"
	end
	table.insert(lines, header)
	table.insert(lines, rule)
	for _, g in cmp.classes do
		local row = `| {g} |`
		for _, genre in GenreMatrix.Genres do
			row ..= ` {m3(if g == "none" then 1 else GenreMatrix.multiplier(g, genre))} |`
		end
		table.insert(lines, row)
	end
	table.insert(lines, "")
	table.insert(lines, "### Every archetype: per day, before -> after (change)")
	table.insert(lines, "")
	table.insert(
		lines,
		"| Class genre | Archetype | Credits/day | CP/day | XP/day | Credits within +3 % | Tier 5 no earlier |"
	)
	table.insert(lines, "|---|---|---|---|---|---|---|")
	for _, r in cmp.rows do
		table.insert(
			lines,
			`| {r.class} | {r.archetype} | {f0(r.creditsBefore)} -> {f0(r.creditsAfter)} ({signed(r.creditsChange)}) | {f1(
				r.cpBefore
			)} -> {f1(r.cpAfter)} ({signed(r.cpChange)}) | {f0(r.xpBefore)} -> {f0(r.xpAfter)} ({signed(r.xpChange)}) | {if r.creditsOk
				then "yes"
				else "NO"} | {if #r.tier5Earlier == 0 then "yes" else "NO: " .. table.concat(r.tier5Earlier, ", ")} |`
		)
	end
	table.insert(lines, "")
	table.insert(
		lines,
		"### Steady player by content genre: the income the matrix touches, per day, raw -> multiplied (same run)"
	)
	table.insert(lines, "")
	table.insert(lines, "| Class genre | Content genre | Multiplier | Credits/day | CP/day | XP/day |")
	table.insert(lines, "|---|---|---|---|---|---|")
	for _, r in cmp.byGenre do
		if r.class ~= "none" then
			table.insert(
				lines,
				`| {r.class} | {r.genre} | {m3(r.factor)} | {f1(r.creditsBefore)} -> {f1(r.creditsAfter)} | {f1(
					r.cpBefore
				)} -> {f1(r.cpAfter)} | {f0(r.xpBefore)} -> {f0(r.xpAfter)} |`
			)
		end
	end
	table.insert(lines, "")
	local creditsOk, tierOk = true, true
	local worst, worstAt = -math.huge, ""
	for _, r in cmp.rows do
		creditsOk = creditsOk and r.creditsOk
		tierOk = tierOk and #r.tier5Earlier == 0
		if r.class ~= "none" and r.creditsChange > worst then
			worst, worstAt = r.creditsChange, `{r.class} {r.archetype}`
		end
	end
	table.insert(lines, "### classes.md section 5 check")
	table.insert(lines, "")
	table.insert(
		lines,
		`- Credits per day in tier 1 within +3 %: {if creditsOk then "yes" else "NO"} (largest change {signed(worst)}, {worstAt}).`
	)
	table.insert(
		lines,
		`- Tier 5 reached no earlier than today (no faction's tier 5 reached earlier by most players, any class and archetype): {if tierOk
			then "yes"
			else "NO"}.`
	)
	return table.concat(lines, "\n")
end

if (...) == "module" then
	return Sim
end

-- Script mode -----------------------------------------------------------------------------
local data = Sim.load()
local process = require("@lune/process")
local players = if table.find(process.args, "--full") then ASSUMPTIONS.FULL_PLAYERS else ASSUMPTIONS.PLAYERS
local report = Sim.run(data, players, ASSUMPTIONS.DAYS)
print(Sim.format(data, report))
print("")
local mobPlayers = ASSUMPTIONS.MOB_PLAYERS
local baseline = if mobPlayers == players then report else Sim.run(data, mobPlayers, ASSUMPTIONS.DAYS)
local mobbed = Sim.run(data, mobPlayers, ASSUMPTIONS.DAYS, true)
print(Sim.formatMobs(Sim.compareMobs(baseline, mobbed), mobPlayers, ASSUMPTIONS.DAYS))
print("")
local weaponPlayers = ASSUMPTIONS.WEAPON_PLAYERS
local catalogRun = Sim.run(data, weaponPlayers, ASSUMPTIONS.DAYS, false, true)
-- the mob baseline is already an instance-priced run of the same players
local instanceRun = if weaponPlayers == mobPlayers then baseline else Sim.run(data, weaponPlayers, ASSUMPTIONS.DAYS)
print(Sim.formatWeapons(data, Sim.compareWeapons(catalogRun, instanceRun), weaponPlayers, ASSUMPTIONS.DAYS))
print("")
print(Sim.formatFocused(data, Sim.runFocused(data, ASSUMPTIONS.FOCUS_PLAYERS, ASSUMPTIONS.DAYS), report))
print("")
local removed = Sim.run(Sim.withContracts(data), players, ASSUMPTIONS.DAYS)
local prices = Sim.contractPrices(data, report, removed)
local swapped = Sim.run(Sim.withContracts(data, prices), players, ASSUMPTIONS.DAYS)
print(Sim.formatContracts(data, prices, Sim.compareContracts(report, swapped), players, ASSUMPTIONS.DAYS))
print("")
local salvageShare = ASSUMPTIONS.SALVAGE_SHARE
local salvaged = Sim.run(Sim.withSalvage(data, salvageShare), players, ASSUMPTIONS.DAYS)
print(Sim.formatSalvage(Sim.compareSalvage(report, salvaged), salvageShare, players, ASSUMPTIONS.DAYS))
print("")
local tiered = Sim.run(Sim.withBossTiers(data), players, ASSUMPTIONS.DAYS)
print(Sim.formatBossTiers(data, Sim.compareBossTiers(report, tiered), players, ASSUMPTIONS.DAYS))
print("")
print(
	Sim.formatTiers(
		Sim.runTiers(
			data,
			ASSUMPTIONS.TIER_PLAYERS,
			ASSUMPTIONS.TIER_OFFSET_PLAYERS,
			ASSUMPTIONS.DAYS,
			ASSUMPTIONS.TIER_OFFSETS
		)
	)
)
print("")
print(
	Sim.formatMatrix(
		Sim.compareMatrix(
			Sim.runMatrix(
				Sim.withContracts(data, prices),
				ASSUMPTIONS.MATRIX_PLAYERS,
				ASSUMPTIONS.DAYS,
				ASSUMPTIONS.MATRIX_CLASSES
			)
		)
	)
)
return nil
