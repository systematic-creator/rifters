--!strict
-- The raid minimap and full map (OT-298, Bible rev 42 D172): every rule the map client uses,
-- as pure functions the Lune spec checks. No Roblox APIs: positions are plain x / z numbers
-- (studs, world space) and screen points plain px / py numbers (pixels, from the frame's
-- top-left corner).
--
--   * Projection: the minimap is centred on the Rifter, north-up (world -Z is up), `radius`
--     studs from the centre to the frame's edge; points off the frame clamp to its rim (a
--     pointer). The full map fits the whole place (the union of the region bounds) into the
--     screen, keeping the aspect ratio.
--   * Enemy pings: a base radius that grows with the Wits rating (0..10, docs/progression.md
--     3) up to a cap; an enemy chasing or attacking is pinged a little further out. A ping is
--     a dot, never any enemy detail.
--   * Quest markers are selective: a contract shows a marker only when its data opts in
--     (`showMarker = true`) and its target names a quest zone the map has.
--   * Regions: bounds from the manifest-like entries (origin and size, or measured bounds),
--     shared borders between neighbours, and a locked flag (with a word label, never colour
--     alone) from an unlock state.
--
-- Display only: nothing here changes gameplay, and the client draws only replicated state.
local MapView = {}

-- Minimap frame and contents.
MapView.MinimapSize = 148 -- pixels at HUD scale 1 (a square)
MapView.MinimapMinSize = 112 -- never smaller than this on a phone
MapView.MinimapRadius = 90 -- studs from the Rifter to the frame's edge
MapView.MinimapTransparency = 0.35 -- the frame is semi-transparent
MapView.MaxShapes = 90 -- layout pieces drawn at once (cheap on phones)
MapView.MaxPings = 12 -- enemy dots drawn at once
MapView.MaxPointers = 8 -- rift, evac and quest pointers drawn at once
MapView.LayoutMinFootprint = 6 -- studs: smaller parts are left out of the layout
MapView.WallHeight = 5 -- studs: a part at least this tall draws as a wall

-- Wits pings (D172; Perception folds into Wits, the 6 core stats stay as they are).
MapView.PingBase = 40 -- studs at Wits rating 0 (every Rifter today)
MapView.PingPerWits = 4 -- studs per Wits rating point
MapView.PingCap = 80 -- never further than this, whatever the rating
MapView.ChaseReach = 1.5 -- a chasing or attacking enemy is pinged this much further
MapView.WitsMax = 10 -- the rating's top (docs/progression.md 3)

