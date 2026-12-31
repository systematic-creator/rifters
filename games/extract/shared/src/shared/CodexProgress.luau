--!strict
-- Spec 09 sections 5, 7 and 11. Only caller-owned, sanitized state is
-- updated in place. The caller handles checkpoints and raid outcomes.
local Catalog = require(script.Parent.CodexCatalog)
local Model = require(script.Parent.CodexModel)
local CodexProgress = {}

type Save = Model.CodexSave
export type RaidState = { pendingLore: { [string]: boolean } }
export type Encounter = {
	lineOfSight: boolean?,
	distance: number?,
	attacked: boolean?,
	affected: boolean?,
	damaged: boolean?,
}
export type Defeat = {
	final: boolean,
	knockdown: boolean?,
	killingBlow: boolean?,
	sighted: boolean?,
	damaged: boolean?,
	distance: number?,
}

local function within(distance: number?, limit: number): boolean
	return distance ~= nil and distance >= 0 and distance <= limit
end

local function advance(codex: Save, enemyId: string, defeat: boolean)
	local entry = Catalog.byEnemyId(enemyId)
	if not entry then
		return
	end
	local boss = entry.namespace == "boss"
	local cap = if boss then Model.BossDefeatCap else Model.MobDefeatCap
	local behavior = if boss then 1 else 3
	local previous = Model.stage(codex, enemyId)
	local defeats = math.min(cap, Model.defeats(codex, enemyId) + (if defeat then 1 else 0))
	local stage = math.max(previous, if defeats >= cap then 3 elseif defeats >= behavior then 2 else 1)
	-- Only newly revealed content restores the unread badge.
	local read = if stage == previous and Model.isRead(codex, enemyId) then 1 else 0
	codex.b[enemyId] = `{stage}:{defeats}:{read}`
end

function CodexProgress.recordEncounter(codex: Save, enemyId: string, event: Encounter)
	if event.attacked or event.affected or event.damaged or (event.lineOfSight and within(event.distance, 30)) then
		advance(codex, enemyId, false)
	end
end

-- Evaluate once per player in the defeating squad. Sight and damage refer
-- to this creature instance, never the player's lifetime bestiary or loot.
function CodexProgress.recordDefeat(codex: Save, enemyId: string, event: Defeat)
	if not event.final or event.knockdown then
		return
	end
	if event.killingBlow or event.sighted or event.damaged or within(event.distance, 40) then
		advance(codex, enemyId, true)
	end
end

-- Accept catalog keys and bare save ids, including unlisted hidden pages.
local function loreId(key: string): string?
	return string.match(key, "^lore:([a-z][a-z0-9_]*)$") or string.match(key, "^[a-z][a-z0-9_]*$")
end

function CodexProgress.queueLore(raidState: RaidState, loreKey: string)
	local id = loreId(loreKey)
	if id then
		raidState.pendingLore[id] = true
	end
end

function CodexProgress.commitExtraction(codex: Save, raidState: RaidState)
	for id in raidState.pendingLore do
		if not Model.hasLore(codex, id) then
			codex.lore[id] = 0
		end
	end
	table.clear(raidState.pendingLore)
end

function CodexProgress.failRaid(raidState: RaidState)
	table.clear(raidState.pendingLore)
end

function CodexProgress.getUnreadCounts(codex: Save)
	local bestiary, lore = 0, 0
	for id in codex.b do
		if not Model.isRead(codex, id) then
			bestiary += 1
		end
	end
	for id in codex.lore do
		if not Model.isLoreRead(codex, id) then
			lore += 1
		end
	end
	return { bestiary = bestiary, lore = lore, total = bestiary + lore }
end

local function readCreature(codex: Save, id: string)
	codex.b[id] = `{Model.stage(codex, id)}:{Model.defeats(codex, id)}:1`
end

function CodexProgress.markRead(codex: Save, key: string)
	local namespace, suffix = string.match(key, "^(%a+):(.+)$")
	local id = suffix or key
	if codex.b[id] and (not namespace or namespace == "mob" or namespace == "boss") then
		local entry = Catalog.byEnemyId(id)
		if entry and (not namespace or entry.namespace == namespace) then
			readCreature(codex, id)
		end
	elseif loreId(key) and Model.hasLore(codex, id) then
		codex.lore[id] = 1
	end
end

function CodexProgress.markAllRead(codex: Save)
	for id in codex.b do
		readCreature(codex, id)
	end
	for id in codex.lore do
		codex.lore[id] = 1
	end
end

return table.freeze(CodexProgress)
