--!strict
-- Pure validation for faction island stage specs (docs/hub-world.md section 6).
-- Parts use island-local coordinates: +Y is up and local -Z faces the main island.
-- Specs live in HubStageSpecs/<factionId>.luau (generic fallback: frontier.luau).
local HubStageSchema = {}

HubStageSchema.Materials = {
	Wood = true,
	WoodPlanks = true,
	Metal = true,
	DiamondPlate = true,
	Brick = true,
	Concrete = true,
	Fabric = true,
	Neon = true,
	SmoothPlastic = true,
	Slate = true,
	Sand = true,
	Ice = true,
	Glass = true,
	Grass = true,
}
HubStageSchema.Shapes = { Block = true, Ball = true, Cylinder = true, Wedge = true }
HubStageSchema.Budgets = { 25, 60, 110, 180, 280 }
-- Island-local y = 0 is the island's terrain top, the same at every stage (HubIslands' turf is
-- flush with it). The specs were authored with their floors a little above it (0.03 to 0.5 studs),
-- which leaves daylight under a building; `settle` lowers each group so its lowest part rests on
-- the ground. A group whose lowest part is higher than `maxSettle` is deliberately raised: untouched.
HubStageSchema.Ground = { y = 0, minSettle = 0.02, maxSettle = 0.6 }

local function sizeY(size: any): number
	return size[2] or size.y
end

-- A copy of `spec` with every ground group lowered so its lowest bottom face is at Ground.y.
function HubStageSchema.settle(spec: any): any
	local out = { groups = {} }
	for key, value in spec do
		if key ~= "groups" then
			out[key] = value
		end
	end
	for _, group in spec.groups do
		local lowest = math.huge
		for _, part in group.parts or {} do
			lowest = math.min(lowest, part.cf.y - sizeY(part.size) / 2)
		end
		local drop = lowest - HubStageSchema.Ground.y
		if drop < HubStageSchema.Ground.minSettle or drop > HubStageSchema.Ground.maxSettle then
			drop = 0
		end
		local copy = table.clone(group)
		copy.parts = {}
		for _, part in group.parts or {} do
			local moved = table.clone(part)
			moved.cf = table.clone(part.cf)
			moved.cf.y = part.cf.y - drop
			table.insert(copy.parts, moved)
		end
		table.insert(out.groups, copy)
	end
	return out
end

local function number(v: any): boolean
	return type(v) == "number" and v == v and v > -math.huge and v < math.huge
end

local function positive(v: any): boolean
	return number(v) and v > 0
end

local function dimensions(size: any): (any, any, any)
	if type(size) ~= "table" then
		return nil, nil, nil
	end
	return size[1] or size.x, size[2] or size.y, size[3] or size.z
end

