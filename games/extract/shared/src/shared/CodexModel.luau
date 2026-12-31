--!strict
-- Pure compact save model for `profile.codex` (spec 09 sections 4 and 6,
-- D213, D363). No requires, no Roblox services and no storage: callers own
-- the profile save, and nothing live loads this yet.
--
-- Save shape (short keys keep a full codex under 700 bytes as JSON):
--   { v = 1, b = { [enemyId] = "stage:defeats:read" },
--     lore = { [loreId] = 0|1 } }
-- `b` holds one bestiary row per encountered creature: stage 0 to 3, a
-- defeat count capped per namespace (10 for a mob, 3 for a boss or elite,
-- the stage 3 thresholds of spec 09 section 5), and a read flag (1 once
-- the row's detail has been opened). `lore` (profile.codex.lore, spec 09
-- section 7) holds one row per unlocked lore page, its value the read flag.
-- Glossary terms save nothing: they are readable from the start (D287).
-- Learned knowledge saves nothing either: `deriveLearnedKnowledge` rebuilds
-- it live from the profile (D363).
--
-- `sanitize` takes the CodexCatalog module as its second argument so the
-- bestiary whitelist always matches the catalog: unknown, internal,
-- unreleased and Training Dummy (`internal.noncounting`) bestiary rows are
-- dropped, stages and counts are clamped, and malformed rows never survive.
-- Without a catalog it still drops internal and excluded bestiary ids and
-- malformed rows, but only a catalog can drop ids that were never released.
-- Lore rows are different: a well-formed lore id is kept even when it is
-- absent from the catalog, because hidden-quest pages are intentionally
-- omitted from the catalog and retired pages may also be absent. Only
-- malformed lore ids are dropped. A save from a newer version keeps its
-- version number and its unknown top-level fields, so loading it here and
-- rolling back cannot discard data this version does not understand.
local CodexModel = {}

export type CodexSave = {
	v: number,
	b: { [string]: string },
	lore: { [string]: number },
}

export type LearnedEntry = {
	kind: string,
	id: string,
	label: string,
	text: string,
}

CodexModel.Version = 1
CodexModel.MaxStage = 3
CodexModel.MobDefeatCap = 10
CodexModel.BossDefeatCap = 3
CodexModel.MaxJsonBytes = 700

local EXCLUDED_ENEMIES: { [string]: boolean } = {
	training_dummy = true,
}

local function isId(value: any): boolean
	return type(value) == "string" and string.match(value, "^[a-z][a-z0-9_]*$") ~= nil
end

local function whole(value: any, lo: number, hi: number, fallback: number): number
	if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return fallback
	end
	return math.max(lo, math.min(hi, math.floor(value)))
end

local function catalogCreature(catalog: any, enemyId: string): any
	if type(catalog) ~= "table" or type(catalog.byEnemyId) ~= "function" then
		return nil
	end
	return catalog.byEnemyId(enemyId)
end

