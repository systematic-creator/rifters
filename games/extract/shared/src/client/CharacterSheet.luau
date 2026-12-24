--!strict
local Actions = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local InputMode = require(Shared:WaitForChild("InputMode"))
local SafeArea = require(Shared:WaitForChild("SafeArea"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))

local Device = require(script.Parent:WaitForChild("Device"))
local Nav = require(script.Parent:WaitForChild("Nav"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local Controls = require(Shared:WaitForChild("Controls"))
local Menu = require(Shared:WaitForChild("CharacterMenuModel"))
local SkillLevels = require(Shared:WaitForChild("SkillLevels"))
local CharacterSheet = {}
function CharacterSheet.mount(gui: Instance, player: Player)
	-- Dock the outer frame in HUD units. Scale its contents independently
	-- so small HUD settings never shrink a tap target below 44 pixels.
	local frame = Ui.make("Frame", { BackgroundTransparency = 1, Parent = gui })
	local panel = Ui.panel(frame, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
	panel.Visible = false
	local zoom = Ui.make("UIScale", { Parent = panel })
	local function place()
		local w, h = Device.screen()
		local scale = math.max(0.1, Device.hudScale)
		local factor = math.max(1, scale)
		if Device.mode == "touch" then
			local rect =
				InputMode.panelRect({}, w, h, Device.mode, Device.settings.buttonScale, Device.settings.leftHanded)
			local width = rect.w / scale
			frame.Size = UDim2.fromOffset(width, math.min(460 * factor, h - 16) / scale)
			frame.AnchorPoint = Vector2.new(0, 0.5)
			frame.Position = UDim2.new(0, rect.x / scale, 0.5, 0)
		else
			-- same dock as the hub panels: inside the title-safe area, clear of the gear
			-- button and the controller hints
			local hints = Device.mode == "gamepad" and Device.settings.showHints
			local rect = SafeArea.dockRight(
				Device.safeArea(),
				500 * factor,
				460 * factor,
				500 * factor,
				460 * factor,
				SafeArea.TopReserve * scale,
				if hints then SafeArea.HintReserve * scale else 0
			)
			local r = Device.toSafeFrame(rect)
			frame.Size = UDim2.fromOffset(r.w, r.h)
			frame.AnchorPoint = Vector2.new(0, 0)
			frame.Position = UDim2.fromOffset(r.x, r.y)
		end
		-- Leave room for six rows even with controller hints on a short TV.
		factor = math.min(factor, frame.Size.Y.Offset * scale / 340)
		if Device.mode == "touch" then
			factor = math.min(factor, frame.Size.X.Offset * scale / 360)
		end
		zoom.Scale = math.max(1, factor) / scale
		panel.Size = UDim2.fromScale(1 / zoom.Scale, 1 / zoom.Scale)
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
	local contentTop = 2 * touch + 6
	local track = Ui.make("Frame", {
		Parent = panel,
		Position = UDim2.fromOffset(0, contentTop + 4),
		Size = UDim2.new(1, 0, 0, 5),
		BackgroundColor3 = Ui.Colors.Surface,
		BorderSizePixel = 0,
	})
	local fill = Ui.make("Frame", { Parent = track, BackgroundColor3 = Ui.Colors.Accent, BorderSizePixel = 0 })
	local body = Ui.make("Frame", {
		Parent = panel,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, contentTop + 12),
		Size = UDim2.new(1, 0, 1, -contentTop - touch - 18),
	})
	local index = 1
	local state: any = nil
	local blacksmithView: any = nil
	local tab = Menu.Tabs[1]
	local buttons: { [string]: TextButton } = {}
	local marks: { [string]: Frame } = {}
	local footer = Ui.make("Frame", {
		Parent = panel,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, touch),
		Position = UDim2.new(0, 0, 1, -touch),
	})
	local counter = Ui.label(footer, "", UDim2.new(0.28, 0, 0, touch))
	counter.Position = UDim2.fromScale(0.36, 0)
	local function render(step: number)
		local skillLevels: { [string]: any } = {}
		for _, id in SkillLevels.Ids do
			skillLevels[id] = player:GetAttribute("SkillLevel_" .. id)
		end
		local pages, progress = Menu.build(
			tab,
			state,
			player:GetAttribute("Class"),
			{ skillLevels = skillLevels, blacksmith = blacksmithView }
		)
		local total = #pages
		index = (index - 1 + step) % total + 1
		local page = pages[index]
		heading.Text = page.name
		footer.Visible = total > 1
		counter.Text = `{index} / {total}`
		track.Visible = index == 1 and progress ~= nil
		fill.Size = UDim2.fromScale(progress or 0, 1)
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
	Ui.button(footer, "Previous", size, function()
		render(-1)
	end)
	local forward = Ui.button(footer, "Next", size, function()
		render(1)
	end)
	forward.Position = UDim2.fromScale(0.64, 0)
	local function selectTab(id: string)
		tab = id
		index = 1
		for key, mark in marks do
			mark.Visible = key == tab
		end
		render(0)
		Nav.refocus("character")
	end

	-- Give the longer captions more room at the console text floor.
	local edges = { 0, 0.29, 0.54, 0.82, 1 }
	for i, id in Menu.Tabs do
		local button = Ui.button(panel, Menu.Labels[id], UDim2.new(edges[i + 1] - edges[i], -4, 0, touch), function()
			selectTab(id)
		end)
		button.Position = UDim2.new(edges[i], 2, 0, touch + 4)
		button.TextWrapped = false
		buttons[id] = button
		marks[id] = Ui.make("Frame", {
			Parent = button,
			BorderSizePixel = 0,
			BackgroundColor3 = Ui.Colors.Accent,
			Position = UDim2.new(0, 6, 1, -5),
			Size = UDim2.new(1, -12, 0, 3),
		})
	end

	local keys: { Enum.KeyCode } = {}
	for _, name in Controls.bindKeys("tabs") do
		table.insert(keys, (Enum.KeyCode :: any)[name])
	end
	local function switchTab(_, inputState: Enum.UserInputState, input: InputObject)
		local selected = GuiService.SelectedObject
		if not panel.Visible or (selected and not selected:IsDescendantOf(panel)) then
			return Enum.ContextActionResult.Pass
		end
		if inputState == Enum.UserInputState.Begin then
			selectTab(Menu.step(tab, if input.KeyCode == keys[1] then -1 else 1))
		end
		return Enum.ContextActionResult.Sink
	end
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if not panel.Visible then
			Actions:UnbindAction("EX_CharacterTabs")
		end
	end)
	local function refresh()
		if panel.Visible then
			render(0)
		end
	end
	player:GetAttributeChangedSignal("Class"):Connect(refresh)
	for _, id in SkillLevels.Ids do
		player:GetAttributeChangedSignal("SkillLevel_" .. id):Connect(refresh)
	end
	-- Listen for the Blacksmith view without ever sending a request: the
	-- panel's State remote also reaches us when the Blacksmith sends it.
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("Blacksmith", 30)
		local stateEvent = if folder then folder:WaitForChild("State", 30) else nil
		if stateEvent and stateEvent:IsA("RemoteEvent") then
			stateEvent.OnClientEvent:Connect(function(view: any)
				if type(view) == "table" then
					blacksmithView = view
					refresh()
				end
			end)
		end
	end)
	return {
		update = function(snapshot: any)
			state = snapshot
			refresh()
		end,
		open = function()
			selectTab(Menu.Tabs[1])
			panel.Visible = true
			Nav.open("character", {
				root = panel,
				first = function()
					return buttons[tab]
				end,
				trap = true,
				hints = Controls.PanelHints,
				onClose = function()
					panel.Visible = false
				end,
			})
			Actions:BindActionAtPriority(
				"EX_CharacterTabs",
				switchTab,
				false,
				Enum.ContextActionPriority.High.Value + 1,
				table.unpack(keys)
			)
		end,
	}
end
return CharacterSheet
