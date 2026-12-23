--!strict
-- OT-161: the Jelly Heckler's authored primitive rig (17 parts, including the root; OT-277 added
-- the brows and the tongue). A squat,
-- opaque lime gumdrop: a rounded dome on a wide base, a small cream belly panel, two stubby
-- nubs, cream sugar crystals on the dome, high button eyes and two wide flat feet splayed
-- outward. Matte plastic, never a translucent slime or a glowing orb, and visibly on the
-- ground, so it cannot read as a Glimmer or a crawling doll. No lights, meshes, decals, unions
-- or asset ids; only the root collides.
type Append = (string, Vector3, CFrame, Color3, Enum.PartType?, Enum.Material?, number?) -> ()

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- MobRigs owns the root, the Motor6Ds and the Humanoid; this recipe only paints parts.
return function(look: any, add: Append)
	local h: number = look.height
	-- The ground under the root (MobRigs' root size and the biped HipHeight); offsets in studs.
	local g = -(math.max(0.65, h * 0.22) / 2 + h * 0.35)
	local function put(name: string, size: Vector3, color: Color3, offset: CFrame, ball: boolean?)
		local pose = CFrame.new(offset.Position / h) * offset.Rotation
		local shape = if ball then Enum.PartType.Ball else Enum.PartType.Block
		add(name, size / h, pose, color, shape, Enum.Material.SmoothPlastic)
	end

	local lime, cream = rgb(look.body), rgb(look.accent)
	local foot = lime:Lerp(Color3.fromRGB(40, 70, 20), 0.35)
	local dark = Color3.fromRGB(48, 52, 40)
	-- Forward is -Z. Ground g = -1.025 at height 2; the top of the dome is g + height.

	-- Two wide flat feet that wobble outward.
	for _, side in { -1, 1 } do
		put(
			if side < 0 then "FootL" else "FootR",
			Vector3.new(0.6, 0.18, 0.78),
			foot,
			CFrame.new(side * 0.36, g + 0.09, -0.08) * CFrame.Angles(0, math.rad(side * -16), 0)
		)
	end
	-- The gumdrop: a wide base and a rounded dome on top ("Head"), with a cream belly panel.
	put("Body", Vector3.new(1.3, 0.9, 1.1), lime, CFrame.new(0, g + 0.63, 0))
	put("Head", Vector3.new(1.2, 1.2, 1.2), lime, CFrame.new(0, g + 1.4, 0), true)
	put("Belly", Vector3.new(0.75, 0.55, 0.08), cream, CFrame.new(0, g + 0.62, -0.56))
	for _, side in { -1, 1 } do
		put(
			if side < 0 then "NubL" else "NubR",
			Vector3.new(0.28, 0.28, 0.28),
			lime,
			CFrame.new(side * 0.7, g + 0.8, -0.05),
			true
		)
	end
	-- High button eyes and a small painted mouth on the dome.
	for _, side in { -1, 1 } do
		put("Eye" .. side, Vector3.new(0.2, 0.2, 0.08), rgb(look.eyes), CFrame.new(side * 0.22, g + 1.55, -0.56))
	end
	put("Mouth", Vector3.new(0.3, 0.06, 0.05), dark, CFrame.new(0, g + 1.24, -0.57))
	-- OT-277: cheeky raised brows and a little tongue: the comic face of a heckler.
	for _, side in { -1, 1 } do
		put(
			if side < 0 then "BrowL" else "BrowR",
			Vector3.new(0.22, 0.05, 0.05),
			dark,
			CFrame.new(side * 0.22, g + 1.72, -0.5) * CFrame.Angles(0, 0, math.rad(side * -15))
		)
	end
	put("Tongue", Vector3.new(0.14, 0.1, 0.05), Color3.fromRGB(236, 120, 140), CFrame.new(0, g + 1.18, -0.57))
	-- Sugar crystals on the dome.
	for i, at in { Vector3.new(-0.3, 1.82, 0.12), Vector3.new(0.34, 1.74, 0.2), Vector3.new(0.02, 1.86, 0.3) } do
		put("Sugar" .. i, Vector3.new(0.14, 0.14, 0.14), cream, CFrame.new(at.X, g + at.Y, at.Z), true)
	end
end
