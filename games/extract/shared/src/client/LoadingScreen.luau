--!strict
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))

local LoadingScreen = {}
local started = false

local MIN_SECONDS = 1.5
local MAX_SECONDS = 8
local FADE_SECONDS = 0.25
local TIP_SECONDS = 2.6
local BATCH_SIZE = 8

local function theme(name: string): Color3
	local rgb = UiTheme.Palette[name]
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local INK = theme("Ink")
local PANEL = theme("Surface")
local PANEL_EDGE = theme("Line")
local WHITE = theme("Text")
local MUTED = theme("TextDim")
local SIGNAL = theme("Warn")

-- Raid time of day (OT-213): the server names it in this Lighting attribute
-- (server/Atmosphere.applyTimeOfDay); the card shows it in words with a small shape.
local TIME_OF_DAY_ATTRIBUTE = "EX_TimeOfDay"
local TIMES_OF_DAY: { [string]: boolean } = { dawn = true, day = true, dusk = true, night = true }

local CONTENT_CLASS: { [string]: boolean } = {
	ImageLabel = true,
	ImageButton = true,
	Sound = true,
	MeshPart = true,
	Decal = true,
	Texture = true,
	SpecialMesh = true,
	Animation = true,
}

local function frame(parent: Instance, name: string, color: Color3): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function textLabel(
	parent: Instance,
	name: string,
	text: string,
	color: Color3,
	font: Enum.Font,
	wrap: boolean
): (TextLabel, UITextSizeConstraint)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextScaled = true
	label.TextWrapped = wrap
	label.Font = font
	label.Parent = parent
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MinTextSize = 12
	constraint.MaxTextSize = 24
	constraint.Parent = label
	return label, constraint
end

local function appendAssets(folder: Instance, assets: { Instance }, seen: { [Instance]: boolean }, limit: number)
	local added = 0
	for _, instance in folder:GetDescendants() do
		if CONTENT_CLASS[instance.ClassName] and not seen[instance] then
			seen[instance] = true
			table.insert(assets, instance)
			added += 1
			if added >= limit then
				return
			end
		end
	end
end

