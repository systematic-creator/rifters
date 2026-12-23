--!strict
-- Dust Creek: use authored, deterministic primitives and the shared map markers.
-- Coordinates are centered on the map; north is +Z. Most ground is at Y = 0.
type Axis = "x" | "z"
type Gap = { at: number, width: number, door: boolean?, right: boolean? }
type Walls = { south: { Gap }?, north: { Gap }?, west: { Gap }?, east: { Gap }? }
type Road = { name: string, x: number, z: number, w: number, d: number }

return function(root: Folder, manifest: { size: { x: number, z: number } })
	local sand = Color3.fromRGB(164, 133, 96)
	local track = Color3.fromRGB(144, 114, 79)
	local wood = Color3.fromRGB(115, 82, 57)
	local dark = Color3.fromRGB(66, 53, 46)
	local iron = Color3.fromRGB(79, 85, 86)
	local stone = Color3.fromRGB(128, 117, 101)
	local pale = Color3.fromRGB(188, 171, 134)
	local clay = Color3.fromRGB(135, 81, 61)
	local blue = Color3.fromRGB(72, 104, 104)
	local gold = Color3.fromRGB(186, 142, 70)

	-- Visual pass (docs/visual-direction.md): textured materials from the palette instead of
	-- SmoothPlastic everywhere. Same parts, colours, Neon and transparency, so the map budget
	-- is unchanged. Rock faces read as rock; walls read as painted clapboard.
	local function materialFor(name: string, color: Color3): Enum.Material
		if string.find(name, "Cactus", 1, true) then
			return Enum.Material.Grass
		elseif name == "Tumbleweed Stem" then
			return Enum.Material.LeafyGrass
		elseif name == "Wanted Poster" then
			return Enum.Material.Fabric
		elseif string.find(name, "Goods Can", 1, true) then
			return Enum.Material.Metal
		elseif string.find(name, "Goods Jar", 1, true) then
			return Enum.Material.Plastic
		elseif string.find(name, "Water Jug", 1, true) then
			return Enum.Material.Concrete
		elseif name == "Ground" or name == "Sand Tile" then
			return Enum.Material.Sand
		elseif string.find(name, "Bluff", 1, true) or string.find(name, "Band", 1, true) then
			return if color == stone then Enum.Material.Rock else Enum.Material.Sandstone
		elseif string.find(name, "Mineral", 1, true) then
			return Enum.Material.Sandstone
		elseif color == track then
			return Enum.Material.Ground
		elseif color == wood or color == clay or color == pale or color == blue then
			return Enum.Material.WoodPlanks
		elseif color == dark then
			return Enum.Material.Wood
		elseif color == iron then
			return Enum.Material.CorrodedMetal
		elseif color == stone then
			return Enum.Material.Slate
		end
		return Enum.Material.SmoothPlastic
	end

	local function model(name: string, parent: Instance?): Model
		local m = Instance.new("Model")
		m.Name = name
		m.Parent = parent or root
		return m
	end

	local function box(
		parent: Instance,
		name: string,
		x: number,
		y: number,
		z: number,
		w: number,
		h: number,
		depth: number,
		color: Color3,
		collide: boolean?,
		yaw: number?
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Size = Vector3.new(w, h, depth)
		p.CFrame = CFrame.new(x, y, z) * CFrame.Angles(0, yaw or 0, 0)
		p.Color = color
		p.Material = materialFor(name, color)
		p.CanCollide = collide ~= false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = parent
		return p
	end

	local function point(parent: Instance, tag: string, name: string, x: number, y: number, z: number): Part
		local p = box(parent, name, x, y, z, 1, 1, 1, gold, false)
		p.Transparency = 1
		p:AddTag(tag)
		return p
	end

	local function loot(parent: Instance, tableName: string, name: string, x: number, y: number, z: number)
		point(parent, "EX_LootSpawn", name, x, y, z):SetAttribute("LootTable", tableName)
	end

	local function sign(parent: Instance, words: string, x: number, y: number, z: number, width: number): Part
		local p = box(parent, "Sign", x, y, z, width, 2.6, 0.3, dark, false)
		local face = Instance.new("SurfaceGui")
		face.Face = Enum.NormalId.Front
		face.Parent = p
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Text = words
		label.TextColor3 = pale
		label.TextScaled = true
		label.Font = Enum.Font.GothamBold
		label.Parent = face
		return p
	end

	local function lamp(parent: Instance, x: number, y: number, z: number, range: number)
		local p = box(parent, "Lantern", x, y, z, 0.9, 1.2, 0.9, gold, false)
		p.Material = Enum.Material.Neon
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(252, 201, 124)
		light.Range = range
		light.Brightness = 1
		light.Parent = p
	end

	local function along(
		parent: Instance,
		axis: Axis,
		name: string,
		at: number,
		line: number,
		y: number,
		width: number,
		height: number,
		depth: number,
		tint: Color3,
		collide: boolean?
	): Part
		if axis == "x" then
			return box(parent, name, at, y, line, width, height, depth, tint, collide)
		end
		return box(parent, name, line, y, at, width, height, depth, tint, collide, math.pi / 2)
	end

	-- Gaps are measured on the wall's long axis and supplied in ascending order.
	-- A hinged door is a real part; it is not an invisible marker beside a wall.
	local function wall(
		parent: Instance,
		axis: Axis,
		first: number,
		last: number,
		line: number,
		height: number,
		color: Color3,
		gaps: { Gap }?
	)
		local cursor = first
		local function span(a: number, b: number)
			if b - a < 0.2 then
				return
			end
			local mid = (a + b) / 2
			local width = b - a
			along(parent, axis, "Wall", mid, line, height / 2, width, height, 0.65, color)
			for y = 1.1, height - 0.5, 1.15 do
				along(parent, axis, "Cladding", mid, line, y, width, 0.08, 0.72, dark, false)
			end
		end
		local openings: { Gap } = gaps or {}
		for _, gap in openings do
			local a = gap.at - gap.width / 2
			local b = gap.at + gap.width / 2
			span(cursor, a)
			along(parent, axis, "Lintel", gap.at, line, (height + 8.5) / 2, gap.width, height - 8.5, 0.68, color)
			if gap.door then
				local leaf = along(parent, axis, "Door", gap.at, line, 4.15, gap.width - 0.35, 8.3, 0.45, wood)
				leaf:AddTag("EX_Door")
				leaf:SetAttribute("HingeSide", if gap.right then "right" else "left")
			end
			cursor = b
		end
		span(cursor, last)
	end

	local function shell(
		name: string,
		signText: string,
		x: number,
		z: number,
		w: number,
		depth: number,
		h: number,
		tint: Color3,
		walls: Walls
	): Model
		local m = model(name)
		local l, r = x - w / 2, x + w / 2
		local s, n = z - depth / 2, z + depth / 2
		box(m, "Plank Floor", x, -0.11, z, w, 0.24, depth, wood, false)
		wall(m, "x", l, r, s, h, tint, walls.south)
		wall(m, "x", l, r, n, h, tint, walls.north)
		wall(m, "z", s, n, l, h, tint, walls.west)
		wall(m, "z", s, n, r, h, tint, walls.east)
		for _, xx in { l, r } do
			for _, zz in { s, n } do
				box(m, "Corner Post", xx, h / 2, zz, 0.95, h, 0.95, dark)
			end
		end
		for j = 1, math.ceil(w / 2) do
			local bays = math.ceil(w / 2)
			local width = (w + 2) / bays
			box(m, "Roof Deck", l - 1 + (j - 0.5) * width, h + 0.2, z, width, 0.4, depth + 2, iron, false)
		end
		box(m, "Front Cornice", x, h + 0.5, s - 0.3, w + 1, 0.85, 1, dark, false)
		sign(m, signText, x, h - 1.45, s - 0.5, math.min(w - 3, #signText * 1.45))
		return m
	end

	local function fixture(m: Instance, name: string, x: number, z: number, w: number, depth: number, h: number): Part
		local p = box(m, name, x, h / 2, z, w, h, depth, wood)
		box(m, name .. " Top", x, h + 0.06, z, w + 0.14, 0.12, depth + 0.14, dark, false)
		return p
	end

	local function shelf(m: Instance, name: string, x: number, z: number, width: number)
		for _, dx in { -width / 2, width / 2 } do
			box(m, name .. " Upright", x + dx, 2, z, 0.25, 4, 1.8, dark)
		end
		for y = 0.5, 3.5, 1.5 do
			box(m, name .. " Board", x, y, z, width, 0.22, 1.8, wood)
		end
	end

	-- Upright goods on a back shelf: canned food, jars, and a water jug. Cylinders
	-- are rotated so their length stands vertical. These stay on the boards and
	-- out of the walking lane.
	local function vessel(
		parent: Instance,
		name: string,
		x: number,
		y: number,
		z: number,
		diameter: number,
		height: number,
		color: Color3
	): Part
		local p = box(parent, name, x, y, z, height, diameter, diameter, color)
		p.Shape = Enum.PartType.Cylinder
		p.CFrame = CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.pi / 2)
		return p
	end

	local function stockShelf(m: Instance, name: string, x: number, z: number, width: number)
		local tins = { iron, clay, gold, pale, stone }
		local jars = { blue, pale, clay }
		local columns = 5
		local span = width - 1.2
		for row, boardY in { 0.5, 2.0, 3.5 } do
			for col = 0, columns - 1 do
				local px = x - span / 2 + col * (span / (columns - 1))
				local isJar = (row + col) % 3 == 0
				local isJug = row == 1 and col == 4
				local height: number
				local diameter: number
				local color: Color3
				local label: string
				if isJug then
					height, diameter, color, label = 1.2, 0.72, blue, "Water Jug"
				elseif isJar then
					height, diameter, color, label = 0.92, 0.42, jars[((row + col) % #jars) + 1], "Goods Jar"
				else
					height, diameter, color, label = 0.7, 0.55, tins[(col % #tins) + 1], "Goods Can"
				end
				local py = boardY + 0.11 + height / 2
				vessel(m, name .. " " .. label, px, py, z, diameter, height, color)
			end
		end
	end

	-- Interior trim is intentionally outside casts and shadows; the main furniture still has weight.
	local function detail(
		parent: Instance,
		name: string,
		x: number,
		y: number,
		z: number,
		w: number,
		h: number,
		depth: number,
		tint: Color3,
		material: Enum.Material
	): Part
		local p = box(parent, name, x, y, z, w, h, depth, tint, false)
		p.Material = material
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		return p
	end

	local function trestle(parent: Instance, name: string, x: number, z: number, w: number, depth: number, h: number)
		box(parent, name .. " Top", x, h - 0.13, z, w, 0.26, depth, wood)
		for _, side in { -1, 1 } do
			box(
				parent,
				name .. " Trestle",
				x + side * (w / 2 - 0.46),
				(h - 0.26) / 2,
				z,
				0.36,
				h - 0.26,
				depth * 0.72,
				dark
			)
		end
	end

	local function chair(parent: Instance, x: number, z: number, facing: number)
		box(parent, "Chair Seat", x, 1.35, z, 1.45, 0.24, 1.35, wood)
		for _, dx in { -0.5, 0.5 } do
			box(parent, "Chair Side", x + dx, 0.615, z, 0.19, 1.23, 1.08, dark)
		end
		box(parent, "Chair Back", x, 1.96, z + facing * 0.58, 1.37, 1.32, 0.17, wood)
	end

	local function wallNote(parent: Instance, name: string, x: number, y: number, z: number, w: number)
		detail(parent, name .. " Frame", x, y, z, w, 1.65, 0.16, dark, Enum.Material.WoodPlanks)
		detail(parent, name .. " Paper", x, y, z - 0.098, w - 0.35, 1.25, 0.032, pale, Enum.Material.Fabric)
		for _, dx in { -0.35, 0.22 } do
			detail(
				parent,
				name .. " Slip",
				x + dx,
				y + dx * 0.5,
				z - 0.124,
				0.35,
				0.12,
				0.026,
				clay,
				Enum.Material.Fabric
			)
		end
	end

	local function road(m: Instance, name: string, x: number, z: number, w: number, depth: number)
		box(m, name, x, 0, z, w, 0.055, depth, track, false)
	end

	local function fence(m: Instance, axis: Axis, from: number, to: number, line: number)
		local segments = math.ceil((to - from) / 5)
		local w = (to - from) / segments
		for j = 0, segments do
			along(m, axis, "Fence Post", from + j * w, line, 1.5, 0.5, 3, 0.45, dark)
		end
		for j = 0, segments - 1 do
			for _, y in { 0.8, 2.1 } do
				along(m, axis, "Fence Rail", from + (j + 0.5) * w, line, y, w, 0.3, 0.32, wood)
			end
		end
	end

	local terrain = model("Dust Flats")
	-- OT-144: Dust Creek's ground, boundary, edge bluffs and outer-ring band follow Dust Creek's
	-- own region footprint, not the whole map size, which now also covers Rust Junction.
	local hx, hz = manifest.size.x / 2, manifest.size.z / 2
	for _, regionInfo in ((manifest :: any).regions or {}) :: { any } do
		if regionInfo.id == "dust_creek" and regionInfo.size then
			hx, hz = regionInfo.size[1] / 2, regionInfo.size[2] / 2
		end
	end
	-- OT-271: the original 480 x 360 town. The town dressing keeps these bounds so its layout is
	-- unchanged; the ground, the boundary and the edge bluffs use the full footprint.
	local coreHx, coreHz = 240, 180
	box(terrain, "Ground", 0, -2, 0, hx * 2, 4, hz * 2, sand)
	-- Thin tiles tint the ground but never alter the walkable floor.
	local tiles = {
		Color3.fromRGB(160, 129, 93),
		Color3.fromRGB(166, 137, 100),
		Color3.fromRGB(171, 140, 103),
		Color3.fromRGB(159, 127, 90),
	}
	for i = 0, 19 do
		for j = 0, 14 do
			box(
				terrain,
				"Sand Tile",
				-228 + i * 24,
				-0.024,
				-168 + j * 24,
				24,
				0.05,
				24,
				tiles[(i * 13 + j * 7) % 4 + 1],
				false
			)
		end
	end
	for _, x in { -hx + 2, hx - 2 } do
		box(terrain, "Ridge Boundary", x, 7, 0, 4, 14, hz * 2, stone)
	end
	for _, z in { -hz + 2, hz - 2 } do
		box(terrain, "Ridge Boundary", 0, 7, z, hx * 2, 14, 4, stone)
	end
	-- Layered mesa silhouettes on the edge. No projected rocks in the playable loops.
	-- OT-271: the same 48 + 32 bluffs per side, spread along the new edge (they sat 8 to 9 studs
	-- inside the old 480 x 360 edge, and keep that inset).
	local rimStep = (hx - 11) * 2 / 47
	for i = 0, 47 do
		local x = -(hx - 11) + i * rimStep
		for _, z in { -(hz - 8), hz - 8 } do
			local h = 4 + (i * 7 % 11)
			local depth = 5 + i % 3
			box(terrain, "Rim Bluff", x, h / 2, z, rimStep + 0.25, h, depth, if i % 3 == 0 then clay else stone)
			-- the band sticks out 0.3 studs from the bluff's inner face (it was fully inside deep bluffs)
			box(
				terrain,
				"Rim Band",
				x,
				h * 0.6,
				z + (if z < 0 then 1 else -1) * (depth / 2 - 0.5),
				rimStep - 0.05,
				1,
				1.6,
				pale
			)
		end
	end
	local edgeStep = (hz - 18) * 2 / 31
	for i = 0, 31 do
		local z = -(hz - 18) + i * edgeStep
		for _, x in { -(hx - 9), hx - 9 } do
			local h = 3 + (i * 11 % 9)
			box(terrain, "Edge Bluff", x, h / 2, z, 5, h, edgeStep + 0.05, stone)
			box(terrain, "Edge Band", x + (if x < 0 then 2.8 else -2.8), h * 0.55, z, 1.5, 1, edgeStep - 0.15, clay)
		end
	end

	local streets = model("Streets")
	road(streets, "Main Street", 0, 0, 442, 14)
	road(streets, "South Track", -1, -110, 432, 14)
	road(streets, "West Trail", -187, 1, 15, 246)
	road(streets, "Central Lane", 0, -59, 16, 118)
	road(streets, "Depot Spur", 172, -58, 15, 125)
	road(streets, "Ore Road", 86, 61, 14, 114)
	road(streets, "Mine Approach", 109, 114, 57, 13)
	road(streets, "North Bypass", 181, 152, 60, 13)
	road(streets, "Mule Switchback", 196, 138, 12, 40)
	road(streets, "Back Lane", -56, 51, 85, 12)
	for i = 0, 82 do
		local x = -205 + i * 5
		for _, z in { -8.6, 8.6 } do
			if z > 0 and x > -87 and x < -49 then
				continue -- the saloon floor starts at this edge
			end
			box(streets, "Boardwalk", x, 0.06, z, 4.9, 0.12, 2.4, if i % 3 == 0 then dark else wood, false)
		end
	end
	for _, x in { -161, -91, -26, 71, 105, 163 } do
		local side = if x % 2 == 0 then -10.5 else 10.5
		box(streets, "Lantern Pole", x, 3.5, side, 0.6, 7, 0.6, wood)
		box(streets, "Lantern Arm", x, 6.4, side - 0.65, 0.28, 0.28, 1.5, iron, false)
		lamp(streets, x, 6.1, side - 1.1, 12)
	end
	-- Each departure has nearby cover but multiple ways to leave it on foot.
	local markerRoot = model("Raid Markers")
	for i, pos in { { -198, 112 }, { -198, -116 }, { -36, -145 }, { 146, -132 } } do
		local x, z = pos[1], pos[2]
		point(markerRoot, "EX_RaidSpawn", "Trail Entry " .. tostring(i), x, 0.75, z)
		fence(streets, "x", x - 6, x + 6, z - 7)
		fixture(streets, "Trail Supply Crate", x - 6.5, z + 5.8, 2.5, 2.4, 1.35)
	end
	-- OT-210: rift points on the same four trail entries (docs/rift_points.md section 10). Each is
	-- a 16 x 10 x 16 zone (no collision; MapLoader also clears it) over a pale floor mark.
	local rifts = model("Rift Points")
	local riftSpots: { { id: string, name: string, x: number, z: number } } = {
		{ id = "west_ridge", name = "West Ridge", x = -198, z = 112 },
		{ id = "sheriff_yard", name = "Sheriff Yard", x = -198, z = -116 },
		{ id = "south_track", name = "South Track", x = -36, z = -145 },
		{ id = "rail_siding", name = "Rail Siding", x = 146, z = -132 },
	}
	for _, r in riftSpots do
		local id, name, x, z = r.id, r.name, r.x, r.z
		local zone = box(rifts, "Rift " .. name, x, 5, z, 16, 10, 16, pale, false)
		zone.Transparency = 1
		zone:AddTag("EX_RiftPoint")
		zone:SetAttribute("RiftId", id)
		zone:SetAttribute("RiftName", name)
		-- opaque, so only the four zones add to the transparent-part budget
		local mark = box(rifts, "Rift Floor Mark", x, 0.05, z, 10, 0.1, 10, pale, false)
		mark.CanQuery = false
	end

	-- Mob markers: Husks keep to open mine approaches (and one holds the church yard) and Coyote
	-- pairs circle the South Track and the Main Street, bank and Boot Hill approaches. t57u: four
	-- of the six pairs used to sit on the far South Track and edges, 41+ studs from any loot, so
	-- almost no route met a mob; they now stand within about 35 studs of a loot district. Every
	-- marker stays clear of the four raid starts (53+ studs). OT-274 spreads them over the
	-- 600 x 450 map: the second mine Husk now guards the Pumpjack Claim, the first stands on the
	-- Telegraph Trail short of the relay (still within reach of the mine loot), and the South
	-- Track pair at (-50, -80) moved to the Wagon Wreck Camp, and the depot pair moved from
	-- (110, 5) to (155, 5), still on the depot loot and now in sight of the Rail Handcar.
	for i, p in { { 90, 172 }, { 255, 72 }, { -150, 70 } } do
		local markerPart = point(markerRoot, "EX_MobSpawn", "Prospector Post " .. tostring(i), p[1], 0.75, p[2])
		markerPart:SetAttribute("Mob", "prospector_husk")
		markerPart:SetAttribute("Radius", 12)
	end
	for i, p in { { -95, 2 }, { -60, -25 }, { -80, -185 }, { 60, 20 }, { 155, 5 }, { -30, 100 } } do
		local markerPart = point(markerRoot, "EX_MobSpawn", "Coyote Pair " .. tostring(i), p[1], 0.75, p[2])
		markerPart:SetAttribute("Mob", "dust_coyote")
		markerPart:SetAttribute("PackSize", 2)
		markerPart:SetAttribute("Radius", 35)
	end

	-- Saloon: front and side doors, a store counter and goods shelf, two ways out of the ground floor.
	local saloon = shell("Saloon", "SALOON", -68, 23, 34, 30, 16, clay, {
		south = { { at = -68, width = 7.6, door = true } },
		east = { { at = 23, width = 7.4, door = true, right = true } },
	})
	fixture(saloon, "Store Counter", -78, 20, 3.2, 14, 3.4)
	shelf(saloon, "Goods Shelf", -79, 34, 6)
	stockShelf(saloon, "Goods Shelf", -79, 34, 6)
	vessel(saloon, "Water Jug", -78, 4.11, 26.2, 0.78, 1.18, blue)
	-- Put the tables in two seating bays, leaving the front-to-side crossing open.
	for _, xy in { { -72.7, 17.15 }, { -59.5, 16.15 }, { -72.4, 29.2 } } do
		local x, z = xy[1], xy[2]
		trestle(saloon, "Saloon Table", x, z, 3.1, 2.55, 2.52)
		chair(saloon, x, z - 2.38, -1)
		chair(saloon, x, z + 2.38, 1)
		detail(saloon, "Table Runner", x, 2.54, z, 0.72, 0.035, 1.98, clay, Enum.Material.Fabric)
		detail(saloon, "Bread Board", x - 0.2, 2.61, z - 0.12, 0.72, 0.12, 0.76, pale, Enum.Material.Wood)
	end
	detail(saloon, "Entry Runner", -67.9, 0.037, 12.2, 3.7, 0.055, 5.1, clay, Enum.Material.Fabric)
	wallNote(saloon, "House Notices", -72, 5.2, 37.58, 3.1)
	detail(saloon, "Stock Parcel", -76.75, 3.98, 24.2, 0.86, 0.8, 0.92, pale, Enum.Material.Fabric)
	box(saloon, "Stair Partition", -59.7, 3.9, 28, 0.55, 7.8, 10, dark)
	-- Start north of the side-door aisle. Ten half-stud rises still meet the
	-- existing landing, but the first tread is no longer in the doorway lane.
	for i = 1, 10 do
		box(saloon, "Stair", -55.9, i * 0.25, 25.47 + (i - 1) * 0.92, 4.6, i * 0.5, 0.94, wood)
	end
	box(saloon, "Upstairs Landing", -56.4, 4.78, 36.2, 7, 0.44, 4.2, wood)
	box(saloon, "Landing Rail", -59.9, 5.88, 36.2, 0.35, 1.4, 4.2, dark)
	loot(saloon, "dc_saloon", "Till", -78.2, 3.9, 15)
	loot(saloon, "dc_saloon", "Sideboard", -63.8, 1.45, 35.55)
	loot(saloon, "dc_saloon", "Landing", -55.8, 5.5, 36.4)
	loot(saloon, "dc_saloon", "Guest Drawer", -53.3, 1.45, 14.5)
	lamp(saloon, -74, 6.8, 19, 15)

	-- Bank: L counter, one gated vault and an open staff way out to the Trapper's back lot.
	local bank = shell("Bank", "DUST CREEK BANK", 40, 47, 36, 26, 12, pale, {
		south = { { at = 37, width = 7.7, door = true } },
		north = { { at = 30, width = 7.4 } },
	})
	wall(bank, "x", 47, 58, 42, 12, iron, nil)
	wall(bank, "z", 42, 60, 47, 12, iron, { { at = 48, width = 7.3, door = true } })
	fixture(bank, "Teller Counter", 37, 45, 9, 2, 3.4)
	fixture(bank, "Counter Return", 41, 41.5, 1.8, 6, 3.4)
	shelf(bank, "Vault Shelves", 54.3, 44.6, 4.7)
	-- Waiting seats along the west wall leave a turn around the teller counter
	-- toward the rear exit and a straight staff-side approach to the vault.
	trestle(bank, "Lobby Bench", 24, 43.1, 1.52, 4.55, 1.5)
	box(bank, "Lobby Bench Back", 23.35, 2.0, 43.1, 0.22, 1.25, 4.58, wood)
	detail(bank, "Lobby Runner", 36.9, 0.036, 38.8, 3.35, 0.05, 6.2, blue, Enum.Material.Fabric)
	chair(bank, 36.6, 49.2, 1)
	detail(bank, "Teller Ledger", 39.35, 3.61, 45.06, 1.05, 0.16, 0.91, clay, Enum.Material.Fabric)
	detail(bank, "Vault Packet", 55.5, 2.31, 44.66, 1.18, 0.39, 0.7, pale, Enum.Material.Fabric)
	wallNote(bank, "Posted Rates", 39.25, 5.45, 59.57, 3.15)
	loot(bank, "dc_bank", "Teller Drawer", 35.6, 3.9, 45)
	loot(bank, "dc_bank", "Vault Safe", 54, 1.45, 57.6)

	local sheriff = shell("Sheriff", "SHERIFF", -105, -58, 33, 26, 11, blue, {
		south = { { at = -108, width = 7.4, door = true } },
		east = { { at = -55, width = 7.5, door = true, right = true } },
	})
	fixture(sheriff, "Duty Desk", -110, -63, 7, 2.9, 3)
	wall(sheriff, "z", -55, -45, -104, 11, iron, nil)
	box(sheriff, "Cell Divider", -111.5, 3, -49.3, 14, 6, 0.6, stone)
	shelf(sheriff, "Property Shelves", -91.75, -47.5, 3.25)
	trestle(sheriff, "Cell Cot", -114.1, -47.35, 5.2, 1.8, 1.44)
	detail(sheriff, "Cot Mattress", -114.1, 1.57, -47.35, 4.96, 0.26, 1.69, pale, Enum.Material.Fabric)
	detail(sheriff, "Cot Blanket", -113.22, 1.75, -47.33, 3.22, 0.1, 1.7, blue, Enum.Material.Fabric)
	detail(sheriff, "Cot Pillow", -116.02, 1.78, -47.36, 0.78, 0.16, 1.29, pale, Enum.Material.Fabric)
	chair(sheriff, -113.6, -59.84, 1)
	detail(sheriff, "Duty Ledger", -112.52, 3.22, -63, 0.87, 0.2, 1.0, blue, Enum.Material.Fabric)
	detail(sheriff, "Property Tag Roll", -91.9, 2.28, -47.48, 0.52, 0.33, 0.59, pale, Enum.Material.Fabric)
	wallNote(sheriff, "Roster", -110.6, 5.2, -45.42, 2.45)
	loot(sheriff, "dc_sheriff", "Desk", -110, 3.5, -63)
	loot(sheriff, "dc_sheriff", "Property Locker", -95, 1.45, -48)

	-- A freight shed, parallel platform and stalled engine frame the two depot approaches.
	local depot = shell("Depot", "DUST CREEK DEPOT", 135, -27, 33, 23, 11, clay, {
		south = { { at = 130, width = 7.7, door = true } },
		east = { { at = -24, width = 7.7 } },
	})
	local shed = shell("Freight Shed", "FREIGHT", 158, -20, 10, 14, 10, wood, {
		south = { { at = 158, width = 7.3, door = true } },
		-- Align the walk-through with the depot's east opening. Keep the
		-- southwest corner post and existing freight entrance in place.
		west = { { at = -24, width = 5.1 } },
	})
	fixture(depot, "Ticket Counter", 129, -22.3, 7, 2.3, 3.3)
	shelf(depot, "Lost Property Shelves", 136.3, -16.8, 6.6)
	detail(depot, "Timetable Pad", 131.27, 3.52, -22.22, 1.39, 0.2, 0.83, blue, Enum.Material.Fabric)
	wallNote(depot, "Timetable", 132.9, 5.4, -15.91, 3.5)
	trestle(depot, "Depot Bench", 140, -34, 5, 1.43, 1.5)
	box(depot, "Depot Bench Back", 140, 2.03, -34.58, 5.05, 1.19, 0.21, dark)
	shelf(shed, "Freight Sort Shelf", 155, -14.4, 2.45)
	detail(shed, "Baled Parcel", 155, 2.52, -14.4, 1.25, 0.82, 1.07, pale, Enum.Material.Fabric)
	detail(shed, "Freight Waybill", 155.8, 5.1, -13.43, 1.1, 0.71, 0.14, clay, Enum.Material.Fabric)
	fixture(shed, "Freight Pallet", 158.5, -17.3, 3.2, 2.6, 1.1)
	loot(depot, "dc_depot", "Ticket Counter", 129, 3.8, -22.3)
	loot(depot, "dc_depot", "Lost Property", 142, 1.45, -18)
	loot(depot, "dc_depot", "Bench Satchel", 140, 2, -34)
	loot(shed, "dc_depot", "Freight Pallet", 158.5, 1.6, -17.3)
	local rail = model("Rail Line")
	road(rail, "Rail Bed", 156, -46, 140, 12)
	for i = 0, 33 do
		box(rail, "Sleeper", 90 + i * 4, 0.09, -46, 0.65, 0.18, 8.6, wood, false)
	end
	for _, z in { -48.45, -43.55 } do
		for i = 0, 10 do
			box(rail, "Rail Section", 96 + i * 12, 0.18, z, 11.95, 0.16, 0.24, iron, false)
		end
	end
	for i = 0, 24 do
		box(rail, "Parallel Platform", 110 + i * 2.3, 0.18, -36.6, 2.29, 0.36, 5.4, wood)
	end
	local engine = model("Stalled Engine", rail)
	box(engine, "Chassis", 135, 1.7, -46, 20, 1.5, 5.7, dark)
	local boiler = box(engine, "Boiler", 132, 4.1, -46, 12.6, 4.1, 4.1, iron)
	boiler.Shape = Enum.PartType.Cylinder
	box(engine, "Cab", 141, 4.7, -46, 5.2, 6, 5.5, clay)
	box(engine, "Cab Roof", 141, 7.9, -46, 6, 0.5, 6.4, dark)
	box(engine, "Chimney", 127.6, 7.1, -46, 1.4, 3, 1.4, dark)
	for _, x in { 127, 135, 142 } do
		for _, z in { -49.15, -42.85 } do
			local wheel = box(engine, "Drive Wheel", x, 1.6, z, 0.7, 3, 3, iron, true, math.pi / 2)
			wheel.Shape = Enum.PartType.Cylinder
		end
	end
	fence(rail, "x", 115, 145, -58.4)
	box(rail, "Cut Pipe", 151, 0.8, -58.3, 3.5, 1, 1, iron, false)

	local tower = model("Water Tower")
	for _, x in { -155, -147 } do
		for _, z in { 91, 99 } do
			box(tower, "Tower Leg", x, 8, z, 1.1, 16, 1.1, wood)
			for y = 4, 12, 4 do
				box(tower, "Leg Collar", x, y, z, 1.25, 0.3, 1.25, iron, false)
			end
		end
		box(tower, "Crossbeam", x, 5, 95, 0.7, 0.65, 8, dark)
	end
	for _, z in { 91, 99 } do
		box(tower, "Crossbeam", -151, 5, z, 8, 0.65, 0.7, dark)
	end
	box(tower, "Tower Deck", -151, 15.8, 95, 12, 0.65, 12, dark)
	local tank = box(tower, "Water Tank", -151, 19.4, 95, 6.4, 10, 10, blue)
	tank.Shape = Enum.PartType.Cylinder
	tank.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	for _, y in { 17.1, 19.4, 21.7 } do
		local ring = box(tower, "Tank Hoop", -151, y, 95, 0.45, 10.2, 10.2, iron, false)
		ring.Shape = Enum.PartType.Cylinder
		ring.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	end
	local pump = model("Pump Hut", tower)
	box(pump, "Pump Hut Back", -138, 2.4, 101, 7, 4.8, 0.55, wood)
	box(pump, "Pump Hut Roof", -138, 5, 98.9, 7.5, 0.4, 5, dark)
	box(pump, "Pump Canopy Post", -135, 2.4, 96.8, 0.45, 4.8, 0.45, wood)
	trestle(pump, "Pump Box", -139, 98.5, 2.5, 1.6, 1.7)
	detail(pump, "Pump Mount", -136.35, 1.15, 100.22, 0.92, 2.3, 0.82, iron, Enum.Material.Metal)
	detail(pump, "Pump Handle", -136.73, 2.28, 100.04, 1.1, 0.15, 0.22, dark, Enum.Material.Wood)
	wallNote(pump, "Service Tag", -139.18, 3.35, 100.65, 1.5)
	fixture(tower, "Repair Crate", -158, 87, 2.8, 2.8, 1.4)
	loot(tower, "dc_water", "Repair Crate", -158, 1.9, 87)
	loot(pump, "dc_water", "Pump Box", -139, 2.2, 98.5)
	sign(tower, "WATER", -151, 13, 89, 8)

	-- Mine mouth and assay room are shallow, with a broad entry and a north return.
	local mine = shell("Mine Entrance", "DUST CREEK MINE", 125, 139.5, 28, 25, 11, stone, {
		south = { { at = 125, width = 11.5 } },
		north = { { at = 123, width = 8.4 } },
	})
	wall(mine, "x", 129, 139, 132, 11, stone, nil)
	wall(mine, "z", 132, 152, 129, 11, stone, { { at = 141, width = 7.4, door = true } })
	for i = 0, 5 do
		local x = 107 + i * 7
		box(mine, "Bluff Cap", x, 13, 144, 7.3, 4, 16, if i % 2 == 0 then clay else stone)
		box(mine, "Mineral Line", x, 13.4, 135.8, 7.25, 0.65, 0.5, pale, false)
	end
	-- Shallow bevel at the open entrance; normal ground continues past its edges.
	local ramp = Instance.new("WedgePart")
	ramp.Name = "Mine Ramp"
	ramp.Size = Vector3.new(10, 0.4, 7)
	ramp.CFrame = CFrame.new(125, 0.04, 124)
	ramp.Color = stone
	ramp.Anchored = true
	ramp.Parent = mine
	-- Low sorting pallet instead of balancing a tall crate above the aisle.
	trestle(mine, "Ore Sorting Pallet", 115.6, 137, 3.4, 3.08, 0.74)
	detail(mine, "Assay Slip", 136.65, 3.065, 147.55, 0.72, 0.1, 1.0, pale, Enum.Material.Fabric)
	detail(mine, "Ore Sample", 136.6, 3.28, 146.62, 0.38, 0.29, 0.38, clay, Enum.Material.Slate)
	-- Samples are filed at the back wall, not along the turn from the mine.
	shelf(mine, "Assay Shelf", 136.1, 150.7, 3.8)
	detail(mine, "Sample Sack", 136.2, 2.485, 150.6, 0.92, 0.75, 0.78, pale, Enum.Material.Fabric)
	fixture(mine, "Assay Bench", 134.9, 147.3, 4.5, 2.6, 2.9)
	for _, pos in { { 117, 123 }, { 138, 119 } } do
		fixture(mine, "Ore Cart", pos[1], pos[2], 3, 5, 2.2)
	end
	for i = 0, 8 do
		box(mine, "Ore Road Bed Tie", 123.7, 0.055, 111 + i * 2, 5, 0.13, 0.45, wood, false)
	end
	box(mine, "Broken Flume", 161, 1.2, 122.8, 8, 1.1, 0.6, wood, false)
	lamp(mine, 120, 6, 128.5, 12)
	lamp(mine, 133, 5.3, 145, 10)
	loot(mine, "dc_mine", "Ore Sorting Pallet", 115.6, 1.2, 137)
	loot(mine, "dc_mine", "Assay Bench", 134.9, 3.4, 147.3)

	local church = shell("Church", "CHAPEL", -115, 51, 26, 27, 12, pale, {
		south = { { at = -115, width = 7.8, door = true } },
		east = { { at = 50, width = 7.8 } },
	})
	wall(church, "x", -127.5, -102.5, 59, 12, pale, { { at = -111, width = 7.4, door = true } })
	for z = 42, 54, 4 do
		-- Keep both pew ends back from the east entrance while retaining the central aisle.
		for _, x in { -122.3, -108.8 } do
			trestle(church, "Pew", x, z, 5.2, 1.25, 1.5)
			box(church, "Pew Back", x, 1.99, z - 0.55, 5.22, 1.23, 0.19, wood)
		end
	end
	fixture(church, "Collection Box", -120, 39.6, 2.2, 1.8, 2.6)
	trestle(church, "Vestry Table", -120.1, 62.05, 4.3, 2.1, 2.95)
	detail(church, "Vestry Ledger", -120.35, 3.07, 62.13, 1.08, 0.23, 0.97, blue, Enum.Material.Fabric)
	detail(church, "Chapel Runner", -115, 0.039, 47.5, 3.5, 0.052, 13.1, clay, Enum.Material.Fabric)
	wallNote(church, "Vestry Notices", -120.2, 5.2, 64.08, 2.5)
	for _, x in { -117.6, -112.4 } do
		for _, z in { 39.2, 44.4 } do
			box(church, "Steeple Post", x, 15.2, z, 0.6, 6.1, 0.6, wood)
		end
	end
	box(church, "Steeple Cap", -115, 18.55, 41.8, 6, 0.65, 6, iron)
	local spire = box(church, "Spire", -115, 21, 41.8, 4.5, 0.8, 0.8, pale, false)
	spire.Shape = Enum.PartType.Cylinder
	spire.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	loot(church, "dc_church", "Collection Box", -120, 3.1, 39.6)
	loot(church, "dc_church", "Vestry", -106, 1.45, 62.2)

	local boot = model("Boot Hill")
	fence(boot, "x", -41, -23, 103)
	fence(boot, "x", -12, 7, 103)
	fence(boot, "x", -41, 7, 136)
	fence(boot, "z", 103, 136, -41)
	fence(boot, "z", 112, 136, 7)
	sign(boot, "BOOT HILL", -17.5, 4, 102.6, 10)
	for _, x in { -36, -29, -5, 2 } do
		for _, z in { 112, 121, 129 } do
			box(boot, "Low Grave Stone", x, 0.85, z, 1.85, 1.7, 0.55, stone)
			box(boot, "Grave Curb", x, 0.13, z - 1.15, 2.1, 0.26, 2.6, pale)
		end
	end
	fixture(boot, "Caretaker Box", -34, 106, 2.9, 1.7, 1.8)
	box(boot, "Stone Bench", -8, 0.95, 130, 6.4, 1.9, 1.7, stone)
	loot(boot, "dc_boot", "Caretaker Box", -34, 2.3, 106)
	loot(boot, "dc_boot", "Stone Bench", -8, 2.4, 130)

	local exits = model("Extractions")
	local function extract(name: string, x: number, z: number, w: number, depth: number, seconds: number)
		local p = box(exits, name, x, 2, z, w, 4.4, depth, Color3.fromRGB(89, 166, 123), false)
		p.Transparency = 0.7
		p:AddTag("EX_Extract")
		p:SetAttribute("ExtractName", name)
		p:SetAttribute("ExtractSeconds", seconds)
	end
	local coach = model("Stagecoach", exits)
	box(coach, "Coach Body", 25.5, 3.7, -44, 5.4, 4.2, 9, clay)
	box(coach, "Coach Roof", 25.5, 6.05, -44, 6, 0.45, 9.4, dark)
	box(coach, "Coach Tongue", 25.5, 1.55, -36.7, 0.5, 0.45, 6, wood, false)
	for _, x in { 22.65, 28.35 } do
		for _, z in { -41.1, -46.9 } do
			local wheel = box(coach, "Coach Wheel", x, 1.65, z, 0.38, 3.3, 3.3, dark, false)
			wheel.Shape = Enum.PartType.Cylinder
		end
	end
	lamp(coach, 22.1, 4.9, -42, 10)
	sign(coach, "STAGECOACH", 25.5, 5.1, -48.7, 9)
	extract("Stagecoach", 16, -42, 14, 12, 12)

	local handcar = model("Rail Handcar", exits)
	box(handcar, "Handcar Frame", 207.1, 1.5, -46, 7.6, 1, 5.7, wood)
	box(handcar, "Pivot", 207.1, 2.45, -46, 0.6, 2.4, 0.6, iron)
	box(handcar, "Pump Arm", 207.1, 3.7, -46, 5.5, 0.3, 0.32, iron)
	for _, z in { -48.3, -43.7 } do
		for _, x in { 204.6, 209.6 } do
			local wheel = box(handcar, "Handcar Wheel", x, 0.8, z, 0.34, 1.6, 1.6, iron, true, math.pi / 2)
			wheel.Shape = Enum.PartType.Cylinder
		end
	end
	box(handcar, "Rail Berm", 196, 0.8, -51.8, 11, 1.6, 2.2, stone)
	sign(handcar, "HANDCAR", 205, 4.3, -47, 8)
	extract("Rail Handcar", 197, -40, 12, 12, 8)

	local trail = model("Mule Trail", exits)
	for i = 1, 4 do
		local z = 138 - i * 5.5
		local x = 205 + i % 2
		for level = 0, 2 do
			box(trail, "Trail Cairn", x, 0.23 + level * 0.41, z, 2.2 - level * 0.52, 0.45, 2 - level * 0.46, stone)
		end
	end
	fence(trail, "z", 110, 139, 211)
	sign(trail, "MULE TRAIL", 201, 4.5, 116.8, 9)
	extract("Mule Trail", 196, 124, 10, 14, 10)

	local hazards = model("Hazards")
	local function hazard(name: string, x: number, z: number, w: number, depth: number, damage: number, tint: Color3)
		local p = box(hazards, name, x, 1.2, z, w, 2.55, depth, tint, false)
		p.Transparency = 0.63
		p:AddTag("EX_Hazard")
		p:SetAttribute("Damage", damage)
		p:SetAttribute("HazardName", name)
	end
	hazard("Tailings runoff", 160, 125, 12, 8, 8, Color3.fromRGB(188, 147, 74))
	hazard("Split steam pipe", 152, -56, 10, 8, 10, Color3.fromRGB(195, 206, 204))

	local function killer(id: string, x: number, z: number, radius: number, patrols: { { number } })
		local p = point(markerRoot, "EX_KillerSpawn", id, x, 0.75, z)
		p:SetAttribute("Killer", id)
		p:SetAttribute("TerritoryRadius", radius)
		for i, patrol in patrols do
			point(markerRoot, "EX_PatrolPoint", id .. " patrol " .. tostring(i), patrol[1], 0.75, patrol[2])
		end
	end
	-- t57u: the Trapper's territory was 62 studs around the bank lot, so 16 of the 20 loot spots
	-- and every raid start lay outside any killer's reach and most raids never met a killer.
	-- 125 studs (the archetype default is 130) makes it the map's roamer: it still patrols the
	-- bank block, and the raid's killer pressure can lead it to a squad in the middle of town.
	-- OT-274: his north point moved from the bank block (50, 87) to the Telegraph Trail (70, 184),
	-- the edge of his 125 studs, so he walks out into the ring.
	killer("trapper", 39, 66, 125, { { -6, 54 }, { 23, 21 }, { 63, 38 }, { 70, 184 } })
	killer("shade", 125, 126, 58, { { 95, 118 }, { 107, 98 }, { 151, 112 }, { 152, 143 } })

	-- The scenery pass comes last so it can reserve the actual gameplay marker footprints.
	local dressing = model("Western Dressing")
	local facade = model("Town Facades", dressing)
	local furniture = model("Street Furniture", dressing)
	local railside = model("Rail Dressing", dressing)
	local range = model("Range Dressing", dressing)
	local waterworks = model("Waterworks Dressing", dressing)
	local reserved: { { at: Vector3, x: number, z: number } } = {}
	local tags = {
		"EX_LootSpawn",
		"EX_Extract",
		"EX_KillerSpawn",
		"EX_MobSpawn",
		"EX_Hazard",
		"EX_RaidSpawn",
		"EX_PatrolPoint",
		"EX_RiftPoint",
	}
	local function projected(cf: CFrame, size: Vector3): (number, number)
		local half = size / 2
		local right, up, look = cf.RightVector, cf.UpVector, cf.LookVector
		return math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(look.X) * half.Z,
			math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(look.Z) * half.Z
	end
	for _, item in root:GetDescendants() do
		if item:IsA("BasePart") then
			for _, tag in tags do
				if item:HasTag(tag) then
					local x, z = projected(item.CFrame, item.Size)
					table.insert(reserved, { at = item.CFrame.Position, x = x, z = z })
					break
				end
			end
		end
	end

	local sage = Color3.fromRGB(94, 111, 65)
	local sunGrass = Color3.fromRGB(127, 137, 75)
	local dryGrass = Color3.fromRGB(154, 123, 82)
	local function dress(
		parent: Instance,
		name: string,
		cf: CFrame,
		size: Vector3,
		tint: Color3,
		shape: Enum.PartType?
	): Part?
		local pos = cf.Position
		local px, pz = projected(cf, size)
		if math.abs(pos.X) + px >= coreHx - 2 or math.abs(pos.Z) + pz >= coreHz - 2 or math.abs(pos.Z) - pz < 6 then
			return nil
		end
		for _, protected in reserved do
			local dx = math.max(0, math.abs(pos.X - protected.at.X) - px - protected.x)
			local dz = math.max(0, math.abs(pos.Z - protected.at.Z) - pz - protected.z)
			if dx * dx + dz * dz < 16 then
				return nil
			end
		end
		local prop = box(parent, name, pos.X, pos.Y, pos.Z, size.X, size.Y, size.Z, tint, false)
		prop.CFrame = cf
		prop.Shape = shape or Enum.PartType.Block
		prop.CanQuery = false
		prop.CanTouch = false
		prop.CastShadow = false
		return prop
	end

	local function front(
		name: string,
		x: number,
		z: number,
		roofHeight: number,
		width: number,
		out: number,
		depth: number,
		windowOffsets: { number }
	)
		local section = model(name, facade)
		local frontFrame = CFrame.new(x, 0, z) * CFrame.Angles(0, if out < 0 then 0 else math.pi, 0)
		local function trim(namePart: string, size: Vector3, localFrame: CFrame, tint: Color3)
			return dress(section, namePart, frontFrame * localFrame, size, tint)
		end
		trim(
			"Porch Roof",
			Vector3.new(width, 0.3, depth),
			CFrame.new(0, 9.15, -depth / 2) * CFrame.Angles(-0.09, 0, 0),
			wood
		)
		trim("Porch Fascia", Vector3.new(width, 0.48, 0.24), CFrame.new(0, 9.08, -depth), dark)
		trim("Dark Roof Trim", Vector3.new(width + 1, 0.36, 0.62), CFrame.new(0, roofHeight + 0.17, -0.34), dark)
		for _, side in { -1, 1 } do
			local post = side * (width / 2 - 0.65)
			trim("Porch Post", Vector3.new(0.44, 9, 0.44), CFrame.new(post, 4.5, -depth + 0.35), wood)
			trim(
				"Porch Brace",
				Vector3.new(0.26, 1.9, 0.32),
				CFrame.new(post - side * 0.42, 8.1, -depth + 0.33) * CFrame.Angles(0, 0, -side * 0.53),
				dark
			)
		end
		for _, offset in windowOffsets do
			local w = CFrame.new(offset, 4.95, -0.37)
			trim("Window Inset", Vector3.new(2.65, 3.4, 0.09), w, dark)
			for _, side in { -1, 1 } do
				trim("Window Frame", Vector3.new(0.17, 3.6, 0.13), w * CFrame.new(side * 1.36, 0, -0.08), pale)
				trim("Shutter", Vector3.new(0.82, 3.15, 0.13), w * CFrame.new(side * 1.82, 0, -0.04), blue)
				trim("Window Frame", Vector3.new(2.86, 0.18, 0.13), w * CFrame.new(0, side * 1.77, -0.08), pale)
			end
			trim("Sash", Vector3.new(2.68, 0.12, 0.14), w * CFrame.new(0, 0, -0.11), wood)
			trim("Window Sill", Vector3.new(3.17, 0.19, 0.44), w * CFrame.new(0, -1.91, -0.13), dark)
		end
	end
	front("Saloon Front", -68, 8, 16, 31, -1, 1.58, { -10, 9.5 })
	front("Bank Front", 40, 34, 12, 32, -1, 3.8, { -11.6, 11.5 })
	front("Sheriff Front", -105, -45, 11, 29, 1, 3.4, { -9, 9 })
	front("Depot Front", 135, -15.5, 11, 29, 1, 3.8, { -8.5, 8.5 })
	front("Freight Front", 158, -13, 10, 8.4, 1, 2.6, {})
	front("Chapel Front", -115, 37.5, 12, 23, -1, 2.8, { -7.5, 7.5 })
	front("Mine Head", 125, 127, 11, 23.5, -1, 3, {})

	local function labelPlate(parent: Instance, text: string, cf: CFrame, width: number, height: number, paper: boolean)
		local plaque = dress(
			parent,
			if paper then "Wanted Poster" else "Street Sign Board",
			cf,
			Vector3.new(width, height, 0.13),
			if paper then pale else dark
		)
		if not plaque then
			return
		end
		local face = Instance.new("SurfaceGui")
		face.Face = Enum.NormalId.Front
		face.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		face.PixelsPerStud = 45
		face.LightInfluence = 0.35
		face.Parent = plaque
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(0.06, 0.05)
		label.Size = UDim2.fromScale(0.88, 0.9)
		label.Text = text
		label.TextWrapped = true
		label.TextScaled = true
		label.Font = Enum.Font.GothamBold
		label.TextColor3 = if paper then dark else pale
		label.Parent = face
		local limit = Instance.new("UITextSizeConstraint")
		limit.MinTextSize, limit.MaxTextSize = 8, 38
		limit.Parent = label
	end
	labelPlate(facade, "WANTED\nTHE DUST RIDER", CFrame.new(-80, 3.9, 7.48), 1.7, 2.15, true)
	labelPlate(
		facade,
		"WANTED\nTHE RED SPUR",
		CFrame.new(-114, 3.8, -44.52) * CFrame.Angles(0, math.pi, 0),
		1.75,
		2.15,
		true
	)
	labelPlate(facade, "FREIGHT OFFICE", CFrame.new(135, 7.35, -15.05) * CFrame.Angles(0, math.pi, 0), 7, 1.28, false)
	labelPlate(facade, "WATER & FEED", CFrame.new(-57, 7.3, 7.5), 4.25, 1.18, false)

	local function barrel(x: number, z: number, scale: number)
		local base = CFrame.new(x, 0, z) * CFrame.Angles(0, 0, math.pi / 2)
		dress(
			furniture,
			"Barrel Body",
			base * CFrame.new(1.12 * scale, 0, 0),
			Vector3.new(2.24, 1.65, 1.65) * scale,
			wood,
			Enum.PartType.Cylinder
		)
		for _, y in { 0.36, 1.85 } do
			dress(
				furniture,
				"Barrel Hoop",
				base * CFrame.new(y * scale, 0, 0),
				Vector3.new(0.15, 1.73, 1.73) * scale,
				iron,
				Enum.PartType.Cylinder
			)
		end
		dress(
			furniture,
			"Barrel Lid",
			base * CFrame.new(2.27 * scale, 0, 0),
			Vector3.new(0.08, 1.52, 1.52) * scale,
			dark,
			Enum.PartType.Cylinder
		)
	end
	local function crate(x: number, z: number, level: number, yaw: number)
		local frame = CFrame.new(x, level + 0.8, z) * CFrame.Angles(0, yaw, 0)
		dress(furniture, "Cargo Crate", frame, Vector3.new(1.95, 1.6, 1.7), wood)
		for _, side in { -1, 1 } do
			dress(
				furniture,
				"Crate Slat",
				frame * CFrame.new(side * 0.64, 0, -0.87),
				Vector3.new(0.18, 1.6, 0.12),
				dark
			)
		end
		dress(
			furniture,
			"Crate Brace",
			frame * CFrame.new(0, 0, -0.9) * CFrame.Angles(0, 0, -0.64),
			Vector3.new(0.18, 2.02, 0.10),
			pale
		)
	end
	for i, item in
		{
			{ -91, 13 },
			{ -47, 12 },
			{ 23, 26 },
			{ 57, 27 },
			{ -122, -41 },
			{ -90, -39 },
			{ 129, -10 },
			{ 148, -10 },
			{ 160, -9 },
			{ -127, 32 },
			{ 116, 117 },
		}
	do
		local x, z = item[1], item[2]
		barrel(x, z, 0.94 + (i % 3) * 0.08)
		crate(x + 2.2, z + 0.7, 0, i * 0.27)
		if i % 3 == 1 then
			crate(x + 2.2, z + 0.7, 1.6, i * 0.27 + 0.16)
		end
	end
	local function hitch(x: number, z: number)
		for _, offset in { -2.7, 2.7 } do
			dress(furniture, "Hitching Post", CFrame.new(x + offset, 1.25, z), Vector3.new(0.46, 2.5, 0.52), wood)
		end
		dress(furniture, "Hitching Rail", CFrame.new(x, 2.05, z), Vector3.new(6.3, 0.28, 0.4), dark)
	end
	local function trough(x: number, z: number)
		local t = CFrame.new(x, 0, z)
		dress(furniture, "Trough Base", t * CFrame.new(0, 0.35, 0), Vector3.new(4.2, 0.7, 1.65), wood)
		dress(furniture, "Trough Water", t * CFrame.new(0, 0.71, 0), Vector3.new(3.72, 0.06, 1.28), blue)
		for _, s in { -1, 1 } do
			dress(furniture, "Trough Rim", t * CFrame.new(0, 0.78, s * 0.78), Vector3.new(4.35, 0.36, 0.19), dark)
			dress(furniture, "Trough End", t * CFrame.new(s * 2, 0.78, 0), Vector3.new(0.18, 0.36, 1.59), dark)
		end
	end
	for _, pair in { { -103, 13 }, { -54, -13 }, { 50, 13 }, { 119, -10 } } do
		hitch(pair[1], pair[2])
		trough(pair[1] - 2.0, pair[2] + (if pair[2] < 0 then -2.2 else 2.2))
	end

	-- Spare wagon wheels, plus a tilted open wagon with a broken drawbar.
	local function wheel(parent: Instance, name: string, axis: CFrame, radius: number)
		-- Short chords form an open rim so the road shows through the five spokes.
		for i = 0, 9 do
			local phi = (i + 0.5) * math.pi / 5
			local rim = axis * CFrame.Angles(phi, 0, 0) * CFrame.new(0, radius * 0.95, 0)
			dress(parent, name, rim, Vector3.new(0.27, 0.2, radius * 0.63), dark)
		end
		dress(
			parent,
			"Wheel Hub",
			axis * CFrame.new(0.21, 0, 0),
			Vector3.new(0.23, radius * 0.48, radius * 0.48),
			iron,
			Enum.PartType.Cylinder
		)
		for i = 0, 4 do
			dress(
				parent,
				"Wheel Spoke",
				axis * CFrame.new(0.19, 0, 0) * CFrame.Angles(i * math.pi / 5, 0, 0),
				Vector3.new(0.12, radius * 1.82, 0.1),
				wood
			)
		end
	end
	local wagon = CFrame.new(-27, 0.05, 20) * CFrame.Angles(0, 0.22, -0.13)
	dress(furniture, "Broken Wagon Bed", wagon * CFrame.new(0, 1.2, 0), Vector3.new(7.6, 0.45, 3.8), wood)
	for _, side in { -1, 1 } do
		dress(
			furniture,
			"Wagon Slatted Side",
			wagon * CFrame.new(0, 2, side * 1.72),
			Vector3.new(7.6, 0.95, 0.19),
			wood
		)
	end
	dress(furniture, "Broken Drawbar", wagon * CFrame.new(-5.0, 0.95, 0.46), Vector3.new(3.0, 0.27, 0.32), dark)
	wheel(furniture, "Wagon Wheel", wagon * CFrame.new(1.8, 1.55, 2.03) * CFrame.Angles(0, math.pi / 2, 0), 1.47)
	wheel(furniture, "Loose Wagon Wheel", CFrame.new(-24, 1.45, 24) * CFrame.Angles(0.27, 1.22, -0.1), 1.35)
	wheel(furniture, "Spare Wagon Wheel", CFrame.new(-127, 1.12, -35) * CFrame.Angles(0, 1.2, 0.38), 1.12)

	for _, x in { 104, 166 } do
		local frame = CFrame.new(x, 0, -46)
		dress(railside, "Mine Cart Chassis", frame * CFrame.new(0, 0.94, 0), Vector3.new(4.1, 0.34, 4.2), iron)
		dress(railside, "Mine Cart Bin", frame * CFrame.new(0, 1.62, 0), Vector3.new(3.6, 1.0, 3.5), dark)
		for _, side in { -1, 1 } do
			dress(
				railside,
				"Mine Cart Lip",
				frame * CFrame.new(0, 2.16, side * 1.77),
				Vector3.new(3.85, 0.24, 0.18),
				iron
			)
			for _, xx in { -1.35, 1.35 } do
				dress(
					railside,
					"Cart Wheel",
					frame * CFrame.new(xx, 0.58, side * 2.37) * CFrame.Angles(0, math.pi / 2, 0),
					Vector3.new(0.24, 0.9, 0.9),
					iron,
					Enum.PartType.Cylinder
				)
			end
		end
	end
	for i = 0, 5 do
		local x = 91 + i * 3.5
		dress(railside, "Rail Fence Post", CFrame.new(x, 1.28, -54.1), Vector3.new(0.45, 2.55, 0.45), dark)
		if i > 0 then
			for _, y in { 0.7, 1.91 } do
				dress(railside, "Rail Fence Rail", CFrame.new(x - 1.75, y, -54.1), Vector3.new(3.5, 0.3, 0.28), wood)
			end
		end
	end

	for i, at in
		{
			{ -214, -82 },
			{ -205, 54 },
			{ -158, -73 },
			{ -163, -25 },
			{ -150, 131 },
			{ -87, 139 },
			{ -39, 75 },
			{ 24, 101 },
			{ 64, 124 },
			{ 98, -132 },
			{ 71, -42 },
			{ 213, 79 },
			{ 223, -116 },
			{ 146, 62 },
			{ 191, 32 },
		}
	do
		local base = CFrame.new(at[1], 0, at[2]) * CFrame.Angles(0, i * 1.67, 0)
		local height = 4.2 + (i % 3) * 0.62
		local tint = if i % 2 == 0 then sage else sunGrass
		dress(
			range,
			"Cactus Stem",
			base * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
			Vector3.new(height, 0.68, 0.68),
			tint,
			Enum.PartType.Cylinder
		)
		dress(
			range,
			"Cactus Tip",
			base * CFrame.new(0, height, 0),
			Vector3.new(0.68, 0.66, 0.68),
			tint,
			Enum.PartType.Ball
		)
		for arm = 1, if i % 3 == 0 then 1 else 2 do
			local side = if arm == 1 then 1 else -1
			local y = if arm == 1 then height * 0.48 else height * 0.61
			local reach = 0.85 + (i % 3) * 0.15
			dress(
				range,
				"Cactus Arm",
				base * CFrame.new(side * reach / 2, y, 0),
				Vector3.new(reach + 0.38, 0.46, 0.46),
				tint,
				Enum.PartType.Cylinder
			)
			dress(
				range,
				"Cactus Arm Tip",
				base * CFrame.new(side * reach, y + 0.47, 0) * CFrame.Angles(0, 0, math.pi / 2),
				Vector3.new(1.18, 0.46, 0.46),
				tint,
				Enum.PartType.Cylinder
			)
		end
	end
	for i, at in
		{
			{ -169, -21 },
			{ -128, 19 },
			{ -38, 25 },
			{ 14, 12 },
			{ 74, -13 },
			{ 102, 15 },
			{ 183, 33 },
			{ 206, -26 },
			{ -83, -101 },
			{ 98, 79 },
		}
	do
		for j = 0, 1 do
			local tumble = CFrame.new(at[1] + j * 1.5, 0.56 - j * 0.15, at[2] + j * 0.65)
			for k = 0, 4 do
				local curve = tumble * CFrame.Angles(i * 0.14 + k * 0.23, k * 2.4, k * 0.52)
				dress(range, "Tumbleweed Stem", curve, Vector3.new(1.32 - j * 0.4, 0.10, 0.10), dryGrass)
			end
		end
	end

	local mill = CFrame.new(-127, 0, 119)
	for _, x in { -2.8, 2.8 } do
		for _, z in { -2.8, 2.8 } do
			local xx, zz = x * 0.31, z * 0.31
			local startPoint, endPoint = (mill * CFrame.new(x, 0, z)).Position, (mill * CFrame.new(xx, 18, zz)).Position
			dress(
				waterworks,
				"Windmill Leg",
				CFrame.lookAt((startPoint + endPoint) / 2, endPoint),
				Vector3.new(0.6, 0.6, (endPoint - startPoint).Magnitude),
				iron
			)
		end
	end
	for _, side in { -1, 1 } do
		for _, y in { 5, 10, 15 } do
			local span = 5.6 - y * 0.22
			dress(
				waterworks,
				"Mill Cross Brace",
				mill * CFrame.new(0, y, side * span / 2) * CFrame.Angles(0, 0, side * 0.36),
				Vector3.new(span, 0.31, 0.34),
				dark
			)
		end
	end
	dress(waterworks, "Mill Platform", mill * CFrame.new(0, 17.9, 0), Vector3.new(3.0, 0.3, 3.0), wood)
	dress(waterworks, "Mill Mast", mill * CFrame.new(0, 19.08, 0), Vector3.new(0.64, 2.7, 0.64), iron)
	dress(waterworks, "Mill Shaft", mill * CFrame.new(0, 20.33, 0.9), Vector3.new(0.36, 0.36, 5.7), iron)
	dress(waterworks, "Mill Tail", mill * CFrame.new(0, 20.9, 3), Vector3.new(0.24, 1.6, 3), iron)
	local hubFrame = mill * CFrame.new(0, 20.4, -1.65)
	dress(
		waterworks,
		"Mill Rotor Hub",
		hubFrame * CFrame.Angles(0, math.pi / 2, 0),
		Vector3.new(0.55, 1.35, 1.35),
		iron,
		Enum.PartType.Cylinder
	)
	for i = 0, 9 do
		local rotor = hubFrame * CFrame.Angles(0, 0, i * math.pi / 5 + 0.18)
		dress(waterworks, "Windmill Spoke", rotor * CFrame.new(2.25, 0, 0), Vector3.new(4.0, 0.17, 0.19), iron)
		dress(
			waterworks,
			"Windmill Sail",
			rotor * CFrame.new(3.65, 0, 0) * CFrame.Angles(0.2, 0, 0.25),
			Vector3.new(1.38, 0.91, 0.16),
			pale
		)
	end
	-- OT-117 Dust Creek pass. Site the new roofs after the exterior pass so the
	-- original street dressing sees the same loot marker footprints as before.
	local function shelters()
		local sheltersRoot = model("Open Area Shelters")
		local fadedGreen = Color3.fromRGB(92, 112, 96)
		local weatheredRed = Color3.fromRGB(138, 86, 66)

		local function piece(
			parent: Model,
			origin: CFrame,
			name: string,
			at: CFrame,
			size: Vector3,
			tint: Color3,
			material: Enum.Material,
			solid: boolean?
		): Part
			local cf = origin * at
			local p = box(
				parent,
				name,
				cf.Position.X,
				cf.Position.Y,
				cf.Position.Z,
				size.X,
				size.Y,
				size.Z,
				tint,
				solid == true
			)
			p.CFrame = cf
			p.Material = material
			p.CastShadow = false
			if not solid then
				p.CanQuery = false
				p.CanTouch = false
			end
			return p
		end

		local function post(parent: Model, origin: CFrame, x: number, z: number, baseY: number, topY: number)
			piece(
				parent,
				origin,
				"Roof Post",
				CFrame.new(x, (baseY + topY) / 2, z),
				Vector3.new(0.47, topY - baseY, 0.47),
				wood,
				Enum.Material.WoodPlanks,
				true
			)
			piece(
				parent,
				origin,
				"Post Boot",
				CFrame.new(x, baseY + 0.13, z),
				Vector3.new(0.56, 0.26, 0.56),
				iron,
				Enum.Material.Metal
			)
		end

		local function brace(parent: Model, origin: CFrame, a: Vector3, b: Vector3)
			piece(
				parent,
				origin,
				"Corner Brace",
				CFrame.lookAt((a + b) / 2, b),
				Vector3.new(0.27, 0.31, (a - b).Magnitude),
				dark,
				Enum.Material.WoodPlanks
			)
		end

		local function deck(parent: Model, origin: CFrame, width: number, depth: number, top: number)
			piece(
				parent,
				origin,
				"Shelter Floor",
				CFrame.new(0, top / 2, 0),
				Vector3.new(width, top, depth),
				wood,
				Enum.Material.WoodPlanks,
				true
			)
		end

		local function plaque(parent: Model, origin: CFrame, name: string, at: CFrame, width: number, anchorY: number)
			local board = piece(
				parent,
				origin,
				"Shelter Sign",
				at,
				Vector3.new(width, 0.89, 0.19),
				dark,
				Enum.Material.WoodPlanks
			)
			-- Tie the painted sign to the eave instead of floating across the entry.
			local bottom = at.Position.Y + 0.36
			for _, x in { -width * 0.33, width * 0.33 } do
				piece(
					parent,
					origin,
					"Sign Hanger",
					CFrame.new(at.Position.X + x, (bottom + anchorY) / 2, at.Position.Z),
					Vector3.new(0.095, anchorY - bottom, 0.095),
					iron,
					Enum.Material.Metal
				)
			end
			local face = Instance.new("SurfaceGui")
			face.Face = Enum.NormalId.Front
			face.Parent = board
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.TextScaled = true
			label.Font = Enum.Font.GothamBold
			label.TextColor3 = pale
			label.Text = name
			label.Parent = face
		end

		local function moveBootLoot(oldX: number, oldZ: number, parent: Model, destination: Vector3)
			for _, markerPart in boot:GetChildren() do
				if markerPart:IsA("BasePart") and markerPart:HasTag("EX_LootSpawn") then
					local old = markerPart.CFrame.Position
					if math.abs(old.X - oldX) < 0.02 and math.abs(old.Z - oldZ) < 0.02 then
						markerPart.CFrame = CFrame.new(destination)
						markerPart.Parent = parent
						return
					end
				end
			end
			error(`Missing original Boot Hill loot at {oldX}, {oldZ}`)
		end

		-- The water tower's original repair crate and toolbox remain exactly where they were.
		-- The nearby tower legs stand outside the shed's roof, not through it.
		local repair = model("Prospector Repair Shack", sheltersRoot)
		local repairAt = CFrame.new(-160.4, 0, 85.7)
		deck(repair, repairAt, 8.14, 7.25, 0.13)
		for _, x in { -3.76, 3.76 } do
			for _, z in { -3.26, 3.26 } do
				post(repair, repairAt, x, z, 0.13, if z < 0 then 7.0 else 6.43)
			end
			brace(repair, repairAt, Vector3.new(x, 5.3, -3.26), Vector3.new(x * 0.69, 6.78, -3.26))
		end
		piece(
			repair,
			repairAt,
			"Repair Back Boards",
			CFrame.new(0, 2.03, 3.17),
			Vector3.new(7.72, 3.8, 0.26),
			fadedGreen,
			Enum.Material.WoodPlanks,
			true
		)
		piece(
			repair,
			repairAt,
			"Repair Side Boards",
			CFrame.new(-3.73, 1.75, 1.32),
			Vector3.new(0.26, 3.24, 3.72),
			wood,
			Enum.Material.WoodPlanks,
			true
		)
		local repairRoof = CFrame.new(0, 6.73, 0) * CFrame.Angles(math.rad(5.1), 0, 0)
		piece(
			repair,
			repairAt,
			"Shelter Roof Repair",
			repairRoof,
			Vector3.new(8.83, 0.29, 7.98),
			iron,
			Enum.Material.CorrodedMetal,
			true
		)
		for _, x in { -3.08, -1.04, 1.04, 3.08 } do
			piece(
				repair,
				repairAt,
				"Repair Roof Rib",
				repairRoof * CFrame.new(x, 0.163, 0),
				Vector3.new(0.095, 0.041, 7.86),
				stone,
				Enum.Material.CorrodedMetal
			)
		end
		plaque(repair, repairAt, "REPAIRS", CFrame.new(0, 5.85, -3.5), 4.2, 6.99)

		-- A small tool hut outside the Boot Hill fence, with shallow eaves and side vents.
		local hut = model("Boot Hill Tool Hut", sheltersRoot)
		local hutAt = CFrame.new(-48, 0, 109)
		deck(hut, hutAt, 7.75, 7.47, 0.22)
		for _, x in { -3.55, 3.55 } do
			for _, z in { -3.39, 3.39 } do
				post(hut, hutAt, x, z, 0.22, 6.85)
			end
			piece(
				hut,
				hutAt,
				"Tool Hut Side Boards",
				CFrame.new(x, 1.99, 0.7),
				Vector3.new(0.27, 3.54, 5.16),
				weatheredRed,
				Enum.Material.WoodPlanks,
				true
			)
			piece(
				hut,
				hutAt,
				"Tool Hut Vent Header",
				CFrame.new(x, 5.92, 0.7),
				Vector3.new(0.27, 1.58, 5.16),
				wood,
				Enum.Material.WoodPlanks
			)
			piece(
				hut,
				hutAt,
				"Shelter Roof Hut",
				CFrame.new(x * 0.566, 7.21, 0) * CFrame.Angles(0, 0, math.rad(-x * 3.1)),
				Vector3.new(4.38, 0.29, 8.25),
				dark,
				Enum.Material.Slate,
				true
			)
		end
		piece(
			hut,
			hutAt,
			"Tool Hut Back",
			CFrame.new(0, 2.40, 3.42),
			Vector3.new(7.10, 4.36, 0.31),
			wood,
			Enum.Material.WoodPlanks,
			true
		)
		piece(
			hut,
			hutAt,
			"Tool Hut Roof Ridge",
			CFrame.new(0, 7.71, 0),
			Vector3.new(0.33, 0.18, 8.32),
			iron,
			Enum.Material.CorrodedMetal
		)
		plaque(hut, hutAt, "TOOLS", CFrame.new(0, 5.89, -3.59), 3.1, 7.42)
		moveBootLoot(-34, 106, hut, Vector3.new(-48, 1.54, 110.3))

		-- The layby faces the coach from a distance, outside its extraction and approach.
		local layby = model("Stagecoach Layby", sheltersRoot)
		local laybyAt = CFrame.new(32, 0, -61) * CFrame.Angles(0, math.pi, 0)
		deck(layby, laybyAt, 10.1, 7.26, 0.19)
		local ochreCanvas = Color3.fromRGB(146, 129, 87)
		for _, x in { -4.74, 4.74 } do
			for _, z in { -3.27, 3.27 } do
				post(layby, laybyAt, x, z, 0.19, if z < 0 then 7.45 else 6.6)
			end
			brace(layby, laybyAt, Vector3.new(x, 5.92, -3.27), Vector3.new(x * 0.7, 7.28, -3.27))
		end
		local awning = CFrame.new(0, 7.03, 0) * CFrame.Angles(math.rad(7.1), 0, 0)
		piece(
			layby,
			laybyAt,
			"Shelter Roof Layby",
			awning,
			Vector3.new(11.1, 0.22, 8.14),
			ochreCanvas,
			Enum.Material.Fabric,
			true
		)
		for _, x in { -4.8, -1.64, 1.64, 4.8 } do
			piece(
				layby,
				laybyAt,
				"Canvas Stitch",
				awning * CFrame.new(x, 0.132, 0),
				Vector3.new(0.14, 0.038, 8.0),
				pale,
				Enum.Material.Fabric
			)
		end
		piece(
			layby,
			laybyAt,
			"Layby Back Rail",
			CFrame.new(0, 2.3, 3.42),
			Vector3.new(9.42, 0.35, 0.34),
			wood,
			Enum.Material.WoodPlanks,
			true
		)
		piece(
			layby,
			laybyAt,
			"Layby Back Boarding",
			CFrame.new(0, 1.22, 3.42),
			Vector3.new(9.42, 1.83, 0.23),
			weatheredRed,
			Enum.Material.WoodPlanks,
			true
		)
		plaque(layby, laybyAt, "COACH STOP", CFrame.new(0, 6.12, -3.53), 5.1, 7.47)
		moveBootLoot(-8, 130, layby, Vector3.new(32, 1.52, -62.55))
	end

	shelters()

	-- OT-271: the outer ring between the original 480 x 360 town and the new 600 x 450 edge. Three
	-- points of interest joined to the road network (a claim road east off Main Street, a trail
	-- south off the South Track, a trail north off the Ore Road), telegraph poles, and a band of
	-- mesa shelves, dry scrub, cactus, broken fences and boulders. Stock primitives only, all
	-- opaque and textured: no lights, no Neon, no transparency. Built after the town, so nothing in
	-- it moves.
	do
		local ring = model("Outer Ring")
		local rust = Color3.fromRGB(122, 78, 52)
		local canvas = Color3.fromRGB(196, 182, 150)
		local scrub = { Color3.fromRGB(154, 123, 82), Color3.fromRGB(127, 137, 75), Color3.fromRGB(108, 112, 70) }
		local shelfTones = { Color3.fromRGB(176, 128, 92), Color3.fromRGB(158, 112, 82), Color3.fromRGB(190, 150, 110) }
		local ringSeed = 2711
		local function rnd(): number
			ringSeed = (ringSeed * 48271) % 2147483647
			return ringSeed / 2147483647
		end
		local function piece(
			parent: Instance,
			name: string,
			cf: CFrame,
			size: Vector3,
			color: Color3,
			material: Enum.Material,
			solid: boolean?,
			shape: Enum.PartType?
		): Part
			local p = box(parent, name, 0, 0, 0, size.X, size.Y, size.Z, color, solid == true)
			p.CFrame = cf
			p.Material = material
			p.Shape = shape or Enum.PartType.Block
			p.CanQuery = solid == true
			p.CanTouch = false
			p.CastShadow = solid == true and size.Y > 6
			return p
		end
		local UP = CFrame.Angles(0, 0, math.pi / 2) -- a cylinder's axis turned to vertical
		local function poi(name: string, x: number, z: number, halfX: number, halfZ: number): (Model, CFrame)
			local m = model(name, ring)
			m:SetAttribute("PointOfInterest", name)
			m:SetAttribute("Centre", Vector3.new(x, 0, z))
			m:SetAttribute("HalfExtents", Vector3.new(halfX, 0, halfZ))
			return m, CFrame.new(x, 0, z)
		end

		-- Roads: centre x and z, width (x) and depth (z).
		local trails = model("Ring Trails", ring)
		local roads: { Road } = {
			{ name = "Claim Road", x = 245, z = 0, w = 48, d = 14 }, -- Main Street's east end (x 221) out to the claim
			{ name = "Claim Spur", x = 268, z = 27, w = 12, d = 40 },
			{ name = "Wreck Trail", x = -80, z = -152, w = 12, d = 72 }, -- off the South Track (z -110)
			{ name = "Telegraph Trail", x = 86, z = 156, w = 12, d = 76 }, -- off the Ore Road's north end (z 118)
		}
		for _, r in roads do
			local strip = box(trails, r.name, r.x, 0, r.z, r.w, 0.055, r.d, track, false)
			strip:SetAttribute("RingRoad", true)
		end

		-- Pumpjack Claim (east): a rusted oil pump on a stone pad, its engine shed and a tank.
		local claim, c = poi("Pumpjack Claim", 268, 62, 15, 13)
		piece(claim, "Pump Pad", c * CFrame.new(0, 0.3, 0), Vector3.new(18, 0.6, 12), stone, Enum.Material.Slate, true)
		for _, side in { -1, 1 } do
			piece(
				claim,
				"Samson Post",
				c * CFrame.new(0, 4.9, side * 1.4) * CFrame.Angles(side * 0.16, 0, 0),
				Vector3.new(0.8, 9, 0.8),
				iron,
				Enum.Material.CorrodedMetal,
				true
			)
		end
		piece(
			claim,
			"Walking Beam",
			c * CFrame.new(0, 9.7, 0) * CFrame.Angles(0, 0, 0.12),
			Vector3.new(14, 1, 1),
			rust,
			Enum.Material.CorrodedMetal
		)
		piece(
			claim,
			"Horse Head",
			c * CFrame.new(7.4, 9.6, 0) * CFrame.Angles(0, math.pi / 2, 0),
			Vector3.new(1.4, 4, 2.2),
			rust,
			Enum.Material.CorrodedMetal,
			false,
			Enum.PartType.Wedge
		)
		piece(claim, "Polished Rod", c * CFrame.new(7.9, 4.6, 0), Vector3.new(0.25, 7, 0.25), iron, Enum.Material.Metal)
		piece(
			claim,
			"Wellhead",
			c * CFrame.new(7.9, 1.3, 0) * UP,
			Vector3.new(1.6, 1.4, 1.4),
			iron,
			Enum.Material.CorrodedMetal,
			true,
			Enum.PartType.Cylinder
		)
		piece(
			claim,
			"Pitman Arm",
			c * CFrame.new(-5.8, 5.9, 0) * CFrame.Angles(0, 0, 0.1),
			Vector3.new(0.4, 6.6, 0.4),
			iron,
			Enum.Material.CorrodedMetal
		)
		for _, side in { -1, 1 } do
			piece(
				claim,
				"Crank Wheel",
				c * CFrame.new(-5.5, 2.6, side * 1.3) * CFrame.Angles(0, math.pi / 2, 0),
				Vector3.new(0.5, 4, 4),
				rust,
				Enum.Material.CorrodedMetal,
				false,
				Enum.PartType.Cylinder
			)
		end
		piece(
			claim,
			"Counterweight",
			c * CFrame.new(-5.5, 2.6, 0),
			Vector3.new(2.4, 2.2, 2.6),
			iron,
			Enum.Material.CorrodedMetal,
			true
		)
		piece(claim, "Engine Shed", c * CFrame.new(-11.5, 2.5, 0), Vector3.new(5, 5, 6), dark, Enum.Material.Wood, true)
		piece(
			claim,
			"Shed Roof",
			c * CFrame.new(-11.5, 5.3, 0) * CFrame.Angles(0, 0, 0.1),
			Vector3.new(6, 0.4, 7),
			rust,
			Enum.Material.CorrodedMetal
		)
		piece(
			claim,
			"Oil Tank",
			c * CFrame.new(4, 3, 9.5) * UP,
			Vector3.new(6, 5, 5),
			iron,
			Enum.Material.CorrodedMetal,
			true,
			Enum.PartType.Cylinder
		)
		piece(
			claim,
			"Tank Band",
			c * CFrame.new(4, 4.6, 9.5) * UP,
			Vector3.new(0.6, 5.2, 5.2),
			rust,
			Enum.Material.CorrodedMetal,
			false,
			Enum.PartType.Cylinder
		)
		piece(claim, "Claim Post", c * CFrame.new(-8, 2, -9), Vector3.new(0.5, 4, 0.5), dark, Enum.Material.Wood, true)
		piece(
			claim,
			"Claim Board",
			c * CFrame.new(-8, 3.6, -9.2),
			Vector3.new(3.2, 1.6, 0.25),
			wood,
			Enum.Material.WoodPlanks
		)

		-- Wagon Wreck Camp (south): two broken wagons, a cold fire ring, crates and a barrel.
		local wreck, w = poi("Wagon Wreck Camp", -80, -198, 15, 13)
		local wreckBed = w * CFrame.new(-7, 0, 2) * CFrame.Angles(0, 0.35, 0)
		piece(
			wreck,
			"Wagon Bed",
			wreckBed * CFrame.new(0, 1.6, 0) * CFrame.Angles(0.12, 0, 0),
			Vector3.new(5, 0.6, 10),
			wood,
			Enum.Material.WoodPlanks,
			true
		)
		for _, side in { -1, 1 } do
			piece(
				wreck,
				"Wagon Rail",
				wreckBed * CFrame.new(side * 2.4, 2.3, 0) * CFrame.Angles(0.12, 0, 0),
				Vector3.new(0.3, 1.2, 10),
				dark,
				Enum.Material.Wood
			)
			piece(
				wreck,
				"Wagon Wheel",
				wreckBed * CFrame.new(side * 2.8, 1.8, 3),
				Vector3.new(0.4, 3.6, 3.6),
				dark,
				Enum.Material.Wood,
				false,
				Enum.PartType.Cylinder
			)
		end
		piece(
			wreck,
			"Torn Canvas",
			wreckBed * CFrame.new(0, 2.95, 0.5) * CFrame.Angles(0.12, 0, 0),
			Vector3.new(5.4, 0.2, 6),
			canvas,
			Enum.Material.Fabric
		)
		piece(
			wreck,
			"Fallen Wheel",
			wreckBed * CFrame.new(3.5, 0.25, -5) * UP,
			Vector3.new(0.4, 3.6, 3.6),
			dark,
			Enum.Material.Wood,
			false,
			Enum.PartType.Cylinder
		)
		local over = w * CFrame.new(8, 0, 3) * CFrame.Angles(0, -0.5, 0)
		piece(
			wreck,
			"Overturned Bed",
			over * CFrame.new(0, 2.6, 0) * CFrame.Angles(0, 0, 1.45),
			Vector3.new(5, 0.6, 9),
			clay,
			Enum.Material.WoodPlanks,
			true
		)
		for _, z in { -3, 3 } do
			piece(
				wreck,
				"Wagon Wheel",
				over * CFrame.new(-1.2, 1.7, z),
				Vector3.new(0.4, 3.4, 3.4),
				dark,
				Enum.Material.Wood,
				false,
				Enum.PartType.Cylinder
			)
		end
		for i = 0, 5 do
			local a = i * math.pi / 3
			piece(
				wreck,
				"Fire Ring Stone",
				w * CFrame.new(1 + math.cos(a) * 1.8, 0.3, -6 + math.sin(a) * 1.8),
				Vector3.new(0.9, 0.9, 0.9),
				stone,
				Enum.Material.Slate,
				false,
				Enum.PartType.Ball
			)
		end
		for _, yaw in { 0.4, -0.5 } do
			piece(
				wreck,
				"Charred Log",
				w * CFrame.new(1, 0.3, -6) * CFrame.Angles(0, yaw, 0),
				Vector3.new(2.6, 0.45, 0.45),
				Color3.fromRGB(40, 34, 30),
				Enum.Material.Wood,
				false,
				Enum.PartType.Cylinder
			)
		end
		for i, at in { { -3, -10 }, { -1, -11.5 } } do
			piece(
				wreck,
				"Supply Crate",
				w * CFrame.new(at[1], 0.9, at[2]) * CFrame.Angles(0, i * 0.3, 0),
				Vector3.new(1.8, 1.8, 1.8),
				wood,
				Enum.Material.WoodPlanks,
				true
			)
		end
		piece(
			wreck,
			"Water Barrel",
			w * CFrame.new(-6, 1.3, -9) * UP,
			Vector3.new(2.6, 2, 2),
			wood,
			Enum.Material.WoodPlanks,
			true,
			Enum.PartType.Cylinder
		)

		-- Telegraph Relay (north): a plank relay shack where the telegraph line meets the trail.
		local relay, r = poi("Telegraph Relay", 86, 204, 12, 8)
		piece(
			relay,
			"Relay Shack",
			r * CFrame.new(0, 3.5, 0),
			Vector3.new(10, 7, 7),
			pale,
			Enum.Material.WoodPlanks,
			true
		)
		piece(
			relay,
			"Shack Roof",
			r * CFrame.new(0, 7.3, 0) * CFrame.Angles(0.12, 0, 0),
			Vector3.new(11, 0.5, 8.2),
			dark,
			Enum.Material.Wood
		)
		piece(
			relay,
			"Shack Door",
			r * CFrame.new(-2.5, 2.9, -3.6),
			Vector3.new(2.6, 5.6, 0.25),
			dark,
			Enum.Material.Wood
		)
		piece(
			relay,
			"Shuttered Window",
			r * CFrame.new(2.5, 4.2, -3.6),
			Vector3.new(2.6, 1.8, 0.25),
			blue,
			Enum.Material.WoodPlanks
		)
		piece(
			relay,
			"Battery Box",
			r * CFrame.new(6.2, 1, -1.5),
			Vector3.new(1.6, 2, 2.4),
			iron,
			Enum.Material.CorrodedMetal,
			true
		)
		piece(
			relay,
			"Wire Spool",
			r * CFrame.new(-6.2, 0.9, -1.5),
			Vector3.new(1.2, 1.8, 1.8),
			wood,
			Enum.Material.WoodPlanks,
			false,
			Enum.PartType.Cylinder
		)
		piece(
			relay,
			"Door Step",
			r * CFrame.new(-2.5, 0.25, -4.4),
			Vector3.new(3.2, 0.5, 1.4),
			stone,
			Enum.Material.Slate
		)
		piece(
			relay,
			"Stove Pipe",
			r * CFrame.new(3.2, 8.4, 1.5) * UP,
			Vector3.new(2.6, 0.7, 0.7),
			iron,
			Enum.Material.CorrodedMetal,
			false,
			Enum.PartType.Cylinder
		)
		piece(
			relay,
			"Rain Barrel",
			r * CFrame.new(-5.9, 1.2, 2) * UP,
			Vector3.new(2.4, 1.8, 1.8),
			wood,
			Enum.Material.WoodPlanks,
			true,
			Enum.PartType.Cylinder
		)
		piece(
			relay,
			"Porch Bench",
			r * CFrame.new(2.5, 1.3, -4.6),
			Vector3.new(4, 0.3, 1.1),
			wood,
			Enum.Material.WoodPlanks
		)
		for _, x in { 0.9, 4.1 } do
			piece(
				relay,
				"Bench Leg",
				r * CFrame.new(x, 0.6, -4.6),
				Vector3.new(0.3, 1.2, 0.9),
				dark,
				Enum.Material.Wood
			)
		end

		-- Telegraph poles: up the trail's east verge, then along the north band, with one wire
		-- per span (high overhead, no collision).
		local poles = model("Telegraph Line", ring)
		local polePoints =
			{ { 95, 126 }, { 95, 150 }, { 95, 174 }, { 98, 196 }, { 122, 198 }, { 148, 198 }, { 66, 196 }, { 42, 198 } }
		local tops: { Vector3 } = {}
		for i, p in polePoints do
			local lean = CFrame.new(p[1], 0, p[2]) * CFrame.Angles((i % 3 - 1) * 0.03, 0, (i % 2) * 0.03)
			piece(
				poles,
				"Telegraph Pole",
				lean * CFrame.new(0, 6, 0),
				Vector3.new(0.6, 12, 0.6),
				dark,
				Enum.Material.Wood,
				true
			)
			piece(
				poles,
				"Pole Crossarm",
				lean * CFrame.new(0, 11.2, 0),
				Vector3.new(3.6, 0.3, 0.3),
				dark,
				Enum.Material.Wood
			)
			for _, side in { -1, 1 } do
				piece(
					poles,
					"Insulator",
					lean * CFrame.new(side * 1.5, 11.55, 0),
					Vector3.new(0.3, 0.4, 0.3),
					blue,
					Enum.Material.Glass
				)
			end
			tops[i] = (lean * CFrame.new(0, 11.4, 0)).Position
		end
		for _, pair in { { 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 5 }, { 5, 6 }, { 4, 7 }, { 7, 8 } } do
			local a, b = tops[pair[1]], tops[pair[2]]
			piece(
				poles,
				"Telegraph Wire",
				CFrame.lookAt((a + b) / 2, b),
				Vector3.new(0.08, 0.08, (b - a).Magnitude),
				dark,
				Enum.Material.Metal
			)
		end

		-- The band: dressing on a jittered grid, clear of the town, the roads, the points of
		-- interest, the poles, the edge bluffs and every marker.
		local markers = {}
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") and #d:GetTags() > 0 then
				table.insert(markers, d.CFrame.Position)
			end
		end
		local function free(x: number, z: number, rad: number): boolean
			if math.abs(x) - rad < coreHx + 6 and math.abs(z) - rad < coreHz + 6 then
				return false
			end
			if math.abs(x) + rad > hx - 14 or math.abs(z) + rad > hz - 13 then
				return false
			end
			for _, m in ring:GetChildren() do
				local centre, half = m:GetAttribute("Centre"), m:GetAttribute("HalfExtents")
				if
					typeof(centre) == "Vector3"
					and typeof(half) == "Vector3"
					and math.abs(x - centre.X) < half.X + rad
					and math.abs(z - centre.Z) < half.Z + rad
				then
					return false
				end
			end
			for _, rd in roads do
				if math.abs(x - rd.x) < rd.w / 2 + rad + 2 and math.abs(z - rd.z) < rd.d / 2 + rad + 2 then
					return false
				end
			end
			for _, p in polePoints do
				if (x - p[1]) ^ 2 + (z - p[2]) ^ 2 < (rad + 2) ^ 2 then
					return false
				end
			end
			for _, at in markers do
				if (x - at.X) ^ 2 + (z - at.Z) ^ 2 < (rad + 6) ^ 2 then
					return false
				end
			end
			return true
		end
		local band = model("Ring Dressing", ring)
		for gx = -286, 286, 17 do
			for gz = -214, 214, 17 do
				local x, z = gx + (rnd() - 0.5) * 9, gz + (rnd() - 0.5) * 9
				local variant, yaw, k = rnd(), rnd() * 2 * math.pi, 0.8 + rnd() * 0.5
				local tone = math.floor(rnd() * 3) + 1
				local base = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
				if variant < 0.22 and free(x, z, 7 * k) then
					-- A stepped mesa shelf: three stacked sandstone slabs.
					local wd, dp, y = 12 * k, 8 * k, 0
					for i = 0, 2 do
						local hgt = (3.2 - i * 0.6) * k
						piece(
							band,
							"Mesa Shelf",
							base * CFrame.new(i * 0.8, y + hgt / 2, -i * 0.5),
							Vector3.new(wd - i * 3.2, hgt, dp - i * 2),
							shelfTones[(tone + i - 1) % 3 + 1],
							Enum.Material.Sandstone,
							true
						)
						y += hgt
					end
				elseif variant < 0.5 and free(x, z, 2.5) then
					for i = 0, 1 do
						piece(
							band,
							"Dry Scrub",
							base * CFrame.new(i * 1.4 - 0.7, 0.45, i * 0.6),
							Vector3.new(1.6, 1.3, 1.6) * k,
							scrub[(tone + i - 1) % 3 + 1],
							Enum.Material.Grass,
							false,
							Enum.PartType.Ball
						)
					end
				elseif variant < 0.64 and free(x, z, 2.5) then
					local hgt = 5 * k
					piece(
						band,
						"Ring Cactus",
						base * CFrame.new(0, hgt / 2, 0),
						Vector3.new(0.9, hgt, 0.9),
						scrub[2],
						Enum.Material.Grass,
						true
					)
					piece(
						band,
						"Ring Cactus Arm",
						base * CFrame.new(0.9, hgt * 0.62, 0),
						Vector3.new(0.6, 1.8 * k, 0.6),
						scrub[2],
						Enum.Material.Grass
					)
				elseif variant < 0.8 and free(x, z, 4) then
					-- A broken fence: two posts and a sagging rail.
					for side = -1, 1, 2 do
						piece(
							band,
							"Broken Fence Post",
							base * CFrame.new(side * 3, 1.5, 0),
							Vector3.new(0.45, 3, 0.45),
							dark,
							Enum.Material.Wood,
							true
						)
					end
					piece(
						band,
						"Broken Fence Rail",
						base * CFrame.new(0, 1.9, 0) * CFrame.Angles(0, 0, 0.14),
						Vector3.new(6.4, 0.3, 0.32),
						wood,
						Enum.Material.WoodPlanks
					)
				elseif variant < 0.95 and free(x, z, 3) then
					piece(
						band,
						"Ring Boulder",
						base * CFrame.new(0, 0.9, 0),
						Vector3.new(3.6, 3.6, 3.6) * k,
						stone,
						Enum.Material.Slate,
						true,
						Enum.PartType.Ball
					)
				end
			end
		end
	end

	-- OT-140 capture markers (server only): Attachments on the ground part, after the scenery pass
	-- so its reserved footprints are unchanged and no part is added. The water tower and Main
	-- Street, and the quest item below Boot Hill.
	local ground = terrain:FindFirstChild("Ground") :: any
	local function questMarker(tag: string, x: number, y: number, z: number, attrs: { [string]: any }?)
		local a = Instance.new("Attachment")
		a.Name = tag
		a.Position = ground.CFrame:PointToObjectSpace(Vector3.new(x, y, z))
		a:AddTag(tag)
		if attrs then
			for k, v in attrs do
				a:SetAttribute(k, v)
			end
		end
		a.Parent = ground
	end
	questMarker("EX_QuestZone", -151, 1, 82, { ZoneId = "water_tower", Radius = 10 })
	questMarker("EX_QuestZone", 60, 1, 10, { ZoneId = "main_street", Radius = 10 })
	questMarker("EX_QuestItem", -10, 1.5, 90)

	-- OT-144: Rust Junction, the post-apocalyptic region beside Dust Creek. The region builder
	-- is src/map/regions/rust_junction.luau, build(parent, origin, ctx). The offline tools and
	-- tests load this file on its own with no require, so its source is included here unchanged
	-- (the same approach as the Sundered Realm regions) and called at the manifest origin.
	-- Rust Junction: the post-apocalyptic region 1 of the Rust Lands place (dust_creek).
	-- A collapsed highway interchange, a gas station and mart, a scrapyard, a stalled
	-- convoy, a bunker hatch, a dry ditch and scavenger camps. Barrels hold fuel only.
	-- Everything is placed relative to `origin`; no absolute world coordinates are used,
	-- so the region can be moved by changing its manifest origin.
	-- Primitives only, with the existing `dusk` lighting from the manifest until a
	-- dedicated ashen-haze preset exists. Sounds are by name from Sounds.luau only;
	-- this builder creates no sound instances.

	local STONE = Color3.fromRGB(128, 117, 101)
	local CONCRETE = Color3.fromRGB(148, 142, 132)
	local BLEACHED = Color3.fromRGB(188, 171, 134)
	local RUST = Color3.fromRGB(150, 82, 52)
	local IRON = Color3.fromRGB(79, 85, 86)
	local DARK = Color3.fromRGB(66, 53, 46)
	local WOOD = Color3.fromRGB(115, 82, 57)
	local TARP = Color3.fromRGB(96, 108, 82)
	local SAND = Color3.fromRGB(164, 133, 96)
	local EMBER = Color3.fromRGB(255, 150, 70)
	local PALE = Color3.fromRGB(205, 196, 168)

	local function buildRustJunction(parent: Instance, origin: Vector3, _ctx: any)
		local regions: Instance = parent
		if parent.Name ~= "Regions" then
			local found = parent:FindFirstChild("Regions")
			if found then
				regions = found
			else
				local folder = Instance.new("Folder")
				folder.Name = "Regions"
				folder.Parent = parent
				regions = folder
			end
		end
		local region = Instance.new("Folder")
		region.Name = "rust_junction"
		region.Parent = regions
		local markers = Instance.new("Folder")
		markers.Name = "Markers"
		markers.Parent = region

		local function at(x: number, y: number, z: number): CFrame
			return CFrame.new(origin + Vector3.new(x, y, z))
		end

		local function block(
			host: Instance,
			name: string,
			size: Vector3,
			cf: CFrame,
			color: Color3,
			material: Enum.Material,
			collide: boolean?
		): Part
			local p = Instance.new("Part")
			p.Name = name
			p.Size = size
			p.CFrame = cf
			p.Color = color
			p.Material = material
			p.Anchored = true
			p.CanCollide = collide ~= false
			p.TopSurface = Enum.SurfaceType.Smooth
			p.BottomSurface = Enum.SurfaceType.Smooth
			p.Parent = host
			return p
		end

		local function decal(
			host: Instance,
			name: string,
			size: Vector3,
			cf: CFrame,
			color: Color3,
			material: Enum.Material
		)
			local p = block(host, name, size, cf, color, material, false)
			p.CanQuery = false
			p.CanTouch = false
			return p
		end

		local function marker(
			tag: string,
			x: number,
			y: number,
			z: number,
			size: Vector3,
			attrs: { [string]: any }?
		): Part
			local p = Instance.new("Part")
			p.Name = tag
			p.Size = size
			p.CFrame = at(x, y, z)
			p.Anchored = true
			p.CanCollide = false
			p.Transparency = 1
			p:AddTag(tag)
			if attrs then
				for k, v in attrs do
					p:SetAttribute(k, v)
				end
			end
			p.Parent = markers
			return p
		end

		local function lightOn(part: BasePart, lightRange: number)
			local l = Instance.new("PointLight")
			l.Color = EMBER
			l.Range = lightRange
			l.Brightness = 1
			l.Shadows = false
			l.Parent = part
		end

		-- A straight rjWall along X or Z with floor-to-lintel door gaps at least 4 studs wide.
		local function rjWall(
			host: Instance,
			axis: string,
			fixed: number,
			a: number,
			b: number,
			h: number,
			gaps: { { number } },
			color: Color3
		)
			table.sort(gaps, function(g1: { number }, g2: { number }): boolean
				return g1[1] < g2[1]
			end)
			local function piece(lo: number, hi: number, y0: number, y1: number)
				if hi - lo < 0.05 or y1 - y0 < 0.05 then
					return
				end
				local mid, len = (lo + hi) / 2, hi - lo
				if axis == "x" then
					block(
						host,
						"Wall",
						Vector3.new(len, y1 - y0, 0.6),
						at(mid, (y0 + y1) / 2, fixed),
						color,
						Enum.Material.Concrete
					)
				else
					block(
						host,
						"Wall",
						Vector3.new(0.6, y1 - y0, len),
						at(fixed, (y0 + y1) / 2, mid),
						color,
						Enum.Material.Concrete
					)
				end
			end
			local cursor = a
			for _, g in gaps do
				piece(cursor, g[1], 0, h)
				piece(g[1], g[2], 7, h)
				cursor = g[2]
			end
			piece(cursor, b, 0, h)
		end

		-- Walled building: footprint centred at (cx, cz); doors are { side, centreOffset, width }.
		local function hall(
			name: string,
			cx: number,
			cz: number,
			w: number,
			d: number,
			h: number,
			doors: { { string | number } },
			color: Color3
		): Folder
			local f = Instance.new("Folder")
			f.Name = name
			f.Parent = region
			local x0, x1, z0, z1 = cx - w / 2, cx + w / 2, cz - d / 2, cz + d / 2
			local function gapsFor(side: string, centre: number): { { number } }
				local out: { { number } } = {}
				for _, door in doors do
					if door[1] == side then
						local c = centre + (door[2] :: number)
						local width = door[3] :: number
						table.insert(out, { c - width / 2, c + width / 2 })
					end
				end
				return out
			end
			rjWall(f, "x", z0, x0, x1, h, gapsFor("n", cx), color)
			rjWall(f, "x", z1, x0, x1, h, gapsFor("s", cx), color)
			rjWall(f, "z", x0, z0, z1, h, gapsFor("w", cz), color)
			rjWall(f, "z", x1, z0, z1, h, gapsFor("e", cz), color)
			block(f, "Floor", Vector3.new(w, 0.3, d), at(cx, 0.15, cz), CONCRETE, Enum.Material.Concrete)
			block(f, "Roof", Vector3.new(w + 2, 0.5, d + 2), at(cx, h + 0.25, cz), IRON, Enum.Material.CorrodedMetal)
			return f
		end

		local function rjCrate(host: Instance, x: number, z: number, s: number, yBase: number?)
			local y = yBase or 0
			block(host, "Crate", Vector3.new(s, s, s), at(x, y + s / 2, z), WOOD, Enum.Material.WoodPlanks)
		end

		local function fuelBarrel(host: Instance, x: number, z: number, withFire: boolean?)
			local b =
				block(host, "Fuel Barrel", Vector3.new(1.6, 2.6, 1.6), at(x, 1.3, z), RUST, Enum.Material.CorrodedMetal)
			b.Shape = Enum.PartType.Cylinder
			if withFire then
				local e = block(
					host,
					"Barrel Fire",
					Vector3.new(1.1, 0.4, 1.1),
					at(x, 2.8, z),
					EMBER,
					Enum.Material.Neon,
					false
				)
				e.CanQuery = false
				lightOn(e, 12)
			end
		end

		local function vehicle(host: Instance, x: number, z: number, yaw: number, color: Color3)
			local base = at(x, 0, z) * CFrame.Angles(0, yaw, 0)
			block(
				host,
				"Vehicle Body",
				Vector3.new(4.2, 1.8, 9),
				base * CFrame.new(0, 1.7, 0),
				color,
				Enum.Material.CorrodedMetal
			)
			block(
				host,
				"Vehicle Cab",
				Vector3.new(3.8, 1.7, 3),
				base * CFrame.new(0, 3.4, -1),
				color,
				Enum.Material.CorrodedMetal
			)
			block(
				host,
				"Vehicle Bed",
				Vector3.new(3.9, 0.9, 3.4),
				base * CFrame.new(0, 3, 2.8),
				DARK,
				Enum.Material.Metal
			)
			for _, dx in { -2, 2 } do
				for _, dz in { -3, 3 } do
					local rjWheel = block(
						host,
						"Wheel",
						Vector3.new(0.7, 1.7, 1.7),
						base * CFrame.new(dx, 0.85, dz),
						DARK,
						Enum.Material.Metal
					)
					rjWheel.Shape = Enum.PartType.Cylinder
				end
			end
		end

		-- Ground and roads -----------------------------------------------------------------
		block(region, "Ground", Vector3.new(440, 2, 360), at(0, -1, 0), SAND, Enum.Material.Sand)
		decal(region, "Highway", Vector3.new(440, 0.15, 16), at(0, 0.08, -40), CONCRETE, Enum.Material.Concrete)
		decal(region, "Cross Road", Vector3.new(16, 0.15, 360), at(-40, 0.08, 0), CONCRETE, Enum.Material.Concrete)
		decal(region, "South Road", Vector3.new(440, 0.15, 14), at(0, 0.08, 122), CONCRETE, Enum.Material.Concrete)
		decal(
			region,
			"Dry Ditch",
			Vector3.new(190, 0.12, 9),
			at(-70, 0.06, -120) * CFrame.Angles(0, 0.35, 0),
			STONE,
			Enum.Material.Ground
		)
		for _, side in { -1, 1 } do
			for i = 0, 9 do
				local x = -155 + i * 19
				block(
					region,
					"Ditch Berm",
					Vector3.new(7, 1.1, 2.2),
					at(x, 0.55, -120 + side * 8) * CFrame.Angles(0, 0.35, 0),
					STONE,
					Enum.Material.Rock
				)
			end
		end

		-- Collapsed interchange: pillars, two deck spans and a fallen span on the ground ----
		local interchange = Instance.new("Folder")
		interchange.Name = "Interchange"
		interchange.Parent = region
		for _, px in { -95, -55, 55, 95 } do
			for _, pz in { -46, -34 } do
				block(interchange, "Pillar", Vector3.new(3, 9, 3), at(px, 4.5, pz), CONCRETE, Enum.Material.Concrete)
			end
		end
		block(interchange, "Deck", Vector3.new(90, 1.2, 18), at(-75, 9.6, -40), CONCRETE, Enum.Material.Concrete)
		block(interchange, "Deck", Vector3.new(90, 1.2, 18), at(75, 9.6, -40), CONCRETE, Enum.Material.Concrete)
		block(
			interchange,
			"Fallen Deck",
			Vector3.new(46, 1.2, 16),
			at(0, 0.8, -78) * CFrame.Angles(0, 0.25, 0.06),
			CONCRETE,
			Enum.Material.Concrete
		)
		for i = 0, 5 do
			block(
				interchange,
				"Gantry Post",
				Vector3.new(1, 11, 1),
				at(-120 + i * 48, 5.5, -58),
				IRON,
				Enum.Material.CorrodedMetal
			)
		end
		block(interchange, "Gantry Beam", Vector3.new(250, 1, 1), at(0, 11, -58), IRON, Enum.Material.CorrodedMetal)

		-- Gas station and mart ---------------------------------------------------------------
		local mart =
			hall("Gas Station Mart", -130, 60, 42, 26, 9, { { "s", 0, 6 }, { "e", 0, 6 }, { "n", -8, 5 } }, BLEACHED)
		block(mart, "Counter", Vector3.new(12, 2.6, 2.4), at(-138, 1.6, 68), WOOD, Enum.Material.WoodPlanks)
		block(mart, "Shelf", Vector3.new(14, 4, 1.6), at(-142, 2.3, 52), WOOD, Enum.Material.WoodPlanks)
		block(mart, "Shelf", Vector3.new(10, 4, 1.6), at(-122, 2.3, 52), WOOD, Enum.Material.WoodPlanks)
		block(mart, "Cooler", Vector3.new(7, 5, 2), at(-114, 2.8, 66), IRON, Enum.Material.Metal)
		local martLamp =
			block(mart, "Mart Lamp", Vector3.new(1, 1, 1), at(-130, 6.5, 60), EMBER, Enum.Material.Neon, false)
		lightOn(martLamp, 14)
		for _, px in { -148, -112 } do
			block(region, "Canopy Post", Vector3.new(1.2, 8, 1.2), at(px, 4, 88), IRON, Enum.Material.CorrodedMetal)
		end
		block(region, "Canopy", Vector3.new(44, 0.6, 16), at(-130, 8.3, 88), RUST, Enum.Material.CorrodedMetal)
		for _, px in { -140, -120 } do
			block(region, "Fuel Pump", Vector3.new(2, 3.6, 1.6), at(px, 1.8, 88), RUST, Enum.Material.CorrodedMetal)
			fuelBarrel(region, px + 4, 94)
		end
		fuelBarrel(region, -104, 52)
		fuelBarrel(region, -156, 52)

		-- Scrapyard ---------------------------------------------------------------------------
		local scrap = Instance.new("Folder")
		scrap.Name = "Scrapyard"
		scrap.Parent = region
		for _, railZ in { -92, -28 } do
			block(
				scrap,
				"Fence Rail",
				Vector3.new(124, 0.5, 0.5),
				at(128, 2.2, railZ),
				IRON,
				Enum.Material.CorrodedMetal,
				false
			)
			block(
				scrap,
				"Fence Rail",
				Vector3.new(124, 0.5, 0.5),
				at(128, 1, railZ),
				IRON,
				Enum.Material.CorrodedMetal,
				false
			)
		end
		for i = 0, 8 do
			block(
				scrap,
				"Fence Post",
				Vector3.new(0.7, 3.4, 0.7),
				at(70 + i * 14.5, 1.7, -92),
				DARK,
				Enum.Material.Metal
			)
			block(
				scrap,
				"Fence Post",
				Vector3.new(0.7, 3.4, 0.7),
				at(70 + i * 14.5, 1.7, -28),
				DARK,
				Enum.Material.Metal
			)
		end
		vehicle(scrap, 92, -62, 0.4, RUST)
		vehicle(scrap, 132, -76, -0.3, IRON)
		vehicle(scrap, 158, -50, 1.2, BLEACHED)
		for i = 0, 7 do
			rjCrate(scrap, 82 + (i % 4) * 22, -84 + math.floor(i / 4) * 34, 3)
		end
		rjCrate(scrap, 104, -58, 3, 3)
		rjCrate(scrap, 150, -70, 3, 3)
		block(scrap, "Scrap Pile", Vector3.new(14, 3, 8), at(118, 1.5, -62), IRON, Enum.Material.CorrodedMetal)
		block(scrap, "Scrap Pile", Vector3.new(9, 2, 6), at(118, 4, -62), RUST, Enum.Material.CorrodedMetal)

		-- Stalled convoy on the south road ------------------------------------------------------
		local convoy = Instance.new("Folder")
		convoy.Name = "Convoy"
		convoy.Parent = region
		vehicle(convoy, -84, 122, math.pi / 2, RUST)
		vehicle(convoy, -28, 118, math.pi / 2 + 0.12, IRON)
		vehicle(convoy, 34, 124, math.pi / 2 - 0.1, BLEACHED)
		vehicle(convoy, 92, 120, math.pi / 2, WOOD)
		for i = 0, 5 do
			rjCrate(convoy, -66 + i * 26, 136, 2.6)
		end

		-- Bunker hatch ---------------------------------------------------------------------------
		local bunker = hall("Bunker", 84, -142, 26, 18, 7, { { "s", 0, 5 } }, STONE)
		block(bunker, "Hatch", Vector3.new(7, 0.7, 7), at(76, 7.6, -148), IRON, Enum.Material.DiamondPlate, false)
		block(bunker, "Vent", Vector3.new(1.4, 4, 1.4), at(94, 9, -136), IRON, Enum.Material.CorrodedMetal)
		block(bunker, "Bunk Shelf", Vector3.new(10, 3.4, 1.6), at(76, 2, -148), WOOD, Enum.Material.WoodPlanks)
		local bunkLamp =
			block(bunker, "Bunker Lamp", Vector3.new(1, 1, 1), at(84, 5.4, -142), EMBER, Enum.Material.Neon, false)
		lightOn(bunkLamp, 12)

		-- Scavenger camps: tarps on posts and fuel-barrel fires -----------------------------------
		local function camp(cx: number, cz: number)
			local f = Instance.new("Folder")
			f.Name = "Scavenger Camp"
			f.Parent = region
			for _, dx in { -6, 6 } do
				for _, dz in { -5, 5 } do
					block(f, "Tarp Post", Vector3.new(0.7, 6, 0.7), at(cx + dx, 3, cz + dz), WOOD, Enum.Material.Wood)
				end
			end
			block(f, "Tarp", Vector3.new(15, 0.4, 13), at(cx, 6.4, cz), TARP, Enum.Material.Fabric)
			fuelBarrel(f, cx + 3, cz + 2, true)
			fuelBarrel(f, cx - 4, cz - 3)
			rjCrate(f, cx - 7, cz + 6, 2.6)
			rjCrate(f, cx + 8, cz - 6, 2.6)
			block(f, "Bedroll", Vector3.new(2.4, 0.4, 5.5), at(cx - 2, 0.5, cz + 5), TARP, Enum.Material.Fabric, false)
		end
		camp(-62, 148)
		camp(162, 62)

		-- Scattered dressing kept clear of the marker lists below ---------------------------------
		for i = 0, 23 do
			local x = -200 + (i * 37) % 400
			local z = -170 + (i * 53) % 330
			if math.abs(x) < 205 and math.abs(z) < 165 then
				block(
					region,
					"Rubble",
					Vector3.new(3.2, 1.4, 2.4),
					at(x, 0.7, z) * CFrame.Angles(0, i * 0.7, 0),
					STONE,
					Enum.Material.Rock
				)
			end
		end

		-- Rift floor marks (opaque, non-colliding) --------------------------------------------------
		for _, r in
			{
				{ x = -170, z = -130 },
				{ x = 170, z = 130 },
				{ x = 0, z = 152 },
			}
		do
			decal(
				region,
				"Rift Floor Mark",
				Vector3.new(11, 0.12, 11),
				at(r.x, 0.06, r.z),
				PALE,
				Enum.Material.Concrete
			)
		end

		-- Markers ------------------------------------------------------------------------------------
		for _, r in
			{
				{ id = "rust_junction_interchange", name = "Interchange Ramp", x = -170, z = -130 },
				{ id = "rust_junction_scrapyard", name = "Scrapyard Gate", x = 170, z = 130 },
				{ id = "rust_junction_convoy", name = "Convoy Halt", x = 0, z = 152 },
			}
		do
			local zone =
				marker("EX_RiftPoint", r.x, 5, r.z, Vector3.new(18, 10, 18), { RiftId = r.id, RiftName = r.name })
			zone.Transparency = 1
		end

		local rjExtract = marker(
			"EX_Extract",
			-192,
			2,
			20,
			Vector3.new(16, 4, 16),
			{ ExtractName = "West Trail", ExtractSeconds = 10 }
		)
		rjExtract.Transparency = 0.7
		rjExtract.Color = Color3.fromRGB(89, 166, 123)
		marker("EX_RegionEntry", -208, 1, 0, Vector3.new(4, 1, 4), { Region = "rust_junction" })

		-- The Warden's stand-in home until the Warden archetype exists (Framework requests).
		marker("EX_KillerSpawn", 0, 1, -10, Vector3.new(4, 1, 4), { Killer = "trapper", TerritoryRadius = 130 })
		for _, p in { { -80, -10 }, { 82, -30 }, { -30, 84 }, { 48, 36 } } do
			marker("EX_PatrolPoint", p[1], 1, p[2], Vector3.new(2, 1, 2))
		end
		for _, m in
			{
				{ x = -142, z = -52, mob = "prospector_husk" },
				{ x = -58, z = -146, mob = "dust_coyote" },
				{ x = 142, z = -118, mob = "prospector_husk" },
				{ x = 188, z = 18, mob = "dust_coyote" },
				{ x = 62, z = 64, mob = "prospector_husk" },
				{ x = -104, z = 92, mob = "prospector_husk" },
				{ x = 118, z = 96, mob = "prospector_husk" },
				{ x = -176, z = 36, mob = "dust_coyote" },
				{ x = 63, z = -89, mob = "prospector_husk" },
				{ x = -47, z = 125, mob = "prospector_husk" },
			}
		do
			local attrs: { [string]: any } = { Mob = m.mob, Radius = if m.mob == "dust_coyote" then 35 else 12 }
			if m.mob == "dust_coyote" then
				attrs.PackSize = 2
			end
			marker("EX_MobSpawn", m.x, 1, m.z, Vector3.new(2, 1, 2), attrs)
		end

		local lootSpots: { { x: number, z: number, t: string } } = {
			-- gas station and mart
			{ x = -142, z = 66, t = "postapoc_room" },
			{ x = -136, z = 54, t = "postapoc_room" },
			{ x = -124, z = 54, t = "postapoc_cache" },
			{ x = -116, z = 68, t = "postapoc_room" },
			{ x = -142, z = 86, t = "postapoc_room" },
			{ x = -118, z = 86, t = "postapoc_cache" },
			-- scrapyard
			{ x = 84, z = -82, t = "postapoc_room" },
			{ x = 106, z = -82, t = "postapoc_cache" },
			{ x = 128, z = -82, t = "postapoc_room" },
			{ x = 150, z = -82, t = "postapoc_room" },
			{ x = 84, z = -48, t = "postapoc_cache" },
			{ x = 106, z = -48, t = "postapoc_room" },
			{ x = 128, z = -48, t = "postapoc_room" },
			{ x = 150, z = -48, t = "postapoc_cache" },
			-- convoy
			{ x = -66, z = 134, t = "postapoc_room" },
			{ x = -40, z = 134, t = "postapoc_room" },
			{ x = -14, z = 134, t = "postapoc_cache" },
			{ x = 12, z = 134, t = "postapoc_room" },
			{ x = 38, z = 134, t = "postapoc_room" },
			{ x = 64, z = 134, t = "postapoc_cache" },
			-- bunker
			{ x = 76, z = -146, t = "postapoc_cache" },
			{ x = 84, z = -138, t = "postapoc_room" },
			{ x = 92, z = -146, t = "postapoc_room" },
			{ x = 78, z = -136, t = "postapoc_cache" },
			-- interchange
			{ x = -78, z = -34, t = "postapoc_room" },
			{ x = -62, z = -48, t = "postapoc_cache" },
			{ x = 68, z = -34, t = "postapoc_room" },
			{ x = 84, z = -48, t = "postapoc_room" },
			-- camps
			{ x = -68, z = 142, t = "postapoc_room" },
			{ x = -54, z = 154, t = "postapoc_cache" },
			{ x = 156, z = 56, t = "postapoc_room" },
			{ x = 170, z = 68, t = "postapoc_cache" },
			-- dry ditch and highway verges
			{ x = -120, z = -116, t = "postapoc_room" },
			{ x = -70, z = -124, t = "postapoc_room" },
			{ x = -20, z = -112, t = "postapoc_cache" },
			{ x = 24, z = -64, t = "postapoc_room" },
			{ x = -48, z = 20, t = "postapoc_room" },
			{ x = 40, z = 96, t = "postapoc_cache" },
		}
		for _, s in lootSpots do
			marker("EX_LootSpawn", s.x, 1, s.z, Vector3.new(2, 1, 2), { LootTable = s.t })
		end
	end

	local rjOrigin = Vector3.new(520, 0, 0)
	for _, regionInfo in ((manifest :: any).regions or {}) :: { any } do
		if regionInfo.id == "rust_junction" and regionInfo.origin then
			local o = regionInfo.origin
			rjOrigin = Vector3.new(o[1], o[2], o[3])
		end
	end
	buildRustJunction(root, rjOrigin, nil)
end
