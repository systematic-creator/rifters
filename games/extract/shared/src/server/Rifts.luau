--!strict
-- Rift points on the map server (OT-202; docs/rift_points.md section 5). Looks up the map's
-- EX_RiftPoint zones, resolves where each arriving player drops and hands out landing slots.
--   * The drop is resolved once per player from the join data, never from a client remote:
--     ManifestSchema.resolveRegion then ManifestSchema.resolveRift. A player without teleport
--     data (a rejoin, a direct join, Studio) lands at the raid's drop when the raid already has
--     one, else at the default rift of the default region. A map without rifts returns no
--     rift and RaidManager keeps today's random EX_RaidSpawn.
--   * Slots go in arrival order per rift on RiftRules' ring (ring size: the map's player cap,
--     2 to 8), each dropped to the floor with a raycast and falling back to the zone centre.
--   * Exfil states (OT-203, section 6.1) come from RiftRules.state: the settle, the home lock
--     (the raid's drop rift), closing after an exit, the final call and locked regions. They
--     are published as the RiftState and RiftSealedLeft attributes of each rift zone.
--   * The arrival hush (OT-204, section 6.4): for RiftHushSeconds after landing a player has the
--     RiftHush attribute; killers and mobs do not target them and killer pressure does not lure
--     toward them. It ends early on an attack or HushLeaveStuds outside the zone. For
--     HushGraceSeconds after it ends the player has RiftHushGrace (no first mob ring spawn yet).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ManifestSchema = require(Shared:WaitForChild("ManifestSchema"))
local Markers = require(Shared:WaitForChild("Markers"))
local RiftRules = require(Shared:WaitForChild("RiftRules"))

local Rifts = {}

export type Rift = { id: string, name: string, regionId: string, part: BasePart }
export type Host = {
	byId: { [string]: Rift },
	list: { Rift },
	ring: number, -- slots on each rift's ring
	arrivals: { [string]: number }, -- rift id -> players placed so far
	drop: { regionId: string, riftId: string }?, -- the raid's drop (the first resolved one)
	byPart: { [BasePart]: Rift },
	closedUntil: { [string]: number }, -- rift id -> raid second its closing ends
	regionOpen: { [string]: boolean }, -- region id -> unlocked (a date or community lock seals its rifts)
	hush: { [any]: Hush }, -- player -> their arrival hush (OT-204)
	hushedOnce: { [any]: boolean }, -- a player's first landing only
}
type Hush = { rift: Rift, landedAt: number, attacked: boolean, endedAt: number? }

Rifts.HushGraceSeconds = 5 -- after the hush ends, no first ring spawn for this long
export type Drop = { regionId: string, riftId: string?, slot: number? }

-- The map's rifts: every manifest rift with its marker (rift_check guarantees one each).
function Rifts.new(manifest: any, parts: { BasePart }): Host
	local entry: { [string]: { name: string, regionId: string } } = {}
	local regionOpen: { [string]: boolean } = {}
	for _, r in ManifestSchema.regions(manifest) do
		regionOpen[r.id] = type(r.unlock) ~= "table" or r.unlock.kind == "open"
		if type(r.rifts) == "table" then
			for _, e in r.rifts do
				entry[e.id] = { name = e.name, regionId = r.id }
			end
		end
	end
	local host: Host = {
		byId = {},
		list = {},
		ring = math.clamp(
			if type(manifest.playerCap) == "number" then manifest.playerCap else 4,
			2,
			RiftRules.MaxSlots
		),
		arrivals = {},
		drop = nil,
		byPart = {},
		closedUntil = {},
		regionOpen = regionOpen,
		hush = {},
		hushedOnce = {},
	}
	for _, part in parts do
		local raw = part:GetAttribute(Markers.RiftAttributes.RiftId)
		local id: string = if type(raw) == "string" then raw else ""
		local known = entry[id]
		if known and not host.byId[id] then
			local rift: Rift = { id = id, name = known.name, regionId = known.regionId, part = part }
			host.byId[id] = rift
			host.byPart[part] = rift
			table.insert(host.list, rift)
		end
	end
	table.sort(host.list, function(a, b)
		return a.id < b.id
	end)
	return host
end

function Rifts.hasRifts(host: Host): boolean
	return #host.list > 0
end

-- Where a player drops. teleportData is untrusted (nil when there is none); `region` is the
-- caller's ManifestSchema.resolveRegion of it (resolved here when not given). The first
-- resolved drop becomes the raid's drop; a player with no teleport data joins it.
function Rifts.resolve(host: Host, manifest: any, teleportData: any, region: string?): Drop
	if teleportData == nil and host.drop then
		return { regionId = host.drop.regionId, riftId = host.drop.riftId }
	end
	local regionId = region or ManifestSchema.resolveRegion(manifest, teleportData)
	if not Rifts.hasRifts(host) then
		return { regionId = regionId, riftId = nil }
	end
	local riftId = ManifestSchema.resolveRift(manifest, regionId, teleportData)
	if riftId == "" or not host.byId[riftId] then
		-- the region has no rifts (or no marker): the default rift of the default region
		local default = ManifestSchema.regions(manifest)[1].id
		riftId = ManifestSchema.resolveRift(manifest, default, nil)
		if riftId == "" or not host.byId[riftId] then
			return { regionId = regionId, riftId = nil }
		end
		regionId = default
	end
	if not host.drop then
		host.drop = { regionId = regionId, riftId = riftId }
	end
	return { regionId = regionId, riftId = riftId }
end

-- The next landing slot at a rift, in arrival order (1, 2, ...; wraps around the ring).
function Rifts.claimSlot(host: Host, riftId: string): number
	local n = (host.arrivals[riftId] or 0) + 1
	host.arrivals[riftId] = n
	return (n - 1) % host.ring + 1
end

-- Where a character's root goes for `slot` at `rift`. castDown(x, top, z, depth) returns the
-- floor height under (x, z) or nil; without a floor the zone centre's bottom is used.
function Rifts.landing(
	host: Host,
	rift: Rift,
	slot: number,
	castDown: (x: number, top: number, z: number, depth: number) -> number?
): Vector3
	local cf = rift.part.CFrame
	local size = rift.part.Size
	local centre = cf.Position
	local bottom = centre.Y - size.Y / 2
	local ring = RiftRules.slots({ x = centre.X, y = bottom, z = centre.Z }, host.ring)
	local p = ring[(slot - 1) % #ring + 1]
	local top = centre.Y + size.Y / 2
	local floor = castDown(p.x, top, p.z, size.Y + 6)
	if floor then
		return Vector3.new(p.x, floor + 3, p.z)
	end
	local under = castDown(centre.X, top, centre.Z, size.Y + 6)
	return Vector3.new(centre.X, (under or bottom) + 3, centre.Z)
end

-- A rift's exfil state at raid second `elapsed` (RiftRules.state) and the seconds until it
-- changes by itself.
function Rifts.stateOf(host: Host, riftId: string, elapsed: number, raidSeconds: number): (string, number?)
	local rift = host.byId[riftId]
	return RiftRules.state({
		elapsed = elapsed,
		raidSeconds = raidSeconds,
		isHome = host.drop ~= nil and host.drop.riftId == riftId,
		closedUntil = host.closedUntil[riftId],
		regionOpen = if rift then host.regionOpen[rift.regionId] ~= false else false,
	})
end

-- May a new countdown start in `zone` (a rift zone or a field exit) now? Field exits obey the
-- settle only. Returns the seconds left when blocked by time.
function Rifts.gate(host: Host, zone: BasePart, elapsed: number, raidSeconds: number): (boolean, number?)
	local rift = host.byPart[zone]
	local state, left
	if rift then
		state, left = Rifts.stateOf(host, rift.id, elapsed, raidSeconds)
	else
		state, left = RiftRules.state({ elapsed = elapsed, raidSeconds = raidSeconds, field = true })
	end
	return state == "open", left
end

-- Someone completed an exit at this rift: it closes for RiftClosingSeconds.
function Rifts.noteExit(host: Host, riftId: string, elapsed: number)
	host.closedUntil[riftId] = RiftRules.closeAfterExit(elapsed)
end

-- Publish every rift's RiftState and RiftSealedLeft (whole seconds; 0 when not counting down).
-- Returns true when any state changed (the caller re-sends RiftInfo).
function Rifts.publish(host: Host, elapsed: number, raidSeconds: number): boolean
	local changed = false
	for _, rift in host.list do
		local state, left = Rifts.stateOf(host, rift.id, elapsed, raidSeconds)
		if rift.part:GetAttribute("RiftState") ~= state then
			changed = true
			rift.part:SetAttribute("RiftState", state)
		end
		local secs = if left then math.ceil(left) else 0
		if rift.part:GetAttribute("RiftSealedLeft") ~= secs then
			rift.part:SetAttribute("RiftSealedLeft", secs)
		end
	end
	return changed
end

-- The player landed at `riftId` (raid clock `now`): start their arrival hush, once per raid.
function Rifts.startHush(host: Host, player: any, riftId: string, now: number)
	local rift = host.byId[riftId]
	if not rift or host.hushedOnce[player] then
		return
	end
	host.hushedOnce[player] = true
	host.hush[player] = { rift = rift, landedAt = now, attacked = false, endedAt = nil }
	player:SetAttribute("RiftHush", true)
	player:SetAttribute("RiftHushGrace", true)
end

-- The player attacked (a swing): their hush ends on the next step.
function Rifts.noteAttack(host: Host, player: any)
	local h = host.hush[player]
	if h then
		h.attacked = true
	end
end

-- Studs a point is outside a zone's footprint (0 inside), flat.
function Rifts.outside(part: BasePart, point: Vector3): number
	local rel = part.CFrame:PointToObjectSpace(point)
	local dx = math.max(0, math.abs(rel.X) - part.Size.X / 2)
	local dz = math.max(0, math.abs(rel.Z) - part.Size.Z / 2)
	return math.sqrt(dx * dx + dz * dz)
end

-- End hushes (time, attack, leaving the zone) and graces; positionOf gives a player's root
-- position or nil (gone: the hush ends).
function Rifts.stepHush(host: Host, now: number, positionOf: (any) -> Vector3?)
	for player, h in host.hush do
		if h.endedAt == nil then
			local at = positionOf(player)
			local active = at ~= nil
				and RiftRules.hushActive({
					landedAt = h.landedAt,
					now = now,
					attacked = h.attacked,
					outside = Rifts.outside(h.rift.part, at :: Vector3),
				})
			if not active then
				h.endedAt = now
				player:SetAttribute("RiftHush", nil)
			end
		end
		if h.endedAt ~= nil and now - h.endedAt >= Rifts.HushGraceSeconds then
			host.hush[player] = nil
			player:SetAttribute("RiftHushGrace", nil)
		end
	end
end

-- May a killer be put back at `point` (a stuck chaser's reposition, KillerAI)? While anyone is in
-- an arrival hush or its grace: not within HushClearance of any rift zone and not within it of a
-- hushed player (the same clearance the mob ring spawner keeps). Otherwise always.
Rifts.HushClearance = 40
function Rifts.killerMayAppear(host: Host, players: { any }, point: Vector3, positionOf: (any) -> Vector3?): boolean
	local anyHush = false
	for _, player in players do
		if host.hush[player] ~= nil then
			anyHush = true
			local at = positionOf(player)
			if at and Vector3.new(at.X - point.X, 0, at.Z - point.Z).Magnitude < Rifts.HushClearance then
				return false
			end
		end
	end
	if anyHush then
		for _, rift in host.list do
			local z = rift.part.Position
			if Vector3.new(z.X - point.X, 0, z.Z - point.Z).Magnitude < Rifts.HushClearance then
				return false
			end
		end
	end
	return true
end

function Rifts.isHushed(host: Host, player: any): boolean
	local h = host.hush[player]
	return h ~= nil and h.endedAt == nil
end

-- What the clients get once at join (names, places, states): far parts are not streamed to
-- phones, so the HUD cannot read the markers. Display data only.
function Rifts.info(host: Host): { rifts: { any } }
	local out = {}
	for _, rift in host.list do
		local p = rift.part.CFrame.Position
		local state = rift.part:GetAttribute("RiftState")
		table.insert(out, {
			id = rift.id,
			name = rift.name,
			region = rift.regionId,
			x = math.floor(p.X * 10 + 0.5) / 10,
			y = math.floor(p.Y * 10 + 0.5) / 10,
			z = math.floor(p.Z * 10 + 0.5) / 10,
			state = if type(state) == "string" then state else "open",
		})
	end
	return { rifts = out }
end

return Rifts
