--!strict
-- OT-120: the Carnival Clown's authored primitive rig (28 parts with OT-275's cuffs and patch). Reads at night as a
-- clown, not the Masked Slasher or the Killer Doll: a puffy faded-red costume with white
-- pom-poms, a wide white ruff with a purple trim, white face paint with a red ball nose
-- and a dark grin, orange hair tufts and a little hat, oversized yellow shoes, and an
-- oversized purple mallet held upright in the right hand. The two glowing yellow eyes are
-- Neon parts named "Eye", so stealth and KillerFx treat them like every other killer's.
-- No uploaded assets, lights, meshes, decals or unions; only the root collides.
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

	-- Every visible part is welded to the root, massless and non-colliding.
	local function add(
		name: string,
		size: Vector3,
		color: Color3,
		offset: CFrame,
		material: Enum.Material,
		ball: boolean?
	): Part
		local p = Instance.new("Part")
		p.Name = name
		if ball then
			p.Shape = Enum.PartType.Ball
		end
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

	local costume = rgb(look.body) -- faded red
	local paint = rgb(look.mask) -- white face paint
	local eyes = rgb(look.eyes)
	local mallet = rgb(look.weapon.color)
	local white = Color3.fromRGB(236, 232, 222)
	local trim = Color3.fromRGB(92, 60, 150)
	local shoe = Color3.fromRGB(214, 176, 58)
	local hair = Color3.fromRGB(214, 112, 44)
	local dark = Color3.fromRGB(28, 18, 22)
	local wood = Color3.fromRGB(96, 70, 48)
	local fabric, plastic = Enum.Material.Fabric, Enum.Material.SmoothPlastic

	-- Legs and oversized shoes (the ground is 3 studs under the root: HipHeight 2).
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		add("Leg" .. tag, Vector3.new(0.8, 1.6, 0.8), costume, CFrame.new(side * 0.55, -1.75, 0), fabric)
		add("Shoe" .. tag, Vector3.new(1.1, 0.5, 2.1), shoe, CFrame.new(side * 0.62, -2.75, -0.45), plastic)
	end

	-- A puffy costume, leaning slightly forward (hunched), with three pom-poms down the front.
	add("Body", Vector3.new(2.4, 2.3, 1.6), costume, CFrame.new(0, 0.15, 0) * CFrame.Angles(math.rad(-8), 0, 0), fabric)
	for i, y in { 0.75, 0.15, -0.45 } do
		add(
			"PomPom" .. i,
			Vector3.new(0.42, 0.42, 0.42),
			white,
			CFrame.new(0, y, -0.86 + (0.75 - y) * 0.1),
			fabric,
			true
		)
	end

	-- The ruff: a wide white collar over a purple trim.
	-- OT-275: a purple diamond patch on the belly, the costume's one bold shape.
	add(
		"BellyPatch",
		Vector3.new(0.6, 0.6, 0.1),
		trim,
		CFrame.new(0, 0.1, -0.88) * CFrame.Angles(math.rad(-8), 0, math.rad(45)),
		fabric
	)
	add("RuffTrim", Vector3.new(2.9, 0.22, 2.1), trim, CFrame.new(0, 1.22, -0.05), fabric)
	add("Ruff", Vector3.new(2.6, 0.45, 1.9), white, CFrame.new(0, 1.45, -0.05), fabric)

	-- Long arms ending in white gloves.
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		add("Arm" .. tag, Vector3.new(0.65, 2.4, 0.7), costume, CFrame.new(side * 1.5, -0.05, -0.1), fabric)
		add("Hand" .. tag, Vector3.new(0.75, 0.75, 0.75), white, CFrame.new(side * 1.5, -1.4, -0.15), fabric, true)
		-- OT-275: a white ruffle cuff at each wrist, echoing the ruff.
		add("Cuff" .. tag, Vector3.new(0.9, 0.25, 0.9), white, CFrame.new(side * 1.5, -1.05, -0.12), fabric)
	end

	-- Head in white face paint, pushed forward with the hunch.
	local headAt = CFrame.new(0, 2.4, -0.25)
	add("Head", Vector3.new(1.5, 1.5, 1.4), paint, headAt, plastic)
	add("Nose", Vector3.new(0.45, 0.45, 0.45), costume, headAt * CFrame.new(0, -0.1, -0.75), plastic, true)
	add("Grin", Vector3.new(0.9, 0.14, 0.06), dark, headAt * CFrame.new(0, -0.45, -0.72), plastic)
	for _, x in { -0.32, 0.32 } do
		add("Eye", Vector3.new(0.28, 0.18, 0.1), eyes, headAt * CFrame.new(x, 0.2, -0.72), Enum.Material.Neon)
	end
	for _, side in { -1, 1 } do
		add(
			if side < 0 then "HairL" else "HairR",
			Vector3.new(0.6, 0.7, 0.9),
			hair,
			headAt * CFrame.new(side * 0.88, 0.35, 0.1),
			fabric
		)
	end
	add(
		"Hat",
		Vector3.new(0.6, 0.7, 0.6),
		trim,
		headAt * CFrame.new(0.15, 1.05, 0.05) * CFrame.Angles(0, 0, math.rad(-12)),
		fabric
	)

	-- The oversized mallet, held upright in the right glove; "Weapon" is its head.
	add("WeaponHandle", Vector3.new(0.25, 2.6, 0.25), wood, CFrame.new(1.5, -0.4, -0.55), Enum.Material.Wood)
	add("Weapon", Vector3.new(1.0, 1.0, 1.9), mallet, CFrame.new(1.5, 1.35, -0.55), plastic)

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
