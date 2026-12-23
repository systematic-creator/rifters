--!strict
-- Run from repo root: lune run games/extract/tools/hub_budget.luau
-- Count the geometry players are delivered. Stage variants are counted from their
-- active descriptors plus OT-039's turf, persistent beacon, and plaque.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local GAME = "games/extract/"
local SHARED = GAME .. "shared/src/shared/"
local HUB = GAME .. "places/hub/"
local SERVER = HUB .. "src/server/"
local STAGES = SHARED .. "HubStageSpecs/"
local problems: { string } = {}

local function ensure(valid: boolean, message: string)
	if not valid then
		table.insert(problems, message)
	end
end

local function loadModule(path: string, env: { [string]: any }?): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end

type Counts = { parts: number, lights: number, emitters: number, transparent: number, neon: number }
local function counts(): Counts
	return { parts = 0, lights = 0, emitters = 0, transparent = 0, neon = 0 }
end

local function sum(x: Counts, y: Counts)
	x.parts += y.parts
	x.lights += y.lights
	x.emitters += y.emitters
	x.transparent += y.transparent
	x.neon += y.neon
end

local function maximum(x: Counts, y: Counts)
	x.parts = math.max(x.parts, y.parts)
	x.lights = math.max(x.lights, y.lights)
	x.emitters = math.max(x.emitters, y.emitters)
	x.transparent = math.max(x.transparent, y.transparent)
	x.neon = math.max(x.neon, y.neon)
end

local function show(name: string, c: Counts)
	print(string.format("%-29s %5d %6d %8d %11d %5d", name, c.parts, c.lights, c.emitters, c.transparent, c.neon))
end

local function measureRoot(root: any): Counts
	local c = counts()
	for _, i in root:GetDescendants() do
		if i:IsA("BasePart") then
			c.parts += 1
			c.neon += if i.Material == roblox.Enum.Material.Neon then 1 else 0
			-- Fully invisible anchors are counted as parts, not transparent render surfaces.
			c.transparent += if i.Material == roblox.Enum.Material.Glass
					or (i.Transparency > 0 and i.Transparency < 1)
				then 1
				else 0
			ensure(not (i:IsA("UnionOperation") or i:IsA("MeshPart")), i.Name .. ": only primitives")
		elseif i:IsA("Light") then
			c.lights += 1
			ensure(not i.Shadows, i.Name .. ": budgeted light must be shadowless")
		elseif i:IsA("ParticleEmitter") then
			c.emitters += 1
			ensure(i.Rate <= 15, i.Name .. ": emitter rate over 15")
		end
	end
	return c
end

