--!strict
-- Universal tag registry: indexing, derivation, inheritance, queries and
-- the legacy genre adapter (spec 01 sections 4 and 5). Pure: the data and
-- the catalogs are passed to build, so tests can load this with no game.
local TagRegistry = {}

local TYPE_LIST = {
	"item",
	"gear",
	"build",
	"recipe",
	"enemy",
	"region",
	"realm",
	"quest",
	"faction",
	"class",
	"skill",
	"lore",
}
local KNOWN_TYPES: { [string]: boolean } = {}
for _, name in TYPE_LIST do
	KNOWN_TYPES[name] = true
end
local RARITIES: { [string]: boolean } = {
	common = true,
	uncommon = true,
	rare = true,
	epic = true,
	legendary = true,
}
local GENRE_NAMES: { [string]: boolean } = {
	horror = true,
	western = true,
	postapoc = true,
	cartoon = true,
	fantasy = true,
	scifi = true,
	cyberpunk = true,
}
local LEGACY_GENRES = { "horror", "western", "postapoc", "cartoon", "fantasy" }
local QUEST_TIER: { [string]: string } = { daily = "quest.daily", weekly = "quest.weekly", line = "quest.side" }
local QUEST_KIND: { [string]: string } = {
	eliminate = "quest.fight",
	capture = "quest.hold",
	survive = "quest.survive",
	defend = "quest.defend",
	escort = "quest.escort",
	scavenge = "quest.gather",
}
local EMPTY: { string } = table.freeze({})

local function familyOf(id: string): string?
	local dot = string.find(id, ".", 1, true)
	if not dot then
		return nil
	end
	return string.sub(id, 1, dot - 1)
end

local function isIdFormat(id: any): boolean
	return type(id) == "string" and #id <= 40 and string.match(id, "^[a-z][a-z0-9_]*%.[a-z][a-z0-9_]*$") ~= nil
end

local function contains(list: any, value: string): boolean
	if type(list) ~= "table" then
		return false
	end
	for _, item in list do
		if item == value then
			return true
		end
	end
	return false
end

local function sortedList(set: { [string]: boolean }): { string }
	local out: { string } = {}
	for key in set do
		table.insert(out, key)
	end
	table.sort(out)
	return out
end

local function frozenList(set: { [string]: boolean }): { string }
	return table.freeze(sortedList(set))
end

local function assignTagsOf(entry: any): { string }
	local out: { string } = {}
	if type(entry) ~= "table" then
		return out
	end
	local tags = entry.tags
	if type(tags) == "table" then
		for _, id in tags do
			if type(id) == "string" then
				table.insert(out, id)
			end
		end
	elseif entry[1] ~= nil then
		for _, id in entry do
			if type(id) == "string" then
				table.insert(out, id)
			end
		end
	end
	return out
end

local function normalizeCatalogs(catalogs: any): ({ [string]: { [string]: any } }, { [string]: boolean })
	local out: { [string]: { [string]: any } } = {}
	local supplied: { [string]: boolean } = {}
	for _, typeName in TYPE_LIST do
		out[typeName] = {}
	end
	if type(catalogs) ~= "table" then
		return out, supplied
	end
	for _, typeName in TYPE_LIST do
		local raw = catalogs[typeName]
		if type(raw) == "table" then
			supplied[typeName] = true
			local byId = raw
			if type(raw.ById) == "table" then
				byId = raw.ById
			end
			for key, entry in byId do
				if type(key) == "string" and type(entry) == "table" then
					out[typeName][key] = entry
				elseif type(key) == "number" and type(entry) == "table" and type(entry.id) == "string" then
					out[typeName][entry.id] = entry
				elseif type(key) == "number" and type(entry) == "string" then
					out[typeName][entry] = { id = entry }
				end
			end
			if typeName == "gear" and type(raw.Bases) == "table" then
				for _, bases in raw.Bases do
					if type(bases) == "table" then
						for _, base in bases do
							if type(base) == "table" and type(base.id) == "string" then
								out[typeName][base.id] = base
							end
						end
					end
				end
			end
		end
	end
	return out, supplied
end

local function genreNamesOf(data: any, typeName: string, id: string, entry: any): { string }
	local names: { string } = {}
	if type(entry) == "table" then
		if type(entry.genres) == "table" then
			for _, name in entry.genres do
				if type(name) == "string" then
					table.insert(names, name)
				end
			end
		elseif type(entry.genre) == "string" then
			table.insert(names, entry.genre)
		end
	end
	if #names == 0 and typeName == "region" and type(data) == "table" and type(data.regionGenre) == "table" then
		local mirrored = data.regionGenre[id]
		if type(mirrored) == "string" then
			table.insert(names, mirrored)
		end
	end
	return names
