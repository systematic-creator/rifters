--!strict
-- Pure rules for lootable containers: manifest placements, matching them to loot spots,
-- the server's search checks and where searched loot appears. No Roblox services here;
-- the server (Containers.luau), the economy sim, map_budget and the tests all use it.
--
-- A map lists its containers in its manifest:
--   containers = { { type = "drawer", at = { x, z }, yaw = 90?, lootTable = "storage"? }, ... }
-- Each placement must sit on one EX_LootSpawn spot (within MatchRadius studs, horizontally):
-- that spot's loot goes into the container instead of lying in the open. A placement that
-- finds no spot, or a spot claimed twice, is a manifest error. `yaw` (degrees, optional)
-- fixes the facing; without it the server faces the container away from the nearest wall.
-- `lootTable` (optional) replaces the spot's table and is counted by the economy sim.
local ContainerRules = {}

ContainerRules.MatchRadius = 3
ContainerRules.MatchHeight = 6 -- |dy| between a placement's spot and the floor it searched

export type Placement = { type: string, at: { number }, yaw: number?, lootTable: string? }
export type Spot = { x: number, y: number, z: number, lootTable: string? }

local KEYS = { type = true, at = true, yaw = true, lootTable = true }

local function finite(v: any): boolean
	return type(v) == "number" and v == v and math.abs(v) < 1e6
end

-- Problems with a manifest's containers list (empty when valid or absent). `types` is
-- ContainerTypes.Types; `tables` is the map's merged loot tables (by name).
function ContainerRules.validate(placements: any, types: { [string]: any }, tables: { [string]: any }): { string }
	local out = {}
	if placements == nil then
		return out
	end
	if type(placements) ~= "table" then
		return { "containers: expected a list" }
	end
	local count = 0
	for i, p in placements do
		count += 1
		local label = `containers[{tostring(i)}]`
		if type(i) ~= "number" then
			table.insert(out, "containers: list indices only")
			continue
		end
		if type(p) ~= "table" then
			table.insert(out, label .. ": expected a table")
			continue
		end
		for key in p do
			if not KEYS[key] then
				table.insert(out, `{label}: unknown key {tostring(key)}`)
			end
		end
		if type(p.type) ~= "string" or not types[p.type] then
			table.insert(out, `{label}: unknown type {tostring(p.type)}`)
		end
		local at = p.at
		if type(at) ~= "table" or #at ~= 2 or not finite(at[1]) or not finite(at[2]) then
			table.insert(out, label .. ": at must be { x, z }")
		end
		if p.yaw ~= nil and not finite(p.yaw) then
			table.insert(out, label .. ": yaw must be a number")
		end
		if p.lootTable ~= nil and (type(p.lootTable) ~= "string" or not tables[p.lootTable]) then
			table.insert(out, `{label}: unknown loot table {tostring(p.lootTable)}`)
		end
	end
	if count ~= #placements then
		table.insert(out, "containers: list must not have holes")
	end
	return out
end

-- Matches placements to spots. Returns spotIndex by placement index, and problems.
-- Each placement takes the nearest unclaimed spot within MatchRadius (horizontal).
function ContainerRules.match(placements: { Placement }?, spots: { Spot }): ({ [number]: number }, { string })
	local result: { [number]: number } = {}
	local problems = {}
	local claimedBy: { [number]: number } = {}
	for i, p in (placements or {}) :: { Placement } do
		local best, bestD = nil, math.huge
		for s, spot in spots do
			local dx, dz = spot.x - p.at[1], spot.z - p.at[2]
			local d = math.sqrt(dx * dx + dz * dz)
			if d <= ContainerRules.MatchRadius and d < bestD then
				best, bestD = s, d
			end
		end
		if not best then
			table.insert(problems, `containers[{i}] ({p.type}) is not on a loot spot`)
		elseif claimedBy[best] then
			table.insert(problems, `containers[{i}] and containers[{claimedBy[best]}] share one loot spot`)
		else
			claimedBy[best] = i
			result[i] = best
		end
	end
	return result, problems
