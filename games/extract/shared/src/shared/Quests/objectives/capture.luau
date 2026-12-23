--!strict
-- CAPTURE OBJECTIVE (OT-140, pure; docs/quests.md section 2.2). Two variants:
--   hold_zone   stand in a map's EX_QuestZone for N seconds. The time counts while at least one
--               squad member who holds the contract is inside and alive; leaving or dying pauses
--               it (it never resets). A held zone makes noise like an extract, so it is a risk.
--   carry_item  pick up the raid's one quest item (spawned by the server at the EX_QuestItem
--               marker) and extract with it. It drops like loot when its carrier dies, a squad
--               mate can pick it up and finish, and it only counts at extraction.
-- The server module Server/QuestObjectives/Capture feeds positions and backpack counts into the
-- functions here and hands the events to QuestService.report, which shares them with every squad
-- member who holds the contract. Progress is only committed at extraction (Quests.commitRaid).
--
-- Events:
--   { kind = "zone_hold", zone = <zone id>, seconds = <whole seconds> }
--   { kind = "item_extracted", item = Capture.ItemId }
local Capture = {}

Capture.Kind = "capture"
Capture.Variants = table.freeze({ "hold_zone", "carry_item" })
Capture.ItemId = "quest_item" -- ItemDb: bound, never sold, never stashed (Capture.stripCarried)
Capture.ItemWeight = 2 -- the most backpack weight the quest item may use
Capture.MinRadius = 6 -- EX_QuestZone Radius attribute, studs
Capture.MaxRadius = 14
Capture.MaxZones = 3 -- EX_QuestZone markers per map
Capture.MaxItems = 1 -- EX_QuestItem markers per map
Capture.ZoneHeight = 8 -- a holder counts within this many studs above or below the marker
Capture.MinHoldSeconds = 20 -- a hold_zone daily (one raid)
Capture.MaxHoldSeconds = 45
Capture.MaxWeeklyHoldSeconds = 50 -- Config.Quests.MaxTargetCount
Capture.MaxWeeklyCarries = 3
Capture.NoiseRadius = 35 -- the same as an extract (Extraction.luau)
Capture.NoiseEvery = 1 -- seconds between a held zone's noise events
Capture.IdPattern = "^[a-z][a-z0-9_]*$"
Capture.MaxIdLength = 24

local function isId(v: any): boolean
	return type(v) == "string" and #v <= Capture.MaxIdLength and string.match(v, Capture.IdPattern) ~= nil
end

-- Is the contract's target well formed for its variant? Returns ok and the problems.
function Capture.validTarget(c: any): (boolean, { string })
	if type(c) ~= "table" or c.kind ~= Capture.Kind then
		return false, { "not a capture contract" }
	end
	local errs: { string } = {}
	local t = c.target
	if not table.find(Capture.Variants, c.variant) then
		table.insert(errs, `{c.id}: variant must be hold_zone or carry_item`)
	end
	if type(t) ~= "table" or type(t.count) ~= "number" or t.count % 1 ~= 0 then
		table.insert(errs, `{c.id}: target.count is required`)
		return false, errs
	end
	if c.variant == "hold_zone" then
		if t.zone ~= nil and not isId(t.zone) then
			table.insert(errs, `{c.id}: target.zone is a zone id (or nil for any zone)`)
		end
		local most = if c.tier == "weekly" then Capture.MaxWeeklyHoldSeconds else Capture.MaxHoldSeconds
		if t.count < Capture.MinHoldSeconds or t.count > most then
			table.insert(errs, `{c.id}: hold for {Capture.MinHoldSeconds} to {most} seconds`)
		end
	elseif c.variant == "carry_item" then
		if t.zone ~= nil then
			table.insert(errs, `{c.id}: carry_item names no zone`)
		end
		local most = if c.tier == "weekly" then Capture.MaxWeeklyCarries else 1
		if t.count < 1 or t.count > most then
			table.insert(errs, `{c.id}: carry 1 to {most} items`)
		end
	end
	if t.family ~= nil or t.killer ~= nil then
		table.insert(errs, `{c.id}: a capture contract names no mob or killer`)
	end
	return #errs == 0, errs
end

-- The objective function QuestService registers for "capture": progress one event adds.
function Capture.progress(c: any, event: any): number
	if type(c) ~= "table" or type(event) ~= "table" or c.kind ~= Capture.Kind then
		return 0
	end
	local t = c.target or {}
	if c.variant == "hold_zone" and event.kind == "zone_hold" then
		if t.zone ~= nil and t.zone ~= event.zone then
			return 0
		end
		local s = event.seconds
		return if type(s) == "number" and s > 0 then math.floor(s) else 0
	elseif c.variant == "carry_item" and event.kind == "item_extracted" and event.item == Capture.ItemId then
		return 1
	end
	return 0
end

-- Does this contract want this zone held? (a hold_zone contract naming it, or naming none)
function Capture.wantsZone(c: any, zoneId: string): boolean
	return type(c) == "table"
		and c.kind == Capture.Kind
		and c.variant == "hold_zone"
		and type(c.target) == "table"
		and (c.target.zone == nil or c.target.zone == zoneId)
end

function Capture.wantsItem(c: any): boolean
	return type(c) == "table" and c.kind == Capture.Kind and c.variant == "carry_item"
end

-- Map markers ------------------------------------------------------------------------------

export type Zone = { id: string, x: number, y: number, z: number, radius: number }

