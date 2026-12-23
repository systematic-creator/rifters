--!strict
-- Client Rift Anchor and recessed diorama renderer (OT-187; D179, base_plots.md section 13.1).
-- Every Homestead Isle pad (`Slot_NN`, OT-184) is drawn here, on the client only, from its
-- attributes: `ex_plot_slot`, `ex_plot_owner` (OT-185) and `ex_plot_state` (PlotState; OT-189
-- writes it). The server adds no parts.
--
--   * An owned pad shows a cracked **Rift Anchor** frame styled by the owner's Realm theme, anchor
--     tier and color, with an "Enter" (your own) or "Visit" prompt. OT-188 hooks the prompt for the
--     step-through with `PlotRenderer.setStepHandler`; until then the prompt stays off.
--   * Behind the frame, a shallow recessed **diorama pocket** of 20 to 30 primitives shows a slice
--     of the owner's Personal Realm: its biome, its sky glow, the cabin, its stations and the 1 or 2
--     featured trophies.
--   * A free pad shows a dormant, dim rift frame.
--
-- No ViewportFrame and no camera views: primitives only, no asset ids. A pad is rebuilt only when
-- its attributes change. Until OT-189 writes states, an owned pad with no attribute shows
-- PlotState.fixture(slot); an unreadable state shows that same fixture.
-- The part lists are pure (`padParts`, `frameParts`, `dioramaParts`) and tested in Lune.
--
-- Plot-local coordinates: x across the pad, y up from the Base's top, +z toward the commons
-- (the slot Base faces the commons with its local -z, so the renderer turns the frame round).

local PlotRenderer = {}

PlotRenderer.OwnerAttribute = "ex_plot_owner"
PlotRenderer.SlotAttribute = "ex_plot_slot"
PlotRenderer.DioramaMin = 20
PlotRenderer.DioramaMax = 30
PlotRenderer.MaxNeonPerPad = 8
PlotRenderer.Slots = 14
PlotRenderer.ViewCaps = { phone = 900, xbox = 1200, pc = 1200 }

export type Vec = { x: number, y: number, z: number }
export type PartSpec = {
	name: string,
	shape: string, -- "Block" | "Wedge" | "Ball" | "Cylinder"
	size: Vec,
	pos: Vec,
	rot: Vec?, -- degrees
	material: string,
	color: string, -- hex
	transparency: number?,
	collide: boolean?,
	prompt: boolean?, -- the invisible prompt anchor
}

local function v(x: number, y: number, z: number): Vec
	return { x = x, y = y, z = z }
end

local function p(
	name: string,
	shape: string,
	sx: number,
	sy: number,
	sz: number,
	x: number,
	y: number,
	z: number,
	material: string,
	color: string,
	extra: { [string]: any }?
): PartSpec
	local spec: PartSpec = {
		name = name,
		shape = shape,
		size = v(sx, sy, sz),
		pos = v(x, y, z),
		material = material,
		color = color,
	}
	if extra then
		for k, val in extra do
			(spec :: any)[k] = val
		end
	end
	return spec
end

-- ---------------------------------------------------------------- Realm palettes

export type Palette = {
	frame: string,
	frameMaterial: string,
	ground: string,
	groundMaterial: string,
	sky: string,
	glow: string,
	hills: string,
	cabin: string,
	roof: string,
	props: () -> { PartSpec },
}

local NEON = "Neon"

