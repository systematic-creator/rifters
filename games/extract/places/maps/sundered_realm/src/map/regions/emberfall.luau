--!strict
local v = Vector3.new
local stone = Color3.fromRGB(111, 108, 127)
local ash = Color3.fromRGB(60, 56, 76)
local ivory = Color3.fromRGB(223, 206, 166)
local gold = Color3.fromRGB(239, 166, 61)
local crimson = Color3.fromRGB(153, 39, 54)
local oak = Color3.fromRGB(108, 65, 46)
local ward = Color3.fromRGB(80, 222, 209)

local function build(parent: Instance, origin: Vector3, _ctx: any)
	local function folder(root: Instance, name: string): Folder
		local f = Instance.new("Folder")
		f.Name = name
		f.Parent = root
		return f
	end
	local regions = if parent.Name == "Regions"
		then parent
		else parent:FindFirstChild("Regions") or folder(parent, "Regions")
	local town = folder(regions, "emberfall")
	local markers = folder(town, "Markers")

	-- Heights are measured from the base of each block.
	local function block(
		name: string,
		x: number,
		y: number,
		z: number,
		w: number,
		h: number,
		d: number,
		color: Color3
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Material = Enum.Material.SmoothPlastic
		p.Color = color
		p.Size = v(w, h, d)
		p.CFrame = CFrame.new(origin + v(x, y + h / 2, z))
		p.Parent = town
		return p
	end
	block("Moor", 0, -3, 0, 400, 3, 400, Color3.fromRGB(71, 85, 74))
	for _, z in { 0, 96 } do
		block("Street", 0, 0, z, 320, 0.2, 16, stone)
		block(if z == 0 then "WhisperwoodTrail" else "AshgroveKeepTrail", -180, 0, z, 40, 0.2, 16, oak)
	end
	for _, x in { -84, 0, 84 } do
		block("TempleRoad", x, 0, -26, 14, 0.2, 36, stone)
		block("MarketLane", x, 0, 48, 14, 0.2, 80, stone)
	end

	local function banner(x: number, y: number, z: number)
		block("Banner", x, y, z, 6, 10, 0.4, crimson)
		block("GoldHem", x, y, z + 0.25, 6, 1, 0.1, gold)
		block("SunCrest", x, y + 4, z + 0.25, 3, 3, 0.1, gold)
	end
	local function tower(x: number, z: number, h: number)
		block("WatchTower", x, 0, z, 20, h, 20, stone)
		block("Crown", x, h, z, 24, 3, 24, ash)
		for _, i in { -1, 1 } do
			for _, j in { -1, 1 } do
				block("Merlon", x + i * 9, h + 3, z + j * 9, 5, 5, 5, stone)
			end
		end
		banner(x, h - 13, z + 10.2)
	end
	for _, s in { -1, 1 } do
		block("Rampart", 0, 0, s * 166, 332, 26, 6, stone)
		block("Coping", 0, 26, s * 166, 332, 2, 8, ash)
		for _, x in { -166, 166 } do
			tower(x, s * 166, 36)
		end
		for x = -144, 144, 12 do
			block("Battlement", x, 28, s * 166, 6, 4, 6, stone)
		end
		tower(-166, s * 23, 46)
	end
	block("EastWall", 166, 0, 0, 6, 26, 332, stone)
	block("WestWall", -166, 0, -90, 6, 26, 152, stone)
	block("WestWall", -166, 0, 50, 6, 26, 72, stone)
	block("WestWall", -166, 0, 136, 6, 26, 60, stone)
	block("GateKeep", -166, 18, 0, 20, 19, 26, ash)
	block("GateTrim", -166, 37, 0, 21, 2, 26, gold)
	block("Postern", -166, 14, 96, 8, 12, 20, ash)

	-- Both halls face the market. Paired front walls leave a twelve-stud entrance.
	for _, x in { -84, 84 } do
		local temple = x > 0
		local h = if temple then 32 else 18
		local wall = if temple then ivory else oak
		block(if temple then "WardTemple" else "WayfarersRest", x, 0, -84, 80, 0.4, 80, ash)
		block("BackWall", x, 0.4, -123, 80, h, 2, wall)
		for _, s in { -1, 1 } do
			block("SideWall", x + s * 39, 0.4, -84, 2, h, 76, wall)
			block("DoorWing", x + s * 23, 0.4, -45, 34, h, 2, wall)
			banner(x + s * 16, 6, -43.8)
		end
		block("Lintel", x, 13, -45, 12, h - 12.6, 2, wall)
		for i = 0, 4 do
			block("SlateRoof", x, h + 0.4 + i * 3, -84, 84 - i * 16, 3, 84, ash)
		end
		block("Ridge", x, h + 15.4, -84, 5, 2, 84, gold)
	end
	for _, s in { -1, 1 } do
		for z = -106, -62, 22 do
			block("WardPillar", 84 + s * 24, 0.4, z, 5, 32, 5, stone)
			block("PillarBand", 84 + s * 24, 9, z, 6, 2, 6, gold)
			block("Bed", -84 + s * 30, 0.4, z, 12, 2, 7, oak)
			block("Quilt", -84 + s * 29, 2.4, z, 10, 1, 7, crimson)
			block("Pillow", -84 + s * 35, 2.4, z, 2, 1.4, 6, ivory)
		end
	end
	block("Altar", 84, 0.4, -106, 18, 4, 10, stone)
	block("WardStone", 84, 4.4, -106, 8, 16, 5, ash)
	block("WardRune", 84, 7, -103.3, 1, 11, 0.4, ward)
	block("WardRune", 84, 12, -103.3, 6, 1, 0.4, ward)
	block("Chimney", -84, 0.4, -118, 18, 42, 8, stone)
	block("Hearth", -84, 0.4, -110, 18, 1, 8, stone)
	block("Coals", -84, 1.4, -110, 14, 0.6, 6, gold)
	for _, x in { -88, -80 } do
		block("StewPot", x, 2, -110, 5, 3, 5, ash)
		block("Stew", x, 5, -110, 4, 0.1, 4, Color3.fromRGB(206, 96, 40))
	end

	for _, x in { -120, -42, 42, 120 } do
		for _, z in { 26, 70 } do
			for _, s in { -1, 1 } do
				block("StallPost", x + s * 12, 0, z, 2, 13, 2, oak)
			end
			block("Counter", x, 0, z, 22, 3, 5, oak)
			block("Awning", x, 13, z, 30, 1, 18, if z == 26 then crimson else ivory)
			banner(x + 12, 4, z + 1.2)
		end
	end

	local function mark(tag: string, x: number, y: number, z: number, size: Vector3, attrs: { [string]: any })
		local p = block(tag, x, y - size.Y / 2, z, size.X, size.Y, size.Z, ward)
		p.Parent = markers
		p.CanCollide = false
		p.Transparency = if tag == "EX_RiftPoint" or tag == "EX_Extract" then 0.85 else 1
		p:AddTag(tag)
		for key, value in attrs do
			p:SetAttribute(key, value)
		end
	end
	local spawnSize = v(4, 1, 4)
	for _, s in { -1, 1 } do
		mark("EX_RiftPoint", 112 * s, 5, 134, v(18, 10, 18), {
			RiftId = if s < 0 then "emberfall_west" else "emberfall_east",
			RiftName = if s < 0 then "West Commons" else "East Commons",
		})
		for _, dx in { -4, 4 } do
			mark("EX_RaidSpawn", 112 * s + dx, 3, 134, spawnSize, {})
		end
		mark(
			"EX_LootSpawn",
			84 * s,
			1.9,
			-88,
			v(2, 1, 2),
			{ LootTable = if s > 0 then "fantasy_reliquary" else "fantasy_cache" }
		)
		for _, z in { 36, 80 } do
			mark("EX_LootSpawn", 42 * s, 1.5, z, v(2, 1, 2), { LootTable = "fantasy_cache" })
		end
		for _, z in { -68, 48 } do
			mark("EX_MobSpawn", 24 * s, 3, z, v(2, 1, 2), { Mob = "hollowed" })
		end
	end
	mark("EX_Extract", 0, 3, -144, v(18, 6, 14), { ExtractName = "North Rampart" })
	mark("EX_KillerSpawn", -105, 3, 0, spawnSize, { Killer = "masked_slasher", TerritoryRadius = 90 })
	mark("EX_KillerSpawn", 84, 3, 48, spawnSize, { Killer = "phantom_bride", TerritoryRadius = 70 })
end
return build
