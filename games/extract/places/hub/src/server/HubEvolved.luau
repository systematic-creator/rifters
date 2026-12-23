--!strict
-- OT-045: the evolved island (docs/hub-world.md section 9). Server-owned geometry, built
-- once, only after the Convergence server (Framework/HubEvolution) flips HubWorld.Evolved.
-- Not to be confused with that module: HubEvolution runs the ritual and sets the
-- attribute; this module (HubEvolved) only turns the hub into the evolved garden.
--
--   * every part comes from Shared/HubEvolvedSpec (pure data, budget: 320 parts, 8 lights)
--   * the main island grows by 25 studs: the same HubTerrainShape island with a larger
--     radius, merged into the existing voxels in 4 chunks (nothing outside it is touched)
--   * each faction island moves 10 per cent closer in world space: its terrain is rewritten
--     at the new place in one WriteVoxels, its HubIslands model is translated by the same
--     offset (HubIslands reads EvolvedOffset for later stages) and its bridge is re-shaped
--     between the same main-island end and the moved landing, as a light bridge
--   * the sequence (about 12 s) plays only when the ritual completes with players present;
--     a server that evolves any other way, or a late joiner, simply gets the final state
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FactionRegistry = require(Shared:WaitForChild("FactionRegistry"))
local HubLayout = require(Shared:WaitForChild("HubLayout"))
local Shape = require(Shared:WaitForChild("HubTerrainShape"))
local Spec = require(Shared:WaitForChild("HubEvolvedSpec"))

local HubEvolved = {}
local VOXEL = Shape.Voxel
local SEAM = 0.14
local SEGMENTS = 10
local DECK_WIDTH, DECK_HEIGHT = 8, 0.6
local started = false

-- Terrain access, swappable in tests: read(box) -> (names[x][y][z], occupancy[x][y][z]);
-- write(box, names, occupancy). A box is { x0, y0, z0, nx, ny, nz } in 4-stud cells.
export type Box = { x0: number, y0: number, z0: number, nx: number, ny: number, nz: number }
HubEvolved.terrainIO = nil :: any

local function region(box: Box): Region3
	local lo = Vector3.new(box.x0, box.y0, box.z0)
	local hi = lo + Vector3.new(box.nx, box.ny, box.nz) * VOXEL
	return Region3.new(lo, hi):ExpandToGrid(VOXEL)
end

local function defaultIO(): any
	local terrain = workspace.Terrain
	return {
		read = function(box: Box): (any, any)
			local mats, occ = terrain:ReadVoxels(region(box), VOXEL)
			local names = {}
			for ix = 1, box.nx do
				local px = {}
				names[ix] = px
				for iy = 1, box.ny do
					local py = {}
					px[iy] = py
					for iz = 1, box.nz do
						py[iz] = (mats[ix][iy][iz] :: Enum.Material).Name
					end
				end
			end
			return names, occ
		end,
		write = function(box: Box, names: any, occ: any)
			local mats = {}
			for ix = 1, box.nx do
				local px = {}
				mats[ix] = px
				for iy = 1, box.ny do
					local py = {}
					px[iy] = py
					for iz = 1, box.nz do
						py[iz] = (Enum.Material :: any)[names[ix][iy][iz]]
					end
				end
			end
			terrain:WriteVoxels(region(box), VOXEL, mats, occ)
		end,
	}
end

local function io(): any
	return HubEvolved.terrainIO or defaultIO()
end

-- Pure geometry --------------------------------------------------------------------------

local function horizontalUnit(from: { number }, to: { number }): (number, number)
	local dx, dz = to[1] - from[1], to[3] - from[3]
	local len = math.sqrt(dx * dx + dz * dz)
	return dx / len, dz / len
end

