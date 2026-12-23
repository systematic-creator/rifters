--!strict
-- OT-275: the Thornmother's authored primitive rig (25 parts). Forest Cabin's region boss,
-- the old root the Thornlings grew from (D116, D124): the Thornling's bark brown, moss green
-- and amber eyes, but tall (9 studs) and heavy, a mother-tree that walks. A trunk of a body
-- on a skirt of roots, two root legs with splayed root feet, knotted shoulders under moss, a
-- long left root arm ending in a wedge claw, a heavy root limb held forward in the right
-- ("Weapon", the root slam), a carved heartwood scar on the chest, thorns down the back, a
-- leafy moss face with two amber glowing eyes (Neon parts named "Eye", so stealth and
-- KillerFx treat them like every killer's), and a mossy crown with three wooden spires.
-- Unsettling, never gory: wood and moss only. No lights, meshes, decals, unions or asset
-- ids; only the root collides.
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
	local function wedge(name: string, size: Vector3, color: Color3, offset: CFrame, material: Enum.Material)
		local p = add(name, size, color, offset, material)
		p.Shape = Enum.PartType.Wedge
	end

	local bark = rgb(look.body) -- the Thornling's bark brown
	local moss = rgb(look.mask) -- the Thornling's moss green
	local eyes = rgb(look.eyes) -- the Thornling's amber
	local limb = rgb(look.weapon.color)
	local dark = Color3.fromRGB(58, 42, 28)
	local cut = Color3.fromRGB(154, 111, 61) -- the Thornling's heartwood
	local fern = Color3.fromRGB(112, 134, 66)
	local wood, grass = Enum.Material.Wood, Enum.Material.Grass
	-- Forward is -Z. The ground is 3 studs under the root (HipHeight 2); the top is at +6,
	-- so the rig is 9 studs tall, matching look.height.

	-- Root legs on splayed root feet, under a wide skirt of roots.
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		add("Leg" .. tag, Vector3.new(0.9, 1.6, 0.9), dark, CFrame.new(side * 0.8, -2.2, 0), wood)
		add("Boot" .. tag, Vector3.new(1.2, 0.4, 1.6), bark, CFrame.new(side * 0.95, -2.8, -0.2), wood)
	end
	add("RootSkirt", Vector3.new(3.4, 1.2, 2.6), dark, CFrame.new(0, -1.2, 0.1), wood)

	-- The trunk: a tall bark body with a carved heartwood scar and thorns down the back.
	add("Body", Vector3.new(2.6, 4.2, 1.8), bark, CFrame.new(0, 1.5, 0), wood)
	add("Heartwood", Vector3.new(1.0, 1.4, 0.1), cut, CFrame.new(0.2, 2.2, -0.92), wood)
	for _, side in { -1, 1 } do
		wedge(
			if side < 0 then "ThornBackL" else "ThornBackR",
			Vector3.new(0.4, 0.9, 0.5),
			cut,
			CFrame.new(side * 0.6, 2.5, 1.15),
			wood
		)
	end

	-- Knotted shoulders, moss on the left one.
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		add("Shoulder" .. tag, Vector3.new(1.3, 1.1, 1.4), dark, CFrame.new(side * 1.7, 3.2, 0), wood)
	end
	add("MossShoulder", Vector3.new(1.2, 0.25, 1.2), moss, CFrame.new(-1.7, 3.85, 0), grass)

	-- A long left root arm ending in a wedge claw; the right arm holds the heavy root limb
	-- forward ("Weapon", the root slam).
	add("ArmL", Vector3.new(0.8, 3.6, 0.8), bark, CFrame.new(-2.0, 1.2, 0), wood)
	wedge("ClawL", Vector3.new(0.9, 0.8, 0.6), cut, CFrame.new(-2.0, -1.0, -0.1), wood)
	add("ArmR", Vector3.new(0.8, 2.6, 0.8), bark, CFrame.new(2.0, 1.6, 0), wood)
	local s = look.weapon.size
	add("Weapon", Vector3.new(s[1], s[2], s[3]), limb, CFrame.new(2.0, 0.1, -1.6), wood)

	-- The head: a bark knot with a leafy moss face and two amber eyes.
	local headAt = CFrame.new(0, 4.5, 0)
	add("Head", Vector3.new(1.7, 1.8, 1.5), dark, headAt, wood)
	add("Face", Vector3.new(1.5, 1.4, 0.2), moss, headAt * CFrame.new(0, -0.1, -0.8), grass)
	for _, x in { -0.35, 0.35 } do
		add("Eye", Vector3.new(0.3, 0.2, 0.1), eyes, headAt * CFrame.new(x, 0.1, -0.92), Enum.Material.Neon)
	end

	-- A mossy crown with three wooden spires (the tallest reaches the 9-stud top).
	add("Crown", Vector3.new(2.2, 0.4, 1.9), fern, CFrame.new(0, 5.6, 0.05), grass)
	wedge("CrownSpire", Vector3.new(0.35, 0.6, 0.35), bark, CFrame.new(0, 5.7, 0.1), wood)
	wedge("CrownSpireL", Vector3.new(0.35, 0.5, 0.35), bark, CFrame.new(-0.7, 5.65, 0.2), wood)
	wedge("CrownSpireR", Vector3.new(0.35, 0.5, 0.35), bark, CFrame.new(0.75, 5.65, -0.1), wood)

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
