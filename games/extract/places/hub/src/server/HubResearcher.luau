--!strict
-- H11. Face the open tent and the temporary bench toward the camp core.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local HubLayout = require(Shared:WaitForChild("HubLayout"))
local HubSeams = require(script.Parent:WaitForChild("HubSeams"))

local HubResearcher = {}

local function padFrame(): CFrame?
	for _, plan in HubSeams.plan() do
		if plan.pad == "researcher" then
			for _, piece in plan.pieces do
				if piece.name == "Pad" then
					local x, z = HubSeams.position(piece)
					local top = HubLayout.Plaza.top + piece.y + piece.size[1] / 2
					return CFrame.new(x, top, z) * CFrame.Angles(0, -math.rad(piece.angle), 0)
				end
			end
		end
	end
	return nil
end

function HubResearcher.build(parent: Instance): Model?
	-- hub_budget supplies module tokens instead of a Shared instance and previews V2 unconditionally.
	if typeof(Shared) == "Instance" then
		local Config = require(Shared:WaitForChild("Config"))
		if not Config.Hub.LayoutV2 then
			return nil
		end
	end
	local base = padFrame()
	if not base then
		return nil
	end
	local tent = Instance.new("Model")
	tent.Name = "ResearcherTent"
	local function part(
		name: string,
		size: Vector3,
		offset: CFrame,
		color: Color3,
		material: Enum.Material,
		solid: boolean?
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = base * offset
		p.Color = color
		p.Material = material
		p.Anchored = true
		p.CanCollide = solid == true
		p.CanQuery = p.CanCollide
		p.CanTouch = false
		p.CastShadow = size.Y >= 4
		p.Parent = tent
		return p
	end

	local wood = Color3.fromRGB(118, 86, 60)
	local canvas = Color3.fromRGB(222, 196, 150)
	local teal = Color3.fromRGB(41, 101, 103)
	local cloth = Enum.Material.Fabric
	local v, cf = Vector3.new, CFrame.new
	tent.PrimaryPart = part("Ridge", v(0.35, 0.35, 6.2), cf(0, 8, 0), wood, Enum.Material.Wood)
	part("Back", v(7, 6, 0.15), cf(0, 3, -2.65), canvas, cloth, true)
	for _, s in { -1, 1 } do
		part(
			"Fly",
			v(math.sqrt(20), 0.18, 6),
			cf(s * 2, 7, 0) * CFrame.Angles(0, 0, -s * math.atan(0.5)),
			canvas,
			cloth
		)
		part("Side", v(0.15, 6.25, 5.3), cf(s * 3.5, 3.125, 0), canvas, cloth, true)
		part("Curtain", v(1, 6.3, 0.2), cf(s * 3, 3.15, 2.65), teal, cloth)
		for _, endSign in { -1, 1 } do
			part("Pole", v(0.24, 6.25, 0.24), cf(s * 3.5, 3.125, endSign * 2.65), wood, Enum.Material.Wood)
			-- Seat the feet 0.15 studs into the slate pad.
			part("Leg", v(0.3, 2.75, 0.3), cf(s * 1.8, 1.225, 4 + endSign * 0.6), wood, Enum.Material.Wood)
		end
	end
	part("TemporaryWorkbench", v(4.5, 0.3, 2), cf(0, 2.75, 4), wood, Enum.Material.WoodPlanks, true)
	part(
		"Notes",
		v(1.4, 0.06, 1),
		cf(-0.9, 2.93, 4) * CFrame.Angles(0, 0.2, 0),
		Color3.fromRGB(235, 219, 177),
		Enum.Material.SmoothPlastic
	)
	local glow = Color3.fromRGB(64, 224, 204)
	part("Sample", v(0.55, 0.55, 0.55), cf(1, 3.175, 4), glow, Enum.Material.Neon)

	part("Cloak", v(2, 3.6, 1.2), cf(0, 1.8, 0), teal, cloth, true)
	part("Mantle", v(2.5, 0.65, 1.5), cf(0, 3.45, 0), canvas, cloth)
	local hood = part("Hood", v(1.8, 1.8, 1.8), cf(0, 4.5, 0), teal, cloth)
	hood.Shape = Enum.PartType.Ball
	part("Mask", v(1.22, 1.2, 0.5), cf(0, 4.45, 0.68), Color3.fromRGB(31, 39, 45), cloth)
	for _, s in { -1, 1 } do
		part("Lens", v(0.32, 0.14, 0.08), cf(s * 0.28, 4.55, 0.94), glow, Enum.Material.Neon)
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ResearcherTalk"
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.ObjectText = "Researcher"
	prompt.ActionText = "Talk"
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 9
	prompt.Parent = hood
	tent.Parent = parent
	return tent
end

return HubResearcher
