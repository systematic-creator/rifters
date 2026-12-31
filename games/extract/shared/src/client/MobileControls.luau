--!strict
-- Thumb-sized touch buttons for ContextActionService actions. The actions are bound by
-- the HUD (with createTouchButton = true); this module sizes and places their buttons
-- with InputMode.layout (clear of Roblox's jump button and move stick, mirrored for
-- left hands) and hides them unless the player is on touch right now.
--
-- D222 (spec 10, issue 2): the raid cluster holds eight action buttons. Character
-- (EX_Bag, the raid bag that opens the Character Menu) and View (EX_Camera) sit at
-- the top right with the raid Settings gear instead of in the cluster, and Vanish (EX_Vanish) folds into the
-- Skills fan -- it is cast as a skill slot there (D243) -- so its standalone touch
-- button is hidden rather than taking a ninth cell. With all three callers
-- registered that places 8 + 2 buttons and folds 1, so no action is left unplaced;
-- before this the 11 names went to an eight-cell layout and the last ones got no
-- spot (the right-handed layout had no cell for them at all).
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local InputMode = require(Shared:WaitForChild("InputMode"))
local TouchIcons = require(Shared:WaitForChild("TouchIcons"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))

local Device = require(script.Parent.Device)
local Ui = require(script.Parent.Ui)

local MobileControls = {}

-- The eight-cell raid cluster (D222), in the order InputMode.layout takes them.
MobileControls.MaxCluster = 8
-- Character first, then View: they read left to right at the top right.
MobileControls.TopRight = { "EX_Bag", "EX_Camera" }
-- Actions reached through the Skills fan instead of a cluster cell of their own.
MobileControls.FoldedIntoSkills = { "EX_Vanish" }

-- Where a registered action goes: "cluster", "topRight" or "folded".
function MobileControls.classify(name: string): string
	if table.find(MobileControls.TopRight, name) then
		return "topRight"
	elseif table.find(MobileControls.FoldedIntoSkills, name) then
		return "folded"
	end
	return "cluster"
end

-- The raid Settings gear in screen pixels (below the top bar): SettingsPanel
-- mounts it at UDim2.new(1, -8, 0, 8) with anchor (1, 0) and a 44x44 size inside
-- the HUD-scaled safe frame, so the HUD scale (Device.hudScale) scales both its
-- size and its inset from the top-right corner. On touch the safe margin is 0.
function MobileControls.settingsGearRect(w: number, hudScale: number): InputMode.Rect
	local s = math.max(0.1, hudScale)
	return { x = w - (8 + 44) * s, y = 8 * s, w = 44 * s, h = 44 * s }
end

-- Nominal top-centre raid HUD rects (InputMode.raidHudRects: timer, then the
-- status line under it), centred on the screen at the same HUD scale.
local function topCentreRects(w: number, hudScale: number): { InputMode.Rect }
	local s = math.max(0.1, hudScale)
	local timer = { x = w / 2 - 228 * s / 2, y = InputMode.Gap, w = 228 * s, h = 34 * s }
	local status = {
		x = w / 2 - 360 * s / 2,
		y = timer.y + timer.h + InputMode.Gap,
		w = 360 * s,
		h = 24 * s,
	}
	return { timer, status }
end

-- Button centres for Character and View at the top right, in the same screen
-- pixels (below the top bar) as InputMode.layout. The size follows the cluster's
-- rule (InputMode.layout: 56 on small screens, 72 otherwise, scaled, floored at
-- MinButton), so the pair matches the cluster and never drops under 44 px. The
-- pair sits to the left of the raid Settings gear with a Gap between touch
-- targets, clear of the top-centre HUD rects and of any avoided rects (the
-- cluster, passed in by the caller): it shrinks toward MinButton (the same -4
-- step InputMode.layout takes), lifts to the top margin, then drops below the
-- gear, in that order, until it clears them.
function MobileControls.topRightLayout(
	w: number,
	h: number,
	buttonScale: number,
	avoid: { InputMode.Rect }?,
	hudScale: number?
): { [string]: InputMode.Button }
	local hs = math.max(0.1, hudScale or 1)
	local gear = MobileControls.settingsGearRect(w, hs)
	local centre = topCentreRects(w, hs)
	local rects: { InputMode.Rect } = {}
	if avoid then
		for _, rect in avoid do
			table.insert(rects, rect)
		end
	end
	for _, rect in centre do
		table.insert(rects, rect)
	end
	local base = if math.min(w, h) <= 500 then 56 else 72
	local start = math.max(InputMode.MinButton, math.floor(base * buttonScale))
	local gap = InputMode.Gap
	local function build(side: number, right: number, top: number): { [string]: InputMode.Button }
		local out: { [string]: InputMode.Button } = {}
		for i, name in MobileControls.TopRight do
			-- View is the rightmost button; Character sits one cell to its left.
			local fromRight = #MobileControls.TopRight - i
			out[name] = {
				x = right - side / 2 - fromRight * (side + gap),
				y = top + side / 2,
				size = side,
			}
		end
		return out
	end
	local function hits(out: { [string]: InputMode.Button }, list: { InputMode.Rect }): boolean
		for _, spot in out do
			local rect = InputMode.rectOf(spot)
			for _, other in list do
				if InputMode.overlaps(rect, other) then
					return true
				end
			end
		end
		return false
	end
	local function placed(right: number, top: number): { [string]: InputMode.Button }
		local size = start
		local out = build(size, right, top)
		while size > InputMode.MinButton and hits(out, rects) do
			size = math.max(InputMode.MinButton, size - 4)
			out = build(size, right, top)
		end
		return out
	end
	-- Left of the gear, in its row; then lifted; then below the gear.
	local row = placed(gear.x - gap, InputMode.Margin + gap)
	if not hits(row, rects) then
		return row
	end
	local lifted = placed(gear.x - gap, InputMode.Margin)
	if not hits(lifted, rects) then
		return lifted
	end
	local below = placed(w - InputMode.Margin - gap, gear.y + gear.h + gap)
	if not hits(below, rects) then
		return below
	end
	return row
