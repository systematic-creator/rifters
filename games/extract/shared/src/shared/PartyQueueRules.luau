--!strict
-- Pure rules for the Delve / Ready-Up party queue (OT-237, H7, D178; docs/hub.md, bible 09-ui).
-- Parties live on one Hub server. The server (PartyQueue) owns a Book of parties and calls
-- these functions with the requesting player's UserId; clients only send requests. Nothing
-- here touches Instances, so the spec drives every rule offline.
--
--   * Modes: Solo caps a party at 1, Duos at 2, Party at 4 (and never above the map's
--     playerCap). Leader-only: invite, kick, promote, mode, fill, map pick and Launch Now.
--   * Every member must be Ready before anything launches; any change to the roster, mode,
--     fill or map clears Ready and leaves the fill queue.
--   * Launch: Solo, Fill Off, or a full party, all ready, launches at once. Fill On with open
--     seats queues: same-Hub Fill On parties that picked the same map and mode are packed
--     together (oldest first, never above the cap); a pack that fills launches, and after
--     LaunchNowSeconds the leader may launch with whoever is in the pack.
--   * Invites expire after InviteSeconds; a player who leaves the server leaves cleanly.
--
-- Variant queues (spec 08 section 14; D263, D273, D294, D355): normal and variant versions
-- of a map have separate queues, so the queue key carries the map, the variant and the mode.
-- A partly filled queue never launches on its own: it launches only on Launch Now, or when
-- full. A variant queue that has waited MergeOfferSeconds offers to merge into the normal
-- queue of the same map; the merge runs only when the leader chooses it, marks the party as
-- merged, and still launches only on Launch Now. queueCounts reports how many players wait
-- in each queue for the queue screens.

local Rules = {}

Rules.Modes = { solo = 1, duos = 2, party = 4 } :: { [string]: number }
Rules.ModeOrder = { "solo", "duos", "party" }
Rules.ModeNames = { solo = "Solo", duos = "Duos", party = "Party" } :: { [string]: string }
Rules.MaxParty = 4
Rules.InviteSeconds = 30
Rules.LaunchNowSeconds = 18 -- D178: 15 to 20 s, then Launch Now
Rules.MergeOfferSeconds = 90 -- D355: a variant queue offers to merge after 90 s
Rules.Variants = { "normal", "variant" }
Rules.Actions = {
	"invite",
	"accept",
	"decline",
	"leave",
	"kick",
	"promote",
	"ready",
	"mode",
	"fill",
	"map",
	"launch",
}

export type Party = {
	id: number,
	leader: number,
	members: { number },
	ready: { [number]: boolean? },
	mode: string,
	fill: boolean,
	mapId: string?,
	variant: string, -- "normal" or "variant"; the two never share a queue (D273)
	merged: boolean?, -- true once a variant party chose to merge into the normal queue (D294)
	invites: { [number]: number }, -- invited UserId -> expires at
	queuedAt: number?, -- set while waiting in the fill queue
}

export type Book = {
	parties: { [number]: Party },
	partyOf: { [number]: number },
	nextId: number,
}

export type Request = {
	action: string,
	target: number?,
	mode: string?,
	on: boolean?,
	mapId: string?,
	partyId: number?,
}

function Rules.newBook(): Book
	return { parties = {}, partyOf = {}, nextId = 1 }
end

-- ---------------------------------------------------------------- requests

local FIELDS =
	{ action = "string", target = "number", mode = "string", on = "boolean", mapId = "string", partyId = "number" }

local function wholeId(v: any): number?
	if type(v) ~= "number" or v ~= v or v ~= math.floor(v) or v < 1 or v >= 2 ^ 53 then
		return nil
	end
	return v
end

