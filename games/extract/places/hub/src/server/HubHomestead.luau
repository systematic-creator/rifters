--!strict
-- Homestead Isle (OT-184; docs/base_plots.md section 2, hub_redesign.md section 8): where every
-- player's base appears. A terrain isle south of the plaza (HubLayout.Homestead), a plank bridge
-- from behind the vault, 14 empty plot slots on a ring and a small commons in the middle.
--
-- Each slot is a Model "Slot_NN" with a thin base plate (attribute `ex_plot_slot` = its index,
-- for OT-185 plot assignment and the plot state attribute OT-187 reads), a low border and a name
-- sign carrying the slot's "Claim" / "Visit" ProximityPrompt. The prompt stays off until OT-185
-- hands slots out (it sets the owner and turns it on). Plots themselves are drawn on the client
-- (OT-187): the server builds no bases.
--
-- Budget (tools/hub_budget.luau, Homestead group): 200 parts or fewer (6 per slot, the bridge 40
-- or fewer, the commons 60 or fewer), 0 lights, 0 emitters, nothing transparent. Primitives only.
-- `build` uses only what the hub tools' sandbox gives (no task, pcall or os); the terrain is
-- written only where a real Terrain exists.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HubLayout = require(Shared:WaitForChild("HubLayout"))
local Shape = require(Shared:WaitForChild("HubTerrainShape"))

local HubHomestead = {}

HubHomestead.SlotAttribute = "ex_plot_slot"
HubHomestead.OwnerAttribute = "ex_plot_owner" -- set by OT-185, read by the plot board
HubHomestead.Caps = { slotParts = 6, bridgeParts = 40, commonsParts = 60, parts = 200 }

local H = HubLayout.Homestead

