--!strict
-- UI design tokens (docs/ui-style.md, decision D32). Pure data: plain numbers and arrays, no
-- Roblox types, so Lune can test it. client/Ui.luau turns the colours into Color3.
-- RGB arrays are { r, g, b } in 0-255.
export type Rgb = { number }

local UiTheme = {}

UiTheme.Palette = {
	Ink = { 16, 18, 24 }, -- panel base
	Surface = { 30, 33, 42 }, -- slots, buttons, pills
	SurfaceHi = { 46, 50, 63 }, -- pressed / selected
	Line = { 78, 84, 102 }, -- thin dividers and rings
	Text = { 238, 240, 244 },
	TextDim = { 150, 156, 170 },
	Go = { 120, 255, 140 }, -- primary action, extract, selection
	Info = { 110, 190, 255 }, -- stamina, neutral info
	Warn = { 255, 200, 90 }, -- flashlight, coins, low battery
	Danger = { 255, 90, 90 }, -- chase, damage
} :: { [string]: Rgb }

-- Type scale: { min, max } text sizes at HUD scale 1 (UITextSizeConstraint).
UiTheme.Type = {
	Title = { 14, 20 },
	Body = { 11, 16 },
	Caption = { 9, 12 },
	Number = { 11, 18 },
	Big = { 18, 40 },
} :: { [string]: { number } }

UiTheme.Radius = { Panel = 10, Slot = 8, Button = 8 }
UiTheme.Space = { Xs = 4, Sm = 8, Md = 12, Lg = 16 }
UiTheme.Touch = 44 -- smallest tap target
UiTheme.SlotGap = 6
UiTheme.PanelTransparency = 0.35
UiTheme.SlotStroke = 1.5
UiTheme.Components = {
	PanelPadding = 12,
	Tab = 44,
	ChipHeight = 28,
	ToggleWidth = 48,
	ToggleHeight = 28,
	ToggleKnob = 22,
	ToggleGlyph = 18, -- toggle_on / toggle_off on the knob
	TabIcon = 28,
	TabCaption = 14, -- the caption row under a tab
	ChipIcon = 16,
	StatusIcon = 24, -- squad / leave in the status line
	Divider = 1,
	ToastHeight = 24,
} :: { [string]: number }

-- Motion (docs/ui-style.md section 3, Motion). Durations in seconds; easing names are
-- Enum.EasingStyle / Enum.EasingDirection names, so this stays pure data. Ui.luau skips every
-- tween when the graphics tier is "minimal" (levels 1-2).
UiTheme.Motion = {
	PressIn = 0.06, -- button squash on press
	Press = 0.12, -- spring back after press
	Hover = 0.1, -- stroke brighten on hover or gamepad selection
	PanelIn = 0.15, -- panel fade + slide in
	PanelOut = 0.1, -- panel fade + slide out
} :: { [string]: number }
UiTheme.MotionStyle = {
	PressScale = 0.94, -- UIScale while held
	PanelSlide = 12, -- px a panel travels while fading
	PressEasing = "Back",
	PanelEasing = "Quad",
	Direction = "Out",
	HoverLighten = 0.45, -- how far a hovered stroke moves toward Text (0-1)
}

-- Inventory slot edge: 64 on phones, 72 on tablets and PC, 88 on TV (10-foot UI).
function UiTheme.slotSize(screenWidth: number, screenHeight: number, tenFoot: boolean): number
	if tenFoot then
		return 88
	end
	if math.min(screenWidth, screenHeight) <= 500 then
		return 64
	end
	return 72
end

-- Slot fill: the Surface colour tinted `amount` (0-1) toward a rarity colour.
function UiTheme.tint(base: Rgb, toward: Rgb, amount: number): Rgb
	local t = math.clamp(amount, 0, 1)
	return {
		math.floor(base[1] + (toward[1] - base[1]) * t + 0.5),
		math.floor(base[2] + (toward[2] - base[2]) * t + 0.5),
		math.floor(base[3] + (toward[3] - base[3]) * t + 0.5),
	}
end

-- WCAG relative luminance contrast of two colours (used by the tests).
function UiTheme.contrast(a: Rgb, b: Rgb): number
	local function lum(c: Rgb): number
		local out = {}
		for i = 1, 3 do
			local v = c[i] / 255
			out[i] = if v <= 0.03928 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4
		end
		return 0.2126 * out[1] + 0.7152 * out[2] + 0.0722 * out[3]
	end
	local la, lb = lum(a), lum(b)
	if la < lb then
		la, lb = lb, la
	end
	return (la + 0.05) / (lb + 0.05)
end

return UiTheme
