--!strict
-- OT-121: the Killer Doll's authored primitive crawler rig (26 parts with OT-275's bow, collar
-- and button). A small cracked
-- porcelain doll in a faded pink dress, crawling on its hands: a big porcelain head with
-- ringlets, two glassy blue glowing eyes (Neon parts named "Eye", like every killer) and
-- one hairline crack, a bodice, a skirt spread on the floor with a white lace hem and a
-- bow, porcelain arms reaching forward, stockinged legs trailing behind, and sewing
-- scissors in the right hand. It stays low: HipHeight 0.5 (the crawl hip), 2.5 studs
-- tall and about 4 studs long. Unsettling, not gory: no wounds, no ruined body.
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

	local dress = rgb(look.body) -- faded pink
	local porcelain = rgb(look.mask)
	local eyes = rgb(look.eyes)
	local steel = rgb(look.weapon.color)
	local lace = Color3.fromRGB(240, 234, 226)
	local ribbon = Color3.fromRGB(168, 120, 146)
	local hair = Color3.fromRGB(150, 112, 74)
	local crack = Color3.fromRGB(70, 66, 70)
	local dark = Color3.fromRGB(30, 26, 30)
	local fabric, plastic = Enum.Material.Fabric, Enum.Material.SmoothPlastic
	-- Forward is -Z. The floor is 1.5 studs under the root (HipHeight 0.5).

	-- The dress: bodice, a skirt spread on the floor behind it, a lace hem and a bow.
	add("Dress", Vector3.new(1.3, 0.9, 1.4), dress, CFrame.new(0, -0.75, 0.1), fabric)
	add("Skirt", Vector3.new(1.9, 0.6, 1.6), dress, CFrame.new(0, -1.1, 0.8), fabric)
	add("SkirtHem", Vector3.new(2.0, 0.15, 1.7), lace, CFrame.new(0, -1.4, 0.8), fabric)
	add("Bow", Vector3.new(0.8, 0.4, 0.25), ribbon, CFrame.new(0, -0.45, 0.85), fabric)

	-- Porcelain arms reaching forward onto the floor, legs in white stockings trailing.
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		add(
			"Arm" .. tag,
			Vector3.new(0.35, 0.35, 1.2),
			porcelain,
			CFrame.new(side * 0.6, -1.0, -0.6) * CFrame.Angles(math.rad(20), 0, 0),
			plastic
		)
		add("Hand" .. tag, Vector3.new(0.35, 0.35, 0.35), porcelain, CFrame.new(side * 0.6, -1.3, -1.2), plastic, true)
		add("Leg" .. tag, Vector3.new(0.35, 0.35, 1.2), lace, CFrame.new(side * 0.4, -1.3, 1.95), fabric)
		add("Shoe" .. tag, Vector3.new(0.4, 0.3, 0.45), dark, CFrame.new(side * 0.4, -1.35, 2.7), plastic)
	end

	-- The oversized porcelain head, lifted to stare ahead, with ringlets.
	local headAt = CFrame.new(0, 0.1, -0.75)
	add("Head", Vector3.new(1.3, 1.3, 1.2), porcelain, headAt, plastic)
	add("Hair", Vector3.new(1.4, 0.5, 1.3), hair, headAt * CFrame.new(0, 0.65, 0.05), fabric)
	-- OT-275: a ribbon bow in the hair, a lace collar and one dress button.
	add("HairBow", Vector3.new(0.45, 0.3, 0.2), ribbon, headAt * CFrame.new(0.5, 0.6, 0.2), fabric)
	add("Collar", Vector3.new(0.9, 0.15, 0.6), lace, CFrame.new(0, -0.35, -0.35), fabric)
	add("Button", Vector3.new(0.14, 0.14, 0.14), ribbon, CFrame.new(0, -0.65, -0.62), plastic, true)
	for _, side in { -1, 1 } do
		add(
			if side < 0 then "CurlL" else "CurlR",
			Vector3.new(0.35, 0.8, 0.35),
			hair,
			headAt * CFrame.new(side * 0.75, -0.05, 0.1),
			fabric
		)
	end
	for _, x in { -0.28, 0.28 } do
		add("Eye", Vector3.new(0.26, 0.2, 0.08), eyes, headAt * CFrame.new(x, 0.08, -0.62), Enum.Material.Neon)
	end
	add(
		"Crack",
		Vector3.new(0.05, 0.5, 0.04),
		crack,
		headAt * CFrame.new(0.38, 0.28, -0.61) * CFrame.Angles(0, 0, math.rad(25)),
		plastic
	)
	add("Mouth", Vector3.new(0.22, 0.07, 0.04), ribbon, headAt * CFrame.new(0, -0.32, -0.61), plastic)

	-- Sewing scissors in the right hand: "Weapon" is the blades.
	add("WeaponHandle", Vector3.new(0.12, 0.3, 0.35), dark, CFrame.new(0.6, -1.2, -1.45), plastic)
	local s = look.weapon.size
	add("Weapon", Vector3.new(s[1], s[2], s[3]), steel, CFrame.new(0.6, -1.2, -2.05), Enum.Material.Metal)

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.HipHeight = 0.5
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
