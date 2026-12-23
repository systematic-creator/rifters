--!strict
-- The escort ward (OT-165): a small hooded traveller built from primitives (5 parts plus the
-- root, no meshes, no asset ids, no lights, no drink props). 2.6 studs wide, so it never blocks
-- a 4 stud doorway; about 5.5 studs tall with a pale hood and a name tag, so it reads at 20
-- studs. It cannot die: an invisible ForceField (Escort.start also locks the Dead state).
-- Killers and mobs only target players, so nothing ever chases it.
local EscortWard = {}

EscortWard.Width = 2.6 -- across the satchel and the staff
EscortWard.Height = 5.5

local CLOAK = Color3.fromRGB(70, 92, 120) -- slate blue: never the danger red
local HOOD = Color3.fromRGB(214, 206, 186)
local SKIN = Color3.fromRGB(196, 160, 128)
local SATCHEL = Color3.fromRGB(112, 84, 56)

-- Builds the ward standing on `position` (its feet) and parents it to `parent`.
function EscortWard.build(position: Vector3, parent: Instance?): Model
	local model = Instance.new("Model")
	model.Name = "EX_EscortWard"
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.Transparency = 1
	root.CanCollide, root.CanQuery, root.CanTouch = true, false, false
	root.CFrame = CFrame.new(position + Vector3.new(0, 3, 0))
	root.Parent = model
	model.PrimaryPart = root
	local function piece(name: string, size: Vector3, offset: Vector3, color: Color3, shape: Enum.PartType?)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.Fabric
		p.Shape = shape or Enum.PartType.Block
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
		p.CFrame = root.CFrame * CFrame.new(offset)
		p.Parent = model
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = root, p
		weld.Parent = p
	end
	piece("Cloak", Vector3.new(2, 4, 1.2), Vector3.new(0, -1, 0), CLOAK)
	piece("Head", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 1.6, 0), SKIN, Enum.PartType.Ball)
	piece("Hood", Vector3.new(1.5, 0.8, 1.5), Vector3.new(0, 2.1, 0.1), HOOD)
	piece("Satchel", Vector3.new(0.8, 0.9, 0.5), Vector3.new(0.9, -0.6, 0.3), SATCHEL)
	piece("Staff", Vector3.new(0.3, 4.4, 0.3), Vector3.new(-1.05, -0.8, -0.3), SATCHEL)
	local humanoid = Instance.new("Humanoid")
	humanoid.RequiresNeck = false
	humanoid.BreakJointsOnDeath = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HipHeight = 2
	humanoid.Parent = model
	local shield = Instance.new("ForceField")
	shield.Visible = false
	shield.Parent = model
	local tag = Instance.new("BillboardGui")
	tag.Name = "NameTag"
	tag.Size = UDim2.fromOffset(120, 28)
	tag.StudsOffset = Vector3.new(0, 3.5, 0)
	tag.MaxDistance = 60
	tag.Parent = root
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = "Ward"
	label.TextSize = 18
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = HOOD
	label.TextStrokeTransparency = 0.4
	label.Parent = tag
	model.Parent = parent
	return model
end

return EscortWard