-- Execute the actual island builder offline. Lune has Instances but not Roblox's
-- attribute-change signals; the adapter adds just those and keeps real geometry.
local function islandGeometry(worldRoot: any, registry: { any }): (any, (any, string, any) -> ())
	local originals: { [any]: any } = {}
	local listeners: { [any]: { [string]: { () -> () } } } = {}
	local function unwrap(value: any): any
		return originals[value] or value
	end
	local function setAttribute(value: any, name: string, attribute: any)
		local raw = unwrap(value)
		local before = raw:GetAttribute(name)
		raw:SetAttribute(name, attribute)
		if before ~= attribute and listeners[raw] then
			for _, callback in listeners[raw][name] or {} do
				callback()
			end
		end
	end
	local function new(class: string): any
		local raw = roblox.Instance.new(class)
		listeners[raw] = {}
		local proxy = setmetatable({}, {
			__index = function(_, key: string): any
				if key == "GetAttributeChangedSignal" then
					return function(_, name: string)
						local callbacks = listeners[raw][name] or {}
						listeners[raw][name] = callbacks
						return {
							Connect = function(_, callback: () -> ())
								table.insert(callbacks, callback)
								return {
									Disconnect = function()
										local at = table.find(callbacks, callback)
										if at then
											table.remove(callbacks, at)
										end
									end,
								}
							end,
						}
					end
				elseif key == "SetAttribute" then
					return setAttribute
				end
				local value = (raw :: any)[key]
				if type(value) == "function" then
					return function(_, ...: any)
						return value(raw, ...)
					end
				end
				return value
			end,
			__newindex = function(_, key: string, value: any)
				(raw :: any)[key] = unwrap(value)
			end,
		})
		originals[proxy] = raw
		return proxy
	end
	local function stageToken(name: string): any
		return {
			name = name,
			WaitForChild = function(_, child: string)
				return stageToken(child)
			end,
			FindFirstChild = function(_, child: string)
				return if fs.isFile(STAGES .. child .. ".luau") then stageToken(child) else nil
			end,
			IsA = function(_, class: string)
				return class == "ModuleScript"
			end,
		}
	end
	local deps = {
		FactionRegistry = {
			all = function()
				return registry
			end,
		},
		HubLayout = loadModule(SHARED .. "HubLayout.luau"),
		HubStageSchema = loadModule(SHARED .. "HubStageSchema.luau"),
		Strings = loadModule(SHARED .. "Strings.luau"),
	}
	local islandEnv = {
		game = {
			GetService = function(_, name: string)
				return stageToken(name)
			end,
		},
		require = function(t: any)
			local known = (deps :: any)[t.name]
			return known or loadModule(STAGES .. t.name .. ".luau")
		end,
		workspace = worldRoot,
		Instance = { new = new },
		CFrame = roblox.CFrame,
		Vector3 = roblox.Vector3,
		Color3 = roblox.Color3,
		UDim2 = roblox.UDim2,
		Enum = roblox.Enum,
		task = {
			delay = function(_, callback: () -> ())
				callback()
			end,
		},
		warn = print,
	}
	return unwrap(loadModule(SERVER .. "HubIslands.luau", islandEnv).build()), setAttribute
end

local function persistentParts(parent: any): number
	local count = 0
	for _, part in parent:GetDescendants() do
		if part:IsA("BasePart") then
			local node = part.Parent
			while node and node ~= parent do
				if node:IsA("Model") and node.ModelStreamingMode == roblox.Enum.ModelStreamingMode.Persistent then
					count += 1
					break
				end
				node = node.Parent
			end
		end
	end
	return count
end

-- H2 (OT-232): the groups of the new hub layout (hub.md section 7, approved Dec 15), built
-- behind the server flag Config.Hub.LayoutV2 (hub D6; off until the H14 switch). A group is
-- measured from its builders once their modules exist in the hub's server folder; until then it
-- reports "not built" and counts nothing. A builder exports build(parent: Instance): Instance?
-- and puts what it makes under `parent` (a returned root outside it is moved in). No group adds
-- a light (hub.md section 6). Caps are per group; a nil cap is not checked per group (the hub
-- totals still are). Provisional caps (no listing sets them yet) say so.
type Caps = { parts: number, lights: number, emitters: number, transparent: number?, neon: number? }
export type V2Group = { id: string, label: string, listing: string, modules: { string }, caps: Caps }
local V2_GROUPS: { V2Group } = {
	{
		id = "gate_ring",
		label = "Gate ring (H7)",
		listing = "OT-237",
		modules = { "HubGateways" },
		-- OT-147's caps for its five gates (250 parts, 5 transparent, 25 Neon), per gate, for 7
		caps = { parts = 350, lights = 0, emitters = 0, transparent = 7, neon = 35 },
	},
	{
		id = "seams",
		label = "Seams (H3)",
		listing = "OT-233",
		modules = { "HubSeams" },
		caps = { parts = 130, lights = 0, emitters = 0, neon = 40 }, -- H3: 130 parts, 40 Neon
	},
	{
		id = "districts",
		label = "Districts (H8, H10)",
		listing = "OT-238, OT-240",
		modules = { "HubLandmarks", "HubLockedWedges" },
		-- provisional: 5 landmark seeds of 8 parts (H8), the fog-line counters, and the locked
		-- wedge's opaque fog, silhouettes and blockers (H10); the two fog banks are the emitters
		caps = { parts = 160, lights = 0, emitters = 2, transparent = 0, neon = 10 },
	},
	{
		id = "researcher",
		label = "Researcher (H11)",
		listing = "OT-241",
		modules = { "HubResearcher" },
		caps = { parts = 60, lights = 0, emitters = 0, transparent = 2, neon = 4 }, -- provisional
	},
	{
		id = "homestead",
		label = "Homestead (H13)",
		listing = "OT-184",
		modules = { "HubHomestead" },
		caps = { parts = 200, lights = 0, emitters = 0 }, -- OT-184: 200 parts or fewer, 0 new lights
	},
}