-- States that mean an enemy is after someone (MobBrain, KillerBrain and the killer's State).
MapView.HuntingStates = table.freeze({
	chase = true,
	attack = true,
	windup = true,
	recover = true,
	stalk = true,
})
-- States never pinged (a defeated or sleeping enemy is no threat).
MapView.QuietStates = table.freeze({ defeated = true, dormant = true, dead = true, despawned = true })

local function finite(n: any): boolean
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

-- The Wits rating as a number 0..WitsMax (anything else: 0, the base).
function MapView.witsRating(raw: any): number
	if not finite(raw) then
		return 0
	end
	return math.clamp(raw, 0, MapView.WitsMax)
end

-- How far (studs) enemies are pinged for a Rifter with this Wits rating.
function MapView.pingRadius(wits: any): number
	local r = MapView.PingBase + MapView.witsRating(wits) * MapView.PingPerWits
	return math.min(r, MapView.PingCap)
end

-- Whether an enemy in `state` at `dist` studs is pinged for a Rifter with this ping radius.
function MapView.shouldPing(state: any, dist: number, radius: number): boolean
	if not finite(dist) or dist < 0 or not finite(radius) then
		return false
	end
	if type(state) == "string" and MapView.QuietStates[state] then
		return false
	end
	local reach = if type(state) == "string" and MapView.HuntingStates[state]
		then radius * MapView.ChaseReach
		else radius
	return dist <= reach
end

export type Point = { px: number, py: number, inside: boolean }

-- Minimap projection: world (x, z) around the centre (cx, cz) to frame pixels. North-up:
-- world -Z is the top of the frame. A point outside the circle of `radius` studs is clamped
-- to the rim (inside = false) so it can be drawn as a pointer.
function MapView.project(cx: number, cz: number, x: number, z: number, radius: number, size: number): Point
	local half = size / 2
	local dx, dz = x - cx, z - cz
	local d = math.sqrt(dx * dx + dz * dz)
	if not finite(d) or radius <= 0 then
		return { px = half, py = half, inside = false }
	end
	local inside = d <= radius
	if not inside then
		dx, dz = dx * radius / d, dz * radius / d
	end
	local k = half / radius
	return { px = half + dx * k, py = half + dz * k, inside = inside }
end

-- The heading of a look vector (x, z) as a GUI rotation in degrees (0 = north, clockwise).
function MapView.heading(lookX: number, lookZ: number): number
	if not finite(lookX) or not finite(lookZ) or (lookX == 0 and lookZ == 0) then
		return 0
	end
	return (math.deg(math.atan2(lookX, -lookZ)) + 360) % 360
end

export type Bounds = { minX: number, minZ: number, maxX: number, maxZ: number }
export type Fit = { scale: number, ox: number, oy: number, bounds: Bounds }

-- The union of several bounds (nil for none).
function MapView.union(list: { Bounds }): Bounds?
	local out: Bounds? = nil
	for _, b in list do
		if out == nil then
			out = { minX = b.minX, minZ = b.minZ, maxX = b.maxX, maxZ = b.maxZ }
		else
			local o = out :: Bounds
			o.minX, o.minZ = math.min(o.minX, b.minX), math.min(o.minZ, b.minZ)
			o.maxX, o.maxZ = math.max(o.maxX, b.maxX), math.max(o.maxZ, b.maxZ)
		end
	end
	return out
end

-- Full map: fit `bounds` into a w x h frame with `pad` pixels on every side, keeping the
-- aspect ratio and centring the shorter side.
function MapView.fit(bounds: Bounds, w: number, h: number, pad: number?): Fit
	local p = pad or 0
	local bw = math.max(1, bounds.maxX - bounds.minX)
	local bh = math.max(1, bounds.maxZ - bounds.minZ)
	local aw, ah = math.max(1, w - 2 * p), math.max(1, h - 2 * p)
	local scale = math.min(aw / bw, ah / bh)
	return {
		scale = scale,
		ox = p + (aw - bw * scale) / 2,
		oy = p + (ah - bh * scale) / 2,
		bounds = bounds,
	}
end

-- Full map projection of world (x, z) with a Fit (north-up, like the minimap).
function MapView.toFull(f: Fit, x: number, z: number): (number, number)
	return f.ox + (x - f.bounds.minX) * f.scale, f.oy + (z - f.bounds.minZ) * f.scale
end

export type RegionInput = {
	id: string,
	name: string?,
	origin: { number }?, -- manifest form: the region's centre { x, y, z }
	size: { number }?, -- manifest form: { x, z } extents
	bounds: Bounds?, -- or measured bounds
	neighbors: { string }?,
}
export type Region = {
	id: string,
	name: string,
	bounds: Bounds,
	neighbors: { string },
	locked: boolean,
	label: string, -- the name, with "(Locked)" for a locked region: words, not colour alone
}
export type Border = { a: string, b: string, x1: number, z1: number, x2: number, z2: number, locked: boolean }

-- A display name from an id when the data has none ("ash_grove" -> "Ash Grove").
function MapView.nameOf(id: string): string
	local words = {}
	for word in string.gmatch(id, "[^_]+") do
		table.insert(words, string.upper(string.sub(word, 1, 1)) .. string.sub(word, 2))
	end
	return table.concat(words, " ")
end

local function boundsOf(r: RegionInput): Bounds?
	if r.bounds then
		return r.bounds
	end
	local o, s = r.origin, r.size
	if type(o) ~= "table" or type(s) ~= "table" or not finite(o[1]) or not finite(s[1]) then
		return nil
	end
	local ox, oz = o[1], (if finite(o[3]) then o[3] else 0)
	local sx, sz = s[1], (if finite(s[2]) then s[2] else s[1])
	return { minX = ox - sx / 2, minZ = oz - sz / 2, maxX = ox + sx / 2, maxZ = oz + sz / 2 }
end

-- Region data for the full map from manifest-like entries and an unlock state (region id ->
-- true when open; a region missing from the state, or no state, counts as open). Entries
-- without bounds are left out.
function MapView.regions(list: { RegionInput }, unlocked: { [string]: boolean }?): { Region }
	local out: { Region } = {}
	for _, r in list do
		local b = if type(r) == "table" and type(r.id) == "string" then boundsOf(r) else nil
		if b then
			local locked = unlocked ~= nil and unlocked[r.id] == false
			local name = if type(r.name) == "string" and r.name ~= "" then r.name else MapView.nameOf(r.id)
			table.insert(out, {
				id = r.id,
				name = name,
				bounds = b,
				neighbors = if type(r.neighbors) == "table" then r.neighbors else {},
				locked = locked,
				label = if locked then `{name} (Locked)` else name,
			})
		end
	end
	return out
end

-- The shared edge of two touching bounds (within `tol` studs), or nil when they do not touch.
function MapView.sharedEdge(a: Bounds, b: Bounds, tol: number?): (number?, number?, number?, number?)
	local t = tol or 4
	-- a vertical edge (x fixed): a's right meets b's left, or b's right meets a's left
	local xs: { number } = {}
	if math.abs(a.maxX - b.minX) <= t then
		table.insert(xs, (a.maxX + b.minX) / 2)
	end
	if math.abs(b.maxX - a.minX) <= t then
		table.insert(xs, (b.maxX + a.minX) / 2)
	end
	for _, x in xs do
		local z1, z2 = math.max(a.minZ, b.minZ), math.min(a.maxZ, b.maxZ)
		if z2 > z1 then
			return x, z1, x, z2
		end
	end
	-- a horizontal edge (z fixed)
	local zs: { number } = {}
	if math.abs(a.maxZ - b.minZ) <= t then
		table.insert(zs, (a.maxZ + b.minZ) / 2)
	end
	if math.abs(b.maxZ - a.minZ) <= t then
		table.insert(zs, (b.maxZ + a.minZ) / 2)
	end
	for _, z in zs do
		local x1, x2 = math.max(a.minX, b.minX), math.min(a.maxX, b.maxX)
		if x2 > x1 then
			return x1, z, x2, z
		end
	end
	return nil, nil, nil, nil
end

-- Borders between neighbouring regions (each pair once). Neighbours come from the data; when
-- a region lists none, touching regions count as neighbours. A border is locked when either
-- side is locked.
function MapView.borders(regions: { Region }, tol: number?): { Border }
	local byId: { [string]: Region } = {}
	for _, r in regions do
		byId[r.id] = r
	end
	local out: { Border } = {}
	local seen: { [string]: boolean } = {}
	for i, a in regions do
		local candidates: { Region } = {}
		if #a.neighbors > 0 then
			for _, id in a.neighbors do
				if byId[id] then
					table.insert(candidates, byId[id])
				end
			end
		else
			for j, b in regions do
				if j ~= i then
					table.insert(candidates, b)
				end
			end
		end
		for _, b in candidates do
			local key = if a.id < b.id then a.id .. "|" .. b.id else b.id .. "|" .. a.id
			if not seen[key] then
				local x1, z1, x2, z2 = MapView.sharedEdge(a.bounds, b.bounds, tol)
				if x1 then
					seen[key] = true
					table.insert(out, {
						a = a.id,
						b = b.id,
						x1 = x1 :: number,
						z1 = z1 :: number,
						x2 = x2 :: number,
						z2 = z2 :: number,
						locked = a.locked or b.locked,
					})
				end
			end
		end
	end
	return out
end

-- The region containing (x, z), or nil.
function MapView.regionAt(regions: { Region }, x: number, z: number): Region?
	for _, r in regions do
		local b = r.bounds
		if x >= b.minX and x <= b.maxX and z >= b.minZ and z <= b.maxZ then
			return r
		end
	end
	return nil
end

-- A region's unlock state from its rifts' replicated RiftState values: a region whose rifts
-- are all "sealed" with no countdown is locked (Rifts seals the rifts of a locked region);
-- one rift open, closing or counting down means it is open. No rifts: no information (nil).
function MapView.lockedFromRifts(rifts: { { state: any, sealedLeft: any } }): boolean?
	if #rifts == 0 then
		return nil
	end
	for _, r in rifts do
		if r.state ~= "sealed" or (finite(r.sealedLeft) and r.sealedLeft > 0) then
			return false
		end
	end
	return true
end

export type QuestEntry = { id: string, key: string? }
export type QuestMarker = { id: string, title: string, zone: string, x: number, z: number }

-- Quest markers, selectively: an open contract shows one only when its data sets
-- `showMarker = true` and its target names a quest zone present on this map. Contracts
-- without the flag never show (no universal hand-holding).
function MapView.questMarkers(
	entries: { QuestEntry },
	contracts: { [string]: any },
	zones: { [string]: { x: number, z: number } }
): { QuestMarker }
	local out: { QuestMarker } = {}
	local seen: { [string]: boolean } = {}
	for _, e in entries do
		local c = if type(e) == "table" then contracts[e.id] else nil
		if type(c) == "table" and c.showMarker == true and not seen[e.id] then
			local zoneId = if type(c.target) == "table" then c.target.zone else nil
			local at = if type(zoneId) == "string" then zones[zoneId] else nil
			if at and finite(at.x) and finite(at.z) then
				seen[e.id] = true
				table.insert(out, {
					id = e.id,
					title = if type(c.title) == "string" then c.title else MapView.nameOf(e.id),
					zone = zoneId :: string,
					x = at.x,
					z = at.z,
				})
			end
		end
	end
	return out
end

export type Rect = { x: number, y: number, w: number, h: number }

-- Where the minimap goes (screen pixels): the left edge of the safe area, under the quest
-- tracker's tallest card (`topClear` pixels from the top of the area), and above the
-- obstacles in `avoid` (the touch thumbstick zone). Shrinks to fit, never below MinimapMinSize
-- unless the screen itself is smaller.
function MapView.minimapRect(area: Rect, scale: number, topClear: number, gap: number, avoid: { Rect }?): Rect
	local s = math.max(0.1, scale)
	local size = MapView.MinimapSize * s
	local x = area.x + gap
	local y = area.y + topClear + gap
	local bottom = area.y + area.h - gap
	local obstacles: { Rect } = avoid or {}
	for _, r in obstacles do
		local cols = r.x < x + size and x < r.x + r.w
		if cols and r.y > y then
			bottom = math.min(bottom, r.y - gap)
		end
	end
	local fitH = bottom - y
	if fitH < size then
		size = math.max(math.min(MapView.MinimapMinSize * s, area.h - 2 * gap), fitH)
		if y + size > bottom then
			y = math.max(area.y + gap, bottom - size)
		end
	end
	return { x = x, y = y, w = size, h = size }
end

-- Rift Challenge points of interest (OT-312, D173): display only. A challenge shows
-- only while it is waiting to be opened or running; won, lost, faded and unknown
-- states show nothing. Colour is never the only cue: every rarity also has the
-- shape from RiftChallenges.Look, a distinct glyph and a word label, and a running
-- challenge is marked active in words as well.
MapView.ChallengeShapes = table.freeze({
	common = "crack",
	uncommon = "crack",
	rare = "diamond",
	epic = "star",
	legendary = "crown",
})
-- One glyph per rarity (common and uncommon share the crack shape, so the glyphs
-- split the plain crack from the forked crack): colour is never the only cue.
MapView.ChallengeGlyphs = table.freeze({
	common = "/",
	uncommon = "Y",
	rare = "◇",
	epic = "★",
	legendary = "♛",
})
MapView.ChallengeLabels = table.freeze({
	common = "Common Rift",
	uncommon = "Uncommon Rift",
	rare = "Rare Rift",
	epic = "Epic Rift",
	legendary = "Legendary Rift",
})
-- Rarity colours as plain { r, g, b } (the ItemDb palettes, kept pure for tests):
-- the normal palette and the colour-blind palette (OT-158).
MapView.ChallengeColors = table.freeze({
	common = table.freeze({ 200, 200, 200 }),
	uncommon = table.freeze({ 90, 200, 90 }),
	rare = table.freeze({ 80, 140, 255 }),
	epic = table.freeze({ 180, 90, 255 }),
	legendary = table.freeze({ 255, 170, 40 }),
})
MapView.ChallengeColorsColorblind = table.freeze({
	common = table.freeze({ 200, 200, 200 }),
	uncommon = table.freeze({ 86, 180, 233 }),
	rare = table.freeze({ 240, 228, 66 }),
	epic = table.freeze({ 204, 121, 167 }),
	legendary = table.freeze({ 230, 159, 0 }),
})

-- Whether a Rift Challenge in this replicated state shows on the maps at all.
function MapView.challengeShows(state: any): boolean
	return state == "waiting" or state == "running"
end

-- Whether a Rift Challenge in this state is running (active) right now.
function MapView.challengeActive(state: any): boolean
	return state == "running"
end

-- The rarity id for any raw RiftRarity value: a known id keeps itself, anything
-- missing or malformed falls back to "common" (never an error).
function MapView.challengeRarity(raw: any): string
	if type(raw) == "string" and MapView.ChallengeShapes[raw] then
		return raw
	end
	return "common"
end

-- The shape cue for a rarity (from RiftChallenges.Look): crack, diamond, star
-- or crown. Malformed rarities get the common crack.
function MapView.challengeShape(raw: any): string
	return MapView.ChallengeShapes[MapView.challengeRarity(raw)]
end

-- The marker glyph for a rarity: one distinct glyph per rarity, so even the two
-- crack rarities (common and uncommon) read apart on a rim pointer.
function MapView.challengeGlyph(raw: any): string
	return MapView.ChallengeGlyphs[MapView.challengeRarity(raw)]
end

-- The short word label for a rarity (the RiftChallenges.Look label).
function MapView.challengeLabel(raw: any): string
	return MapView.ChallengeLabels[MapView.challengeRarity(raw)]
end

-- The rarity colour as a plain { r, g, b } copy, from the colour-blind palette
-- when `colorblind` is true. Malformed rarities get the common colour.
function MapView.challengeColor(raw: any, colorblind: any): { number }
	local palette = if colorblind == true then MapView.ChallengeColorsColorblind else MapView.ChallengeColors
	local c = palette[MapView.challengeRarity(raw)]
	return { c[1], c[2], c[3] }
end

export type ChallengeMarker = {
	rarity: string,
	shape: string,
	glyph: string,
	label: string,
	active: boolean,
}

-- The map marker for one Rift Challenge, or nil when it should not show. Only
-- waiting and running challenges show; a malformed rarity falls back to the
-- common look and a malformed label to the rarity's label, never an error.
function MapView.challengeMarker(state: any, rarityRaw: any, labelRaw: any): ChallengeMarker?
	if not MapView.challengeShows(state) then
		return nil
	end
	local rarity = MapView.challengeRarity(rarityRaw)
	return {
		rarity = rarity,
		shape = MapView.ChallengeShapes[rarity],
		glyph = MapView.ChallengeGlyphs[rarity],
		label = if type(labelRaw) == "string" and labelRaw ~= "" then labelRaw else MapView.ChallengeLabels[rarity],
		active = MapView.challengeActive(state),
	}
end

-- Pointer priority for the MaxPointers cap: evac, rift and quest pointers (any
-- kind that is not "challenge") keep priority over Rift Challenge pointers.
function MapView.pointerPriority(kind: any): number
	return if kind == "challenge" then 2 else 1
end

-- The pointers to draw, capped: higher priority first (evac, rift and quest
-- before challenges), the original order kept inside each priority, at most
-- `cap` entries (MaxPointers when no cap is given). Challenges count toward
-- the cap like every other pointer, so they are the first to drop.
function MapView.capPointers(items: { any }, cap: number?): { any }
	local limit = if type(cap) == "number" and cap == cap then math.max(0, math.floor(cap)) else MapView.MaxPointers
	local out: { any } = {}
	for pass = 1, 2 do
		for _, item in items do
			if #out >= limit then
				return out
			end
			if type(item) == "table" and MapView.pointerPriority(item.kind) == pass then
				table.insert(out, item)
			end
		end
	end
	return out
end

return table.freeze(MapView)