local function show(placeKind: string)
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui", 3)
	local shared = ReplicatedStorage:WaitForChild("Shared", 2)
	if not playerGui or not shared then
		return
	end
	local tipModule = shared:WaitForChild("LoadingTips", 2)
	local mapModule = shared:WaitForChild("MapList", 2)
	if not tipModule or not tipModule:IsA("ModuleScript") then
		return
	end
	local tips = require(tipModule)
	local hub = placeKind == "hub"
	local mapCard = tips.mapCards[placeKind]
	local name = if hub then "The Hub" else if mapCard then mapCard.name else "Raid Site"
	local description = if hub
		then "Check your stash, pick up a contract, and get your squad ready to deploy."
		else if mapCard
			then mapCard.description
			else "Gear up, gather what you can, and make it to an extraction point."
	if not hub and mapModule and mapModule:IsA("ModuleScript") then
		for _, map in require(mapModule) do
			if map.id == placeKind then
				name = map.name
				break
			end
		end
	end
	-- Backdrop bleeds to the display edges. The separate content layer uses safe
	-- insets so the card clears notches, the Roblox top bar and the TV margins.
	local backdropGui = Instance.new("ScreenGui")
	backdropGui.Name = "ExtractLoadBackdrop"
	backdropGui.ResetOnSpawn = false
	backdropGui.DisplayOrder = 100
	backdropGui.ScreenInsets = Enum.ScreenInsets.None
	backdropGui.ClipToDeviceSafeArea = false
	local backdrop = frame(backdropGui, "Backdrop", INK)
	backdrop.Size = UDim2.fromScale(1, 1)

	local gui = Instance.new("ScreenGui")
	gui.Name = "ExtractLoading"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 101
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	local card = frame(gui, "MapCard", PANEL)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = card
	local edge = Instance.new("UIStroke")
	edge.Color = PANEL_EDGE
	edge.Parent = card

	local brand, brandText = textLabel(card, "GameName", "RIFTERS  /  FIELD BRIEF", SIGNAL, Enum.Font.GothamBold, false)
	local heading, headingText = textLabel(card, "PlaceName", name, WHITE, Enum.Font.GothamBold, false)
	local blurb, blurbText = textLabel(card, "Description", description, MUTED, Enum.Font.Gotham, true)
	local note, noteText = textLabel(card, "TipLabel", "FIELD TIP", SIGNAL, Enum.Font.GothamBold, false)
	local seed = math.floor(os.clock() * 1000)
	local tip, tipText = textLabel(card, "Tip", tips.pick(placeKind, seed), WHITE, Enum.Font.Gotham, true)
	local track = frame(card, "ProgressTrack", PANEL_EDGE)
	local fill = frame(track, "Progress", SIGNAL)
	fill.Size = UDim2.fromScale(0, 1)

	local labels = { brand, heading, blurb, note, tip }

	-- Time of day, right of the brand row: a word plus a shape (a sun disc for day, a crescent
	-- for night, a half sun on the horizon for dawn and dusk), never colour alone.
	local todLabel, todText = textLabel(card, "TimeOfDay", "", WHITE, Enum.Font.GothamBold, false)
	todLabel.TextXAlignment = Enum.TextXAlignment.Right
	todLabel.Visible = false
	local todIcon = Instance.new("Frame")
	todIcon.Name = "TimeOfDayIcon"
	todIcon.BackgroundTransparency = 1
	todIcon.Visible = false
	todIcon.Parent = card
	local iconParts: { Frame } = {}
	local stringsModule = shared:FindFirstChild("Strings")
	local strings = if stringsModule and stringsModule:IsA("ModuleScript") then require(stringsModule) :: any else nil

	local function disc(parent: Instance, color: Color3, size: UDim2, position: UDim2): Frame
		local f = frame(parent, "Disc", color)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Size = size
		f.Position = position
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = f
		table.insert(iconParts, f)
		return f
	end

	local function drawIcon(shape: string)
		for _, c in todIcon:GetChildren() do
			c:Destroy()
		end
		table.clear(iconParts)
		if shape == "day" then
			disc(todIcon, SIGNAL, UDim2.fromScale(0.8, 0.8), UDim2.fromScale(0.5, 0.5))
		elseif shape == "night" then
			disc(todIcon, WHITE, UDim2.fromScale(0.8, 0.8), UDim2.fromScale(0.5, 0.5))
			local cut = disc(todIcon, PANEL, UDim2.fromScale(0.66, 0.66), UDim2.fromScale(0.72, 0.36))
			cut.ZIndex = 2
		else
			local sky = Instance.new("Frame")
			sky.Name = "Sky"
			sky.BackgroundTransparency = 1
			sky.ClipsDescendants = true
			sky.Size = UDim2.fromScale(1, 0.62)
			sky.Parent = todIcon
			disc(sky, SIGNAL, UDim2.fromScale(0.8, 0.8 / 0.62), UDim2.fromScale(0.5, 1))
			local horizon = frame(todIcon, "Horizon", WHITE)
			horizon.Size = UDim2.fromScale(1, 0.1)
			horizon.Position = UDim2.fromScale(0, 0.66)
			table.insert(iconParts, horizon)
		end
	end
	local constraints = { brandText, headingText, blurbText, noteText, tipText }
	local tenFoot = GuiService:IsTenFootInterface()
	local hudScaleReader: (() -> number)? = nil
	local lastSize = Vector2.zero
	local lastScale = 0
	local function layout()
		local size = gui.AbsoluteSize
		local reader = hudScaleReader
		local scale = if reader then math.clamp(reader(), 0.8, 1.4) else 1
		if size == lastSize and scale == lastScale then
			return
		end
		lastSize, lastScale = size, scale
		local screenW = if size.X > 0 then size.X else 360
		local screenH = if size.Y > 0 then size.Y else 360
		local safeMargin = if tenFoot then 0.06 else 0
		local w = math.min(screenW * (1 - 2 * safeMargin) - 24, (if tenFoot then 800 else 560) * scale)
		local h = math.min(screenH * (1 - 2 * safeMargin) - 16, (if tenFoot then 344 else 282) * scale)
		w, h = math.max(w, 120), math.max(h, 140)
		card.Size = UDim2.fromOffset(w, h)
		local pad = math.floor(math.clamp(w * 0.055, UiTheme.Space.Md, UiTheme.Space.Lg * 2))
		local strip = h - 2 * pad
		local rows = { { 0, 0.12 }, { 0.13, 0.22 }, { 0.35, 0.24 }, { 0.62, 0.12 }, { 0.74, 0.21 } }
		local sizes = { 14, 38, 18, 13, 18 }
		for i, label in labels do
			local row = rows[i]
			label.Position = UDim2.fromOffset(pad, pad + math.floor(strip * row[1]))
			label.Size = UDim2.fromOffset(w - 2 * pad, math.floor(strip * row[2]))
			local floor = if tenFoot then 18 else 12
			constraints[i].MinTextSize = floor
			constraints[i].MaxTextSize = math.max(floor, math.floor(sizes[i] * scale * (if tenFoot then 1.22 else 1)))
		end
		-- the time of day shares the brand row: word right-aligned, shape at the far right
		if todLabel.Visible then
			local rowH = math.floor(strip * rows[1][2])
			local inner = w - 2 * pad
			local left = math.floor(inner * 0.6)
			brand.Size = UDim2.fromOffset(left, rowH)
			todIcon.Size = UDim2.fromOffset(rowH, rowH)
			todIcon.Position = UDim2.fromOffset(w - pad - rowH, pad)
			todLabel.Position = UDim2.fromOffset(pad + left, pad)
			todLabel.Size = UDim2.fromOffset(math.max(0, inner - left - rowH - 6), rowH)
			todText.MinTextSize = constraints[1].MinTextSize
			todText.MaxTextSize = constraints[1].MaxTextSize
		end
		track.Position = UDim2.fromOffset(pad, h - pad + 2)
		track.Size = UDim2.fromOffset(w - 2 * pad, 4)
	end

	local closed = false
	local fading = false
	local layoutConnection: RBXScriptConnection? = nil
	local todConnection: RBXScriptConnection? = nil

	local function showTimeOfDay()
		local todName = Lighting:GetAttribute(TIME_OF_DAY_ATTRIBUTE)
		local known = not hub and type(todName) == "string" and TIMES_OF_DAY[todName] == true
		todLabel.Visible = known
		todIcon.Visible = known
		if known then
			local key = "time_of_day." .. todName
			todLabel.Text = if strings
				then strings.get(key)
				else string.upper(string.sub(todName, 1, 1)) .. string.sub(todName, 2)
			drawIcon(todName)
		end
		lastSize = Vector2.zero -- re-run the layout for the brand row
	end
	local preloadThread: thread? = nil
	local function close()
		if closed then
			return
		end
		closed = true
		if layoutConnection then
			layoutConnection:Disconnect()
		end
		if todConnection then
			todConnection:Disconnect()
		end
		local preload = preloadThread
		if preload and coroutine.status(preload) == "suspended" then
			pcall(task.cancel, preload)
		end
		gui:Destroy()
		backdropGui:Destroy()
	end

	local function fade()
		if fading or closed then
			return
		end
		fading = true
		task.delay(FADE_SECONDS, close)
		local tween = TweenInfo.new(FADE_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		for _, f in { backdrop, card, track, fill } do
			TweenService:Create(f, tween, { BackgroundTransparency = 1 }):Play()
		end
		for _, label in labels do
			TweenService:Create(label, tween, { TextTransparency = 1 }):Play()
		end
		TweenService:Create(todLabel, tween, { TextTransparency = 1 }):Play()
		for _, part in iconParts do
			TweenService:Create(part, tween, { BackgroundTransparency = 1 }):Play()
		end
		TweenService:Create(edge, tween, { Transparency = 1 }):Play()
	end

	showTimeOfDay()
	todConnection = Lighting:GetAttributeChangedSignal(TIME_OF_DAY_ATTRIBUTE):Connect(showTimeOfDay)
	layout()
	backdropGui.Parent = playerGui
	gui.Parent = playerGui
	local shownAt = os.clock()
	-- Independent of the preloader and the settings reader: no await can strand this GUI.
	task.delay(MAX_SECONDS - FADE_SECONDS, fade)
	task.delay(MAX_SECONDS, close)
	layoutConnection = RunService.Heartbeat:Connect(layout)

	task.defer(function()
		if not closed then
			local device = require(script.Parent.Device)
			hudScaleReader = function(): number
				return device.settings.hudScale
			end
		end
	end)

	task.defer(function()
		while not fading and not closed do
			task.wait(TIP_SECONDS)
			if not fading and not closed then
				seed += 1
				tip.Text = tips.pick(placeKind, seed)
			end
		end
	end)

	preloadThread = task.defer(function()
		-- Give the normal HUD one frame to mount. Preload only likely content-bearing
		-- instances, with a budget for each root rather than blocking on all of Workspace.
		task.wait()
		local mapName = if hub then "HubWorld" else "Map"
		local map = workspace:FindFirstChild(mapName) or workspace:WaitForChild(mapName, 1)
		if closed or fading then
			return
		end
		local assets: { Instance } = {}
		local seen: { [Instance]: boolean } = {}
		appendAssets(playerGui, assets, seen, 32)
		appendAssets(StarterGui, assets, seen, 16)
		if map then
			appendAssets(map, assets, seen, 32)
		end
		for first = 1, #assets, BATCH_SIZE do
			if fading or closed then
				return
			end
			local last = math.min(#assets, first + BATCH_SIZE - 1)
			local batch: { Instance } = {}
			for i = first, last do
				table.insert(batch, assets[i])
			end
			-- Even a failed batch counts as attempted, not as a completed asset download.
			pcall(function()
				ContentProvider:PreloadAsync(batch)
			end)
			if not fading and not closed then
				fill.Size = UDim2.fromScale(last / #assets, 1)
			end
		end
		if not fading and not closed then
			fill.Size = UDim2.fromScale(1, 1)
			task.delay(math.max(0, MIN_SECONDS - (os.clock() - shownAt)), fade)
		end
	end)
end

-- Only this non-yielding scheduler runs before the normal HUD starts.
function LoadingScreen.start(placeKind: string)
	if started then
		return
	end
	started = true
	task.defer(show, placeKind)
end

return LoadingScreen
