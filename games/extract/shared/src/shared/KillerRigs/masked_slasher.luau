--!strict
-- The Masked Slasher's authored primitive rig (23 parts; OT-275 added the hood, mask crack,
-- belt and crossguard). No uploaded assets, lights or eye effects.
local Rig = {}

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	color: Color3,
	cf: CFrame,
	material: Enum.Material
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.CFrame = cf
	p.Material = material
	p.Anchored = false
	p.CanCollide = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function weld(root: BasePart, child: BasePart)
	local joint = Instance.new("WeldConstraint")
	joint.Part0 = root
	joint.Part1 = child
	joint.Parent = child
end

local function attach(
	root: BasePart,
	model: Model,
	name: string,
	size: Vector3,
	color: Color3,
	cf: CFrame,
	material: Enum.Material
): Part
	local child = part(model, name, size, color, cf, material)
	weld(root, child)
	return child
end

function Rig.build(killer: any, position: Vector3): Model
	local look = killer.look
	local model = Instance.new("Model")
	model.Name = killer.name

	local root = part(
		model,
		"HumanoidRootPart",
		Vector3.new(2, 2, 1),
		Color3.new(0, 0, 0),
		CFrame.new(position),
		Enum.Material.SmoothPlastic
	)
	root.Transparency = 1
	root.CanCollide = true
	root.Massless = false

	local bodyColor = Color3.fromRGB(look.body[1], look.body[2], look.body[3])
	local maskColor = Color3.fromRGB(look.mask[1], look.mask[2], look.mask[3])
	local coat = Color3.fromRGB(24, 22, 24)
	local trim = Color3.fromRGB(48, 43, 43)
	local black = Color3.fromRGB(9, 8, 9)
	local steel = Color3.fromRGB(look.weapon.color[1], look.weapon.color[2], look.weapon.color[3])

	attach(
		root,
		model,
		"Body",
		Vector3.new(2.2, 3.8, 1.35),
		bodyColor,
		root.CFrame * CFrame.new(0, -1.1, 0),
		Enum.Material.Fabric
	)
	attach(
		root,
		model,
		"Coat",
		Vector3.new(2.8, 3.0, 1.55),
		coat,
		root.CFrame * CFrame.new(0, -1.5, 0.08),
		Enum.Material.Fabric
	)
	attach(
		root,
		model,
		"CoatTail",
		Vector3.new(2.4, 1.9, 0.42),
		coat,
		root.CFrame * CFrame.new(0, -3.05, 0.45),
		Enum.Material.Fabric
	)
	attach(
		root,
		model,
		"Collar",
		Vector3.new(2.15, 0.42, 1.5),
		trim,
		root.CFrame * CFrame.new(0, 0.7, 0),
		Enum.Material.Fabric
	)
	for _, side in { -1, 1 } do
		attach(
			root,
			model,
			if side < 0 then "ShoulderL" else "ShoulderR",
			Vector3.new(0.82, 0.9, 1.5),
			trim,
			root.CFrame * CFrame.new(side * 1.42, 0.1, 0),
			Enum.Material.Fabric
		)
		attach(
			root,
			model,
			if side < 0 then "ArmL" else "ArmR",
			Vector3.new(0.68, 2.8, 0.7),
			coat,
			root.CFrame * CFrame.new(side * 1.42, -1.55, 0),
			Enum.Material.Fabric
		)
		attach(
			root,
			model,
			if side < 0 then "HandL" else "HandR",
			Vector3.new(0.55, 0.55, 0.55),
			black,
			root.CFrame * CFrame.new(side * 1.42, -3.2, -0.02),
			Enum.Material.SmoothPlastic
		)
		attach(
			root,
			model,
			if side < 0 then "BootL" else "BootR",
			Vector3.new(0.86, 0.8, 1.35),
			black,
			root.CFrame * CFrame.new(side * 0.65, -3.95, -0.16),
			Enum.Material.SmoothPlastic
		)
	end

	attach(
		root,
		model,
		"Head",
		Vector3.new(1.45, 1.55, 1.35),
		bodyColor,
		root.CFrame * CFrame.new(0, 1.6, 0),
		Enum.Material.Fabric
	)
	attach(
		root,
		model,
		"Mask",
		Vector3.new(1.38, 1.42, 0.18),
		maskColor,
		root.CFrame * CFrame.new(0, 1.6, -0.72),
		Enum.Material.SmoothPlastic
	)
	attach(
		root,
		model,
		"MaskCutoutL",
		Vector3.new(0.3, 0.14, 0.06),
		black,
		root.CFrame * CFrame.new(-0.32, 1.77, -0.84),
		Enum.Material.SmoothPlastic
	)
	attach(
		root,
		model,
		"MaskCutoutR",
		Vector3.new(0.3, 0.14, 0.06),
		black,
		root.CFrame * CFrame.new(0.32, 1.77, -0.84),
		Enum.Material.SmoothPlastic
	)
	-- OT-275: a dark hood behind the mask, a hairline crack across it, a belt over the coat
	-- and a crossguard between the grip and the blade.
	attach(
		root,
		model,
		"Hood",
		Vector3.new(1.6, 1.5, 1.1),
		coat,
		root.CFrame * CFrame.new(0, 1.6, 0.22),
		Enum.Material.Fabric
	)
	attach(
		root,
		model,
		"MaskCrack",
		Vector3.new(0.05, 0.6, 0.04),
		trim,
		root.CFrame * CFrame.new(0.3, 1.4, -0.83) * CFrame.Angles(0, 0, math.rad(20)),
		Enum.Material.SmoothPlastic
	)
	attach(
		root,
		model,
		"Belt",
		Vector3.new(2.85, 0.3, 1.6),
		black,
		root.CFrame * CFrame.new(0, -0.9, 0.08),
		Enum.Material.Leather
	)
	attach(
		root,
		model,
		"WeaponGuard",
		Vector3.new(0.3, 0.7, 0.12),
		trim,
		root.CFrame * CFrame.new(1.7, -0.8, 0.42),
		Enum.Material.Metal
	)
	local weaponSize = look.weapon.size
	attach(
		root,
		model,
		"Weapon",
		Vector3.new(weaponSize[1], weaponSize[2], weaponSize[3]),
		steel,
		root.CFrame * CFrame.new(1.7, -0.8, -0.55),
		Enum.Material.Metal
	)
	attach(
		root,
		model,
		"WeaponHandle",
		Vector3.new(0.28, 0.8, 0.28),
		black,
		root.CFrame * CFrame.new(1.7, -0.8, 0.55),
		Enum.Material.Wood
	)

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