-- The modules of a group that exist under `serverDir` (a path ending in "/").
local function v2Present(group: V2Group, serverDir: string): { string }
	local out = {}
	for _, name in group.modules do
		if fs.isFile(serverDir .. name .. ".luau") then
			table.insert(out, name)
		end
	end
	return out
end

-- Builds one group into a new Folder under `parent` with `load(name)`, which returns a builder
-- module. Returns the folder, or nil when no builder of the group exists yet.
local function v2Build(group: V2Group, serverDir: string, load: (string) -> any, parent: any): any?
	local present = v2Present(group, serverDir)
	if #present == 0 then
		return nil
	end
	local folder = roblox.Instance.new("Folder")
	folder.Name = "HubV2_" .. group.id
	folder.Parent = parent
	for _, name in present do
		local made = load(name).build(folder)
		if typeof(made) == "Instance" and not made:IsDescendantOf(folder) then
			made.Parent = folder
		end
	end
	return folder
end

-- Problems with a group's measured counts against its caps.
local function v2Check(group: V2Group, c: Counts): { string }
	local out = {}
	for _, key in { "parts", "lights", "emitters", "transparent", "neon" } do
		local cap = (group.caps :: any)[key]
		local value = (c :: any)[key]
		if cap ~= nil and value > cap then
			table.insert(out, `{group.label} exceeds {cap} {key}: {value}`)
		end
	end
	return out
end

-- HubDistricts (H1) with its MapList: the tools' fake DataModel cannot serve script.Parent.
local function loadDistricts(): any
	local mapList = loadModule(SHARED .. "MapList.luau")
	return loadModule(SHARED .. "HubDistricts.luau", {
		script = { Parent = { MapList = "MapList" } },
		require = function()
			return mapList
		end,
		table = table,
		math = math,
	})
end

-- The clipping scenes of the new layout: which of `points` (Vector3 positions) belong to the camp
-- core and to each wedge of `districts` (HubDistricts), measured from `centre`. A point within
-- `margin` studs of a seam or of the core's edge belongs to both sides, so an overlap across a
-- boundary is still found. Points past the district ring belong to no scene (Homestead Isle has
-- its own scenes, OT-184). Returns { [label] = { indices } } with "core" and the wedge ids.
local function v2Regions(points: { any }, districts: any, centre: any, margin: number): { [string]: { number } }
	local out: { [string]: { number } } = {}
	local function add(label: string, i: number)
		out[label] = out[label] or {}
		table.insert(out[label], i)
	end
	local inner, outer = districts.innerRadius, districts.outerRadius
	for i, p in points do
		local dx, dz = p.X - centre.X, p.Z - centre.Z
		local r = math.sqrt(dx * dx + dz * dz)
		if r < inner + margin then
			add("core", i)
		end
		if r >= inner - margin and r <= outer + margin then
			local angle = math.deg(math.atan2(dx, -dz)) % 360
			for _, w in districts.wedges do
				-- degrees outside the wedge's arc, as an arc length at this radius
				local half = ((w.endAngle - w.startAngle) % 360) / 2
				local off = math.abs(((angle - w.axis + 180) % 360) - 180) - half
				if off <= 0 or math.rad(off) * math.max(r, 1) <= margin then
					add(w.id, i)
				end
			end
		end
	end
	return out
end

