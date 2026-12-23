--!strict
-- Tiny helpers for building UI in code (no Studio needed).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared:WaitForChild("Strings"))
local UiIcons = require(Shared:WaitForChild("UiIcons"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local VisualQuality = require(Shared:WaitForChild("VisualQuality"))

local Ui = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- Colours from the shared theme (docs/ui-style.md). The old names keep working.
local P = UiTheme.Palette
Ui.Colors = {
	Panel = rgb(P.Ink),
	Text = rgb(P.Text),
	Dim = rgb(P.TextDim),
	Accent = rgb(P.Go),
	Danger = rgb(P.Danger),
	Button = rgb(P.Surface),
	Surface = rgb(P.Surface),
	SurfaceHi = rgb(P.SurfaceHi),
	Line = rgb(P.Line),
	Info = rgb(P.Info),
	Warn = rgb(P.Warn),
}
Ui.rgb = rgb

function Ui.make(className: string, props: { [string]: any }, children: { Instance }?): any
	local inst = Instance.new(className)
	for k, v in props do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	if children then
		for _, c in children do
			c.Parent = inst
		end
	end
	if props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

-- Shortest time between two activations of the same button. A held or repeated A press, or
-- Activated firing again after a selection change, must not buy twice or flip a toggle back.
Ui.ActivateGap = 0.15
function Ui.once(fn: () -> ()): () -> ()
	local last = -math.huge
	return function()
		local now = os.clock()
		if now - last < Ui.ActivateGap then
			return
		end
		last = now
		fn()
	end
end

-- Smallest text size for labels (10-foot UI on consoles; Device sets it, 0 = no floor).
Ui.MinText = 0

-- The gamepad selection highlight (every button gets its own copy): a thick white outline
-- with a green inner ring and a faint white wash, readable on every panel colour and from
-- a sofa. The old single green line vanished on the green Buy buttons and the dark cards.
function Ui.selectionImage(): GuiObject
	local f = Ui.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.88,
		BorderSizePixel = 0,
	})
	Ui.make("UIStroke", {
		Color = Color3.new(1, 1, 1),
		Thickness = 4,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = f,
	})
	Ui.make("UICorner", { CornerRadius = UDim.new(0, 8), Parent = f })
	local ring = Ui.make("Frame", {
		Size = UDim2.new(1, -8, 1, -8),
		Position = UDim2.fromOffset(4, 4),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = f,
	})
	Ui.make("UIStroke", {
		Color = Ui.Colors.Accent,
		Thickness = 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = ring,
	})
	Ui.make("UICorner", { CornerRadius = UDim.new(0, 5), Parent = ring })
	return f
end

-- Every TextScaled label gets a size cap, so text never balloons to fill its box (the
-- playtest's oversized tab labels and item names). `scale` is a UiTheme.Type entry.
function Ui.constrain(label: GuiObject, scale: { number })
	local c = label:FindFirstChildOfClass("UITextSizeConstraint") or Ui.make("UITextSizeConstraint", { Parent = label })
	c.MinTextSize = math.max(scale[1], Ui.MinText)
	c.MaxTextSize = math.max(scale[2], Ui.MinText)
end

-- Gives a label a text-size floor (the larger of `min` and the console floor) and room to
-- grow to 1.5 times that (timers and counters are meant to be big).
function Ui.minText(label: TextLabel, min: number)
	local c = label:FindFirstChildOfClass("UITextSizeConstraint") or Ui.make("UITextSizeConstraint", { Parent = label })
	c.MinTextSize = math.max(min, Ui.MinText)
	c.MaxTextSize = math.max(math.floor(min * 1.5), c.MaxTextSize, c.MinTextSize)
end

function Ui.corner(parent: Instance, radius: number?)
	Ui.make("UICorner", { CornerRadius = UDim.new(0, radius or 8), Parent = parent })
end

-- props may carry `Scale` (a UiTheme.Type entry, default Body) besides TextLabel properties.
function Ui.label(parent: Instance, text: string, size: UDim2, props: { [string]: any }?): TextLabel
	local l = Ui.make("TextLabel", {
		Size = size,
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = Ui.Colors.Text,
		Font = Enum.Font.Gotham,
		TextScaled = true,
		Parent = parent,
	})
	local scale = UiTheme.Type.Body
	if props then
		for k, v in props do
			if k == "Scale" then
				scale = v
			else
				(l :: any)[k] = v
			end
		end
	end
	Ui.constrain(l, scale)
	return l
end

-- Motion (docs/ui-style.md, Motion). Every helper below is tweens only, never yields, and
-- falls back to instant changes when the player's graphics level is 1-2 ("minimal").
local Motion, Style = UiTheme.Motion, UiTheme.MotionStyle

function Ui.reducedMotion(): boolean
	local ok, level = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
	end)
	local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	return VisualQuality.tier(if ok and type(level) == "number" then level else 0, phone) == "minimal"
