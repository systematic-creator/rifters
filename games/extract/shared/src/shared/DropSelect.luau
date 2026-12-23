--!strict
-- Drop Select (OT-205; docs/rift_points.md section 4). Pure rules for the hub's select phase:
-- after a squad's gather countdown its leader picks a region and a rift point for
-- Config.DropSelectSeconds, the others watch, then the squad launches. No Roblox state: members
-- are anything with a UserId, times are passed in, and the map data is its MapList entry.
--   * The leader is the first member; when they leave the next member leads. The timer never
--     resets.
--   * Picks are validated here (the hub's DropPick handler calls `pick`): only the leader;
--     the region must be one of the map's regions and open now; the rift must belong to it.
--     A refused pick changes nothing.
--   * Launch re-checks the pick (`final`): a region that closed or a rift that is gone gives
--     the standard default (the map's default region and its default rift) for everyone.
--   * The rift list comes from MapList's optional `rifts` mirror. With none, the rift is nil
--     and the map server uses the region's default rift (ManifestSchema.resolveRift).
--   * Region unlocks: the default region is always open. Another region is open only when
--     the MapList entry's optional `unlocks[regionId]` says so ({ kind = "open" } or
--     { kind = "date", utc = "YYYY-MM-DD" } on or after that day); without it, fail closed.
--   * OT-267 (D167): personal unlocks. The select may carry `unlockOf(leader)`, which returns
--     the current leader's RegionUnlocks state (from their server-loaded profile; the hub builds
--     it) and the lock reasons for the screen. A region the state gates is open only when the
--     leader finished the previous region's main questline (plus any `date` lock); `community`
--     no longer gates it. A region the state does not gate keeps the rule above, and with no
--     state at all the behaviour is exactly today's.
local DropSelect = {}

-- v10 last drop rules (LastDrop.luau, OT-212): pure, no requires. A sibling in
-- ReplicatedStorage.Shared. Guarded like Stash: an offline loader that does not stub it gets
-- the standard default opening, never an error (tests pass it through the environment).
local LastDrop: any = nil
if script ~= nil then
	local ok, mod = pcall(function()
		return require(script.Parent.LastDrop)
	end)
	LastDrop = if ok then mod else nil
end

export type Select = {
	mapId: string,
	info: any, -- the MapList entry
	members: { any },
	leader: any,
	regionId: string,
	riftId: string?,
	endsAt: number,
	confirmed: boolean,
	lastRiftId: string?, -- the leader's last rift for this map when it opened the select (OT-212)
	-- OT-267: the leader's unlock state ([regionId] = unlocked, for gated regions only) and, for
	-- the screen, each locked gated region -> the region whose main questline opens it
	unlockOf: ((leader: any) -> ({ [string]: boolean }?, { [string]: string }?))?,
}

DropSelect.Kinds = { "region", "rift", "confirm" }

local function regionsOf(info: any): { string }
	return if type(info.regions) == "table" and #info.regions > 0 then info.regions else { info.id }
end

local function riftsOf(info: any, regionId: string): { any }
	local all = info.rifts
	local list = if type(all) == "table" then all[regionId] else nil
	return if type(list) == "table" then list else {}
end

local function dateOk(u: any, todayUtc: string): boolean
	return type(u.utc) == "string" and string.match(u.utc, "^%d%d%d%d%-%d%d%-%d%d$") ~= nil and todayUtc >= u.utc
end

-- Is `regionId` of this map selectable at `todayUtc` ("YYYY-MM-DD")? `unlock` (OT-267,
-- optional) is the leader's RegionUnlocks state for this map.
function DropSelect.regionOpen(info: any, regionId: string, todayUtc: string, unlock: { [string]: boolean }?): boolean
	local regions = regionsOf(info)
	if not table.find(regions, regionId) then
		return false
	end
	if regionId == regions[1] then
		return true
	end
	local unlocks = info.unlocks
	local u = if type(unlocks) == "table" then unlocks[regionId] else nil
	local gated = if type(unlock) == "table" then unlock[regionId] else nil
	if gated ~= nil then
		-- questline-gated (D167): the leader's questline decides; a date lock still applies
		if gated ~= true then
			return false
		end
		if type(u) == "table" and u.kind == "date" then
			return dateOk(u, todayUtc)
		end
		return true
	end
	if type(u) ~= "table" then
		return false
	end
	if u.kind == "open" then
		return true
	end
	if u.kind == "date" then
		return dateOk(u, todayUtc)
	end
	return false