if (...) == "module" then
	return {
		loadDistricts = loadDistricts,
		v2Regions = v2Regions,
		islandGeometry = islandGeometry,
		persistentParts = persistentParts,
		measureRoot = measureRoot,
		V2_GROUPS = V2_GROUPS,
		v2Present = v2Present,
		v2Build = v2Build,
		v2Check = v2Check,
	}
end

local factions: { any } = {}
local byId: { [string]: any } = {}
for _, file in fs.readDir(SHARED .. "Factions") do
	if string.sub(file, -5) == ".luau" then
		local row = loadModule(SHARED .. "Factions/" .. file)
		table.insert(factions, row)
		byId[row.id] = row
	end
end
table.sort(factions, function(a, b)
	return a.order < b.order
end)

local world = roblox.Instance.new("Folder")
local root = roblox.Instance.new("Folder")
root.Name, root.Parent = "HubWorld", world
local source: { [string]: string } = {
	HubLayout = SHARED .. "HubLayout.luau",
	HubTerrainShape = SHARED .. "HubTerrainShape.luau",
	MapList = SHARED .. "MapList.luau",
	Strings = SHARED .. "Strings.luau",
	FactionBooths = SERVER .. "FactionBooths.luau",
	GeneralStore = SERVER .. "GeneralStore.luau",
	HubContractBoard = SERVER .. "HubContractBoard.luau",
	HubSalvageBench = SERVER .. "HubSalvageBench.luau",
	HubSocial = SERVER .. "HubSocial.luau",
	HubTornIslands = SERVER .. "HubTornIslands.luau",
}
-- H2: the new layout's builders, once they exist
for _, group in V2_GROUPS do
	for _, name in v2Present(group, SERVER) do
		source[name] = SERVER .. name .. ".luau"
	end
end
local cache: { [string]: any } = { HubDistricts = loadDistricts() } -- H2: for the new builders
local function token(name: string): any
	local t: any = { name = name }
	t.WaitForChild = function(_, child)
		return token(child)
	end
	t.Parent = t
	return t
end
local env: { [string]: any } = {
	Instance = roblox.Instance,
	CFrame = roblox.CFrame,
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	Color3 = roblox.Color3,
	UDim = roblox.UDim,
	UDim2 = roblox.UDim2,
	Enum = roblox.Enum,
	Random = roblox.Random,
	ColorSequence = roblox.ColorSequence,
	NumberSequence = roblox.NumberSequence,
	NumberRange = roblox.NumberRange,
	workspace = world,
	math = math,
	table = table,
	string = string,
	tostring = tostring,
	tonumber = tonumber,
	type = type,
	typeof = typeof,
	assert = assert,
	game = {
		GetService = function(_, name)
			return token(name)
		end,
	},
	script = token("script"),
}
env.require = function(t: any): any
	local name = t.name
	if name == "FactionRegistry" then
		return {
			all = function()
				return factions
			end,
			get = function(id)
				return byId[id]
			end,
		}
	end
	if cache[name] == nil then
		cache[name] = loadModule(assert(source[name], "unmapped budget dependency: " .. tostring(name)), env)
	end
	return cache[name]
end

print("Group                         parts lights emitters transparent  neon")
loadModule(SERVER .. "HubWorld.luau", env).fill(root)
env.require(token("HubContractBoard")).build(root) -- OT-138: HubWorld.build adds it in the game
env.require(token("HubSalvageBench")).build(root) -- OT-178: HubWorld.build adds it in the game
local core = measureRoot(root)
show("Core hub", core)
ensure(core.lights <= 19, "Core hub exceeds its 19-light LOD reserve: " .. core.lights)
-- OT-138: the contract board (HubContractBoard), part of the core hub; its own caps.
local contractBoard = root:FindFirstChild("ContractBoard")
ensure(contractBoard ~= nil, "the contract board is missing from the hub")
if contractBoard then
	local board = measureRoot(contractBoard)
	show("  Contract board", board)
	ensure(board.parts <= 40, "Contract board exceeds 40 parts: " .. board.parts)
	ensure(board.lights == 0, "Contract board adds lights: " .. board.lights)
