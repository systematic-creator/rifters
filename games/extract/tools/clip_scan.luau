-- Offline clipping scan for every Extract place. Run from the repo root:
--   lune run games/extract/tools/clip_scan.luau [--verbose] [--place <id>]
-- Builds each place's code-built geometry the way the server does (map Build functions, the
-- hub world, faction booths, social area and the hub's scenery parts) inside Lune's Roblox
-- Instance API, then reports:
--   ERROR  things that are broken for sure and fail the scan (exit code 1):
--          a spawn point, loot pickup, extract zone or interactable buried in solid geometry,
--          with no floor under it, or out of reach; a part fully inside the ground; a sign
--          whose face is buried; a hub structure whose footprint is not on solid flat land.
--   WARN   likely visual problems, printed but not failing: parts that sink into the ground,
--          parts that deeply interpenetrate other solid parts, parts or clusters that float
--          with no contact to the ground, signs that face away from the plaza.
-- Method: oriented bounding boxes (separating-axis test), a spatial hash for the pairs,
-- and sampling for the overlap fraction. Balls shrink to 70 % and cylinders to 80 % of their
-- box, wedges are skipped for overlaps. Terrain written at runtime (HubTerrain) cannot be
-- scanned; the hub ground comes from HubTerrainShape (the same pure function the terrain
-- is written from). See games/extract/docs/clip-scan.md.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local GAME = "games/extract"
local SHARED = GAME .. "/shared/src/shared/"
local MAPS_DIR = GAME .. "/places/maps"

local verbose = false
local only: string? = nil
do
	local args = process.args
	local i = 1
	while i <= #args do
		if args[i] == "--verbose" then
			verbose = true
		elseif args[i] == "--place" then
			i += 1
			only = args[i]
		end
		i += 1
	end
end

local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local buildEnv = {
	Instance = roblox.Instance,
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	CFrame = roblox.CFrame,
	Color3 = roblox.Color3,
	BrickColor = roblox.BrickColor,
	UDim = roblox.UDim,
	UDim2 = roblox.UDim2,
	NumberRange = roblox.NumberRange,
	NumberSequence = roblox.NumberSequence,
	ColorSequence = roblox.ColorSequence,
	Enum = roblox.Enum,
	math = math,
	table = table,
	string = string,
	ipairs = ipairs,
	pairs = pairs,
	next = next,
	type = type,
	typeof = typeof,
	tostring = tostring,
	tonumber = tonumber,
	select = select,
	error = error,
	assert = assert,
	print = print,
	warn = print,
	setmetatable = setmetatable,
}

local function loadModule(path: string, env: { [string]: any }?): any
	local chunk = luau.load(fs.readFile(path), { debugName = path, environment = env })
	return chunk()
end

-- Geometry ----------------------------------------------------------------------------------

type Box = {
	inst: any,
	name: string,
	path: string,
	pos: any,
	axes: { any }, -- right, up, look (unit)
	half: { number }, -- half extents along the axes (after the shape shrink)
	fullHalf: { number },
	lo: any, -- AABB
	hi: any,
	solid: boolean,
	anchored: boolean,
	shape: string,
	volume: number,
	id: number,
}

local function pathOf(inst: any, root: any): string
	local parts = {}
	local cur = inst
	while cur and cur ~= root do
		table.insert(parts, 1, cur.Name)
		cur = cur.Parent
	end
	return table.concat(parts, "/")
end

local function makeBox(inst: any, root: any, id: number): Box
	local cf = inst.CFrame
	local size = inst.Size
	local shape = "Block"
	if inst.ClassName == "WedgePart" or inst.ClassName == "CornerWedgePart" then
		shape = "Wedge"
	elseif inst.ClassName == "Part" or inst.ClassName == "SpawnLocation" then
		shape = tostring(inst.Shape):match("%.(%w+)%)?>?$") or "Block"
		if inst.ClassName == "SpawnLocation" then
			shape = "Block"
		end
	end
	local full = { size.X / 2, size.Y / 2, size.Z / 2 }
	local half = { full[1], full[2], full[3] }
	if shape == "Ball" then
		for k = 1, 3 do
			half[k] = full[k] * 0.7
		end
	elseif shape == "Cylinder" then
		half[2], half[3] = full[2] * 0.8, full[3] * 0.8
	end
	local axes = { cf.RightVector, cf.UpVector, cf.LookVector }
	local ex, ey, ez = 0, 0, 0
	for k = 1, 3 do
		ex += math.abs(axes[k].X) * full[k]
		ey += math.abs(axes[k].Y) * full[k]
		ez += math.abs(axes[k].Z) * full[k]
	end
	local pos = cf.Position
	return {
		inst = inst,
		name = inst.Name,
		path = pathOf(inst, root),
		pos = pos,
		axes = axes,
		half = half,
		fullHalf = full,
		lo = Vector3.new(pos.X - ex, pos.Y - ey, pos.Z - ez),
		hi = Vector3.new(pos.X + ex, pos.Y + ey, pos.Z + ez),
		solid = inst.CanCollide,
		anchored = inst.Anchored,
		shape = shape,
		volume = size.X * size.Y * size.Z,
		id = id,
	}
