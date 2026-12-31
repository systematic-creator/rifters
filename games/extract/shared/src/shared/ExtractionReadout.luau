--!strict
-- Pure post-extraction readout formatter and validator (spec 09 sections 3 and 9,
-- D208, D248, D280, D360). No requires, no Roblox services, no saves.
-- The map server is the only writer: a snapshot is trusted only when it carries a
-- server-stamped `writtenAt` and `raidId`. Teleport or client payloads without that
-- stamp are rejected, so their payout, XP, loot, quest or codex values never display.
local ExtractionReadout = {}

ExtractionReadout.MaxLootRows = 24
ExtractionReadout.MaxQuestRows = 10
ExtractionReadout.MaxXpRows = 8
ExtractionReadout.MaxSkillRows = 8
ExtractionReadout.MaxCodexKeys = 12

export type XpRow = { source: string, label: string, amount: number, text: string }
export type LootRow = {
	name: string,
	count: number,
	quality: string,
	rarity: string,
	rarityLabel: string,
	rarityShape: string,
	rarityGlyph: string,
	rarityTag: string,
	text: string,
}
export type QuestRow = {
	name: string,
	progress: number,
	target: number,
	completed: boolean,
	text: string,
}
export type FpRow = { faction: string, amount: number, text: string }
export type SkillRow = { skill: string, xp: number, levelUps: number, text: string }
export type CodexSummary = { count: number, keys: { string }, text: string }
export type Snapshot = {
	raidId: string,
	writtenAt: number,
	viewed: boolean,
	xpBySource: { [string]: number },
	xpRows: { XpRow },
	xpTotal: number,
	loot: { LootRow },
	quests: { QuestRow },
	fpGains: { FpRow },
	fpTotal: number,
	skillGains: { SkillRow },
	codexUnlocks: { string },
	codexCount: number,
}
export type Display = {
	raidId: string,
	writtenAt: number,
	viewed: boolean,
	xpRows: { XpRow },
	xpTotal: number,
	lootRows: { LootRow },
	questRows: { QuestRow },
	fpRows: { FpRow },
	fpTotal: number,
	skillRows: { SkillRow },
	codex: CodexSummary,
}

local QUALITIES: { [string]: string } = {
	terrible = "Terrible",
	bad = "Bad",
	poor = "Poor",
	average = "Average",
	decent = "Decent",
	good = "Good",
	great = "Great",
}

-- Spec 09 section 9 (D280): shape and tag carry rarity without colour alone.
local RARITIES: { [string]: { label: string, shape: string, glyph: string, tag: string } } = {
	common = { label = "Common", shape = "dot", glyph = "●", tag = "C" },
	uncommon = { label = "Uncommon", shape = "diamond", glyph = "◆", tag = "U" },
	rare = { label = "Rare", shape = "triangle", glyph = "▲", tag = "R" },
	epic = { label = "Epic", shape = "star", glyph = "★", tag = "E" },
	legendary = { label = "Legendary", shape = "hexagon", glyph = "⬡", tag = "L" },
}

local XP_SOURCES: { { id: string, label: string } } = {
	{ id = "combat", label = "Combat" },
	{ id = "extraction", label = "Extraction" },
	{ id = "objectives", label = "Objectives" },
	{ id = "quest", label = "Quest / Contract" },
	{ id = "bonus", label = "Bonus" },
}

local function isFinite(n: any): boolean
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

local function wholeNonNegative(n: any): number
	if not isFinite(n) then
		return 0
	end
	return math.max(0, math.floor(n :: number))
end

local function cleanString(value: any): string
	if type(value) ~= "string" then
		return ""
	end
	return (string.match(value :: string, "^%s*(.-)%s*$") or "")
end

local function qualityLabel(value: any): string
	local key = string.lower(cleanString(value))
	return QUALITIES[key] or "Average"
end

local function rarityOf(value: any): (string, { label: string, shape: string, glyph: string, tag: string })
	local key = string.lower(cleanString(value))
	local marker = RARITIES[key]
	if marker then
		return key, marker
	end
	return "common", RARITIES.common
end

-- Quality beside rarity (D248, D44): missing or unknown quality reads as Average.
function ExtractionReadout.formatLootRow(row: any): LootRow?
	if type(row) ~= "table" then
		return nil
	end
	local name = cleanString(row.name)
	if name == "" then
		name = cleanString(row.itemName)
	end
	if name == "" then
		return nil
	end
	local count = wholeNonNegative(row.count)
	if count < 1 then
		return nil
	end
	local rarityKey, marker = rarityOf(row.rarity)
	local quality = qualityLabel(row.quality)
	return {
		name = name,
		count = count,
		quality = quality,
		rarity = rarityKey,
		rarityLabel = marker.label,
		rarityShape = marker.shape,
		rarityGlyph = marker.glyph,
		rarityTag = marker.tag,
		text = `{name} x{count} · {marker.glyph} {marker.tag} {marker.label} · {quality}`,
	}