local function isNewerVersion(value: any): boolean
	return type(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
		and value > CodexModel.Version
end

-- Deep copy for unknown fields carried through from a newer save, so the
-- cleaned save shares no table with the input (which is never changed).
local function copyValue(value: any, seen: { [any]: any }): any
	if type(value) ~= "table" then
		return value
	end
	if seen[value] ~= nil then
		return seen[value]
	end
	local copy: { [any]: any } = {}
	seen[value] = copy
	for key, item in value do
		copy[copyValue(key, seen)] = copyValue(item, seen)
	end
	return copy
end

local function isExcluded(catalog: any, enemyId: string): boolean
	if EXCLUDED_ENEMIES[enemyId] or string.sub(enemyId, 1, 9) == "internal." then
		return true
	end
	if type(catalog) == "table" and type(catalog.isExcluded) == "function" then
		return catalog.isExcluded(enemyId) == true
	end
	return false
end

local function defeatCap(catalog: any, enemyId: string): number
	local entry = catalogCreature(catalog, enemyId)
	if type(entry) == "table" and entry.namespace == "boss" then
		return CodexModel.BossDefeatCap
	end
	return CodexModel.MobDefeatCap
end

local function parseBestiaryRow(raw: any, cap: number): string?
	if type(raw) ~= "string" then
		-- A table row { stage, defeats, read } from a hand-written save is
		-- accepted once, then stored in the compact string form.
		if type(raw) == "table" then
			local stage = whole(raw.stage or raw.s, 0, CodexModel.MaxStage, 0)
			local defeats = whole(raw.defeats or raw.d, 0, cap, 0)
			local read = if raw.read == true or raw.read == 1 or raw.r == true or raw.r == 1 then 1 else 0
			if stage == 0 and defeats == 0 and read == 0 then
				return nil
			end
			return `{stage}:{defeats}:{read}`
		end
		return nil
	end
	local stageText, defeatsText, readText = string.match(raw, "^(%d+):(%d+):(%d+)$")
	if stageText == nil then
		return nil
	end
	local stage = whole(tonumber(stageText), 0, CodexModel.MaxStage, 0)
	local defeats = whole(tonumber(defeatsText), 0, cap, 0)
	local read = if readText == "1" then 1 else 0
	if stage == 0 and defeats == 0 and read == 0 then
		return nil
	end
	return `{stage}:{defeats}:{read}`
end

local function splitBestiaryRow(row: string): (number, number, boolean)
	local stageText, defeatsText, readText = string.match(row, "^(%d+):(%d+):(%d+)$")
	if stageText == nil then
		return 0, 0, false
	end
	return tonumber(stageText) or 0, tonumber(defeatsText) or 0, readText == "1"
end

-- The starting `profile.codex`: the hub lore page is unlocked from the
-- start (spec 09 section 7); everything else is empty.
function CodexModel.default(): CodexSave
	return { v = CodexModel.Version, b = {}, lore = { hub_intro = 0 } }
end

-- A stored `profile.codex` cleaned for saving. See the header for the
-- whitelist and clamping rules. The input is never changed, and the short
-- legacy key `l` is never written back out.
function CodexModel.sanitize(raw: any, catalog: any): CodexSave
	local out = CodexModel.default()
	if type(raw) ~= "table" then
		return out
	end
	local newer = isNewerVersion(raw.v)
	if newer then
		out.v = raw.v
		-- Preserve unknown top-level fields (and the extra data they hold)
		-- from a newer save, so a load or rollback cannot discard them.
		local seen: { [any]: any } = {}
		for key, value in raw do
			if key ~= "v" and key ~= "b" and key ~= "lore" and key ~= "l" then
				(out :: any)[key] = copyValue(value, seen)
			end
		end
	end
	out.lore = {}
	-- An older in-memory shape may still carry `l`; migrate those rows into
	-- `lore` when `lore` itself is absent, rather than dropping them.
	local loreSource: any = nil
	if type(raw.lore) == "table" then
		loreSource = raw.lore
	elseif type(raw.l) == "table" then
		loreSource = raw.l
	end
	if type(loreSource) == "table" then
		for loreId, read in loreSource do
			-- Well-formed lore ids are kept even when absent from the
			-- catalog (hidden-quest and retired pages); malformed ids go.
			if isId(loreId) then
				out.lore[loreId] = if read == 1 or read == true then 1 else 0
			end
		end
	end
	-- The hub intro page is unlocked from the start, even in an old save.
	if out.lore.hub_intro == nil then
		out.lore.hub_intro = 0
	end
	if type(raw.b) == "table" then
		for enemyId, row in raw.b do
			if isId(enemyId) and not isExcluded(catalog, enemyId) then
				if catalog == nil or catalogCreature(catalog, enemyId) ~= nil then
					local cleaned = parseBestiaryRow(row, defeatCap(catalog, enemyId))
					if cleaned ~= nil then
						out.b[enemyId] = cleaned
					end
				end
			end
		end
	end
	return out
end

-- Bestiary stage (0 to 3) saved for a creature, 0 when never encountered.
function CodexModel.stage(save: any, enemyId: any): number
	if type(save) ~= "table" or type(save.b) ~= "table" or type(enemyId) ~= "string" then
		return 0
	end
	local row = save.b[enemyId]
	if type(row) ~= "string" then
		return 0
	end
	local stage = splitBestiaryRow(row)
	return stage
end

-- Capped defeat count saved for a creature, 0 when never encountered.
function CodexModel.defeats(save: any, enemyId: any): number
	if type(save) ~= "table" or type(save.b) ~= "table" or type(enemyId) ~= "string" then
		return 0
	end
	local row = save.b[enemyId]
	if type(row) ~= "string" then
		return 0
	end
	local _, defeats = splitBestiaryRow(row)
	return defeats
end

-- True when a creature's bestiary row has been opened and marked read.
function CodexModel.isRead(save: any, enemyId: any): boolean
	if type(save) ~= "table" or type(save.b) ~= "table" or type(enemyId) ~= "string" then
		return false
	end
	local row = save.b[enemyId]
	if type(row) ~= "string" then
		return false
	end
	local _, _, read = splitBestiaryRow(row)
	return read
end

-- True when a lore page is unlocked in the save.
function CodexModel.hasLore(save: any, loreId: any): boolean
	return type(save) == "table"
		and type(save.lore) == "table"
		and type(loreId) == "string"
		and save.lore[loreId] ~= nil
end

-- True when an unlocked lore page has been opened and marked read.
function CodexModel.isLoreRead(save: any, loreId: any): boolean
	return CodexModel.hasLore(save, loreId) and save.lore[loreId] == 1
end

-- Number of unread rows across the bestiary and the lore journal, for the
-- Codex tab badge (spec 09 section 11: a count, never colour alone).
function CodexModel.unreadCount(save: any): number
	if type(save) ~= "table" then
		return 0
	end
	local count = 0
	if type(save.b) == "table" then
		for enemyId in save.b do
			if not CodexModel.isRead(save, enemyId) then
				count += 1
			end
		end
	end
	if type(save.lore) == "table" then
		for loreId in save.lore do
			if not CodexModel.isLoreRead(save, loreId) then
				count += 1
			end
		end
	end
	return count
end

local function jsonString(text: string): string
	local escaped = string.gsub(text, '[%z\1-\31\\"]', function(char: string): string
		if char == '"' then
			return '\\"'
		elseif char == "\\" then
			return "\\\\"
		end
		return string.format("\\u%04x", string.byte(char))
	end)
	return '"' .. escaped .. '"'
end

local function jsonValue(value: any): string
	local kind = type(value)
	if kind == "string" then
		return jsonString(value)
	elseif kind == "number" then
		return tostring(whole(value, -9007199254740991, 9007199254740991, 0))
	elseif kind == "boolean" then
		return if value then "true" else "false"
	elseif kind == "table" then
		local isList = true
		local length = #value
		for key in value do
			if type(key) ~= "number" or key % 1 ~= 0 or key < 1 or key > length then
				isList = false
				break
			end
		end
		local parts: { string } = {}
		if isList then
			for index = 1, length do
				table.insert(parts, jsonValue(value[index]))
			end
			return "[" .. table.concat(parts, ",") .. "]"
		end
		local keys: { string } = {}
		for key in value do
			if type(key) == "string" then
				table.insert(keys, key)
			end
		end
		table.sort(keys)
		for _, key in keys do
			table.insert(parts, jsonString(key) .. ":" .. jsonValue(value[key]))
		end
		return "{" .. table.concat(parts, ",") .. "}"
	end
	return "null"
end

-- The exact JSON text of a codex save, in the compact no-space form a
-- JSON encoder writes for a saved profile (keys sorted, so size is stable).
function CodexModel.toJson(save: any): string
	return jsonValue(if type(save) == "table" then save else CodexModel.default())
end

-- Byte length of `toJson(save)`. A full codex stays under 700 (D213).
function CodexModel.jsonSize(save: any): number
	return #CodexModel.toJson(save)
end

local function labelOf(id: string): string
	local spaced = string.gsub(id, "_", " ")
	return (string.gsub(spaced, "^%l", string.upper))
end

local function addLearned(out: { LearnedEntry }, seen: { [string]: boolean }, kind: string, id: string, text: string)
	if not isId(id) then
		return
	end
	local key = kind .. ":" .. id
	if seen[key] then
		return
	end
	seen[key] = true
	table.insert(out, { kind = kind, id = id, label = labelOf(id), text = text })
end

local function collectIds(source: any, emit: (string) -> ())
	if type(source) == "string" then
		emit(source)
	elseif type(source) == "table" then
		for key, value in source do
			if type(value) == "string" then
				-- A list of ids, or a map value naming the id.
				emit(value)
			elseif value == true and type(key) == "string" then
				-- A set: { [id] = true }.
				emit(key)
			elseif type(value) == "table" and type(value.id) == "string" then
				emit(value.id)
			end
		end
	end
end

-- The fourth Codex section (D363): learned knowledge derived live from
-- what the profile already saves, adding zero extra save bytes. Recipes
-- come from any saved recipe list (`recipes`, `unlockedRecipes`, or the
-- same fields under `progress`); affixes from discovered affix lists and
-- from the affixes and prefixes on saved gear pieces; questline notes
-- from quest lines the player has claimed or finished under
-- `quests.lines`. The profile is only read, never changed, and the
-- result is sorted by kind then id so it is stable between calls.
function CodexModel.deriveLearnedKnowledge(profile: any): { LearnedEntry }
	local out: { LearnedEntry } = {}
	if type(profile) ~= "table" then
		return out
	end
	local seen: { [string]: boolean } = {}

	local progress: any = if type(profile.progress) == "table" then profile.progress else {}
	collectIds(profile.recipes, function(id: string)
		addLearned(out, seen, "recipe", id, `Recipe learned: {labelOf(id)}. Craft it at the right station.`)
	end)
	collectIds(profile.unlockedRecipes, function(id: string)
		addLearned(out, seen, "recipe", id, `Recipe learned: {labelOf(id)}. Craft it at the right station.`)
	end)
	collectIds(progress.recipes, function(id: string)
		addLearned(out, seen, "recipe", id, `Recipe learned: {labelOf(id)}. Craft it at the right station.`)
	end)
	collectIds(progress.unlockedRecipes, function(id: string)
		addLearned(out, seen, "recipe", id, `Recipe learned: {labelOf(id)}. Craft it at the right station.`)
	end)

	local function affix(id: string)
		addLearned(out, seen, "affix", id, `Affix discovered: {labelOf(id)}. Look for it on gear at the Blacksmith.`)
	end
	collectIds(profile.affixes, affix)
	collectIds(profile.discoveredAffixes, affix)
	collectIds(progress.affixes, affix)
	collectIds(progress.discoveredAffixes, affix)
	for _, listName in { "ownedGear", "gear" } do
		local list = profile[listName]
		if type(list) == "table" then
			for _, piece in list do
				if type(piece) == "table" then
					collectIds(piece.affixes, affix)
					collectIds(piece.prefixes, affix)
				end
			end
		end
	end
	local raid = profile.raid
	if type(raid) == "table" and type(raid.gear) == "table" then
		for _, piece in raid.gear do
			if type(piece) == "table" then
				collectIds(piece.affixes, affix)
				collectIds(piece.prefixes, affix)
			end
		end
	end

	local quests: any = if type(profile.quests) == "table" then profile.quests else {}
	if type(quests) == "table" and type(quests.lines) == "table" then
		for lineId, line in quests.lines do
			if type(lineId) == "string" and type(line) == "table" then
				local finished = line.claimed == true
				if not finished and type(line.doneSteps) == "table" and type(line.step) == "number" then
					finished = #line.doneSteps > 0 and line.step <= #line.doneSteps
				end
				if finished then
					addLearned(
						out,
						seen,
						"questline",
						lineId,
						`Questline note: {labelOf(lineId)}. Finished steps stay in your journal.`
					)
				end
			end
		end
	end

	table.sort(out, function(a: LearnedEntry, b: LearnedEntry): boolean
		if a.kind ~= b.kind then
			return a.kind < b.kind
		end
		return a.id < b.id
	end)
	return out
end

return table.freeze(CodexModel)