end
-- OT-178: the salvage bench (HubSalvageBench), part of the core hub; its own caps.
local salvageBench = root:FindFirstChild("SalvageBench")
ensure(salvageBench ~= nil, "the salvage bench is missing from the hub")
if salvageBench then
	local bench = measureRoot(salvageBench)
	show("  Salvage bench", bench)
	ensure(bench.parts <= 20, "Salvage bench exceeds 20 parts: " .. bench.parts)
	ensure(bench.lights == 0, "Salvage bench adds lights: " .. bench.lights)
end
local terrain = loadModule(SERVER .. "HubTerrain.luau", env)
local terrainRoot = roblox.Instance.new("Folder")
terrainRoot.Name = "HubTerrainFixtures"
terrain.buildPlaza(terrainRoot)
terrain.buildScenery(terrainRoot)
terrainRoot.Parent = world
local terrainC = measureRoot(terrainRoot)
show("Plaza and terrain props", terrainC)

local bridges = loadModule(SERVER .. "HubBridges.luau", env).build()
local bridgeC = measureRoot(bridges)
show("All bridges", bridgeC)
for _, model in bridges:GetChildren() do
	local one = measureRoot(model)
	ensure(one.parts <= 40, model.Name .. " exceeds 40 parts: " .. one.parts)
end
local beacon = loadModule(SERVER .. "HubBeacon.luau", env).build()
local beaconC = measureRoot(beacon)
show("Beacon", beaconC)
ensure(beaconC.parts <= 80, "Beacon exceeds 80 parts: " .. beaconC.parts)

-- OT-103: plaza and main-island props (HubDressing); its own caps, inside the 3,200 total.
local dressing = loadModule(SERVER .. "HubDressing.luau", env).build()
local dressingC = measureRoot(dressing)
show("Plaza dressing", dressingC)
ensure(dressingC.parts <= 220, "Plaza dressing exceeds 220 parts: " .. dressingC.parts)
ensure(dressingC.lights == 0, "Plaza dressing adds lights: " .. dressingC.lights)
ensure(dressingC.neon <= 10, "Plaza dressing exceeds 10 Neon parts: " .. dressingC.neon)
ensure(dressingC.transparent == 0, "Plaza dressing adds transparent parts: " .. dressingC.transparent)

local schema = loadModule(SHARED .. "HubStageSchema.luau")
local stageFive, steadyMax = counts(), counts()

local function descriptorCounts(parts: { any }): Counts
	local c = counts()
	for _, p in parts do
		c.parts += 1
		c.neon += if p.material == "Neon" then 1 else 0
		c.transparent += if p.material == "Glass"
				or (type(p.transparency) == "number" and p.transparency > 0 and p.transparency < 1)
			then 1
			else 0
		c.lights += if p.glow then 1 else 0
		c.emitters += if p.emitter then 1 else 0
	end
	return c
end

for _, faction in factions do
	local file = STAGES .. faction.id .. ".luau"
	if not fs.isFile(file) then
		file = STAGES .. "frontier.luau"
	end
	local spec = loadModule(file)
	local ok, err = schema.validate(spec, faction)
	ensure(ok, faction.id .. ": " .. table.concat(err, "; "))
	local active: { [string]: Counts } = {}
	local peak = counts()
	for stage = 1, 5 do
		for _, group in spec.groups do
			if stage == group.stage then
				local rendered = descriptorCounts(group.parts)
				active[group.id] = rendered
				show("  + " .. faction.id .. "/" .. group.id, rendered)
				for _, removed in group.remove or {} do
					active[removed] = nil
				end
			end
		end
		local current = counts()
		current.parts, current.neon = 3, 1 -- turf, plaque, far beacon
		for _, group in active do
			sum(current, group)
		end
		show(faction.id .. " stage " .. stage, current)
		local label = faction.id .. " stage " .. stage
		ensure(
			current.parts <= schema.Budgets[stage],
			string.format("%s: %d parts exceeds %d", label, current.parts, schema.Budgets[stage])
		)
		ensure(current.neon <= 40, label .. ": " .. current.neon .. " Neon parts exceeds 40")
		ensure(current.lights <= 12, label .. ": " .. current.lights .. " lights exceeds 12")
		ensure(current.emitters <= 6, label .. ": " .. current.emitters .. " emitters exceeds 6")
		maximum(peak, current)
		if stage == 5 then
			sum(stageFive, current)
		end
	end
	sum(steadyMax, peak)