end

-- The current leader's unlock state and lock reasons (nil, nil without `unlockOf`).
function DropSelect.unlockState(sel: Select): ({ [string]: boolean }?, { [string]: string }?)
	if sel.unlockOf == nil or sel.leader == nil then
		return nil, nil
	end
	local ok, state, lockedBy = pcall(sel.unlockOf :: any, sel.leader)
	if not ok then
		-- fail closed: every gated region stays shut when the state cannot be read
		return {}, nil
	end
	return state, lockedBy
end

-- The region's default rift: the one marked default, else the first by id; nil without rifts.
function DropSelect.defaultRift(info: any, regionId: string): string?
	local first: string? = nil
	for _, r in riftsOf(info, regionId) do
		if type(r) == "table" and type(r.id) == "string" then
			if r.default == true then
				return r.id
			end
			if first == nil or r.id < first then
				first = r.id
			end
		end
	end
	return first
end

local function hasRift(info: any, regionId: string, riftId: string): boolean
	for _, r in riftsOf(info, regionId) do
		if type(r) == "table" and r.id == riftId then
			return true
		end
	end
	return false
end

-- The map's regions in the shape LastDrop.openingPick expects ({ id, unlock?, rifts? }, the
-- first is the default). The default region is always open; another region carries the
-- MapList entry's `unlocks[regionId]`, or a closed marker when there is none, so both this
-- module and LastDrop fail closed the same way. OT-267: with the leader's unlock state, a gated
-- region the leader has not unlocked is closed, and an unlocked one is open (or its date lock).
function DropSelect.lastDropRegions(info: any, state: { [string]: boolean }?): { any }
	local out: { any } = {}
	for i, id in regionsOf(info) do
		local unlock: any = { kind = "open" }
		if i > 1 then
			local unlocks = info.unlocks
			local u = if type(unlocks) == "table" and type(unlocks[id]) == "table" then unlocks[id] else nil
			local gated = if type(state) == "table" then state[id] else nil
			if gated == false then
				unlock = { kind = "closed" }
			elseif gated == true then
				unlock = if u and u.kind == "date" then u else { kind = "open" }
			else
				unlock = u or { kind = "closed" }
			end
		end
		table.insert(out, { id = id, unlock = unlock, rifts = riftsOf(info, id) })
	end
	return out
end

-- A new select. `opening` (optional) is the leader's last drop for this map, read from the
-- leader's saved profile on the server (never from a client argument): LastDrop.get(profile.lastDrop, mapId).
-- The select opens on it through LastDrop.openingPick when it is still valid (region of this
-- map, unlocked now, rift still in it); otherwise on the standard default (OT-205 amendment,
-- docs/rift_points.md sections 4.3 and 7.1). `unlockOf` (OT-267, optional) gives a leader's
-- unlock state; the opening pick never lands on a region the leader has not unlocked.
function DropSelect.new(
	info: any,
	members: { any },
	now: number,
	seconds: number,
	opening: any?,
	todayUtc: string?,
	unlockOf: ((leader: any) -> ({ [string]: boolean }?, { [string]: string }?))?
): Select
	local region = regionsOf(info)[1]
	local rift = DropSelect.defaultRift(info, region)
	local lastRift: string? = nil
	local probe: any = { leader = members[1], unlockOf = unlockOf }
	local state = DropSelect.unlockState(probe)
	if opening ~= nil and LastDrop ~= nil then
		local r, rf, source = LastDrop.openingPick(opening, DropSelect.lastDropRegions(info, state), todayUtc or "")
		if source == "last" and type(r) == "string" and DropSelect.regionOpen(info, r, todayUtc or "", state) then
			local riftOk = if rf ~= nil then hasRift(info, r, rf) else DropSelect.defaultRift(info, r) == nil
			if riftOk then
				region, rift = r, rf
				lastRift = rf
			end
		end
	end
	return {
		mapId = info.id,
		info = info,
		members = table.clone(members),
		leader = members[1],
		regionId = region,
		riftId = rift,
		endsAt = now + seconds,
		confirmed = false,
		lastRiftId = lastRift,
		unlockOf = unlockOf,
	}
