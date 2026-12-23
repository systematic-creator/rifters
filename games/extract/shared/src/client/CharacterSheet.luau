--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local InputMode = require(Shared:WaitForChild("InputMode"))
local SafeArea = require(Shared:WaitForChild("SafeArea"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))

local Device = require(script.Parent:WaitForChild("Device"))
local Nav = require(script.Parent:WaitForChild("Nav"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local Model = require(Shared:WaitForChild("CharacterSheetModel"))
local CharacterSheet = {}
function CharacterSheet.mount(gui: Instance, player: Player)
	local panel = Ui.panel(gui, UDim2.fromOffset(420, 460), UDim2.fromScale(0, 0))
	panel.Visible = false
	Ui.make("UISizeConstraint", { MaxSize = Vector2.new(440, 460), Parent = panel })
	local function place()
		local w, h = Device.screen()
		local scale = math.max(0.1, Device.hudScale)
		if Device.mode == "touch" then
			local rect =
				InputMode.panelRect({}, w, h, Device.mode, Device.settings.buttonScale, Device.settings.leftHanded)
			local width = math.min(rect.w / scale, 440)
			panel.Size = UDim2.fromOffset(width, math.min(460, h / scale - 16))
			panel.AnchorPoint = Vector2.new(0, 0.5)
			panel.Position = UDim2.new(0, rect.x / scale + (rect.w / scale - width) / 2, 0.5, 0)
		else
			-- same dock as the hub panels: inside the title-safe area, clear of the gear
			-- button and the controller hints
			local hints = Device.mode == "gamepad" and Device.settings.showHints
			local rect = SafeArea.dockRight(
				Device.safeArea(),
				420 * scale,
				460 * scale,
				440 * scale,
				460 * scale,
				SafeArea.TopReserve * scale,
				if hints then SafeArea.HintReserve * scale else 0
			)
			local r = Device.toSafeFrame(rect)
			panel.Size = UDim2.fromOffset(r.w, r.h)
			panel.AnchorPoint = Vector2.new(0, 0)
			panel.Position = UDim2.fromOffset(r.x, r.y)
		end
	end
	place()
	Device.onChange(place)
	local touch = UiTheme.Touch
	local heading = Ui.label(
		panel,
		"",
		UDim2.new(1, -touch - 8, 0, touch),
		{ Scale = UiTheme.Type.Title, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Ui.Colors.Accent }
	)
	local close = Ui.button(panel, "X", UDim2.fromOffset(touch, touch), function()
		panel.Visible = false
		Nav.close("character")
	end)
	close.Position = UDim2.new(1, -touch, 0, 0)
	local track = Ui.make("Frame", {
		Parent = panel,
		Position = UDim2.fromOffset(0, touch + 6),
		Size = UDim2.new(1, 0, 0, 5),
		BackgroundColor3 = Ui.Colors.Surface,
		BorderSizePixel = 0,
	})
	local fill = Ui.make("Frame", { Parent = track, BackgroundColor3 = Ui.Colors.Accent, BorderSizePixel = 0 })
	local body = Ui.make("Frame", {
		Parent = panel,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, touch + 16),
		Size = UDim2.new(1, 0, 1, -2 * touch - 24),
	})
	local index = 1
	local state: any = nil
	local counter = Ui.label(panel, "", UDim2.new(0.28, 0, 0, touch))
	counter.Position = UDim2.new(0.36, 0, 1, -touch)
	local function render(step: number)
		local sheet = Model.build(state, player:GetAttribute("Class"))
		local total = #sheet.pages
		index = (index - 1 + step) % total + 1
		local page = sheet.pages[index]
		heading.Text = page.name
		counter.Text = `{index} / {total}`
		track.Visible = index == 1 and sheet.progress ~= nil
		fill.Size = UDim2.fromScale(sheet.progress or 0, 1)
		Ui.clear(body)
		for i, row in page.rows do
			local label = Ui.label(
				body,
				row,
				UDim2.fromScale(1, 1 / #page.rows),
				{ TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left }
			)
			label.Position = UDim2.fromScale(0, (i - 1) / #page.rows)
		end
	end
	local size = UDim2.new(0.36, 0, 0, touch)
	local previous = Ui.button(panel, "Previous", size, function()
		render(-1)
	end)
	previous.Position = UDim2.new(0, 0, 1, -touch)
	local forward = Ui.button(panel, "Next", size, function()
		render(1)
	end)
	forward.Position = UDim2.new(0.64, 0, 1, -touch)
	local function refresh()
		if panel.Visible then
			render(0)
		end
	end
	player:GetAttributeChangedSignal("Class"):Connect(refresh)
	return {
		update = function(snapshot: any)
			state = snapshot
			refresh()
		end,
		open = function()
			index = 1
			render(0)
			panel.Visible = true
			Nav.open("character", {
				root = panel,
				first = forward,
				trap = true,
				hints = { "select", "back" },
				onClose = function()
					panel.Visible = false
				end,
			})
		end,
	}
end
return CharacterSheet
