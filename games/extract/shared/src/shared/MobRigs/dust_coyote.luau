--!strict
-- OT-126: the Dust Coyote's authored primitive rig (18 parts, including the root; OT-276 added
-- the fur ruff). A lean,
-- dust-grey canid: a long body with a deeper chest, a forward-leaning neck, a narrow head
-- with a long muzzle and dark nose, tall pointed ears, bright amber eyes, four thin legs and
-- a bushy drooping tail with a pale tip. Landmarks: the muzzle, the ears and the tail. No
-- gore. No lights, meshes, decals, unions or asset ids; only the root collides.
type Append = (string, Vector3, CFrame, Color3, Enum.PartType?, Enum.Material?, number?) -> ()

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- MobRigs owns the root, the Motor6Ds and the Humanoid; this recipe only paints parts.
return function(look: any, add: Append)
	local h: number = look.height
	-- The ground under the root (MobRigs' root size and the HipHeight formula); offsets in studs.
	local g = -(math.max(0.65, h * 0.22) / 2 + h * 0.19)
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

	local fur, dark = rgb(look.body), rgb(look.accent)
	local pale = fur:Lerp(Color3.fromRGB(214, 204, 184), 0.55)
	-- Forward is -Z. Ground g = -0.648 at height 1.7; the ear tips are at g + height.

	for _, z in { -0.6, 0.55 } do
		for _, side in { -1, 1 } do
			local tag = (if z < 0 then "F" else "B") .. (if side < 0 then "L" else "R")
			put("Leg" .. tag, Vector3.new(0.2, 0.7, 0.22), fur, CFrame.new(side * 0.24, g + 0.35, z))
		end
	end
	put("Body", Vector3.new(0.58, 0.5, 1.5), fur, CFrame.new(0, g + 0.92, 0.05))
	put("Chest", Vector3.new(0.62, 0.58, 0.5), pale, CFrame.new(0, g + 0.9, -0.6))
	-- OT-276: a ragged, angular fur ruff over the shoulders, darker than the coat.
	put(
		"Ruff",
		Vector3.new(0.5, 0.18, 0.4),
		dark,
		CFrame.new(0, g + 1.2, -0.45) * CFrame.Angles(math.rad(-25), 0, 0),
		Enum.Material.Fabric
	)
	put("Neck", Vector3.new(0.34, 0.45, 0.4), fur, CFrame.new(0, g + 1.22, -0.88) * CFrame.Angles(math.rad(-30), 0, 0))

	-- A narrow head, a long muzzle and dark nose, tall pointed ears, bright eyes.
	local headAt = CFrame.new(0, g + 1.35, -1.08)
	put("Head", Vector3.new(0.48, 0.42, 0.46), fur, headAt)
	put("Muzzle", Vector3.new(0.26, 0.22, 0.44), pale, headAt * CFrame.new(0, -0.08, -0.4))
	put("Nose", Vector3.new(0.13, 0.1, 0.08), dark, headAt * CFrame.new(0, -0.02, -0.64))
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		put(
			"Ear" .. tag,
			Vector3.new(0.14, 0.3, 0.08),
			dark,
			CFrame.new(side * 0.15, h + g - 0.15, -1.02) * CFrame.Angles(0, 0, math.rad(side * -10))
		)
		put(
			"Eye" .. side,
			Vector3.new(0.1, 0.07, 0.05),
			rgb(look.eyes),
			headAt * CFrame.new(side * 0.14, 0.07, -0.235),
			Enum.Material.Plastic
		)
	end

	-- A bushy tail drooping behind, with a pale tip.
	local tailAt = CFrame.new(0, g + 0.98, 1.05) * CFrame.Angles(math.rad(25), 0, 0)
	put("tail", Vector3.new(0.2, 0.2, 0.72), fur, tailAt)
	put("TailTip", Vector3.new(0.22, 0.22, 0.24), pale, tailAt * CFrame.new(0, 0, 0.44))
end