end

-- Signed overlap of two oriented boxes: positive = penetration depth along the best
-- separating axis, negative = the gap. Uses the 15 SAT axes.
local function satOverlap(a: Box, b: Box): number
	local d = b.pos - a.pos
	local best = math.huge
	local function test(axis: any): boolean
		local len = axis.Magnitude
		if len < 1e-4 then
			return true
		end
		axis = axis / len
		local ra, rb = 0, 0
		for k = 1, 3 do
			ra += math.abs(a.axes[k]:Dot(axis)) * a.half[k]
			rb += math.abs(b.axes[k]:Dot(axis)) * b.half[k]
		end
		local overlap = ra + rb - math.abs(d:Dot(axis))
		if overlap < best then
			best = overlap
		end
		return true
	end
	for k = 1, 3 do
		test(a.axes[k])
		test(b.axes[k])
	end
	for i = 1, 3 do
		for j = 1, 3 do
			test(a.axes[i]:Cross(b.axes[j]))
		end
	end
	return best
end

local function pointIn(b: Box, p: any, margin: number?): boolean
	local m = margin or 0
	local rel = p - b.pos
	for k = 1, 3 do
		if math.abs(rel:Dot(b.axes[k])) > b.half[k] + m then
			return false
		end
	end
	return true
end

-- Fraction of `small`'s volume (sampled on a 5x5x5 grid) that is inside `big`.
local function insideFraction(small: Box, big: Box): number
	local n, inside = 5, 0
	for ix = 1, n do
		for iy = 1, n do
			for iz = 1, n do
				local fx = ((ix - 0.5) / n * 2 - 1) * small.half[1]
				local fy = ((iy - 0.5) / n * 2 - 1) * small.half[2]
				local fz = ((iz - 0.5) / n * 2 - 1) * small.half[3]
				local p = small.pos + small.axes[1] * fx + small.axes[2] * fy + small.axes[3] * fz
				if pointIn(big, p) then
					inside += 1
				end
			end
		end
	end
	return inside / (n * n * n)
end

-- Highest top surface of a solid box under (x, z) that is at or below `y` (+ eps); nil if none.
local function surfaceBelow(boxes: { Box }, x: number, y: number, z: number, skip: { [any]: boolean }?): number?
	local best: number? = nil
	for _, b in boxes do
		if b.solid and b.shape ~= "Wedge" and not (skip and skip[b.inst]) then
			if x >= b.lo.X and x <= b.hi.X and z >= b.lo.Z and z <= b.hi.Z and b.lo.Y <= y + 0.05 then
				-- vertical line through the OBB: find the top of the interval
				local top: number? = nil
				local ux = b.axes[2]
				if math.abs(ux.Y) > 0.999 then
					local rel = Vector3.new(x - b.pos.X, 0, z - b.pos.Z)
					if
						math.abs(rel:Dot(b.axes[1])) <= b.fullHalf[1]
						and math.abs(rel:Dot(b.axes[3])) <= b.fullHalf[3]
					then
						top = b.pos.Y + b.fullHalf[2] * math.sign(ux.Y)
					end
				else
					-- tilted: march down in 0.25 stud steps from the AABB top
					local yy = math.min(y + 0.05, b.hi.Y)
					while yy >= b.lo.Y do
						if pointIn(b, Vector3.new(x, yy, z)) then
							top = yy
							break
						end
						yy -= 0.25
					end
				end
				if top and top <= y + 0.05 and (best == nil or top > best) then
					best = top
				end
			end
		end
	end
	return best
end

