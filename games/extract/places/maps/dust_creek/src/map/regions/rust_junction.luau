--!strict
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

local function build(parent: Instance, origin: Vector3, _ctx: any)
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

	local function marker(tag: string, x: number, y: number, z: number, size: Vector3, attrs: { [string]: any }?): Part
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

	local function lightOn(part: BasePart, range: number)
		local l = Instance.new("PointLight")
		l.Color = EMBER
		l.Range = range
		l.Brightness = 1
		l.Shadows = false
		l.Parent = part
	end

	-- A straight wall along X or Z with floor-to-lintel door gaps at least 4 studs wide.
	local function wall(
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
		wall(f, "x", z0, x0, x1, h, gapsFor("n", cx), color)
		wall(f, "x", z1, x0, x1, h, gapsFor("s", cx), color)
		wall(f, "z", x0, z0, z1, h, gapsFor("w", cz), color)
		wall(f, "z", x1, z0, z1, h, gapsFor("e", cz), color)
		block(f, "Floor", Vector3.new(w, 0.3, d), at(cx, 0.15, cz), CONCRETE, Enum.Material.Concrete)
		block(f, "Roof", Vector3.new(w + 2, 0.5, d + 2), at(cx, h + 0.25, cz), IRON, Enum.Material.CorrodedMetal)
		return f
	end

	local function crate(host: Instance, x: number, z: number, s: number, yBase: number?)
		local y = yBase or 0
		block(host, "Crate", Vector3.new(s, s, s), at(x, y + s / 2, z), WOOD, Enum.Material.WoodPlanks)
	end

	local function fuelBarrel(host: Instance, x: number, z: number, withFire: boolean?)
		local b =
			block(host, "Fuel Barrel", Vector3.new(1.6, 2.6, 1.6), at(x, 1.3, z), RUST, Enum.Material.CorrodedMetal)
		b.Shape = Enum.PartType.Cylinder
		if withFire then
			local e =
				block(host, "Barrel Fire", Vector3.new(1.1, 0.4, 1.1), at(x, 2.8, z), EMBER, Enum.Material.Neon, false)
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
		block(host, "Vehicle Bed", Vector3.new(3.9, 0.9, 3.4), base * CFrame.new(0, 3, 2.8), DARK, Enum.Material.Metal)
		for _, dx in { -2, 2 } do
			for _, dz in { -3, 3 } do
				local wheel = block(
					host,
					"Wheel",
					Vector3.new(0.7, 1.7, 1.7),
					base * CFrame.new(dx, 0.85, dz),
					DARK,
					Enum.Material.Metal
				)
				wheel.Shape = Enum.PartType.Cylinder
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
	local martLamp = block(mart, "Mart Lamp", Vector3.new(1, 1, 1), at(-130, 6.5, 60), EMBER, Enum.Material.Neon, false)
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
		block(scrap, "Fence Post", Vector3.new(0.7, 3.4, 0.7), at(70 + i * 14.5, 1.7, -92), DARK, Enum.Material.Metal)
		block(scrap, "Fence Post", Vector3.new(0.7, 3.4, 0.7), at(70 + i * 14.5, 1.7, -28), DARK, Enum.Material.Metal)
	end
	vehicle(scrap, 92, -62, 0.4, RUST)
	vehicle(scrap, 132, -76, -0.3, IRON)
	vehicle(scrap, 158, -50, 1.2, BLEACHED)
	for i = 0, 7 do
		crate(scrap, 82 + (i % 4) * 22, -84 + math.floor(i / 4) * 34, 3)
	end
	crate(scrap, 104, -58, 3, 3)
	crate(scrap, 150, -70, 3, 3)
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
		crate(convoy, -66 + i * 26, 136, 2.6)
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
		crate(f, cx - 7, cz + 6, 2.6)
		crate(f, cx + 8, cz - 6, 2.6)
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
		decal(region, "Rift Floor Mark", Vector3.new(11, 0.12, 11), at(r.x, 0.06, r.z), PALE, Enum.Material.Concrete)
	end

	-- Markers ------------------------------------------------------------------------------------
	for _, r in
		{
			{ id = "rust_junction_interchange", name = "Interchange Ramp", x = -170, z = -130 },
			{ id = "rust_junction_scrapyard", name = "Scrapyard Gate", x = 170, z = 130 },
			{ id = "rust_junction_convoy", name = "Convoy Halt", x = 0, z = 152 },
		}
	do
		local zone = marker("EX_RiftPoint", r.x, 5, r.z, Vector3.new(18, 10, 18), { RiftId = r.id, RiftName = r.name })
		zone.Transparency = 1
	end

	local extract =
		marker("EX_Extract", -192, 2, 20, Vector3.new(16, 4, 16), { ExtractName = "West Trail", ExtractSeconds = 10 })
	extract.Transparency = 0.7
	extract.Color = Color3.fromRGB(89, 166, 123)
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

return build
