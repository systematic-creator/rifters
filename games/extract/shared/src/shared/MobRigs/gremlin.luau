--!strict
-- OT-124: the Gremlin's authored primitive rig (18 parts, including the root). A small,
-- hunched grey-green pest with a pot belly, a big head, wide pointed ears, bright eyes and a
-- snub nose, long thin arms, stubby legs, and a lumpy sack of stolen trinkets slung on its
-- back with a gold token poking out. Landmarks: the ears and the sack. Mischievous, not
-- gory. No lights, meshes, decals, unions or asset ids; only the root collides.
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

	local skin, dark = rgb(look.body), rgb(look.accent)
	local belly = skin:Lerp(Color3.fromRGB(196, 204, 170), 0.35)
	local sack = Color3.fromRGB(128, 104, 76)
	local plastic = Enum.Material.SmoothPlastic
	-- Forward is -Z. Ground g = -1.235 at height 2.6; the top of the head is g + height.

	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		put("Leg" .. tag, Vector3.new(0.36, 0.7, 0.42), dark, CFrame.new(side * 0.3, g + 0.35, -0.04))
	end
	-- A hunched pot-bellied body, leaning forward, with a paler belly.
	put("Body", Vector3.new(1.2, 1.0, 0.9), skin, CFrame.new(0, g + 1.2, 0) * CFrame.Angles(math.rad(-12), 0, 0))
	put("Belly", Vector3.new(0.85, 0.6, 0.1), belly, CFrame.new(0, g + 1.1, -0.5) * CFrame.Angles(math.rad(-12), 0, 0))
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		put(
			"Arm" .. tag,
			Vector3.new(0.22, 0.85, 0.22),
			skin,
			CFrame.new(side * 0.72, g + 1.1, -0.1) * CFrame.Angles(math.rad(-15), 0, math.rad(side * 8))
		)
		put("Hand" .. tag, Vector3.new(0.3, 0.3, 0.3), dark, CFrame.new(side * 0.78, g + 0.66, -0.25), plastic, true)
	end

	-- The big head: wide pointed ears out to the sides, bright eyes, a snub nose.
	local headAt = CFrame.new(0, h + g - 0.4, -0.18)
	put("Head", Vector3.new(1.0, 0.8, 0.85), skin, headAt)
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		put(
			"Ear" .. tag,
			Vector3.new(0.7, 0.16, 0.36),
			skin,
			headAt * CFrame.new(side * 0.75, 0.08, 0.05) * CFrame.Angles(0, 0, math.rad(side * 22))
		)
		put(
			"Eye" .. side,
			Vector3.new(0.22, 0.18, 0.08),
			rgb(look.eyes),
			headAt * CFrame.new(side * 0.22, 0.06, -0.44),
			Enum.Material.Plastic
		)
	end
	put("Nose", Vector3.new(0.2, 0.18, 0.26), dark, headAt * CFrame.new(0, -0.14, -0.5))

	-- The sack of stolen trinkets slung on its back, tied off, a gold token poking out.
	put(
		"sack",
		Vector3.new(0.95, 0.9, 0.7),
		sack,
		CFrame.new(0, g + 1.3, 0.72) * CFrame.Angles(0, 0, math.rad(8)),
		Enum.Material.Fabric
	)
	put(
		"SackTie",
		Vector3.new(0.3, 0.22, 0.3),
		sack:Lerp(Color3.new(0, 0, 0), 0.3),
		CFrame.new(0.06, g + 1.85, 0.7),
		Enum.Material.Fabric
	)
	put(
		"Trinket",
		Vector3.new(0.26, 0.26, 0.26),
		Color3.fromRGB(214, 176, 72),
		CFrame.new(-0.18, g + 1.9, 0.52),
		Enum.Material.Metal,
		true
	)
end