end

local function info(seconds: number, style: string): TweenInfo
	return TweenInfo.new(seconds, (Enum.EasingStyle :: any)[style], (Enum.EasingDirection :: any)[Style.Direction])
end

local function tween(inst: Instance, seconds: number, style: string, goal: { [string]: any }): Tween?
	if Ui.reducedMotion() then
		for k, v in goal do
			(inst :: any)[k] = v
		end
		return nil
	end
	local t = TweenService:Create(inst, info(seconds, style), goal)
	t:Play()
	return t
end

local PRESS_INPUTS: { [Enum.UserInputType]: boolean } = {
	[Enum.UserInputType.MouseButton1] = true,
	[Enum.UserInputType.Touch] = true,
}

-- Button feel: squash to PressScale while held and spring back (Back easing); the border
-- stroke brightens on hover or gamepad selection. A stroke the caller adds later (rarity,
-- weapon) is brightened instead of a second one being made.
function Ui.pressFeel(button: GuiButton)
	local scale = Ui.make("UIScale", { Name = "PressScale", Parent = button })
	local own: UIStroke? = nil
	local base: Color3? = nil
	local baseOf: UIStroke? = nil
	local held = false
	local hovered, selected = false, false
	local function press(down: boolean)
		if held == down then
			return
		end
		held = down
		if Ui.reducedMotion() then
			scale.Scale = 1
		elseif down then
			tween(scale, Motion.PressIn, Style.PanelEasing, { Scale = Style.PressScale })
		else
			tween(scale, Motion.Press, Style.PressEasing, { Scale = 1 })
		end
	end
	local function stroke(): UIStroke
		for _, child in button:GetChildren() do
			if child:IsA("UIStroke") and child ~= own then
				if own then
					own:Destroy()
					own = nil
				end
				return child
			end
		end
		if not own then
			own = Ui.make("UIStroke", {
				Name = "HoverStroke",
				Color = Ui.Colors.Line,
				Thickness = 1.5,
				Transparency = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Parent = button,
			})
		end
		return own :: UIStroke
	end
	local function refreshStroke()
		local s = stroke()
		local lit = hovered or selected
		if baseOf ~= s then
			base, baseOf = s.Color, s
		end
		local resting = base :: Color3
		local goal: { [string]: any } = {
			Color = if lit then resting:Lerp(Ui.Colors.Text, Style.HoverLighten) else resting,
		}
		if s == own then
			goal.Transparency = if lit then 0 else 1
		end
		tween(s, Motion.Hover, "Quad", goal)
	end
	button.InputBegan:Connect(function(input: InputObject)
		if PRESS_INPUTS[input.UserInputType] or input.KeyCode == Enum.KeyCode.ButtonA then
			press(true)
		end
	end)
	button.InputEnded:Connect(function(input: InputObject)
		if PRESS_INPUTS[input.UserInputType] or input.KeyCode == Enum.KeyCode.ButtonA then
			press(false)
		end
	end)
	button.MouseEnter:Connect(function()
		hovered = true
		refreshStroke()
	end)
	button.MouseLeave:Connect(function()
		hovered = false
		press(false)
		refreshStroke()
	end)
	button.SelectionGained:Connect(function()
		selected = true
		refreshStroke()
	end)
	button.SelectionLost:Connect(function()
		selected = false
		press(false)
		refreshStroke()
	end)
end