end

function ExtractionReadout.formatXp(xpBySource: any): ({ XpRow }, number)
	local bySource: { [string]: number } = {}
	if type(xpBySource) == "table" then
		for _, source in XP_SOURCES do
			bySource[source.id] = wholeNonNegative(xpBySource[source.id])
		end
		-- Contract is the same source as quest; accept it on input, store as quest.
		if bySource.quest == 0 then
			bySource.quest = wholeNonNegative(xpBySource.contract)
		end
	else
		for _, source in XP_SOURCES do
			bySource[source.id] = 0
		end
	end
	local rows: { XpRow } = {}
	local total = 0
	for _, source in XP_SOURCES do
		local amount = bySource[source.id]
		total += amount
		table.insert(rows, {
			source = source.id,
			label = source.label,
			amount = amount,
			text = `{source.label} +{amount} XP`,
		})
	end
	return rows, total
end

function ExtractionReadout.formatQuestRow(row: any): QuestRow?
	if type(row) ~= "table" then
		return nil
	end
	local name = cleanString(row.name)
	if name == "" then
		name = cleanString(row.title)
	end
	if name == "" then
		return nil
	end
	local progress = wholeNonNegative(row.progress)
	if progress == 0 then
		progress = wholeNonNegative(row.current)
	end
	local target = wholeNonNegative(row.target)
	if target == 0 then
		target = wholeNonNegative(row.goal)
	end
	local completed = row.completed == true or row.done == true
	if target > 0 and progress >= target then
		completed = true
	end
	local text = name
	if completed then
		text = `{name} — Completed`
	elseif target > 0 then
		text = `{name} — {progress}/{target}`
	elseif progress > 0 then
		text = `{name} — {progress}`
	end
	return { name = name, progress = progress, target = target, completed = completed, text = text }
end

function ExtractionReadout.formatFpRow(row: any): FpRow?
	if type(row) ~= "table" then
		return nil
	end
	local faction = cleanString(row.faction)
	if faction == "" then
		faction = cleanString(row.factionId)
	end
	local amount = wholeNonNegative(row.amount)
	if faction == "" or amount < 1 then
		return nil
	end
	return { faction = faction, amount = amount, text = `{faction} +{amount} FP` }
end

function ExtractionReadout.formatSkillRow(row: any): SkillRow?
	if type(row) ~= "table" then
		return nil
	end
	local skill = cleanString(row.skill)
	if skill == "" then
		skill = cleanString(row.name)
	end
	if skill == "" then
		return nil
	end
	local xp = wholeNonNegative(row.xp)
	if xp == 0 then
		xp = wholeNonNegative(row.amount)
	end
	local levelUps = wholeNonNegative(row.levelUps)
	if levelUps == 0 then
		levelUps = wholeNonNegative(row.levelsGained)
	end
	local text = `{skill} +{xp} XP`
	if levelUps > 0 then
		text ..= ` · +{levelUps} level`
		if levelUps > 1 then
			text ..= "s"
		end
	end
	return { skill = skill, xp = xp, levelUps = levelUps, text = text }
end

function ExtractionReadout.summarizeCodex(keys: { string }): CodexSummary
	local count = #keys
	local text = "No new Codex unlocks"
	if count == 1 then
		text = "1 new Codex unlock"
	elseif count > 1 then
		text = `{count} new Codex unlocks`
	end
	local copy: { string } = {}
	for _, key in keys do
		table.insert(copy, key)
	end
	return { count = count, keys = copy, text = text }
end

local function stampError(raw: any): string?
	if type(raw) ~= "table" then
		return "not_a_table"
	end
	if raw.fromTeleport == true or raw.teleport == true or raw.source == "teleport" or raw.source == "client" then
		return "untrusted_source"
	end
	if cleanString(raw.raidId) == "" then
		return "missing_raid_id"
	end
	if not isFinite(raw.writtenAt) or (raw.writtenAt :: number) <= 0 then
		return "missing_written_at"
	end
	return nil
end

-- True only for a server-stamped snapshot; teleport-only payloads are never valid.
function ExtractionReadout.isServerStamped(raw: any): boolean
	return stampError(raw) == nil
end

function ExtractionReadout.validate(raw: any): (boolean, string?)
	local err = stampError(raw)
	if err then
		return false, err
	end
	return true, nil
end