end

-- Cluster names, in the order manage() was called. One layout covers them all, so a
-- later caller (the class kit buttons, OT-286) gets spots after the raid HUD's buttons
-- instead of landing on top of them. Top-right and folded names register apart.
local all: { string } = {}
local topAll: { string } = {}
local foldedAll: { string } = {}
local hooked = false

-- names: CAS action names, most used first (they get the spots nearest the thumb).
function MobileControls.manage(names: { string })
	for _, name in names do
		local list = if MobileControls.classify(name) == "topRight"
			then topAll
			elseif MobileControls.classify(name) == "folded" then foldedAll
			else all
		if not table.find(list, name) then
			table.insert(list, name)
		end
	end
	local function update()
		local w, h = Device.screen()
		local layout = InputMode.layout(all, w, h, 0, Device.settings.buttonScale, Device.settings.leftHanded)
		local avoid: { InputMode.Rect } = {}
		for _, spot in layout do
			table.insert(avoid, InputMode.rectOf(spot))
		end
		local topLayout = MobileControls.topRightLayout(w, h, Device.settings.buttonScale, avoid, Device.hudScale)
		local show = Device.isTouch()
		local inset = GuiService:GetGuiInset()
		local function place(name: string, spot: InputMode.Button?)
			local button = ContextActionService:GetButton(name)
			if not button then
				return
			end
			if not spot then
				button.Visible = false
				return
			end
			button.Visible = show
			-- layout is in screen pixels below the top bar; buttons sit in a frame of
			-- the ContextActionGui, so convert to that frame's space
			local frame = button.Parent
			local origin = Vector2.zero
			if frame and frame:IsA("GuiObject") then
				origin = frame.AbsolutePosition
				local gui = frame:FindFirstAncestorOfClass("ScreenGui")
				if gui and gui.IgnoreGuiInset then
					origin -= Vector2.new(0, inset.Y)
				end
			end
			button.Size = UDim2.fromOffset(spot.size, spot.size)
			button.Position = UDim2.fromOffset(spot.x - spot.size / 2 - origin.X, spot.y - spot.size / 2 - origin.Y)
			-- Keep the native title visible until the ImageLabel really loads.
			-- CAS SetImage is not used: blank/unavailable art stays actionable.
			local image = TouchIcons.imageFor(name)
			local icon = button:FindFirstChild("EX_Icon")
			if image and not icon then
				local label = Instance.new("ImageLabel")
				label.Name = "EX_Icon"
				label.BackgroundTransparency = 1
				label.Image = image
				label.ImageColor3 = Ui.Colors.Text
				label.AnchorPoint = Vector2.new(0.5, 0.5)
				label.Position = UDim2.fromScale(0.5, 0.5)
				label.Size = UDim2.fromScale(0.6, 0.6)
				label.ScaleType = Enum.ScaleType.Fit
				label.ZIndex = button.ZIndex + 5
				label.Parent = button
				icon = label
				label:GetPropertyChangedSignal("IsLoaded"):Connect(function()
					local title = button:FindFirstChild("ActionTitle")
					if title and title:IsA("TextLabel") then
						title.Visible = not label.IsLoaded
					end
				end)
			end
			local title = button:FindFirstChild("ActionTitle")
			if title and title:IsA("TextLabel") then
				title.TextScaled = true
				if not title:FindFirstChildOfClass("UITextSizeConstraint") then
					Ui.constrain(title, UiTheme.Type.Body)
				end
				title.Visible = not (icon and icon:IsA("ImageLabel") and icon.IsLoaded)
			end
		end
		for _, name in all do
			place(name, layout[name])
		end
		for _, name in topAll do
			place(name, topLayout[name])
		end
		for _, name in foldedAll do
			-- No cell of its own: the Skills fan casts it, so keep the CAS
			-- button hidden instead of letting it sit at its default spot.
			place(name, nil)
		end
	end
	update()
	if not hooked then
		hooked = true
		Device.onChange(update)
	end
	-- CAS creates its buttons a moment after BindAction on some devices
	task.delay(1, update)
end

return MobileControls
