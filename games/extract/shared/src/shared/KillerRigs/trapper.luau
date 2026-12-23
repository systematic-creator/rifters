--!strict
-- OT-122: the Trapper's authored primitive rig (28 parts with OT-276's hood drape). A lean figure (7 studs) in worn
-- leather: boots, a long coat over the legs, a belt with an open bear-trap jaw hanging
-- at the left hip, three chain links slung across the chest, leather shoulders, a hood
-- over a rusted metal mask with two dark slits - and deliberately no glowing eyes, no
-- part named "Eye" (look.eyes is nil). A heavy iron hook hangs from the right hand: a
-- grip, the shank ("Weapon"), the curve and the tip, so it reads as a hook, not a bar.
-- No lights, meshes, decals, unions or asset ids; only the root collides.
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

	local leatherColor = rgb(look.body) -- worn leather
	local rust = rgb(look.mask) -- rusted metal mask
	local iron = rgb(look.weapon.color)
	local coat = Color3.fromRGB(56, 44, 34)
	local strap = Color3.fromRGB(34, 26, 20)
	local dark = Color3.fromRGB(14, 12, 12)
	local chain = Color3.fromRGB(88, 84, 80)
	local leather, metal = Enum.Material.Leather, Enum.Material.Metal
	-- Forward is -Z. The ground is 3 studs under the root (HipHeight 2); the top is at 4.0.

	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		add("Boot" .. tag, Vector3.new(0.9, 0.6, 1.3), dark, CFrame.new(side * 0.55, -2.7, -0.12), leather)
		add("Leg" .. tag, Vector3.new(0.75, 2.2, 0.8), leatherColor, CFrame.new(side * 0.55, -1.3, 0), leather)
	end

	add("Body", Vector3.new(2.2, 2.6, 1.2), leatherColor, CFrame.new(0, 1.1, 0), leather)
	add("Coat", Vector3.new(2.4, 1.8, 1.35), coat, CFrame.new(0, 0.1, 0.02), leather)
	add("Belt", Vector3.new(2.45, 0.3, 1.4), strap, CFrame.new(0, 0.6, 0), leather)
	-- an open bear-trap jaw hanging at the left hip (gear as silhouette, not a light)
	add("TrapJaw", Vector3.new(0.15, 1.0, 1.0), iron, CFrame.new(-1.32, 0.05, 0), metal)
	-- three chain links slung from the left shoulder to the right hip
	for i = 1, 3 do
		local t = (i - 2) * 0.65
		add(
			"Chain" .. i,
			Vector3.new(0.2, 0.75, 0.2),
			chain,
			CFrame.new(t, 1.2 - t * 0.9, -0.65) * CFrame.Angles(0, 0, math.rad(-48)),
			metal
		)
	end

	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		add("Shoulder" .. tag, Vector3.new(0.8, 0.6, 1.3), strap, CFrame.new(side * 1.3, 2.3, 0), leather)
		add("Arm" .. tag, Vector3.new(0.6, 2.3, 0.65), leatherColor, CFrame.new(side * 1.4, 0.9, 0), leather)
		add("Hand" .. tag, Vector3.new(0.55, 0.55, 0.55), dark, CFrame.new(side * 1.4, -0.4, 0), leather)
	end

	local headAt = CFrame.new(0, 3.1, -0.05)
	add("Head", Vector3.new(1.3, 1.4, 1.3), leatherColor, headAt, leather)
	add("Hood", Vector3.new(1.4, 0.25, 1.4), coat, headAt * CFrame.new(0, 0.775, 0), leather)
	-- OT-276: the hood falls over the back of the neck, so the head reads hooded from behind.
	add("HoodDrape", Vector3.new(1.4, 1.1, 0.2), coat, headAt * CFrame.new(0, -0.2, 0.72), leather)
	add("Mask", Vector3.new(1.25, 1.3, 0.2), rust, headAt * CFrame.new(0, -0.02, -0.7), Enum.Material.CorrodedMetal)
	for _, x in { -0.28, 0.28 } do
		add(
			if x < 0 then "MaskSlitL" else "MaskSlitR",
			Vector3.new(0.3, 0.1, 0.05),
			dark,
			headAt * CFrame.new(x, 0.2, -0.82),
			Enum.Material.SmoothPlastic
		)
	end

	-- The iron hook: grip forward from the right hand, the shank down, then the curve
	-- forward and the tip back up.
	add("WeaponHandle", Vector3.new(0.3, 0.3, 0.9), strap, CFrame.new(1.4, -0.4, -0.45), leather)
	add("Weapon", Vector3.new(0.3, 1.6, 0.3), iron, CFrame.new(1.4, -1.05, -0.9), metal)
	add("HookCurve", Vector3.new(0.3, 0.3, 0.9), iron, CFrame.new(1.4, -1.85, -1.2), metal)
	add("HookTip", Vector3.new(0.3, 0.6, 0.3), iron, CFrame.new(1.4, -1.6, -1.6), metal)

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
