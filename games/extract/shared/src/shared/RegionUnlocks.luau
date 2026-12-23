--!strict
-- Personal region unlocks (OT-267, D167; docs/maps_genres.md section 2.3). Pure: no Roblox
-- services and no requires, so the hub, the client and the offline tests share it.
--
-- A map's regions are in Drop Select order (MapList `regions`; the first is the default and is
-- open for everyone). A region may name its **main questline** (a Quests line id, data below).
-- The region after it in the order is then gated by that questline: it is unlocked for a player
-- once that player has finished the line (every step done and the finale claimed, as the
-- profile's `quests.lines` block records it). Unlocks are derived from that block, so existing
-- profiles need no new field: a player who already finished a line counts as unlocked.
--
-- A region whose previous region names no main questline is not gated here: Drop Select keeps
-- today's `open` / `date` rule for it. A `date` lock still applies on top of a passed gate;
-- a `community` lock no longer gates a questline-gated region (D167 retires community gating).
local RegionUnlocks = {}

-- [mapId] = { [regionId] = main questline id }. No live map has a later region yet, so this is
-- empty; a map adds its rows when it gets a second region and a designated main questline.
RegionUnlocks.MainLines = {} :: { [string]: { [string]: string } }

export type Gate = { line: string, after: string } -- the line to finish and the region it belongs to
-- [regionId] = true (gated and unlocked), false (gated and locked); a region absent is not gated
export type State = { [string]: boolean }

local function regionsOf(info: any): { string }
	if type(info) ~= "table" then
		return {}
	end
	return if type(info.regions) == "table" and #info.regions > 0 then info.regions else { info.id }
end

-- The map's regions in order (the first is the default region).
function RegionUnlocks.orderOf(info: any): { string }
	return table.clone(regionsOf(info))
end

-- Has the questline `lineId` been finished in this quests block? Its finale is claimed and every
-- step up to the last one done is in `doneSteps`. Anything malformed counts as not finished.
function RegionUnlocks.lineFinished(questsBlock: any, lineId: string): boolean
	if type(questsBlock) ~= "table" or type(questsBlock.lines) ~= "table" then
		return false
	end
	local line = questsBlock.lines[lineId]
	if type(line) ~= "table" or line.claimed ~= true or type(line.doneSteps) ~= "table" then
		return false
	end
	local last = 0
	for _, s in line.doneSteps do
		if type(s) ~= "number" then
			return false
		end
		last = math.max(last, s)
	end
	if last < 1 then
		return false
	end
	for s = 1, last do
		if not table.find(line.doneSteps, s) then
			return false
		end
	end
	return true
end

-- The questline gate in front of `regionId`, or nil when the region is not gated (the default
-- region, an unknown region, or one whose previous region names no main questline).
-- `mains` overrides the MainLines data (tests).
function RegionUnlocks.gateOf(info: any, regionId: string, mains: { [string]: { [string]: string } }?): Gate?
	local order = regionsOf(info)
	local i = table.find(order, regionId)
	if i == nil or i == 1 then
		return nil
	end
	local byMap = (mains or RegionUnlocks.MainLines)[info.id]
	local prev = order[i - 1]
	local line = if type(byMap) == "table" then byMap[prev] else nil
	if type(line) ~= "string" or line == "" then
		return nil
	end
	return { line = line, after = prev }
end

-- Is `regionId` of this map unlocked for the player whose quests block this is, as far as the
-- questline rule goes? True for the default region and for a region that is not gated.
-- `info` is the map's MapList entry.
function RegionUnlocks.isUnlocked(
	info: any,
	regionId: string,
	questsBlock: any,
	mains: { [string]: { [string]: string } }?
): boolean
	local order = regionsOf(info)
	if not table.find(order, regionId) then
		return false
	end
	local gate = RegionUnlocks.gateOf(info, regionId, mains)
	return gate == nil or RegionUnlocks.lineFinished(questsBlock, gate.line)
end

-- The player's unlock state for a map, for DropSelect.regionOpen: one entry per gated region.
function RegionUnlocks.stateFor(info: any, questsBlock: any, mains: { [string]: { [string]: string } }?): State
	local out: State = {}
	for _, id in regionsOf(info) do
		local gate = RegionUnlocks.gateOf(info, id, mains)
		if gate then
			out[id] = RegionUnlocks.lineFinished(questsBlock, gate.line)
		end
	end
	return out
end

-- For the select screen: each gated region the player has not unlocked yet -> the region whose
-- main questline opens it ("Finish <that region>'s main questline").
function RegionUnlocks.lockedBy(
	info: any,
	questsBlock: any,
	mains: { [string]: { [string]: string } }?
): { [string]: string }
	local out: { [string]: string } = {}
	for _, id in regionsOf(info) do
		local gate = RegionUnlocks.gateOf(info, id, mains)
		if gate and not RegionUnlocks.lineFinished(questsBlock, gate.line) then
			out[id] = gate.after
		end
	end
	return out
end

return RegionUnlocks
