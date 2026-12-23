--!strict
-- Custom mob geometry only. Unregistered ids keep the stock shape-family rig.
local MobRigs = {}
type Append = (string, Vector3, CFrame, Color3, Enum.PartType?, Enum.Material?, number?) -> ()
local builders: { [string]: (any, Append) -> () } = {
	thornling = require(script:WaitForChild("thornling")),
	glimmer = require(script:WaitForChild("glimmer")),
}
-- Recipes required on the first build of their id (OT-124, OT-126), so a harness that stubs
-- require for the ids it builds needs no others.
local lazy: { [string]: boolean } = {
	dust_coyote = true,
	prospector_husk = true,
	gremlin = true,
	hollowed = true,
	jelly_heckler = true, -- OT-161
	clockwork_chick = true, -- OT-161
}
local requireRecipe: (any) -> any = require :: any

function MobRigs.build(data: any): Model?
	local paint = builders[data.id]
	if not paint and lazy[data.id] then
		paint = requireRecipe(script:WaitForChild(data.id))
		builders[data.id] = paint
	end
	if not paint then
		return nil
	end
	local look = data.look
	local h: number = look.height
	local rig = Instance.new("Model")
	local root = Instance.new("Part")
	local rootSize = math.max(0.65, h * 0.22)
	root.Name, root.Size = "HumanoidRootPart", Vector3.new(rootSize, rootSize, rootSize)
	root.Transparency, root.CanTouch = 1, false
	root.CanCollide, root.CanQuery, root.Massless = true, true, false
	root.Parent, rig.PrimaryPart = rig, root

	local function append(
		name: string,
		size: Vector3,
		pose: CFrame,
		tint: Color3,
		shape: Enum.PartType?,
		material: Enum.Material?,
		transparency: number?
	)
		local p = Instance.new("Part")
		local localPose = CFrame.new(pose.Position * h) * pose.Rotation
		p.Name, p.Size, p.Color, p.Shape = name, size * h, tint, shape or Enum.PartType.Block
		p.Material, p.Transparency = material or Enum.Material.Plastic, transparency or 0
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, true, false
		p.CFrame, p.Parent = root.CFrame * localPose, rig
		local joint = Instance.new("Motor6D")
		joint.Name, joint.Part0, joint.Part1, joint.C0 = name .. "Joint", root, p, localPose
		joint.Parent = root
	end

	paint(look, append)
	local humanoid = Instance.new("Humanoid")
	humanoid.RequiresNeck = false
	humanoid.BreakJointsOnDeath = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	-- The stock rig's formulas: orb 0.42, crawler and quadruped 0.19 (OT-126), biped 0.35.
	local low = look.shape == "crawler" or look.shape == "quadruped"
	humanoid.HipHeight = h * (if look.shape == "orb" then 0.42 elseif low then 0.19 else 0.35)
	humanoid.Parent = rig
	return rig
end

return MobRigs
