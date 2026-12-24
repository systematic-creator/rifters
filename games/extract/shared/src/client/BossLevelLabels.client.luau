--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local booted = false

local function boot(gui: Instance)
	if booted or gui.Name ~= "RaidHud" or not gui:IsA("ScreenGui") then
		return
	end
	booted = true

	local Label = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BossLevelLabel"))
	local Device = require(script.Parent:WaitForChild("Device"))
	local safe = gui:WaitForChild("Root"):WaitForChild("Safe")
	local width, height = if Device.tenFoot then 208 else 164, if Device.tenFoot then 48 else 38
	local labels: { [Model]: BillboardGui } = {}

	local function track(model: Instance)
		if not model:IsA("Model") or labels[model] then
			return
		end
		local board = Instance.new("BillboardGui")
		board.Name = "BossLevelLabel"
		board.Size = UDim2.fromOffset(width, height)
		board.SizeOffset = Vector2.new(0, 0.5)
		board.LightInfluence = 0
		board.Enabled = false
		board.Parent = playerGui
		labels[model] = board

		local caption = Instance.new("TextLabel")
		caption.Size = UDim2.fromScale(1, 1)
		caption.BackgroundColor3 = Color3.fromRGB(19, 25, 35)
		caption.BackgroundTransparency = 0.2
		caption.BorderSizePixel = 0
		caption.TextColor3 = Color3.fromRGB(242, 246, 255)
		caption.Font = Enum.Font.GothamMedium
		caption.TextSize = if Device.tenFoot then 18 else 14
		caption.Parent = board

		local function refresh()
			caption.Text = Label.text(model.Name, model:GetAttribute("ex_level"))
		end
		local changed = model:GetAttributeChangedSignal("ex_level"):Connect(refresh)
		board.Destroying:Once(function()
			changed:Disconnect()
		end)
		refresh()
	end

	CollectionService:GetInstanceRemovedSignal("EX_Killer"):Connect(function(model)
		if model:IsA("Model") and labels[model] then
			labels[model]:Destroy()
			labels[model] = nil
		end
	end)
	CollectionService:GetInstanceAddedSignal("EX_Killer"):Connect(track)
	for _, model in CollectionService:GetTagged("EX_Killer") do
		track(model)
	end

	-- The projected anchor is the bottom centre of the caption. Reserve the
	-- live HUD rectangles, including the shared chase and extraction line.
	local function clearOfHud(point: Vector3): boolean
		local area = Device.safeArea()
		local left, right = point.X - width / 2, point.X + width / 2
		local top = point.Y - height
		if left < area.x or right > area.x + area.w or top < area.y or point.Y > area.y + area.h then
			return false
		end
		for _, item in safe:GetChildren() do
			if item:IsA("GuiObject") and item.Visible then
				local min = item.AbsolutePosition
				local max = min + item.AbsoluteSize
				if left < max.X and right > min.X and top < max.Y and point.Y > min.Y then
					return false
				end
			end
		end
		return true
	end

	RunService.PreRender:Connect(function()
		local camera = workspace.CurrentCamera
		local character = player.Character
		local root = character and character.PrimaryPart
		for model, board in labels do
			-- The tag can arrive before the rig's parts stream in.
			local head = model:FindFirstChild("Head")
			local body = model.PrimaryPart
			local show = false
			if camera and root and body and head and head:IsA("BasePart") and model:IsDescendantOf(workspace) then
				local distance = (root.Position - body.Position).Magnitude
				if Label.visible(distance, model:GetAttribute("KnockedOut"), model:GetAttribute("State")) then
					local offset = Vector3.new(0, head.Size.Y / 2 + 0.6, 0)
					local point, onScreen = camera:WorldToScreenPoint(head.Position + offset)
					show = onScreen and clearOfHud(point)
					board.Adornee = head
					board.StudsOffsetWorldSpace = offset
				end
			end
			board.Enabled = show
		end
	end)
end

playerGui.ChildAdded:Connect(boot)
local existing = playerGui:FindFirstChild("RaidHud")
if existing then
	boot(existing)
end