PlotRenderer.Palettes = {
	-- Hollow Lane (horror): eerie mood only. Bare trees, pumpkins, a crooked fence, violet dusk.
	hollow_lane = {
		frame = "#4A4552",
		frameMaterial = "Slate",
		ground = "#3B3A33",
		groundMaterial = "Grass",
		sky = "#2A2440",
		glow = "#8F7BC8",
		hills = "#1F1C2A",
		cabin = "#5B4B3E",
		roof = "#2E2A2A",
		props = function(): { PartSpec }
			return {
				p("TreeA", "Block", 0.5, 6, 0.5, 3.2, 3.6, 0.2, "Wood", "#3A3029"),
				p("TreeABranch1", "Block", 0.3, 2.2, 0.3, 2.6, 5.6, 0.2, "Wood", "#3A3029", { rot = v(0, 0, 35) }),
				p("TreeABranch2", "Block", 0.3, 1.8, 0.3, 3.8, 5.2, 0.2, "Wood", "#3A3029", { rot = v(0, 0, -40) }),
				p("TreeB", "Block", 0.4, 4.5, 0.4, -4.2, 2.85, -0.6, "Wood", "#3A3029"),
				p("TreeBBranch", "Block", 0.25, 1.6, 0.25, -3.7, 4.4, -0.6, "Wood", "#3A3029", { rot = v(0, 0, -35) }),
				p("PumpkinA", "Ball", 0.9, 0.8, 0.9, 1.2, 1.0, 5.6, "SmoothPlastic", "#C46A1E"),
				p("PumpkinB", "Ball", 0.6, 0.55, 0.6, 0.4, 0.88, 6.2, "SmoothPlastic", "#B85F1A"),
				p("FencePostA", "Block", 0.25, 1.4, 0.25, -1.2, 1.3, 6.4, "Wood", "#4A3F35", { rot = v(0, 0, 8) }),
				p("FencePostB", "Block", 0.25, 1.4, 0.25, -3.6, 1.3, 6.4, "Wood", "#4A3F35", { rot = v(0, 0, -6) }),
				p("FenceRail", "Block", 2.6, 0.2, 0.15, -2.4, 1.5, 6.4, "Wood", "#4A3F35", { rot = v(0, 0, 4) }),
			}
		end,
	},
	-- Rustline (western, post-apoc): cacti, a mesa, a little windmill, a tumbleweed, warm dusk.
	rustline = {
		frame = "#7A5A3C",
		frameMaterial = "Sandstone",
		ground = "#C8A878",
		groundMaterial = "Sand",
		sky = "#E8A86A",
		glow = "#FFD08A",
		hills = "#A8673E",
		cabin = "#8B6A4A",
		roof = "#8C8F91",
		props = function(): { PartSpec }
			return {
				p("CactusA", "Block", 0.6, 3.2, 0.6, 2.8, 2.2, 4.4, "Grass", "#5E7F3E"),
				p("CactusAArmL", "Block", 0.4, 1.2, 0.4, 2.2, 2.6, 4.4, "Grass", "#5E7F3E"),
				p("CactusAArmR", "Block", 0.4, 1.0, 0.4, 3.4, 2.9, 4.4, "Grass", "#5E7F3E"),
				p("CactusB", "Block", 0.5, 2.0, 0.5, -0.8, 1.6, 5.8, "Grass", "#557336"),
				p("MesaBase", "Block", 3.4, 2.2, 1.6, 2.6, 1.7, -0.6, "Sandstone", "#B0663A"),
				p("MesaTop", "Block", 2.4, 1.0, 1.4, 2.4, 3.3, -0.6, "Sandstone", "#9C5A33"),
				p("WindmillPost", "Block", 0.3, 5, 0.3, 0.4, 3.1, 0.6, "Wood", "#5B4330"),
				p("WindmillBladeV", "Block", 0.3, 2.6, 0.1, 0.4, 5.6, 0.85, "WoodPlanks", "#D8C9A6"),
				p("WindmillBladeH", "Block", 2.6, 0.3, 0.1, 0.4, 5.6, 0.85, "WoodPlanks", "#D8C9A6"),
				p("Tumbleweed", "Ball", 0.8, 0.8, 0.8, -3.6, 1.0, 5.2, "Grass", "#A88A55"),
			}
		end,
	},
	-- Lumenwild (high fantasy): glowing mushrooms, round-canopy trees, a rune stone, a crystal.
	lumenwild = {
		frame = "#5E6B5A",
		frameMaterial = "Cobblestone",
		ground = "#4F7A3A",
		groundMaterial = "Grass",
		sky = "#3B4F7A",
		glow = "#9FE8C4",
		hills = "#2F4A35",
		cabin = "#7A6248",
		roof = "#4E6B45",
		props = function(): { PartSpec }
			return {
				p("MushroomStemA", "Block", 0.3, 1.2, 0.3, 1.0, 1.2, 5.4, "SmoothPlastic", "#E8E0D0"),
				p("MushroomCapA", "Ball", 1.1, 0.6, 1.1, 1.0, 1.9, 5.4, NEON, "#6FD39B"),
				p("MushroomStemB", "Block", 0.25, 0.8, 0.25, 0.1, 1.0, 6.2, "SmoothPlastic", "#E8E0D0"),
				p("MushroomCapB", "Ball", 0.8, 0.45, 0.8, 0.1, 1.5, 6.2, NEON, "#8FE0F0"),
				p("TreeATrunk", "Block", 0.5, 3.4, 0.5, 3.4, 2.3, 0.4, "Wood", "#5A4632"),
				p("TreeACanopy", "Ball", 2.6, 2.4, 2.6, 3.4, 4.9, 0.4, "Grass", "#3E7A45"),
				p("TreeBTrunk", "Block", 0.4, 2.4, 0.4, -4.1, 1.8, -0.4, "Wood", "#5A4632"),
				p("TreeBCanopy", "Ball", 1.8, 1.8, 1.8, -4.1, 3.7, -0.4, "Grass", "#467F4C"),
				p("RuneStone", "Block", 0.9, 1.6, 0.4, 2.6, 1.4, 4.6, "Slate", "#7C8794", { rot = v(0, 15, 0) }),
				p("Crystal", "Block", 0.5, 1.4, 0.5, -1.4, 1.3, 5.6, "Glass", "#9FD8F5", { rot = v(0, 45, 12) }),
			}
		end,
	},
	-- Toonfield (cartoon): lollipop trees, gumdrops, striped posts, puffy clouds.
	toonfield = {
		frame = "#F2C14E",
		frameMaterial = "SmoothPlastic",
		ground = "#7ED957",
		groundMaterial = "SmoothPlastic",
		sky = "#8FD3FF",
		glow = "#FFF3A0",
		hills = "#5BC24A",
		cabin = "#FF8A5B",
		roof = "#6C5CE7",
		props = function(): { PartSpec }
			return {
				p("LollipopStickA", "Block", 0.25, 2.6, 0.25, 3.2, 1.9, 1.0, "SmoothPlastic", "#FFFFFF"),
				p("LollipopA", "Ball", 1.6, 1.6, 0.5, 3.2, 3.9, 1.0, "SmoothPlastic", "#FF5FA2"),
				p("LollipopStickB", "Block", 0.2, 2.0, 0.2, -4.0, 1.6, 0.2, "SmoothPlastic", "#FFFFFF"),
				p("LollipopB", "Ball", 1.2, 1.2, 0.4, -4.0, 3.2, 0.2, "SmoothPlastic", "#46C2FF"),
				p("CloudA", "Ball", 2.2, 1.0, 0.6, 2.0, 9.4, -1.0, "SmoothPlastic", "#FFFFFF"),
				p("CloudB", "Ball", 1.6, 0.8, 0.6, -2.4, 10.0, -1.0, "SmoothPlastic", "#FFFFFF"),
				p("StripedPostA", "Block", 0.35, 1.6, 0.35, -1.0, 1.4, 6.3, "SmoothPlastic", "#FF4D4D"),
				p("StripedPostB", "Block", 0.35, 1.6, 0.35, 1.2, 1.4, 6.3, "SmoothPlastic", "#FFFFFF"),
				p("GumdropA", "Ball", 0.9, 0.8, 0.9, 2.6, 1.0, 5.0, "SmoothPlastic", "#B66DFF"),
				p("GumdropB", "Ball", 0.7, 0.6, 0.7, -3.2, 0.9, 5.4, "SmoothPlastic", "#FFB347"),
			}
		end,
	},
	-- Neon Spire (sci-fi, cyberpunk): towers with lit strips, an antenna, a hover car.
	neon_spire = {
		frame = "#2B2F3A",
		frameMaterial = "Metal",
		ground = "#2A2D35",
		groundMaterial = "DiamondPlate",
		sky = "#1A1036",
		glow = "#38D6F5",
		hills = "#141826",
		cabin = "#3A4050",
		roof = "#1E2230",
		props = function(): { PartSpec }
			return {
				p("TowerA", "Block", 1.6, 8, 1.6, 3.4, 4.6, -0.8, "Metal", "#30364A"),
				p("TowerB", "Block", 1.2, 6, 1.2, 1.4, 3.6, -1.0, "Metal", "#272C3C"),
				p("TowerC", "Block", 1.0, 5, 1.0, -4.2, 3.1, -1.0, "Metal", "#30364A"),
				p("StripA", "Block", 0.15, 6.5, 0.15, 3.4, 4.6, 0.02, NEON, "#FF3FA4"),
				p("StripB", "Block", 0.15, 4.8, 0.15, 1.4, 3.6, -0.38, NEON, "#38D6F5"),
				p("StripC", "Block", 1.0, 0.15, 0.15, -4.2, 4.6, -0.48, "SmoothPlastic", "#8A7CFF"),
				p("Antenna", "Block", 0.12, 2.2, 0.12, 3.4, 9.7, -0.8, "Metal", "#8C8F91"),
				p("HoverCar", "Block", 1.6, 0.5, 0.9, -1.8, 5.6, 2.2, "Metal", "#C9D1E0"),
				p("HoverCarGlow", "Block", 1.4, 0.1, 0.7, -1.8, 5.3, 2.2, "SmoothPlastic", "#38D6F5"),
				p("LightPost", "Block", 0.2, 2.2, 0.2, 2.4, 1.7, 5.4, "Metal", "#8C8F91"),
			}
		end,
	},
} :: { [string]: Palette }

