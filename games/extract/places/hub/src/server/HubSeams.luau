--!strict
-- H3 (OT-233, hub.md section 3): the seams of the new hub layout, built behind Config.Hub.LayoutV2
-- (HubTerrain.build calls it when the flag is on). One seam on each boundary between two wedges of
-- HubDistricts, generated from the data, so a change of wedges needs no change here:
--   * a rift-scar fissure (dark slate, flush with the plaza) with teal Neon edges, running out
--     from the camp core along the boundary;
--   * iron staples across it and a plank bridge over it;
--   * it skips what already stands on the plaza (HubSeams.KeepOut), so today's booths and the
--     courtyard fountain are never cut;
--   * the Researcher's pad beside the Rustline and Lumenwild seam, about 75 studs out (H11 puts the
--     tent on it, the workbench 4 studs away), and two bare staple pads for the other hidden
--     factions on the two seams farthest from it (never the Homestead road seam, hub.md 3).
-- Everything sits on the paved plaza disc (flat, inside 100 studs), so it never tilts into the
-- hills. Primitives only, anchored, no lights, no emitters, no transparency; only the fissure, the
-- bridge deck and the pads collide (walkable), the trim neither collides nor is queried.
-- `plan()` is pure (descriptors); `build(parent)` makes the parts. Budget: hub_budget's Seams group
-- (130 parts, 40 Neon).
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local HubDistricts = require(Shared:WaitForChild("HubDistricts"))
local HubLayout = require(Shared:WaitForChild("HubLayout"))

local HubSeams = {}

HubSeams.Start = 66 -- the fissure starts here (the camp core ends at HubDistricts.innerRadius 60)
HubSeams.End = 98 -- and ends here, inside the plaza disc (radius 100)
HubSeams.Segment = 16 -- longest fissure piece
HubSeams.MinRun = 6 -- a clear stretch shorter than this gets no fissure
HubSeams.Width = 3 -- fissure width
HubSeams.Depth = 0.4 -- fissure slab height above the plaza
HubSeams.Clearance = 3.5 -- half-width kept clear of the camp's structures (the bridge is 6 across)
HubSeams.PadAt = 75 -- pads: this far out along the seam
HubSeams.PadSide = 8 -- and this far to the side of it (clear of the fissure)
HubSeams.PadRadius = 6
-- The Researcher's seam (hub.md 3) and the Homestead road seam (no pad there).
HubSeams.ResearcherSeam = { "western", "fantasy" }
HubSeams.RoadSeam = { "horror", "western" }

-- What a seam must not run through: today's camp (HubLayout.Structures) plus the courtyard
-- fountain (HubSocial: CENTER_Z 78, plinth 15 across). The courtyard's own footprint is left out:
-- its paving is flush with the plaza and the seam crosses it like any other paving. Axis-aligned
-- half-sizes around (x, z), as in HubLayout.
HubSeams.KeepOut = (function()
	local out = {}
	for _, s in HubLayout.Structures do
		if s.name ~= "Courtyard" then
			table.insert(out, s)
		end
	end
	table.insert(out, { name = "Fountain", x = 0, z = 78, hx = 7.5, hz = 7.5 })
	return out
end)()

local FISSURE = Color3.fromRGB(34, 36, 44)
local GLOW = Color3.fromRGB(64, 224, 204)
local IRON = Color3.fromRGB(72, 74, 80)
local PLANK = Color3.fromRGB(124, 88, 54)
local PAD = Color3.fromRGB(92, 96, 106)

export type Piece = {
	name: string,
	size: { number }, -- x (across the seam), y, z (along the seam), or the cylinder's length x and diameter y=z
	r: number, -- distance out along the seam
	side: number, -- distance to the side (+ toward the wedge after the seam)
	y: number, -- centre height above the plaza top
	angle: number, -- the seam's angle (degrees, HubDistricts convention)
	material: string,
	color: Color3,
	collide: boolean,
	shape: string?, -- "Cylinder" for pads (lying flat)
}
export type SeamPlan = {
	seam: any,
	pieces: { Piece },
	pad: string?, -- "researcher" or "reserved"
}

local function matches(seam: any, pair: { string }): boolean
	return (seam.before == pair[1] and seam.after == pair[2]) or (seam.before == pair[2] and seam.after == pair[1])
end

local function gap(a: number, b: number): number
	return math.abs(((a - b + 180) % 360) - 180)
