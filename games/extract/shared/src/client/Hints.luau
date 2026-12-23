--!strict
-- Controller button hints (bottom right): one row per action with the button's glyph
-- (Roblox's own image from UserInputService:GetImageForKeyCode when it has one, else a text
-- chip such as "RT" or "Cross"). Shown only while a controller is the input and the
-- "Button hints" setting is on. A base set (what the buttons do now) and an overlay set
-- (what they do in the open panel) are swapped by Nav.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Controls = require(Shared:WaitForChild("Controls"))
local InputMode = require(Shared:WaitForChild("InputMode"))

local Device = require(script.Parent.Device)
local Ui = require(script.Parent.Ui)

local Hints = {}

local stack: Frame? = nil
local base: { string } = {}
local overlay: { string }? = nil

local function chip(parent: Instance, keyName: string, order: number)
	local image = Device.glyphImage(keyName)
	if image then
		Ui.make("ImageLabel", {
			Size = UDim2.fromOffset(28, 28),
			BackgroundTransparency = 1,
			Image = image,
			LayoutOrder = order,
			Parent = parent,
		})
		return
	end
	local c = Ui.make("TextLabel", {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 26),
		BackgroundColor3 = Ui.Colors.Button,
		Text = Device.glyph(keyName),
		TextColor3 = Ui.Colors.Accent,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		LayoutOrder = order,
		Parent = parent,
	})
	Ui.corner(c, 6)
	Ui.make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = c })
end

local function render()
	local frame = stack
	if not frame then
		return
	end
	Ui.clear(frame)
	local items = Controls.hintItems(overlay or base)
	frame.Visible = InputMode.showHints(Device.mode, Device.settings.showHints) and #items > 0
	if not frame.Visible then
		return
	end
	for i, item in items do
		local row = Ui.make("Frame", {
			AutomaticSize = Enum.AutomaticSize.XY,
			Size = UDim2.fromOffset(0, 28),
			BackgroundTransparency = 1,
			LayoutOrder = i,
			Parent = frame,
		})
		Ui.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = row,
		})
		Ui.make("TextLabel", {
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 28),
			BackgroundTransparency = 1,
			Text = item.label,
			TextColor3 = Ui.Colors.Text,
			Font = Enum.Font.GothamBold,
			TextSize = 18,
			TextStrokeTransparency = 0.4,
			LayoutOrder = 0,
			Parent = row,
		})
		for k, key in item.keys do
			chip(row, key, k)
			if k >= 2 then
				break -- two glyphs at most (Run: L3 or LT)
			end
		end
	end
end

function Hints.mount(parent: GuiObject, baseIds: { string })
	base = baseIds
	local f = Ui.make("Frame", {
		Name = "ControllerHints",
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		Position = UDim2.new(1, -8, 1, -8),
		AnchorPoint = Vector2.new(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = parent,
	})
	Ui.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = f,
	})
	stack = f
	Device.onChange(render)
	render()
end

-- ids: Controls action ids shown while a panel is open (nil = back to the base set).
function Hints.setOverlay(ids: { string }?)
	overlay = ids
	render()
end

return Hints
