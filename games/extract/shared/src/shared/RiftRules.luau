--!strict
-- Rift points (OT-200; docs/rift_points.md). Pure rules: no Roblox state, no clock reads and no
-- randomness, so the hub, the map server and the tests all agree. A rift point is a drop point
-- that is also an exfil. The data contract (regions[i].rifts) lives in ManifestSchema; the
-- timings live in Config (DropSelectSeconds, RiftSettleSeconds, RiftHomeLockSeconds,
-- RiftClosingSeconds, RiftHushSeconds, RiftNoiseRadius, RiftFinalCallSeconds, RiftMinSeparation).
--   * Times are raid seconds (seconds since the raid started), never wall-clock time.
--   * Positions are plain { x, y, z } tables; the server converts to and from Vector3.
local Config = require(script.Parent.Config)

local RiftRules = {}

export type Rift = { id: string, name: string, blurb: string?, default: boolean? }
export type Point = { x: number, y: number, z: number }
export type State = "sealed" | "open" | "closing"
export type StateInput = {
	elapsed: number, -- raid seconds since the raid started
	raidSeconds: number, -- the raid's length (for the final call)
	isHome: boolean?, -- the rift the squad dropped at (home lock)
	closedUntil: number?, -- raid second the closing ends (closeAfterExit), nil if never used
	regionOpen: boolean?, -- false for a rift of a locked region; nil counts as open
	field: boolean?, -- an EX_Extract field exit: the settle only (no home lock, no closing)
}
export type HushInput = {
	landedAt: number, -- raid second the player landed
	now: number,
	attacked: boolean?, -- the player attacked since landing
	outside: number?, -- studs the player is outside the rift zone (0 or nil inside)
}

-- Not in Config: fixed by the design, not tuning knobs.
RiftRules.SlotRadius = 4 -- studs from the zone centre
RiftRules.SlotRadiusLarge = 5 -- above SlotRadiusAbove players
RiftRules.SlotRadiusAbove = 4
RiftRules.MaxSlots = 8 -- the footprint minimum (14 studs) has room for 8
RiftRules.HushLeaveStuds = 15 -- leaving the zone by this much ends the hush
RiftRules.DropSpacing = 100 -- a squad's drop is this far from any other squad's (shared server)

local function num(key: string): number
	local v = (Config :: any)[key]
	assert(type(v) == "number", `RiftRules: Config.{key} missing`)
	return v
end

-- The region's default rift id: the one marked default = true, else the first by id. Nil for
-- a region without rifts (or a malformed list).
function RiftRules.defaultRift(region: any): string?
	local rifts = if type(region) == "table" then region.rifts else nil
	if type(rifts) ~= "table" then
		return nil
	end
	local first: string? = nil
	for _, r in rifts do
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

-- The landing slots of a squad of `count` around a rift zone's centre: slot i of n at angle
-- (i - 1) * 360 / n degrees, radius 4 studs (5 above 4 players), at the centre's height (the
-- server drops each onto the floor with a raycast and falls back to the centre). One player
-- lands on the ring too, so the slot never sits inside the label column.
function RiftRules.slots(center: Point, count: number): { Point }
	local n = math.clamp(math.floor(if count == count then count else 1), 1, RiftRules.MaxSlots)
	local radius = if n > RiftRules.SlotRadiusAbove then RiftRules.SlotRadiusLarge else RiftRules.SlotRadius
	local out: { Point } = {}
	for i = 1, n do
		local a = math.rad((i - 1) * 360 / n)
		table.insert(out, { x = center.x + radius * math.cos(a), y = center.y, z = center.z + radius * math.sin(a) })
	end
	return out
end

-- A rift's state and the seconds until it next changes (nil when it will not change by
-- itself). Sealed: a locked region (always), the settle (first RiftSettleSeconds, every exit),
-- the home lock (the squad's own rift, first RiftHomeLockSeconds). Closing: RiftClosingSeconds
-- after an exit completed here. The final call (the last RiftFinalCallSeconds) lifts the
-- settle and the home lock, not a locked region and not a closing.
function RiftRules.state(input: StateInput): (State, number?)
	if input.regionOpen == false then
		return "sealed", nil
	end
	local elapsed = input.elapsed
	local finalAt = input.raidSeconds - num("RiftFinalCallSeconds")
	if not input.field and input.closedUntil and elapsed < input.closedUntil then
		return "closing", input.closedUntil - elapsed
	end
	if elapsed >= finalAt then
		return "open", nil
	end
	local lockEnd = num("RiftSettleSeconds")
	if input.isHome and not input.field then
		lockEnd = math.max(lockEnd, num("RiftHomeLockSeconds"))
	end
	if elapsed < lockEnd then
		return "sealed", math.min(lockEnd, finalAt) - elapsed
	end
	return "open", nil
end

-- Whether a new exit countdown may start here now. Players already counting when the rift
-- starts closing finish (the caller does not re-check them).
function RiftRules.canStart(input: StateInput): boolean
	return (RiftRules.state(input)) == "open"
end

-- The closedUntil to store after someone completes an exit at a rift at raid second `now`.
function RiftRules.closeAfterExit(now: number): number
	return now + num("RiftClosingSeconds")
end

-- The arrival hush: killers and mobs ignore a player at a rift for RiftHushSeconds after
-- landing. It ends early when the player attacks or goes HushLeaveStuds outside the zone.
function RiftRules.hushActive(input: HushInput): boolean
	local since = input.now - input.landedAt
	if since < 0 or since >= num("RiftHushSeconds") then
		return false
	end
	if input.attacked then
		return false
	end
	return (input.outside or 0) < RiftRules.HushLeaveStuds
end

-- For a future shared server: a candidate drop is pickable when it is DropSpacing studs or
-- more (flat distance) from every other squad's drop centre.
function RiftRules.pickable(dropCenters: { Point }, candidate: Point): boolean
	for _, c in dropCenters do
		local dx, dz = c.x - candidate.x, c.z - candidate.z
		if dx * dx + dz * dz < RiftRules.DropSpacing * RiftRules.DropSpacing then
			return false
		end
	end
	return true
end

return RiftRules
