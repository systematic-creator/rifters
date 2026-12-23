--!strict
-- Thumb-sized touch buttons for ContextActionService actions. The actions are bound by
-- the HUD (with createTouchButton = true); this module sizes and places their buttons
-- with InputMode.layout (clear of Roblox's jump button and move stick, mirrored for
-- left hands) and hides them unless the player is on touch right now.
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

-- Every managed name, in the order manage() was called. One layout covers them all, so a
-- later caller (the class kit buttons, OT-286) gets spots after the raid HUD's buttons
-- instead of landing on top of them.
local all: { string } = {}
local hooked = false

-- names: CAS action names, most used first (they get the spots nearest the thumb).
function MobileControls.manage(names: { string })
	for _, name in names do
		if not table.find(all, name) then
			table.insert(all, name)
		end
	end
	local function update()
		local w, h = Device.screen()
		local layout = InputMode.layout(all, w, h, 0, Device.settings.buttonScale, Device.settings.leftHanded)
		local show = Device.isTouch()
		local inset = GuiService:GetGuiInset()
		for _, name in all do
			local button = ContextActionService:GetButton(name)
			local spot = layout[name]
			if button and spot then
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
