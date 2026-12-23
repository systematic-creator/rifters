--!strict
-- Rift point visuals and the HUD's nearest-exit chip (OT-207; docs/rift_points.md section 6).
-- The server sends RiftInfo (names, places, states) at join and whenever a state changes
-- (OT-202, OT-203); far parts are not streamed to phones, so everything here is drawn on
-- the client from that data, never from the markers.
--   * Beacon per rift: a pale-teal shimmer column (ForceField, readable from 100 studs), a
--     floor ring and a name label. One light per rift (the budget allows two).
--   * State by shape and words, not colour only: sealed = dim column, a closed ring and
--     "Sealed 0:42"; open = bright column, a broken (open) ring and "Open"; closing = the
--     column flickers and the label says "Closing".
--   * Chip: the nearest exit (a rift from RiftInfo, or a streamed field exit), its distance
--     and state, one line under the HUD status line (inside the safe area, clear of the
--     touch buttons).
-- The pure parts (stateText, look, nearest, chipText, chipRect, ringSegments) are tested
-- offline; start() is the runtime.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared:WaitForChild("Strings"))

local RiftFx = {}

RiftFx.Teal = { 150, 235, 225 } -- pale teal (rgb), the rift accent
RiftFx.ColumnHeight = 28
RiftFx.ColumnWidth = 3
RiftFx.RingRadius = 5
RiftFx.RingSegments = 12
RiftFx.LabelMaxDistance = 400 -- studs; the label reads from across a map
RiftFx.LightsPerRift = 1
RiftFx.ChipWidth = 280
RiftFx.ChipHeight = 22
RiftFx.ChipMaxChars = 40

export type Look = {
	columnTransparency: number,
	lightBrightness: number,
	ringClosed: boolean, -- sealed: a closed ring; open or closing: a broken ring
	flicker: boolean,
}
export type Exit = { name: string, kind: string, x: number, y: number, z: number, state: string?, sealedLeft: number? }
export type Nearest = { name: string, kind: string, distance: number, state: string?, sealedLeft: number? }

-- "0:42" for 42 seconds.
function RiftFx.clock(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end

-- The words for a rift state: "Sealed 0:42" (or "Sealed" without a time), "Open", "Closing".
function RiftFx.stateText(state: string?, sealedLeft: number?): string
	if state == "sealed" then
		if sealedLeft and sealedLeft > 0 then
			return Strings.get("rift.sealed_time", { time = RiftFx.clock(sealedLeft) })
		end
		return Strings.get("rift.sealed")
	elseif state == "closing" then
		return Strings.get("rift.closing")
	end
	return Strings.get("rift.open")
end

-- How a rift looks in a state (shape and motion carry the state, not only colour).
function RiftFx.look(state: string?): Look
	if state == "sealed" then
		return { columnTransparency = 0.82, lightBrightness = 0.4, ringClosed = true, flicker = false }
	elseif state == "closing" then
		return { columnTransparency = 0.45, lightBrightness = 1.4, ringClosed = false, flicker = true }
	end
	return { columnTransparency = 0.35, lightBrightness = 2, ringClosed = false, flicker = false }
end

-- The ring's segments as angles (radians) and arc lengths (studs): a closed ring covers the
-- whole circle; an open ring leaves a gap after each segment.
function RiftFx.ringSegments(closed: boolean): { { angle: number, length: number } }
	local n = RiftFx.RingSegments
	local arc = 2 * math.pi * RiftFx.RingRadius / n
	local out = {}
	for i = 1, n do
		table.insert(out, { angle = (i - 1) * 2 * math.pi / n, length = if closed then arc * 1.05 else arc * 0.5 })
	end
	return out
end

-- The nearest exit to (x, y, z), or nil. Rifts and field exits compete on distance.
function RiftFx.nearest(exits: { Exit }, x: number, y: number, z: number): Nearest?
	local best: Nearest? = nil
	for _, e in exits do
		local d = math.sqrt((e.x - x) ^ 2 + (e.y - y) ^ 2 + (e.z - z) ^ 2)
		if best == nil or d < best.distance then
			best = { name = e.name, kind = e.kind, distance = d, state = e.state, sealedLeft = e.sealedLeft }
		end
	end
	return best
end

-- One line: "South Track · 42 studs · Open" (a field exit has no state: "Exit · Old Mill · 30 studs").
function RiftFx.chipText(n: Nearest?): string
	if not n then
		return ""
	end
	local name = n.name
	if #name > 24 then
		name = string.sub(name, 1, 23) .. "…"
	end
	local dist = Strings.get("rift.distance", { studs = math.floor(n.distance + 0.5) })
	if n.kind == "field" then
		return `{Strings.get("rift.field")} · {name} · {dist}`
	end
	return `{name} · {dist} · {RiftFx.stateText(n.state, n.sealedLeft)}`
end

-- Where the chip goes (screen pixels): centred under the HUD's status line (InputMode's
-- raidHudRects().status), as wide as the chip or the status line, whichever is narrower.
function RiftFx.chipRect(
	status: { x: number, y: number, w: number, h: number },
	scale: number,
	gap: number
): { x: number, y: number, w: number, h: number }
	local s = math.max(0.1, scale)
	local w = math.min(RiftFx.ChipWidth * s, status.w)
	return { x = status.x + (status.w - w) / 2, y = status.y + status.h + gap, w = w, h = RiftFx.ChipHeight * s }
end

-- Runtime ----------------------------------------------------------------------------------

type Beacon = {
	model: Model,
	column: BasePart,
	light: PointLight,
	ring: { BasePart },
	label: TextLabel,
	info: any,
}

local beacons: { [string]: Beacon } = {}
local exits: { Exit } = {}

-- The current exits (rifts from RiftInfo and streamed field exits) for the chip.
function RiftFx.exits(): { Exit }
	return exits