local function buildSnapshot(raw: any): (Snapshot?, string?)
	local err = stampError(raw)
	if err then
		return nil, err
	end
	local data = raw :: { [string]: any }

	local xpInput: any = data.xpBySource
	if type(xpInput) ~= "table" then
		xpInput = data.xp
	end
	local xpRows, xpTotal = ExtractionReadout.formatXp(xpInput)
	local xpBySource: { [string]: number } = {}
	for _, row in xpRows do
		xpBySource[row.source] = row.amount
	end

	local loot: { LootRow } = {}
	local lootInput: any = data.loot
	if type(lootInput) ~= "table" then
		lootInput = data.extractedLoot
	end
	if type(lootInput) == "table" then
		for _, entry in lootInput do
			if #loot >= ExtractionReadout.MaxLootRows then
				break
			end
			local row = ExtractionReadout.formatLootRow(entry)
			if row then
				table.insert(loot, row)
			end
		end
	end

	local quests: { QuestRow } = {}
	local questInput: any = data.quests
	if type(questInput) ~= "table" then
		questInput = data.questProgress
	end
	if type(questInput) == "table" then
		for _, entry in questInput do
			if #quests >= ExtractionReadout.MaxQuestRows then
				break
			end
			local row = ExtractionReadout.formatQuestRow(entry)
			if row then
				table.insert(quests, row)
			end
		end
	end

	local fpGains: { FpRow } = {}
	local fpTotal = 0
	if type(data.fpGains) == "table" then
		for _, entry in data.fpGains do
			local row = ExtractionReadout.formatFpRow(entry)
			if row then
				table.insert(fpGains, row)
				fpTotal += row.amount
			end
		end
	elseif isFinite(data.fp) and (data.fp :: number) > 0 then
		local row = { faction = "Faction", amount = wholeNonNegative(data.fp), text = "" }
		row.text = `+{row.amount} FP`
		table.insert(fpGains, row)
		fpTotal = row.amount
	end

	local skillGains: { SkillRow } = {}
	if type(data.skillGains) == "table" then
		for _, entry in data.skillGains do
			if #skillGains >= ExtractionReadout.MaxSkillRows then
				break
			end
			local row = ExtractionReadout.formatSkillRow(entry)
			if row then
				table.insert(skillGains, row)
			end
		end
	end

	local codexUnlocks: { string } = {}
	if type(data.codexUnlocks) == "table" then
		local seen: { [string]: boolean } = {}
		for _, entry in data.codexUnlocks do
			if #codexUnlocks >= ExtractionReadout.MaxCodexKeys then
				break
			end
			local key = cleanString(entry)
			if key ~= "" and not seen[key] then
				seen[key] = true
				table.insert(codexUnlocks, key)
			end
		end
	end

	return {
		raidId = cleanString(data.raidId),
		writtenAt = math.floor(data.writtenAt :: number),
		viewed = data.viewed == true,
		xpBySource = xpBySource,
		xpRows = xpRows,
		xpTotal = xpTotal,
		loot = loot,
		quests = quests,
		fpGains = fpGains,
		fpTotal = fpTotal,
		skillGains = skillGains,
		codexUnlocks = codexUnlocks,
		codexCount = #codexUnlocks,
	},
		nil
end

-- Builds a bounded snapshot from server raid results. The caller must stamp it.
function ExtractionReadout.build(raw: any): (Snapshot?, string?)
	return buildSnapshot(raw)
end

-- Sanitizes a stored snapshot for the hub. Same stamp rule as `build`.
function ExtractionReadout.sanitize(raw: any): (Snapshot?, string?)
	return buildSnapshot(raw)
end

-- Display model for the hub readout; nil when the snapshot is not server-stamped.
function ExtractionReadout.format(raw: any): (Display?, string?)
	local snapshot, err = buildSnapshot(raw)
	if not snapshot then
		return nil, err
	end
	local snap = snapshot :: Snapshot
	return {
		raidId = snap.raidId,
		writtenAt = snap.writtenAt,
		viewed = snap.viewed,
		xpRows = snap.xpRows,
		xpTotal = snap.xpTotal,
		lootRows = snap.loot,
		questRows = snap.quests,
		fpRows = snap.fpGains,
		fpTotal = snap.fpTotal,
		skillRows = snap.skillGains,
		codex = ExtractionReadout.summarizeCodex(snap.codexUnlocks),
	},
		nil
end

-- D360: the readout auto-opens once in the hub while the snapshot is unviewed.
function ExtractionReadout.shouldAutoOpen(raw: any): boolean
	local snapshot = buildSnapshot(raw)
	return snapshot ~= nil and not (snapshot :: Snapshot).viewed
end

-- Returns a viewed copy; payout, XP, loot, quest, FP, skill and codex values are
-- rebuilt unchanged and the input snapshot is never mutated.
function ExtractionReadout.markViewed(raw: any): (Snapshot?, string?)
	local snapshot, err = buildSnapshot(raw)
	if not snapshot then
		return nil, err
	end
	local snap = snapshot :: Snapshot
	snap.viewed = true
	return snap, nil
end

return ExtractionReadout
