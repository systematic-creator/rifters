--!strict
-- OT-335: Wacky World Part 3, loot density, spawn spread and polish (split from OT-145).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx: any)
	local ctx = _ExtractTestCtx
	local dir = ctx.GAME .. "/places/maps/cartoon"
	local manifest = ctx.loadModule(dir .. "/src/map/Manifest.luau")
	local test, check, eq = ctx.test, ctx.check, ctx.eq

	local function flatDist(a: any, b: any): number
		local dx, dz = a.X - b.X, a.Z - b.Z
		return math.sqrt(dx * dx + dz * dz)
	end

	local function buildMap(): any
		local build = ctx.loadModule(dir .. "/src/map/Build.luau", ctx.buildEnv)
		local root = ctx.roblox.Instance.new("Folder")
		build(root, manifest)
		return root
	end

	local function regionFolder(root: any): any
		local regions = root:FindFirstChild("Regions")
		check(regions ~= nil, "Regions folder")
		local region = regions and regions:FindFirstChild("cartoon")
		check(region ~= nil, "Regions/cartoon")
		return region
	end

	local function named(folder: any, name: string): { any }
		local found: { any } = {}
		if not folder then
			return found
		end
		for _, part in folder:GetDescendants() do
			if part:IsA("BasePart") and part.Name == name then
				table.insert(found, part)
			end
		end
		return found
	end

	local function countNamed(folder: any, name: string): number
		return #named(folder, name)
	end

	-- True when a colliding visible part's axis-aligned box holds the point.
	local function blockedAt(folder: any, point: any, skip: any?): boolean
		for _, part in folder:GetDescendants() do
			if part == skip or not part:IsA("BasePart") then
				continue
			end
			if not part.CanCollide or part.Transparency >= 1 then
				continue
			end
			local pos, size = part.CFrame.Position, part.Size
			if
				math.abs(point.X - pos.X) <= size.X / 2
				and math.abs(point.Y - pos.Y) <= size.Y / 2
				and math.abs(point.Z - pos.Z) <= size.Z / 2
			then
				return true
			end
		end
		return false
	end

	local function collect(root: any): { [string]: { any } }
		local byTag: { [string]: { any } } = {}
		for _, part in root:GetDescendants() do
			if not part:IsA("BasePart") then
				continue
			end
			for _, tag in
				{
					"EX_RaidSpawn",
					"EX_LootSpawn",
					"EX_Extract",
					"EX_KillerSpawn",
					"EX_MobSpawn",
					"EX_PatrolPoint",
					"EX_RiftPoint",
				}
			do
				if part:HasTag(tag) then
					byTag[tag] = byTag[tag] or {}
					table.insert(byTag[tag], part)
				end
			end
		end
		return byTag
	end

	local function inBox(part: any, x0: number, x1: number, z0: number, z1: number): boolean
		local p = part.CFrame.Position
		return p.X >= x0 and p.X <= x1 and p.Z >= z0 and p.Z <= z1
	end

	local function countIn(parts: { any }, x0: number, x1: number, z0: number, z1: number): number
		local n = 0
		for _, part in parts do
			if inBox(part, x0, x1, z0, z1) then
				n += 1
			end
		end
		return n
	end

	test("OT-335: at least 36 loot spots spread across all five areas, with interiors", function()
		local root = buildMap()
		local byTag = collect(root)
		local loot = byTag.EX_LootSpawn or {}
		check(#loot >= 36, "at least 36 loot spots, got " .. #loot)
		-- Sprinkle Square plaza.
		check(countIn(loot, -48, 48, -48, 48) >= 3, "loot spots in Sprinkle Square")
		-- Candy factory interior (inside the 56 x 38 walls at (-115, -115)).
		check(countIn(loot, -143, -87, -134, -96) >= 2, "loot spots inside the candy factory")
		-- Toy parade route strip.
		check(countIn(loot, -180, 180, 60, 76) >= 3, "loot spots along the parade route")
		-- Big top interior (inside the 56 x 56 tent at (115, 115)).
		check(countIn(loot, 87, 143, 87, 143) >= 2, "loot spots inside the big top")
		-- Giant-mushroom park pad.
		check(countIn(loot, 73, 157, -146, -84) >= 3, "loot spots in the mushroom park")
		local tables: { [string]: number } = {}
		for _, spot in loot do
			local t = spot:GetAttribute("LootTable")
			tables[t] = (tables[t] or 0) + 1
		end
		check((tables.cartoon_room or 0) >= 1, "loot rolls cartoon_room")
		check((tables.cartoon_cache or 0) >= 1, "loot rolls cartoon_cache")
	end)

	test("OT-335: at least 3 extracts, spread apart, each with an ExtractName", function()
		local root = buildMap()
		local byTag = collect(root)
		local extracts = byTag.EX_Extract or {}
		check(#extracts >= 3, "at least 3 extracts, got " .. #extracts)
		for _, zone in extracts do
			local name = zone:GetAttribute("ExtractName")
			check(type(name) == "string" and #name > 0, "extract has an ExtractName")
		end
		for i = 1, #extracts do
			for j = i + 1, #extracts do
				local d = flatDist(extracts[i].CFrame.Position, extracts[j].CFrame.Position)
				check(d >= 60, "extracts are spread apart (" .. string.format("%.1f", d) .. " studs)")
			end
		end
	end)

	test("OT-335: raid, mob and patrol spawns are spread across the map", function()
		local root = buildMap()
		local byTag = collect(root)
		local raid = byTag.EX_RaidSpawn or {}
		check(#raid >= 8, "at least 8 raid spawns, got " .. #raid)
		-- One raid spawn in each quadrant (x sign, z sign; -Z is north).
		check(countIn(raid, -200, 0, -200, 0) >= 1, "raid spawn in the north-west")
		check(countIn(raid, 0, 200, -200, 0) >= 1, "raid spawn in the north-east")
		check(countIn(raid, -200, 0, 0, 200) >= 1, "raid spawn in the south-west")
		check(countIn(raid, 0, 200, 0, 200) >= 1, "raid spawn in the south-east")
		local mobs = byTag.EX_MobSpawn or {}
		check(#mobs >= 15, "at least 15 mob spawns, got " .. #mobs)
		check(countIn(mobs, -200, 0, -200, 0) >= 1, "mob spawn in the north-west")
		check(countIn(mobs, 0, 200, -200, 0) >= 1, "mob spawn in the north-east")
		check(countIn(mobs, -200, 0, 0, 200) >= 1, "mob spawn in the south-west")
		check(countIn(mobs, 0, 200, 0, 200) >= 1, "mob spawn in the south-east")
		local mobKinds: { [string]: number } = {}
		for _, spawn in mobs do
			local mob = spawn:GetAttribute("Mob")
			mobKinds[mob] = (mobKinds[mob] or 0) + 1
		end
		check((mobKinds.jelly_heckler or 0) >= 1, "Jelly Heckler spawns")
		check((mobKinds.clockwork_chick or 0) >= 1, "Clockwork Chick spawns")
		local patrol = byTag.EX_PatrolPoint or {}
		check(#patrol >= 10, "at least 10 patrol points, got " .. #patrol)
		check(countIn(patrol, -200, 0, -200, 0) >= 1, "patrol point in the north-west")
		check(countIn(patrol, 0, 200, -200, 0) >= 1, "patrol point in the north-east")
		check(countIn(patrol, -200, 0, 0, 200) >= 1, "patrol point in the south-west")
		check(countIn(patrol, 0, 200, 0, 200) >= 1, "patrol point in the south-east")
	end)

	test("OT-335: five landmarks and their doorways still hold", function()
		local root = buildMap()
		local region = regionFolder(root)
		for _, plot in { "SprinkleSquare", "CandyFactoryPlot", "ToyParadeRoute", "BigTopPlot", "MushroomParkPlot" } do
			check(region:FindFirstChild(plot, true) ~= nil, "plot folder " .. plot)
		end
		local square = region:FindFirstChild("SprinkleSquare")
		check(countNamed(square, "StallCounter") >= 4, "four square stalls")
		check(countNamed(square, "ClockTower") >= 1, "square clock tower")
		check(countNamed(square, "SquareSign") >= 1, "square sign")
		local factory = region:FindFirstChild("CandyFactoryPlot")
		check(countNamed(factory, "CandyMachine") >= 3, "three candy machines")
		check(countNamed(factory, "CandyVat") >= 2, "two candy vats")
		local parade = region:FindFirstChild("ToyParadeRoute")
		check(countNamed(parade, "ParadeFloatPanel") >= 2, "two dressed parade floats")
		check(countNamed(parade, "ToyBlock") >= 8, "toy props along the parade route")
		-- The parade strip middle lane stays walkable.
		for _, part in parade:GetDescendants() do
			if part:IsA("BasePart") and part.CanCollide and part.Transparency < 1 then
				local pos = part.CFrame.Position
				if pos.Y < 4 and pos.Z > 63 and pos.Z < 73 and math.abs(pos.X) > 52 then
					check(part.Name == "ParadeRouteStrip", "parade middle lane stays clear at " .. part.Name)
				end
			end
		end
		local bigTop = region:FindFirstChild("BigTopPlot")
		check(countNamed(bigTop, "BigTopRoof") >= 3, "stepped big top roof")
		check(countNamed(bigTop, "BigTopRing") >= 4, "big top ring")
		local park = region:FindFirstChild("MushroomParkPlot")
		check(countNamed(park, "MushroomCap") >= 7, "at least seven giant mushrooms")

		local centres: { [string]: any } = {
			CandyFactoryPlot = ctx.roblox.Vector3.new(-115, 0, -115),
			BigTopPlot = ctx.roblox.Vector3.new(115, 0, 115),
		}
		local lintelNames: { [string]: string } = {
			CandyFactoryPlot = "CandyFactoryDoorLintel",
			BigTopPlot = "BigTopDoorLintel",
		}
		for plotName, lintelName in lintelNames do
			local folder = region:FindFirstChild(plotName)
			local lintels = named(folder, lintelName)
			check(#lintels >= 1, plotName .. " has a doorway lintel")
			local centre = centres[plotName]
			for _, lintel in lintels do
				local width = math.max(lintel.Size.X, lintel.Size.Z)
				check(width >= 4, plotName .. " doorway is at least 4 studs wide")
				local pos = lintel.CFrame.Position
				local toCentre = centre - pos
				local step = if math.abs(toCentre.X) > math.abs(toCentre.Z)
					then ctx.roblox.Vector3.new(math.sign(toCentre.X) * 4, 0, 0)
					else ctx.roblox.Vector3.new(0, 0, math.sign(toCentre.Z) * 4)
				local doorPoint = ctx.roblox.Vector3.new(pos.X, 2, pos.Z)
				check(not blockedAt(folder, doorPoint, lintel), plotName .. " doorway is clear")
				check(not blockedAt(folder, doorPoint + step, lintel), plotName .. " doorway can be entered")
				check(not blockedAt(folder, doorPoint - step, lintel), plotName .. " doorway can be left")
			end
		end
	end)

	test("OT-335: both killer spawns, two rift points and their spacing still hold", function()
		local root = buildMap()
		local byTag = collect(root)
		local killers: { [string]: number } = {}
		local killerSpawns: { any } = {}
		for _, spawn in byTag.EX_KillerSpawn or {} do
			local killer = spawn:GetAttribute("Killer")
			killers[killer] = (killers[killer] or 0) + 1
			table.insert(killerSpawns, spawn)
		end
		eq(killers.windup_mayor, 1, "one Wind-Up Mayor spawn")
		eq(killers.jack_in_the_box, 1, "one Jack-in-the-Box spawn")
		local rifts = byTag.EX_RiftPoint or {}
		eq(#rifts, 2, "two rift markers")
		local manifestRifts: { [string]: string } = {}
		for _, rift in manifest.regions[1].rifts do
			manifestRifts[rift.id] = rift.name
		end
		for _, rift in rifts do
			local id = rift:GetAttribute("RiftId")
			check(manifestRifts[id] ~= nil, "rift marker matches the manifest: " .. tostring(id))
			eq(rift:GetAttribute("RiftName"), manifestRifts[id], "rift name matches the manifest")
			for _, killer in killerSpawns do
				check(flatDist(rift.CFrame.Position, killer.CFrame.Position) >= 60, "rift 60 from killer spawns")
			end
			for _, spot in byTag.EX_LootSpawn or {} do
				check(flatDist(rift.CFrame.Position, spot.CFrame.Position) >= 12, "rift 12 from loot spots")
			end
			for _, spawn in byTag.EX_MobSpawn or {} do
				check(flatDist(rift.CFrame.Position, spawn.CFrame.Position) >= 40, "rift 40 from mob spawns")
			end
			for _, point in byTag.EX_PatrolPoint or {} do
				check(flatDist(rift.CFrame.Position, point.CFrame.Position) >= 40, "rift 40 from patrol points")
			end
		end
		if #rifts == 2 then
			check(flatDist(rifts[1].CFrame.Position, rifts[2].CFrame.Position) >= 60, "rifts 60 apart")
		end
	end)

	test("OT-335: budget caps hold and no part name carries a drink word", function()
		local root = buildMap()
		local parts, transparent, neon, lights = 0, 0, 0, 0
		for _, part in root:GetDescendants() do
			if part:IsA("Light") then
				lights += 1
				continue
			end
			if not part:IsA("BasePart") then
				continue
			end
			parts += 1
			check(part.Anchored, part.Name .. " is anchored")
			if part.Transparency > 0 then
				transparent += 1
			end
			if part.Material == ctx.roblox.Enum.Material.Neon then
				neon += 1
			end
			local lower = string.lower(part.Name)
			for _, word in { "flagon", "tankard", "goblet", "wine", "ale", "beer", "mug" } do
				check(string.find(lower, word, 1, true) == nil, part.Name .. " contains drink word " .. word)
			end
		end
		check(parts <= 4999, "parts within 4,999, got " .. parts)
		check(lights <= 21, "lights within 21, got " .. lights)
		check(transparent <= 132, "transparent parts within 132, got " .. transparent)
		check(neon <= 29, "Neon parts within 29, got " .. neon)
	end)
end
