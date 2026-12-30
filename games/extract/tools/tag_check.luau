--!strict
-- Offline validator for the tag registry (spec 01 section 5.2).
-- Runs format, references, structure, swaps, sources, undead and privacy,
-- plus the ledger comparison. Coverage is enforced for items, gear bases and
-- Personal Realm builds (OT-455) and for enemies, regions and non-test
-- contracts (OT-457). It also checks the region genre mirror against each
-- map's manifest and validates the consumer data shapes: regional material
-- preferences (section 6.2), prestige bonus targets (section 6.4) and tagged
-- defeat goals (section 6.3). Carrier checks (every active tag is carried) run too.
-- CLI (from the repo root): lune run games/extract/tools/tag_check.luau
-- As a module (tests): luau.load(source)("module") returns the Check table.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")

local asModule = select("#", ...) > 0 and (...) == "module"

local GAME = "games/extract"
local SHARED = GAME .. "/shared/src/shared/"
local SERVER = GAME .. "/shared/src/server/"
local MAPS = GAME .. "/places/maps/"

local function loadModule(path: string, env: { [string]: any }?): any
	local src = fs.readFile(path)
	return luau.load(src, { debugName = path, environment = env })()
end

-- A module that requires siblings by script.Parent name, with those siblings supplied.
local function loadWith(path: string, deps: { [string]: any }): any
	local names: { [string]: string } = {}
	for name in deps do
		names[name] = name
	end
	return loadModule(path, {
		script = { Parent = names },
		require = function(name: string): any
			return deps[name] or error(`{path} requires an unknown module {tostring(name)}`)
		end,
	})
end

local function sortedFiles(dir: string): { string }
	local out: { string } = {}
	for _, name in fs.readDir(dir) do
		if string.sub(name, -5) == ".luau" then
			table.insert(out, name)
		end
	end
	table.sort(out)
	return out
end