-- Panel transitions: fade + slide PanelSlide px up in PanelIn, back down and out in PanelOut.
-- The panel takes input as soon as it starts to show and stops taking it the moment it starts
-- to hide; nothing yields. Panels with many descendants fade only their own background.
type Fade = { inst: Instance, props: { [string]: number } }
type PanelState = { token: number, position: UDim2, fades: { Fade }? }
local panelStates: { [GuiObject]: PanelState } = setmetatable({}, { __mode = "k" }) :: any
local FADE_LIMIT = 80
local FADE_PROPS: { [string]: { string } } = {
	Frame = { "BackgroundTransparency" },
	ScrollingFrame = { "BackgroundTransparency", "ScrollBarImageTransparency" },
	TextLabel = { "BackgroundTransparency", "TextTransparency", "TextStrokeTransparency" },
	TextButton = { "BackgroundTransparency", "TextTransparency", "TextStrokeTransparency" },
	TextBox = { "BackgroundTransparency", "TextTransparency" },
	ImageLabel = { "BackgroundTransparency", "ImageTransparency" },
	ImageButton = { "BackgroundTransparency", "ImageTransparency" },
	UIStroke = { "Transparency" },
}

local function captureFades(panel: GuiObject): { Fade }
	local list = { panel :: Instance }
	local descendants = panel:GetDescendants()
	if #descendants <= FADE_LIMIT then
		for _, d in descendants do
			table.insert(list, d)
		end
	end
	local fades: { Fade } = {}
	for _, inst in list do
		local names = FADE_PROPS[inst.ClassName]
		if names then
			local props: { [string]: number } = {}
			for _, name in names do
				props[name] = (inst :: any)[name]
			end
			table.insert(fades, { inst = inst, props = props })
		end
	end
	return fades
end

local function setInteractable(panel: GuiObject, on: boolean)
	pcall(function()
		(panel :: any).Interactable = on
	end)
end

function Ui.showPanel(panel: GuiObject, show: boolean)
	local state = panelStates[panel]
	if not state then
		state = { token = 0, position = panel.Position, fades = nil }
		panelStates[panel] = state
	end
	local st = state :: PanelState
	st.token += 1
	local token = st.token
	local moving = st.fades ~= nil
	if not moving then
		st.position = panel.Position
	end
	local resting = st.position
	local fades = st.fades or captureFades(panel)
	st.fades = fades
	local function settle()
		if st.token ~= token then
			return
		end
		for _, f in fades do
			for name, value in f.props do
				(f.inst :: any)[name] = value
			end
		end
		panel.Position = resting
		panel.Visible = show
		setInteractable(panel, true)
		st.fades = nil
	end
	if Ui.reducedMotion() or show == panel.Visible and not moving then
		settle()
		return
	end
	local slid = resting + UDim2.fromOffset(0, Style.PanelSlide)
	local seconds = if show then Motion.PanelIn else Motion.PanelOut
	if show then
		if not panel.Visible then
			panel.Position = slid
			for _, f in fades do
				for name in f.props do
					(f.inst :: any)[name] = 1
				end
			end
		end
		panel.Visible = true
		setInteractable(panel, true)
	else
		setInteractable(panel, false)
	end
	local last = tween(panel, seconds, Style.PanelEasing, { Position = if show then resting else slid })
	for _, f in fades do
		local goal: { [string]: number } = {}
		for name, value in f.props do
			goal[name] = if show then value else 1
		end
		tween(f.inst, seconds, Style.PanelEasing, goal)
	end
	if last then
		last.Completed:Connect(settle)
	else
		settle()
	end
end

-- Rarity glow: a 2 px stroke in the rarity colour with a soft vertical gradient, reused if
-- the object already has one. Callers opt in; nothing calls it by default.
function Ui.rarityGlow(target: GuiObject, color: Color3): UIStroke
	local glow = target:FindFirstChild("RarityGlow")
	if not (glow and glow:IsA("UIStroke")) then
		glow = Ui.make("UIStroke", {
			Name = "RarityGlow",
			Thickness = 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = target,
		})
		Ui.make("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.5, 0.25),
				NumberSequenceKeypoint.new(1, 0.55),
			}),
			Parent = glow,
		})
	end
	local stroke = glow :: UIStroke
	stroke.Color = color
	local gradient = stroke:FindFirstChildOfClass("UIGradient")
	if gradient then
		gradient.Color = ColorSequence.new(color:Lerp(Ui.Colors.Text, 0.3), color)
	end
	return stroke
end

function Ui.button(parent: Instance, text: string, size: UDim2, onClick: () -> ()): TextButton
	local b = Ui.make("TextButton", {
		Size = size,
		BackgroundColor3 = Ui.Colors.Button,
		Text = text,
		TextColor3 = Ui.Colors.Text,
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		AutoButtonColor = true,
		Parent = parent,
	})
	Ui.constrain(b, UiTheme.Type.Body)
	b.SelectionImageObject = Ui.selectionImage()
	Ui.corner(b, UiTheme.Radius.Button)
	Ui.pressFeel(b)
	b.Activated:Connect(Ui.once(onClick))
	return b