end

local function teal(): Color3
	return Color3.fromRGB(RiftFx.Teal[1], RiftFx.Teal[2], RiftFx.Teal[3])
end

-- Seconds left on a sealed rift, read from its marker when it is streamed (nil otherwise).
local function sealedLeftOf(id: string): number?
	local CollectionService = game:GetService("CollectionService")
	for _, part in CollectionService:GetTagged("EX_RiftPoint") do
		if part:GetAttribute("RiftId") == id then
			local left = part:GetAttribute("RiftSealedLeft")
			return if type(left) == "number" then left else nil
		end
	end
	return nil
end

local function placeRing(b: Beacon, closed: boolean)
	local origin = b.column.Position - Vector3.new(0, RiftFx.ColumnHeight / 2 - 0.2, 0)
	for i, seg in RiftFx.ringSegments(closed) do
		local part = b.ring[i]
		part.Size = Vector3.new(seg.length, 0.3, 0.5)
		part.CFrame = CFrame.new(origin) * CFrame.Angles(0, seg.angle, 0) * CFrame.new(0, 0, -RiftFx.RingRadius)
	end
end

local function build(info: any): Beacon
	local model = Instance.new("Model")
	model.Name = "RiftBeacon_" .. tostring(info.id)
	local base = Vector3.new(info.x, info.y, info.z)
	local column = Instance.new("Part")
	column.Name = "Column"
	column.Anchored, column.CanCollide, column.CanQuery, column.CanTouch, column.CastShadow =
		true, false, false, false, false
	column.Material = Enum.Material.ForceField -- the shimmer; not Neon (no new Neon budget)
	column.Color = teal()
	column.Shape = Enum.PartType.Cylinder
	column.Size = Vector3.new(RiftFx.ColumnHeight, RiftFx.ColumnWidth, RiftFx.ColumnWidth)
	column.CFrame = CFrame.new(base + Vector3.new(0, RiftFx.ColumnHeight / 2 - 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	column.Parent = model
	local light = Instance.new("PointLight")
	light.Color = teal()
	light.Range = 14
	light.Shadows = false
	light.Parent = column
	local ring: { BasePart } = {}
	for i = 1, RiftFx.RingSegments do
		local seg = Instance.new("Part")
		seg.Name = "Ring" .. i
		seg.Anchored, seg.CanCollide, seg.CanQuery, seg.CanTouch, seg.CastShadow = true, false, false, false, false
		seg.Material = Enum.Material.SmoothPlastic
		seg.Color = teal()
		seg.Parent = model
		ring[i] = seg
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(200, 44)
	gui.StudsOffsetWorldSpace = Vector3.new(0, RiftFx.ColumnHeight / 2 + 2, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = RiftFx.LabelMaxDistance
	gui.LightInfluence = 0
	gui.Adornee = column
	gui.Parent = model
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Parent = gui
	local size = Instance.new("UITextSizeConstraint")
	size.MinTextSize, size.MaxTextSize = 12, 24
	size.Parent = label
	model.Parent = workspace
	return { model = model, column = column, light = light, ring = ring, label = label, info = info }
end

local function apply(b: Beacon, info: any)
	b.info = info
	local look = RiftFx.look(info.state)
	b.column.Transparency = look.columnTransparency
	b.light.Brightness = look.lightBrightness
	for _, seg in b.ring do
		seg.Transparency = if info.state == "sealed" then 0.5 else 0.1
	end
	placeRing(b, look.ringClosed)
	b.label.Text = `{info.name}\n{RiftFx.stateText(info.state, sealedLeftOf(info.id))}`
end

local function refreshExits()
	local CollectionService = game:GetService("CollectionService")
	local list: { Exit } = {}
	for id, b in beacons do
		local i = b.info
		table.insert(list, {
			name = tostring(i.name),
			kind = "rift",
			x = i.x,
			y = i.y,
			z = i.z,
			state = i.state,
			sealedLeft = if i.state == "sealed" then sealedLeftOf(id) else nil,
		})
	end
	for _, part in CollectionService:GetTagged("EX_Extract") do
		if part:IsA("BasePart") then
			local p = part.CFrame.Position
			local name = part:GetAttribute("ExtractName")
			table.insert(list, {
				name = if type(name) == "string" then name else part.Name,
				kind = "field",
				x = p.X,
				y = p.Y,
				z = p.Z,
			})
		end
	end
	exits = list
end

function RiftFx.start()
	local Net = require(Shared:WaitForChild("Net"))
	local RunService = game:GetService("RunService")
	local Ui = require(script.Parent:WaitForChild("Ui")) :: any
	Net.get("RiftInfo").OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" or type(payload.rifts) ~= "table" then
			return
		end
		local seen: { [string]: boolean } = {}
		for _, info in payload.rifts do
			if type(info) == "table" and type(info.id) == "string" and type(info.x) == "number" then
				seen[info.id] = true
				local b = beacons[info.id] or build(info)
				beacons[info.id] = b
				apply(b, info)
			end
		end
		for id, b in beacons do
			if not seen[id] then
				b.model:Destroy()
				beacons[id] = nil
			end
		end
		refreshExits()
	end)
	local clock = 0
	RunService.Heartbeat:Connect(function(dt: number)
		clock += dt
		for _, b in beacons do
			if b.info.state == "closing" and not Ui.reducedMotion() then
				-- the closing flicker (reduced motion keeps it steady and the words say it)
				b.column.Transparency = if math.floor(clock * 6) % 2 == 0 then 0.45 else 0.8
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			for _, b in beacons do
				if b.info.state == "sealed" then
					apply(b, b.info) -- the sealed countdown on the label
				end
			end
			refreshExits()
		end
	end)
end

return RiftFx