end

-- A request from `player`. Returns whether it changed the select (false: ignored).
function DropSelect.pick(sel: Select, player: any, kind: string, id: string?, todayUtc: string): boolean
	if player ~= sel.leader or sel.confirmed then
		return false
	end
	if kind == "confirm" then
		sel.confirmed = true
		return true
	elseif kind == "region" then
		if type(id) ~= "string" or not DropSelect.regionOpen(sel.info, id, todayUtc, (DropSelect.unlockState(sel))) then
			return false
		end
		if id ~= sel.regionId then
			sel.regionId = id
			sel.riftId = DropSelect.defaultRift(sel.info, id)
		end
		return true
	elseif kind == "rift" then
		if type(id) ~= "string" or not hasRift(sel.info, sel.regionId, id) then
			return false
		end
		sel.riftId = id
		return true
	end
	return false
end

-- A member leaves (or disconnects). Returns how many are left; the leader passes on.
function DropSelect.leave(sel: Select, player: any): number
	local i = table.find(sel.members, player)
	if i then
		table.remove(sel.members, i)
	end
	if sel.leader == player then
		sel.leader = sel.members[1]
	end
	return #sel.members
end

function DropSelect.secondsLeft(sel: Select, now: number): number
	return math.max(0, math.ceil(sel.endsAt - now))
end

function DropSelect.due(sel: Select, now: number): boolean
	return sel.confirmed or now >= sel.endsAt
end

-- The drop at launch: the pick if it is still valid, else the standard default for the whole
-- squad. Returns region, rift (nil: the map server's default) and whether the pick was replaced.
function DropSelect.final(sel: Select, todayUtc: string): (string, string?, boolean)
	local regionOk = DropSelect.regionOpen(sel.info, sel.regionId, todayUtc, (DropSelect.unlockState(sel)))
	local riftOk = sel.riftId == nil and DropSelect.defaultRift(sel.info, sel.regionId) == nil
		or (sel.riftId ~= nil and hasRift(sel.info, sel.regionId, sel.riftId))
	if regionOk and riftOk then
		return sel.regionId, sel.riftId, false
	end
	local region = regionsOf(sel.info)[1]
	return region, DropSelect.defaultRift(sel.info, region), true
end

-- The SquadState payload for the select phase (names and bands come from MapList on the client).
-- OT-267: `questUnlocks` is the leader's unlock state ([regionId] = unlocked, gated regions
-- only) and `questLocks` each gated region still locked -> the region whose main questline opens
-- it; both are absent when nothing is questline-gated.
function DropSelect.state(sel: Select, now: number, cap: number): { [string]: any }
	local unlocked, lockedBy = DropSelect.unlockState(sel)
	return {
		questUnlocks = if type(unlocked) == "table" and next(unlocked) ~= nil then unlocked else nil,
		questLocks = if type(lockedBy) == "table" and next(lockedBy) ~= nil then lockedBy else nil,
		phase = "select",
		mapId = sel.mapId,
		mapName = sel.info.name or sel.mapId,
		count = #sel.members,
		cap = cap,
		leaderId = if sel.leader then sel.leader.UserId else nil,
		regionId = sel.regionId,
		riftId = sel.riftId,
		lastRiftId = sel.lastRiftId,
		secondsLeft = DropSelect.secondsLeft(sel, now),
	}
end

return DropSelect