-- A zone marker's attributes ({ ZoneId, Radius }) as a zone, or nil and why.
function Capture.zoneFrom(attrs: any, x: number, y: number, z: number): (Zone?, string?)
	if type(attrs) ~= "table" then
		return nil, "no attributes"
	end
	local id, radius = attrs.ZoneId, attrs.Radius
	if not isId(id) then
		return nil, "ZoneId must be a lower_snake_case id"
	end
	if type(radius) ~= "number" or radius < Capture.MinRadius or radius > Capture.MaxRadius then
		return nil, `Radius must be {Capture.MinRadius} to {Capture.MaxRadius}`
	end
	return { id = id, x = x, y = y, z = z, radius = radius }, nil
end

-- Is a point inside the zone? A flat circle of `radius`, ZoneHeight studs up and down.
function Capture.inZone(zone: Zone, x: number, y: number, z: number): boolean
	local dx, dz = x - zone.x, z - zone.z
	return dx * dx + dz * dz <= zone.radius * zone.radius and math.abs(y - zone.y) <= Capture.ZoneHeight
end

-- Holding zones ----------------------------------------------------------------------------

-- A raider the server looks at: wants = { [zoneId] = true } for the zones a contract they hold
-- asks for (any = true for a contract naming no zone). squad groups members that share progress.
export type Holder = {
	userId: number,
	squad: string,
	alive: boolean,
	x: number,
	y: number,
	z: number,
	wants: { [string]: boolean },
	any: boolean,
}

export type HoldState = { acc: { [string]: number }, noise: { [string]: number } }

function Capture.newHold(): HoldState
	return { acc = {}, noise = {} }
end

-- Advance every zone by dt seconds. For each zone and squad with at least one live holder
-- inside who wants it, time builds up; each whole second becomes one event, credited to the
-- lowest user id of that squad inside (the report shares it with the rest of the squad).
-- Returns the reports ({ userId, event }) and the zones that make noise this step.
function Capture.holdStep(
	state: HoldState,
	zones: { Zone },
	holders: { Holder },
	dt: number
): ({ { userId: number, event: any } }, { Zone })
	local reports: { { userId: number, event: any } } = {}
	local noisy: { Zone } = {}
	if dt <= 0 then
		return reports, noisy
	end
	for _, zone in zones do
		local credit: { [string]: number } = {}
		for _, h in holders do
			if
				h.alive
				and (h.any or h.wants[zone.id] == true)
				and Capture.inZone(zone, h.x, h.y, h.z)
				and (credit[h.squad] == nil or h.userId < credit[h.squad])
			then
				credit[h.squad] = h.userId
			end
		end
		local squads: { string } = {}
		for squad in credit do
			table.insert(squads, squad)
		end
		table.sort(squads)
		for _, squad in squads do
			local key = `{zone.id}|{squad}`
			local acc = (state.acc[key] or 0) + dt
			local whole = math.floor(acc + 1e-9)
			state.acc[key] = acc - whole
			if whole > 0 then
				table.insert(
					reports,
					{ userId = credit[squad], event = { kind = "zone_hold", zone = zone.id, seconds = whole } }
				)
			end
		end
		if #squads > 0 then
			local n = (state.noise[zone.id] or Capture.NoiseEvery) + dt
			if n >= Capture.NoiseEvery then
				n = 0
				table.insert(noisy, zone)
			end
			state.noise[zone.id] = n
		else
			state.noise[zone.id] = nil -- the next holder makes noise straight away
		end
	end
	return reports, noisy
end

-- The quest item ---------------------------------------------------------------------------

-- state: "waiting" (not spawned), "ground", "carried", "done" (extracted) or "lost".
export type CarryState = { state: string, carrier: number?, extractedBy: number? }

function Capture.newCarry(): CarryState
	return { state = "waiting", carrier = nil, extractedBy = nil }
end

function Capture.spawned(carry: CarryState)
	if carry.state == "waiting" then
		carry.state = "ground"
	end
end

-- Who carries the item, from the raid backpacks ({ [userId] = quest items held }). The backpack
-- is the truth: a pickup, a drop (death or the drop button) and a squad mate's pickup all show
-- up here. Returns the carrier's user id (or nil).
function Capture.sync(carry: CarryState, held: { [number]: number }): number?
	if carry.state == "done" or carry.state == "lost" or carry.state == "waiting" then
		return carry.carrier
	end
	local who: number? = nil
	for userId, n in held do
		if n > 0 and (who == nil or userId < who) then
			who = userId
		end
	end
	if who then
		carry.state = "carried"
		carry.carrier = who
	elseif carry.state == "carried" then
		carry.state = "ground" -- dropped: on the ground until someone takes it
		carry.carrier = nil
	end
	return carry.carrier
end

-- The carrier left the raid without extracting (disconnect): the item is gone, like loot.
function Capture.lose(carry: CarryState, userId: number)
	if carry.state == "carried" and carry.carrier == userId then
		carry.state = "lost"
		carry.carrier = nil
	end
end

-- A player extracts carrying `held` quest items. Only then does the item count: returns the
-- event to report (nil when they did not have it).
function Capture.extract(carry: CarryState, userId: number, held: number): any
	if held < 1 or carry.state == "done" or carry.state == "lost" or carry.state == "waiting" then
		return nil
	end
	carry.state = "done"
	carry.carrier = nil
	carry.extractedBy = userId
	return { kind = "item_extracted", item = Capture.ItemId }
end

-- The quest item never reaches the stash: take it out of the extracted items before they are
-- banked (it has no stash value and cannot be sold). Returns how many were taken.
function Capture.stripCarried(carried: { [string]: number }): number
	local n = carried[Capture.ItemId] or 0
	carried[Capture.ItemId] = nil
	return n
end

return Capture
