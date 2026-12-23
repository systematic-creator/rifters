--!strict
-- OT-161: the Clockwork Chick's authored primitive rig (17 parts, including the root; OT-277 added
-- the winder key, the comb and the chest plate). A low
-- lemon tin egg (a round body and a smaller round head) on two thick pin legs with flat feet,
-- a blue wind-up plate on each flank, a brass winder on its back, a stub tail and one blunt
-- orange beak. Matte tin and plastic: no sharp point and no wings. No lights, meshes, decals,
-- unions or asset ids; only the root collides.
type Append = (string, Vector3, CFrame, Color3, Enum.PartType?, Enum.Material?, number?) -> ()

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- MobRigs owns the root, the Motor6Ds and the Humanoid; this recipe only paints parts.
return function(look: any, add: Append)
	local h: number = look.height
	-- The ground under the root (MobRigs' root size and the biped HipHeight); offsets in studs.
	local g = -(math.max(0.65, h * 0.22) / 2 + h * 0.35)
	local function put(
		name: string,
		size: Vector3,
		color: Color3,
		offset: CFrame,
		material: Enum.Material?,
		ball: boolean?
	)
		local pose = CFrame.new(offset.Position / h) * offset.Rotation
		local shape = if ball then Enum.PartType.Ball else Enum.PartType.Block
		add(name, size / h, pose, color, shape, material or Enum.Material.SmoothPlastic)
	end

	local lemon, blue = rgb(look.body), rgb(look.accent)
	local tin = Color3.fromRGB(150, 150, 160)
	local beak = Color3.fromRGB(240, 140, 50)
	local brass = Color3.fromRGB(196, 160, 82)
	local metal = Enum.Material.Metal
	-- Forward is -Z. Ground g = -0.885 at height 1.6; the top of the head is g + height.

	-- Two thick pin legs on small flat feet.
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		put("Foot" .. tag, Vector3.new(0.3, 0.08, 0.36), beak, CFrame.new(side * 0.2, g + 0.04, -0.06))
		put("Leg" .. tag, Vector3.new(0.12, 0.6, 0.12), tin, CFrame.new(side * 0.2, g + 0.38, 0), metal)
	end
	-- The egg: a round lemon body and a smaller round head forward and above it.
	put("Body", Vector3.new(0.95, 0.95, 0.95), lemon, CFrame.new(0, g + 1.0, 0.05), metal, true)
	put("Head", Vector3.new(0.6, 0.6, 0.6), lemon, CFrame.new(0, g + 1.3, -0.25), metal, true)
	-- One blunt orange beak and two eyes.
	put("Beak", Vector3.new(0.2, 0.12, 0.22), beak, CFrame.new(0, g + 1.24, -0.6))
	for _, side in { -1, 1 } do
		put("Eye" .. side, Vector3.new(0.1, 0.1, 0.05), rgb(look.eyes), CFrame.new(side * 0.15, g + 1.38, -0.5))
	end
	-- Blue wind-up flank plates, a brass winder on the back and a stub tail.
	for _, side in { -1, 1 } do
		put(
			if side < 0 then "FlankPlateL" else "FlankPlateR",
			Vector3.new(0.06, 0.4, 0.5),
			blue,
			CFrame.new(side * 0.47, g + 1.0, 0.05),
			metal
		)
	end
	put("Winder", Vector3.new(0.08, 0.2, 0.08), brass, CFrame.new(0, g + 1.33, 0.36), metal)
	-- OT-277: a brass key bar on the winder, a small red tin comb and a tin chest plate.
	put("WinderKey", Vector3.new(0.3, 0.08, 0.08), brass, CFrame.new(0, g + 1.45, 0.36), metal)
	put("Comb", Vector3.new(0.08, 0.16, 0.25), Color3.fromRGB(214, 70, 60), CFrame.new(0, g + 1.52, -0.25), metal)
	put("ChestPlate", Vector3.new(0.35, 0.3, 0.05), tin, CFrame.new(0, g + 0.9, -0.44), metal)
	put(
		"tail",
		Vector3.new(0.25, 0.2, 0.2),
		lemon,
		CFrame.new(0, g + 1.15, 0.56) * CFrame.Angles(math.rad(30), 0, 0),
		metal
	)
end