local function count(map: { [any]: any }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

local Check = {}

-- The D204 prestige effects (spec 01 section 6.4). FP is never an allowed effect.
Check.PrestigeEffects = table.freeze({ "xp", "skill_xp", "material_yield", "credits", "combat_stat" })
-- source.* tags tied to one place: they may enter only the pool their sourceRef names.
local PLACE_SOURCES: { [string]: string } = {
	["source.region"] = "region",
	["source.mob"] = "enemy",
	["source.boss"] = "enemy",
}

-- Every catalog the registry covers, built from the game's own data.
function Check.catalogs(): { [string]: any }
	local ItemDb = loadModule(SHARED .. "ItemDb.luau")
	local GearSlots = loadWith(SHARED .. "GearSlots.luau", { GearAffixes = loadModule(SHARED .. "GearAffixes.luau") })
	local BaseRules = loadWith(SHARED .. "BaseRules.luau", { PlotState = loadModule(SHARED .. "PlotState.luau") })
	local TagData = loadModule(SHARED .. "TagData.luau")

	local builds: { [string]: any } = {}
	for _, upgrade in BaseRules.Upgrades do
		builds[`{upgrade.action}:{upgrade.id}`] = upgrade
	end
	local gearBases: { [string]: any } = {}
	for _, bases in GearSlots.Bases do
		for _, base in bases do
			gearBases[base.id] = base
		end
	end

	-- Enemies: every mob (tier.mob is derived from the folder) and every killer archetype.
	local enemies: { [string]: any } = {}
	for _, file in sortedFiles(SHARED .. "Mobs") do
		local mob = loadModule(SHARED .. "Mobs/" .. file)
		enemies[mob.id] = { id = mob.id, genres = mob.genres, mob = true }
	end
	for _, file in sortedFiles(SHARED .. "Killers") do
		local killer = loadModule(SHARED .. "Killers/" .. file)
		enemies[killer.id] = { id = killer.id, genres = killer.genres }
	end

	-- Regions: the ids MapList lists for its maps (genre comes from TagData.regionGenre).
	local regions: { [string]: any } = {}
	for _, entry in loadModule(SHARED .. "MapList.luau") do
		for _, regionId in entry.regions or { entry.id } do
			regions[regionId] = { id = regionId }
		end
	end

	-- Realms: the five in the genre-to-Realm map.
	local realms: { [string]: any } = {}
	for _, realmTag in TagData.realmOf do
		local id = string.sub(realmTag, 7)
		realms[id] = { id = id }
	end

	-- Factions, and contracts taking their genre from their faction (spec 01 section 3.6).
	local factions: { [string]: any } = {}
	for _, file in sortedFiles(SHARED .. "Factions") do
		local faction = loadModule(SHARED .. "Factions/" .. file)
		factions[faction.id] = { id = faction.id, genre = faction.genre }
	end
	local quests: { [string]: any } = {}
	for _, file in sortedFiles(SHARED .. "Quests/contracts") do
		local pool = loadModule(SHARED .. "Quests/contracts/" .. file)
		for _, c in pool.contracts do
			local faction = factions[c.faction]
			quests[c.id] = {
				id = c.id,
				tier = c.tier,
				kind = c.kind,
				genre = if faction then faction.genre else nil,
				testOnly = pool.testOnly == true,
			}
		end
	end

	local ClassKits = loadModule(SHARED .. "ClassKits.luau")
	local classes: { [string]: any } = {}
	for _, id in ClassKits.Ids do
		classes[id] = { id = id, genre = ClassKits.Kits[id].genre }
	end
	local skills: { [string]: any } = {}
	for _, id in loadModule(SHARED .. "SkillLevels.luau").Ids do
		skills[id] = { id = id }
	end

	return {
		item = ItemDb.ById,
		gear = gearBases,
		build = builds,
		enemy = enemies,
		region = regions,
		realm = realms,
		quest = quests,
		faction = factions,
		class = classes,
		skill = skills,
	}
end

-- The region genre mirror (TagData.regionGenre) against every map manifest's regions.
function Check.regionGenreProblems(data: any): { string }
	local problems: { string } = {}
	local seen: { [string]: string } = {}
	for _, entry in loadModule(SHARED .. "MapList.luau") do
		local path = MAPS .. entry.id .. "/src/map/Manifest.luau"
		local ok, manifest = pcall(loadModule, path)
		if not ok or type(manifest) ~= "table" or type(manifest.regions) ~= "table" then
			table.insert(problems, `region genre: cannot read the regions of {path}`)
			continue
		end
		for _, region in manifest.regions do
			seen[region.id] = region.genre
		end
		for _, regionId in entry.regions or { entry.id } do
			local want = seen[regionId]
			local have = if type(data.regionGenre) == "table" then data.regionGenre[regionId] else nil
			if want == nil then
				table.insert(problems, `region genre: {regionId} is not in {path}`)
			elseif have ~= want then
				table.insert(
					problems,
					`region genre: {regionId} mirrors {tostring(have)} but its manifest says {tostring(want)}`
				)
			end
		end
	end
	if type(data.regionGenre) == "table" then
		for regionId in data.regionGenre do
			if seen[regionId] == nil then
				table.insert(problems, `region genre: {regionId} is mirrored but no listed map has it`)
			end
		end
	end
	table.sort(problems)
	return problems
end

local function isPositive(n: any): boolean
	return type(n) == "number" and n > 0 and n < math.huge
end

local function isWholePositive(n: any): boolean
	return isPositive(n) and n % 1 == 0
end

-- Regional material preferences (section 6.2): { [regionId] = { { query, weight } } }.
-- Each query is a valid item query that matches something, each weight is positive, and a
-- source.region, source.mob or source.boss material enters only the region its sourceRef names
-- (mob and boss materials never enter a region pool). Returns the problems and each region's
-- pool expanded into exact item rows in ID order.
function Check.regionalPreferences(
	registry: any,
	data: any,
	prefs: any,
	regions: { [string]: any }
): ({ string }, { [string]: { { id: string, weight: number } } })
	local problems: { string } = {}
	local pools: { [string]: { { id: string, weight: number } } } = {}
	if type(prefs) ~= "table" then
		return { "preferences: regionalPreferences must be a table" }, pools
	end
	local assignItems = if type(data) == "table" and type(data.assign) == "table" then data.assign.item else nil
	for regionId, list in prefs do
		if type(regionId) ~= "string" or regions[regionId] == nil then
			table.insert(problems, `preferences: unknown region {tostring(regionId)}`)
			continue
		end
		if type(list) ~= "table" or count(list) ~= #list then
			table.insert(problems, `preferences: {regionId} must be a list`)
			continue
		end
		local weights: { [string]: number } = {}
		for index, pref in list do
			local where = `preferences: {regionId} #{index}`
			if type(pref) ~= "table" then
				table.insert(problems, `{where} is not a table`)
				continue
			end
			if not isPositive(pref.weight) then
				table.insert(problems, `{where} needs a positive weight`)
			end
			local query = pref.query
			if type(query) ~= "table" or query.type ~= "item" then
				table.insert(problems, `{where} needs an item query`)
				continue
			end
			local ok, err = registry.validateQuery(query)
			if not ok then
				table.insert(problems, `{where} has an invalid query: {tostring(err)}`)
				continue
			end
			local matched = registry.select(query)
			if #matched == 0 then
				table.insert(problems, `{where} matches no item`)
			end
			for _, itemId in matched do
				for sourceTag, refType in PLACE_SOURCES do
					if registry.has("item", itemId, sourceTag) then
						local entry = if type(assignItems) == "table" then assignItems[itemId] else nil
						local ref = if type(entry) == "table" then entry.sourceRef else nil
						local allowed = refType == "region"
							and type(ref) == "table"
							and ref.type == "region"
							and ref.id == regionId
						if not allowed then
							table.insert(problems, `{where} would add {itemId} ({sourceTag}) outside its source`)
						end
					end
				end
				if isPositive(pref.weight) then
					weights[itemId] = (weights[itemId] or 0) + pref.weight
				end
			end
		end
		local ids: { string } = {}
		for itemId in weights do
			table.insert(ids, itemId)
		end
		table.sort(ids)
		local rows: { { id: string, weight: number } } = {}
		for _, itemId in ids do
			table.insert(rows, { id = itemId, weight = weights[itemId] })
		end
		pools[regionId] = rows
	end
	table.sort(problems)
	return problems, pools
end

-- A prestige bonus (section 6.4): { id, effect, target? }. The effect is one of the D204 list,
-- never FP, and the optional target is a valid query that does not select factions.
function Check.prestigeTarget(registry: any, bonus: any): { string }
	if type(bonus) ~= "table" then
		return { "prestige: a bonus must be a table" }
	end
	local problems: { string } = {}
	local name = if type(bonus.id) == "string" and bonus.id ~= "" then bonus.id else "?"
	if name == "?" then
		table.insert(problems, "prestige: a bonus needs an id")
	end
	if type(bonus.effect) ~= "string" or not table.find(Check.PrestigeEffects, bonus.effect) then
		table.insert(problems, `prestige: {name} has an effect outside the allowed list ({tostring(bonus.effect)})`)
	end
	if bonus.target ~= nil then
		local ok, err = registry.validateQuery(bonus.target)
		if not ok then
			table.insert(problems, `prestige: {name} has an invalid target: {tostring(err)}`)
		elseif bonus.target.type == "faction" then
			table.insert(problems, `prestige: {name} targets factions, which would touch FP`)
		end
	end
	return problems
end

-- A tagged defeat goal (section 6.3): { query, count }. The query is a valid enemy query that
-- matches at least one countable enemy; internal.noncounting enemies never count. While the
-- D284 switch is off (opts.mobKillsCount ~= true), a goal that matches any tier.mob enemy fails.
-- Pass the server view (registry.withInternal) so noncounting enemies are known.
function Check.defeatGoal(registry: any, goal: any, opts: any?): { string }
	if type(goal) ~= "table" then
		return { "defeat goal: a goal must be a table" }
	end
	local problems: { string } = {}
	if not isWholePositive(goal.count) then
		table.insert(problems, "defeat goal: needs a whole count above 0")
	end
	local query = goal.query
	if type(query) ~= "table" or query.type ~= "enemy" then
		table.insert(problems, "defeat goal: needs an enemy query")
		return problems
	end
	local ok, err = registry.validateQuery(query)
	if not ok then
		table.insert(problems, `defeat goal: invalid query: {tostring(err)}`)
		return problems
	end
	local mobKillsCount = type(opts) == "table" and opts.mobKillsCount == true
	local countable = 0
	for _, enemyId in registry.select(query) do
		if registry.has("enemy", enemyId, "internal.noncounting") then
			continue
		end
		countable += 1
		if not mobKillsCount and registry.has("enemy", enemyId, "tier.mob") then
			table.insert(
				problems,
				`defeat goal: matches the mob {enemyId}; mob kills count only after the quest rework (D284)`
			)
		end
	end
	if countable == 0 then
		table.insert(problems, "defeat goal: matches no countable enemy")
	end
	table.sort(problems)
	return problems
end

-- Every check over the real data. Returns the problems and a summary for the CLI.
function Check.run(): ({ string }, { [string]: number })
	local TagData = loadModule(SHARED .. "TagData.luau")
	local TagRegistry = loadModule(SHARED .. "TagRegistry.luau")
	local InternalTagData = loadModule(SERVER .. "InternalTagData.luau")
	local catalogs = Check.catalogs()

	local problems: { string } = {}
	-- Every type is assigned now, so every active tag must have a carrier (usefulness).
	local options = { internalData = InternalTagData, checkCoverage = true, checkCarriers = true }
	for _, problem in TagRegistry.validate(TagData, catalogs, options) do
		table.insert(problems, problem)
	end
	for _, problem in Check.regionGenreProblems(TagData) do
		table.insert(problems, problem)
	end
	local registry = TagRegistry.build(TagData, catalogs)
	for _, problem in Check.regionalPreferences(registry, TagData, TagData.regionalPreferences, catalogs.region) do
		table.insert(problems, problem)
	end

	-- Ledger: one id per line, sorted, exactly the issued ids.
	local ledgerPath = GAME .. "/tests/fixtures/tag_ledger.txt"
	local issued: { [string]: boolean } = {}
	for id in TagData.tags do
		issued[id] = true
	end
	for id in InternalTagData.tags do
		issued[id] = true
	end
	local ledgerSeen: { [string]: boolean } = {}
	local ledgerLines: { string } = {}
	local okRead, raw = pcall(fs.readFile, ledgerPath)
	if not okRead then
		table.insert(problems, "ledger: cannot read " .. ledgerPath)
	else
		for line in string.gmatch(raw, "[^\n]+") do
			local trimmed = string.match(line, "^%s*(.-)%s*$") :: string
			if trimmed ~= "" then
				if ledgerSeen[trimmed] then
					table.insert(problems, `ledger: duplicate line {trimmed}`)
				end
				ledgerSeen[trimmed] = true
				table.insert(ledgerLines, trimmed)
			end
		end
		for i = 2, #ledgerLines do
			if ledgerLines[i] < ledgerLines[i - 1] then
				table.insert(problems, "ledger: lines are not in ascending order")
				break
			end
		end
		for id in issued do
			if not ledgerSeen[id] then
				table.insert(problems, `ledger: missing issued tag {id}`)
			end
		end
		for id in ledgerSeen do
			if not issued[id] then
				table.insert(problems, `ledger: line {id} is not an issued tag`)
			end
		end
	end

	table.sort(problems)
	local summary: { [string]: number } = {
		public = count(TagData.tags),
		internal = count(InternalTagData.tags),
		ledger = #ledgerLines,
	}
	for typeName, catalog in catalogs do
		summary[typeName] = count(catalog)
	end
	return problems, summary
end

if asModule then
	return Check
end

local problems, summary = Check.run()
if #problems > 0 then
	for _, problem in problems do
		print("FAIL " .. problem)
	end
	print(`tag_check: {#problems} problem(s)`)
	process.exit(1)
end

print(`tag_check: ok ({summary.public} public tags, {summary.internal} internal tags, {summary.ledger} ledger lines)`)
print(
	`tag_check: coverage ok ({summary.item} items, {summary.gear} gear bases, {summary.build} builds, `
		.. `{summary.enemy} enemies, {summary.region} regions, {summary.quest} contracts)`
)
print("tag_check: every active tag has a carrier; region genres match the manifests; regional preferences valid")
process.exit(0)
return nil
