--!strict
-- Raid minimap and full map (OT-298, Bible rev 42 D172). Display only: everything drawn
-- here is replicated state (the map's parts, tagged rift and evac zones, enemy models and
-- their state attributes, the Rifter's open contracts), and nothing changes gameplay. The
-- rules (projection, Wits ping radius, selective quest markers, regions and locks) are in
-- shared/MapView.luau, tested by the ot-298 spec.
--
--   * Minimap: a small semi-transparent square on the left, under the quest tracker and
--     above the touch thumbstick, north-up and centred on the Rifter. It draws a sampled
--     top-down layout of nearby floors and walls, pointers to rifts and evac points (glyphs
--     and short names, not colour alone), opted-in quest markers, Rift Challenge markers
--     (rarity colour plus shape glyph and label, OT-312), and dots for enemies the
--     Rifter's Wits reach (nearby, or a little further when they are chasing or attacking).
--   * Full map: tap the minimap, press M, or hold RB and click the right stick. Region names,
--     borders (a "Locked" label on a locked region), evac points and rifts, opted-in quest
--     markers, Rift Challenge markers and the Rifter. B, M, the Close button or the same
--     input closes it.
local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ItemDb = require(Shared:WaitForChild("ItemDb"))
local MapView = require(Shared:WaitForChild("MapView"))
local RiftChallenges = require(Shared:WaitForChild("RiftChallenges"))
local Markers = require(Shared:WaitForChild("Markers"))
local SafeArea = require(Shared:WaitForChild("SafeArea"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local InputMode = require(Shared:WaitForChild("InputMode"))

local Device = require(script.Parent.Device)
local Nav = require(script.Parent.Nav)
local Ui = require(script.Parent.Ui)

local MapClient = {}

MapClient.Panel = "raid_map"
MapClient.KeyAction = "EX_MapKey"
MapClient.PadAction = "EX_MapPad"
MapClient.Key = Enum.KeyCode.M
MapClient.RefreshSeconds = 0.25
MapClient.TrackerClear = 5 * 22 + 16 -- the quest tracker's tallest card (5 lines), in pixels

local requireByName: (any) -> any = require :: any

type Shape = { x: number, z: number, sx: number, sz: number, rot: number, wall: boolean }
type Poi = {
	kind: string,
	name: string,
	part: BasePart,
	rarity: string?,
	shape: string?,
	glyph: string?,
	active: boolean?,
}

local started = false

-- The map's layout, sampled once: footprints of the larger collidable parts.
local function sampleLayout(root: Instance): { Shape }
	local out: { Shape } = {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and d.CanCollide and d.Transparency < 0.9 then
			local s = d.Size
			local foot = math.max(s.X, s.Z)
			if foot >= MapView.LayoutMinFootprint then
				local _, yaw, _ = d.CFrame:ToEulerAnglesYXZ()
				table.insert(out, {
					x = d.Position.X,
					z = d.Position.Z,
					sx = s.X,
					sz = s.Z,
					rot = -math.deg(yaw),
					wall = s.Y >= MapView.WallHeight,
				})
				if #out >= 6000 then
					break -- a cap: the layout stays cheap on any map
				end
			end
		end
	end
	return out
end

-- Region inputs from the built map: workspace.Map.Regions.<id> folders, measured. A map with
-- no Regions folder is one region (the map itself).
local function measure(folder: Instance): MapView.Bounds?
	local b: MapView.Bounds? = nil
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") and d.Size.X < 2000 and d.Size.Z < 2000 then
			local p, s = d.Position, d.Size
			local hx, hz = s.X / 2, s.Z / 2
			if b == nil then
				b = { minX = p.X - hx, minZ = p.Z - hz, maxX = p.X + hx, maxZ = p.Z + hz }
			else
				local o = b :: MapView.Bounds
				o.minX, o.minZ = math.min(o.minX, p.X - hx), math.min(o.minZ, p.Z - hz)
				o.maxX, o.maxZ = math.max(o.maxX, p.X + hx), math.max(o.maxZ, p.Z + hz)
			end
		end
	end
	return b
end

function MapClient.start(raidHud: ScreenGui?)
	if started then
		return
	end
	started = true
	local player = Players.LocalPlayer
	local mapRoot = workspace:WaitForChild("Map", 30)
	if not mapRoot then
		return -- no map: nothing to draw
	end
	local layout = sampleLayout(mapRoot)
	local mapName = ""

	-- Regions (names from RiftInfo or the id; locks from the rifts' replicated RiftState).
	local regionInputs: { MapView.RegionInput } = {}
	local regionFolder = mapRoot:FindFirstChild("Regions")
	if regionFolder then
		for _, f in regionFolder:GetChildren() do
			local b = measure(f)
			if b then
				table.insert(regionInputs, { id = f.Name, bounds = b })
			end
		end
	end
	if #regionInputs == 0 then
		local b = measure(mapRoot)
		if b then
			table.insert(regionInputs, { id = "map", bounds = b })
		end
	end

	-- The rarity colour for a challenge marker (the colour-blind palette when
	-- that setting is on), like RiftChallengeClient draws the rift itself.
	local function challengeColour(rarity: string): Color3
		local colorblind = type(Device.settings) == "table" and (Device.settings :: any).colorblindMarkers == true
		local palette: any = if colorblind then ItemDb.RaritiesColorblind else ItemDb.Rarities
		local entry = palette[rarity] or ItemDb.Rarities.common
		local c = entry.color
		return Color3.fromRGB(c[1], c[2], c[3])
	end

	-- Points of interest: evac (EX_Extract) and rift points (EX_RiftPoint), tagged zones,
	-- plus Rift Challenges (EX_RiftChallenge) that are waiting or running. Challenges
	-- come last so evac and rift pointers keep priority under the pointer cap.
	local function pois(): { Poi }
		local out: { Poi } = {}
		for _, p in CollectionService:GetTagged(Markers.Tags.Extract) do
			if p:IsA("BasePart") then
				local n = p:GetAttribute("ExtractName")
				table.insert(out, { kind = "evac", name = if type(n) == "string" then n else "Evac", part = p })
			end
		end
		for _, p in CollectionService:GetTagged(Markers.Tags.RiftPoint) do
			if p:IsA("BasePart") then
				local n = p:GetAttribute(Markers.RiftAttributes.RiftName)
				table.insert(out, { kind = "rift", name = if type(n) == "string" then n else "Rift", part = p })
			end
		end
		for _, p in CollectionService:GetTagged("EX_RiftChallenge") do
			if p:IsA("BasePart") then
				local marker = MapView.challengeMarker(
					p:GetAttribute("RiftState"),
					p:GetAttribute("RiftRarity"),
					p:GetAttribute("RiftLabel")
				)
				if marker then
					-- the shape comes from RiftChallenges.Look, so the marker and
					-- the floating rift itself always agree (never colour alone)
					local look = RiftChallenges.Look[marker.rarity]
					table.insert(out, {
						kind = "challenge",
						name = marker.label,
						part = p,
						rarity = marker.rarity,
						shape = if look then look.shape else marker.shape,
						glyph = marker.glyph,
						active = marker.active,
					})
				end
			end
		end
		return out
	end
	-- A region's lock from its rifts (MapView.lockedFromRifts).
	local function unlockState(): { [string]: boolean }
		local byRegion: { [string]: { { state: any, sealedLeft: any } } } = {}
		for _, p in CollectionService:GetTagged(Markers.Tags.RiftPoint) do
			if p:IsA("BasePart") then
				local regionId: string? = nil
				for _, r in regionInputs do
					local b = r.bounds :: MapView.Bounds
					local at = p.Position
					if at.X >= b.minX and at.X <= b.maxX and at.Z >= b.minZ and at.Z <= b.maxZ then
						regionId = r.id
						break
					end
				end
				if regionId then
					byRegion[regionId] = byRegion[regionId] or {}
					table.insert(
						byRegion[regionId],
						{ state = p:GetAttribute("RiftState"), sealedLeft = p:GetAttribute("RiftSealedLeft") }
					)
				end
			end
		end
		local out: { [string]: boolean } = {}
		for id, list in byRegion do
			local locked = MapView.lockedFromRifts(list)
			if locked ~= nil then
				out[id] = not locked
			end
		end
		return out
	end
	local function regionList(): { MapView.Region }
		local named: { MapView.RegionInput } = {}
		for _, r in regionInputs do
			local name = if r.id == "map" and mapName ~= "" then mapName else nil
			table.insert(named, { id = r.id, name = name, bounds = r.bounds })
		end
		return MapView.regions(named, unlockState())
	end

	-- Opted-in quest markers: contracts are read like the quest tracker does.
	local contracts: { [string]: any } = {}
	pcall(function()
		local folder = Shared:WaitForChild("Quests"):FindFirstChild("contracts")
		for _, m in if folder then folder:GetChildren() else {} do
			if m:IsA("ModuleScript") then
				local ok, pool = pcall(requireByName, m)
				if ok and type(pool) == "table" and not pool.testOnly and type(pool.contracts) == "table" then
					for _, c in pool.contracts do
						if type(c) == "table" and type(c.id) == "string" then
							contracts[c.id] = c
						end
					end
				end
			end
		end
	end)
	local QuestTracker: any = nil
	pcall(function()
		QuestTracker = requireByName(script.Parent.QuestTracker)
	end)
	local function questMarkers(): { MapView.QuestMarker }
		if not QuestTracker then
			return {}
		end
		local zones: { [string]: { x: number, z: number } } = {}
		for _, a in CollectionService:GetTagged(Markers.QuestTags.Zone) do
			local id = a:GetAttribute("ZoneId")
			if type(id) == "string" and a:IsA("Attachment") then
				local at = a.WorldPosition
				zones[id] = { x = at.X, z = at.Z }
			end
		end
		local ok, entries = pcall(QuestTracker.parse, player:GetAttribute(QuestTracker.Attribute))
		return MapView.questMarkers(if ok then entries else {}, contracts, zones)
	end

	-- Enemies: mob models (MobId / MobState) and killers (EX_Killer / State).
	local mobs: { [Model]: boolean } = {}
	local function watch(inst: Instance)
		if inst:IsA("Model") and inst:GetAttribute("MobId") ~= nil then
			mobs[inst] = true
		end
	end
	workspace.DescendantAdded:Connect(watch)
	workspace.DescendantRemoving:Connect(function(inst)
		if inst:IsA("Model") then
			mobs[inst] = nil
		end
	end)
	for _, inst in workspace:GetDescendants() do
		watch(inst)
	end
	local function enemies(): { { x: number, z: number, state: any } }
		local out = {}
		for m in mobs do
			local root = m.PrimaryPart
			if root and m.Parent then
				table.insert(out, { x = root.Position.X, z = root.Position.Z, state = m:GetAttribute("MobState") })
			end
		end
		for _, m in CollectionService:GetTagged("EX_Killer") do
			if m:IsA("Model") and m.PrimaryPart then
				local p = m.PrimaryPart.Position
				table.insert(out, { x = p.X, z = p.Z, state = m:GetAttribute("State") })
			end
		end
		return out
	end

	-- GUI ------------------------------------------------------------------------------------
	local screen = Ui.make("ScreenGui", {
		Name = "EX_Map",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		DisplayOrder = 2,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local mini = Ui.make("ImageButton", {
		Name = "Minimap",
		AutoButtonColor = false,
		BackgroundColor3 = Ui.Colors.Panel,
		BackgroundTransparency = MapView.MinimapTransparency,
		ClipsDescendants = true,
		Selectable = false,
		Parent = screen,
	})
	Ui.corner(mini, 10)
	Ui.make("UIStroke", { Color = Ui.Colors.Dim, Transparency = 0.4, Thickness = 1, Parent = mini })
	local layer = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = mini })
	local regionLabel = Ui.label(mini, "", UDim2.new(1, -8, 0, 16), {
		Position = UDim2.new(0, 4, 1, -18),
		TextColor3 = Ui.Colors.Text,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 5,
	})
	local you = Ui.label(mini, "▲", UDim2.fromOffset(16, 16), {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		TextColor3 = Ui.Colors.Accent,
		ZIndex = 6,
	})

	-- pools: reuse frames, never rebuild every refresh
	local function pool(parent: Instance, make: () -> GuiObject)
		local items: { GuiObject } = {}
		local used = 0
		return {
			begin = function()
				used = 0
			end,
			take = function(): GuiObject
				used += 1
				local g: GuiObject? = items[used]
				if not g then
					local made = make()
					made.Parent = parent
					items[used] = made
					g = made
				end
				local item = g :: GuiObject
				item.Visible = true
				return item
			end,
			finish = function()
				for i = used + 1, #items do
					items[i].Visible = false
				end
			end,
		}
	end
	local shapes = pool(layer, function()
		return Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, ZIndex = 2 })
	end)
	local pings = pool(layer, function()
		local dot = Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(7, 7),
			BackgroundColor3 = Ui.Colors.Danger,
			BorderSizePixel = 0,
			ZIndex = 4,
		})
		Ui.corner(dot, 4)
		return dot
	end)
	local pointers = pool(layer, function()
		return Ui.label(layer, "", UDim2.fromOffset(40, 14), {
			AnchorPoint = Vector2.new(0.5, 0.5),
			TextColor3 = Ui.Colors.Text,
			ZIndex = 5,
		})
	end)

	-- Full map
	local full = Ui.make("Frame", {
		Name = "FullMap",
		BackgroundColor3 = Ui.Colors.Panel,
		BackgroundTransparency = 0.12,
		Visible = false,
		ZIndex = 10,
		Parent = screen,
	})
	Ui.corner(full, 12)
	local fullLayer = Ui.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, UiTheme.Touch + 8),
		Size = UDim2.new(1, 0, 1, -UiTheme.Touch - 8),
		ZIndex = 11,
		Parent = full,
	})
	local title = Ui.label(full, "Map", UDim2.new(1, -120, 0, UiTheme.Touch), {
		Position = UDim2.fromOffset(12, 4),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 12,
	})
	local closeBtn: TextButton
	local fullOpen = false
	local function closeFull()
		if not fullOpen then
			return
		end
		fullOpen = false
		full.Visible = false
		Nav.close(MapClient.Panel)
	end
	local drawFull: () -> ()
	local function openFull()
		if fullOpen then
			return
		end
		fullOpen = true
		full.Visible = true
		drawFull()
		Nav.open(MapClient.Panel, {
			root = full,
			first = closeBtn,
			trap = true,
			onClose = function()
				fullOpen = false
				full.Visible = false
			end,
		})
	end
	local function toggleFull()
		if fullOpen then
			closeFull()
		elseif not Nav.active() then
			openFull()
		end
	end
	closeBtn = Ui.button(full, "Close", UDim2.fromOffset(96, UiTheme.Touch), closeFull)
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.new(1, -8, 0, 4)
	closeBtn.ZIndex = 12
	mini.Activated:Connect(toggleFull)

	local function clearFull()
		for _, c in fullLayer:GetChildren() do
			c:Destroy()
		end
	end
	local function mark(parent: Instance, glyph: string, text: string, px: number, py: number, color: Color3)
		local l = Ui.label(parent, if glyph == "" then text else `{glyph} {text}`, UDim2.fromOffset(150, 18), {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(px, py),
			TextColor3 = color,
			ZIndex = 14,
		})
		return l
	end
	drawFull = function()
		clearFull()
		local regions = regionList()
		local list: { MapView.Bounds } = {}
		for _, r in regions do
			table.insert(list, r.bounds)
		end
		local bounds = MapView.union(list)
		if not bounds then
			return
		end
		title.Text = if mapName ~= "" then `Map · {mapName}` else "Map"
		local size = fullLayer.AbsoluteSize
		local f = MapView.fit(bounds :: MapView.Bounds, size.X, size.Y, 18)
		for _, r in regions do
			local x1, y1 = MapView.toFull(f, r.bounds.minX, r.bounds.minZ)
			local x2, y2 = MapView.toFull(f, r.bounds.maxX, r.bounds.maxZ)
			local box = Ui.make("Frame", {
				Position = UDim2.fromOffset(x1, y1),
				Size = UDim2.fromOffset(x2 - x1, y2 - y1),
				BackgroundColor3 = if r.locked then Ui.Colors.Dim else Ui.Colors.Text,
				BackgroundTransparency = if r.locked then 0.75 else 0.9,
				BorderSizePixel = 0,
				ZIndex = 11,
				Parent = fullLayer,
			})
			Ui.make("UIStroke", { Color = Ui.Colors.Dim, Thickness = 1, Parent = box })
			mark(fullLayer, "", r.label, (x1 + x2) / 2, y1 + 14, Ui.Colors.Text)
		end
		for _, b in MapView.borders(regions) do
			local ax, ay = MapView.toFull(f, b.x1, b.z1)
			local bx, by = MapView.toFull(f, b.x2, b.z2)
			Ui.make("Frame", {
				Position = UDim2.fromOffset(math.min(ax, bx) - 1, math.min(ay, by) - 1),
				Size = UDim2.fromOffset(math.max(3, math.abs(bx - ax)), math.max(3, math.abs(by - ay))),
				BackgroundColor3 = if b.locked then Ui.Colors.Danger else Ui.Colors.Accent,
				BorderSizePixel = 0,
				ZIndex = 13,
				Parent = fullLayer,
			})
		end
		for _, poi in pois() do
			local px, py = MapView.toFull(f, poi.part.Position.X, poi.part.Position.Z)
			if poi.kind == "challenge" then
				local colour = challengeColour(poi.rarity or "common")
				if poi.active then
					-- a ring marks a running challenge as active, not colour alone
					local ring = Ui.make("Frame", {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromOffset(px, py),
						Size = UDim2.fromOffset(22, 22),
						BackgroundTransparency = 1,
						BorderSizePixel = 0,
						ZIndex = 13,
						Parent = fullLayer,
					})
					Ui.corner(ring, 11)
					Ui.make("UIStroke", { Color = colour, Thickness = 2, Parent = ring })
				end
				local text = if poi.active then `{poi.name} · Active` else poi.name
				mark(fullLayer, poi.glyph or MapView.challengeGlyph(poi.rarity), text, px, py, colour)
			else
				mark(fullLayer, if poi.kind == "evac" then "⇪" else "◆", poi.name, px, py, Ui.Colors.Accent)
			end
		end
		for _, q in questMarkers() do
			local px, py = MapView.toFull(f, q.x, q.z)
			mark(fullLayer, "!", q.title, px, py, Ui.Colors.Warn)
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local px, py = MapView.toFull(f, root.Position.X, root.Position.Z)
			local arrow = mark(fullLayer, "▲", "You", px, py, Ui.Colors.Accent)
			arrow.ZIndex = 15
		end
	end

	-- Minimap placement: left, under the quest tracker, above the touch thumbstick.
	local function place()
		local w, h, _ = Device.screen()
		local margin = Device.margin()
		local area = SafeArea.area(w, h, margin)
		local avoid = {}
		if Device.mode == "touch" then
			table.insert(avoid, InputMode.thumbZone(w, h))
		end
		local rect =
			MapView.minimapRect(area, Device.hudScale, MapClient.TrackerClear * Device.hudScale, InputMode.Gap, avoid)
		mini.Position = UDim2.fromOffset(rect.x, rect.y)
		mini.Size = UDim2.fromOffset(rect.w, rect.h)
		full.Position = UDim2.fromOffset(area.x + 12, area.y + 12)
		full.Size = UDim2.fromOffset(area.w - 24, area.h - 24)
	end
	place()
	Device.onChange(place)

	-- Inputs: M, hold RB + right stick click, tap.
	ContextActionService:BindActionAtPriority(MapClient.KeyAction, function(_n: string, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin then
			toggleFull()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.Medium.Value, MapClient.Key)
	ContextActionService:BindActionAtPriority(MapClient.PadAction, function(_n: string, state: Enum.UserInputState)
		local rb = UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonR1)
		if not rb and not fullOpen then
			return Enum.ContextActionResult.Pass -- RS alone stays Drop
		end
		if state == Enum.UserInputState.Begin then
			toggleFull()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value + 50, Enum.KeyCode.ButtonR3)

	-- The map's display name comes with RaidState (the single-region maps' region name).
	pcall(function()
		local Net = requireByName(Shared:WaitForChild("Net"))
		Net.get("RaidState").OnClientEvent:Connect(function(s: any)
			if type(s) == "table" and type(s.mapName) == "string" then
				mapName = s.mapName
			end
		end)
	end)

	-- Refresh loop ----------------------------------------------------------------------------
	task.spawn(function()
		while screen.Parent do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local alive = root ~= nil and root:IsA("BasePart")
			mini.Visible = alive and not (Nav.active() and not fullOpen) and (raidHud == nil or raidHud.Enabled)
			if alive and mini.Visible then
				local rp = (root :: BasePart).Position
				local look = (root :: BasePart).CFrame.LookVector
				local size = mini.AbsoluteSize.X
				local radius = MapView.MinimapRadius
				local k = size / (2 * radius)
				you.Rotation = MapView.heading(look.X, look.Z)
				-- layout
				shapes.begin()
				local drawn = 0
				for _, s in layout do
					local dx, dz = s.x - rp.X, s.z - rp.Z
					local reach = radius + math.max(s.sx, s.sz) / 2
					if math.abs(dx) < reach and math.abs(dz) < reach then
						local g = shapes.take() :: Frame
						-- unclamped: a large floor may reach past the rim (the frame clips it)
						g.Position = UDim2.fromOffset(size / 2 + dx * k, size / 2 + dz * k)
						g.Size = UDim2.fromOffset(math.max(2, s.sx * k), math.max(2, s.sz * k))
						g.Rotation = s.rot
						g.BackgroundColor3 = if s.wall then Ui.Colors.Text else Ui.Colors.Dim
						g.BackgroundTransparency = if s.wall then 0.35 else 0.8
						drawn += 1
						if drawn >= MapView.MaxShapes then
							break
						end
					end
				end
				shapes.finish()
				-- pings (Wits)
				pings.begin()
				local radiusPing = MapView.pingRadius(player:GetAttribute("Wits"))
				local n = 0
				for _, e in enemies() do
					local dx, dz = e.x - rp.X, e.z - rp.Z
					if MapView.shouldPing(e.state, math.sqrt(dx * dx + dz * dz), radiusPing) then
						local p = MapView.project(rp.X, rp.Z, e.x, e.z, radius, size)
						local dot = pings.take()
						dot.Position = UDim2.fromOffset(p.px, p.py)
						n += 1
						if n >= MapView.MaxPings then
							break
						end
					end
				end
				pings.finish()
				-- pointers: rifts, evac, opted-in quest markers and Rift Challenges
				-- (clamped to the rim when far). Challenges count toward MaxPointers
				-- and drop first: evac, rift and quest pointers keep priority.
				pointers.begin()
				local m = 0
				local function pointer(
					glyph: string,
					text: string,
					x: number,
					z: number,
					color: Color3,
					showFar: boolean?
				)
					if m >= MapView.MaxPointers then
						return
					end
					m += 1
					local p = MapView.project(rp.X, rp.Z, x, z, radius, size)
					local l = pointers.take() :: TextLabel
					l.Position = UDim2.fromOffset(math.clamp(p.px, 12, size - 12), math.clamp(p.py, 8, size - 8))
					l.Text = if p.inside or showFar then `{glyph} {text}` else glyph
					l.TextColor3 = color
				end
				local wanted: { any } = {}
				for _, q in questMarkers() do
					table.insert(
						wanted,
						{ kind = "quest", glyph = "!", text = q.title, x = q.x, z = q.z, color = Ui.Colors.Warn }
					)
				end
				for _, poi in pois() do
					local at = poi.part.Position
					if poi.kind == "challenge" then
						table.insert(wanted, {
							kind = "challenge",
							glyph = poi.glyph or MapView.challengeGlyph(poi.rarity),
							text = if poi.active then `{poi.name} · Active` else poi.name,
							x = at.X,
							z = at.Z,
							color = challengeColour(poi.rarity or "common"),
							showFar = poi.active == true,
						})
					else
						table.insert(wanted, {
							kind = poi.kind,
							glyph = if poi.kind == "evac" then "⇪" else "◆",
							text = poi.name,
							x = at.X,
							z = at.Z,
							color = Ui.Colors.Accent,
						})
					end
				end
				for _, w in MapView.capPointers(wanted, MapView.MaxPointers) do
					pointer(w.glyph, w.text, w.x, w.z, w.color, w.showFar)
				end
				pointers.finish()
				local here = MapView.regionAt(regionList(), rp.X, rp.Z)
				regionLabel.Text = if here then here.label elseif mapName ~= "" then mapName else ""
			end
			if fullOpen then
				drawFull()
			end
			task.wait(if fullOpen then 1 else MapClient.RefreshSeconds)
		end
	end)
end

return MapClient