local function paletteFor(PlotState: any, state: any): Palette
	local realm = PlotState.RealmOf[state.theme] or PlotState.RealmOf[PlotState.DefaultTheme]
	return PlotRenderer.Palettes[realm]
end

-- ---------------------------------------------------------------- the frame

-- The frame stands across the pad at z = 8 (toward the commons); the diorama sits behind it.
local FZ = 8

function PlotRenderer.dormantParts(): { PartSpec }
	local dim = "#55565C"
	return {
		p("DormantPillarL", "Block", 1.5, 11, 1.5, -4.25, 5.5, FZ, "Slate", dim, { collide = true }),
		p("DormantPillarR", "Block", 1.5, 11, 1.5, 4.25, 5.5, FZ, "Slate", dim, { collide = true }),
		p("DormantLintel", "Block", 10, 1.5, 1.5, 0, 11.75, FZ, "Slate", dim, { collide = true }),
		p("DormantStep", "Block", 10, 0.6, 3, 0, 0.3, FZ + 0.5, "Slate", "#4A4B50", { collide = true }),
		p("DormantSeal", "Block", 7, 10, 0.2, 0, 5.6, FZ, "Slate", "#2C2D33"),
	}
end

-- The owned frame: stone pillars, a glowing tear in the owner's color, cracks, and one more
-- flourish per anchor tier (crown, runes, floating shards, a halo).
function PlotRenderer.frameParts(PlotState: any, state: any): { PartSpec }
	local pal = paletteFor(PlotState, state)
	local hex = "#" .. state.color
	local mat = pal.frameMaterial
	local parts: { PartSpec } = {
		p("PillarL", "Block", 1.5, 11, 1.5, -4.25, 5.5, FZ, mat, pal.frame, { collide = true }),
		p("PillarR", "Block", 1.5, 11, 1.5, 4.25, 5.5, FZ, mat, pal.frame, { collide = true }),
		p("Lintel", "Block", 10, 1.5, 1.5, 0, 11.75, FZ, mat, pal.frame, { collide = true }),
		p("Step", "Block", 10, 0.6, 3, 0, 0.3, FZ + 0.5, mat, pal.frame, { collide = true }),
		p("TearLeft", "Block", 0.3, 10, 0.3, -3.35, 5.6, FZ + 0.2, NEON, hex),
		p("TearRight", "Block", 0.3, 10, 0.3, 3.35, 5.6, FZ + 0.2, NEON, hex),
		p("TearTop", "Block", 7, 0.3, 0.3, 0, 10.75, FZ + 0.2, NEON, hex),
		p("TearBottom", "Block", 7, 0.3, 0.3, 0, 0.75, FZ + 0.2, NEON, hex),
		p("TearVeil", "Block", 6.4, 9.6, 0.1, 0, 5.6, FZ + 0.3, "Glass", hex, { transparency = 0.85 }),
		p("CrackL", "Block", 0.2, 3, 0.2, -4.25, 7.5, FZ + 0.8, mat, "#1C1C20", { rot = v(0, 0, 18) }),
		p("CrackR", "Block", 0.2, 2.4, 0.2, 4.25, 3.6, FZ + 0.8, mat, "#1C1C20", { rot = v(0, 0, -22) }),
	}
	local tier = state.anchorTier
	if tier >= 2 then
		table.insert(parts, p("Crown", "Wedge", 4, 1.2, 1.6, 0, 13.1, FZ, mat, pal.frame))
	end
	if tier >= 3 then
		table.insert(parts, p("RuneL", "Block", 0.4, 0.8, 0.1, -4.25, 8.6, FZ + 0.8, "SmoothPlastic", hex))
		table.insert(parts, p("RuneR", "Block", 0.4, 0.8, 0.1, 4.25, 8.6, FZ + 0.8, "SmoothPlastic", hex))
	end
	if tier >= 4 then
		table.insert(parts, p("ShardL", "Block", 0.6, 1.4, 0.3, -5.8, 9.8, FZ, mat, pal.frame, { rot = v(0, 0, 25) }))
		table.insert(parts, p("ShardR", "Block", 0.6, 1.2, 0.3, 5.8, 10.6, FZ, mat, pal.frame, { rot = v(0, 0, -30) }))
	end
	if tier >= 5 then
		table.insert(
			parts,
			p("HaloL", "Block", 0.3, 3, 0.3, -2.4, 14.2, FZ, "SmoothPlastic", hex, { rot = v(0, 0, -50) })
		)
		table.insert(
			parts,
			p("HaloR", "Block", 0.3, 3, 0.3, 2.4, 14.2, FZ, "SmoothPlastic", hex, { rot = v(0, 0, 50) })
		)
	end
	table.insert(
		parts,
		p("RiftPrompt", "Block", 1, 1, 1, 0, 4, FZ + 0.9, "SmoothPlastic", hex, { transparency = 1, prompt = true })
	)
	return parts