end

-- Which seams carry pads: the Researcher's, and the two seams farthest from it by angle that are
-- not the Homestead road seam. Returns { [seam index] = "researcher" | "reserved" }.
function HubSeams.pads(seams: { any }): { [number]: string }
	local out: { [number]: string } = {}
	local researcher: number? = nil
	for i, seam in seams do
		if matches(seam, HubSeams.ResearcherSeam) then
			researcher = i
		end
	end
	if researcher == nil then
		return out
	end
	out[researcher] = "researcher"
	local others = {}
	for i, seam in seams do
		if i ~= researcher and not matches(seam, HubSeams.RoadSeam) then
			table.insert(others, i)
		end
	end
	local from = seams[researcher].angle
	table.sort(others, function(a: number, b: number): boolean
		local ga, gb = gap(seams[a].angle, from), gap(seams[b].angle, from)
		if ga ~= gb then
			return ga > gb
		end
		return a < b
	end)
	for k = 1, math.min(2, #others) do
		out[others[k]] = "reserved"
	end
	return out
end

-- World (x, z) of the point `r` out along the seam at `angle` from the plaza centre, `side` across.
local function at(angle: number, r: number, side: number): (number, number)
	local a = math.rad(angle)
	local ux, uz = math.sin(a), -math.cos(a) -- out along the seam
	local vx, vz = math.cos(a), math.sin(a) -- across it, clockwise
	local c = HubLayout.Plaza
	return c.x + ux * r + vx * side, c.z + uz * r + vz * side
end

local function blocked(x: number, z: number): boolean
	for _, k in HubSeams.KeepOut do
		if math.abs(x - k.x) < k.hx and math.abs(z - k.z) < k.hz then
			return true
		end
	end
	return false
end

-- The clear stretches of the seam at `angle`, as { from, to } radii between Start and End: a
-- sample counts as clear when the seam's whole cross-section (Clearance either side) misses
-- every KeepOut footprint. Stretches shorter than MinRun are dropped.
function HubSeams.runs(angle: number): { { number } }
	local step = 0.5
	local w = HubSeams.Clearance
	local out: { { number } } = {}
	local from: number? = nil
	local last = HubSeams.Start
	local r = HubSeams.Start
	while r <= HubSeams.End + 1e-6 do
		local clear = true
		for _, side in { -w, -w / 2, 0, w / 2, w } do
			local x, z = at(angle, r, side)
			if blocked(x, z) then
				clear = false
				break
			end
		end
		if clear then
			from = from or r
			last = r
		elseif from then
			table.insert(out, { from, last })
			from = nil
		end
		r += step
	end
	if from then
		table.insert(out, { from, last })
	end
	local kept: { { number } } = {}
	for _, run in out do
		if run[2] - run[1] >= HubSeams.MinRun then
			table.insert(kept, run)
		end
	end
	return kept
end

-- Every seam's pieces. Pure: plain numbers and names, no Instances. Each clear stretch gets a
-- fissure (in pieces of at most Segment studs) edged with two Neon strips and pinned by two iron
-- staples; the longest stretch carries the plank bridge at its middle.
function HubSeams.plan(): { SeamPlan }
	local plans: { SeamPlan } = {}
	local pads = HubSeams.pads(HubDistricts.seams)
	local d = HubSeams.Depth
	for i, seam in HubDistricts.seams do
		local pieces: { Piece } = {}
		local function add(p: Piece)
			table.insert(pieces, p)
		end
		local a = seam.angle
		local runs = HubSeams.runs(a)
		local longest: { number }? = nil
		local n = 0
		for _, run in runs do
			local len = run[2] - run[1]
			if longest == nil or len > longest[2] - longest[1] then
				longest = run
			end
			local count = math.ceil(len / HubSeams.Segment)
			local seg = len / count
			for k = 1, count do
				n += 1
				local r = run[1] + (k - 0.5) * seg
				add({
					name = `Fissure{n}`,
					size = { HubSeams.Width, d, seg },
					r = r,
					side = 0,
					y = d / 2,
					angle = a,
					material = "Slate",
					color = FISSURE,
					collide = true,
				})
				for e, side in { -1, 1 } do
					add({
						name = `Glow{n}_{e}`,
						size = { 0.4, 0.1, seg - 1 },
						r = r,
						side = side * (HubSeams.Width / 2 - 0.3),
						y = d + 0.05,
						angle = a,
						material = "Neon",
						color = GLOW,
						collide = false,
					})
				end
			end
		end
		local staples = 0
		for _, run in runs do
			-- a quarter of the way in from each end (over the middle of a fissure piece)
			local quarter = (run[2] - run[1]) / 4
			for _, r in { run[1] + quarter, run[2] - quarter } do
				staples += 1
				add({
					name = `Staple{staples}`,
					size = { HubSeams.Width + 1.4, 0.3, 0.6 },
					r = r,
					side = 0,
					y = d + 0.1 + 0.15,
					angle = a,
					material = "Metal",
					color = IRON,
					collide = false,
				})
			end
		end
		if longest then
			local bridgeAt = (longest[1] + longest[2]) / 2
			local deckY = d + 0.1 + 0.2
			add({
				name = "BridgeDeck",
				size = { HubSeams.Width + 3, 0.4, 3 },
				r = bridgeAt,
				side = 0,
				y = deckY,
				angle = a,
				material = "WoodPlanks",
				color = PLANK,
				collide = true,
			})
			for e, z in { -1.3, 1.3 } do
				add({
					name = `BridgeRail{e}`,
					size = { HubSeams.Width + 3, 0.5, 0.3 },
					r = bridgeAt + z,
					side = 0,
					y = deckY + 0.2 + 0.25,
					angle = a,
					material = "Wood",
					color = PLANK,
					collide = false,
				})
			end
		end
		local kind = pads[i]
		if kind then
			local padH = 0.4
			add({
				name = "Pad",
				size = { padH, HubSeams.PadRadius * 2, HubSeams.PadRadius * 2 },
				r = HubSeams.PadAt,
				side = HubSeams.PadSide,
				y = padH / 2,
				angle = a,
				material = "Slate",
				color = PAD,
				collide = true,
				shape = "Cylinder",
			})
			for e, dz in { -1, 1 } do
				add({
					name = `PadStaple{e}`,
					size = { 0.6, 0.8, 0.6 },
					r = HubSeams.PadAt + dz * 3,
					side = HubSeams.PadSide + HubSeams.PadRadius - 1,
					y = padH + 0.4,
					angle = a,
					material = "Metal",
					color = IRON,
					collide = false,
				})
			end
		end
		table.insert(plans, { seam = seam, pieces = pieces, pad = kind })
	end
	return plans
end

-- World position (x, z) of a piece: `r` out along its seam from the plaza centre, `side` across.
function HubSeams.position(p: Piece): (number, number)
	return at(p.angle, p.r, p.side)
end

function HubSeams.build(parent: Instance): Folder
	local root = Instance.new("Folder")
	root.Name = "HubSeams"
	local top = HubLayout.Plaza.top
	for i, plan in HubSeams.plan() do
		local model = Instance.new("Model")
		model.Name = `Seam{i}_{plan.seam.before}_{plan.seam.after}`
		for _, p in plan.pieces do
			local part = Instance.new("Part")
			part.Name = p.name
			part.Anchored = true
			part.CanCollide = p.collide
			part.CanQuery = p.collide
			part.CanTouch = false
			part.CastShadow = false
			part.Material = (Enum.Material :: any)[p.material]
			part.Color = p.color
			part.TopSurface = Enum.SurfaceType.Smooth
			part.BottomSurface = Enum.SurfaceType.Smooth
			local x, z = HubSeams.position(p)
			-- yaw so local z runs out along the seam (HubDistricts rotation convention)
			local yaw = CFrame.Angles(0, -math.rad(p.angle), 0)
			if p.shape == "Cylinder" then
				part.Shape = Enum.PartType.Cylinder
				part.Size = Vector3.new(p.size[1], p.size[2], p.size[3])
				-- a Cylinder's axis is its x: turn it upright so it lies flat as a disc
				part.CFrame = CFrame.new(x, top + p.y, z) * CFrame.Angles(0, 0, math.rad(90))
			else
				part.Size = Vector3.new(p.size[1], p.size[2], p.size[3])
				part.CFrame = CFrame.new(x, top + p.y, z) * yaw
			end
			part.Parent = model
		end
		if plan.pad then
			model:SetAttribute("Pad", plan.pad)
		end
		model.Parent = root
	end
	root.Parent = parent
	return root
end

return HubSeams