-- The evolved main island: HubLayout.Main with a 25-stud larger radius (the same noise,
-- hills and pads, so the old surface is unchanged and the ring joins it seamlessly), plus
-- flat pads along each bridge so the deck's first studs keep level ground under them.
function HubEvolved.grownIsland(): any
	local main = HubLayout.Main
	local island = table.clone(main)
	island.radius = main.radius + Spec.Ring.grow
	island.pads = table.clone(main.pads)
	for _, b in HubLayout.Bridges do
		local from = { b.from.x, b.from.y, b.from.z }
		local ux, uz = horizontalUnit(from, { b.to.x, b.to.y, b.to.z })
		for _, along in Spec.Ring.bridgePads do
			table.insert(island.pads, {
				x = b.from.x + ux * along,
				y = b.from.y,
				z = b.from.z + uz * along,
				flat = 8,
				blend = 14,
			})
		end
	end
	return island
end

local function bridgeFor(factionId: string): HubLayout.Bridge?
	for _, b in HubLayout.Bridges do
		if b.faction == factionId then
			return b
		end
	end
	return nil
end

-- How far a faction island moves: 10 per cent of the way to the main island's centre, and
-- down just enough that its (now shorter) bridge stays under the 9-degree slope rule.
function HubEvolved.islandOffset(island: any): { x: number, y: number, z: number }
	local main = HubLayout.Main
	local dx = (main.x - island.x) * Spec.IslandPull
	local dz = (main.z - island.z) * Spec.IslandPull
	local dy = 0
	local b = bridgeFor(island.id)
	if b then
		local hx, hz = b.to.x + dx - b.from.x, b.to.z + dz - b.from.z
		local allowed = math.sqrt(hx * hx + hz * hz) * math.tan(math.rad(Spec.MaxBridgeSlope))
		local rise = b.to.y - b.from.y
		if math.abs(rise) > allowed then
			dy = -(rise - math.sign(rise) * allowed)
		end
	end
	return { x = dx, y = dy, z = dz }
end

function HubEvolved.movedIsland(island: any): any
	local o = HubEvolved.islandOffset(island)
	local moved = table.clone(island)
	moved.x, moved.y, moved.z = island.x + o.x, island.y + o.y, island.z + o.z
	moved.pads = {}
	for _, p in island.pads do
		table.insert(moved.pads, { x = p.x + o.x, y = p.y + o.y, z = p.z + o.z, flat = p.flat, blend = p.blend })
	end
	return moved
end

-- A bridge after the move: the same main-island end, the faction end moved with its island.
function HubEvolved.bridgeEnds(entry: HubLayout.Bridge): (Vector3, Vector3)
	local island = HubLayout.ByFaction[entry.faction]
	local o = if island then HubEvolved.islandOffset(island) else { x = 0, y = 0, z = 0 }
	return Vector3.new(entry.from.x, entry.from.y, entry.from.z),
		Vector3.new(entry.to.x + o.x, entry.to.y + o.y, entry.to.z + o.z)
end

-- Sizes and frames for a light bridge between two ends: HubBridges' exact layout (same
-- part names, same collision), with the rails and posts slimmed to thin Neon.
function HubEvolved.bridgeFrames(a: Vector3, b: Vector3): { [string]: { size: Vector3, cframe: CFrame } }
	local out = {}
	local delta = b - a
	local horizontal = Vector3.new(delta.X, 0, delta.Z)
	local levelFrame = CFrame.lookAt(Vector3.zero, horizontal)
	local side = levelFrame.RightVector
	local riseRoom = math.max(0, horizontal.Magnitude * math.tan(math.rad(8.8)) - math.abs(delta.Y))
	local crown = math.min(0.8, riseRoom / 4)
	local function sample(t: number): Vector3
		return a + delta * t + Vector3.yAxis * (4 * crown * t * (1 - t))
	end
	for i = 1, SEGMENTS do
		local s, f = sample((i - 1) / SEGMENTS), sample(i / SEGMENTS)
		local frame = CFrame.lookAt((s + f) / 2, f)
		out["Deck_" .. i] = {
			size = Vector3.new(DECK_WIDTH, DECK_HEIGHT, (f - s).Magnitude + SEAM),
			cframe = frame - frame.UpVector * (DECK_HEIGHT / 2),
		}
	end
	local rail, post = Spec.BridgeStyle.railSize, Spec.BridgeStyle.postSize
	for pair = 1, SEGMENTS / 2 do
		local s, f = sample((pair - 1) * 2 / SEGMENTS), sample(pair * 2 / SEGMENTS)
		local run = (f - s).Magnitude + SEAM
		local frame = CFrame.lookAt((s + f) / 2, f)
		for _, direction in { -1, 1 } do
			local tag = if direction == -1 then "L" else "R"
			local offset = direction * side * (DECK_WIDTH / 2 - 0.18)
			out["Rail_" .. tag .. pair] = {
				size = Vector3.new(rail, rail, run),
				cframe = frame + offset + Vector3.yAxis * 1.11,
			}
			out["Glow_" .. tag .. pair] = {
				size = Vector3.new(0.10, 0.09, run),
				cframe = frame + offset + Vector3.yAxis * 0.12,
			}
			out["Post_" .. tag .. pair] = {
				size = Vector3.new(post, 1.22, post),
				cframe = CFrame.new(sample((pair * 2 - 1) / SEGMENTS) + offset + Vector3.yAxis * 0.59) * levelFrame,
			}
		end
	end
	return out