end

-- ---------------------------------------------------------------- the diorama

-- The recessed pocket behind the frame (z from 7.2 back to -2): a box you see only through the
-- tear, with the Realm's ground, sky and glow, its cabin, the stations, pocket growth and the
-- featured trophies. 20 parts at the least, 29 at the most.
function PlotRenderer.dioramaParts(PlotState: any, state: any): { PartSpec }
	local pal = paletteFor(PlotState, state)
	local parts: { PartSpec } = {
		p("PocketFloor", "Block", 10, 0.6, 9.2, 0, 0.3, 2.6, pal.groundMaterial, pal.ground, { collide = true }),
		p("PocketSky", "Block", 10, 12, 0.4, 0, 6, -2.2, "SmoothPlastic", pal.sky, { collide = true }),
		p("PocketSideL", "Block", 0.6, 12, 9.2, -5.3, 6, 2.6, pal.frameMaterial, pal.frame, { collide = true }),
		p("PocketSideR", "Block", 0.6, 12, 9.2, 5.3, 6, 2.6, pal.frameMaterial, pal.frame, { collide = true }),
		p("PocketTop", "Block", 11.2, 0.6, 9.2, 0, 12.3, 2.6, pal.frameMaterial, pal.frame, { collide = true }),
		p("SkyGlow", "Block", 10, 0.4, 0.2, 0, 7.5, -1.9, NEON, pal.glow),
		p("Hills", "Block", 10, 2.5, 0.6, 0, 1.85, -1.6, "SmoothPlastic", pal.hills),
		p("Cabin", "Block", 3, 2.2, 2.4, -2.8, 1.7, 0.6, "WoodPlanks", pal.cabin),
		p("CabinRoof", "Wedge", 3.4, 1.2, 2.6, -2.8, 3.4, 0.6, "SmoothPlastic", pal.roof),
		p("CabinDoor", "Block", 0.8, 1.4, 0.1, -2.8, 1.3, 1.85, "Wood", "#2E2620"),
	}
	for _, prop in pal.props() do
		table.insert(parts, prop)
	end
	-- pocket growth: tier 2 adds a wing, tier 3 a yard fence
	if state.pocketTier >= 2 then
		table.insert(parts, p("CabinWing", "Block", 1.8, 1.6, 2.0, -0.6, 1.4, 0.4, "WoodPlanks", pal.cabin))
	end
	if state.pocketTier >= 3 then
		table.insert(parts, p("YardFenceA", "Block", 3.2, 0.5, 0.15, -2.6, 0.85, 3.4, "Wood", pal.frame))
		table.insert(parts, p("YardFenceB", "Block", 0.15, 0.5, 2.0, -4.2, 0.85, 2.4, "Wood", pal.frame))
	end
	-- the stations: a stash chest and a craft bench by the cabin
	if state.stations.stash then
		table.insert(parts, p("StashChest", "Block", 0.9, 0.7, 0.6, -1.2, 0.95, 2.4, "WoodPlanks", "#6B4A2E"))
	end
	if state.stations.craft then
		table.insert(parts, p("CraftBench", "Block", 1.4, 0.8, 0.7, 0.6, 1.0, 2.6, "WoodPlanks", "#8B6A4A"))
	end
	-- the featured trophies, each on a small plinth
	local spots = { v(1.6, 0, 4.4), v(-0.4, 0, 4.9) }
	for i, id in state.featured do
		local at = spots[i]
		if at then
			table.insert(parts, p(`TrophyPlinth{i}`, "Block", 0.9, 0.8, 0.9, at.x, 1.0, at.z, "Marble", "#D8D2C4"))
			local shape = if string.find(id, "boss") or string.find(id, "skull") then "Block" else "Ball"
			table.insert(parts, p(`Trophy{i}`, shape, 0.6, 0.6, 0.6, at.x, 1.7, at.z, "Metal", "#D4AF37"))
		end
	end
	return parts