-- Checks one client request for shape: a flat table of known fields with the right types and
-- the fields its action needs. Anything else is nil (the server flags it).
function Rules.parseRequest(raw: any): Request?
	if type(raw) ~= "table" or getmetatable(raw) ~= nil then
		return nil
	end
	local n = 0
	for k, v in raw do
		n += 1
		if type(k) ~= "string" or FIELDS[k] == nil or type(v) ~= FIELDS[k] or n > 6 then
			return nil
		end
		if type(v) == "string" and (#v < 1 or #v > 40) then
			return nil
		end
	end
	local action = raw.action
	if type(action) ~= "string" or not table.find(Rules.Actions, action) then
		return nil
	end
	local req: Request = { action = action }
	if raw.target ~= nil then
		req.target = wholeId(raw.target)
		if req.target == nil then
			return nil
		end
	end
	if raw.partyId ~= nil then
		req.partyId = wholeId(raw.partyId)
		if req.partyId == nil then
			return nil
		end
	end
	if raw.mode ~= nil then
		if Rules.Modes[raw.mode] == nil then
			return nil
		end
		req.mode = raw.mode
	end
	if raw.mapId ~= nil then
		if string.find(raw.mapId, "[^%w_]") then
			return nil
		end
		req.mapId = raw.mapId
	end
	req.on = raw.on
	local needs = {
		invite = "target",
		kick = "target",
		promote = "target",
		accept = "partyId",
		decline = "partyId",
		ready = "on",
		fill = "on",
		mode = "mode",
		map = "mapId",
	}
	local need = needs[action]
	if need and (req :: any)[need] == nil then
		return nil
	end
	return req
end

-- ---------------------------------------------------------------- parties

function Rules.partyFor(book: Book, uid: number): Party?
	local id = book.partyOf[uid]
	return if id then book.parties[id] else nil
end

-- The player's party, made (Solo, Fill Off, leader of one) if they have none.
function Rules.ensure(book: Book, uid: number): Party
	local party = Rules.partyFor(book, uid)
	if party then
		return party
	end
	local id = book.nextId
	book.nextId += 1
	local p: Party = {
		id = id,
		leader = uid,
		members = { uid },
		ready = {},
		mode = "solo",
		fill = false,
		mapId = nil,
		variant = "normal",
		invites = {},
		queuedAt = nil,
	}
	book.parties[id] = p
	book.partyOf[uid] = id
	return p
end

-- The seat cap: the mode's cap, never above the map's player cap.
function Rules.cap(party: Party, mapCap: number?): number
	local cap = Rules.Modes[party.mode] or 1
	if type(mapCap) == "number" and mapCap >= 1 then
		cap = math.min(cap, mapCap)
	end
	return cap
end

-- Something about the party changed: nobody is ready any more and it leaves the fill queue.
local function reset(party: Party)
	party.ready = {}
	party.queuedAt = nil
end

local function pendingInvites(party: Party, now: number): number
	local n = 0
	for _, expires in party.invites do
		if expires > now then
			n += 1
		end
	end
	return n
end

local function isLeader(book: Book, uid: number): (Party?, string?)
	local party = Rules.partyFor(book, uid)
	if not party then
		return nil, "You are not in a party."
	end
	if party.leader ~= uid then
		return nil, "Only the party leader can do that."
	end
	return party, nil
end

-- Removes a player from their party (leaving the server, accepting another invite, kicked).
-- The next member leads; an empty party is gone. Their pending invites everywhere are dropped.
function Rules.leave(book: Book, uid: number)
	local party = Rules.partyFor(book, uid)
	book.partyOf[uid] = nil
	for _, p in book.parties do
		p.invites[uid] = nil
	end
	if not party then
		return
	end
	local i = table.find(party.members, uid)
	if i then
		table.remove(party.members, i)
	end
	if #party.members == 0 then
		book.parties[party.id] = nil
		return
	end
	if party.leader == uid then
		party.leader = party.members[1]
	end
	reset(party)
end

function Rules.invite(book: Book, uid: number, target: number, now: number, mapCap: number?): (boolean, string?)
	local party, err = isLeader(book, uid)
	if not party then
		return false, err
	end
	if target == uid or table.find(party.members, target) then
		return false, "Already in your party."
	end
	if #party.members + pendingInvites(party, now) >= Rules.cap(party, mapCap) then
		return false, "Your party is full for this mode."
	end
	party.invites[target] = now + Rules.InviteSeconds
	return true, nil
end

function Rules.accept(book: Book, uid: number, partyId: number, now: number, mapCap: number?): (boolean, string?)
	local party = book.parties[partyId]
	local expires = if party then party.invites[uid] else nil
	if not party or not expires or expires <= now then
		return false, "That invite has expired."
	end
	party.invites[uid] = nil
	if #party.members >= Rules.cap(party, mapCap) then
		return false, "That party is full."
	end
	Rules.leave(book, uid)
	table.insert(party.members, uid)
	book.partyOf[uid] = party.id
	reset(party)
	return true, nil
end

function Rules.decline(book: Book, uid: number, partyId: number): (boolean, string?)
	local party = book.parties[partyId]
	if not party or party.invites[uid] == nil then
		return false, "No such invite."
	end
	party.invites[uid] = nil
	return true, nil
end

function Rules.kick(book: Book, uid: number, target: number): (boolean, string?)
	local party, err = isLeader(book, uid)
	if not party then
		return false, err
	end
	if target == uid or not table.find(party.members, target) then
		return false, "Not in your party."
	end
	Rules.leave(book, target)
	return true, nil
end

function Rules.promote(book: Book, uid: number, target: number): (boolean, string?)
	local party, err = isLeader(book, uid)
	if not party then
		return false, err
	end
	if target == uid or not table.find(party.members, target) then
		return false, "Not in your party."
	end
	party.leader = target
	return true, nil
end

function Rules.setMode(book: Book, uid: number, mode: string, mapCap: number?): (boolean, string?)
	local party, err = isLeader(book, uid)
	if not party then
		return false, err
	end
	if Rules.Modes[mode] == nil then
		return false, "Unknown mode."
	end
	local old = party.mode
	party.mode = mode
	if #party.members > Rules.cap(party, mapCap) then
		party.mode = old
		return false, "Too many members for that mode."
	end
	reset(party)
	return true, nil
end

function Rules.setFill(book: Book, uid: number, on: boolean): (boolean, string?)
	local party, err = isLeader(book, uid)
	if not party then
		return false, err
	end
	party.fill = on
	reset(party)
	return true, nil
end

-- `isOpen(mapId)` says whether the map is registered and its Realm unlocked.
function Rules.pickMap(book: Book, uid: number, mapId: string, isOpen: (string) -> boolean): (boolean, string?)
	local party, err = isLeader(book, uid)
	if not party then
		return false, err
	end
	if not isOpen(mapId) then
		return false, "That Realm is locked."
	end
	party.mapId = mapId
	reset(party)
	return true, nil
end

-- The map version a party queues for: "normal" or "variant" (D273). Anything else a caller
-- may have stored counts as normal, so the two queues can never mix by accident.
local function variantOf(party: Party): string
	return if party.variant == "variant" then "variant" else "normal"
end

-- One queue's key: the map, the variant and the mode. Normal and variant versions of a map
-- never share a queue (D273), and neither do different modes.
function Rules.queueKey(mapId: string?, variant: string, mode: string): string
	return `{mapId or ""}|{variant}|{mode}`
end

-- Leader-only, like the map pick: chooses the normal or variant version of the picked map.
-- Changing it clears Ready, leaves the fill queue and drops any earlier merge mark.
function Rules.setVariant(book: Book, uid: number, variant: string): (boolean, string?)
	local party, err = isLeader(book, uid)
	if not party then
		return false, err
	end
	if not table.find(Rules.Variants, variant) then
		return false, "Unknown variant."
	end
	party.variant = variant
	party.merged = nil
	reset(party)
	return true, nil
end

function Rules.setReady(book: Book, uid: number, on: boolean): (boolean, string?)
	local party = Rules.partyFor(book, uid)
	if not party then
		return false, "You are not in a party."
	end
	if on and party.mapId == nil then
		return false, "The leader picks a map first."
	end
	party.ready[uid] = if on then true else nil
	if not on then
		party.queuedAt = nil
	end
	return true, nil
end

function Rules.allReady(party: Party): boolean
	for _, uid in party.members do
		if not party.ready[uid] then
			return false
		end
	end
	return #party.members > 0
end

-- What the party does next: "need_map", "not_ready", "launch" (now) or "queue" (Fill On with
-- open seats).
function Rules.launchState(party: Party, mapCap: number?): string
	if party.mapId == nil then
		return "need_map"
	end
	if not Rules.allReady(party) then
		return "not_ready"
	end
	if party.mode == "solo" or not party.fill or #party.members >= Rules.cap(party, mapCap) then
		return "launch"
	end
	return "queue"
end

-- ---------------------------------------------------------------- fill queue

export type Pack = { key: string, parties: { Party }, size: number, cap: number, since: number }

-- The fill queue packed into groups: parties waiting in the same queue (map, variant and
-- mode), oldest first, each placed in the first pack it fits (never above the cap).
function Rules.packs(book: Book, capOf: (Party) -> number): { Pack }
	local waiting: { Party } = {}
	for _, p in book.parties do
		if p.queuedAt ~= nil then
			table.insert(waiting, p)
		end
	end
	table.sort(waiting, function(a, b)
		return if a.queuedAt == b.queuedAt then a.id < b.id else (a.queuedAt :: number) < (b.queuedAt :: number)
	end)
	local out: { Pack } = {}
	for _, p in waiting do
		local key = Rules.queueKey(p.mapId, variantOf(p), p.mode)
		local cap = capOf(p)
		local placed = false
		for _, pack in out do
			if pack.key == key and pack.size + #p.members <= pack.cap then
				table.insert(pack.parties, p)
				pack.size += #p.members
				placed = true
				break
			end
		end
		if not placed then
			table.insert(
				out,
				{ key = key, parties = { p }, size = #p.members, cap = cap, since = p.queuedAt :: number }
			)
		end
	end
	return out
end

-- One step of the queue: expires invites, queues parties that are ready to fill, and returns
-- the groups to launch now (each a list of parties going to one server). A launched party is
-- left in the book; the server dissolves it once the teleport is sent.
function Rules.tick(book: Book, now: number, capOf: (Party) -> number): { { Party } }
	local launches: { { Party } } = {}
	for _, p in book.parties do
		for uid, expires in p.invites do
			if expires <= now then
				p.invites[uid] = nil
			end
		end
		local state = Rules.launchState(p, capOf(p))
		if state == "launch" then
			p.queuedAt = nil
			table.insert(launches, { p })
		elseif state == "queue" then
			if p.queuedAt == nil then
				p.queuedAt = now
			end
		else
			p.queuedAt = nil
		end
	end
	for _, pack in Rules.packs(book, capOf) do
		if pack.size >= pack.cap then
			table.insert(launches, pack.parties)
		end
	end
	return launches
end

-- The pack a queued party is in, if any.
function Rules.packOf(book: Book, party: Party, capOf: (Party) -> number): Pack?
	if party.queuedAt == nil then
		return nil
	end
	for _, pack in Rules.packs(book, capOf) do
		if table.find(pack.parties, party) then
			return pack
		end
	end
	return nil
end

-- Seconds until the leader may Launch Now (0 = now), or nil when the party is not queued.
function Rules.launchNowIn(party: Party, now: number): number?
	if party.queuedAt == nil then
		return nil
	end
	return math.max(0, Rules.LaunchNowSeconds - (now - party.queuedAt))
end

-- Seconds until a queued variant party is offered a merge into the normal queue of the same
-- map (0 = offered now), or nil when no offer can come: a normal party, a party that already
-- merged, or one that is not waiting in the fill queue (D355).
function Rules.mergeOfferIn(party: Party, now: number): number?
	if variantOf(party) ~= "variant" or party.merged or party.queuedAt == nil then
		return nil
	end
	return math.max(0, Rules.MergeOfferSeconds - (now - party.queuedAt))
end

-- Merge by choice only (D294, D355): the leader of a variant party that has waited
-- MergeOfferSeconds moves their party into the normal queue of the same map and mode. The
-- party keeps its place in line and its Ready state, is marked merged so the screens can
-- show the merge happened, and still launches only on Launch Now (or when the pack fills).
-- Nothing merges on its own: tick never calls this.
function Rules.mergeIntoNormal(book: Book, uid: number, now: number): (boolean, string?)
	local party, err = isLeader(book, uid)
	if not party then
		return false, err
	end
	if variantOf(party) ~= "variant" then
		return false, "This party is already in the normal queue."
	end
	if party.queuedAt == nil then
		return false, "Not in the fill queue."
	end
	local wait = Rules.mergeOfferIn(party, now)
	if wait ~= nil and wait > 0 then
		return false, `Merge offer in {math.ceil(wait)} s.`
	end
	party.variant = "normal"
	party.merged = true
	return true, nil
end

export type QueueCount = {
	key: string,
	mapId: string?,
	variant: string,
	mode: string,
	waiting: number, -- players waiting in this queue
	parties: number, -- parties waiting in this queue
	cap: number, -- seats a full pack in this queue takes
	since: number, -- when the longest-waiting party in this queue queued
}

-- How many players wait in each queue, for the queue screens (D294): one row per queue key
-- (map, variant and mode) that has anyone waiting, longest-waiting queue first is not
-- promised; rows come sorted by key so every screen shows the same order.
function Rules.queueCounts(book: Book, capOf: (Party) -> number): { QueueCount }
	local byKey: { [string]: QueueCount } = {}
	for _, p in book.parties do
		if p.queuedAt ~= nil then
			local variant = variantOf(p)
			local key = Rules.queueKey(p.mapId, variant, p.mode)
			local row = byKey[key]
			if row == nil then
				row = {
					key = key,
					mapId = p.mapId,
					variant = variant,
					mode = p.mode,
					waiting = 0,
					parties = 0,
					cap = capOf(p),
					since = p.queuedAt,
				}
				byKey[key] = row
			end
			row.waiting += #p.members
			row.parties += 1
			if p.queuedAt < row.since then
				row.since = p.queuedAt
			end
		end
	end
	local out: { QueueCount } = {}
	for _, row in byKey do
		table.insert(out, row)
	end
	table.sort(out, function(a, b)
		return a.key < b.key
	end)
	return out
end

-- Launch Now: the leader of a queued party, once LaunchNowSeconds have passed, takes their
-- whole pack. Returns the parties to launch.
function Rules.launchNow(book: Book, uid: number, now: number, capOf: (Party) -> number): ({ Party }?, string?)
	local party, err = isLeader(book, uid)
	if not party then
		return nil, err
	end
	local wait = Rules.launchNowIn(party, now)
	if wait == nil then
		return nil, "Not in the fill queue."
	end
	if wait > 0 then
		return nil, `Launch Now in {math.ceil(wait)} s.`
	end
	local pack = Rules.packOf(book, party, capOf)
	return if pack then pack.parties else { party }, nil
end

-- The players a launch group sends, in party order.
function Rules.members(group: { Party }): { number }
	local out: { number } = {}
	for _, p in group do
		for _, uid in p.members do
			table.insert(out, uid)
		end
	end
	return out
end

-- Dissolves a launched party (its members go; they come back with a fresh party).
function Rules.dissolve(book: Book, party: Party)
	for _, uid in party.members do
		book.partyOf[uid] = nil
	end
	for _, p in book.parties do
		for _, uid in party.members do
			p.invites[uid] = nil
		end
	end
	book.parties[party.id] = nil
end

-- ---------------------------------------------------------------- realms and maps

export type MapCard = { id: string, name: string, tier: number, cap: number }
export type RealmCard = { id: string, name: string, open: boolean, requirement: string?, maps: { MapCard } }

-- The left side of the panel: one card per Realm (HubDistricts wedge order) with its maps
-- (MapList entries whose genre the Realm holds). A Realm with no registered map is locked
-- and says why.
function Rules.cards(mapList: { any }, wedges: { any }): { RealmCard }
	local out: { RealmCard } = {}
	for _, w in wedges do
		local maps: { MapCard } = {}
		for _, entry in mapList do
			if table.find(w.genreIds, entry.genre) then
				table.insert(maps, {
					id = entry.id,
					name = entry.name,
					tier = entry.tier or 1,
					cap = entry.playerCap or Rules.MaxParty,
				})
			end
		end
		local open = #maps > 0 and w.locked ~= true
		table.insert(out, {
			id = w.id,
			name = w.name,
			open = open,
			requirement = if open then nil else "Opens when its first map arrives",
			maps = maps,
		})
	end
	return out
end

function Rules.mapOpen(cards: { RealmCard }, mapId: string): (boolean, MapCard?)
	for _, realm in cards do
		for _, m in realm.maps do
			if m.id == mapId then
				return realm.open, m
			end
		end
	end
	return false, nil
end

-- ---------------------------------------------------------------- the client's view

-- What one player sees: their party (roster, leader, ready, mode, fill, map, state, queue
-- and Launch Now timing) and the invites waiting for them. Plain data for the client.
function Rules.view(book: Book, uid: number, now: number, capOf: (Party) -> number): { [string]: any }
	local party = Rules.ensure(book, uid)
	local roster = {}
	for _, m in party.members do
		table.insert(roster, { userId = m, ready = party.ready[m] == true, leader = m == party.leader })
	end
	local pack = Rules.packOf(book, party, capOf)
	local invites = {}
	for _, p in book.parties do
		local expires = p.invites[uid]
		if expires and expires > now and p.id ~= party.id then
			table.insert(invites, { partyId = p.id, leader = p.leader, mapId = p.mapId, mode = p.mode })
		end
	end
	table.sort(invites, function(a, b)
		return a.partyId < b.partyId
	end)
	return {
		partyId = party.id,
		leader = party.leader,
		isLeader = party.leader == uid,
		roster = roster,
		mode = party.mode,
		fill = party.fill,
		mapId = party.mapId,
		cap = capOf(party),
		state = Rules.launchState(party, capOf(party)),
		filling = if pack then pack.size else nil,
		launchNowIn = Rules.launchNowIn(party, now),
		variant = variantOf(party),
		merged = party.merged == true,
		mergeOfferIn = Rules.mergeOfferIn(party, now),
		queueCounts = Rules.queueCounts(book, capOf),
		invites = invites,
	}
end

return Rules
