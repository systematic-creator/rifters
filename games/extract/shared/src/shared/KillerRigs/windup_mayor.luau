--!strict
-- OT-160: the Wind-Up Mayor's authored primitive rig (28 parts with OT-277's moustache, sash and hat band; 6.8 studs). A clockwork toy
-- mayor (docs/rosters/cartoon.md): an upright mint-painted wooden spool of a jacket over short
-- square shoes, cream lapels and brass buttons, a flat cream face with tiny toy eyes, a stepped
-- square hat (two squared disks and a step, never a cone) and a muted brass wind-up key in his
-- back whose two loops show past both shoulders from the front. The key's crossbar is the
-- "Weapon" part, so the stock wind-up makes it glow: the key IS the attack tell. Two Neon
-- parts named "Eye" keep stealth and KillerFx working. No uploaded assets, lights, meshes,
-- decals or unions; only the root collides. Nothing reads as the Clown (no ruff, no mallet).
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

	local mint = rgb(look.body)
	local cream = rgb(look.mask)
	local eyes = rgb(look.eyes)
	local brass = rgb(look.weapon.color)
	local shoe = Color3.fromRGB(58, 52, 60)
	local dark = Color3.fromRGB(40, 34, 38)
	local hat = Color3.fromRGB(66, 74, 96)
	local wood, plastic, metal = Enum.Material.Wood, Enum.Material.SmoothPlastic, Enum.Material.Metal
	local upright = CFrame.Angles(0, 0, math.rad(90)) -- a Cylinder's axis is X: stand it up

	-- Short square shoes and stubby legs (the ground is 3 studs under the root: HipHeight 2).
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		add("Shoe" .. tag, Vector3.new(1.0, 0.5, 1.5), shoe, CFrame.new(side * 0.6, -2.75, -0.2), plastic)
		add("Leg" .. tag, Vector3.new(0.7, 1.2, 0.7), mint, CFrame.new(side * 0.6, -1.9, 0), wood)
	end

	-- The spool: a broad upright wooden cylinder jacket (2.8 tall, 2.6 across).
	add("Body", Vector3.new(2.8, 2.6, 2.6), mint, CFrame.new(0, 0.1, 0) * upright, wood, Enum.PartType.Cylinder)
	for _, side in { -1, 1 } do
		add(
			if side < 0 then "LapelL" else "LapelR",
			Vector3.new(0.5, 1.4, 0.15),
			cream,
			CFrame.new(side * 0.4, 0.75, -1.25) * CFrame.Angles(0, 0, math.rad(side * -14)),
			plastic
		)
	end
	for i, y in { 0.2, -0.45 } do
		add("Button" .. i, Vector3.new(0.3, 0.3, 0.3), brass, CFrame.new(0, y, -1.32), metal, Enum.PartType.Ball)
	end

	-- Short arms with round cream gloves.
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		add("Arm" .. tag, Vector3.new(0.6, 1.8, 0.6), mint, CFrame.new(side * 1.6, 0.3, 0), wood)
		add(
			"Hand" .. tag,
			Vector3.new(0.7, 0.7, 0.7),
			cream,
			CFrame.new(side * 1.6, -0.75, 0),
			plastic,
			Enum.PartType.Ball
		)
	end

	-- A flat cream face: tiny toy eyes and a small painted mouth, no teeth, no makeup.
	local headAt = CFrame.new(0, 2.15, 0)
	add("Head", Vector3.new(1.5, 1.3, 1.4), cream, headAt, plastic)
	for _, x in { -0.3, 0.3 } do
		add("Eye", Vector3.new(0.22, 0.22, 0.1), eyes, headAt * CFrame.new(x, 0.15, -0.72), Enum.Material.Neon)
	end
	add("Mouth", Vector3.new(0.5, 0.1, 0.06), dark, headAt * CFrame.new(0, -0.3, -0.72), plastic)
	-- OT-277: a painted toy moustache, a red mayor's sash and a brass hat band.
	add("Moustache", Vector3.new(0.7, 0.14, 0.06), dark, headAt * CFrame.new(0, -0.12, -0.73), plastic)

	-- The stepped square hat: a squared brim, a step and a squared crown (top at 3.8).
	add("HatBrim", Vector3.new(2.0, 0.2, 2.0), hat, CFrame.new(0, 2.9, 0), plastic)
	add("HatStep", Vector3.new(1.5, 0.3, 1.5), hat, CFrame.new(0, 3.15, 0), plastic)
	add("Hat", Vector3.new(1.2, 0.5, 1.2), hat, CFrame.new(0, 3.55, 0), plastic)
	add("HatBand", Vector3.new(1.25, 0.12, 1.25), brass, CFrame.new(0, 3.38, 0), metal)
	add(
		"Sash",
		Vector3.new(0.35, 2.6, 0.1),
		Color3.fromRGB(206, 64, 72),
		CFrame.new(0, 0.1, -1.33) * CFrame.Angles(0, 0, math.rad(35)),
		plastic
	)

	-- The brass wind-up key in his back: a shaft out of the spool and a wide crossbar ("Weapon",
	-- the tell) whose two loops sit past both shoulders.
	add("KeyShaft", Vector3.new(0.35, 0.35, 1.6), brass, CFrame.new(0, 0.9, 2.1), metal)
	add("Weapon", Vector3.new(4.6, 0.4, 0.4), brass, CFrame.new(0, 0.9, 2.9), metal)
	for _, side in { -1, 1 } do
		add(
			if side < 0 then "KeyLoopL" else "KeyLoopR",
			Vector3.new(0.4, 1.3, 1.3),
			brass,
			CFrame.new(side * 2.4, 0.9, 2.9),
			metal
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
