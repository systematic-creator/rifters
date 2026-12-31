--!strict
-- Server-validated Personal Realm entry and return (OT-467, spec 03 section 5, quick fix 11).
-- Pure: no Roblox services. PersonalRealmService feeds it what the server saw and does the
-- moves; the tests drive it directly.
--   * enter and return are server requests; the server checks the requester, the slot owner,
--     visit permission (Private until parties ship, D291: only the owner enters), that the
--     character is alive and in the hub, and the distance to the anchor;
--   * the server records who is inside which pocket (the book); each occupied pocket gets one
--     server floor, counted in the hub's 3,200 server part budget;
--   * a player who disconnects inside is sent back to the hub when they rejoin.
local Rules = {}

Rules.MaxAnchorDistance = 18 -- studs from the pad, the same reach as the Realm's base actions
Rules.PocketHeight = 4096 -- pockets sit far above the hub, one per slot
Rules.PocketSpacing = 1024
Rules.FloorParts = 1 -- server parts per occupied pocket
Rules.FloorInset = 0.05 -- studs the server floor sits inside the drawn clearing
Rules.HubPartBudget = 3200
Rules.FallDepth = 10 -- below the floor by this much: put back at the pocket spawn
Rules.LeaveRadius = 128 -- further than this from the pocket origin: no longer inside
Rules.Visit = "private" -- D291: until parties ship, only the owner enters

-- The pocket origin (x, y, z) for a slot; the same spot the client renders it at.
function Rules.origin(slot: number): (number, number, number)
	return slot * Rules.PocketSpacing, Rules.PocketHeight, 0
end

-- The clearing's side for a pocket tier (PersonalRealmTemplates.layout's `size`).
function Rules.pocketSize(tier: any): number
	local t = if type(tier) == "number" and tier == tier then math.clamp(math.floor(tier), 1, 3) else 1
	return 48 + 16 * (t - 1)
end

-- Where a player lands inside (local to the origin): in front of the return rift.
function Rules.spawnOffset(size: number): (number, number, number)
	return 0, 4, size / 2 - 5 - 11
end

-- Hub server parts with every slot's pocket occupied.
function Rules.floorBudget(slots: number): number
	return slots * Rules.FloorParts
end

export type Seen = {
	userId: number, -- the requester (the server's Player, never a client value)
	slot: number?, -- the requester's assigned slot (ex_plot_slot), if any
	slotOwner: number?, -- who owns that slot's pad right now (ex_plot_owner)
	alive: boolean,
	inHub: boolean, -- the character stands in the hub, not in a pocket or elsewhere
	distance: number, -- studs from the character to the pad
}

-- Whether the server may move this player into their pocket. Returns ok and a reason.
function Rules.checkEnter(book: Book, seen: Seen): (boolean, string?)
	if book.inside[seen.userId] then
		return false, "inside"
	end
	if type(seen.slot) ~= "number" or seen.slotOwner ~= seen.userId then
		return false, "not_owner" -- Private: only the owner enters their own Realm
	end
	if not seen.alive then
		return false, "dead"
	end
	if not seen.inHub then
		return false, "not_in_hub"
	end
	local d = seen.distance
	if type(d) ~= "number" or d ~= d or d > Rules.MaxAnchorDistance then
		return false, "too_far"
	end
	return true, nil
end

-- Whether the server may send this player back to the hub.
function Rules.checkReturn(book: Book, userId: number, alive: boolean): (boolean, string?)
	if not book.inside[userId] then
		return false, "not_inside"
	end
	if not alive then
		return false, "dead"
	end
	return true, nil
end

export type Book = {
	inside: { [number]: number }, -- userId -> slot of the pocket they are in
	floors: { [number]: number }, -- slot -> userId whose visit keeps its floor
	rejoinHome: { [number]: boolean }, -- left while inside: back to the hub on rejoin
}

function Rules.newBook(): Book
	return { inside = {}, floors = {}, rejoinHome = {} }
end

-- Records an entry. Returns whether the slot needs a new floor.
function Rules.enter(book: Book, userId: number, slot: number): boolean
	book.inside[userId] = slot
	book.rejoinHome[userId] = nil
	local needs = book.floors[slot] == nil
	book.floors[slot] = userId
	return needs
end

-- Records a leave (return, death, respawn or a move out of the pocket). Returns the slot
-- whose floor should go, or nil.
function Rules.leave(book: Book, userId: number): number?
	local slot = book.inside[userId]
	if not slot then
		return nil
	end
	book.inside[userId] = nil
	if book.floors[slot] == userId then
		book.floors[slot] = nil
		return slot
	end
	return nil
end

-- A disconnect: like a leave, and remembers to send them home if they rejoin this server.
function Rules.disconnect(book: Book, userId: number): number?
	local wasInside = book.inside[userId] ~= nil
	local slot = Rules.leave(book, userId)
	if wasInside then
		book.rejoinHome[userId] = true
	end
	return slot
end

-- A (re)join: true when the player left from inside and must be put in the hub. Clears it.
function Rules.rejoin(book: Book, userId: number): boolean
	local home = book.rejoinHome[userId] == true
	book.rejoinHome[userId] = nil
	return home
end

-- How many pockets have a server floor now.
function Rules.floorCount(book: Book): number
	local n = 0
	for _ in book.floors do
		n += 1
	end
	return n
end

return table.freeze(Rules)
