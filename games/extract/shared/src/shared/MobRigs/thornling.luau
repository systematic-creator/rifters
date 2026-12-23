--!strict
-- A low stump with splintered bark, a heartwood cut, and an uneven root fan.
-- Dimensions and positions are fractions of the archetype's height.
type Append = (string, Vector3, CFrame, Color3, Enum.PartType?, Enum.Material?, number?) -> ()
local V, F, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local E, M = Enum.PartType, Enum.Material

return function(look: any, add: Append)
	local bark = rgb(look.body[1], look.body[2], look.body[3])
	local moss = rgb(look.accent[1], look.accent[2], look.accent[3])
	local amber = rgb(look.eyes[1], look.eyes[2], look.eyes[3])
	local dark = rgb(62, 47, 32)
	local cut = rgb(154, 111, 61)
	local fern = rgb(112, 134, 66)

	add("Body", V(0.53, 0.55, 0.62), F(0, 0.04, 0.05) * CFrame.Angles(0, 0, math.rad(79)), bark, E.Cylinder, M.Wood)
	add("Head", V(0.34, 0.29, 0.35), F(0, 0.01, -0.27) * CFrame.Angles(-0.14, -0.11, 0.08), dark, E.Ball, M.Wood)
	add(
		"Heartwood",
		V(0.038, 0.33, 0.40),
		F(-0.052, 0.309, 0.078) * CFrame.Angles(0, 0, math.rad(79)),
		cut,
		E.Cylinder,
		M.Wood
	)

	local function rootBranch(name: string, from: Vector3, to: Vector3, r: number, color: Color3)
		local along = CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.pi / 2, 0)
		add(name, V((to - from).Magnitude, r, r), along, color, E.Cylinder, M.Wood)
	end
	rootBranch("RootWest", V(-0.09, -0.07, -0.10), V(-0.44, -0.245, -0.32), 0.17, dark)
	rootBranch("RootWestFork", V(-0.30, -0.18, -0.235), V(-0.55, -0.285, -0.15), 0.105, bark)
	rootBranch("RootEast", V(0.12, -0.09, -0.06), V(0.42, -0.26, -0.20), 0.165, bark)
	rootBranch("RootRear", V(0.01, -0.105, 0.13), V(0.24, -0.245, 0.49), 0.185, dark)
	rootBranch("RootRearFork", V(0.16, -0.22, 0.37), V(0.03, -0.285, 0.59), 0.105, bark)

	add(
		"LeafFanWest",
		V(0.34, 0.075, 0.19),
		F(-0.30, 0.217, 0.01) * CFrame.Angles(0.1, 0.54, 0.38),
		moss,
		E.Wedge,
		M.Grass
	)
	add(
		"LeafFanEast",
		V(0.28, 0.064, 0.17),
		F(0.25, 0.225, 0.04) * CFrame.Angles(-0.14, -0.53, -0.33),
		fern,
		E.Wedge,
		M.Grass
	)
	add(
		"LeafFanRear",
		V(0.19, 0.065, 0.31),
		F(0.02, 0.17, 0.35) * CFrame.Angles(-0.35, 0.32, -0.17),
		moss,
		E.Wedge,
		M.Grass
	)
	add(
		"ThornWest",
		V(0.095, 0.28, 0.145),
		F(-0.21, 0.213, 0.255) * CFrame.Angles(-0.5, 0.7, 0.42),
		cut,
		E.Wedge,
		M.Wood
	)
	add(
		"ThornEast",
		V(0.10, 0.32, 0.14),
		F(0.19, 0.192, 0.24) * CFrame.Angles(-0.4, -0.44, -0.36),
		bark,
		E.Wedge,
		M.Wood
	)
	add("ThornRear", V(0.09, 0.27, 0.12), F(0.03, 0.233, 0.312) * CFrame.Angles(-0.6, 0.12, 0.10), cut, E.Wedge, M.Wood)

	for _, side in { -1, 1 } do
		add("Eye" .. side, V(0.056, 0.052, 0.038), F(0.073 * side, 0.043, -0.428), amber, E.Ball)
	end
end