end

local function alignedBox(minX: number, maxX: number, minZ: number, maxZ: number, minY: number, maxY: number): Box
	local x0 = math.floor(minX / VOXEL) * VOXEL
	local z0 = math.floor(minZ / VOXEL) * VOXEL
	local y0 = math.floor(minY / VOXEL) * VOXEL
	return {
		x0 = x0,
		y0 = y0,
		z0 = z0,
		nx = math.max(1, math.ceil((maxX - x0) / VOXEL)),
		ny = math.max(1, math.ceil((maxY - y0) / VOXEL)),
		nz = math.max(1, math.ceil((maxZ - z0) / VOXEL)),
	}
end

local function yRange(island: any): (number, number)
	local low = island.y - island.depth - island.spikes - Shape.PadThickness - Shape.MinThickness - VOXEL
	return low, island.y + island.hills + VOXEL
end

-- The ring's 4 chunks: the grown island's bounds split into quadrants around its centre.
function HubEvolved.ringJobs(): { { name: string, box: Box, adds: { any }, clears: { any } } }
	local grown = HubEvolved.grownIsland()
	local b = Shape.bounds(grown)
	local lo, hi = yRange(grown)
	local cx = math.floor(grown.x / VOXEL) * VOXEL
	local cz = math.floor(grown.z / VOXEL) * VOXEL
	local jobs = {}
	for _, q in { { b[1], cx, b[3], cz }, { cx, b[2], b[3], cz }, { b[1], cx, cz, b[4] }, { cx, b[2], cz, b[4] } } do
		table.insert(jobs, {
			name = "Ring" .. (#jobs + 1),
			box = alignedBox(q[1], q[2], q[3], q[4], lo, hi),
			adds = { grown },
			clears = {},
		})
	end
	return jobs
end

-- One faction island's move: a single box over its old and new place.
function HubEvolved.islandJob(island: any): { name: string, box: Box, adds: { any }, clears: { any } }
	local moved = HubEvolved.movedIsland(island)
	local a, b = Shape.bounds(island), Shape.bounds(moved)
	local loA, hiA = yRange(island)
	local loB, hiB = yRange(moved)
	return {
		name = island.id,
		box = alignedBox(
			math.min(a[1], b[1]),
			math.max(a[2], b[2]),
			math.min(a[3], b[3]),
			math.max(a[4], b[4]),
			math.min(loA, loB),
			math.max(hiA, hiB)
		),
		adds = { moved },
		clears = { island },
	}
end

-- Merge islands into voxels read from Terrain (material names). Cells inside an `adds`
-- island take its material (never losing occupancy already there); cells only inside a
-- `clears` island become Air. Everything else - other islands, debris cores - is kept.
-- Returns how many cells changed. Pure.
function HubEvolved.mergeVoxels(box: Box, mats: any, occ: any, adds: { any }, clears: { any }): number
	local changed = 0
	for ix = 1, box.nx do
		local x = box.x0 + (ix - 0.5) * VOXEL
		for iz = 1, box.nz do
			local z = box.z0 + (iz - 0.5) * VOXEL
			local addIsland, top, bottom = nil, 0, 0
			for _, island in adds do
				local t, bt = Shape.column(island, x, z)
				if t and bt then
					addIsland, top, bottom = island, t, bt
					break
				end
			end
			local cleared: { { number } } = {}
			for _, island in clears do
				local t, bt = Shape.column(island, x, z)
				if t and bt then
					table.insert(cleared, { t, bt })
				end
			end
			if addIsland or #cleared > 0 then
				for iy = 1, box.ny do
					local y0 = box.y0 + (iy - 1) * VOXEL
					local o = if addIsland then Shape.occupancy(top, bottom, y0, VOXEL) else 0
					local oldName, oldOcc = mats[ix][iy][iz], occ[ix][iy][iz]
					if o > 0 then
						local y = math.clamp(y0 + VOXEL / 2, bottom + 0.01, top - 0.01)
						local name = Shape.materialIn(addIsland, x, y, z, top, bottom)
						local value = if oldName == "Air" then o else math.max(o, oldOcc)
						if name ~= oldName or value ~= oldOcc then
							mats[ix][iy][iz], occ[ix][iy][iz] = name, value
							changed += 1
						end
					elseif oldName ~= "Air" then
						for _, c in cleared do
							if Shape.occupancy(c[1], c[2], y0, VOXEL) > 0 then
								mats[ix][iy][iz], occ[ix][iy][iz] = "Air", 0
								changed += 1
								break
							end
						end
					end
				end
			end
		end
	end
	return changed
end

local function runJob(job: any): number
	local terrainIO = io()
	local mats, occ = terrainIO.read(job.box)
	local changed = HubEvolved.mergeVoxels(job.box, mats, occ, job.adds, job.clears)
	if changed > 0 then
		terrainIO.write(job.box, mats, occ)
	end
	return changed
end

-- Instances --------------------------------------------------------------------------------

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function factionColor(order: number): Color3
	for _, f in FactionRegistry.all() do
		if f.order == order then
			return rgb(f.booth.accent)
		end
	end
	return Color3.fromRGB(200, 200, 220)
end

local function colorFor(d: any, accent: Color3?): Color3
	if type(d.color) == "table" then
		return rgb(d.color)
	elseif d.color == "accent" then
		return accent or Color3.fromRGB(200, 200, 220)
	end
	local order = tonumber(string.match(tostring(d.color), "^faction:(%d+)$"))
	return factionColor(order or 0)
end

local function frameFor(d: any, origin: CFrame, groundY: number): CFrame
	local p = d.pos
	local position = origin * Vector3.new(p[1], p[2] + groundY, p[3])
	if d.look then
		local l = d.look
		return CFrame.lookAt(position, origin * Vector3.new(l[1], l[2] + groundY, l[3]))
	end
	return CFrame.new(position)
		* CFrame.Angles(0, math.rad(d.ry or 0), 0)
		* CFrame.Angles(math.rad(d.rx or 0), 0, math.rad(d.rz or 0))
end

-- The terrain height a ground-placed descriptor stands on. A flat disc (the flowers) on a hill
-- takes the highest ground under its rim, so its uphill edge is never buried; everything else
-- uses the terrain top at its anchor point.
function HubEvolved.groundHeight(d: any, grown: any): number
	if not d.ground then
		return 0
	end
	local y = Shape.topY(grown, d.ground[1], d.ground[2]) or 0
	if d.shape == "Cylinder" then
		local reach = math.max(d.size[2], d.size[3]) / 2
		for k = 0, 7 do
			local a = k * math.pi / 4
			local edge = Shape.topY(grown, d.ground[1] + math.cos(a) * reach, d.ground[2] + math.sin(a) * reach)
			y = math.max(y, edge or y)
		end
	end
	return y
end

function HubEvolved.makePart(d: any, cframe: CFrame, color: Color3): BasePart
	local part = Instance.new(if d.shape == "Wedge" then "WedgePart" else "Part") :: BasePart
	part.Name = d.name
	part.Size = Vector3.new(d.size[1], d.size[2], d.size[3])
	if d.shape == "Ball" or d.shape == "Cylinder" then
		(part :: Part).Shape = (Enum.PartType :: any)[d.shape]
	end
	part.CFrame = cframe
	part.Color = color
	part.Material = (Enum.Material :: any)[d.material]
	part.Transparency = d.transparency or 0
	part.Anchored = true
	part.CanCollide = d.collide == true
	part.CanQuery = d.collide == true
	part.CanTouch = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if d.glow then
		local light = Instance.new("PointLight")
		light.Name = "Glow"
		light.Color = color
		light.Range = d.glow.range
		light.Brightness = d.glow.brightness
		light.Shadows = false
		light.Parent = part
	end
	return part
end

local function folder(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- Crowns ------------------------------------------------------------------------------------

-- Where a faction's crown sits: on top of its live CrownSocket (not one being dismantled);
-- at stages whose HQ has no socket yet, on top of the island's beacon pillar instead.
function HubEvolved.crownTarget(model: Instance): CFrame?
	for _, d in model:GetDescendants() do
		if d.Name == "CrownSocket" and d:IsA("BasePart") then
			local group = d:FindFirstAncestorWhichIsA("Model")
			if not (group and group:GetAttribute("Dismantle") == true) then
				return CFrame.new(d.CFrame.Position + Vector3.yAxis * (d.Size.Y / 2))
			end
		end
	end
	local pillar = model:FindFirstChild("BeaconPillar", true)
	if pillar and pillar:IsA("BasePart") then
		return CFrame.new(pillar.CFrame.Position + Vector3.yAxis * (pillar.Size.Y / 2 + 0.5))
	end
	local islands = model.Parent
	local beacons = islands and islands:FindFirstChild("Beacons")
	local holder = beacons and beacons:FindFirstChild(model.Name)
	local persistentPillar = holder and holder:FindFirstChild("BeaconPillar")
	if persistentPillar and persistentPillar:IsA("BasePart") then
		local island = HubLayout.ByFaction[model.Name]
		local offset = model:GetAttribute("EvolvedOffset")
		if island and typeof(offset) == "Vector3" then
			-- A deferred attribute signal may not have moved the separate pillar yet.
			local origin = Vector3.new(island.x, island.y, island.z) + offset
			return CFrame.new(origin + Vector3.yAxis * (persistentPillar.Size.Y + 0.5))
		end
		return CFrame.new(persistentPillar.CFrame.Position + Vector3.yAxis * (persistentPillar.Size.Y / 2 + 0.5))
	end
	return nil
end

-- Build (or rebuild) one faction's crown: 6 parts, 10 with the stage-5 halo.
function HubEvolved.buildCrown(parent: Instance, faction: any, stage: number, target: CFrame): Model
	local old = parent:FindFirstChild("Crown_" .. faction.id)
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = "Crown_" .. faction.id
	model:SetAttribute("FactionId", faction.id)
	model:SetAttribute("Stage", stage)
	local accent = rgb(faction.booth.accent)
	for _, d in Spec.Crown.parts do
		if d.halo and stage < 5 then
			continue
		end
		local part = HubEvolved.makePart(d, frameFor(d, target, 0), accent)
		local light = part:FindFirstChild("Glow")
		if light and light:IsA("PointLight") then
			local glow = if stage >= 5 then Spec.Crown.full else Spec.Crown.faint
			light.Range, light.Brightness = glow.range, glow.brightness
		end
		part.Parent = model
	end
	model.Parent = parent
	return model
end

local function refreshCrown(crowns: Instance, model: Instance, faction: any)
	local target = HubEvolved.crownTarget(model)
	if target then
		local stage = math.clamp(tonumber(model:GetAttribute("Stage")) or 1, 1, 5)
		HubEvolved.buildCrown(crowns, faction, stage, target)
	end
end

-- Every faction's crown at its island's current stage (used by build).
function HubEvolved.placeCrowns(crowns: Instance, islands: Instance)
	for _, faction in FactionRegistry.all() do
		local model = islands:FindFirstChild(faction.id)
		if model then
			refreshCrown(crowns, model, faction)
		end
	end
end

-- Keep each crown on its socket as the island changes stage (connected by start).
function HubEvolved.followStages(crowns: Instance, islands: Instance)
	for _, faction in FactionRegistry.all() do
		local model = islands:FindFirstChild(faction.id)
		if not model then
			continue
		end
		local pending = false
		local function later()
			if pending then
				return
			end
			pending = true
			-- after HubIslands' 2-second dismantle, when the new HQ (and socket) stands
			task.delay(2.5, function()
				pending = false
				if crowns.Parent then
					refreshCrown(crowns, model, faction)
				end
			end)
		end
		model:GetAttributeChangedSignal("Stage"):Connect(later)
		model.DescendantAdded:Connect(function(d)
			if d.Name == "CrownSocket" then
				later()
			end
		end)
	end
end

-- The sequence --------------------------------------------------------------------------------

local function carryPlayers(island: any, offset: Vector3)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")
		if character and rootPart and rootPart:IsA("BasePart") then
			local p = rootPart.CFrame.Position
			local horizontal = math.sqrt((p.X - island.x) ^ 2 + (p.Z - island.z) ^ 2)
			if horizontal <= island.radius + 12 and p.Y > island.y - 12 and p.Y < island.y + 90 then
				pcall(function()
					local framework = ServerScriptService:FindFirstChild("Framework")
					local module = framework and framework:FindFirstChild("AntiCheat")
					if module and module:IsA("ModuleScript") then
						(require :: any)(module).allowTeleport(player)
					end
				end)
				character:PivotTo(character:GetPivot() + offset)
			end
		end
	end
end

function HubEvolved.restyleBridge(model: Instance, a: Vector3, b: Vector3, accent: Color3)
	for name, frame in HubEvolved.bridgeFrames(a, b) do
		local part = model:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			part.Size = frame.size
			part.CFrame = frame.cframe
			local kind = string.match(name, "^(%a+)_")
			if kind == "Deck" then
				part.Material = Enum.Material.Glass
				part.Transparency = Spec.BridgeStyle.deckTransparency
				part.Color = accent:Lerp(Color3.new(1, 1, 1), 0.55)
			elseif kind == "Rail" or kind == "Post" then
				part.Material = Enum.Material.Neon
				part.Color = accent
				part.CastShadow = false
			end
		end
	end
	model:SetAttribute("Evolved", true)
end

-- Move one faction island (terrain, buildings, bridge, the players standing on it) in a
-- single frame: nothing yields between the terrain write and the moves.
function HubEvolved.moveIsland(root: Instance, factionId: string)
	local island = HubLayout.ByFaction[factionId]
	if not island then
		return
	end
	local o = HubEvolved.islandOffset(island)
	local offset = Vector3.new(o.x, o.y, o.z)
	runJob(HubEvolved.islandJob(island))
	carryPlayers(island, offset)
	local islands = root:FindFirstChild("Islands")
	local model = islands and islands:FindFirstChild(factionId)
	if model and model:IsA("Model") then
		model:SetAttribute("EvolvedOffset", offset)
		-- a pure world-space translation of every part (what PivotTo(pivot + offset) does)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.CFrame = d.CFrame + offset
			end
		end
		local all: { Instance } = model:GetDescendants()
		table.insert(all, model)
		for _, m in all do
			if m:IsA("Model") then
				pcall(function()
					m.WorldPivot = m.WorldPivot + offset
				end)
			end
		end
	end
	local bridges = root:FindFirstChild("Bridges")
	local bridge = bridges and bridges:FindFirstChild("Bridge_" .. factionId)
	local entry = bridgeFor(factionId)
	if bridge and entry then
		local faction = FactionRegistry.get(factionId)
		local accent = if faction then rgb(faction.booth.accent) else Color3.fromRGB(172, 172, 178)
		local a, b = HubEvolved.bridgeEnds(entry)
		HubEvolved.restyleBridge(bridge, a, b, accent)
	end
end

-- The rim rocks and bushes move out to the new rim, keeping their height above the ground;
-- the few that would land on a bridge pad are hidden instead.
local function moveRim(grown: any)
	local terrainRoot = workspace:FindFirstChild("HubTerrain")
	local rim = terrainRoot and terrainRoot:FindFirstChild("Rim")
	if not rim then
		return
	end
	local main = HubLayout.Main
	for _, part in rim:GetChildren() do
		if not part:IsA("BasePart") then
			continue
		end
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
			part.CanCollide = false
			part.CanQuery = false
		end
	end
end

-- Build the evolved hub. Returns nil (and builds nothing) until HubWorld.Evolved is true;
-- a second call returns the first build. `sequence` plays the ~12 s transformation.
function HubEvolved.build(root: Instance?, sequence: boolean?): Folder?
	local world = root or workspace:FindFirstChild("HubWorld")
	if not world or world:GetAttribute("Evolved") ~= true then
		return nil
	end
	local existing = world:FindFirstChild("Evolved")
	if existing and existing:IsA("Folder") then
		return existing
	end
	local out = Instance.new("Folder")
	out.Name = "Evolved"
	out:SetAttribute("Sequence", sequence == true)
	out.Parent = world -- first, so a call while the sequence plays finds it
	local t0 = os.clock()
	local function at(seconds: number)
		if sequence then
			local wait = seconds - (os.clock() - t0)
			if wait > 0 then
				task.wait(wait)
			end
		end
	end

	-- 1. The Tree of Light rises out of the plinth (server tween, 3 s).
	local tree = folder(out, "TreeOfLight")
	local drop = Spec.TrunkTop + 12
	for _, d in Spec.groups.tree do
		local final = frameFor(d, CFrame.identity, 0)
		local part = HubEvolved.makePart(d, if sequence then final - Vector3.yAxis * drop else final, colorFor(d))
		part.Parent = tree
		if sequence then
			TweenService:Create(
				part,
				TweenInfo.new(Spec.Sequence.treeRise, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ CFrame = final }
			):Play()
		end
	end

	-- 2. The terrain ring, in 4 chunks, and the rim props on its new edge.
	local grown = HubEvolved.grownIsland()
	for _, job in HubEvolved.ringJobs() do
		runJob(job)
		task.wait()
	end
	moveRim(grown)

	-- 3. Crystals, flowers and veins pop in as a wave from the Beacon.
	at(Spec.Sequence.waveStart)
	local wave = {}
	for _, group in { "crystal", "flower", "vein" } do
		for _, d in Spec.groups[group] do
			table.insert(wave, d)
		end
	end
	local garden = folder(out, "Garden")
	for i, batch in Spec.waveBatches(Spec.waveOrder(wave)) do
		if sequence and i > 1 then
			task.wait(Spec.Wave.tick)
		end
		for _, d in batch do
			HubEvolved.makePart(d, frameFor(d, CFrame.identity, HubEvolved.groundHeight(d, grown)), colorFor(d)).Parent =
				garden
		end
	end

	-- 4. The faction islands slide in, one after another.
	at(Spec.Sequence.islandsStart)
	for order, island in HubLayout.Factions do
		if order > 1 then
			task.wait(if sequence then Spec.Sequence.islandGap else 0) -- each island in its own frame
		end
		HubEvolved.moveIsland(world, island.id)
	end

	-- 5. Crowns on every HQ, kept on the socket as the islands grow.
	at(Spec.Sequence.crowns)
	local crowns = folder(out, "Crowns")
	local islands = world:FindFirstChild("Islands")
	if islands then
		HubEvolved.placeCrowns(crowns, islands)
	end
	out:SetAttribute("Done", true)
	return out
end

-- Called once from Main.server.luau after the Convergence server has started.
function HubEvolved.start()
	if started then
		return
	end
	started = true
	local world = workspace:FindFirstChild("HubWorld")
	if not world then
		warn("[HubEvolved] HubWorld missing; the evolved island cannot be built")
		return
	end
	local function run(sequence: boolean)
		local out = HubEvolved.build(world, sequence)
		local crowns = out and out:FindFirstChild("Crowns")
		local islands = world:FindFirstChild("Islands")
		if crowns and islands then
			HubEvolved.followStages(crowns, islands)
		end
	end
	if world:GetAttribute("Evolved") == true then
		task.spawn(run, false)
		return
	end
	local connection: RBXScriptConnection
	connection = world:GetAttributeChangedSignal("Evolved"):Connect(function()
		if world:GetAttribute("Evolved") == true then
			connection:Disconnect()
			-- the full sequence only when a ritual just completed here (progress shows 1)
			task.spawn(run, world:GetAttribute("RitualProgress") == 1)
		end
	end)
end

return HubEvolved