end

-- The loot table a container rolls: the placement's own, else its spot's, else the map's.
function ContainerRules.lootTableFor(placement: Placement, spot: Spot?, manifest: any): string
	return placement.lootTable or (spot and spot.lootTable) or (manifest and manifest.defaultLootTable) or "common_room"
end

-- Personal container loot (OT-492, spec 05 section 7, D247, D330) ---------------------------
-- Each squad member gets their own roll from each container and searches it separately: one
-- member's search does not empty it for the others. The searched state is a set of user ids.
ContainerRules.PersonalLoot = true

export type SearchState = { [number]: boolean }

function ContainerRules.newSearchState(): SearchState
	return {}
end

local function validUserId(userId: any): boolean
	return type(userId) == "number" and userId == userId and userId == math.floor(userId)
end

-- Whether this player has searched the container already.
function ContainerRules.searchedBy(state: SearchState, userId: any): boolean
	return validUserId(userId) and state[userId] == true
end

-- Marks the container searched by this player. False (and no change) when they already had,
-- or the id is not a whole number.
function ContainerRules.markSearched(state: SearchState, userId: any): boolean
	if not validUserId(userId) or state[userId] then
		return false
	end
	state[userId] = true
	return true
end

-- How many players have searched it.
function ContainerRules.searchCount(state: SearchState): number
	local n = 0
	for _ in state do
		n += 1
	end
	return n
end

-- Whether everyone in `userIds` (the raiders still in the server) has searched it: then the
-- container shows opened. An empty list counts as not all searched, so it never opens alone.
function ContainerRules.allSearched(state: SearchState, userIds: { number }): boolean
	if #userIds == 0 then
		return false
	end
	for _, id in userIds do
		if not state[id] then
			return false
		end
	end
	return true
end

-- How many loot rolls one container gives a squad of `members` (each searcher rolls once).
function ContainerRules.rollsFor(members: number): number
	local n = if type(members) == "number" and members == members then math.max(1, math.floor(members)) else 1
	return if ContainerRules.PersonalLoot then n else 1
end

export type HoldRecord = { container: any, began: number, ended: number? }

-- Whether a finished prompt counts as a real search. Server-side, from what the server saw:
-- the container's state, the player's hold (began / released), the distance and the time.
-- Returns ok and, when refused, a reason ("searched", "no_hold", "too_fast", "too_far").
function ContainerRules.mayFinish(
	searched: boolean,
	hold: HoldRecord?,
	container: any,
	now: number,
	searchSeconds: number,
	distance: number,
	config: any
): (boolean, string?)
	if searched then
		return false, "searched"
	end
	if not hold or hold.container ~= container then
		return false, "no_hold"
	end
	local needed = searchSeconds * config.MinHoldFraction
	local heldUntil = hold.ended or now
	if heldUntil - hold.began < needed or now - hold.began < needed then
		return false, "too_fast"
	end
	if now - hold.began > searchSeconds + config.HoldGraceSeconds then
		return false, "no_hold" -- a stale hold: press again
	end
	if distance > config.SearchRange then
		return false, "too_far"
	end
	return true, nil
end

-- Local offsets (x, z) for `n` drops in front of a container of the given footprint, in a
-- row along the front edge (front faces -Z). Wraps to a second row after four.
function ContainerRules.dropSlots(n: number, width: number, depth: number): { { number } }
	local out = {}
	local perRow = 4
	for i = 1, n do
		local row = (i - 1) // perRow
		local col = (i - 1) % perRow
		local inRow = math.min(perRow, n - row * perRow)
		local spacing = math.clamp(width / math.max(1, inRow), 1.1, 1.3)
		local x = (col - (inRow - 1) / 2) * spacing
		local z = -(depth / 2 + 1.1 + row * 1.3)
		table.insert(out, { x, z })
	end
	return out
end

return ContainerRules