end

-- Derived tags for one catalog entry. tagsMap gates every addition, so a
-- derived tag only appears when it is active and allowed on this type.
local function derivedFor(
	data: any,
	tagsMap: { [string]: any },
	typeName: string,
	id: string,
	entry: any,
	authored: { [string]: boolean }
): { [string]: boolean }
	local derived: { [string]: boolean } = {}
	local function add(tagId: string)
		local def = tagsMap[tagId]
		if def and def.status == "active" and contains(def.types, typeName) then
			derived[tagId] = true
		end
	end
	if type(entry) ~= "table" then
		return derived
	end
	if type(entry.rarity) == "string" and RARITIES[entry.rarity] then
		add("rarity." .. entry.rarity)
	end
	for _, name in genreNamesOf(data, typeName, id, entry) do
		if name == "all" then
			add("genre.all")
		elseif GENRE_NAMES[name] then
			add("genre." .. name)
			if type(data) == "table" and type(data.realmOf) == "table" then
				local realmTag = data.realmOf[name]
				if type(realmTag) == "string" then
					add(realmTag)
				end
			end
		end
	end
	if typeName == "realm" then
		add("realm." .. id)
		if type(data) == "table" and type(data.realmOf) == "table" then
			for genreName, realmTag in data.realmOf do
				if realmTag == "realm." .. id then
					add("genre." .. genreName)
				end
			end
		end
	end
	if typeName == "lore" and type(entry.realm) == "string" then
		local realm = entry.realm
		add(if string.sub(realm, 1, 6) == "realm." then realm else "realm." .. realm)
	end
	local hasUse = false
	for authoredId in authored do
		if familyOf(authoredId) == "use" then
			hasUse = true
			break
		end
	end
	if not hasUse then
		if typeName == "gear" then
			add("use.gear")
		elseif typeName == "item" then
			local use = entry.use
			if entry.category == "weapon" then
				add("use.gear")
			elseif
				entry.category == "consumable"
				or entry.category == "supply"
				or use == "heal"
				or use == "battery"
				or use == "stamina"
			then
				add("use.consumable")
			elseif entry.category == "component" then
				add("use.material")
			elseif entry.category == "quest_item" then
				add("use.quest")
			else
				add("use.loot")
			end
		end
	end
	if typeName == "enemy" then
		if type(entry.tier) == "string" and string.sub(entry.tier, 1, 5) ~= "tier." then
			add("tier." .. entry.tier)
		elseif type(entry.tier) == "string" then
			add(entry.tier)
		elseif entry.kind == "mob" or entry.mob == true then
			add("tier.mob")
		end
	end
	if typeName == "quest" then
		if type(entry.tier) == "string" and QUEST_TIER[entry.tier] then
			add(QUEST_TIER[entry.tier])
		end
		if type(entry.kind) == "string" and QUEST_KIND[entry.kind] then
			add(QUEST_KIND[entry.kind])
		end
	end
	return derived
end

local function recipeOutput(entry: any, assignEntry: any): (string?, string?)
	local raw: any = nil
	if type(assignEntry) == "table" and assignEntry.output ~= nil then
		raw = assignEntry.output
	elseif type(entry) == "table" then
		raw = entry.output
	end
	if type(raw) == "string" then
		local colon = string.find(raw, ":", 1, true)
		if colon then
			return string.sub(raw, 1, colon - 1), string.sub(raw, colon + 1)
		end
		return nil, nil
	elseif type(raw) == "table" then
		local outType = raw.type
		local outId = raw.id
		if type(outType) == "string" and type(outId) == "string" then
			return outType, outId
		end
	end
	return nil, nil
end

local function fromLegacyGenres(entry: any): { string }
	if type(entry) ~= "table" then
		return table.freeze({ "genre.all" })
	end
	local set: { [string]: boolean } = {}
	if entry.genres ~= nil then
		if type(entry.genres) == "table" then
			for _, name in entry.genres do
				if name == "all" then
					set["genre.all"] = true
				elseif type(name) == "string" and GENRE_NAMES[name] then
					set["genre." .. name] = true
				end
			end
		end
		return frozenList(set)
	elseif type(entry.genre) == "string" then
		local name = entry.genre
		if name == "all" then
			set["genre.all"] = true
		elseif GENRE_NAMES[name] then
			set["genre." .. name] = true
		end
		return frozenList(set)
	end
	return table.freeze({ "genre.all" })