local PLANK = Color3.fromRGB(122, 92, 62)
local RAIL = Color3.fromRGB(96, 70, 46)
local BORDER = Color3.fromRGB(150, 138, 112)
local PLOT = Color3.fromRGB(104, 112, 78)
local SIGN = Color3.fromRGB(176, 150, 108)
local STONE = Color3.fromRGB(128, 126, 120)
local WOOD = Color3.fromRGB(110, 82, 56)
local LAMP = Color3.fromRGB(255, 214, 150)

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function folder(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- The walkable top under (x, z): the isle, else the main island (the bridge's far end).
function HubHomestead.groundAt(x: number, z: number): number?
	return Shape.topY(H.isle, x, z) or Shape.topY(HubLayout.Main, x, z)
end

-- The heights of the bridge's two ends: each end sits on the highest ground under the deck
-- across its width (over the main island's rim and on the isle), so no plank sinks.
function HubHomestead.bridgeEnds(): (number, number)
	local b = H.bridge
	local fromY, toY = -math.huge, -math.huge
	local dz = b.to.z - b.from.z
	for i = 0, 40 do
		local z = b.from.z + dz * i / 40
		for _, dx in { -b.width / 2, 0, b.width / 2 } do
			local main = Shape.topY(HubLayout.Main, b.from.x + dx, z)
			if main then
				fromY = math.max(fromY, main)
			end
		end
	end
	for _, dx in { -b.width / 2, 0, b.width / 2 } do
		for _, dzz in { -1, 0, 1 } do
			local isle = Shape.topY(H.isle, b.to.x + dx, b.to.z + dzz)
			if isle then
				toY = math.max(toY, isle)
			end
		end
	end
	return (if fromY > -math.huge then fromY else b.from.y) + 0.05, (if toY > -math.huge then toY else b.to.y) + 0.05
end

local function signText(parent: Instance, text: string)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Text"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = parent
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Color3.fromRGB(40, 30, 20)
	label.Parent = gui
end

-- The plank bridge: planks laid end to end on the slope, two rails and four end posts.
local function buildBridge(root: Instance): Folder
	local f = folder(root, "Bridge")
	local b = H.bridge
	local fromY, toY = HubHomestead.bridgeEnds()
	local a = Vector3.new(b.from.x, fromY, b.from.z)
	local c = Vector3.new(b.to.x, toY, b.to.z)
	local span = c - a
	local length = span.Magnitude
	local planks = 14
	local step = length / planks
	-- level planks, each a small step (about 0.35 studs) below the last: the deck descends gently
	-- and every plank's underside clears the ground under it
	local flat = Vector3.new(span.X, 0, span.Z)
	for i = 1, planks do
		local mid = a + flat * ((i - 0.5) / planks)
		local y = fromY + (toY - fromY) * (i - 1) / (planks - 1)
		local at = Vector3.new(mid.X, y, mid.Z)
		local cf = CFrame.lookAt(at, at + flat) * CFrame.new(0, 0.3, 0)
		part(f, `Plank{i}`, Vector3.new(b.width, 0.6, step + 0.05), cf, PLANK, Enum.Material.WoodPlanks)
	end
	-- the rails in 7 segments a side (one per two planks), so each follows the deck closely
	local segments = 7
	for side = -1, 1, 2 do
		local offset = (b.width / 2 - 0.3) * side
		local tag = if side < 0 then "L" else "R"
		for k = 1, segments do
			local mid = a + span * ((k - 0.5) / segments)
			local cf = CFrame.lookAt(mid, mid + span) * CFrame.new(offset, 2.6, 0)
			part(f, `Rail{tag}{k}`, Vector3.new(0.4, 0.4, length / segments), cf, RAIL, Enum.Material.Wood)
		end
		for e = 0, 1 do
			local at = if e == 0 then a + span.Unit * 0.6 else c - span.Unit * 0.6
			local post = CFrame.lookAt(at, at + span) * CFrame.new(offset, 1.45, 0)
			part(f, `Post{tag}{e + 1}`, Vector3.new(0.6, 2.9, 0.6), post, RAIL, Enum.Material.Wood)
		end
	end
	return f
end

-- One slot: base plate (the slot part), a low border of 4 strips and the name sign with its prompt.
local function buildSlot(root: Instance, slot: any): Model
	local m = Instance.new("Model")
	m.Name = string.format("Slot_%02d", slot.index)
	local size = H.slotSize
	local y = HubHomestead.groundAt(slot.x, slot.z) or slot.y
	local base = CFrame.new(slot.x, y, slot.z) * CFrame.Angles(0, math.rad(slot.yaw), 0)
	local plate =
		part(m, "Base", Vector3.new(size, 0.2, size), base * CFrame.new(0, 0.1, 0), PLOT, Enum.Material.Ground)
	plate.CanQuery = true
	plate:SetAttribute(HubHomestead.SlotAttribute, slot.index)
	plate:SetAttribute("ex_plot_size", size)
	plate:SetAttribute("ex_plot_height", H.slotHeight)
	m:SetAttribute(HubHomestead.SlotAttribute, slot.index)
	local half = size / 2 - 0.4
	local strip = Vector3.new(size, 0.5, 0.8)
	part(m, "BorderFront", strip, base * CFrame.new(0, 0.45, -half), BORDER, Enum.Material.Cobblestone)
	part(m, "BorderBack", strip, base * CFrame.new(0, 0.45, half), BORDER, Enum.Material.Cobblestone)
	local side = Vector3.new(0.8, 0.5, size - 1.6)
	part(m, "BorderLeft", side, base * CFrame.new(-half, 0.45, 0), BORDER, Enum.Material.Cobblestone)
	part(m, "BorderRight", side, base * CFrame.new(half, 0.45, 0), BORDER, Enum.Material.Cobblestone)
	-- the sign stands just inside the front border, facing the commons (local -z)
	local sign = part(
		m,
		"Sign",
		Vector3.new(4, 2.4, 0.3),
		base * CFrame.new(-size / 2 + 4, 1.4, -half + 1.2), -- its Front face (local -z) to the commons
		SIGN,
		Enum.Material.WoodPlanks
	)
	signText(sign, `Plot {slot.index}`)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PlotPrompt"
	prompt.ActionText = "Claim"
	prompt.ObjectText = `Plot {slot.index}`
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX -- Controls.PromptGamepadKey
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false -- OT-185 turns it on ("Claim" a free slot, "Visit" someone's)
	prompt.Parent = sign
	m.PrimaryPart = plate
	m.Parent = root
	return m
end

-- The commons: a paved disc, a signpost with three arms, the plot board, four benches and four
-- unlit lamp posts (a Neon head each; the isle adds no lights).
local function buildCommons(root: Instance): Folder
	local f = folder(root, "Commons")
	local c = H.commons
	local y = HubHomestead.groundAt(c.x, c.z) or c.y
	local centre = CFrame.new(c.x, y, c.z)
	local disc = part(
		f,
		"Paving",
		Vector3.new(0.2, 28, 28),
		centre * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.rad(90)),
		STONE,
		Enum.Material.Cobblestone
	)
	disc.Shape = Enum.PartType.Cylinder
	-- the signpost in the middle
	part(f, "SignpostPole", Vector3.new(0.8, 9, 0.8), centre * CFrame.new(0, 4.5, 0), WOOD, Enum.Material.Wood)
	local arms: { { text: string, yaw: number } } = {
		{ text = "To the plaza", yaw = 180 },
		{ text = "Plots 1-7", yaw = 90 },
		{ text = "Plots 8-14", yaw = -90 },
	}
	for i, arm in arms do
		local board = part(
			f,
			`SignpostArm{i}`,
			Vector3.new(4.4, 1, 0.25),
			centre * CFrame.Angles(0, math.rad(arm.yaw), 0) * CFrame.new(2.4, 7.6 - i * 1.3, 0),
			SIGN,
			Enum.Material.WoodPlanks
		)
		signText(board, arm.text)
	end
	-- the plot board: who is where (OT-185 fills the owners in)
	local boardAt = centre * CFrame.new(0, 0, -9) -- on the bridge side, facing arrivals
	part(f, "BoardLegL", Vector3.new(0.5, 5, 0.5), boardAt * CFrame.new(-2.6, 2.5, 0), WOOD, Enum.Material.Wood)
	part(f, "BoardLegR", Vector3.new(0.5, 5, 0.5), boardAt * CFrame.new(2.6, 2.5, 0), WOOD, Enum.Material.Wood)
	local board = part(
		f,
		"PlotBoard",
		Vector3.new(5.6, 3.2, 0.3),
		boardAt * CFrame.new(0, 3.4, -0.4), -- its Front face (-z) toward the bridge
		SIGN,
		Enum.Material.WoodPlanks
	)
	board:SetAttribute("ex_plot_board", true)
	signText(board, "Homestead Isle\n14 plots")
	-- four benches around the disc (seat and two legs)
	for i = 0, 3 do
		local at = centre * CFrame.Angles(0, math.rad(45 + i * 90), 0) * CFrame.new(0, 0, 11)
		part(
			f,
			`Bench{i + 1}Seat`,
			Vector3.new(5, 0.4, 1.6),
			at * CFrame.new(0, 1.6, 0),
			WOOD,
			Enum.Material.WoodPlanks
		)
		part(f, `Bench{i + 1}LegL`, Vector3.new(0.4, 1.4, 1.4), at * CFrame.new(-2, 0.7, 0), STONE, Enum.Material.Slate)
		part(f, `Bench{i + 1}LegR`, Vector3.new(0.4, 1.4, 1.4), at * CFrame.new(2, 0.7, 0), STONE, Enum.Material.Slate)
	end
	-- four lamp posts at the disc's edge (Neon heads, no Light objects)
	for i = 0, 3 do
		local at = centre * CFrame.Angles(0, math.rad(i * 90), 0) * CFrame.new(0, 0, 13)
		part(f, `Lamp{i + 1}Post`, Vector3.new(0.5, 6, 0.5), at * CFrame.new(0, 3, 0), RAIL, Enum.Material.Metal)
		part(f, `Lamp{i + 1}Head`, Vector3.new(1, 1, 1), at * CFrame.new(0, 6.5, 0), LAMP, Enum.Material.Neon)
	end
	-- the path from the bridge into the commons, through the gap between plots 1 and 14
	local b = H.bridge
	local startZ = b.to.z
	local endZ = c.z - 14
	local pathY = HubHomestead.groundAt(c.x, (startZ + endZ) / 2) or y
	part(
		f,
		"Path",
		Vector3.new(5, 0.2, endZ - startZ),
		CFrame.new(b.to.x, pathY + 0.1, (startZ + endZ) / 2),
		STONE,
		Enum.Material.Pebble
	)
	return f
end

-- The isle's terrain, written on the hub's terrain grid (HubTerrain chunks). Any other island
-- whose bounds reach a chunk is written into it again, from the same pure shape, so a chunk
-- never erases a neighbour. Pure part: the chunk list.
function HubHomestead.chunks(chunkSize: number, gridOrigin: number): { any }
	local isle = H.isle
	local b = Shape.bounds(isle)
	local list = {}
	for i = math.floor((b[1] - gridOrigin) / chunkSize), math.floor((b[2] - gridOrigin) / chunkSize) do
		for k = math.floor((b[3] - gridOrigin) / chunkSize), math.floor((b[4] - gridOrigin) / chunkSize) do
			local x0, z0 = gridOrigin + i * chunkSize, gridOrigin + k * chunkSize
			local islands = { isle }
			for _, other in HubLayout.Islands do
				local ob = Shape.bounds(other)
				if ob[1] < x0 + chunkSize and ob[2] > x0 and ob[3] < z0 + chunkSize and ob[4] > z0 then
					table.insert(islands, other)
				end
			end
			table.insert(list, { x0 = x0, z0 = z0, islands = islands, main = false, distance = 0 })
		end
	end
	return list
end

local function writeTerrain(terrain: Terrain, HubTerrain: any)
	local voxel = Shape.Voxel
	for _, chunk in HubHomestead.chunks(HubTerrain.ChunkSize, HubTerrain.GridOrigin) do
		local v = HubTerrain.voxels(chunk)
		if v then
			for _, plane in v.materials do
				for _, line in plane do
					for iz, name in line do
						line[iz] = (Enum.Material :: any)[name]
					end
				end
			end
			local size = HubTerrain.ChunkSize
			local region = Region3.new(
				Vector3.new(chunk.x0, v.yMin, chunk.z0),
				Vector3.new(chunk.x0 + size, v.yMax, chunk.z0 + size)
			)
			terrain:WriteVoxels(region:ExpandToGrid(voxel), voxel, v.materials, v.occupancy)
		end
		task.wait()
	end
end

-- Builds the isle under `root` (HubWorld). Returns the Homestead folder.
function HubHomestead.build(root: Instance): Folder
	local f = folder(root, "Homestead")
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		writeTerrain(terrain, require(script.Parent:WaitForChild("HubTerrain")) :: any)
	end
	buildBridge(f)
	local slots = folder(f, "Slots")
	for _, slot in H.slots do
		buildSlot(slots, slot)
	end
	buildCommons(f)
	return f
end

return HubHomestead
