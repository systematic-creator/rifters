--!strict
-- OT-329: Wacky World Part 2, the Sprinkle Square landmarks (split from OT-145).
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

	test("OT-329: five landmarks exist on their Part 1 plots", function()
		local root = buildMap()
		local region = regionFolder(root)
		for _, plot in { "SprinkleSquare", "CandyFactoryPlot", "ToyParadeRoute", "BigTopPlot", "MushroomParkPlot" } do
			check(region:FindFirstChild(plot, true) ~= nil, "plot folder " .. plot)
		end
		local square = region:FindFirstChild("SprinkleSquare")
		check(countNamed(square, "StallCounter") >= 4, "four square stalls")
		check(countNamed(square, "StallRoof") >= 4, "four stall roofs")
		check(countNamed(square, "ClockTower") >= 1, "square clock tower")
		check(countNamed(square, "SquareSign") >= 1, "square sign")

		local factory = region:FindFirstChild("CandyFactoryPlot")
		check(countNamed(factory, "CandyFactoryRoof") >= 1, "candy factory roof (a building)")
		check(countNamed(factory, "CandyMachine") >= 3, "three candy machines")
		check(countNamed(factory, "CandyPipe") >= 3, "candy machine pipes")
		check(countNamed(factory, "CandyVat") >= 2, "two candy vats")
		for _, machine in named(factory, "CandyMachine") do
			local pos = machine.CFrame.Position
			check(pos.X >= -157 and pos.X <= -73, "candy machine on the factory pad (x)")
			check(pos.Z >= -146 and pos.Z <= -84, "candy machine on the factory pad (z)")
			check(pos.Y > 0 and pos.Y < 9, "candy machine inside the factory walls")
		end

		local parade = region:FindFirstChild("ToyParadeRoute")
		check(countNamed(parade, "ParadeFloatPanel") >= 2, "two dressed parade floats")
		check(countNamed(parade, "ParadeGift") >= 4, "parade float gifts")
		check(countNamed(parade, "ParadeDrum") >= 2, "parade float drums")
		check(countNamed(parade, "ToyBlock") >= 8, "toy props along the parade route")
		for _, prop in named(parade, "ToyBlock") do
			local pos = prop.CFrame.Position
			check(pos.Z >= 58 and pos.Z <= 78, "toy prop on the parade strip")
		end
		-- The strip stays walkable: no solid parade prop in its middle lane.
		for _, part in parade:GetDescendants() do
			if part:IsA("BasePart") and part.CanCollide and part.Transparency < 1 then
				local pos = part.CFrame.Position
				if pos.Y < 4 and pos.Z > 63 and pos.Z < 73 and math.abs(pos.X) > 52 then
					check(part.Name == "ParadeRouteStrip", "parade middle lane stays clear at " .. part.Name)
				end
			end
		end

		local bigTop = region:FindFirstChild("BigTopPlot")
		check(countNamed(bigTop, "BigTopRoof") >= 3, "stepped big top roof (a tent)")
		check(countNamed(bigTop, "BigTopRing") >= 4, "big top ring")
		check(countNamed(bigTop, "BigTopSeat") >= 6, "big top seating")
		for _, seat in named(bigTop, "BigTopSeat") do
			local pos = seat.CFrame.Position
			check(pos.X >= 73 and pos.X <= 157, "big top seat on the big top pad (x)")
			check(pos.Z >= 73 and pos.Z <= 157, "big top seat on the big top pad (z)")
		end

		local park = region:FindFirstChild("MushroomParkPlot")
		check(countNamed(park, "MushroomCap") >= 7, "at least seven giant mushrooms")
		check(countNamed(park, "MushroomPath") >= 2, "mushroom park paths")
		check(countNamed(park, "TinyMushroomCap") >= 6, "tiny mushroom ring")
		for _, cap in named(park, "MushroomCap") do
			local pos = cap.CFrame.Position
			check(pos.X >= 73 and pos.X <= 157, "mushroom on the park pad (x)")
			check(pos.Z >= -146 and pos.Z <= -84, "mushroom on the park pad (z)")
		end
	end)

	test("OT-329: every interior doorway is at least 4 studs wide and clear", function()
		local root = buildMap()
		local region = regionFolder(root)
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
				check(lintel.Size.Y >= 1, plotName .. " lintel sits above the doorway")
				local pos = lintel.CFrame.Position
				-- Walk the doorway: outside, through it, and inside, at chest height.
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

	test("OT-329: Part 1 contract, killer spawns and rift points still hold", function()
		local root = buildMap()
		local counts: { [string]: number } = {}
		local killers: { [string]: number } = {}
		local rifts: { any } = {}
		local killerSpawns: { any } = {}
		for _, part in root:GetDescendants() do
			if not part:IsA("BasePart") then
				continue
			end
			check(part.Anchored, part.Name .. " is anchored")
			for _, tag in { "EX_RaidSpawn", "EX_LootSpawn", "EX_Extract", "EX_KillerSpawn", "EX_RiftPoint" } do
				if part:HasTag(tag) then
					counts[tag] = (counts[tag] or 0) + 1
				end
			end
			if part:HasTag("EX_KillerSpawn") then
				local killer = part:GetAttribute("Killer")
				killers[killer] = (killers[killer] or 0) + 1
				table.insert(killerSpawns, part)
			elseif part:HasTag("EX_RiftPoint") then
				table.insert(rifts, part)
			end
		end
		check((counts.EX_RaidSpawn or 0) >= 1, "at least one raid spawn")
		check((counts.EX_LootSpawn or 0) >= 12, "at least twelve loot spots")
		check((counts.EX_Extract or 0) >= 2, "at least two extracts")
		eq(killers.windup_mayor, 1, "one Wind-Up Mayor spawn")
		eq(killers.jack_in_the_box, 1, "one Jack-in-the-Box spawn")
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
		end
		if #rifts == 2 then
			check(flatDist(rifts[1].CFrame.Position, rifts[2].CFrame.Position) >= 60, "rifts 60 apart")
		end
	end)

	test("OT-329: no part name carries a drink word", function()
		local root = buildMap()
		for _, part in root:GetDescendants() do
			if not part:IsA("BasePart") then
				continue
			end
			local lower = string.lower(part.Name)
			for _, word in { "flagon", "tankard", "goblet", "wine", "ale", "beer", "mug" } do
				check(string.find(lower, word, 1, true) == nil, part.Name .. " contains drink word " .. word)
			end
		end
	end)
end