local function solidAt(boxes: { Box }, p: any, skip: { [any]: boolean }?): Box?
	for _, b in boxes do
		if b.solid and b.shape ~= "Wedge" and not (skip and skip[b.inst]) then
			if
				p.X >= b.lo.X
				and p.X <= b.hi.X
				and p.Y >= b.lo.Y
				and p.Y <= b.hi.Y
				and p.Z >= b.lo.Z
				and p.Z <= b.hi.Z
				and pointIn(b, p)
			then
				return b
			end
		end
	end
	return nil
end

-- Reporting ---------------------------------------------------------------------------------

type Finding = { level: string, place: string, text: string }
local findings: { Finding } = {}
local function report(level: string, place: string, text: string)
	table.insert(findings, { level = level, place = place, text = text })
end

local function fmt(v: any): string
	return string.format("(%.1f, %.1f, %.1f)", v.X, v.Y, v.Z)
end

-- Scene -------------------------------------------------------------------------------------

type Scene = {
	label: string,
	root: any,
	boxes: { Box },
	groundAt: (x: number, z: number) -> number?, -- walkable ground height without parts (flat ground part / terrain)
	groundTop: number,
	interactables: { { name: string, part: any } },
	viewer: any?, -- where players look at signs from
	markers: any?,
	lootRolls: (table: string) -> number,
}

local Markers = loadModule(SHARED .. "Markers.luau")

local function collect(scene: Scene)
	local id = 0
	for _, inst in scene.root:GetDescendants() do
		if inst:IsA("BasePart") then
			id += 1
			table.insert(scene.boxes, makeBox(inst, scene.root, id))
		end
	end
end

local function hasTag(inst: any, tag: string): boolean
	return inst:HasTag(tag)
end

local function isMarker(inst: any): boolean
	for _, tag in Markers.Tags do
		if hasTag(inst, tag) then
			return true
		end
	end
	return false
end

-- Spatial hash for pair finding. `margin` widens each box.
local function pairs3(boxes: { Box }, margin: number, visit: (Box, Box) -> ())
	local CELL = 16
	local grid: { [string]: { Box } } = {}
	local big: { Box } = {}
	for _, b in boxes do
		if b.hi.X - b.lo.X > 300 or b.hi.Z - b.lo.Z > 300 then
			table.insert(big, b)
		else
			local x0, x1 = math.floor((b.lo.X - margin) / CELL), math.floor((b.hi.X + margin) / CELL)
			local z0, z1 = math.floor((b.lo.Z - margin) / CELL), math.floor((b.hi.Z + margin) / CELL)
			for x = x0, x1 do
				for z = z0, z1 do
					local key = x .. "," .. z
					local cell = grid[key]
					if not cell then
						cell = {}
						grid[key] = cell
					end
					table.insert(cell, b)
				end
			end
		end
	end
	local seen: { [number]: { [number]: boolean } } = {}
	local function consider(a: Box, b: Box)
		if a.id == b.id then
			return
		end
		local lo, hi = math.min(a.id, b.id), math.max(a.id, b.id)
		local row = seen[lo]
		if not row then
			row = {}
			seen[lo] = row
		end
		if row[hi] then
			return
		end
		row[hi] = true
		if
			a.lo.X - margin > b.hi.X
			or b.lo.X - margin > a.hi.X
			or a.lo.Y - margin > b.hi.Y
			or b.lo.Y - margin > a.hi.Y
			or a.lo.Z - margin > b.hi.Z
			or b.lo.Z - margin > a.hi.Z
		then
			return
		end
		visit(a, b)
	end
	for _, cell in grid do
		for i = 1, #cell do
			for j = i + 1, #cell do
				consider(cell[i], cell[j])
			end
		end
	end
	for _, g in big do
		for _, b in boxes do
			consider(g, b)
		end
	end
end

local CONTACT = 0.35 -- parts closer than this count as touching (support)
local BURY_FRACTION = 0.85 -- this much of the smaller part inside another = buried in it
local OVERLAP_DEPTH, OVERLAP_FRACTION = 1.0, 0.3

