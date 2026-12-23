--!strict
-- One soft core and asymmetrical curled vapor; no lamp, legs, or extra lights.
type Append = (string, Vector3, CFrame, Color3, Enum.PartType?, Enum.Material?, number?) -> ()
local V, F, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local E, M = Enum.PartType, Enum.Material

return function(look: any, add: Append)
	local core = rgb(look.body[1], look.body[2], look.body[3])
	local teal = rgb(look.accent[1], look.accent[2], look.accent[3])
	local eyes = rgb(look.eyes[1], look.eyes[2], look.eyes[3])
	local pale, mist = rgb(204, 238, 219), rgb(132, 188, 195)

	add("Core", V(0.46, 0.51, 0.46), F(0, 0.06, 0), core, E.Ball, M.SmoothPlastic)
	add("CrownVeil", V(0.52, 0.59, 0.49), F(0.02, 0.105, 0.028), pale, E.Ball, M.SmoothPlastic, 0.60)
	add(
		"ShoulderVeil",
		V(0.69, 0.19, 0.43),
		F(-0.032, -0.07, 0.01) * CFrame.Angles(0.31, -0.23, -0.31),
		mist,
		E.Ball,
		M.SmoothPlastic,
		0.36
	)
	add(
		"CurlBase",
		V(0.31, 0.38, 0.34),
		F(0.07, -0.205, 0.12) * CFrame.Angles(-0.42, 0.12, 0.32),
		teal,
		E.Ball,
		M.SmoothPlastic,
		0.15
	)
	add(
		"CurlMid",
		V(0.22, 0.28, 0.31),
		F(0.155, -0.305, 0.245) * CFrame.Angles(-0.42, 0.40, 0.42),
		mist,
		E.Ball,
		M.SmoothPlastic,
		0.29
	)
	add(
		"CurlTip",
		V(0.135, 0.17, 0.25),
		F(0.218, -0.32, 0.396) * CFrame.Angles(-0.18, 0.40, -0.17),
		pale,
		E.Ball,
		M.SmoothPlastic,
		0.48
	)
	add(
		"VeilFinWest",
		V(0.18, 0.215, 0.32),
		F(-0.235, 0.033, 0.13) * CFrame.Angles(-0.28, 0.32, 0.55),
		teal,
		E.Wedge,
		M.SmoothPlastic,
		0.38
	)
	add(
		"VeilFinEast",
		V(0.15, 0.18, 0.27),
		F(0.239, 0.16, 0.08) * CFrame.Angles(0.1, -0.49, -0.48),
		pale,
		E.Wedge,
		M.SmoothPlastic,
		0.41
	)
	for _, side in { -1, 1 } do
		add("Eye" .. side, V(0.043, 0.041, 0.030), F(0.066 * side, 0.119, -0.219), eyes, E.Ball)
	end
end
