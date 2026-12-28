--!strict
-- Run from repo root: lune run games/extract/tools/hub_clipping.luau [--verbose] [--dump]
-- Offline ground check for the hub (OT-hub-clipping). Builds the real hub geometry in Lune from the
-- same builders and specs the server uses, then reports parts that clip into the ground, hover
-- above it, or interpenetrate each other badly:
--   * Main island: HubWorld (stalls, the map gateways, booths, General Store, social
--     courtyard), HubDressing (plaza banners, stepping stones, lanterns, flower beds, benches,
--     notice board and crystal clusters), the plaza disc, the rim rocks, the 7 bridges and the
--     Beacon, on the main island's terrain (HubTerrainShape.topY) and the plaza disc.
--   * Every faction island at every stage (1 to 5) from HubStageSpecs/* through HubIslands (its
--     turf, plaque and beacon pillar included), on its terrain, in the starting hub and in
--     the evolved hub (every island slid 10 per cent closer, HubEvolved.movedIsland).
--   * The evolved main island: HubEvolvedSpec's crystals, flowers, veins, Tree of Light and every
--     faction crown (on the stage-5 CrownSocket, or on the beacon pillar before it) on the grown island.
-- It also compares the top surface of every island at every stage (terrain, turf) with the
-- ground the stage specs were written for (island-local y = 0).
-- Findings (each fails the run unless an explicit WHITELIST rule below, with a reason, covers it):
--   sunk      the part's lowest point is more than TOLERANCE below the top surface under it
--   floating  a cluster of touching parts ends more than FLOAT_GAP above the surface and rests on nothing
--   overlap   two solid parts interpenetrate by OVERLAP_DEPTH or more and that is OVERLAP_SHARE of the smaller one
--   plate     an island's top plate differs between stages or islands (turf raising the surface)
--   whitelist a WHITELIST rule matches nothing any more (stale)
--   hidden    a sign's face is mostly out of sight from the spawn or from in front of it (a building in the way)
--   horizon   a floating chunk, far chunk or island plate is half hidden behind the main island's grass
--   gateway   a map gateway's opening is mostly out of sight from its approach, or a solid part blocks the
--             walk-in corridor through it (docs/hub_redesign.md section 3.1)
-- plus the debris rocks (buried in or hovering off their chunk's terrain core), the corners of tilted parts and
-- thin parts of two different assemblies that overlap (pt62u).
-- `--selftest` plants one fault of each kind and must fail on all of them.
-- Terrain written at runtime (4-stud voxels) cannot be scanned offline: the top surface is
-- HubTerrainShape.topY, the pure function the terrain is written from.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local GAME = "games/extract/"
local SHARED = GAME .. "shared/src/shared/"
local SERVER = GAME .. "places/hub/src/server/"
local Vector3 = roblox.Vector3

-- Tuning ------------------------------------------------------------------------------------
local TOLERANCE = 0.05 -- studs a part may sit below the surface (rounding of authored numbers)
local FLOAT_GAP = 0.3 -- a part this far above the surface with nothing under it is floating
local TOUCH_GAP = 0.5 -- parts closer than this count as attached (hanging signs, lamps and flags)
local OVERLAP_DEPTH = 1.0 -- studs of interpenetration that count as "bad" (thin trim is exempt)
local OVERLAP_SHARE = 0.3 -- of the smaller part's volume
local PLATE_TOLERANCE = 0.05 -- studs the top surface may differ between stages and islands
local THIN_DEPTH = 0.1 -- two different assemblies may not interpenetrate by this much, even thin parts
local THIN_SHARE = 0.2 -- ... when that is this share of the smaller part
local SIGHT_EYE_LOW = 4 -- a standing player's eye above the ground
local SIGHT_EYE_HIGH = 9 -- the Xbox third-person camera, behind and above
local SIGHT_MIN = 0.7 -- a sign must show at least this share of its face from every viewpoint that faces it
local SIGHT_MIN_VOLUME = 2 -- smaller parts (cables, trim) do not hide a sign
local ROCK_EXPOSED = 0.55 -- a debris rock shows at least this share outside its chunk's terrain core
local ROCK_GAP = 0.6 -- ... and rests within this many studs of the core
local HORIZON_CLEAR = 0.75 -- degrees a ray must clear the main island's grass to count as seen

-- Whitelist: only for parts that are meant to sink into, hover over or overlap what they touch.
-- Each rule names the finding kind, a scene pattern (Lua pattern on "scene" labels), a part path
-- pattern and the reason. Nothing is whitelisted by default.
type Rule = { kind: string, scene: string, part: string, reason: string }
local WHITELIST: { Rule } = {
	{
		kind = "floating",
		scene = "stage %d$",
		part = "^Torn/%a+/Debris/",
		reason = "torn-off debris intentionally bobs outside the island; its swept bounds must clear terrain and stage props",
	},
	{
		kind = "sunk",
		scene = "main island$",
		part = "^Rim/",
		reason = "rim rocks and bushes are sunk about 20 per cent into the lip on purpose (also after the evolved ring moves them)",
	},
	{
		kind = "sunk",
		scene = "^evolved main",
		part = "^Garden/Crystal",
		reason = "crystal clusters are planted: each wedge base is sunk 0.4 studs into the hill on purpose",
	},
	{
		kind = "sunk",
		scene = "main island$",
		part = "^Dressing/Crystals",
		reason = "plaza crystal shards are planted: each wedge base is sunk 0.2 studs into the paving on purpose",
	},
	{
		kind = "sunk",
		scene = "main island$",
		part = "^Bridges?/Bridge_%a+/Deck_",
		reason = "a bridge deck's top is flush with the landing (its underside is inside the land); the landing height is checked separately",
	},
	{
		kind = "sunk",
		scene = "main island$",
		part = "^Bridges?/Bridge_%a+/Glow_",
		reason = "the glow strips ride the deck edge, so they follow the deck into the land",
	},
	{
		kind = "sunk",
		scene = "main island$",
		part = "^SocialArea/BenchLeg",
		reason = "bench legs stand in the courtyard paving (top 0.085, laid over the plaza top 0.05)",
	},
	{
		kind = "sunk",
		scene = "main island$",
		part = "^SocialArea/LightPost",
		reason = "courtyard light posts stand in the paving (top 0.085, laid over the plaza top 0.05)",
	},
	{
		kind = "floating",
		scene = "^evolved %a+ stage [1-4]$",
		part = "^Crown/",
		reason = "until the HQ socket exists the crown gem hovers 0.5 studs over its beacon pillar's tip (HubEvolved.crownTarget, tested)",
	},
	{
		kind = "floating",
		scene = "stage 5$",
		part = "^Content/toon_studio/StudioStar",
		reason = "the giant revolving star hovers above the studio dome (docs/hub-world.md section 6)",
	},
	{
		kind = "floating",
		scene = "stage 5$",
		part = "^Content/syndicate_arcology/ArcologyHoloRing",
		reason = "the rotating holo ring floats around the arcology by design",
	},
	{
		kind = "floating",
		scene = "stage 5$",
		part = "^Content/syndicate_arcology/FloatingBillboard",
		reason = "flying billboards bob in the air by design (client bob)",
	},
	{
		kind = "floating",
		scene = "stage 5$",
		part = "^Content/gilded_hall/GoldenCrest",
		reason = "a golden crest sphere floats over the keep by design",
	},
	{
		kind = "floating",
		scene = "stage 5$",
		part = "^Content/salvage_station/CargoDrone",
		reason = "hovering cargo drones bob in the air by design (client bob)",
	},
	{
		kind = "floating",
		scene = "^evolved main island$",
		part = "^Garden/Canopy",
		reason = "the Tree of Light's canopy is 30 translucent Neon spheres floating around the trunk top",
	},
	{
		kind = "overlap",
		scene = "^evolved %a+ stage 5$",
		part = "^Content/[%w_]+/%a+%d+ x Crown/CrownBase$",
		reason = "the faction crown's base seats about 0.2 studs into the four rim pieces of the HQ's crown cradle (HubEvolved.crownTarget)",
	},
	{
		kind = "overlap",
		scene = "stage 4$",
		part = "^Content/oath_curtain_wall/CurtainPost",
		reason = "the curtain wall runs through its posts: each post straddles the wall",
	},
}

-- Loading -----------------------------------------------------------------------------------

local function loadModule(path: string, env: { [string]: any }?): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end

local factions: { any } = {}
local factionById: { [string]: any } = {}
for _, file in fs.readDir(SHARED .. "Factions") do
	if string.sub(file, -5) == ".luau" then
		local row = loadModule(SHARED .. "Factions/" .. file)
		table.insert(factions, row)
		factionById[row.id] = row
	end
end
table.sort(factions, function(a, b)
	return a.order < b.order
end)

local HubLayout = loadModule(SHARED .. "HubLayout.luau")
local Shape = loadModule(SHARED .. "HubTerrainShape.luau")
local EvolvedSpec = loadModule(SHARED .. "HubEvolvedSpec.luau")
local budget = luau.load(fs.readFile(GAME .. "tools/hub_budget.luau"))("module")

-- A fake DataModel so the server modules' WaitForChild requires resolve to the real files.
local source: { [string]: string } = {
	HubLayout = SHARED .. "HubLayout.luau",
	HubTerrainShape = SHARED .. "HubTerrainShape.luau",
	HubEvolvedSpec = SHARED .. "HubEvolvedSpec.luau",
	MapList = SHARED .. "MapList.luau",
	Strings = SHARED .. "Strings.luau",
	FactionBooths = SERVER .. "FactionBooths.luau",
	GeneralStore = SERVER .. "GeneralStore.luau",
	HubContractBoard = SERVER .. "HubContractBoard.luau",
	HubSalvageBench = SERVER .. "HubSalvageBench.luau",
	HubSocial = SERVER .. "HubSocial.luau",
	HubTornIslands = SERVER .. "HubTornIslands.luau",
}
-- H2 (OT-232): the new layout's builders, once they exist, and HubDistricts for them
for _, group in budget.V2_GROUPS do
	for _, name in budget.v2Present(group, SERVER) do
		source[name] = SERVER .. name .. ".luau"
	end
end
local cache: { [string]: any } = { HubDistricts = budget.loadDistricts() }
local function token(name: string): any
	local t: any = { name = name }
	t.WaitForChild = function(_, child: string)
		return token(child)
	end
	t.FindFirstChild = t.WaitForChild
	t.Parent = t
	return t
end
local world = roblox.Instance.new("Folder")
local env: { [string]: any } = {
	Instance = roblox.Instance,
	CFrame = roblox.CFrame,
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	Color3 = roblox.Color3,
	UDim = roblox.UDim,
	UDim2 = roblox.UDim2,
	Enum = roblox.Enum,
	Random = roblox.Random,
	ColorSequence = roblox.ColorSequence,
	NumberSequence = roblox.NumberSequence,
	NumberRange = roblox.NumberRange,
	workspace = world,
	math = math,
	table = table,
	string = string,
	tostring = tostring,
	tonumber = tonumber,
	type = type,
	typeof = typeof,
	assert = assert,
	game = {
		GetService = function(_, name: string)
			return token(name)
		end,
	},
	script = token("script"),
}
env.require = function(t: any): any
	local name = t.name
	if name == "FactionRegistry" then
		return {
			all = function()
				return factions
			end,
			get = function(id: string)
				return factionById[id]
			end,
		}
	end
	if cache[name] == nil then
		cache[name] = loadModule(assert(source[name], "unmapped dependency: " .. tostring(name)), env)
	end
	return cache[name]
end
local HubEvolved = loadModule(SERVER .. "HubEvolved.luau", env)

-- Boxes -------------------------------------------------------------------------------------

type Box = {
	path: string,
	pos: any,
	axes: { any },
	half: { number }, -- shrunk for balls and cylinders (they do not fill their box)
	full: { number },
	lo: any,
	hi: any,
	solid: boolean,
	shape: string,
	volume: number,
	visible: boolean,
	checkSunk: boolean?,
	structure: string?, -- the assembly this part belongs to (set by boxesOf; overlaps inside one are joints)
}

local function makeBox(inst: any, path: string): Box
	local cf, size = inst.CFrame, inst.Size
	local shape = "Block"
	if inst.ClassName == "WedgePart" then
		shape = "Wedge"
	elseif inst.ClassName == "Part" then
		local s = tostring(inst.Shape)
		shape = if string.find(s, "Ball", 1, true)
			then "Ball"
			elseif string.find(s, "Cylinder", 1, true) then "Cylinder"
			else "Block"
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
		path = path,
		pos = pos,
		axes = axes,
		half = half,
		full = full,
		lo = Vector3.new(pos.X - ex, pos.Y - ey, pos.Z - ez),
		hi = Vector3.new(pos.X + ex, pos.Y + ey, pos.Z + ez),
		solid = inst.CanCollide,
		shape = shape,
		volume = size.X * size.Y * size.Z,
		visible = inst.Transparency < 1,
	}
end

local function pathOf(inst: any, root: any): string
	local parts = {}
	local cur = inst
	while cur and cur ~= root do
		table.insert(parts, 1, cur.Name)
		cur = cur.Parent
	end
	return table.concat(parts, "/")
end

-- The assembly a part belongs to: the first path segment (a booth, the General Store, the social
-- area, a stall), or the first two inside the grouped folders (Dressing/Bench1, Bridges/Bridge_x).
-- Parts of one assembly overlap on purpose (joints, shelves on their backs); parts of two do not.
local GROUPED = { Dressing = true, Content = true, Bridges = true, Bridge = true, Garden = true, Crown = true }
local function structureOf(path: string): string
	local first, second = string.match(path, "^([^/]+)/([^/]+)")
	if first == nil then
		-- a loose part (a stall's counter and its sign, a pad, a deploy board)
		return (string.gsub(path, "Counter$", ""))
	end
	if GROUPED[first] then
		return `{first}/{second}`
	end
	return first :: string
end

local function boxesOf(root: any, prefix: string?): { Box }
	local out = {}
	for _, inst in root:GetDescendants() do
		if inst:IsA("BasePart") then
			local path = pathOf(inst, root)
			local box = makeBox(inst, if prefix then prefix .. path else path)
			box.structure = structureOf(box.path)
			table.insert(out, box)
		end
	end
	return out
end

local function satOverlap(a: Box, b: Box): number
	local d = b.pos - a.pos
	local best = math.huge
	local function test(axis: any)
		local len = axis.Magnitude
		if len < 1e-4 then
			return
		end
		axis = axis / len
		local ra, rb = 0, 0
		for k = 1, 3 do
			ra += math.abs(a.axes[k]:Dot(axis)) * a.half[k]
			rb += math.abs(b.axes[k]:Dot(axis)) * b.half[k]
		end
		best = math.min(best, ra + rb - math.abs(d:Dot(axis)))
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

local function pointIn(b: Box, p: any): boolean
	local rel = p - b.pos
	for k = 1, 3 do
		if math.abs(rel:Dot(b.axes[k])) > b.half[k] then
			return false
		end
	end
	return true
end

local function insideFraction(small: Box, big: Box): number
	local n, inside = 5, 0
	for ix = 1, n do
		for iy = 1, n do
			for iz = 1, n do
				local p = small.pos
					+ small.axes[1] * (((ix - 0.5) / n * 2 - 1) * small.half[1])
					+ small.axes[2] * (((iy - 0.5) / n * 2 - 1) * small.half[2])
					+ small.axes[3] * (((iz - 0.5) / n * 2 - 1) * small.half[3])
				if pointIn(big, p) then
					inside += 1
				end
			end
		end
	end
	return inside / (n * n * n)
end

-- Findings ----------------------------------------------------------------------------------

type Finding = { kind: string, scene: string, text: string, key: string, count: number }
local findings: { Finding } = {}
local whitelisted: { Finding } = {}
local ruleHits: { [number]: number } = {}

local function report(kind: string, scene: string, partPath: string, text: string)
	local entry: Finding = { kind = kind, scene = scene, text = text, key = partPath, count = 1 }
	for index, rule in WHITELIST do
		if rule.kind == kind and string.find(scene, rule.scene) and string.find(partPath, rule.part) then
			ruleHits[index] = (ruleHits[index] or 0) + 1
			table.insert(whitelisted, entry)
			return
		end
	end
	table.insert(findings, entry)
end

local function fmt(v: any): string
	return string.format("(%.1f, %.1f, %.1f)", v.X, v.Y, v.Z)
end

type Scene = {
	label: string,
	boxes: { Box },
	-- The top surface under (x, z): terrain, turf, plaza disc. nil off the island.
	groundAt: (x: number, z: number) -> number?,
	-- Bridge decks and the like only need to be unburied where they overlap land.
	skipFloat: ((Box) -> boolean)?,
}

local function samples(b: Box): { { number } }
	local out = { { b.pos.X, b.pos.Z } }
	for _, sx in { -0.9, 0.9 } do
		for _, sz in { -0.9, 0.9 } do
			local p = b.pos + b.axes[1] * (b.full[1] * sx) + b.axes[3] * (b.full[3] * sz)
			table.insert(out, { p.X, p.Z })
		end
	end
	return out
end

local function checkSunk(scene: Scene)
	for _, b in scene.boxes do
		if not b.visible or b.checkSunk == false then
			continue
		end
		local worst, at = 0, nil
		for _, s in samples(b) do
			local g = scene.groundAt(s[1], s[2])
			if g and g - b.lo.Y > worst then
				worst, at = g - b.lo.Y, s
			end
		end
		if worst > TOLERANCE and at then
			report(
				"sunk",
				scene.label,
				b.path,
				string.format("%s is %.2f studs below the surface at (%.1f, %.1f)", b.path, worst, at[1], at[2])
			)
		end
	end
end

local function checkFloating(scene: Scene)
	local boxes = scene.boxes
	local n = #boxes
	local parent: { number } = {}
	for i = 1, n do
		parent[i] = i
	end
	local function find(i: number): number
		while parent[i] ~= i do
			parent[i] = parent[parent[i]]
			i = parent[i]
		end
		return i
	end
	for i = 1, n do
		local a = boxes[i]
		for j = i + 1, n do
			local b = boxes[j]
			if
				a.lo.X <= b.hi.X + TOUCH_GAP
				and b.lo.X <= a.hi.X + TOUCH_GAP
				and a.lo.Y <= b.hi.Y + TOUCH_GAP
				and b.lo.Y <= a.hi.Y + TOUCH_GAP
				and a.lo.Z <= b.hi.Z + TOUCH_GAP
				and b.lo.Z <= a.hi.Z + TOUCH_GAP
			then
				parent[find(i)] = find(j)
			end
		end
	end
	local clusters: { [number]: { Box } } = {}
	for i = 1, n do
		local r = find(i)
		clusters[r] = clusters[r] or {}
		table.insert(clusters[r], boxes[i])
	end
	for _, members in clusters do
		local gap, lowest = math.huge, nil
		local skip = false
		for _, b in members do
			if scene.skipFloat and scene.skipFloat(b) then
				skip = true
			end
			for _, s in samples(b) do
				local g = scene.groundAt(s[1], s[2])
				if g then
					local above = b.lo.Y - g
					if above < gap then
						gap, lowest = above, b
					end
				end
			end
		end
		if not skip and lowest and gap > FLOAT_GAP then
			local names = {}
			for _, b in members do
				table.insert(names, b.path)
			end
			table.sort(names)
			local shown = table.concat(names, ", ", 1, math.min(#names, 4))
			-- the nearest part outside the cluster, to see how far from resting on something it is
			local inCluster: { [Box]: boolean } = {}
			for _, b in members do
				inCluster[b] = true
			end
			local nearest, nearestGap = nil :: Box?, math.huge
			for _, other in boxes do
				if not inCluster[other] then
					for _, b in members do
						local dx = math.max(0, b.lo.X - other.hi.X, other.lo.X - b.hi.X)
						local dy = math.max(0, b.lo.Y - other.hi.Y, other.lo.Y - b.hi.Y)
						local dz = math.max(0, b.lo.Z - other.hi.Z, other.lo.Z - b.hi.Z)
						local d = math.sqrt(dx * dx + dy * dy + dz * dz)
						if d < nearestGap then
							nearest, nearestGap = other, d
						end
					end
				end
			end
			report(
				"floating",
				scene.label,
				lowest.path,
				string.format(
					"%d part(s) (%s%s) end %.2f studs above the surface near %s; nearest part %s",
					#members,
					shown,
					if #names > 4 then ", ..." else "",
					gap,
					fmt(lowest.pos),
					if nearest then string.format("%s at %.2f", (nearest :: Box).path, nearestGap) else "none"
				)
			)
		end
	end
end

local function checkOverlap(scene: Scene)
	local boxes = scene.boxes
	for i = 1, #boxes do
		local a = boxes[i]
		if not a.solid or a.shape == "Wedge" then
			continue
		end
		for j = i + 1, #boxes do
			local b = boxes[j]
			if
				b.solid
				and b.shape ~= "Wedge"
				and a.lo.X < b.hi.X
				and b.lo.X < a.hi.X
				and a.lo.Y < b.hi.Y
				and b.lo.Y < a.hi.Y
				and a.lo.Z < b.hi.Z
				and b.lo.Z < a.hi.Z
			then
				local depth = satOverlap(a, b)
				if depth >= OVERLAP_DEPTH then
					local small, big = a, b
					if b.volume < a.volume then
						small, big = b, a
					end
					local share = insideFraction(small, big)
					if share >= OVERLAP_SHARE then
						report(
							"overlap",
							scene.label,
							a.path .. " x " .. b.path,
							string.format(
								"%s and %s interpenetrate by %.2f studs (%d%% of %s) near %s",
								a.path,
								b.path,
								depth,
								math.floor(share * 100 + 0.5),
								small.path,
								fmt(small.pos)
							)
						)
					end
				end
			end
		end
	end
end

local scenes: { Scene } = {}
local function addScene(scene: Scene)
	table.insert(scenes, scene)
end

-- Main island -------------------------------------------------------------------------------

local function mainGround(island: any): (number, number) -> number?
	local plaza = HubLayout.Plaza
	return function(x: number, z: number): number?
		local y = Shape.topY(island, x, z)
		local dx, dz = x - plaza.x, z - plaza.z
		if dx * dx + dz * dz <= plaza.radius * plaza.radius then
			return math.max(plaza.top, y or -math.huge)
		end
		return y
	end
end

local root = roblox.Instance.new("Folder")
root.Name, root.Parent = "HubWorld", world
loadModule(SERVER .. "HubWorld.luau", env).fill(root)
env.require(token("HubContractBoard")).build(root) -- OT-138: HubWorld.build adds it in the game
env.require(token("HubSalvageBench")).build(root) -- OT-178: HubWorld.build adds it in the game
loadModule(SERVER .. "HubDressing.luau", env).build()
local mainBoxes = boxesOf(root, "")
local terrainRoot = roblox.Instance.new("Folder")
terrainRoot.Name, terrainRoot.Parent = "HubTerrain", world
local terrain = loadModule(SERVER .. "HubTerrain.luau", env)
terrain.buildPlaza(terrainRoot)
local debrisList = terrain.buildScenery(terrainRoot)
for _, b in boxesOf(terrainRoot, "") do
	-- the plaza disc is the ground itself; roots, debris and far chunks hang off the island
	if string.find(b.path, "^Rim/") then
		table.insert(mainBoxes, b)
	end
end
local bridges = loadModule(SERVER .. "HubBridges.luau", env).build()
local bridgeBoxes: { [Box]: boolean } = {}
for _, b in boxesOf(bridges, "Bridge/") do
	bridgeBoxes[b] = true
	table.insert(mainBoxes, b)
end
for _, b in boxesOf(loadModule(SERVER .. "HubBeacon.luau", env).build(), "Beacon/") do
	table.insert(mainBoxes, b)
end
addScene({
	label = "main island",
	boxes = mainBoxes,
	groundAt = mainGround(HubLayout.Main),
	skipFloat = function(b: Box): boolean
		return bridgeBoxes[b] == true -- a bridge spans the void between islands by design
	end,
})

-- New layout (H2, OT-232) ------------------------------------------------------------------
-- The groups of hub.md section 7 (hub_budget's V2_GROUPS), from their builders once they exist,
-- on the main island with today's camp. The new parts are split into one scene for the camp core
-- and one per wedge of HubDistricts (a part within V2_MARGIN studs of a boundary is in both);
-- every such scene also holds all of today's main island, so each new part is checked against
-- everything it can touch or rest on. A scene is added only when it holds a new part, so today's
-- hub keeps its scenes and counts. The labels end in "main island", so the main island's
-- whitelist rules apply to the same parts here.
local V2_MARGIN = 12
local v2Root = roblox.Instance.new("Folder")
v2Root.Name, v2Root.Parent = "HubV2", world
local v2New: { Box } = {}
for _, group in budget.V2_GROUPS do
	local folder = budget.v2Build(group, SERVER, function(name: string): any
		return env.require(token(name))
	end, v2Root)
	-- Homestead Isle (OT-184) stands on its own isle: its own scene below, not the wedges'
	if folder and group.id ~= "homestead" then
		for _, b in boxesOf(folder, "HubV2/" .. group.id .. "/") do
			table.insert(v2New, b)
		end
	end
end
local v2Scenes = 0
if #v2New > 0 then
	local districts = cache.HubDistricts
	local points = {}
	for i, b in v2New do
		points[i] = b.pos
	end
	local centre = Vector3.new(HubLayout.Plaza.x, 0, HubLayout.Plaza.z)
	local regions = budget.v2Regions(points, districts, centre, V2_MARGIN)
	local labels = { "core" }
	for _, w in districts.wedges do
		table.insert(labels, w.id)
	end
	for _, label in labels do
		local picked = regions[label] or {}
		if #picked > 0 then
			local list: { Box } = table.clone(mainBoxes)
			for _, i in picked do
				table.insert(list, v2New[i])
			end
			v2Scenes += 1
			addScene({
				label = `v2 {label} main island`,
				boxes = list,
				groundAt = mainGround(HubLayout.Main),
				skipFloat = function(b: Box): boolean
					return bridgeBoxes[b] == true
				end,
			})
		end
	end
end

-- Homestead Isle (OT-184): the isle's slots, commons and bridge on the isle's terrain (the
-- bridge's near end on the main island's), with every part of the main island.
-- The bridge spans the void by design. Built by HubWorld.build in today's hub as well.
do
	local holder = roblox.Instance.new("Folder")
	holder.Name, holder.Parent = "HubHomestead", world
	local homestead = env.require(token("HubHomestead"))
	local folder = homestead.build(holder)
	local boxes: { Box } = {}
	local deck: { [Box]: boolean } = {}
	for _, b in boxesOf(folder, "Homestead/") do
		table.insert(boxes, b)
		if string.find(b.path, "^Homestead/Bridge/") then
			deck[b] = true
		end
	end
	for _, b in mainBoxes do
		table.insert(boxes, b)
	end
	addScene({
		label = "homestead isle main island", -- the main island's whitelist rules apply to its parts
		boxes = boxes,
		groundAt = homestead.groundAt,
		skipFloat = function(b: Box): boolean
			return deck[b] == true or bridgeBoxes[b] == true
		end,
	})
	print(`homestead isle: {#boxes} parts in 1 scene`)
	v2Scenes += 1 -- a scene of the new layout's groups (Homestead is H13's), counted with them
end
print(`hub layout v2: {#v2New} new parts in {v2Scenes} wedge scenes`)

-- Faction islands ---------------------------------------------------------------------------

-- The top surface of a faction island: its terrain and, inside the turf disc, the turf's top
-- face (read from the built Turf part, so a change in HubIslands is measured).
local function islandGround(island: any, turf: Box?): (number, number) -> number?
	return function(x: number, z: number): number?
		local y = Shape.topY(island, x, z)
		if turf then
			local dx, dz = x - turf.pos.X, z - turf.pos.Z
			if dx * dx + dz * dz <= turf.full[2] ^ 2 then
				return math.max(y or -math.huge, turf.hi.Y)
			end
		end
		return y
	end
end

-- Top plates: the surface the specs assume is island-local y = 0.
type Plate = { label: string, terrain: number, turf: number?, flat: number }
local plates: { Plate } = {}

local function flatSpread(island: any): number
	-- the terrain across the flat area the stage content stands on (radius 46)
	local lo, hi = math.huge, -math.huge
	for _, r in { 0, 10, 20, 30, 40, 44 } do
		for k = 0, 11 do
			local a = k * math.pi / 6
			local y = Shape.topY(island, island.x + r * math.cos(a), island.z + r * math.sin(a))
			if y then
				lo, hi = math.min(lo, y), math.max(hi, y)
			end
		end
	end
	return hi - lo
end

local tornSpecs: { [string]: any } = {}
local tornDir = SHARED .. "HubTornSpecs"
for _, file in fs.readDir(tornDir) do
	if string.sub(file, -5) == ".luau" then
		tornSpecs[string.sub(file, 1, -6)] = loadModule(tornDir .. "/" .. file)
	end
end
local HubTornIslands = env.require(token("HubTornIslands"))

-- The underside hangs from the bottom of the terrain column, not from its
-- walkable top. Check its physical attachment and each connected piece before
-- excluding it from the top-surface test. Debris has a separate swept volume.
local function checkTorn(label: string, island: any, boxes: { Box })
	local strands: { [string]: { Box } } = {}
	for _, b in boxes do
		local zone, assembly = string.match(b.path, "^Torn/%a+/([^/]+)/([^/]+)/")
		if not zone or not assembly then
			continue
		end
		if zone == "Underside" then
			b.checkSunk = false
			strands[assembly] = strands[assembly] or {}
			table.insert(strands[assembly], b)
			if b.hi.Y > island.y - 0.05 then
				report("sunk", label, b.path, b.path .. " sticks through the island top")
			end
		elseif zone == "Debris" then
			local margin = 0.6
			local blocked = false
			for _, x in { b.lo.X - margin, b.pos.X, b.hi.X + margin } do
				for _, z in { b.lo.Z - margin, b.pos.Z, b.hi.Z + margin } do
					local top, bottom = Shape.column(island, x, z)
					if top and bottom and b.lo.Y - margin < top and b.hi.Y + margin > bottom then
						blocked = true
					end
				end
			end
			if blocked then
				report("overlap", label, b.path, b.path .. " swept volume touches the island's terrain")
			else
				report("floating", label, b.path, b.path .. " is in the intended debris shell")
			end
		end
		if zone ~= "Underside" then
			local swept = if zone == "Debris" then 0.6 else 0
			for _, other in boxes do
				if
					not string.find(other.path, "^Torn/")
					and b.lo.X - swept < other.hi.X
					and b.hi.X + swept > other.lo.X
					and b.lo.Y - swept < other.hi.Y
					and b.hi.Y + swept > other.lo.Y
					and b.lo.Z - swept < other.hi.Z
					and b.hi.Z + swept > other.lo.Z
					and satOverlap(b, other) > -swept + 0.16
				then
					report("overlap", label, b.path, b.path .. " intersects " .. other.path)
				end
			end
		end
	end
	for _, group in strands do
		local reached: { [Box]: boolean } = {}
		for _, b in group do
			for _, sample in samples(b) do
				local top, bottom = Shape.column(island, sample[1], sample[2])
				if top and bottom and b.hi.Y >= bottom - 0.12 and b.lo.Y < top then
					reached[b] = true
					break
				end
			end
		end
		for _ = 1, #group do
			for _, b in group do
				if reached[b] then
					continue
				end
				for other in reached do
					if satOverlap(b, other) >= -0.2 then
						reached[b] = true
						break
					end
				end
			end
		end
		for _, b in group do
			if not reached[b] then
				report("floating", label, b.path, b.path .. " hangs off an unattached underside group")
			end
		end
	end
end

local function scanIslands(evolved: boolean)
	local islandWorld = roblox.Instance.new("Folder")
	local islandRoot = roblox.Instance.new("Folder")
	islandRoot.Name, islandRoot.Parent = "HubWorld", islandWorld
	local islands, setAttribute = budget.islandGeometry(islandWorld, factions)
	HubTornIslands.build(islandRoot, tornSpecs)
	local beacons = islands:FindFirstChild("Beacons")
	for _, faction in factions do
		local layout = HubLayout.ByFaction[faction.id]
		local model = islands:FindFirstChild(faction.id)
		local top = layout
		if evolved then
			-- HubEvolved.moveIsland: the model is translated once, later stages build at the offset
			local o = HubEvolved.islandOffset(layout)
			local offset = Vector3.new(o.x, o.y, o.z)
			top = HubEvolved.movedIsland(layout)
			setAttribute(model, "EvolvedOffset", offset)
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					d.CFrame = d.CFrame + offset
				end
			end
		end
		for stage = 1, 5 do
			setAttribute(model, "Stage", stage)
			local boxes: { Box } = {}
			local turfBox: Box? = nil
			for _, b in boxesOf(model, "") do
				if b.path == "Content/Turf" then
					-- the turf is the surface, not a standing part
					turfBox = b
				else
					table.insert(boxes, b)
				end
			end
			local pillar = beacons:FindFirstChild(faction.id):FindFirstChild("BeaconPillar")
			table.insert(boxes, makeBox(pillar, "BeaconPillar"))
			local label = `{if evolved then "evolved " else ""}{faction.id} stage {stage}`
			if evolved then
				local crowns = roblox.Instance.new("Folder")
				local target = HubEvolved.crownTarget(model)
				if target then
					for _, b in boxesOf(HubEvolved.buildCrown(crowns, faction, stage, target), "Crown/") do
						table.insert(boxes, b)
					end
				end
			end
			local ground = islandGround(top, turfBox)
			if turfBox then
				-- the turf's rim must rest on the terrain: not over the void, not hovering over the lip
				local t = turfBox :: Box
				for k = 0, 23 do
					local a = k * math.pi / 12
					local x, z = t.pos.X + t.full[2] * 0.98 * math.cos(a), t.pos.Z + t.full[2] * 0.98 * math.sin(a)
					local terrainY = Shape.topY(top, x, z)
					if terrainY == nil or t.hi.Y - terrainY > PLATE_TOLERANCE + 0.04 then
						report(
							"plate",
							label,
							"turf rim",
							string.format(
								"%s: turf rim hangs %s over the terrain at (%.1f, %.1f)",
								label,
								if terrainY
									then string.format("%.2f studs", t.hi.Y - terrainY)
									else "off the island, in the void,",
								x,
								z
							)
						)
						break
					end
				end
			end
			checkTorn(label, top, boxes)
			addScene({ label = label, boxes = boxes, groundAt = ground })
			local centre = Shape.topY(top, top.x, top.z) :: number
			table.insert(plates, {
				label = label,
				terrain = centre - top.y,
				turf = if turfBox then (turfBox :: Box).hi.Y - top.y else nil,
				flat = if stage == 1 then flatSpread(top) else 0,
			})
		end
	end
end
scanIslands(false)
scanIslands(true)

-- Evolved main island -----------------------------------------------------------------------

local grown = HubEvolved.grownIsland()
do
	-- The rim props move out to the new rim, keeping their height above the ground (moveRim).
	local rim = terrainRoot:FindFirstChild("Rim")
	local main = HubLayout.Main
	for _, part in rim:GetChildren() do
		local p = part.CFrame.Position
		local theta = math.atan2(p.Z - main.z, p.X - main.x)
		local grow = Shape.edgeRadius(grown, theta) - Shape.edgeRadius(main, theta)
		local nx, nz = p.X + math.cos(theta) * grow, p.Z + math.sin(theta) * grow
		local oldTop = Shape.topY(main, p.X, p.Z) or p.Y
		local newTop = Shape.topY(grown, nx, nz)
		local onPad = false
		for _, pad in grown.pads do
			if math.sqrt((nx - pad.x) ^ 2 + (nz - pad.z) ^ 2) < pad.flat + pad.blend then
				onPad = true
			end
		end
		if newTop and not onPad then
			part.CFrame = part.CFrame + Vector3.new(nx - p.X, newTop - oldTop, nz - p.Z)
		else
			part.Transparency = 1
		end
	end
	-- the bridges re-shape between the main-island end and the moved landing
	for _, entry in HubLayout.Bridges do
		local model = bridges:FindFirstChild("Bridge_" .. entry.faction)
		local a, b = HubEvolved.bridgeEnds(entry)
		HubEvolved.restyleBridge(model, a, b, roblox.Color3.new(1, 1, 1))
	end
end

local function evolvedFrame(d: any, groundY: number): any
	local p = d.pos
	local position = Vector3.new(p[1], p[2] + groundY, p[3])
	if d.look then
		return roblox.CFrame.lookAt(position, Vector3.new(d.look[1], d.look[2] + groundY, d.look[3]))
	end
	return roblox.CFrame.new(position)
		* roblox.CFrame.Angles(0, math.rad(d.ry or 0), 0)
		* roblox.CFrame.Angles(math.rad(d.rx or 0), 0, math.rad(d.rz or 0))
end

do
	local evolvedBoxes = boxesOf(root, "")
	-- only the original builders' groups (HubWorld.fill, bridges, beacon): the real rim is the moved one
	for _, b in boxesOf(terrainRoot, "") do
		if string.find(b.path, "^Rim/") then
			table.insert(evolvedBoxes, b)
		end
	end
	local garden = roblox.Instance.new("Folder")
	garden.Name = "Garden"
	for _, d in EvolvedSpec.parts do
		if d.group == "crown" or d.client then
			continue
		end
		local part =
			HubEvolved.makePart(d, evolvedFrame(d, HubEvolved.groundHeight(d, grown)), roblox.Color3.new(1, 1, 1))
		part.Parent = garden
	end
	for _, b in boxesOf(garden, "Garden/") do
		table.insert(evolvedBoxes, b)
	end
	local bridgeSet: { [string]: boolean } = {}
	for _, b in evolvedBoxes do
		if string.find(b.path, "^Bridges/") then
			bridgeSet[b.path] = true
		end
	end
	addScene({
		label = "evolved main island",
		boxes = evolvedBoxes,
		groundAt = mainGround(grown),
		skipFloat = function(b: Box): boolean
			return bridgeSet[b.path] == true
		end,
	})
end

-- Extra checks (pt62u): what the scene checks above cannot see ----------------------------------

-- Tilted parts: the lowest point is a corner, not the middle of the footprint. Check all 8 corners
-- against the ground under them (the sample points of checkSunk only reach 90 per cent of the
-- footprint of an upright part).
local function checkTilted(scene: Scene)
	for _, b in scene.boxes do
		if
			not b.visible
			or b.checkSunk == false
			or b.shape == "Ball"
			or b.shape == "Cylinder"
			or b.axes[2].Y > 0.999
		then
			continue
		end
		local worst, at = 0, nil
		for _, sx in { -1, 1 } do
			for _, sy in { -1, 1 } do
				for _, sz in { -1, 1 } do
					local p = b.pos
						+ b.axes[1] * (b.full[1] * sx)
						+ b.axes[2] * (b.full[2] * sy)
						+ b.axes[3] * (b.full[3] * sz)
					local g = scene.groundAt(p.X, p.Z)
					if g and g - p.Y > worst then
						worst, at = g - p.Y, p
					end
				end
			end
		end
		if worst > TOLERANCE and at then
			report(
				"sunk",
				scene.label,
				b.path,
				string.format(
					"%s: a corner of the tilted part is %.2f studs in the ground at %s",
					b.path,
					worst,
					fmt(at)
				)
			)
		end
	end
end

-- Two different assemblies must not share space, however thin the parts (a sign 0.25 thick that
-- overlaps a store, a plank across a bench): visible parts, depth THIN_DEPTH and a fifth of the smaller.
local function checkCross(scene: Scene)
	local boxes = scene.boxes
	for i = 1, #boxes do
		local a = boxes[i]
		if not a.visible or a.shape == "Wedge" then
			continue
		end
		for j = i + 1, #boxes do
			local b = boxes[j]
			if
				b.visible
				and b.shape ~= "Wedge"
				and a.structure ~= b.structure
				and a.lo.X < b.hi.X
				and b.lo.X < a.hi.X
				and a.lo.Y < b.hi.Y
				and b.lo.Y < a.hi.Y
				and a.lo.Z < b.hi.Z
				and b.lo.Z < a.hi.Z
			then
				local depth = satOverlap(a, b)
				if depth >= THIN_DEPTH then
					local small, big = a, b
					if b.volume < a.volume then
						small, big = b, a
					end
					local share = insideFraction(small, big)
					if share >= THIN_SHARE then
						report(
							"overlap",
							scene.label,
							a.path .. " x " .. b.path,
							string.format(
								"%s and %s (two different assemblies) overlap by %.2f studs (%d%% of %s) near %s",
								a.path,
								b.path,
								depth,
								math.floor(share * 100 + 0.5),
								small.path,
								fmt(small.pos)
							)
						)
					end
				end
			end
		end
	end
end

-- Sight lines ---------------------------------------------------------------------------------

-- Does the segment p -> q pass through the box?
local function segmentHits(p: any, q: any, b: Box): boolean
	local d = q - p
	local o = p - b.pos
	local t0, t1 = 0, 1
	for k = 1, 3 do
		local ok, dk = o:Dot(b.axes[k]), d:Dot(b.axes[k])
		local h = b.half[k]
		if math.abs(dk) < 1e-9 then
			if math.abs(ok) > h then
				return false
			end
		else
			local a, c = (-h - ok) / dk, (h - ok) / dk
			if a > c then
				a, c = c, a
			end
			t0, t1 = math.max(t0, a), math.min(t1, c)
			if t0 > t1 then
				return false
			end
		end
	end
	return true
end

-- skipSpawn: the sign is read from its approach only (the gateway plaques; the squad billboard above each
-- gateway is what the spawn reads, AlwaysOnTop), so the spawn viewpoint is not required for it.
type Sign = { name: string, box: Box, normal: any, cf: any, skipSpawn: boolean }

local function signsOf(folder: any): { Sign }
	local out: { Sign } = {}
	for _, inst in folder:GetDescendants() do
		if inst:IsA("BasePart") then
			for _, child in inst:GetChildren() do
				if child:IsA("SurfaceGui") then
					local box = makeBox(inst, pathOf(inst, folder))
					table.insert(out, {
						name = box.path,
						box = box,
						normal = inst.CFrame.LookVector,
						cf = inst.CFrame,
						skipSpawn = inst:GetAttribute("EX_SightFrom") == "approach",
					})
					break
				end
			end
		end
	end
	return out
end

-- Where people read a sign from: straight in front of it at 15 and 30 studs, 12 studs to either
-- side at 30, and the spawn. Eye height 4 (standing) and 9 (the Xbox camera behind and above).
local function sightPoints(sign: Sign, groundAt: (number, number) -> number?, boxes: { Box }): { any }
	local out = {}
	local ground = Vector3.new(sign.box.pos.X, 0, sign.box.pos.Z)
	local right = sign.normal:Cross(Vector3.yAxis)
	local candidates = {}
	for _, d in { 15, 30 } do
		table.insert(candidates, ground + sign.normal * d)
	end
	for _, side in { -12, 12 } do
		table.insert(candidates, ground + sign.normal * 30 + right * side)
	end
	if not sign.skipSpawn then
		table.insert(candidates, Vector3.new(HubLayout.Spawn.x, 0, HubLayout.Spawn.z))
	end
	for _, c in candidates do
		local g = groundAt(c.X, c.Z)
		if g then
			local inside = false
			for _, b in boxes do
				if b.solid and c.Y <= b.hi.Y and pointIn(b, Vector3.new(c.X, b.pos.Y, c.Z)) then
					inside = true
					break
				end
			end
			if not inside then
				for _, eye in { SIGHT_EYE_LOW, SIGHT_EYE_HIGH } do
					table.insert(out, Vector3.new(c.X, g + eye, c.Z))
				end
			end
		end
	end
	return out
end

-- Share of the sign's face (a 5 x 3 grid) that a viewer can see, for each viewpoint; the sign is
-- hidden when the worst viewpoint that looks at its face sees less than SIGHT_MIN.
local function checkSight(scene: Scene, signs: { Sign })
	for _, sign in signs do
		local sb = sign.box
		local worst, worstAt, blocker = 1, nil, nil
		for _, eye in sightPoints(sign, scene.groundAt, scene.boxes) do
			local toEye = eye - sb.pos
			if toEye:Dot(sign.normal) <= 0 or toEye.Magnitude > 130 then
				continue
			end
			local seen, total = 0, 0
			local hitBy: Box? = nil
			for ix = -2, 2 do
				for iy = -1, 1 do
					total += 1
					local target = sb.pos
						+ sign.normal * (sb.full[3] + 0.06)
						+ sb.axes[1] * (ix / 2 * sb.full[1] * 0.9)
						+ sb.axes[2] * (iy * sb.full[2] * 0.8)
					local blocked = false
					for _, o in scene.boxes do
						-- the sign's own assembly never hides it; thin cables and trim do not count
						if o.visible and o.structure ~= sb.structure and o.volume >= SIGHT_MIN_VOLUME then
							if segmentHits(eye, target, o) then
								blocked = true
								hitBy = hitBy or o
								break
							end
						end
					end
					if not blocked then
						seen += 1
					end
				end
			end
			local share = seen / total
			if share < worst then
				worst, worstAt, blocker = share, eye, hitBy
			end
		end
		if worst < SIGHT_MIN and worstAt then
			report(
				"hidden",
				scene.label,
				sign.name,
				string.format(
					"%s: only %d%% of the sign face is visible from %s; %s is in the way",
					sign.name,
					math.floor(worst * 100 + 0.5),
					fmt(worstAt),
					if blocker then (blocker :: Box).path else "something"
				)
			)
		end
	end
end

-- Gateways ------------------------------------------------------------------------------------
-- Each map gateway (HubWorld.gateway) must show its world: from its approach (12 and 24 studs out,
-- 8 studs to each side at 24, eye heights 4 and 9) at least SIGHT_MIN of the opening (the Shimmer,
-- a 5 x 3 grid) is unobstructed. Its own frame counts as an obstruction here; small trim does not.
-- And a corridor GATE_CORRIDOR wide and tall, from the shimmer to GATE_APPROACH studs out, holds no
-- solid part, so a player always walks straight into the queue zone.
local GATE_CORRIDOR = { width = 4, low = 0.6, high = 6.5 }
local GATE_APPROACH = 6

local function gatewaysOf(folder: any): { any }
	local out = {}
	for _, inst in folder:GetDescendants() do
		if inst:IsA("BasePart") and inst:GetAttribute("EX_GatewayView") ~= nil then
			table.insert(out, inst)
		end
	end
	return out
end

local function checkGateways(scene: Scene, shimmers: { any })
	for _, inst in shimmers do
		local name = "Gateway " .. tostring(inst:GetAttribute("EX_GatewayView"))
		local cf, size = inst.CFrame, inst.Size
		local normal = cf.LookVector
		local right = normal:Cross(Vector3.yAxis)
		local base = Vector3.new(cf.Position.X, 0, cf.Position.Z)
		local eyes = {}
		for _, at in
			{ base + normal * 12, base + normal * 24, base + normal * 24 + right * 8, base + normal * 24 - right * 8 }
		do
			local g = scene.groundAt(at.X, at.Z)
			if g then
				for _, eye in { SIGHT_EYE_LOW, SIGHT_EYE_HIGH } do
					table.insert(eyes, Vector3.new(at.X, g + eye, at.Z))
				end
			end
		end
		local worst, worstAt, blocker = 1, nil, nil
		for _, eye in eyes do
			local seen, total = 0, 0
			local hitBy: Box? = nil
			for ix = -2, 2 do
				for iy = -1, 1 do
					total += 1
					local target = cf.Position
						+ normal * (size.Z / 2 + 0.06)
						+ cf.RightVector * (ix * 0.2 * size.X)
						+ cf.UpVector * (iy * 0.35 * size.Y)
					local blocked = false
					for _, o in scene.boxes do
						if o.visible and o.volume >= SIGHT_MIN_VOLUME and segmentHits(eye, target, o) then
							blocked = true
							hitBy = hitBy or o
							break
						end
					end
					if not blocked then
						seen += 1
					end
				end
			end
			if seen / total < worst then
				worst, worstAt, blocker = seen / total, eye, hitBy
			end
		end
		if worst < SIGHT_MIN and worstAt then
			report(
				"gateway",
				scene.label,
				name,
				string.format(
					"%s: only %d%% of the opening is visible from %s; %s is in the way",
					name,
					math.floor(worst * 100 + 0.5),
					fmt(worstAt),
					if blocker then (blocker :: Box).path else "something"
				)
			)
		end
		-- the walk-in corridor
		local ground = scene.groundAt(base.X, base.Z) or 0
		local corridorBlock: Box? = nil
		local d = size.Z / 2 + 0.1
		while d <= GATE_APPROACH and not corridorBlock do
			for _, lx in { -1, -0.5, 0, 0.5, 1 } do
				for _, ly in { GATE_CORRIDOR.low, 2, 3.5, 5, GATE_CORRIDOR.high } do
					local p = Vector3.new(cf.Position.X, ground + ly, cf.Position.Z)
						+ normal * d
						+ right * (lx * GATE_CORRIDOR.width / 2)
					for _, o in scene.boxes do
						if o.solid and pointIn(o, p) then
							corridorBlock = o
							break
						end
					end
					if corridorBlock then
						break
					end
				end
				if corridorBlock then
					break
				end
			end
			d += 0.5
		end
		if corridorBlock then
			report(
				"gateway",
				scene.label,
				name,
				string.format(
					"%s: %s blocks the %d-stud walk-in corridor %.1f studs in front of the opening",
					name,
					(corridorBlock :: Box).path,
					GATE_CORRIDOR.width,
					d
				)
			)
		end
	end
end

-- Scenery -------------------------------------------------------------------------------------
-- The debris chunks and far chunks hang in the void around the main island: a rock must rest on its
-- chunk's terrain core (not be swallowed by it or hover beside it), and no chunk, island or bridge
-- may straddle the main island's horizon, where it reads as half-sunk into the grass.

type Chunk = { x: number, y: number, z: number, core: number }

local function checkDebrisRocks(chunks: { Chunk }, debrisFolder: any)
	for i, c in chunks do
		local model = debrisFolder:FindFirstChild(`Debris{i}`)
		if not model then
			continue
		end
		for _, inst in model:GetChildren() do
			local box = makeBox(inst, `Debris{i}/{inst.Name}`)
			local centre = Vector3.new(c.x, c.y, c.z)
			local n, outside, nearest = 5, 0, math.huge
			for ix = 1, n do
				for iy = 1, n do
					for iz = 1, n do
						local p = box.pos
							+ box.axes[1] * (((ix - 0.5) / n * 2 - 1) * box.full[1])
							+ box.axes[2] * (((iy - 0.5) / n * 2 - 1) * box.full[2])
							+ box.axes[3] * (((iz - 0.5) / n * 2 - 1) * box.full[3])
						local d = (p - centre).Magnitude
						nearest = math.min(nearest, d)
						if d > c.core then
							outside += 1
						end
					end
				end
			end
			local share = outside / (n * n * n)
			if share < ROCK_EXPOSED then
				report(
					"sunk",
					"scenery",
					box.path,
					string.format(
						"%s: only %d%% of the rock shows outside its chunk's %.1f-stud terrain core (buried, reads as part of the island)",
						box.path,
						math.floor(share * 100 + 0.5),
						c.core
					)
				)
			elseif nearest > c.core + ROCK_GAP then
				report(
					"floating",
					"scenery",
					box.path,
					string.format(
						"%s: the rock hovers %.1f studs off its chunk's terrain core",
						box.path,
						nearest - c.core
					)
				)
			end
		end
	end
end

-- Is the point `target` seen from `eye` past the main island's ground (plaza, hills, lip)?
-- The ray must clear the ground by HORIZON_CLEAR degrees of sight, so grazing the crest counts as hidden.
local function seenPast(eye: any, target: any, ground: (number, number) -> number?): boolean
	local d = target - eye
	local flat = math.sqrt(d.X * d.X + d.Z * d.Z)
	local steps = 160
	for i = 1, steps - 1 do
		local t = i / steps
		local x, z = eye.X + d.X * t, eye.Z + d.Z * t
		local g = ground(x, z)
		if g then
			local margin = flat * t * math.tan(math.rad(HORIZON_CLEAR))
			if eye.Y + d.Y * t - g < margin then
				return false
			end
		end
	end
	return true
end

local VIEWERS = {
	{ HubLayout.Spawn.x, HubLayout.Spawn.z },
	{ 0, -50 },
	{ -60, 10 },
	{ 60, 10 },
	{ 0, 90 },
}

-- An object is "half-sunk" when some of its sample points are seen from a viewpoint and others are
-- hidden behind the grass. All hidden or all seen is fine.
local function checkHorizon(name: string, points: { any }, ground: (number, number) -> number?)
	for _, v in VIEWERS do
		local gy = ground(v[1], v[2]) or 0
		for _, eyeH in { SIGHT_EYE_LOW, SIGHT_EYE_HIGH } do
			local eye = Vector3.new(v[1], gy + eyeH, v[2])
			local seen, hidden = 0, 0
			for _, p in points do
				if seenPast(eye, p, ground) then
					seen += 1
				else
					hidden += 1
				end
			end
			if seen > 0 and hidden > 0 then
				report(
					"horizon",
					"horizon",
					name,
					string.format(
						"%s: %d of %d sample points are hidden behind the main island's grass from %s (it reads as half-sunk into the horizon)",
						name,
						hidden,
						seen + hidden,
						fmt(eye)
					)
				)
				return
			end
		end
	end
end

-- Run ---------------------------------------------------------------------------------------

local verbose = false
local dump = false
local selftest = false
for _, a in process.args do
	verbose = verbose or a == "--verbose"
	dump = dump or a == "--dump"
	selftest = selftest or a == "--selftest"
end

if selftest then
	-- Plant one fault of each kind in horror stage 1 and make sure the checks see them.
	local function plant(name: string, size: any, position: any, solid: boolean, rotation: any?): Box
		local part = roblox.Instance.new("Part")
		part.Name, part.Size, part.CanCollide = name, size, solid
		part.CFrame = roblox.CFrame.new(position) * (rotation or roblox.CFrame.new())
		local box = makeBox(part, name)
		box.structure = name
		return box
	end
	for _, scene in scenes do
		if scene.label == "main island" then
			-- a wall across the approach to the gateways (and the spawn's view of the plaza's north side)
			table.insert(scene.boxes, plant("SelftestWall", Vector3.new(60, 40, 2), Vector3.new(0, 20, -40), true))
			-- a crate in the walk-in corridor of the first gateway (outside the wall's reach).
			-- Place it from that gateway's shimmer, so retiring a map and re-spacing the row
			-- still plants the crate in the corridor the check measures.
			local crateAt = Vector3.new(-26, 1.05, -59)
			local firstX: number? = nil
			for _, inst in root:GetDescendants() do
				if inst:IsA("BasePart") and inst:GetAttribute("EX_GatewayView") ~= nil then
					local x = inst.CFrame.Position.X
					if firstX == nil or x < firstX then
						firstX = x
						crateAt = Vector3.new(x, 1.05, inst.CFrame.Position.Z + 3)
					end
				end
			end
			table.insert(scene.boxes, plant("SelftestGateCrate", Vector3.new(2, 2, 2), crateAt, true))
		end
		if scene.label == "horror stage 1" then
			local layout = HubLayout.ByFaction.horror
			local y = layout.y
			table.insert(
				scene.boxes,
				plant("SelftestSunk", Vector3.new(2, 2, 2), Vector3.new(layout.x + 20, y, layout.z), true)
			)
			table.insert(
				scene.boxes,
				plant("SelftestFloating", Vector3.new(2, 2, 2), Vector3.new(layout.x - 20, y + 6, layout.z), false)
			)
			table.insert(
				scene.boxes,
				plant("SelftestOverlapA", Vector3.new(4, 4, 4), Vector3.new(layout.x, y + 12, layout.z + 20), true)
			)
			table.insert(
				scene.boxes,
				plant(
					"SelftestOverlapB",
					Vector3.new(4, 4, 4),
					Vector3.new(layout.x + 1.5, y + 12, layout.z + 20),
					true
				)
			)
			-- a plank tipped 30 degrees with one end in the ground
			table.insert(
				scene.boxes,
				plant(
					"SelftestTilted",
					Vector3.new(8, 0.4, 1),
					Vector3.new(layout.x + 20, y + 1.1, layout.z + 20),
					false,
					roblox.CFrame.Angles(0, 0, math.rad(30))
				)
			)
			-- two thin parts of different assemblies that overlap by 0.15
			table.insert(
				scene.boxes,
				plant("SelftestThinA", Vector3.new(6, 0.3, 6), Vector3.new(layout.x - 20, y + 20, layout.z - 20), false)
			)
			table.insert(
				scene.boxes,
				plant(
					"SelftestThinB",
					Vector3.new(6, 0.3, 6),
					Vector3.new(layout.x - 20, y + 20.15, layout.z - 20),
					false
				)
			)
		end
	end
end

local started = os.clock()
local partTotal = 0
for _, scene in scenes do
	partTotal += #scene.boxes
	checkSunk(scene)
	checkTilted(scene)
	checkFloating(scene)
	checkOverlap(scene)
	checkCross(scene)
end

-- Sight lines to every sign of the main island, and the scenery around it
local extras = 0
for _, scene in scenes do
	if scene.label == "main island" then
		checkSight(scene, signsOf(root))
		checkGateways(scene, gatewaysOf(root))
		extras += 1
	end
end
local function scanScenery(suffix: string, ground: (number, number) -> number?, islandOf: (any) -> any)
	for i, c in debrisList do
		local pts = { Vector3.new(c.x, c.y, c.z) }
		for _, axis in { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis } do
			table.insert(pts, Vector3.new(c.x, c.y, c.z) + axis * c.core)
			table.insert(pts, Vector3.new(c.x, c.y, c.z) - axis * c.core)
		end
		checkHorizon(`debris chunk {i}{suffix}`, pts, ground)
	end
	for i, c in Shape.farChunks(HubLayout) do
		local pts = {}
		for _, r in c.rocks do
			table.insert(pts, Vector3.new(r.x, r.y + r.size * 0.4, r.z))
			table.insert(pts, Vector3.new(r.x, r.y - r.size * 0.4, r.z))
		end
		checkHorizon(`far chunk {i}{suffix}`, pts, ground)
	end
	-- each faction island's plate, toward the main island: the "portal platform" at the horizon
	for _, faction in factions do
		local island = islandOf(HubLayout.ByFaction[faction.id])
		local toMain = math.atan2(HubLayout.Main.z - island.z, HubLayout.Main.x - island.x)
		local pts = {}
		for _, r in { 14, 30, 44 } do
			for _, da in { -1, -0.5, 0, 0.5, 1 } do
				local a = toMain + da
				table.insert(pts, Vector3.new(island.x + r * math.cos(a), island.y + 0.04, island.z + r * math.sin(a)))
			end
		end
		checkHorizon(`{faction.id} island plate{suffix}`, pts, ground)
	end
end

checkDebrisRocks(debrisList, terrainRoot:FindFirstChild("Debris"))
scanScenery("", mainGround(HubLayout.Main), function(island: any): any
	return island
end)
scanScenery(" (evolved hub)", mainGround(grown), function(island: any): any
	return HubEvolved.movedIsland(island)
end)
extras += 1

if selftest then
	-- a rock buried in its chunk's core, and a chunk that straddles the horizon
	local fakeFolder = roblox.Instance.new("Folder")
	local fakeModel = roblox.Instance.new("Model")
	fakeModel.Name, fakeModel.Parent = "Debris1", fakeFolder
	local rock = roblox.Instance.new("Part")
	rock.Name, rock.Size, rock.CFrame, rock.Parent =
		"SelftestRock", Vector3.new(4, 3, 4), roblox.CFrame.new(0, 0, 0), fakeModel
	checkDebrisRocks({ { x = 0, y = 0, z = 0, core = 10 } }, fakeFolder)
	checkHorizon("SelftestChunk", {
		Vector3.new(0, -60, -225),
		Vector3.new(0, 40, -225),
	}, mainGround(HubLayout.Main))
end

-- Plates
for _, plate in plates do
	local surface = if plate.turf then math.max(plate.terrain, plate.turf) else plate.terrain
	if math.abs(surface) > PLATE_TOLERANCE then
		report(
			"plate",
			plate.label,
			"turf",
			string.format(
				"%s: top surface is %.2f studs above the island-local y = 0 the specs are written for (terrain %.2f, turf %s)",
				plate.label,
				surface,
				plate.terrain,
				if plate.turf then string.format("%.2f", plate.turf) else "none"
			)
		)
	end
	if plate.flat > PLATE_TOLERANCE then
		report(
			"plate",
			plate.label,
			"terrain",
			string.format("%s: terrain varies %.2f studs across the stage area", plate.label, plate.flat)
		)
	end
end
do
	local lo, hi = math.huge, -math.huge
	for _, plate in plates do
		local surface = if plate.turf then math.max(plate.terrain, plate.turf) else plate.terrain
		lo, hi = math.min(lo, surface), math.max(hi, surface)
	end
	if hi - lo > PLATE_TOLERANCE then
		report(
			"plate",
			"all islands",
			"stages",
			string.format(
				"top surface differs by %.2f studs between islands and stages (%.2f to %.2f)",
				hi - lo,
				lo,
				hi
			)
		)
	end
end
-- Bridge landings: the deck's end meets the island top.
for _, entry in HubLayout.Bridges do
	local island = HubLayout.ByFaction[entry.faction]
	for _, evolved in { false, true } do
		local top, to = island, entry.to
		if evolved then
			local a, b = HubEvolved.bridgeEnds(entry)
			top, to = HubEvolved.movedIsland(island), { x = b.X, y = b.Y, z = b.Z }
			_ = a
		end
		local surface = Shape.topY(top, to.x, to.z)
		if surface == nil or math.abs(surface - to.y) > PLATE_TOLERANCE then
			report(
				"plate",
				`{if evolved then "evolved " else ""}{entry.faction} landing`,
				"landing",
				string.format(
					"%s bridge ends at y %.2f but the island top is %s",
					entry.faction,
					to.y,
					if surface then string.format("%.2f", surface) else "missing"
				)
			)
		end
	end
	local from = entry.from
	local mainSurface = mainGround(HubLayout.Main)(from.x, from.z)
	if mainSurface == nil or math.abs(mainSurface - from.y) > PLATE_TOLERANCE then
		report(
			"plate",
			`{entry.faction} main landing`,
			"landing",
			`{entry.faction} bridge starts off the main island top`
		)
	end
end

-- A whitelist rule that matches nothing is stale: delete it, so the list cannot rot.
if not selftest then
	for index, rule in WHITELIST do
		if (ruleHits[index] or 0) == 0 then
			report(
				"whitelist",
				"whitelist",
				rule.part,
				`stale whitelist rule ({rule.kind} {rule.scene} {rule.part}) matches nothing`
			)
		end
	end
end

local kinds = { "sunk", "floating", "overlap", "hidden", "horizon", "plate", "whitelist", "gateway" }
local counts: { [string]: number } = {}
for _, f in findings do
	counts[f.kind] = (counts[f.kind] or 0) + 1
end
table.sort(findings, function(a, b)
	if a.kind ~= b.kind then
		return a.kind < b.kind
	end
	if a.scene ~= b.scene then
		return a.scene < b.scene
	end
	return a.text < b.text
end)
print(`hub clipping: {#scenes} scenes, {partTotal} parts checked in {string.format("%.1f", os.clock() - started)}s`)
local shown = 0
for _, f in findings do
	if dump or verbose or shown < 60 then
		print(`FAIL {f.kind} [{f.scene}] {f.text}`)
		shown += 1
	end
end
if #findings > shown then
	print(`... {#findings - shown} more (run with --verbose)`)
end
if verbose then
	for index, rule in WHITELIST do
		print(`whitelist {rule.kind} {rule.scene} {rule.part}: {ruleHits[index] or 0} hit(s) - {rule.reason}`)
	end
end
local summary = {}
for _, kind in kinds do
	table.insert(summary, `{counts[kind] or 0} {kind}`)
end
print(`hub clipping: {table.concat(summary, ", ")}, {#whitelisted} whitelisted`)
if #findings == 0 then
	print("hub clipping OK")
end
process.exit(if #findings == 0 then 0 else 1)