local function scanGeometry(scene: Scene)
	local label = scene.label
	-- `solids` is every visible anchored part: non-colliding decoration (wheels, awnings)
	-- still holds a part up for the floating check, but only colliding parts are checked
	-- for overlaps and ground sinking.
	local solids: { Box } = {}
	for _, b in scene.boxes do
		if b.anchored and b.inst.Transparency < 1 and not isMarker(b.inst) then
			table.insert(solids, b)
		end
	end
	-- Contact graph for the floating check.
	local grounded: { [number]: boolean } = {}
	local adj: { [number]: { number } } = {}
	local byId: { [number]: Box } = {}
	for _, b in solids do
		byId[b.id] = b
		adj[b.id] = {}
		local g = scene.groundAt((b.lo.X + b.hi.X) / 2, (b.lo.Z + b.hi.Z) / 2)
		if g and b.lo.Y <= g + CONTACT and b.hi.Y >= g - CONTACT then
			grounded[b.id] = true
		end
	end
	local reported: { [string]: boolean } = {}
	local interpen = 0
	pairs3(solids, CONTACT, function(a: Box, b: Box)
		local ov = satOverlap(a, b)
		if ov >= -CONTACT then
			table.insert(adj[a.id], b.id)
			table.insert(adj[b.id], a.id)
		end
		if ov < OVERLAP_DEPTH or a.shape == "Wedge" or b.shape == "Wedge" or not (a.solid and b.solid) then
			return
		end
		local small, bigger = a, b
		if a.volume > b.volume then
			small, bigger = b, a
		end
		if small.volume < 0.05 then
			return
		end
		local frac = insideFraction(small, bigger)
		local key = small.name .. "|" .. bigger.name
		if frac >= BURY_FRACTION then
			interpen += 1
			if not reported["b" .. key] then
				reported["b" .. key] = true
				report(
					"WARN",
					label,
					`buried: {small.path} is {math.floor(frac * 100)}% inside {bigger.path} at {fmt(small.pos)}`
				)
			end
		elseif
			frac >= OVERLAP_FRACTION
			and small.shape == "Block"
			and bigger.shape == "Block"
			and math.min(small.fullHalf[1], small.fullHalf[2], small.fullHalf[3]) >= 0.6 -- thin trim embeds on purpose
		then
			interpen += 1
			if not reported["o" .. key] then
				reported["o" .. key] = true
				report(
					"WARN",
					label,
					`overlap: {small.path} and {bigger.path} interpenetrate {string.format("%.1f", ov)} studs ({math.floor(
						frac * 100
					)}% of the smaller) at {fmt(small.pos)}`
				)
			end
		end
	end)
	-- Ground checks: sunk into the ground, and floating clusters.
	for _, b in solids do
		local g = scene.groundAt(b.pos.X, b.pos.Z)
		if g and b.solid and b.shape ~= "Wedge" and (b.hi.Y - b.lo.Y) >= 0.5 and (b.hi.X - b.lo.X) < 300 then
			local h = b.hi.Y - b.lo.Y
			local below = g - b.lo.Y
			if b.hi.Y <= g + 0.05 then
				report(
					"WARN",
					label,
					`underground: {b.path} (top {string.format("%.2f", b.hi.Y)}) is under the ground at {fmt(b.pos)}`
				)
			elseif below > 0.5 and below / h > 0.5 and h >= 1 then
				report(
					"WARN",
					label,
					`sunk: {b.path} is {math.floor(below / h * 100)}% below the ground at {fmt(b.pos)}`
				)
			end
		end
	end
	local visited: { [number]: boolean } = {}
	for _, b in solids do
		if not visited[b.id] then
			local comp: { Box } = {}
			local stack = { b.id }
			visited[b.id] = true
			local anchoredToGround = false
			while #stack > 0 do
				local cur = table.remove(stack) :: number
				table.insert(comp, byId[cur])
				if grounded[cur] then
					anchoredToGround = true
				end
				for _, n in adj[cur] do
					if not visited[n] then
						visited[n] = true
						table.insert(stack, n)
					end
				end
			end
			if not anchoredToGround then
				local first = comp[1]
				local lowest = math.huge
				for _, c in comp do
					lowest = math.min(lowest, c.lo.Y)
				end
				local g = scene.groundAt(first.pos.X, first.pos.Z)
				local gap = if g then lowest - g else 0
				if gap > 0.5 then
					local names = {}
					for k = 1, math.min(3, #comp) do
						table.insert(names, comp[k].path)
					end
					report(
						"WARN",
						label,
						`floating: {#comp} part(s) ({table.concat(names, ", ")}) end {string.format("%.1f", gap)} studs above the ground at {fmt(
							first.pos
						)}`
					)
				end
			end
		end
	end
end

local CHAR_ROOT, CHAR_FEET, CHAR_HEAD = 3, 3, 2.5 -- RaidManager puts the root 3 studs above a spawn marker

local function standingOk(scene: Scene, p: any, skip: { [any]: boolean }): string?
	-- p = where the character's root lands; feet 3 below, head 2.5 above
	local pts = { p, p + Vector3.new(0, CHAR_HEAD - 0.1, 0), p - Vector3.new(0, CHAR_FEET - 0.3, 0) }
	for _, q in pts do
		local hit = solidAt(scene.boxes, q, skip)
		if hit then
			return `inside {hit.path}`
		end
	end
	local floor = surfaceBelow(scene.boxes, p.X, p.Y - CHAR_FEET + 0.3, p.Z, skip)
	local g = scene.groundAt(p.X, p.Z)
	if g and g <= p.Y - CHAR_FEET + 0.3 and (floor == nil or g > floor) then
		floor = g
	end
	if not floor then
		return "no floor under it"
	end
	local drop = (p.Y - CHAR_FEET) - floor
	if drop > 6 then
		return `{string.format("%.1f", drop)} studs above the floor`
	end
	return nil
end

local function scanMarkers(scene: Scene, manifest: any)
	local label = scene.label
	local T = Markers.Tags
	local counts: { [string]: number } = {}
	for _, b in scene.boxes do
		local inst = b.inst
		local skip = { [inst] = true }
		if hasTag(inst, T.RaidSpawn) or hasTag(inst, T.KillerSpawn) then
			local kind = if hasTag(inst, T.RaidSpawn) then "RaidSpawn" else "KillerSpawn"
			counts[kind] = (counts[kind] or 0) + 1
			local why = standingOk(scene, b.pos + Vector3.new(0, CHAR_ROOT, 0), skip)
			if why then
				report("ERROR", label, `{kind} {b.path} at {fmt(b.pos)}: a player or killer would appear {why}`)
			end
		elseif hasTag(inst, T.MobSpawn) then
			local hit = solidAt(scene.boxes, b.pos + Vector3.new(0, 1.3, 0), skip)
			local g = scene.groundAt(b.pos.X, b.pos.Z)
			local floor = surfaceBelow(scene.boxes, b.pos.X, b.pos.Y + 0.5, b.pos.Z, skip)
			if g and (floor == nil or g > floor) and g <= b.pos.Y + 0.5 then
				floor = g
			end
			if hit then
				report("ERROR", label, `MobSpawn {b.path} at {fmt(b.pos)} is inside {hit.path}`)
			elseif not floor or b.pos.Y - floor > 4 then
				report("ERROR", label, `MobSpawn {b.path} at {fmt(b.pos)} has no floor within 4 studs`)
			end
		elseif hasTag(inst, T.PatrolPoint) then
			local hit = solidAt(scene.boxes, b.pos + Vector3.new(0, 1, 0), skip)
			if hit then
				report("WARN", label, `PatrolPoint {b.path} at {fmt(b.pos)} is inside {hit.path}`)
			end
		elseif hasTag(inst, T.LootSpawn) then
			-- LootSpawner puts roll i at marker + (1.6 * (i - 1), 0.6, 0) in WORLD axes
			local tableName = inst:GetAttribute("LootTable") or manifest.defaultLootTable or "common_room"
			local rolls = scene.lootRolls(tableName)
			for i = 1, math.max(1, rolls) do
				local p = b.pos + Vector3.new((i - 1) * 1.6, 0.6, 0)
				local hit = solidAt(scene.boxes, p, skip)
				if hit then
					report(
						"ERROR",
						label,
						`LootSpawn {b.path} at {fmt(b.pos)}: roll {i} of {rolls} is placed inside {hit.path}`
					)
				else
					local floor = surfaceBelow(scene.boxes, p.X, p.Y, p.Z, skip)
					local g = scene.groundAt(p.X, p.Z)
					if g and g <= p.Y and (floor == nil or g > floor) then
						floor = g
					end
					if not floor or p.Y - floor > 6 then
						report(
							"WARN",
							label,
							`LootSpawn {b.path} at {fmt(b.pos)}: roll {i} of {rolls} floats {if floor
								then string.format("%.1f", p.Y - floor) .. " studs above the floor"
								else "over nothing"}`
						)
					end
				end
			end
		elseif hasTag(inst, T.Extract) then
			local g = scene.groundAt(b.pos.X, b.pos.Z)
			local floor = surfaceBelow(scene.boxes, b.pos.X, b.hi.Y, b.pos.Z, skip)
			if g and (floor == nil or g > floor) and g <= b.hi.Y then
				floor = g
			end
			if not floor or b.lo.Y - floor > 6 then
				report(
					"ERROR",
					label,
					`Extract zone {b.path} at {fmt(b.pos)} has no floor within 6 studs of its bottom`
				)
			elseif b.hi.Y < floor then
				report("ERROR", label, `Extract zone {b.path} at {fmt(b.pos)} is entirely below the floor`)
			end
		end
	end
	return counts
end

-- Signs: a SurfaceGui face must not be buried, and in the hub it must face the plaza.
local FACE_NORMALS = {
	Front = Vector3.new(0, 0, -1),
	Back = Vector3.new(0, 0, 1),
	Left = Vector3.new(-1, 0, 0),
	Right = Vector3.new(1, 0, 0),
	Top = Vector3.new(0, 1, 0),
	Bottom = Vector3.new(0, -1, 0),
}
local function scanSigns(scene: Scene)
	for _, b in scene.boxes do
		for _, child in b.inst:GetChildren() do
			if child.ClassName == "SurfaceGui" then
				local face = tostring(child.Face):match("%.(%w+)%)?>?$") or "Front"
				local local_n = FACE_NORMALS[face]
				local n = b.inst.CFrame:VectorToWorldSpace(local_n)
				local out = b.pos
					+ n
						* (math.abs(local_n.X) * b.fullHalf[1] + math.abs(local_n.Y) * b.fullHalf[2] + math.abs(
							local_n.Z
						) * b.fullHalf[3] + 0.6)
				local hit = solidAt(scene.boxes, out, { [b.inst] = true })
				if hit then
					report(
						"ERROR",
						scene.label,
						`sign {b.path} ({face} face) is blocked by {hit.path} 0.6 studs in front of it`
					)
				end
				if scene.viewer then
					local toViewer = scene.viewer - b.pos
					toViewer = Vector3.new(toViewer.X, 0, toViewer.Z)
					if toViewer.Magnitude > 1 and n:Dot(toViewer.Unit) < 0.1 and math.abs(n.Y) < 0.5 then
						report(
							"WARN",
							scene.label,
							`sign {b.path} faces away from the plaza (its {face} face points {fmt(n)}); the text reads mirrored or not at all from the plaza`
						)
					end
				end
			end
		end
	end
end

-- Interactables (prompt parts): not buried, standable ground within prompt range (12 studs).
local function scanInteractables(scene: Scene)
	local R = 12 -- HubServer prompt MaxActivationDistance
	local positions: { { any } } = {}
	for _, it in scene.interactables do
		local part = it.part
		local box: Box? = nil
		for _, b in scene.boxes do
			if b.inst == part then
				box = b
				break
			end
		end
		if not box then
			report("ERROR", scene.label, `interactable {it.name} is not a part in the built world`)
			continue
		end
		local skip = { [part] = true }
		-- Skip the part's own model/folder siblings when testing for burial: use only a point test
		local hit = solidAt(scene.boxes, box.pos, skip)
		if hit and hit.inst.Parent ~= part.Parent then
			report("ERROR", scene.label, `interactable {it.name} at {fmt(box.pos)} is inside {hit.path}`)
		end
		-- reachable: any standing point within R of the part (3D, root height) on a ring
		local reachable = false
		for r = 2, 9, 1.5 do
			for k = 0, 11 do
				local a = k / 12 * math.pi * 2
				local x, z = box.pos.X + math.cos(a) * r, box.pos.Z + math.sin(a) * r
				local g = scene.groundAt(x, z)
				local top = surfaceBelow(scene.boxes, x, box.pos.Y + 1, z, skip)
				local floor = g
				if top and (not floor or top > floor) then
					floor = top
				end
				if floor and floor <= box.pos.Y + 1 then
					local root = Vector3.new(x, floor + CHAR_ROOT, z)
					local blocked = solidAt(scene.boxes, root, skip)
						or solidAt(scene.boxes, root + Vector3.new(0, 2, 0), skip)
					if not blocked and (root - box.pos).Magnitude <= R then
						reachable = true
					end
				end
			end
		end
		if not reachable then
			report(
				"ERROR",
				scene.label,
				`interactable {it.name} at {fmt(box.pos)} has no standing spot within {R} studs (the prompt cannot be used)`
			)
		end
		for _, other in positions do
			if (other[2] - box.pos).Magnitude < 5 then
				report(
					"WARN",
					scene.label,
					`interactables {other[1]} and {it.name} are within 5 studs; their prompts overlap`
				)
			end
		end
		table.insert(positions, { it.name, box.pos })
	end
end

-- Loading the places ---------------------------------------------------------------------------

local LootTables = loadModule(SHARED .. "LootTables.luau")
local HubLayout = loadModule(SHARED .. "HubLayout.luau")
local HubTerrainShape = loadModule(SHARED .. "HubTerrainShape.luau", { math = math, table = table, string = string })

local function lootRollsFor(manifest: any): (string) -> number
	return function(name: string): number
		local t = (manifest.lootTableOverrides and manifest.lootTableOverrides[name]) or LootTables[name]
		-- Weighted.roll returns up to `rolls` items (entries without an item roll nothing)
		return if t and t.rolls then t.rolls else 1
	end
end

local function scanMap(mapId: string)
	local dir = `{MAPS_DIR}/{mapId}`
	local manifest = loadModule(dir .. "/src/map/Manifest.luau")
	local build = loadModule(dir .. "/src/map/Build.luau", buildEnv)
	local root = roblox.Instance.new("Folder")
	root.Name = "Map"
	build(root, manifest)
	local scene: Scene = {
		label = mapId,
		root = root,
		boxes = {},
		groundAt = function()
			return nil
		end,
		groundTop = 0,
		interactables = {},
		viewer = nil,
		lootRolls = lootRollsFor(manifest),
	}
	collect(scene)
	-- The ground is the largest anchored solid part named "Ground" (maps build one slab).
	local ground: Box? = nil
	for _, b in scene.boxes do
		if b.name == "Ground" and (ground == nil or b.volume > ground.volume) then
			ground = b
		end
	end
	if ground then
		local g = ground
		scene.groundTop = g.hi.Y
		scene.groundAt = function(x: number, z: number): number?
			if x >= g.lo.X and x <= g.hi.X and z >= g.lo.Z and z <= g.hi.Z then
				return g.hi.Y
			end
			return nil
		end
	else
		report("WARN", mapId, "no part named Ground; ground checks use parts only")
	end
	scanGeometry(scene)
	local counts = scanMarkers(scene, manifest)
	scanSigns(scene)
	return scene, counts
end

local function loadFactions(): { any }
	local list = {}
	local dir = SHARED .. "Factions"
	for _, name in fs.readDir(dir) do
		table.insert(list, loadModule(`{dir}/{name}`))
	end
	table.sort(list, function(a, b)
		return a.order < b.order
	end)
	return list
end

-- Loads a hub place module with a fake DataModel so its WaitForChild requires resolve to
-- the real source files.
local function hubLoader(factions: { any })
	local cache: { [string]: any } = {}
	local files: { [string]: string } = {
		HubLayout = SHARED .. "HubLayout.luau",
		MapList = SHARED .. "MapList.luau",
		HubTerrainShape = SHARED .. "HubTerrainShape.luau",
		FactionBooths = GAME .. "/places/hub/src/server/FactionBooths.luau",
		GeneralStore = GAME .. "/places/hub/src/server/GeneralStore.luau",
		HubSocial = GAME .. "/places/hub/src/server/HubSocial.luau",
	}
	local env: { [string]: any } = table.clone(buildEnv)
	local function token(name: string): any
		local t = {}
		t.__token = name
		t.WaitForChild = function(_self: any, child: string): any
			return token(child)
		end
		t.FindFirstChild = t.WaitForChild
		t.Parent = t
		return t
	end
	env.game = {
		GetService = function(_self: any, name: string): any
			return token(name)
		end,
	}
	env.script = token("script")
	env.workspace = nil
	env.require = function(tok: any): any
		local name = tok.__token
		if name == "FactionRegistry" then
			return {
				all = function()
					return factions
				end,
			}
		end
		if cache[name] == nil then
			local path = files[name]
			assert(path, "clip_scan: no file mapped for require of " .. tostring(name))
			cache[name] = loadModule(path, env)
		end
		return cache[name]
	end
	return function(path: string): any
		return loadModule(path, env)
	end
end

local function scanHub()
	local factions = loadFactions()
	local load = hubLoader(factions)
	local root = roblox.Instance.new("Folder")
	root.Name = "HubWorld"
	local HubWorld = load(GAME .. "/places/hub/src/server/HubWorld.luau")
	local world = HubWorld.fill(root)
	local HubTerrain = load(GAME .. "/places/hub/src/server/HubTerrain.luau")
	local terrainRoot = roblox.Instance.new("Folder")
	terrainRoot.Name = "HubTerrain"
	HubTerrain.buildPlaza(terrainRoot)
	HubTerrain.buildScenery(terrainRoot)
	terrainRoot.Parent = root
	local main = HubLayout.Main
	local plaza = HubLayout.Plaza
	local scene: Scene = {
		label = "hub",
		root = root,
		boxes = {},
		groundAt = function(x: number, z: number): number?
			local y = HubTerrainShape.topY(main, x, z)
			local dx, dz = x - plaza.x, z - plaza.z
			if dx * dx + dz * dz <= plaza.radius * plaza.radius then
				return math.max(plaza.top, y or -math.huge)
			end
			return y
		end,
		groundTop = 0,
		interactables = {},
		viewer = Vector3.new(HubLayout.RingCentre.x, 0, HubLayout.RingCentre.z),
		lootRolls = function()
			return 1
		end,
	}
	collect(scene)
	-- The plaza disc, the rim and the debris are scenery; the scan targets the hub content.
	local content: { Box } = {}
	for _, b in scene.boxes do
		local top = b.path:match("^([^/]+)/")
		if top ~= "HubTerrain" then
			table.insert(content, b)
		end
	end
	local sceneAll = scene.boxes
	scene.boxes = content
	-- ground for the geometry scan is the terrain + plaza; scenery parts still block markers
	scanGeometry(scene)
	scene.boxes = sceneAll
	for name, part in { Trader = world.trader, Shop = world.shop, Stash = world.stash } do
		table.insert(scene.interactables, { name = "stall:" .. name, part = part })
	end
	for id, part in world.deployBoards do
		table.insert(scene.interactables, { name = "deploy:" .. id, part = part })
	end
	for id, part in world.factionBooths do
		table.insert(scene.interactables, { name = "booth:" .. id, part = part })
	end
	scanInteractables(scene)
	scanSigns(scene)
	-- Structures in HubLayout must stand on solid, flat land (sampled over their footprint).
	for _, s in HubLayout.Structures do
		local bad = 0
		local total = 0
		local minY, maxY = math.huge, -math.huge
		for ix = -2, 2 do
			for iz = -2, 2 do
				local x, z = s.x + ix / 2 * s.hx, s.z + iz / 2 * s.hz
				total += 1
				local y = scene.groundAt(x, z)
				if y == nil or not HubTerrainShape.inside(main, x, z) then
					bad += 1
				else
					minY, maxY = math.min(minY, y), math.max(maxY, y)
				end
			end
		end
		if bad > 0 then
			report(
				"ERROR",
				"hub",
				`structure {s.name} at ({s.x}, {s.z}): {bad}/{total} footprint samples are off the island`
			)
		elseif maxY - minY > 0.6 then
			report(
				"ERROR",
				"hub",
				`structure {s.name} at ({s.x}, {s.z}): ground varies {string.format("%.1f", maxY - minY)} studs across the footprint`
			)
		end
	end
	return scene, world
end

-- Main --------------------------------------------------------------------------------------

local scenes: { string } = {}
local mapIds: { string } = {}
for _, name in fs.readDir(MAPS_DIR) do
	if fs.isDir(`{MAPS_DIR}/{name}`) and fs.isFile(`{MAPS_DIR}/{name}/src/map/Build.luau`) then
		table.insert(mapIds, name)
	end
end
table.sort(mapIds)

local started = os.clock()
if only == nil or only == "hub" then
	local scene = scanHub()
	table.insert(scenes, `hub: {#scene.boxes} parts`)
end
for _, id in mapIds do
	if only == nil or only == id then
		local scene, counts = scanMap(id)
		table.insert(
			scenes,
			`{id}: {#scene.boxes} parts, {counts.RaidSpawn or 0} raid spawns, {counts.KillerSpawn or 0} killer spawns`
		)
	end
end

for _, line in scenes do
	print("scanned " .. line)
end
local errors, warns = 0, 0
for _, f in findings do
	if f.level == "ERROR" then
		errors += 1
	else
		warns += 1
	end
end
table.sort(findings, function(a, b)
	if a.level ~= b.level then
		return a.level < b.level
	end
	if a.place ~= b.place then
		return a.place < b.place
	end
	return a.text < b.text
end)
for _, f in findings do
	if f.level == "ERROR" or verbose then
		print(`{f.level} [{f.place}] {f.text}`)
	end
end
print(
	`clip scan: {errors} error(s), {warns} warning(s) in {string.format("%.1f", os.clock() - started)}s{if not verbose
			and warns > 0
		then " (--verbose lists warnings)"
		else ""}`
)
if errors > 0 then
	process.exit(1)
end
