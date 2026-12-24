--!strict
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Client = script.Parent.Parent:WaitForChild("FrameworkClient")
local HubLevelCard = require(Shared:WaitForChild("HubLevelCard"))
local Net = require(Shared:WaitForChild("Net"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local Device = require(Client:WaitForChild("Device"))
local Ui = require(Client:WaitForChild("Ui"))

local screen = Ui.make("ScreenGui", {
	Name = "HubLevelCard",
	ResetOnSpawn = false,
	DisplayOrder = 1,
	Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
})
local _, safe = Device.applyScale(screen)
-- Clear the chips, status and pinned objective (which extends below LevelBanner).
local top = 8 + UiTheme.Components.ChipHeight + 4 + UiTheme.Touch + 4 + UiTheme.Touch + 8
local card = Ui.panel(safe, UDim2.new(), UDim2.new(0.5, 0, 0, top), Vector2.new(0.5, 0))
card.Visible = false
local labels = {}
for i = 1, 3 do
	labels[i] = Ui.label(card, "", UDim2.fromScale(1, 1 / 3), {
		Position = UDim2.fromScale(0, (i - 1) / 3),
		TextColor3 = if i == 1 then Ui.Colors.Info else Ui.Colors.Text,
		Font = if i == 1 then Enum.Font.GothamBold else Enum.Font.Gotham,
		Scale = UiTheme.Type.Title,
	})
end

local function dismiss()
	card.Visible = false
end

local function layout()
	local area = Device.toSafeFrame(Device.safeArea())
	local height = math.min(96, area.h - top - 8)
	if Device.settings.popups == "Off" or height < 84 then
		dismiss()
		return
	end
	card.Size = UDim2.fromOffset(math.min(300, area.w), height)
end

Device.onChange(layout)
-- Observe input without binding actions or adding a selectable control.
card.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		dismiss()
	end
end)
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonA or input.KeyCode == Enum.KeyCode.ButtonB then
		dismiss()
	end
end)

local previous: number? = nil
local generation = 0
Net.get("HubState").OnClientEvent:Connect(function(snapshot: any)
	local mode = Device.settings.popups
	local level, lines = HubLevelCard.step(previous, snapshot, mode)
	previous = level
	if not lines then
		return
	end
	for i, label in labels do
		label.Text = lines[i] or ""
	end
	card.Visible = true
	layout()
	generation += 1
	local current = generation
	task.delay(if mode == "Reduced" then 2 else 4, function()
		if current == generation then
			dismiss()
		end
	end)
end)