end
show("All islands at stage 5", stageFive)
show("Peak steady-stage mix", steadyMax)

local function noExternalAssets(dir: string)
	for _, name in fs.readDir(dir) do
		local path = dir .. name
		if fs.isDir(path) then
			noExternalAssets(path .. "/")
		elseif string.sub(name, -5) == ".luau" then
			local code = string.lower(fs.readFile(path))
			ensure(not string.find(code, "rbxassetid", 1, true), path .. ": external asset id")
			ensure(not string.find(code, "http", 1, true), path .. ": external URL")
			ensure(not string.find(code, "unionoperation", 1, true), path .. ": union geometry")
		end
	end
end
noExternalAssets(HUB .. "src/")
noExternalAssets(STAGES)
noExternalAssets(SHARED .. "HubTornSpecs/")

local sky = fs.readFile(HUB .. "src/client/HubSkyFx.luau")
local _, emitters = string.gsub(sky, 'Instance%.new%("ParticleEmitter"%)', "")
local atmosphere = counts()
atmosphere.parts, atmosphere.emitters = 2, emitters -- sky anchors; only one is visible
show("Local sky FX", atmosphere)
-- Game Bible rev 12: the celestial bodies (client parts from Shared/HubCelestialSpec, plus
-- the two orbit pivots). Opaque or fully invisible only, no lights, one emitter.
local celestialSpec = loadModule(SHARED .. "HubCelestialSpec.luau")
local celestial = descriptorCounts(celestialSpec.allParts())
for _, p in celestialSpec.allParts() do
	ensure(p.transparency == nil or p.transparency == 1, p.name .. ": celestial part must not be see-through")
end
show("Celestial bodies", celestial)
ensure(celestial.parts <= celestialSpec.MaxParts, "Celestial parts exceed " .. celestialSpec.MaxParts)
ensure(celestial.lights == 0, "Celestial bodies must add no lights")
ensure(celestial.transparent == 0, "Celestial bodies must add no transparent parts")
ensure(celestial.emitters <= celestialSpec.MaxEmitters, "Celestial emitters exceed " .. celestialSpec.MaxEmitters)
local evolved = counts()
local evolvedFile = SHARED .. "HubEvolvedSpec.luau"
if fs.isFile(evolvedFile) then
	local spec = loadModule(evolvedFile)
	if type(spec) == "table" and type(spec.parts) == "table" and #spec.parts > 0 then
		evolved = descriptorCounts(spec.parts)
		show("Evolved descriptors", evolved)
		-- Owner decision (Dec 6, OT-045): 320, so all 60 crystal clusters fit (hub about 1,840 of 3,200).
		ensure(evolved.parts <= 320, "Evolved parts exceed 320: " .. evolved.parts)
		ensure(evolved.lights <= 8, "Evolved lights exceed 8: " .. evolved.lights)
		if type(spec.restyle) == "table" then
			-- existing bridge parts turned to Glass and Neon: their render cost, not new parts
			local restyled = descriptorCounts(spec.restyle)
			show("Evolved restyle (no parts)", restyled)
			evolved.transparent += restyled.transparent
			evolved.neon += restyled.neon
		end
	else
		ensure(false, "Evolved spec has landed in a different format; add its budget adapter before release.")
	end
else
	print("Evolved visuals: not implemented in this checkout; measurement pending OT-045.")
end
local tornSpecs: { [string]: any } = {}
local tornDir = SHARED .. "HubTornSpecs"
for _, file in fs.readDir(tornDir) do
	if string.sub(file, -5) == ".luau" then
		tornSpecs[string.sub(file, 1, -6)] = loadModule(tornDir .. "/" .. file)
	end
