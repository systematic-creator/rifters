--!strict
-- OT-123: the Shade's authored primitive rig (24 parts; OT-276 added two back wisps, a hair
-- wisp, a brow ridge and long fingers). A pale, barely-solid, too-thin
-- figure: long legs, a narrow torso trailing three ragged wisps, hunched shoulders, long
-- arms and hands, a thin neck, an elongated head with a dark hollow mouth, and two large
-- bright glowing eyes - the landmark (Neon parts named "Eye"). The body parts are partly
-- transparent; the eyes are solid. It carries nothing: no part named "Weapon" (look.weapon
-- is nil), and no dress, veil or bouquet, so it never reads as the Phantom Bride.
-- Ghostly, not gory. No lights, meshes, decals, unions or asset ids; only the root collides.
local Rig = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

Rig.BodyTransparency = 0.35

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

	local function add(name: string, size: Vector3, color: Color3, offset: CFrame, transparency: number): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.CFrame = root.CFrame * offset
		p.Material = if name == "Eye" then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Transparency = transparency
		p.Anchored = false
		p.CanCollide = false
		p.Massless = true
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = model
		local joint = Instance.new("WeldConstraint")
		joint.Part0 = root
		joint.Part1 = p
		joint.Parent = p
		return p
	end

	local pale = rgb(look.body)
	local eyes = rgb(look.eyes)
	local hollow = Color3.fromRGB(26, 30, 40)
	local body = Rig.BodyTransparency
	local wisp = 0.55
	-- Forward is -Z. The ground is 3 studs under the root (HipHeight 2); the top is at 3.1.

	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		add("Leg" .. tag, Vector3.new(0.55, 2.6, 0.55), pale, CFrame.new(side * 0.4, -1.7, 0), body)
	end
	add("Body", Vector3.new(1.4, 2.4, 0.8), pale, CFrame.new(0, 0.6, 0), body)
	for i, x in { -0.45, 0, 0.45 } do
		add(
			"Wisp" .. i,
			Vector3.new(0.3, 1.2, 0.2),
			pale,
			CFrame.new(x, -1.0, 0.1) * CFrame.Angles(0, 0, math.rad(x * 18)),
			wisp
		)
	end
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		add("Shoulder" .. tag, Vector3.new(0.6, 0.4, 0.7), pale, CFrame.new(side * 0.85, 1.75, 0.05), body)
		add(
			"Arm" .. tag,
			Vector3.new(0.4, 3.0, 0.4),
			pale,
			CFrame.new(side * 1.0, 0.1, 0) * CFrame.Angles(0, 0, math.rad(side * 6)),
			body
		)
		add("Hand" .. tag, Vector3.new(0.35, 0.7, 0.3), pale, CFrame.new(side * 1.12, -1.75, -0.05), body)
	end
	add("Neck", Vector3.new(0.35, 0.4, 0.35), pale, CFrame.new(0, 1.95, 0), body)
	-- OT-276: two more wisps trailing behind, and long thin fingers below each hand.
	for i, x in { -0.3, 0.3 } do
		add(
			"Wisp" .. (i + 3),
			Vector3.new(0.28, 1.4, 0.18),
			pale,
			CFrame.new(x, -0.9, 0.45) * CFrame.Angles(math.rad(12), 0, math.rad(-x * 20)),
			wisp
		)
	end
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		add("Fingers" .. tag, Vector3.new(0.15, 0.6, 0.15), pale, CFrame.new(side * 1.14, -2.35, -0.05), body)
	end

	local headAt = CFrame.new(0, 2.5, -0.05)
	add("Head", Vector3.new(1.0, 1.2, 1.0), pale, headAt, 0.25)
	add("Mouth", Vector3.new(0.3, 0.35, 0.05), hollow, headAt * CFrame.new(0, -0.3, -0.51), 0)
	-- OT-276: a dark brow ridge that frames the glowing eyes, and a pale hair wisp behind.
	add("Brow", Vector3.new(0.85, 0.1, 0.06), hollow, headAt * CFrame.new(0, 0.3, -0.52), 0)
	add("HairWisp", Vector3.new(0.8, 1.0, 0.15), pale, headAt * CFrame.new(0, -0.1, 0.55), wisp)
	for _, x in { -0.24, 0.24 } do
		add("Eye", Vector3.new(0.32, 0.24, 0.08), eyes, headAt * CFrame.new(x, 0.08, -0.52), 0)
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
