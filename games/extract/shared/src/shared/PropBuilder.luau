--!strict
-- Builds small part-made props (loot world models, lootable containers) from pure data.
-- No meshes, no asset ids, no lights, no Neon: every prop is a handful of plain parts.
--
-- A spec is a list of parts. Positions are in studs from the prop's origin, which sits on
-- the ground at the prop's centre; +Y is up and the prop's front faces -Z.
--   { name = "Head", shape = "Block" | "Cylinder" | "Ball", size = { x, y, z },
--     pos = { x, y, z }, rot = { rx, ry, rz } (degrees, optional),
--     color = "main" | "accent" | <palette key> | { r, g, b },
--     material = "Metal" | ... (an Enum.Material name, optional, default SmoothPlastic),
--     transparency = number? }
-- Cylinders run along their local X axis (Roblox's rule): rotate them for upright shapes.

export type PartSpec = {
	name: string,
	shape: string?,
	size: { number },
	pos: { number },
	rot: { number }?,
	color: any,
	material: string?,
	transparency: number?,
}

local PropBuilder = {}

PropBuilder.Shapes = table.freeze({ Block = true, Cylinder = true, Ball = true })

-- Base primitive kinds have no thematic restriction. Genre-specific kits can
-- use narrower tags in their own catalog without changing any geometry.
PropBuilder.KindGenres = table.freeze({
	Block = table.freeze({ genre = "all" }),
	Cylinder = table.freeze({ genre = "all" }),
	Ball = table.freeze({ genre = "all" }),
})

-- Shared colour names every spec may use besides "main" and "accent".
PropBuilder.Palette = table.freeze({
	wood = { 112, 78, 50 },
	darkwood = { 70, 50, 35 },
	metal = { 150, 152, 158 },
	steel = { 92, 96, 102 },
	dark = { 40, 40, 44 },
	gold = { 212, 172, 60 },
	paper = { 226, 214, 188 },
	cream = { 205, 198, 178 },
	red = { 168, 42, 36 },
	white = { 232, 232, 228 },
	rust = { 132, 72, 42 },
	green = { 52, 110, 60 },
	black = { 22, 22, 24 },
})

-- Materials a spec may name. Kept short on purpose: no Neon (map budgets count it) and
-- nothing that needs an asset.
PropBuilder.Materials = table.freeze({
	SmoothPlastic = true,
	Plastic = true,
	Wood = true,
	WoodPlanks = true,
	Metal = true,
	DiamondPlate = true,
	CorrodedMetal = true,
	Fabric = true,
	Glass = true,
	Marble = true,
	Slate = true,
	Concrete = true,
	Granite = true,
	Foil = true,
	Leather = true,
	Cardboard = true,
})

local function rgb(c: any, colors: { [string]: { number } }): Color3
	local t = if type(c) == "string" then (colors[c] or PropBuilder.Palette[c]) else c
	if type(t) ~= "table" then
		t = { 163, 162, 165 }
	end
	return Color3.fromRGB(t[1], t[2], t[3])
end

-- The part's local CFrame inside the prop.
function PropBuilder.localCFrame(spec: PartSpec): CFrame
	local p, r = spec.pos, spec.rot
	local cf = CFrame.new(p[1], p[2], p[3])
	if r then
		cf *= CFrame.Angles(math.rad(r[1]), math.rad(r[2]), math.rad(r[3]))
	end
	return cf
end

-- Checks a spec; returns a list of problems (empty when valid). Pure.
function PropBuilder.problems(spec: any, colorNames: { [string]: boolean }?): { string }
	local out = {}
	if type(spec) ~= "table" or #spec == 0 then
		return { "spec must be a non-empty list" }
	end
	local names: { [string]: boolean } = {}
	for i, part in spec do
		local label = `part {i}`
		if type(part) ~= "table" then
			table.insert(out, label .. ": not a table")
			continue
		end
		if type(part.name) ~= "string" or part.name == "" then
			table.insert(out, label .. ": needs a name")
		elseif names[part.name] then
			table.insert(out, label .. ": duplicate name " .. part.name)
		else
			names[part.name] = true
		end
		if part.shape ~= nil and not PropBuilder.Shapes[part.shape] then
			table.insert(out, label .. ": unknown shape " .. tostring(part.shape))
		end
		for _, key in { "size", "pos" } do
			local v = part[key]
			if type(v) ~= "table" or #v ~= 3 then
				table.insert(out, `{label}: {key} must be 3 numbers`)
			else
				for _, n in v do
					if type(n) ~= "number" or n ~= n or math.abs(n) > 50 then
						table.insert(out, `{label}: {key} has a bad number`)
					end
				end
			end
		end
		if type(part.size) == "table" then
			for _, n in part.size do
				if type(n) == "number" and n < 0.01 then
					table.insert(out, label .. ": size under 0.01")
				end
			end
		end
		if part.rot ~= nil and (type(part.rot) ~= "table" or #part.rot ~= 3) then
			table.insert(out, label .. ": rot must be 3 numbers")
		end
		if part.material ~= nil and not PropBuilder.Materials[part.material] then
			table.insert(out, label .. ": material not allowed " .. tostring(part.material))
		end
		local c = part.color
		if type(c) == "string" then
			if not (PropBuilder.Palette[c] or (colorNames and colorNames[c])) then
				table.insert(out, label .. ": unknown colour " .. c)
			end
		elseif type(c) ~= "table" or #c ~= 3 then
			table.insert(out, label .. ": colour must be a name or 3 numbers")
		end
	end
	return out
end

-- Axis-aligned bounds of a spec in prop space: (centre, size) as plain number triples.
function PropBuilder.bounds(spec: { PartSpec }): ({ number }, { number })
	local lo = { math.huge, math.huge, math.huge }
	local hi = { -math.huge, -math.huge, -math.huge }
	for _, part in spec do
		local cf = PropBuilder.localCFrame(part)
		local hx, hy, hz = part.size[1] / 2, part.size[2] / 2, part.size[3] / 2
		local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
		local ex = math.abs(r.X) * hx + math.abs(u.X) * hy + math.abs(l.X) * hz
		local ey = math.abs(r.Y) * hx + math.abs(u.Y) * hy + math.abs(l.Y) * hz
		local ez = math.abs(r.Z) * hx + math.abs(u.Z) * hy + math.abs(l.Z) * hz
		local c = cf.Position
		lo[1], hi[1] = math.min(lo[1], c.X - ex), math.max(hi[1], c.X + ex)
		lo[2], hi[2] = math.min(lo[2], c.Y - ey), math.max(hi[2], c.Y + ey)
		lo[3], hi[3] = math.min(lo[3], c.Z - ez), math.max(hi[3], c.Z + ez)
	end
	if lo[1] == math.huge then
		return { 0, 0, 0 }, { 0, 0, 0 }
	end
	return { (lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2, (lo[3] + hi[3]) / 2 }, {
		hi[1] - lo[1],
		hi[2] - lo[2],
		hi[3] - lo[3],
	}
end

export type BuildOptions = {
	collide: boolean?, -- default false
	query: boolean?, -- default false (loot must never block rays)
	shadows: boolean?, -- default false (cheap on phones)
}

-- Creates the parts of `spec` at `origin` under `parent`. `colors` maps "main", "accent"
-- (and any extra names) to RGB triples. Returns the parts by name.
function PropBuilder.build(
	parent: Instance,
	spec: { PartSpec },
	origin: CFrame,
	colors: { [string]: { number } },
	options: BuildOptions?
): { [string]: BasePart }
	local o: BuildOptions = options or {}
	local made: { [string]: BasePart } = {}
	for _, s in spec do
		local p = Instance.new("Part")
		p.Name = s.name
		if s.shape == "Cylinder" then
			p.Shape = Enum.PartType.Cylinder
		elseif s.shape == "Ball" then
			p.Shape = Enum.PartType.Ball
		end
		p.Size = Vector3.new(s.size[1], s.size[2], s.size[3])
		p.CFrame = origin * PropBuilder.localCFrame(s)
		p.Color = rgb(s.color, colors)
		p.Material = (Enum.Material :: any)[s.material or "SmoothPlastic"]
		p.Transparency = s.transparency or 0
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = true
		p.CanCollide = o.collide == true
		p.CanQuery = o.query == true
		p.CanTouch = false
		p.CastShadow = o.shadows == true
		p.Parent = parent
		made[s.name] = p
	end
	return made
end

-- Where a part at `cf` goes when an open-move entry ({ pivot, rot?, move? }, prop space)
-- is applied to a prop standing at `origin`: swung about the pivot, then slid.
function PropBuilder.swing(origin: CFrame, entry: any, cf: CFrame): CFrame
	local p = entry.pivot
	local r = entry.rot or { 0, 0, 0 }
	local m = entry.move or { 0, 0, 0 }
	local pivot = origin * CFrame.new(p[1], p[2], p[3])
	local swung = pivot * CFrame.Angles(math.rad(r[1]), math.rad(r[2]), math.rad(r[3])) * pivot:ToObjectSpace(cf)
	return swung + origin:VectorToWorldSpace(Vector3.new(m[1], m[2], m[3]))
end

return PropBuilder