end
local HubTornIslands = env.require(token("HubTornIslands"))

islandGeometry(world, factions)
local tornTotal = counts()
for _, folder in HubTornIslands.build(root, tornSpecs) do
	local c = measureRoot(folder)
	local id = folder.Parent.Name
	show("  Torn " .. id, c)
	ensure(c.parts <= 90 and c.neon <= 6 and c.transparent <= 2, id .. ": torn island exceeds its render budget")
	ensure(
		c.lights == 0 and c.emitters <= (if id == "horror" then 1 else 0),
		id .. ": torn island has an unexpected light or emitter"
	)
	for _, inst in folder:GetDescendants() do
		if inst:IsA("BasePart") then
			ensure(
				inst.Anchored and not (inst.CanCollide or inst.CanTouch or inst.CanQuery),
				inst.Name .. ": solid torn decoration"
			)
		end
	end
	sum(tornTotal, c)
end
show("Torn islands", tornTotal)

-- OT-184: Homestead Isle ships in today's hub too (HubWorld.build adds it), so the steady total
-- counts it; the new layout's projection below counts it again in its own group.
local homesteadC = counts()
for _, group in V2_GROUPS do
	if group.id == "homestead" then
		local holder = roblox.Instance.new("Folder")
		local folder = v2Build(group, SERVER, function(name: string): any
			return env.require(token(name))
		end, holder)
		if folder then
			homesteadC = measureRoot(folder)
			show("Homestead Isle", homesteadC)
			for _, problem in v2Check(group, homesteadC) do
				ensure(false, problem)
			end
		end
		holder:Destroy()
	end
end

local total = counts()
for _, c in
	{
		core,
		terrainC,
		bridgeC,
		beaconC,
		dressingC,
		steadyMax,
		atmosphere,
		celestial,
		evolved,
		tornTotal,
		homesteadC,
	}
do
	sum(total, c)
end
show("Hub peak steady total", total)
ensure(total.parts <= 3200, "hub parts exceed 3200: " .. total.parts)
ensure(total.transparent <= 150, "hub transparency exceeds 150: " .. total.transparent)

-- H2 (OT-232): the new layout (Config.Hub.LayoutV2). Each group of hub.md section 7 from its
-- builders; the projected total is today's hub without the bridges and torn islands (H14
-- deletes them) plus the new groups, under the same 3,200 parts and 150 transparent.
local Config = loadModule(SHARED .. "Config.luau")
print(`Hub layout v2 (Config.Hub.LayoutV2 = {tostring(Config.Hub.LayoutV2)})`)
local v2Root = roblox.Instance.new("Folder")
v2Root.Name = "HubV2"
local v2Total = counts()
for _, group in V2_GROUPS do
	local folder = v2Build(group, SERVER, function(name: string): any
		return env.require(token(name))
	end, v2Root)
	if folder == nil then
		print(string.format("  %-27s not built (%s)", group.label, group.listing))
	else
		local c = measureRoot(folder)
		show("  " .. group.label, c)
		for _, problem in v2Check(group, c) do
			ensure(false, problem)
		end
		sum(v2Total, c)
	end
end
show("  New layout groups", v2Total)
local projected = counts()
for _, c in { core, terrainC, beaconC, dressingC, steadyMax, atmosphere, celestial, evolved, v2Total } do
	sum(projected, c)
end
show("Hub v2 projected total", projected)
ensure(projected.parts <= 3200, "hub v2 projected parts exceed 3200: " .. projected.parts)
ensure(projected.transparent <= 150, "hub v2 projected transparency exceeds 150: " .. projected.transparent)
v2Root:Destroy()

local persistentCount = persistentParts(world)
print(string.format("Persistent geometry (stage 1): %d parts", persistentCount))
ensure(persistentCount == #factions, "expected one persistent part per faction")
world:Destroy()
for _, problem in problems do
	print("FAIL " .. problem)
end
if #problems == 0 then
	print("hub budget OK")
end
process.exit(if #problems == 0 then 0 else 1)
