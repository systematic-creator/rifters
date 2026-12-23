--!strict
-- Pure rules for the hub's faction stages.

local Faction = require(script.Parent.Faction)

local HubStages = {}

-- Fusion uses a separate ledger even after it is revealed.
local function isHidden(entry: any): boolean
	return entry.id == "fusion" or entry.hidden == true or entry.status == "hidden"
end

export type Stage = {
	id: string,
	open: boolean,
	stage: number,
	topCp: number,
	topUserId: any,
	topName: string,
}

export type SettleState = {
	stage: number,
	pendingStage: number?,
	pendingSince: number?,
}

function HubStages.compute(factions: { any }, standings: { any }, _now: number): { Stage }
	local out: { Stage } = {}
	for _, faction in factions do
		if isHidden(faction) then
			continue
		end
		local bestCp = 0
		local bestUserId: any = nil
		local bestName = ""
		if faction.status == "open" then
			for _, player in standings do
				local standing = player.factions and player.factions[faction.id]
				local cpTotal = if standing and type(standing.cpTotal) == "number"
					then math.max(0, standing.cpTotal)
					else 0
				if cpTotal > bestCp then
					bestCp = cpTotal
					bestUserId = player.userId
					bestName = if type(player.name) == "string" then player.name else ""
				end
			end
		end
		local stage = if faction.status == "stub" then 1 else Faction.tierOf(faction, bestCp)
		table.insert(out, {
			id = faction.id,
			open = faction.status == "open",
			stage = stage,
			topCp = bestCp,
			topUserId = bestUserId,
			topName = bestName,
		})
	end
	return out
end

function HubStages.settle(previous: SettleState?, target: number, now: number, downDelay: number): SettleState
	local state: SettleState = previous or { stage = target }
	local current = state.stage
	if target > current then
		return { stage = target, pendingStage = nil, pendingSince = nil }
	end
	if target >= current then
		return { stage = current, pendingStage = nil, pendingSince = nil }
	end
	if state.pendingStage ~= target then
		return { stage = current, pendingStage = target, pendingSince = now }
	end
	local since = state.pendingSince or now
	if now - since >= math.max(0, downDelay) then
		return { stage = target, pendingStage = nil, pendingSince = nil }
	end
	return { stage = current, pendingStage = target, pendingSince = since }
end

function HubStages.evolutionReady(stages: { Stage }, config: any): (boolean, { string })
	local threshold = config.EvolutionStage
	local minimumOpen = config.MinOpenFactions
	local openCount = 0
	local openMissing = 0
	local missing = {}
	for _, state in stages do
		if isHidden(state) then
			continue
		end
		if state.open then
			openCount += 1
			if state.stage < threshold then
				openMissing += 1
				table.insert(missing, state.id)
			end
		elseif state.stage < threshold then
			-- Stub pillars remain dark and are useful in the missing list, but do not
			-- prevent the ready boolean while the faction is not open.
			table.insert(missing, state.id)
		end
	end
	return openCount >= minimumOpen and openMissing == 0, missing
end

return HubStages