end

-- ---------------------------------------------------------------- a pad

-- Everything a pad draws. `owner` nil: the dormant frame. `stateText` is the raw attribute;
-- missing or unreadable falls back to the slot's fixture.
function PlotRenderer.padParts(PlotState: any, owner: number?, stateText: any, slot: number): ({ PartSpec }, any?)
	if owner == nil then
		return PlotRenderer.dormantParts(), nil
	end
	local fixture = PlotState.fixture(slot)
	local state = if type(stateText) == "string" then PlotState.decode(stateText, fixture) else fixture
	local parts = PlotRenderer.frameParts(PlotState, state)
	for _, part in PlotRenderer.dioramaParts(PlotState, state) do
		table.insert(parts, part)
	end
	return parts, state
end

-- The worst-case client view: all 14 pads owned at the largest state.
function PlotRenderer.worstCaseParts(PlotState: any): number
	local parts = PlotRenderer.padParts(PlotState, 1, PlotState.encode(PlotState.maximal()), 1)
	return #parts * PlotRenderer.Slots
end

-- ---------------------------------------------------------------- the client

local stepHandler: ((slot: number, owner: number, isOwner: boolean, anchor: BasePart) -> ())? = nil
local prompts: { ProximityPrompt } = {}

-- OT-188 registers the step-through here; the prompts turn on once a handler exists.
function PlotRenderer.setStepHandler(fn: (slot: number, owner: number, isOwner: boolean, anchor: BasePart) -> ())
	stepHandler = fn
	for _, prompt in prompts do
		if prompt.Parent then
			prompt.Enabled = true
		end
	end
