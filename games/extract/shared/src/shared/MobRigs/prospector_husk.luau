--!strict
-- OT-126: the Prospector Husk's authored primitive rig (18 parts, including the root). A
-- stocky, hunched, dust-caked old miner: work trousers, a wide belt, rolled sleeves, a grey
-- beard under a wide-brimmed hat, small amber eyes, a pickaxe gripped in the right hand
-- ("pickaxe" handle plus a "PickaxeHead") and a lantern hanging from the left (named
-- "lantern" so OT-091 can attach its light; no light here). Shorter, broader and hatted, so
-- it never reads as a Hollowed. No alcohol props, no gore. No lights, meshes, decals,
-- unions or asset ids; only the root collides.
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

	local shirt, trousers = rgb(look.body), rgb(look.accent)
	local skin = Color3.fromRGB(176, 150, 122) -- sun- and dust-worn
	local beard = Color3.fromRGB(150, 142, 126)
	local hat = Color3.fromRGB(92, 76, 58)
	local wood, iron = Color3.fromRGB(110, 82, 54), Color3.fromRGB(88, 90, 92)
	local fabric = Enum.Material.Fabric
	-- Forward is -Z. Ground g = -1.748 at height 3.8; the hat crown is at g + height.

	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		put("Leg" .. tag, Vector3.new(0.5, 1.35, 0.55), trousers, CFrame.new(side * 0.3, g + 0.675, 0), fabric)
	end
	local hunch = CFrame.Angles(math.rad(-8), 0, 0)
	put("Body", Vector3.new(1.4, 1.45, 0.85), shirt, CFrame.new(0, g + 2.05, 0) * hunch, fabric)
	put(
		"Belt",
		Vector3.new(1.46, 0.22, 0.9),
		Color3.fromRGB(70, 54, 40),
		CFrame.new(0, g + 1.45, 0),
		Enum.Material.Leather
	)
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		put("Arm" .. tag, Vector3.new(0.38, 1.4, 0.42), shirt, CFrame.new(side * 0.88, g + 2.0, -0.05), fabric)
		put("Hand" .. tag, Vector3.new(0.4, 0.4, 0.4), skin, CFrame.new(side * 0.9, g + 1.25, -0.1), nil, true)
	end

	-- A weathered face, a grey beard and a wide-brimmed hat.
	local headAt = CFrame.new(0, g + 3.15, -0.1)
	put("Head", Vector3.new(0.8, 0.8, 0.8), skin, headAt)
	put("Beard", Vector3.new(0.7, 0.45, 0.25), beard, headAt * CFrame.new(0, -0.25, -0.38), fabric)
	put("HatBrim", Vector3.new(1.4, 0.1, 1.4), hat, CFrame.new(0, g + 3.5, -0.1), fabric)
	put("Hat", Vector3.new(0.8, 0.35, 0.8), hat, CFrame.new(0, h + g - 0.175, -0.1), fabric)
	for _, side in { -1, 1 } do
		put(
			"Eye" .. side,
			Vector3.new(0.14, 0.1, 0.05),
			rgb(look.eyes),
			headAt * CFrame.new(side * 0.18, 0.08, -0.41),
			Enum.Material.Plastic
		)
	end

	-- The pickaxe in the right hand and the lantern hanging from the left (no light).
	put("pickaxe", Vector3.new(0.14, 1.9, 0.14), wood, CFrame.new(0.9, g + 1.6, -0.25), Enum.Material.Wood)
	put("PickaxeHead", Vector3.new(0.16, 0.18, 1.3), iron, CFrame.new(0.9, g + 2.5, -0.25), Enum.Material.Metal)
	put(
		"lantern",
		Vector3.new(0.35, 0.45, 0.35),
		Color3.fromRGB(204, 172, 104),
		CFrame.new(-0.9, g + 0.85, -0.1),
		Enum.Material.Glass
	)
end
