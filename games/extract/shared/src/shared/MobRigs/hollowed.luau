--!strict
-- OT-124: the Hollowed Townsfolk's authored primitive rig (18 parts, including the root).
-- A tall, slumped small-town local in a worn coat over a waistcoat, trousers and work shoes,
-- arms hanging, a pale drooping face with vacant pale eyes under a flat cap, and an
-- unlit-looking lantern held low in the left hand (the part is named "lantern" so OT-091
-- can attach its light). Reads as a person, not a zombie and not a medical portrayal: no
-- wounds, no decay. No lights, meshes, decals, unions or asset ids; only the root collides.
type Append = (string, Vector3, CFrame, Color3, Enum.PartType?, Enum.Material?, number?) -> ()

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- MobRigs owns the root, the Motor6Ds and the Humanoid; this recipe only paints parts.
return function(look: any, add: Append)
	local h: number = look.height
	-- The ground under the root (MobRigs' root size and the HipHeight formula); offsets in studs.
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

	local coat, trousers = rgb(look.body), rgb(look.accent)
	local skin = Color3.fromRGB(214, 212, 198) -- lantern-pale
	local waistcoat = Color3.fromRGB(112, 104, 92)
	local shoes = Color3.fromRGB(58, 52, 48)
	local cap = Color3.fromRGB(76, 78, 74)
	local fabric = Enum.Material.Fabric
	-- Forward is -Z. Ground g = -2.3 at height 5; the top of the cap is g + height.

	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		put("Shoe" .. tag, Vector3.new(0.55, 0.3, 0.8), shoes, CFrame.new(side * 0.35, g + 0.15, -0.1))
		put("Leg" .. tag, Vector3.new(0.5, 1.9, 0.5), trousers, CFrame.new(side * 0.35, g + 1.25, 0), fabric)
	end
	-- A worn coat, slumped forward, over a waistcoat; a turned-up collar.
	local slump = CFrame.Angles(math.rad(-6), 0, 0)
	put("Body", Vector3.new(1.5, 2.0, 0.8), coat, CFrame.new(0, g + 3.1, 0) * slump, fabric)
	put("Waistcoat", Vector3.new(0.9, 1.4, 0.1), waistcoat, CFrame.new(0, g + 3.25, -0.42) * slump, fabric)
	put("Collar", Vector3.new(1.1, 0.25, 0.85), coat, CFrame.new(0, g + 4.05, 0.05), fabric)
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		put("Arm" .. tag, Vector3.new(0.4, 2.1, 0.45), coat, CFrame.new(side * 0.95, g + 3.05, -0.05), fabric)
		put("Hand" .. tag, Vector3.new(0.42, 0.42, 0.42), skin, CFrame.new(side * 0.95, g + 1.85, -0.1), nil, true)
	end

	-- A pale, drooping face with vacant pale eyes under a flat cap.
	local headAt = CFrame.new(0, g + 4.4, -0.12) * CFrame.Angles(math.rad(-10), 0, 0)
	put("Head", Vector3.new(0.85, 0.95, 0.85), skin, headAt)
	put("Cap", Vector3.new(0.95, 0.16, 1.05), cap, CFrame.new(0, h + g - 0.08, -0.16), fabric)
	for _, side in { -1, 1 } do
		put(
			"Eye" .. side,
			Vector3.new(0.16, 0.1, 0.05),
			rgb(look.eyes),
			headAt * CFrame.new(side * 0.2, 0.08, -0.44),
			Enum.Material.Plastic
		)
	end

	-- The lantern, held low in the left hand by its bail (no light: OT-091 owns that).
	put("LanternHandle", Vector3.new(0.08, 0.4, 0.08), shoes, CFrame.new(-0.95, g + 1.5, -0.15), Enum.Material.Metal)
	put(
		"lantern",
		Vector3.new(0.45, 0.6, 0.45),
		Color3.fromRGB(232, 210, 150),
		CFrame.new(-0.95, g + 1.0, -0.15),
		Enum.Material.Glass
	)
end