end

-- A white glyph from UiIcons (docs/ui-style.md section 4), tinted with `color`. Returns nil
-- while the icon has no id, so the caller keeps its text fallback.
function Ui.icon(parent: Instance, name: string, size: number, color: Color3?): ImageLabel?
	local image = UiIcons.imageFor(name)
	if not image then
		return nil
	end
	return Ui.make("ImageLabel", {
		Name = "Icon",
		Size = UDim2.fromOffset(size, size),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
		Image = image,
		ImageColor3 = color or Ui.Colors.Text,
		ScaleType = Enum.ScaleType.Fit,
		Parent = parent,
	})
end

-- A thin divider line (rows in a list are separated by this instead of a box per row).
function Ui.divider(parent: Instance, order: number?): Frame
	return Ui.make("Frame", {
		Name = "Divider",
		Size = UDim2.new(1, -8, 0, UiTheme.Components.Divider),
		BackgroundColor3 = Ui.Colors.Line,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		LayoutOrder = order or 0,
		Parent = parent,
	})
end

-- Chip / pill: an optional 16 px icon and a short bold number or word, Surface at 0.5, radius
-- full (ui-style section 3). `props` may set any TextLabel property (Position, TextColor3...).
function Ui.chip(parent: Instance, text: string, size: UDim2?, props: { [string]: any }?, icon: string?): TextLabel
	local chip = Ui.make("TextLabel", {
		Size = size or UDim2.fromOffset(96, UiTheme.Components.ChipHeight),
		BackgroundColor3 = Ui.Colors.Surface,
		BackgroundTransparency = 0.5,
		Text = text,
		TextColor3 = Ui.Colors.Text,
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		Parent = parent,
	})
	Ui.constrain(chip, UiTheme.Type.Number)
	Ui.make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = chip })
	local glyph = if icon then Ui.icon(chip, icon, UiTheme.Components.ChipIcon, chip.TextColor3) else nil
	local pad = UiTheme.Space.Sm
	if glyph then
		glyph.AnchorPoint = Vector2.new(0, 0.5)
		glyph.Position = UDim2.new(0, pad, 0.5, 0)
	end
	Ui.make("UIPadding", {
		PaddingLeft = UDim.new(0, if glyph then pad + UiTheme.Components.ChipIcon + 4 else pad),
		PaddingRight = UDim.new(0, pad),
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 4),
		Parent = chip,
	})
	if props then
		for k, v in props do
			(chip :: any)[k] = v
		end
	end
	if glyph and props and props.TextColor3 then
		glyph.ImageColor3 = props.TextColor3
	end
	return chip
end

