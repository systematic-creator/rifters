--!strict
-- OT-123: the Phantom Bride's authored primitive rig (24 parts; OT-275 added the collar,
-- veil hem, tiara and bouquet ribbon). A faded white wedding dress
-- with a floor-length flared skirt, a lace hem and a train behind, a fitted bodice with a
-- pale sash, long sleeves, a pale face under dark hair and a long veil falling behind, two
-- cold blue glowing eyes (Neon parts named "Eye": stealth keeps them visible while the
-- dress fades), and a withered bouquet in the right hand ("Weapon"). Ghostly, not gory:
-- no decay. No lights, meshes, decals, unions or asset ids; only the root collides.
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

	local dress = rgb(look.body) -- faded white
	local veil = rgb(look.mask)
	local eyes = rgb(look.eyes)
	local bouquet = rgb(look.weapon.color) -- withered
	local lace = Color3.fromRGB(206, 204, 214)
	local sash = Color3.fromRGB(170, 184, 204)
	local skin = Color3.fromRGB(214, 218, 228)
	local hair = Color3.fromRGB(52, 48, 58)
	local stems = Color3.fromRGB(92, 98, 80)
	local fabric, plastic = Enum.Material.Fabric, Enum.Material.SmoothPlastic
	-- Forward is -Z. The ground is 3 studs under the root (HipHeight 2); the top is at 3.6.

	-- The dress: a flared, floor-length skirt (no feet show), a lace hem and a train.
	add("Skirt", Vector3.new(2.6, 2.6, 2.2), dress, CFrame.new(0, -1.7, 0), fabric)
	add("SkirtHem", Vector3.new(2.8, 0.3, 2.4), lace, CFrame.new(0, -2.85, 0), fabric)
	add("Train", Vector3.new(1.6, 0.2, 1.8), dress, CFrame.new(0, -2.9, 1.9), fabric)
	add("Body", Vector3.new(1.7, 2.0, 1.1), dress, CFrame.new(0, 0.6, 0), fabric)
	add("Sash", Vector3.new(1.8, 0.3, 1.2), sash, CFrame.new(0, -0.3, 0), fabric)

	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		add("Arm" .. tag, Vector3.new(0.5, 2.2, 0.55), dress, CFrame.new(side * 1.1, 0.4, 0), fabric)
		add("Hand" .. tag, Vector3.new(0.45, 0.45, 0.45), skin, CFrame.new(side * 1.1, -0.85, -0.05), plastic, true)
	end

	-- A pale face, dark hair, a veil cap and a long veil falling behind to the waist.
	local headAt = CFrame.new(0, 2.3, 0)
	add("Head", Vector3.new(1.1, 1.2, 1.1), skin, headAt, plastic)
	add("Hair", Vector3.new(1.0, 0.5, 1.0), hair, headAt * CFrame.new(0, 0.75, 0.05), fabric)
	add("VeilTop", Vector3.new(1.4, 0.3, 1.4), veil, headAt * CFrame.new(0, 1.15, 0.05), fabric)
	add("Veil", Vector3.new(1.3, 2.6, 0.15), veil, headAt * CFrame.new(0, -0.3, 0.65), fabric)
	-- OT-275: a lace hem along the veil's foot, a thin tarnished tiara and a lace collar.
	add("VeilHem", Vector3.new(1.4, 0.2, 0.2), lace, headAt * CFrame.new(0, -1.5, 0.65), fabric)
	add(
		"Tiara",
		Vector3.new(1.0, 0.18, 0.2),
		Color3.fromRGB(176, 180, 190),
		headAt * CFrame.new(0, 0.95, -0.35),
		plastic
	)
	add("Collar", Vector3.new(1.5, 0.25, 1.0), lace, CFrame.new(0, 1.55, 0), fabric)
	for _, x in { -0.25, 0.25 } do
		add("Eye", Vector3.new(0.22, 0.14, 0.08), eyes, headAt * CFrame.new(x, 0.1, -0.56), Enum.Material.Neon)
	end

	-- The withered bouquet in the right hand: stems, the bunch ("Weapon") and two blooms.
	add("WeaponHandle", Vector3.new(0.25, 0.9, 0.25), stems, CFrame.new(1.1, -0.9, -0.4), fabric)
	local s = look.weapon.size
	add("Weapon", Vector3.new(s[1], s[2], s[3]), bouquet, CFrame.new(1.1, -0.3, -0.65), fabric)
	add("Ribbon", Vector3.new(0.35, 0.5, 0.1), sash, CFrame.new(1.1, -1.15, -0.55), fabric)
	add("BloomA", Vector3.new(0.4, 0.4, 0.4), Color3.fromRGB(150, 128, 132), CFrame.new(0.95, 0.05, -0.9), fabric, true)
	add(
		"BloomB",
		Vector3.new(0.35, 0.35, 0.35),
		Color3.fromRGB(176, 164, 140),
		CFrame.new(1.3, 0.0, -0.5),
		fabric,
		true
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
