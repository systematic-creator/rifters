--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local function start(hud: ScreenGui)
	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local Net = require(Shared:WaitForChild("Net"))
	local Rules = require(Shared:WaitForChild("EscalationHud"))
	local InputMode = require(Shared:WaitForChild("InputMode"))
	local Device = require(script.Parent.Device)
	local Ui = require(script.Parent.Ui)

	local screen = Instance.new("ScreenGui")
	screen.Name = "EscalationHud"
	screen.ResetOnSpawn = false
	screen.Enabled = false
	local label = Instance.new("TextLabel")
	label.BackgroundColor3 = Ui.Colors.Panel
	label.BackgroundTransparency = 0.15
	label.Font = Enum.Font.GothamMedium
	label.Parent = screen
	local corner = Instance.new("UICorner")
	corner.Parent = label
	screen.Parent = playerGui

	local state: any = nil
	local function refresh()
		local view = Rules.read(state, workspace:GetServerTimeNow())
		screen.Enabled = hud.Enabled and view ~= nil
		if not view then
			return
		end
		-- Stay beside the status line on phones. At large scales the taller
		-- timer row has room to move inward while keeping clear of the gear.
		local area = Device.safeArea()
		local scale = Device.hudScale
		local gap = InputMode.Gap
		local right = area.w - 52 * scale - gap
		local x = math.min(area.w / 2 + 180 * scale + gap, right - 220)
		local width = math.min(200 * math.max(1, scale), right - x)
		local size = math.max(14, InputMode.minText(Device.tenFoot), math.floor(math.min(15 * scale, width / 11)))
		label.Position = UDim2.fromOffset(area.x + x, area.y + gap)
		label.Size = UDim2.fromOffset(width, size * 2.5 + 4)
		label.TextSize = size
		label.TextColor3 = if view.warning then Ui.Colors.Warn else Ui.Colors.Text
		label.Text = view.text
	end

	local connection = Net.get("RaidState").OnClientEvent:Connect(function(packet: any)
		state = packet
		refresh()
	end)
	hud.Destroying:Connect(function()
		connection:Disconnect()
		screen:Destroy()
	end)
	while screen.Parent do
		task.wait(0.25)
		if state then
			refresh()
		end
	end
end

local booted = false
local function boot(gui: Instance)
	if booted or gui.Name ~= "RaidHud" or not gui:IsA("ScreenGui") then
		return
	end
	booted = true
	local ok, err = pcall(function()
		start(gui)
	end)
	if not ok then
		warn(`[EX] escalation HUD failed: {err}`)
	end
end

playerGui.ChildAdded:Connect(boot)
local existing = playerGui:FindFirstChild("RaidHud")
if existing then
	task.spawn(boot, existing)
end