-- Tab (icon first): a 44 x 44 button, Surface at 0.4, the 28 px icon centred and a caption
-- under it (max 11). Without an icon id the caption sits inside the button instead.
-- Use Ui.setTabSelected for the Go tint and the 2 px underline.
function Ui.tab(parent: Instance, text: string, onClick: () -> (), icon: string?): TextButton
	local size = UiTheme.Components.Tab
	local holder = Ui.make("Frame", {
		Name = "Tab_" .. text,
		Size = UDim2.fromOffset(size, size + UiTheme.Components.TabCaption),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	local tab = Ui.make("TextButton", {
		Name = "Button",
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = Ui.Colors.Surface,
		BackgroundTransparency = 0.4,
		Text = "",
		TextColor3 = Ui.Colors.Text,
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		AutoButtonColor = true,
		Parent = holder,
	})
	Ui.constrain(tab, UiTheme.Type.Caption)
	tab.SelectionImageObject = Ui.selectionImage()
	Ui.corner(tab, UiTheme.Radius.Button)
	local glyph = if icon then Ui.icon(tab, icon, UiTheme.Components.TabIcon) else nil
	if glyph then
		Ui.label(holder, text, UDim2.new(1, 8, 0, UiTheme.Components.TabCaption), {
			Name = "Caption",
			Position = UDim2.new(0.5, 0, 0, size),
			AnchorPoint = Vector2.new(0.5, 0),
			Scale = { UiTheme.Type.Caption[1], 11 },
			TextColor3 = Ui.Colors.Dim,
			TextStrokeTransparency = 0.4,
		})
	else
		tab.Text = text
	end
	Ui.make("Frame", {
		Name = "Underline",
		Size = UDim2.new(0.6, 0, 0, 2),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		BackgroundColor3 = Ui.Colors.Accent,
		BorderSizePixel = 0,
		Visible = false,
		Parent = tab,
	})
	Ui.pressFeel(tab)
	tab.Activated:Connect(Ui.once(onClick))
	return tab
end

function Ui.setTabSelected(tab: TextButton, selected: boolean)
	local underline = tab:FindFirstChild("Underline")
	if underline and underline:IsA("GuiObject") then
		underline.Visible = selected
	end
	local glyph = tab:FindFirstChild("Icon")
	if glyph and glyph:IsA("ImageLabel") then
		glyph.ImageColor3 = if selected then Ui.Colors.Accent else Ui.Colors.Text
	end
	tab.TextColor3 = if selected then Ui.Colors.Accent else Ui.Colors.Text
end

-- Toggle (settings): a 48 x 28 track with a 22 px knob; off = Surface track, on = Go track,
-- the toggle_on / toggle_off glyph in the knob. While those ids are nil the knob shows the
-- localized "On" / "Off" text instead. Returns the button and a setter for refreshes.
function Ui.toggle(parent: Instance, initial: boolean, onChanged: (boolean) -> ()): (TextButton, (boolean) -> ())
	local c = UiTheme.Components
	local toggle = Ui.make("TextButton", {
		Name = "Toggle",
		Size = UDim2.fromOffset(c.ToggleWidth, c.ToggleHeight),
		BackgroundColor3 = Ui.Colors.Surface,
		Text = "",
		AutoButtonColor = false,
		Parent = parent,
	})
	toggle.SelectionImageObject = Ui.selectionImage()
	Ui.make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = toggle })
	local inset = (c.ToggleHeight - c.ToggleKnob) / 2
	local knob = Ui.make("Frame", {
		Name = "Knob",
		Size = UDim2.fromOffset(c.ToggleKnob, c.ToggleKnob),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Ui.Colors.Text,
		BorderSizePixel = 0,
		Parent = toggle,
	})
	Ui.make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = knob })
	local onIcon = Ui.icon(knob, "toggle_on", c.ToggleGlyph, Ui.Colors.Accent)
	local offIcon = Ui.icon(knob, "toggle_off", c.ToggleGlyph, Ui.Colors.Panel)
	local fallback = Ui.label(toggle, "", UDim2.new(1, -c.ToggleKnob - 2 * inset, 1, 0), {
		Name = "State",
		Scale = UiTheme.Type.Caption,
		Font = Enum.Font.GothamBold,
		Visible = onIcon == nil or offIcon == nil,
	})
	local value = initial
	local function setState(next: boolean)
		value = next
		toggle.BackgroundColor3 = if value then Ui.Colors.Accent else Ui.Colors.Surface
		knob.Position = if value then UDim2.new(1, -c.ToggleKnob - inset, 0.5, 0) else UDim2.new(0, inset, 0.5, 0)
		if onIcon and offIcon then
			onIcon.Visible, offIcon.Visible = value, not value
		end
		fallback.Text = Strings.get(if value then "settings.on" else "settings.off")
		fallback.TextColor3 = if value then Ui.Colors.Panel else Ui.Colors.Text
		fallback.Position = if value then UDim2.fromOffset(inset, 0) else UDim2.fromOffset(c.ToggleKnob + inset, 0)
		toggle:SetAttribute("On", value)
	end
	setState(initial)
	Ui.pressFeel(toggle)
	toggle.Activated:Connect(Ui.once(function()
		setState(not value)
		onChanged(value)
	end))
	return toggle, setState
end

function Ui.panel(parent: Instance, size: UDim2, position: UDim2, anchor: Vector2?): Frame
	local f = Ui.make("Frame", {
		Size = size,
		Position = position,
		AnchorPoint = anchor or Vector2.new(0, 0),
		BackgroundColor3 = Ui.Colors.Panel,
		BackgroundTransparency = UiTheme.PanelTransparency,
		Parent = parent,
	})
	Ui.corner(f, UiTheme.Radius.Panel)
	Ui.make("UIPadding", {
		PaddingTop = UDim.new(0, UiTheme.Components.PanelPadding),
		PaddingBottom = UDim.new(0, UiTheme.Components.PanelPadding),
		PaddingLeft = UDim.new(0, UiTheme.Components.PanelPadding),
		PaddingRight = UDim.new(0, UiTheme.Components.PanelPadding),
		Parent = f,
	})
	return f
