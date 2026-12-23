--!strict
-- OT-160: Jack-in-the-Box's authored primitive rig (27 parts with OT-277's box diamond, crank,
-- buttons and cheeks; 4.8 studs lid to crown). A lanky,
-- spring-limbed jester (D134) bobbing out of a low lavender pop-up box (docs/rosters/cartoon.md):
-- the box with a tangerine trim, a crooked cream lid propped open off-centre, two uneven
-- tangerine bellows rings, a thin lavender body with a jester collar, long coil-spring arms with
-- round cream hands, a cream face with toy eyes and a little cap with two bells. The lid is the
-- "Weapon" part, so the stock wind-up makes it glow: the lid IS the attack tell. Two Neon parts
-- named "Eye" keep stealth and KillerFx working. No ruff, strings, scissors, crawling limbs or
-- porcelain (nothing of the Killer Doll). No uploaded assets, lights, meshes, decals or unions;
-- only the root collides.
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
		shape: Enum.PartType?
	): Part
		local p = Instance.new("Part")
		p.Name = name
		if shape then
			p.Shape = shape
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

	local lavender = rgb(look.body)
	local cream = rgb(look.mask)
	local eyes = rgb(look.eyes)
	local lid = rgb(look.weapon.color)
	local tangerine = Color3.fromRGB(240, 146, 64)
	local dark = Color3.fromRGB(52, 40, 60)
	local wood, plastic, fabric = Enum.Material.Wood, Enum.Material.SmoothPlastic, Enum.Material.Fabric

	-- The low lavender box on the ground (3 studs under the root: HipHeight 2), with a trim.
	add("Box", Vector3.new(2.6, 1.6, 2.6), lavender, CFrame.new(0, -2.2, 0), wood)
	add("BoxTrim", Vector3.new(2.75, 0.25, 2.75), tangerine, CFrame.new(0, -1.5, 0), wood)
	-- OT-277: a painted cream diamond on the box front and a wind-up crank on its right side.
	add(
		"BoxDiamond",
		Vector3.new(0.7, 0.7, 0.06),
		cream,
		CFrame.new(0, -2.2, -1.32) * CFrame.Angles(0, 0, math.rad(45)),
		plastic
	)
	add("Crank", Vector3.new(0.5, 0.15, 0.15), dark, CFrame.new(1.45, -2.2, 0), Enum.Material.Metal)
	add("CrankGrip", Vector3.new(0.15, 0.45, 0.15), tangerine, CFrame.new(1.65, -1.98, 0), wood)
	-- The crooked cream lid, hinged at the back and propped open off-centre ("Weapon", the tell).
	add(
		"Weapon",
		Vector3.new(2.4, 0.25, 2.4),
		lid,
		CFrame.new(0.25, -0.55, 1.5) * CFrame.Angles(math.rad(65), 0, math.rad(8)),
		wood
	)

	-- Two uneven tangerine bellows rings, then the thin jester body and collar.
	add("BellowsLow", Vector3.new(1.6, 0.45, 1.6), tangerine, CFrame.new(0, -1.15, 0), fabric)
	add("BellowsHigh", Vector3.new(1.25, 0.45, 1.25), tangerine, CFrame.new(0.12, -0.7, 0), fabric)
	add("Body", Vector3.new(0.95, 1.1, 0.7), lavender, CFrame.new(0.05, 0, 0), fabric)
	add("Collar", Vector3.new(1.7, 0.25, 1.1), cream, CFrame.new(0.05, 0.6, 0), fabric)
	-- OT-277: two cream pom buttons down the jester body.
	for i, y in { 0.25, -0.2 } do
		add(
			"Button" .. i,
			Vector3.new(0.18, 0.18, 0.18),
			cream,
			CFrame.new(0.05, y, -0.36),
			plastic,
			Enum.PartType.Ball
		)
	end

	-- Long coil-spring arms, splayed out, with round cream hands.
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		add(
			"SpringArm" .. tag,
			Vector3.new(0.25, 1.8, 0.25),
			tangerine,
			CFrame.new(side * 1.05, 0.05, -0.1) * CFrame.Angles(0, 0, math.rad(side * 35)),
			Enum.Material.Metal
		)
		add(
			"Hand" .. tag,
			Vector3.new(0.55, 0.55, 0.55),
			cream,
			CFrame.new(side * 1.6, -0.65, -0.15),
			plastic,
			Enum.PartType.Ball
		)
	end

	-- A cream face with toy eyes and a small smile, under a little cap with two bells (top 1.8).
	local headAt = CFrame.new(0.05, 1.1, 0)
	add("Head", Vector3.new(0.95, 0.9, 0.9), cream, headAt, plastic)
	for _, x in { -0.22, 0.22 } do
		add("Eye", Vector3.new(0.18, 0.18, 0.1), eyes, headAt * CFrame.new(x, 0.1, -0.47), Enum.Material.Neon)
	end
	add("Mouth", Vector3.new(0.4, 0.08, 0.06), dark, headAt * CFrame.new(0, -0.22, -0.47), plastic)
	-- OT-277: round painted cheeks, the toy's comic face.
	for _, side in { -1, 1 } do
		add(
			if side < 0 then "CheekL" else "CheekR",
			Vector3.new(0.18, 0.18, 0.06),
			Color3.fromRGB(240, 150, 170),
			headAt * CFrame.new(side * 0.33, -0.12, -0.46),
			plastic,
			Enum.PartType.Ball
		)
	end
	add("Cap", Vector3.new(0.8, 0.25, 0.8), lavender, CFrame.new(0.05, 1.675, 0), fabric)
	for _, side in { -1, 1 } do
		add(
			if side < 0 then "BellL" else "BellR",
			Vector3.new(0.25, 0.25, 0.25),
			tangerine,
			CFrame.new(0.05 + side * 0.55, 1.6, 0),
			Enum.Material.Metal,
			Enum.PartType.Ball
		)
	end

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