function HubStageSchema.validate(spec: any, _faction: any?): (boolean, { string })
	local errors: { string } = {}
	local function fail(message: string)
		table.insert(errors, message)
	end
	if type(spec) ~= "table" or type(spec.groups) ~= "table" then
		return false, { "spec.groups must be a list" }
	end

	local groups: { [string]: any } = {}
	local groupStage: { [string]: number } = {}
	for index, group in spec.groups do
		local prefix = `groups[{index}]`
		if type(group) ~= "table" then
			fail(`{prefix} must be a table`)
			continue
		end
		if type(group.id) ~= "string" or group.id == "" or groups[group.id] then
			fail(`{prefix}.id must be unique`)
		else
			groups[group.id] = group
		end
		if
			type(group.stage) ~= "number"
			or group.stage ~= math.floor(group.stage)
			or group.stage < 1
			or group.stage > 5
		then
			fail(`{prefix}.stage must be an integer from 1 to 5`)
		else
			groupStage[group.id] = group.stage
		end
		if type(group.parts) ~= "table" then
			fail(`{prefix}.parts must be a list`)
		end
		local seenParts: { [string]: boolean } = {}
		for partIndex, part in group.parts or {} do
			local pfx = `{prefix}.parts[{partIndex}]`
			if type(part) ~= "table" then
				fail(`{pfx} must be a table`)
				continue
			end
			if type(part.name) ~= "string" or part.name == "" or seenParts[part.name] then
				fail(`{pfx}.name must be unique within its group`)
			else
				seenParts[part.name] = true
			end
			if not HubStageSchema.Shapes[part.shape] then
				fail(`{pfx}.shape is not a primitive shape`)
			end
			local sx, sy, sz = dimensions(part.size)
			if not positive(sx) or not positive(sy) or not positive(sz) then
				fail(`{pfx}.size must contain three positive numbers`)
			end
			local cf = part.cf
			if
				type(cf) ~= "table"
				or not number(cf.x)
				or not number(cf.y)
				or not number(cf.z)
				or (cf.rotY ~= nil and not number(cf.rotY))
			then
				fail(`{pfx}.cf must contain x, y, z and optional rotY`)
			elseif positive(sx) and positive(sy) and positive(sz) then
				local outside = false
				for _, xSign in { -1, 1 } do
					for _, zSign in { -1, 1 } do
						outside = outside or math.sqrt((cf.x + xSign * sx / 2) ^ 2 + (cf.z + zSign * sz / 2) ^ 2) > 46
					end
				end
				if outside then
					fail(`{pfx} extends outside the 46 stud island radius`)
				end
				if cf.y - sy / 2 < -0.01 then
					fail(`{pfx} is below the turf plane`)
				end
			end
			if type(part.material) ~= "string" or not HubStageSchema.Materials[part.material] then
				fail(`{pfx}.material is not allowed`)
			end
			if part.color ~= "primary" and part.color ~= "accent" and type(part.color) ~= "table" then
				fail(`{pfx}.color must be primary, accent, or an RGB table`)
			end
			if part.collide ~= nil and type(part.collide) ~= "boolean" then
				fail(`{pfx}.collide must be boolean`)
			end
			if part.glow ~= nil and type(part.glow) ~= "boolean" then
				fail(`{pfx}.glow must be boolean`)
			end
			for forbidden, value in part do
				if
					value ~= nil
					and (
						forbidden == "assetId"
						or forbidden == "asset_id"
						or forbidden == "meshId"
						or forbidden == "decal"
						or forbidden == "texture"
						or forbidden == "image"
						or forbidden == "soundId"
					)
				then
					fail(`{pfx} contains forbidden asset field {forbidden}`)
				end
			end
		end
	end
	for index, group in spec.groups do
		local prefix = `groups[{index}]`
		if type(group.remove) == "table" then
			for _, removed in group.remove do
				if type(removed) ~= "string" then
					fail(`{prefix}.remove entries must be group ids`)
				elseif
					not groups[removed]
					or not groupStage[removed]
					or type(group.stage) ~= "number"
					or groupStage[removed] >= group.stage
				then
					fail(`{prefix}.remove references an unknown or later group {removed}`)
				end
			end
		elseif group.remove ~= nil then
			fail(`{prefix}.remove must be a list`)
		end
	end

	for stage = 1, 5 do
		local active: { [string]: boolean } = {}
		local count = 0
		local lights = 0
		for _, group in spec.groups do
			if group.stage == stage then
				active[group.id] = true
			end
		end
		for current = 1, stage do
			for _, group in spec.groups do
				if group.stage == current then
					active[group.id] = true
					for _, removed in group.remove or {} do
						active[removed] = nil
					end
				end
			end
		end
		for id in active do
			local group = groups[id]
			if group then
				for _, part in group.parts or {} do
					count += 1
					if part.glow then
						lights += 1
					end
				end
			end
		end
		if count > HubStageSchema.Budgets[stage] then
			fail(`stage {stage} exceeds the {HubStageSchema.Budgets[stage]} part budget`)
		end
		if stage == 5 and lights > 12 then
			fail("stage 5 exceeds the 12 light budget")
		end
	end
	for stage = 1, 5 do
		local found = false
		for _, group in spec.groups do
			found = found or group.stage == stage
		end
		if not found then
			fail(`stage {stage} is missing`)
		end
	end
	return #errors == 0, errors
end

return HubStageSchema