end

local started = false

function PlotRenderer.start()
	if started then
		return
	end
	started = true
	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local PlotState = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PlotState")) :: any

	local world = workspace:WaitForChild("HubWorld", 60)
	local homestead = world and world:WaitForChild("Homestead", 60)
	local slotsFolder = homestead and homestead:WaitForChild("Slots", 60)
	if not slotsFolder then
		return -- no Homestead Isle in this place
	end
	local me = Players.LocalPlayer

	local root = Instance.new("Folder")
	root.Name = "RiftAnchors"
	root.Parent = workspace

	local SHAPES: { [string]: Enum.PartType } = {
		Ball = Enum.PartType.Ball,
		Cylinder = Enum.PartType.Cylinder,
	}
	local function makePart(spec: PartSpec, frame: CFrame, parent: Instance): BasePart
		local part: BasePart
		if spec.shape == "Wedge" then
			part = Instance.new("WedgePart")
		else
			local block = Instance.new("Part")
			local shape = SHAPES[spec.shape]
			if shape then
				block.Shape = shape
			end
			part = block
		end
		part.Name = spec.name
		part.Size = Vector3.new(spec.size.x, spec.size.y, spec.size.z)
		local r = spec.rot
		local turn = if r then CFrame.Angles(math.rad(r.x), math.rad(r.y), math.rad(r.z)) else CFrame.identity
		part.CFrame = frame * CFrame.new(spec.pos.x, spec.pos.y, spec.pos.z) * turn
		part.Anchored = true
		part.CanCollide = spec.collide == true
		part.CanTouch = false
		part.CanQuery = spec.prompt == true -- only the prompt anchor needs to be found
		part.CastShadow = false
		local okMat, material = pcall(function(): any
			return (Enum.Material :: any)[spec.material]
		end)
		part.Material = if okMat and material then material else Enum.Material.SmoothPlastic
		local okColor, color = pcall(Color3.fromHex, spec.color)
		part.Color = if okColor then color else Color3.fromRGB(128, 128, 128)
		part.Transparency = spec.transparency or 0
		part.Parent = parent
		return part
	end

	type Drawn = { key: string, model: Model }
	local drawn: { [number]: Drawn } = {}

	local function realmLabel(state: any, owner: number): string
		local realm = PlotState.RealmName[PlotState.RealmOf[state.theme]] or "Realm"
		if owner == me.UserId then
			return `Your Realm: {realm}`
		end
		local player = Players:GetPlayerByUserId(owner)
		return if player then `{player.DisplayName}'s Realm` else `A Rifter's Realm: {realm}`
	end

	local function refresh(slot: number, base: BasePart)
		local ownerValue = base:GetAttribute(PlotRenderer.OwnerAttribute)
		local owner = if type(ownerValue) == "number" then ownerValue else nil
		local stateText = base:GetAttribute(PlotState.Attribute)
		local key = `{owner or 0}|{if type(stateText) == "string" then stateText else ""}`
		local d = drawn[slot]
		if d and d.key == key then
			return -- unchanged: no rebuild
		end
		if d then
			d.model:Destroy()
			drawn[slot] = nil
		end
		local parts, state = PlotRenderer.padParts(PlotState, owner, stateText, slot)
		local model = Instance.new("Model")
		model.Name = string.format("Anchor_%02d", slot)
		-- plot-local +z faces the commons; the slot's Base faces it with local -z (OT-184)
		local frame = base.CFrame * CFrame.new(0, base.Size.Y / 2, 0) * CFrame.Angles(0, math.pi, 0)
		for _, spec in parts do
			local part = makePart(spec, frame, model)
			if spec.prompt and owner and state then
				local prompt = Instance.new("ProximityPrompt")
				prompt.Name = "RiftPrompt"
				local isOwner = owner == me.UserId
				prompt.ActionText = if isOwner then "Enter" else "Visit"
				prompt.ObjectText = realmLabel(state, owner)
				prompt.KeyboardKeyCode = Enum.KeyCode.E
				prompt.GamepadKeyCode = Enum.KeyCode.ButtonX -- Controls.PromptGamepadKey
				prompt.HoldDuration = 0.3
				prompt.MaxActivationDistance = 10
				prompt.RequiresLineOfSight = false
				prompt.Enabled = stepHandler ~= nil -- OT-188 turns the step-through on
				prompt.Triggered:Connect(function()
					local fn = stepHandler
					if fn then
						fn(slot, owner, isOwner, part)
					end
				end)
				prompt.Parent = part
				table.insert(prompts, prompt)
			end
		end
		model.Parent = root
		drawn[slot] = { key = key, model = model }
	end

	local function watch(m: Instance)
		local base = m:WaitForChild("Base", 10)
		local index = m:GetAttribute(PlotRenderer.SlotAttribute)
		if not (base and base:IsA("BasePart") and type(index) == "number") then
			return
		end
		local function update()
			local ok, err = (pcall :: any)(refresh, index, base)
			if not ok then
				warn(`[PlotRenderer] pad {index}: {err}`)
			end
		end
		base:GetAttributeChangedSignal(PlotRenderer.OwnerAttribute):Connect(update)
		base:GetAttributeChangedSignal(PlotState.Attribute):Connect(update)
		update()
	end

	slotsFolder.ChildAdded:Connect(function(m: Instance)
		task.spawn(watch, m)
	end)
	for _, m in slotsFolder:GetChildren() do
		task.spawn(watch, m)
	end
end

return PlotRenderer