end

function Ui.list(parent: Instance, size: UDim2): ScrollingFrame
	local s = Ui.make("ScrollingFrame", {
		Size = size,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		Selectable = false, -- the cards inside are selected, never the empty list (a dead end)
		Parent = parent,
	})
	Ui.make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = s })
	return s
end

function Ui.clear(container: Instance)
	for _, c in container:GetChildren() do
		if not c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
end

function Ui.rarityColor(itemDb: any, rarity: string): Color3
	local r = itemDb.Rarities[rarity]
	local c = if r then r.color else { 255, 255, 255 }
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- Small reusable shop card. The button always opens detail, even if buying is
-- currently blocked; only the detail bar sends requests.
function Ui.offerCard(parent: Instance, offer: any, selected: () -> ()): TextButton
	local card = Ui.button(parent, "", UDim2.fromOffset(96, 110), selected)
	card.Name = "Offer_" .. offer.id
	card.LayoutOrder = offer.order
	card.BackgroundTransparency = if offer.dimmed then 0.65 else 0.25
	card.AutoButtonColor = not offer.dimmed
	local art = Ui.make("Frame", {
		Size = UDim2.new(1, 0, 0, 32),
		Position = UDim2.fromOffset(0, 4),
		BackgroundTransparency = 1,
		Parent = card,
	})
	if offer.swatch then
		local swatch = Ui.make("Frame", {
			Size = UDim2.fromOffset(28, 22),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = offer.swatch,
			BackgroundTransparency = if offer.dimmed then 0.5 else 0,
			BorderSizePixel = 0,
			Parent = art,
		})
		Ui.corner(swatch, UiTheme.Space.Xs)
	else
		local image = if offer.glyph then Ui.icon(art, offer.glyph, 30, offer.tint) else nil
		if offer.image then
			image = Ui.make("ImageLabel", {
				Size = UDim2.fromOffset(30, 30),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 1,
				Image = offer.image,
				ScaleType = Enum.ScaleType.Fit,
				Parent = art,
			})
		end
		local initials = Ui.label(art, offer.initials, UDim2.fromScale(1, 1), {
			TextColor3 = if offer.dimmed then Ui.Colors.Dim else offer.tint,
			Font = Enum.Font.GothamBold,
			Scale = UiTheme.Type.Title,
		})
		if image then
			image.ImageTransparency = if offer.dimmed then 0.5 else 0
			local function updateFallback()
				initials.Visible = not image.IsLoaded
			end
			image:GetPropertyChangedSignal("IsLoaded"):Connect(updateFallback)
			updateFallback()
		end
	end
	if offer.weapon then
		Ui.make("UIStroke", {
			Color = offer.tint,
			Thickness = 1.5,
			Transparency = if offer.dimmed then 0.5 else 0,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = card,
		})
	end
	Ui.label(card, offer.name, UDim2.new(1, -8, 0, 26), {
		Name = "OfferName",
		Position = UDim2.fromOffset(4, 38),
		Scale = { 9, 11 },
		TextColor3 = if offer.dimmed then Ui.Colors.Dim else Ui.Colors.Text,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	Ui.label(card, offer.badge or "", UDim2.new(1, -8, 0, 15), {
		Position = UDim2.fromOffset(4, 64),
		TextColor3 = if offer.dimmed then Ui.Colors.Warn else Ui.Colors.Dim,
		Scale = UiTheme.Type.Caption,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	Ui.chip(card, offer.cost, UDim2.new(1, -8, 0, 22), {
		Name = "Price",
		Position = UDim2.new(0, 4, 1, -26),
		TextColor3 = if offer.dimmed then Ui.Colors.Dim else Ui.Colors.Warn,
	}, offer.costGlyph)
	return card
end

-- OT-138: the raid quest tracker card (it waits for the RaidHud gui, so the hub never shows it).
-- Only in the game: the offline tests load this file with stand-in globals.
local function startQuestTracker()
	require(script.Parent:WaitForChild("QuestTracker")).start()
end
if typeof(script) == "Instance" then
	task.defer(function()
		local ok, err = (pcall :: any)(startQuestTracker)
		if not ok then
			warn(`[EX] quest tracker failed: {err}`)
		end
	end)
end

return Ui
