--!strict
-- OT-122: the Butcher's authored primitive rig (26 parts with OT-275's hood drape, apron strap
-- and pocket, and sharpening steel). A huge, heavy figure (8.8 studs,
-- over 5 studs across the shoulders): thick legs and boots, a broad torso with a plain
-- canvas apron and a leather belt, big shoulders and arms, a hood over a dull, featureless
-- mask with two dark slits, and a long cleaver hanging from the right hand - a flat, tall
-- blade with a darker spine and a wooden grip, so it reads as a cleaver, not a bar.
-- Heavy and threatening, not gory: no blood, meat or carcass props. No eyes, lights,
-- meshes, decals, unions or asset ids; only the root collides.
local Rig = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

function Rig.build(killer: any, position: Vector3): Model
	local look = killer.look
	local model = Instance.new("Model")
	model.Name = killer.name

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.CFrame = CFrame.new(position)
	root.Transparency = 1
	root.Anchored = false
	root.CanCollide = true
	root.Parent = model

	local function add(name: string, size: Vector3, color: Color3, offset: CFrame, material: Enum.Material): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.CFrame = root.CFrame * offset
		p.Material = material
		p.Anchored = false
		p.CanCollide = false
		p.Massless = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = model
		local joint = Instance.new("WeldConstraint")
		joint.Part0 = root
		joint.Part1 = p
		joint.Parent = p
		return p
	end

	local clothes = rgb(look.body)
	local mask = rgb(look.mask)
	local steel = rgb(look.weapon.color)
	local apron = Color3.fromRGB(150, 142, 124) -- plain canvas, no stains
	local leather = Color3.fromRGB(46, 36, 28)
	local dark = Color3.fromRGB(14, 12, 12)
	local wood = Color3.fromRGB(86, 62, 42)
	local fabric = Enum.Material.Fabric
	-- Forward is -Z. The ground is 3 studs under the root (HipHeight 2); the top is at 5.8.

	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		add(
			"Boot" .. tag,
			Vector3.new(1.2, 0.7, 1.6),
			dark,
			CFrame.new(side * 0.75, -2.65, -0.15),
			Enum.Material.Leather
		)
		add("Leg" .. tag, Vector3.new(1.1, 2.4, 1.1), clothes, CFrame.new(side * 0.75, -1.1, 0), fabric)
	end

	add("Body", Vector3.new(3.4, 3.6, 1.9), clothes, CFrame.new(0, 1.9, 0), fabric)
	add("Apron", Vector3.new(2.7, 3.9, 0.12), apron, CFrame.new(0, 1.55, -1.0), fabric)
	add("Belt", Vector3.new(3.5, 0.35, 2.0), leather, CFrame.new(0, 0.5, 0), Enum.Material.Leather)
	-- OT-275: a leather neck strap and a darker canvas pocket on the apron, and a sharpening
	-- steel hanging from the belt (a tool, not a blade).
	add("ApronStrap", Vector3.new(1.0, 0.15, 0.1), leather, CFrame.new(0, 3.55, -1.0), Enum.Material.Leather)
	add("ApronPocket", Vector3.new(1.2, 0.7, 0.06), apron:Lerp(dark, 0.25), CFrame.new(0, 1.0, -1.09), fabric)
	add("SharpenSteel", Vector3.new(0.12, 1.4, 0.12), steel, CFrame.new(-1.2, -0.3, -0.95), Enum.Material.Metal)

	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		add("Shoulder" .. tag, Vector3.new(1.2, 1.0, 2.0), clothes, CFrame.new(side * 2.0, 3.3, 0), fabric)
		add("Arm" .. tag, Vector3.new(1.0, 3.2, 1.0), clothes, CFrame.new(side * 2.1, 1.3, 0), fabric)
		add("Hand" .. tag, Vector3.new(0.9, 0.9, 0.9), leather, CFrame.new(side * 2.1, -0.6, 0), Enum.Material.Leather)
	end

	local headAt = CFrame.new(0, 4.8, -0.1)
	add("Head", Vector3.new(1.8, 1.9, 1.7), clothes, headAt, fabric)
	add("Hood", Vector3.new(1.9, 0.3, 1.8), clothes, headAt * CFrame.new(0, 0.85, 0), fabric)
	-- OT-275: the hood falls over the back of the shoulders.
	add("HoodDrape", Vector3.new(1.9, 1.2, 0.25), clothes, headAt * CFrame.new(0, -0.5, 0.85), fabric)
	add("Mask", Vector3.new(1.6, 1.5, 0.2), mask, headAt * CFrame.new(0, -0.05, -0.9), Enum.Material.SmoothPlastic)
	for _, x in { -0.35, 0.35 } do
		add(
			if x < 0 then "MaskSlitL" else "MaskSlitR",
			Vector3.new(0.35, 0.12, 0.05),
			dark,
			headAt * CFrame.new(x, 0.25, -1.02),
			Enum.Material.SmoothPlastic
		)
	end

	-- The cleaver: grip forward from the right hand, the tall flat blade hanging below
	-- its line, a darker spine along the top. "Weapon" is the blade.
	add("WeaponHandle", Vector3.new(0.3, 0.3, 1.1), wood, CFrame.new(2.1, -0.6, -0.6), Enum.Material.Wood)
	add("Weapon", Vector3.new(0.18, 1.5, 2.4), steel, CFrame.new(2.1, -1.2, -2.35), Enum.Material.Metal)
	add("WeaponSpine", Vector3.new(0.24, 0.15, 2.4), dark, CFrame.new(2.1, -0.45, -2.35), Enum.Material.Metal)

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.HipHeight = 2
	humanoid.RequiresNeck = false
	humanoid.BreakJointsOnDeath = false
	humanoid.MaxHealth = math.huge
	humanoid.Health = math.huge
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.Parent = model
	model.PrimaryPart = root
	model:SetAttribute("Killer", killer.id)
	model:AddTag("EX_Killer")
	return model
end

return Rig