end
TagRegistry.fromLegacyGenres = fromLegacyGenres

local function buildInternal(data: any, catalogs: any, allowInternal: boolean): { [string]: any }
	local tagsMap: { [string]: any } = {}
	if type(data) == "table" and type(data.tags) == "table" then
		for id, def in data.tags do
			if type(id) == "string" and type(def) == "table" then
				if allowInternal or familyOf(id) ~= "internal" then
					local typesCopy: { string } = {}
					if type(def.types) == "table" then
						for _, t in def.types do
							if type(t) == "string" then
								table.insert(typesCopy, t)
							end
						end
					end
					local consumersCopy: { string } = {}
					if type(def.consumers) == "table" then
						for _, c in def.consumers do
							if type(c) == "string" then
								table.insert(consumersCopy, c)
							end
						end
					end
					tagsMap[id] = table.freeze({
						label = def.label,
						description = def.description,
						types = table.freeze(typesCopy),
						consumers = table.freeze(consumersCopy),
						status = def.status,
					})
				end
			end
		end
	end
	local entries, supplied = normalizeCatalogs(catalogs)
	local assignMap: { [string]: { [string]: any } } = {}
	for _, typeName in TYPE_LIST do
		assignMap[typeName] = {}
		if type(data) == "table" and type(data.assign) == "table" and type(data.assign[typeName]) == "table" then
			for id, entry in data.assign[typeName] do
				if type(id) == "string" then
					assignMap[typeName][id] = entry
				end
			end
		end
	end
	local idsByType: { [string]: { string } } = {}
	local effective: { [string]: { [string]: { list: { string }, set: { [string]: boolean } } } } = {}
	local authoredBy: { [string]: { [string]: { [string]: boolean } } } = {}
	for _, typeName in TYPE_LIST do
		local idSet: { [string]: boolean } = {}
		for id in entries[typeName] do
			idSet[id] = true
		end
		-- Where a type's catalog is supplied, only catalog content is indexed; an
		-- assignment to missing content is a validation error, not a new entry.
		if not supplied[typeName] then
			for id in assignMap[typeName] do
				idSet[id] = true
			end
		end
		local sorted = sortedList(idSet)
		idsByType[typeName] = sorted
		effective[typeName] = {}
		authoredBy[typeName] = {}
		for _, id in sorted do
			local authored: { [string]: boolean } = {}
			for _, tagId in assignTagsOf(assignMap[typeName][id]) do
				local def = tagsMap[tagId]
				if def and def.status == "active" and contains(def.types, typeName) then
					authored[tagId] = true
				end
			end
			authoredBy[typeName][id] = authored
			local set: { [string]: boolean } = {}
			for tagId in authored do
				set[tagId] = true
			end
			for tagId in derivedFor(data, tagsMap, typeName, id, entries[typeName][id], authored) do
				set[tagId] = true
			end
			effective[typeName][id] = { list = sortedList(set), set = set }
		end
	end
	-- One inheritance step: a recipe takes its output's authored material
	-- tags and the output's rarity tag, and nothing else.
	for _, id in idsByType.recipe do
		local outType, outId = recipeOutput(entries.recipe[id], assignMap.recipe[id])
		if outType and outId and outType ~= "recipe" and KNOWN_TYPES[outType] and effective[outType][outId] then
			local set = effective.recipe[id].set
			for tagId in authoredBy[outType][outId] do
				if familyOf(tagId) == "material" then
					local def = tagsMap[tagId]
					if def and def.status == "active" and contains(def.types, "recipe") then
						set[tagId] = true
					end
				end
			end
			for tagId in effective[outType][outId].set do
				if familyOf(tagId) == "rarity" then
					local def = tagsMap[tagId]
					if def and def.status == "active" and contains(def.types, "recipe") then
						set[tagId] = true
					end
				end
			end
			effective.recipe[id].list = sortedList(set)
		end
	end
	for _, typeName in TYPE_LIST do
		for _, id in idsByType[typeName] do
			effective[typeName][id].list = table.freeze(effective[typeName][id].list)
		end
	end

	local registry: { [string]: any } = {}

	local function validateQuery(query: any): (boolean, string?)
		if type(query) ~= "table" then
			return false, "query must be a table"
		end
		local qtype = query.type
		if type(qtype) ~= "string" or not KNOWN_TYPES[qtype] then
			return false, "query type is missing or unknown"
		end
		local function clause(name: string): ({ string }?, string?)
			local raw = query[name]
			if raw == nil then
				return nil, nil
			end
			if type(raw) ~= "table" then
				return nil, `query {name} must be a list of tag ids`
			end
			local out: { string } = {}
			local count = 0
			for key, value in raw do
				count += 1
				if type(key) ~= "number" or key % 1 ~= 0 or key < 1 or key > #raw then
					return nil, `query {name} must be a list of tag ids`
				end
				if type(value) ~= "string" then
					return nil, `query {name} must be a list of tag ids`
				end
				table.insert(out, value)
			end
			if count ~= #raw then
				return nil, `query {name} must be a list of tag ids`
			end
			return out, nil
		end
		local all, errAll = clause("all")
		if errAll then
			return false, errAll
		end
		local anyOf, errAny = clause("any")
		if errAny then
			return false, errAny
		end
		local noneOf, errNone = clause("none")
		if errNone then
			return false, errNone
		end
		local hasClause = (all ~= nil and #all > 0) or (anyOf ~= nil and #anyOf > 0) or (noneOf ~= nil and #noneOf > 0)
		if query.everything == true then
			if hasClause then
				return false, "everything cannot be combined with tag clauses"
			end
			return true, nil
		end
		if query.everything ~= nil and query.everything ~= false then
			return false, "everything must be true when given"
		end
		if not hasClause then
			return false, "empty query"
		end
		for _, list in { all, anyOf, noneOf } do
			if list then
				for _, tagId in list do
					local def = tagsMap[tagId]
					if not def then
						return false, `unknown tag {tagId}`
					end
					if def.status ~= "active" then
						return false, `tag {tagId} is not active`
					end
					if not contains(def.types, qtype) then
						return false, `tag {tagId} is not allowed on {qtype}`
					end
				end
			end
		end
		return true, nil
	end

	local function matches(typeName: any, id: any, query: any): boolean
		if type(typeName) ~= "string" or type(id) ~= "string" or not KNOWN_TYPES[typeName] then
			return false
		end
		local eff = effective[typeName][id]
		if not eff then
			return false
		end
		if type(query) == "table" and query.type ~= nil and query.type ~= typeName then
			return false
		end
		local ok = validateQuery(query)
		if not ok then
			return false
		end
		if query.everything == true then
			return true
		end
		for _, tagId in query.all or {} do
			if not eff.set[tagId] then
				return false
			end
		end
		local anyOf = query.any
		if type(anyOf) == "table" and #anyOf > 0 then
			local found = false
			for _, tagId in anyOf do
				if eff.set[tagId] then
					found = true
					break
				end
			end
			if not found then
				return false
			end
		end
		for _, tagId in query.none or {} do
			if eff.set[tagId] then
				return false
			end
		end
		return true
	end

	registry.get = function(tagId: any): any
		if type(tagId) ~= "string" then
			return nil
		end
		return tagsMap[tagId]
	end
	registry.tagsOf = function(typeName: any, id: any): { string }
		if type(typeName) ~= "string" or type(id) ~= "string" or not KNOWN_TYPES[typeName] then
			return EMPTY
		end
		local eff = effective[typeName][id]
		return if eff then eff.list else EMPTY
	end
	registry.has = function(typeName: any, id: any, tagId: any): boolean
		if type(typeName) ~= "string" or type(id) ~= "string" or type(tagId) ~= "string" then
			return false
		end
		if not KNOWN_TYPES[typeName] then
			return false
		end
		local eff = effective[typeName][id]
		return eff ~= nil and eff.set[tagId] == true
	end
	registry.matches = matches
	registry.validateQuery = validateQuery
	registry.select = function(query: any): { string }
		local ok = validateQuery(query)
		if not ok then
			return EMPTY
		end
		local qtype = query.type
		if query.everything == true then
			local copy: { string } = {}
			for _, id in idsByType[qtype] do
				table.insert(copy, id)
			end
			return table.freeze(copy)
		end
		local out: { string } = {}
		for _, id in idsByType[qtype] do
			if matches(qtype, id, query) then
				table.insert(out, id)
			end
		end
		return table.freeze(out)
	end
	registry.forInstance = function(typeName: any, id: any, rarity: any): { string }
		local base = registry.tagsOf(typeName, id)
		if #base == 0 or type(rarity) ~= "string" then
			return base
		end
		local name: string? = nil
		if RARITIES[rarity] then
			name = rarity
		elseif string.sub(rarity, 1, 7) == "rarity." and RARITIES[string.sub(rarity, 8)] then
			name = string.sub(rarity, 8)
		end
		if not name then
			return base
		end
		local def = tagsMap["rarity." .. name]
		if not def or not contains(def.types, typeName) then
			return base
		end
		local set: { [string]: boolean } = {}
		for _, tagId in base do
			if familyOf(tagId) ~= "rarity" then
				set[tagId] = true
			end
		end
		set["rarity." .. name] = true
		return frozenList(set)
	end
	registry.fromLegacyGenres = fromLegacyGenres
	registry.toLegacyGenres = function(typeName: any, id: any): { string }?
		if type(typeName) ~= "string" or type(id) ~= "string" or not KNOWN_TYPES[typeName] then
			return nil
		end
		local eff = effective[typeName][id]
		if not eff then
			return nil
		end
		if eff.set["genre.scifi"] or eff.set["genre.cyberpunk"] then
			return nil
		end
		if eff.set["genre.all"] then
			return table.freeze({ "all" })
		end
		local set: { [string]: boolean } = {}
		for _, genre in LEGACY_GENRES do
			if eff.set["genre." .. genre] then
				set[genre] = true
			end
		end
		if next(set) == nil then
			return table.freeze({ "all" })
		end
		return frozenList(set)
	end
	registry.withInternal = function(internalData: any): { [string]: any }
		local merged: { [string]: any } = {
			families = {},
			consumers = {},
			tags = {},
			realmOf = if type(data) == "table" then data.realmOf else nil,
			regionGenre = if type(data) == "table" then data.regionGenre else nil,
			assign = {},
		}
		if type(data) == "table" then
			for key, value in data.families or {} do
				merged.families[key] = value
			end
			for key, value in data.consumers or {} do
				merged.consumers[key] = value
			end
			for key, value in data.tags or {} do
				merged.tags[key] = value
			end
			for _, typeName in TYPE_LIST do
				merged.assign[typeName] = {}
				if type(data.assign) == "table" and type(data.assign[typeName]) == "table" then
					for id, entry in data.assign[typeName] do
						merged.assign[typeName][id] = entry
					end
				end
			end
		end
		if type(internalData) == "table" then
			for key, value in internalData.families or {} do
				merged.families[key] = value
			end
			for key, value in internalData.consumers or {} do
				merged.consumers[key] = value
			end
			for key, value in internalData.tags or {} do
				merged.tags[key] = value
			end
			if type(internalData.assign) == "table" then
				for _, typeName in TYPE_LIST do
					if type(internalData.assign[typeName]) == "table" then
						for id, entry in internalData.assign[typeName] do
							local existing = merged.assign[typeName][id]
							if existing == nil then
								merged.assign[typeName][id] = entry
							else
								local combined: { string } = {}
								local seen: { [string]: boolean } = {}
								for _, tagId in assignTagsOf(existing) do
									if not seen[tagId] then
										seen[tagId] = true
										table.insert(combined, tagId)
									end
								end
								for _, tagId in assignTagsOf(entry) do
									if not seen[tagId] then
										seen[tagId] = true
										table.insert(combined, tagId)
									end
								end
								merged.assign[typeName][id] = { tags = combined }
							end
						end
					end
				end
			end
		end
		return buildInternal(merged, catalogs, true)
	end
	return table.freeze(registry)
end

function TagRegistry.build(data: any, catalogs: any): { [string]: any }
	return buildInternal(data, catalogs, false)
end

-- Offline validation (spec 01 section 5.2). Returns a sorted list of
-- problems; an empty list means the data passes. Coverage and carrier
-- checks only run when the caller opts in, so data with no assignments
-- yet does not fail on unassigned content.
function TagRegistry.validate(data: any, catalogs: any, opts: any): { string }
	local problems: { string } = {}
	local seenProblems: { [string]: boolean } = {}
	local function add(problem: string)
		if not seenProblems[problem] then
			seenProblems[problem] = true
			table.insert(problems, problem)
		end
	end
	if type(data) ~= "table" then
		return { "format: tag data must be a table" }
	end
	local checkCoverage = type(opts) == "table" and opts.checkCoverage == true
	local checkCarriers = type(opts) == "table" and opts.checkCarriers == true
	local internalData = if type(opts) == "table" then opts.internalData else nil
	local families = if type(data.families) == "table" then data.families else {}
	local consumers = if type(data.consumers) == "table" then data.consumers else {}
	local tags = if type(data.tags) == "table" then data.tags else {}

	for name, fam in families do
		if type(fam) ~= "table" or type(fam.label) ~= "string" or fam.label == "" then
			add(`format: family {tostring(name)} needs a label`)
		end
		if type(fam) ~= "table" or type(fam.order) ~= "number" then
			add(`format: family {tostring(name)} needs an order`)
		end
	end
	for name, consumer in consumers do
		if type(consumer) ~= "table" or type(consumer.live) ~= "boolean" then
			add(`format: consumer {tostring(name)} needs a live flag`)
		end
	end

	local labelByFamily: { [string]: { [string]: string } } = {}
	local registry = buildInternal(data, catalogs, false)
	local entries, supplied = normalizeCatalogs(catalogs)

	local function checkTagSet(
		tagSet: { [string]: any },
		familySource: { [string]: any },
		consumerSource: { [string]: any },
		isInternalSet: boolean
	)
		for id, def in tagSet do
			if not isIdFormat(id) then
				add(`format: bad tag id {tostring(id)}`)
				continue
			end
			local family = familyOf(id) :: string
			if not isInternalSet and family == "internal" then
				add(`privacy: internal tag {id} in shared data`)
			end
			if isInternalSet and family ~= "internal" then
				add(`privacy: non-internal tag {id} in internal data`)
			end
			if familySource[family] == nil then
				add(`format: tag {id} has unknown family {family}`)
			end
			if type(def) ~= "table" then
				add(`format: tag {id} needs a definition`)
				continue
			end
			if def.status ~= "active" and def.status ~= "planned" and def.status ~= "retired" then
				add(`format: tag {id} has bad status {tostring(def.status)}`)
			end
			if not isInternalSet or def.label ~= nil then
				if type(def.label) ~= "string" or #def.label < 1 or #def.label > 20 then
					add(`format: tag {id} label must be 1 to 20 characters`)
				end
				if type(def.description) ~= "string" or #def.description < 1 or #def.description > 80 then
					add(`format: tag {id} description must be 1 to 80 characters`)
				end
			end
			if type(def.label) == "string" then
				labelByFamily[family] = labelByFamily[family] or {}
				local prior = labelByFamily[family][def.label]
				if prior and prior ~= id then
					add(`format: duplicate label {def.label} in family {family} ({prior} and {id})`)
				end
				labelByFamily[family][def.label] = id
			end
			if type(def.types) ~= "table" or #def.types == 0 then
				add(`structure: tag {id} allows no content type`)
			else
				local famDef = familySource[family]
				for _, typeName in def.types do
					if not KNOWN_TYPES[typeName] then
						add(`structure: tag {id} allows unknown type {tostring(typeName)}`)
					elseif
						type(famDef) == "table"
						and type(famDef.types) == "table"
						and not contains(famDef.types, typeName)
					then
						add(`structure: tag {id} allows {typeName} outside its family`)
					end
				end
			end
			if def.status == "active" then
				if type(def.consumers) ~= "table" or #def.consumers == 0 then
					add(`usefulness: active tag {id} names no consumer`)
				end
			end
			if type(def.consumers) == "table" then
				for _, consumer in def.consumers do
					if consumerSource[consumer] == nil then
						add(`format: tag {id} names unknown consumer {tostring(consumer)}`)
					end
				end
			end
		end
	end
	checkTagSet(tags, families, consumers, false)

	-- Genre to Realm mirror and region genre mirror.
	if type(data.realmOf) == "table" then
		for genreName, realmTag in data.realmOf do
			if tags[`genre.{genreName}`] == nil then
				add(`references: realmOf key {tostring(genreName)} has no genre tag`)
			end
			if type(realmTag) ~= "string" or tags[realmTag] == nil then
				add(`references: realmOf {tostring(genreName)} points at unknown tag {tostring(realmTag)}`)
			end
		end
		if data.realmOf.all ~= nil then
			add("references: genre all maps to no Realm")
		end
	else
		add("format: realmOf map is missing")
	end
	if type(data.regionGenre) == "table" then
		for regionId, genreName in data.regionGenre do
			if type(genreName) ~= "string" or tags[`genre.{genreName}`] == nil then
				add(`references: region {tostring(regionId)} has unknown genre {tostring(genreName)}`)
			end
		end
	end

	local function checkAssignments(assign: any, tagSet: { [string]: any }, isInternalSet: boolean)
		if type(assign) ~= "table" then
			return
		end
		for _, typeName in TYPE_LIST do
			local byType = assign[typeName]
			if type(byType) ~= "table" then
				continue
			end
			for id, entry in byType do
				if supplied[typeName] and entries[typeName][id] == nil then
					add(`references: assignment to missing {typeName} {tostring(id)}`)
				end
				local catalogEntry = entries[typeName][id]
				local authoredSet: { [string]: boolean } = {}
				for _, tagId in assignTagsOf(entry) do
					authoredSet[tagId] = true
					if not isInternalSet and string.sub(tagId, 1, 9) == "internal." then
						add(`privacy: internal tag {tagId} assigned in shared data on {typeName} {tostring(id)}`)
						continue
					end
					local def = tagSet[tagId]
					if def == nil then
						if isInternalSet and tags[tagId] ~= nil then
							add(`privacy: public tag {tagId} assigned in internal data on {typeName} {tostring(id)}`)
						else
							add(`references: unknown tag {tagId} assigned on {typeName} {tostring(id)}`)
						end
					else
						if def.status == "planned" then
							add(`references: planned tag {tagId} assigned on {typeName} {tostring(id)}`)
						elseif def.status == "retired" then
							add(`references: retired tag {tagId} assigned on {typeName} {tostring(id)}`)
						end
						if type(def.types) == "table" and not contains(def.types, typeName) then
							add(`structure: tag {tagId} is not allowed on {typeName} {tostring(id)}`)
						end
					end
				end
				local authoredForDerived: { [string]: boolean } = {}
				for tagId in authoredSet do
					authoredForDerived[tagId] = true
				end
				local tagsMapForDerived: { [string]: any } = table.clone(tags)
				if isInternalSet and type(internalData) == "table" and type(internalData.tags) == "table" then
					for tagId, def in internalData.tags do
						tagsMapForDerived[tagId] = def
					end
				end
				for tagId in derivedFor(data, tagsMapForDerived, typeName, id, catalogEntry, authoredForDerived) do
					if authoredSet[tagId] then
						add(`structure: derived tag {tagId} is also authored on {typeName} {tostring(id)}`)
					end
				end
				if typeName == "recipe" then
					local outType, outId = recipeOutput(catalogEntry, entry)
					if outType == "recipe" then
						add(`structure: recipe {tostring(id)} inherits from a recipe`)
					elseif outType and outId and supplied[outType] and entries[outType][outId] == nil then
						add(`references: recipe {tostring(id)} output {outType} {outId} is missing`)
					end
				end
				if type(entry) == "table" and entry.sourceRef ~= nil then
					local ref = entry.sourceRef
					if type(ref) ~= "table" or type(ref.type) ~= "string" or type(ref.id) ~= "string" then
						add(`sources: {typeName} {tostring(id)} has a bad sourceRef`)
					elseif supplied[ref.type] and entries[ref.type][ref.id] == nil then
						add(`sources: {typeName} {tostring(id)} sourceRef {ref.type} {ref.id} is missing`)
					end
				end
				local hasSourceTag = false
				for _, tagId in assignTagsOf(entry) do
					if familyOf(tagId) == "source" and tagId ~= "source.common" and tagId ~= "source.realm" then
						hasSourceTag = true
					end
				end
				if hasSourceTag and not (type(entry) == "table" and entry.sourceRef ~= nil) then
					add(`sources: {typeName} {tostring(id)} uses a specific source without a sourceRef`)
				end
			end
		end
	end
	checkAssignments(if type(data.assign) == "table" then data.assign else {}, tags, false)

	-- Structure, swaps, sources and undead over effective tags.
	for _, typeName in TYPE_LIST do
		local idSet: { [string]: boolean } = {}
		for id in entries[typeName] do
			idSet[id] = true
		end
		if type(data.assign) == "table" and type(data.assign[typeName]) == "table" then
			for id in data.assign[typeName] do
				idSet[id] = true
			end
		end
		for id in idSet do
			local list = registry.tagsOf(typeName, id)
			if #list > 12 then
				add(`structure: {typeName} {id} has more than 12 tags`)
			end
		end
	end
	local swapGroups: { [string]: { { id: string, value: any, rarity: string? } } } = {}
	for _, id in registry.select({ type = "item", everything = true }) do
		local list = registry.tagsOf("item", id)
		local set: { [string]: boolean } = {}
		for _, tagId in list do
			set[tagId] = true
		end
		local entry = entries.item[id]
		if set["material.metal"] and set["material.precious_metal"] then
			add(`swaps: item {id} carries both metal and precious metal`)
		end
		if set["swap.metal"] and set["swap.precious_metal"] then
			add(`swaps: item {id} carries both metal swap groups`)
		end
		local swaps: { string } = {}
		local materials: { string } = {}
		for _, tagId in list do
			if familyOf(tagId) == "swap" then
				table.insert(swaps, tagId)
			elseif familyOf(tagId) == "material" then
				table.insert(materials, tagId)
			end
		end
		if #swaps > 1 then
			add(`swaps: item {id} carries more than one swap tag`)
		end
		for _, swapTag in swaps do
			local name = string.sub(swapTag, 6)
			if swapTag == "swap.essence" then
				if not set["use.essence"] then
					add(`swaps: item {id} has swap.essence without use.essence`)
				end
			else
				if not set[`material.{name}`] then
					add(`swaps: item {id} has {swapTag} without material.{name}`)
				end
				if not set["source.common"] then
					add(`swaps: item {id} has {swapTag} without source.common`)
				end
			end
			swapGroups[swapTag] = swapGroups[swapTag] or {}
			local rarity: string? = nil
			if type(entry) == "table" and type(entry.rarity) == "string" then
				rarity = entry.rarity
			end
			table.insert(
				swapGroups[swapTag],
				{ id = id, value = if type(entry) == "table" then entry.value else nil, rarity = rarity }
			)
		end
		if #materials > 0 then
			local sources = 0
			for _, tagId in list do
				if familyOf(tagId) == "source" then
					sources += 1
				end
			end
			if sources == 0 then
				add(`sources: item {id} has a material but no source`)
			elseif sources > 1 then
				add(`sources: item {id} has more than one source`)
			end
		end
	end
	for swapTag, members in swapGroups do
		local raritySeen: string? = nil
		local minValue: number? = nil
		local maxValue: number? = nil
		for _, member in members do
			if member.rarity then
				if raritySeen == nil then
					raritySeen = member.rarity
				elseif raritySeen ~= member.rarity then
					add(`swaps: {swapTag} members do not share one rarity`)
				end
			end
			if type(member.value) == "number" then
				minValue = if minValue == nil then member.value else math.min(minValue, member.value)
				maxValue = if maxValue == nil then member.value else math.max(maxValue, member.value)
			end
		end
		if minValue and maxValue and minValue > 0 and maxValue > 1.5 * minValue then
			add(`swaps: {swapTag} dearest member is worth more than 1.5 times the cheapest`)
		end
	end
	for _, id in registry.select({ type = "enemy", everything = true }) do
		local set: { [string]: boolean } = {}
		for _, tagId in registry.tagsOf("enemy", id) do
			set[tagId] = true
		end
		if set["creature.spirit"] and set["genre.horror"] and not set["creature.undead"] then
			add(`undead: enemy {id} is a horror spirit without creature.undead`)
		end
	end

	if checkCoverage then
		local covered = { "item", "gear", "build", "enemy", "region", "quest" }
		for _, typeName in covered do
			if supplied[typeName] then
				for id, entry in entries[typeName] do
					if typeName == "quest" and type(entry) == "table" and entry.testOnly == true then
						continue
					end
					local assigned = type(data.assign) == "table"
						and type(data.assign[typeName]) == "table"
						and data.assign[typeName][id] ~= nil
					if not assigned then
						add(`coverage: {typeName} {id} has no entry`)
					end
				end
			end
		end
	end
	if checkCarriers then
		local carried: { [string]: boolean } = {}
		for _, typeName in TYPE_LIST do
			for _, id in registry.select({ type = typeName, everything = true }) do
				for _, tagId in registry.tagsOf(typeName, id) do
					carried[tagId] = true
				end
			end
		end
		for id, def in tags do
			if type(def) == "table" and def.status == "active" and not carried[id] then
				add(`usefulness: active tag {id} has no carrier`)
			end
		end
	end

	if internalData ~= nil then
		if type(internalData) ~= "table" or type(internalData.tags) ~= "table" then
			add("format: internal tag data needs a tags table")
		else
			local mergedConsumers: { [string]: any } = table.clone(consumers)
			if type(internalData.consumers) == "table" then
				for name, value in internalData.consumers do
					mergedConsumers[name] = value
				end
			end
			local internalFamilies: { [string]: any } =
				{ internal = { label = "Internal", order = 13, types = { "enemy", "item" } } }
			if type(internalData.families) == "table" and internalData.families.internal ~= nil then
				internalFamilies.internal = internalData.families.internal
			end
			checkTagSet(internalData.tags, internalFamilies, mergedConsumers, true)
			checkAssignments(
				if type(internalData.assign) == "table" then internalData.assign else {},
				internalData.tags,
				true
			)
		end
	end

	table.sort(problems)
	return problems
end

TagRegistry.KnownTypes = table.freeze(TYPE_LIST)

return table.freeze(TagRegistry)
