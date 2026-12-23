--!nonstrict
-- Encounter pacing simulation (t57u: "mobs and killers seem to be rarely seen").
-- Run from the repo root:
--   lune run games/extract/tools/encounter_sim.luau [maps=slasher_town,forest_cabin,dust_creek] [seeds=12] [horizon=300]
--   lune run games/extract/tools/encounter_sim.luau mode=duel [fights=400]   (OT-198 straight fights)
-- Builds each raid map against Lune's Instance API, then plays a typical raid: one squad
-- spawns at a raid spawn, loots the nearest 8 spots in turn (6 s each) and extracts. The REAL MobDirector,
-- MobRuntime, MobBrain, MobBehaviors, MobSteering, MobRules and KillerBrain run on a fake
-- world (fake rigs, straight-line movement, wall line of sight from the map's tall parts).
-- It reports, per map and flashlight state, when the first mob and the first killer are seen
-- and how many mobs the squad passes in the first 3 minutes. It exits non-zero if a pacing
-- target in docs/mobs.md section 13 is missed. Tests load this file with `("module")`.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local GAME = "games/extract"
local SHARED = GAME .. "/shared/src/shared/"
local SERVER = GAME .. "/shared/src/server/"
local v3 = roblox.Vector3

local Sim = {}

-- Pacing targets (docs/mobs.md section 13). A "sighting" is a threat within SightStuds of a
-- player with a clear line (a flashlight reaches further; the unlit case is the hard one).
Sim.SightStuds = 40
Sim.Targets = {
	killerMedianSeconds = 150, -- median first killer sighting
	killerP90Seconds = 220, -- nine raids in ten
	mobMedianSeconds = 60, -- median first mob sighting
	mobsPassedBy180 = 3, -- distinct mobs seen in the first 180 s (median)
}

local simEnv = {
	Instance = roblox.Instance,
	Vector3 = v3,
	Vector2 = roblox.Vector2,
	CFrame = roblox.CFrame,
	Color3 = roblox.Color3,
	BrickColor = roblox.BrickColor,
	UDim = roblox.UDim,
	UDim2 = roblox.UDim2,
	NumberRange = roblox.NumberRange,
	NumberSequence = roblox.NumberSequence,
	ColorSequence = roblox.ColorSequence,
	Enum = roblox.Enum,
	math = math,
	table = table,
	string = string,
	ipairs = ipairs,
	pairs = pairs,
	next = next,
	type = type,
	typeof = typeof,
	tostring = tostring,
	tonumber = tonumber,
	select = select,
	error = error,
	assert = assert,
	print = print,
	warn = print,
	setmetatable = setmetatable,
	pcall = pcall,
	os = os,
}

local function load(path: string, env: any?): any
	return luau.load(fs.readFile(path), { debugName = path, environment = env or simEnv })()
end

-- ---------------------------------------------------------------- map

export type Map = {
	id: string,
	manifest: any,
	spawns: { any },
	loot: { any },
	extracts: { any },
	killers: { any },
	mobs: { any },
	patrol: { any },
	walls: { any },
}

local function tagged(part: any, tag: string): boolean
	for _, t in part:GetTags() do
		if t == tag then
			return true
		end
	end
	return false
end

function Sim.loadMap(id: string): Map
	local dir = `{GAME}/places/maps/{id}/src/map/`
	local manifest = load(dir .. "Manifest.luau")
	local build = load(dir .. "Build.luau")
	local root = roblox.Instance.new("Folder")
	build(root, manifest)
	local map: Map = {
		id = id,
		manifest = manifest,
		spawns = {},
		loot = {},
		extracts = {},
		killers = {},
		mobs = {},
		patrol = {},
		walls = {},
	}
	local lists = {
		EX_RaidSpawn = map.spawns,
		EX_LootSpawn = map.loot,
		EX_Extract = map.extracts,
		EX_KillerSpawn = map.killers,
		EX_MobSpawn = map.mobs,
		EX_PatrolPoint = map.patrol,
	}
	for _, inst in root:GetDescendants() do
		if not inst:IsA("BasePart") then
			continue
		end
		local isMarker = false
		for tag, list in lists do
			if tagged(inst, tag) then
				isMarker = true
				local attrs = table.clone(inst:GetAttributes())
				table.insert(list, { pos = inst.CFrame.Position, attrs = attrs })
			end
		end
		local size = inst.Size
		local cf = inst.CFrame
		if not isMarker and inst.CanCollide and inst.Transparency < 0.9 and size.Y >= 4 and size.X * size.Z >= 1 then
			local ex = (
				math.abs(cf.RightVector.X) * size.X
				+ math.abs(cf.UpVector.X) * size.Y
				+ math.abs(cf.LookVector.X) * size.Z
			) / 2
			local ez = (
				math.abs(cf.RightVector.Z) * size.X
				+ math.abs(cf.UpVector.Z) * size.Y
				+ math.abs(cf.LookVector.Z) * size.Z
			) / 2
			table.insert(map.walls, {
				inv = cf:Inverse(),
				hx = size.X / 2,
				hz = size.Z / 2,
				bottom = cf.Position.Y - size.Y / 2,
				top = cf.Position.Y + size.Y / 2,
				minX = cf.Position.X - ex,
				maxX = cf.Position.X + ex,
				minZ = cf.Position.Z - ez,
				maxZ = cf.Position.Z + ez,
			})
		end
	end
	root:Destroy()
	return map
end

-- True when no tall wall lies between `a` and `b` (2D slab test in each wall's local frame).
local function clearLine(walls: { any }, a: any, b: any): boolean
	local lx, hx = math.min(a.X, b.X), math.max(a.X, b.X)
	local lz, hz = math.min(a.Z, b.Z), math.max(a.Z, b.Z)
	for _, w in walls do
		if w.maxX < lx or w.minX > hx or w.maxZ < lz or w.minZ > hz then
			continue
		end
		local pa, pb = w.inv:PointToWorldSpace(a), w.inv:PointToWorldSpace(b)
		local dx, dz = pb.X - pa.X, pb.Z - pa.Z
		local t0, t1 = 0, 1
		local blocked = true
		for _, axis in { { pa.X, dx, w.hx }, { pa.Z, dz, w.hz } } do
			local p, d, h = axis[1], axis[2], axis[3]
			if math.abs(d) < 1e-9 then
				if math.abs(p) > h then
					blocked = false
					break
				end
			else
				local ta, tb = (-h - p) / d, (h - p) / d
				if ta > tb then
					ta, tb = tb, ta
				end
				t0, t1 = math.max(t0, ta), math.min(t1, tb)
				if t0 > t1 then
					blocked = false
					break
				end
			end
		end
		if blocked then
			local y = a.Y + (b.Y - a.Y) * (t0 + t1) / 2
			if y >= w.bottom - 0.5 and y <= w.top + 0.5 then
				return false
			end
		end
	end
	return true
end
Sim.clearLine = clearLine

-- ---------------------------------------------------------------- world

local function flat(a: any, b: any): number
	return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
end

local function newRng(seed: number): () -> number
	local s = (seed * 2654435761 + 12345) % 2147483648
	return function()
		s = (s * 1103515245 + 12345) % 2147483648
		return s / 2147483648
	end
end

local Config = load(SHARED .. "Config.luau")
local ItemDb = load(SHARED .. "ItemDb.luau")
local Weighted = load(SHARED .. "Weighted.luau")
local Inventory = load(SHARED .. "Inventory.luau")
local KillerBrain = load(SHARED .. "KillerBrain.luau")
local KillerPressure = load(SHARED .. "KillerPressure.luau")
local pureEnv = table.clone(simEnv)
pureEnv.script = { Parent = { Weighted = "Weighted" } }
pureEnv.require = function()
	return Weighted
end
local MobRules = load(SHARED .. "MobRules.luau", pureEnv)
local MobCreditEnv = table.clone(simEnv)
MobCreditEnv.script = { Parent = { MobRules = "MobRules" } }
MobCreditEnv.require = function()
	return MobRules
end
local MobCredit = load(SHARED .. "MobCredit.luau", MobCreditEnv)
local MobBrain = load(SHARED .. "MobBrain.luau")

local mobData: { [string]: any } = {}
for _, name in fs.readDir(SHARED .. "Mobs") do
	local id = string.gsub(name, "%.luau$", "")
	mobData[id] = load(SHARED .. "Mobs/" .. name)
end
local killerData: { [string]: any } = {}
for _, name in fs.readDir(SHARED .. "Killers") do
	local id = string.gsub(name, "%.luau$", "")
	killerData[id] = load(SHARED .. "Killers/" .. name)
end

export type Result = {
	map: string,
	lit: boolean,
	killerFirst: number?, -- seconds of the first killer sighting
	mobFirst: number?,
	mobsBy180: number,
	killersBy180: number,
	aliveSamples: { number },
	totalSpawned: number,
	directorErrors: number,
	killerInfo: string?,
}

-- One raid. opts: seed, lit, players, horizon, killerPressure (module or nil).
function Sim.run(
	map: Map,
	opts: { seed: number, lit: boolean, players: number?, horizon: number?, pressure: boolean? }
): Result
	local rng = newRng(opts.seed)
	local horizon = opts.horizon or 300
	local dt = Config.Mobs.StepSeconds
	local clock = 0
	local lit: { [any]: boolean } = {}
	local noiseEvents: { any } = {}
	local Noise = {
		emit = function(position: any, radius: number, kind: string)
			table.insert(noiseEvents, { position = position, radius = radius, kind = kind, at = clock })
			while #noiseEvents > 0 and noiseEvents[1].at < clock - 3 do
				table.remove(noiseEvents, 1)
			end
		end,
		heardAt = function(position: any, since: number, hearing: number?)
			local best, bestScore = nil, 0
			for _, e in noiseEvents do
				if e.at >= since then
					local d = (e.position - position).Magnitude
					local reach = e.radius * (hearing or 1)
					if d <= reach and reach - d > bestScore then
						best, bestScore = e, reach - d
					end
				end
			end
			return best
		end,
	}

	-- players -------------------------------------------------------
	local squad: { any } = {}
	local spawn = map.spawns[math.floor(rng() * #map.spawns) + 1]
	for i = 1, opts.players or 1 do
		local character = roblox.Instance.new("Model")
		local rootPart = roblox.Instance.new("Part")
		rootPart.Name = "HumanoidRootPart"
		rootPart.Position = spawn.pos + v3.new((i - 1) * 3, 0, 0)
		rootPart.Parent = character
		local hum = roblox.Instance.new("Humanoid")
		hum.Health = 100
		hum.Parent = character
		local fakeHum = { Health = 100, Died = {} }
		function fakeHum.Died.Once(_, _fn) end
		-- Lune's Model has no GetPivot / PivotTo: a thin wrapper keeps MobEffects.knockback working
		local wrapper = {
			FindFirstChild = function(_, name: string)
				return character:FindFirstChild(name)
			end,
			FindFirstChildOfClass = function(_, class: string)
				return character:FindFirstChildOfClass(class)
			end,
			GetPivot = function()
				return roblox.CFrame.new(rootPart.Position)
			end,
			PivotTo = function() end, -- knockback is ignored: the scripted route keeps walking
		}
		local p = { UserId = 1000 + i, Character = wrapper, root = rootPart, fakeHum = fakeHum }
		p.pos = rootPart.Position
		p.facing = v3.new(0, 0, 1)
		p.route = {}
		p.dwell = 0
		p.stepAt = 0
		lit[p] = opts.lit
		table.insert(squad, p)
	end
	-- a typical route: the squad loots what is near it. From the spawn it visits the nearest
	-- unvisited spot (one time in three the second nearest, for variety), eight spots in all,
	-- then walks to the nearest extract.
	do
		local pool = table.clone(map.loot)
		local at = spawn.pos
		local route = {}
		for _ = 1, math.min(8, #pool) do
			table.sort(pool, function(x, y)
				return flat(x.pos, at) < flat(y.pos, at)
			end)
			local pick = if #pool > 1 and rng() < 0.33 then 2 else 1
			local l = table.remove(pool, pick)
			table.insert(route, { pos = l.pos, loot = true })
			at = l.pos
		end
		local be, bd = map.extracts[1], math.huge
		for _, e in map.extracts do
			local d = flat(e.pos, at)
			if d < bd then
				be, bd = e, d
			end
		end
		table.insert(route, { pos = be.pos, loot = false })
		for _, p in squad do
			p.route = table.clone(route)
		end
	end

	-- mobs: the real director on a fake world ----------------------
	local directorErrors = 0
	local made: { any } = {}
	local pathService = {
		CreatePath = function()
			return {
				Status = roblox.Enum.PathStatus.Success,
				ComputeAsync = function() end,
				GetWaypoints = function()
					return {}
				end,
			}
		end,
	}
	local deps: { [any]: any } = {
		Config = Config,
		Inventory = Inventory,
		ItemDb = ItemDb,
		MobRules = MobRules,
		MobCredit = MobCredit,
		Weighted = Weighted,
		MobBrain = MobBrain,
		MobRegistry = {
			get = function(id: any)
				return mobData[id]
			end,
		},
		Zones = {
			rootOf = function(p: any)
				return p.root
			end,
			humanoidOf = function(p: any)
				return p.fakeHum
			end,
		},
		AntiCheat = { allowTeleport = function() end, flag = function() end },
		Movement = { slow = function() end },
		Flashlight = {
			isOn = function(p: any): boolean
				return lit[p] == true
			end,
			drain = function() end,
		},
		Noise = Noise,
		LootSpawner = { createPickup = function() end },
		Remotes = { fire = function() end },
	}
	for id in
		{ pack_thief = 1, shambler = 1, ambusher = 1, drifter = 1, guard = 1, circler = 1 } :: { [string]: number }
	do
		deps["MobBehaviors/" .. id] = load(SHARED .. "MobBehaviors/" .. id .. ".luau")
	end
	local sharedFolder = {
		WaitForChild = function(_, key: string)
			if key == "MobBehaviors" then
				return {
					WaitForChild = function(_, id: string)
						return "MobBehaviors/" .. id
					end,
				}
			end
			return key
		end,
	}
	local env = table.clone(simEnv)
	env.game = {
		GetService = function(_, name: string)
			if name == "PathfindingService" then
				return pathService
			end
			return {
				WaitForChild = function()
					return sharedFolder
				end,
			}
		end,
	}
	env.workspace = {
		Raycast = function()
			return nil
		end,
	}
	env.script = {
		Parent = {
			AntiCheat = "AntiCheat",
			Flashlight = "Flashlight",
			Movement = "Movement",
			Zones = "Zones",
			Noise = "Noise",
			MobEffects = "MobEffects",
			MobRuntime = "MobRuntime",
			MobSteering = "MobSteering",
			LootSpawner = "LootSpawner",
			Remotes = "Remotes",
		},
	}
	env.require = function(key: any)
		return deps[key] or error("unexpected require " .. tostring(key))
	end
	env.RaycastParams = {
		new = function()
			return {}
		end,
	}
	env.Random = {
		new = function()
			return {
				NextNumber = function()
					return rng()
				end,
			}
		end,
	}
	deps.MobEffects = load(SERVER .. "MobEffects.luau", env)
	local Runtime = load(SERVER .. "MobRuntime.luau", env)
	deps.MobSteering = load(SERVER .. "MobSteering.luau", env)
	local world = roblox.Instance.new("Folder")
	deps.MobRuntime = setmetatable({
		spawn = function(o: any): any
			local model = roblox.Instance.new("Model")
			local rp = roblox.Instance.new("Part")
			rp.Name, rp.Position, rp.Parent = "HumanoidRootPart", o.position, model
			for _, x in { -1, 1 } do
				local eye = roblox.Instance.new("Part")
				eye.Name, eye.Parent = "Eye" .. x, model
			end
			model.Parent = o.worldFolder
			local uid = #made + 1
			model:SetAttribute("MobUid", uid)
			local mob: { [string]: any } = {
				uid = uid,
				id = o.data.id,
				data = o.data,
				model = model,
				root = rp,
				home = o.position,
				humanoid = { WalkSpeed = 0 },
				dormant = false,
				staggerUntil = -math.huge,
				carrying = false,
				carriedItem = nil,
				damageByUserId = {},
				spawnedAt = clock,
				dead = false,
				pos = o.position,
			}
			mob.humanoid.MoveTo = function(_, goal: any)
				mob.goal = goal
			end
			mob.isAlive = function()
				return not mob.dead and model.Parent ~= nil
			end
			mob.despawn = function()
				model.Parent = nil
			end
			table.insert(made, mob)
			return mob
		end,
	}, { __index = Runtime })
	local Director = load(SERVER .. "MobDirector.luau", env)
	local markerParts = {}
	for _, m in map.mobs do
		local part = roblox.Instance.new("Part")
		part.Position = m.pos
		for k, value in m.attrs do
			part:SetAttribute(k, value)
		end
		table.insert(markerParts, part)
	end
	local director = Director.start({
		manifest = map.manifest,
		markers = { mobs = markerParts },
		alivePlayers = function()
			return squad
		end,
		worldFolder = world,
		isActive = function()
			return true
		end,
		damagePlayerByMob = function() end,
	}, {
		manual = true,
		now = function()
			return clock
		end,
		random = rng,
		visible = function(from: any, to: any): boolean
			return clearLine(map.walls, from, to)
		end,
	})

	-- killers: the real KillerBrain, straight-line movement ---------
	local killers: { any } = {}
	-- mirrors RaidManager: spawn i of an entry goes to the i-th marker that allows it
	for _, entry in map.manifest.killers do
		local data = killerData[entry.archetype]
		local allowed = {}
		for _, s in map.killers do
			if s.attrs.Killer == nil or s.attrs.Killer == entry.archetype then
				table.insert(allowed, s)
			end
		end
		for i = 1, (entry.count or 1) do
			local s = allowed[((i - 1) % math.max(1, #allowed)) + 1]
			if data and s then
				local home, attrs = s.pos, s.attrs
				local radius = if type(attrs.TerritoryRadius) == "number"
					then attrs.TerritoryRadius
					else data.territory.radius
				local points = {}
				for _, p in map.patrol do
					if (p.pos - home).Magnitude <= radius then
						table.insert(points, p.pos)
					end
				end
				table.insert(killers, {
					data = data,
					home = home,
					radius = radius,
					points = points,
					pos = home,
					heading = v3.new(0, 0, -1),
					brain = KillerBrain.new(data, rng),
					lastHeard = 0,
					seenCount = {},
				})
			end
		end
	end
	local pressureOn = opts.pressure ~= false
	local pressure = KillerPressure.new(rng, Config.Pressure)

	-- loop ----------------------------------------------------------
	local result: Result = {
		map = map.id,
		lit = opts.lit,
		killerFirst = nil,
		mobFirst = nil,
		mobsBy180 = 0,
		killersBy180 = 0,
		aliveSamples = {},
		totalSpawned = 0,
		directorErrors = 0,
	}
	local mobsSeen: { [number]: number } = {}
	local killersSeen: { [number]: number } = {}
	local ticks = math.floor(horizon / dt)
	for tick = 1, ticks do
		clock = tick * dt
		-- players walk their route
		for _, p in squad do
			local target = p.route[1]
			if target then
				if p.dwell > 0 then
					p.dwell -= dt
					if p.dwell <= 0 and target.loot then
						Noise.emit(p.pos, 20, "loot")
						table.remove(p.route, 1)
					end
				else
					local delta = v3.new(target.pos.X - p.pos.X, 0, target.pos.Z - p.pos.Z)
					if delta.Magnitude < 2 then
						if target.loot then
							p.dwell = 6
						else
							table.remove(p.route, 1)
						end
					else
						local sprint = (tick // 60) % 4 == 3 -- about a quarter of the time
						local speed = if sprint then Config.SprintSpeed else Config.WalkSpeed
						p.facing = delta.Unit
						p.pos += delta.Unit * math.min(speed * dt, delta.Magnitude)
						if clock >= p.stepAt then
							p.stepAt = clock + 0.5
							Noise.emit(p.pos, if sprint then 45 else 14, if sprint then "sprint" else "step")
						end
					end
				end
				p.root.Position = p.pos
			end
		end
		-- killer pressure, once a second, exactly as RaidManager runs it
		if pressureOn and tick % 5 == 0 and #killers > 0 then
			local views, positions = {}, {}
			for i, k in killers do
				views[i] = {
					pos = k.pos,
					home = k.home,
					radius = k.radius,
					reach = k.radius * k.data.territory.leash,
					state = k.brain.state,
					present = true,
				}
			end
			for _, p in squad do
				table.insert(positions, p.pos)
			end
			local order = KillerPressure.step(pressure, clock, views, positions, rng, Config.Pressure)
			if order then
				KillerBrain.lure(killers[order.index].brain, order.goal, clock)
			end
		end
		-- mobs
		local ok, err = pcall(director.step)
		if not ok then
			directorErrors += 1
			if directorErrors == 1 then
				warn(`director error in {map.id} seed {opts.seed} at {clock}s: {err}`)
			end
		end
		for _, mob in made do
			if mob.isAlive() then
				local goal = mob.goal
				local speed = mob.humanoid.WalkSpeed
				local at = mob.root.Position
				if goal and speed > 0 then
					local delta = v3.new(goal.X - at.X, 0, goal.Z - at.Z)
					if delta.Magnitude > 0.5 then
						mob.root.Position = at + delta.Unit * math.min(speed * dt, delta.Magnitude)
					end
				end
				for _, p in squad do
					local d = flat(mob.root.Position, p.pos)
					if
						d <= Sim.SightStuds
						and clearLine(map.walls, mob.root.Position + v3.new(0, 2, 0), p.pos + v3.new(0, 2, 0))
					then
						if not mobsSeen[mob.uid] then
							mobsSeen[mob.uid] = clock
							result.mobFirst = result.mobFirst or clock
						end
					end
				end
			end
		end
		-- killers
		for index, k in killers do
			local visible = {}
			local cosHalf = math.cos(math.rad(k.data.senses.fov / 2))
			for _, p in squad do
				local delta = v3.new(p.pos.X - k.pos.X, 0, p.pos.Z - k.pos.Z)
				local dist = delta.Magnitude
				local range = if lit[p] then k.data.senses.sightLit else k.data.senses.sightDark
				local seesPlayer = dist <= k.data.senses.close
				if not seesPlayer and dist <= range then
					local inCone = dist < 0.01 or k.heading:Dot(delta.Unit) >= cosHalf
					seesPlayer = inCone and clearLine(map.walls, k.pos + v3.new(0, 5, 0), p.pos + v3.new(0, 2, 0))
				end
				if seesPlayer then
					table.insert(
						visible,
						{ id = p.UserId, pos = p.pos, dist = dist, watching = false, sprinting = false }
					)
				end
				-- the squad's own sighting of the killer (what the owner experiences)
				if
					dist <= (if lit[p] then math.max(Sim.SightStuds, 60) else Sim.SightStuds)
					and clearLine(map.walls, k.pos + v3.new(0, 5, 0), p.pos + v3.new(0, 2, 0))
				then
					if not killersSeen[index] then
						killersSeen[index] = clock
						if not result.killerFirst then
							result.killerInfo = string.format(
								"%s at %.0fs: killer (%.0f,%.0f) state %s, player (%.0f,%.0f), dist %.0f",
								k.data.id,
								clock,
								k.pos.X,
								k.pos.Z,
								k.brain.state,
								p.pos.X,
								p.pos.Z,
								dist
							)
						end
						result.killerFirst = result.killerFirst or clock
					end
				end
			end
			local heard = Noise.heardAt(k.pos, k.lastHeard, k.data.senses.hearing)
			k.lastHeard = clock
			local intent = KillerBrain.step(k.brain, {
				now = clock,
				dt = dt,
				pos = k.pos,
				home = k.home,
				radius = k.radius,
				wanderPoints = k.points,
				visible = visible,
				heard = if heard then heard.position else nil,
				stunned = false,
			})
			if intent.moveTo and intent.speed > 0 then
				local delta = v3.new(intent.moveTo.X - k.pos.X, 0, intent.moveTo.Z - k.pos.Z)
				if delta.Magnitude > 0.5 then
					k.heading = delta.Unit
					k.pos += delta.Unit * math.min(intent.speed * dt, delta.Magnitude)
				end
			elseif intent.faceTo then
				local delta = v3.new(intent.faceTo.X - k.pos.X, 0, intent.faceTo.Z - k.pos.Z)
				if delta.Magnitude > 0.5 then
					k.heading = delta.Unit
				end
			end
		end
		if tick % 25 == 0 then
			table.insert(result.aliveSamples, director.stats().alive)
		end
		if clock == 180 or (tick == math.floor(180 / dt)) then
			for _ in mobsSeen do
				result.mobsBy180 += 1
			end
			for _ in killersSeen do
				result.killersBy180 += 1
			end
		end
	end
	result.totalSpawned = director.stats().total
	result.directorErrors = directorErrors
	director.stop()
	world:Destroy()
	return result
end

local function percentile(list: { number }, q: number, missing: number): number
	local sorted = table.clone(list)
	table.sort(sorted)
	if #sorted == 0 then
		return missing
	end
	return sorted[math.clamp(math.ceil(q * #sorted), 1, #sorted)]
end

export type Summary = {
	map: string,
	lit: boolean,
	runs: number,
	killerMedian: number,
	killerP90: number,
	killerNever: number,
	mobMedian: number,
	mobNever: number,
	mobsBy180Median: number,
	killersBy180Mean: number,
	aliveMean: number,
	spawnedMean: number,
	errors: number,
}

function Sim.summarize(results: { Result }, horizon: number): Summary
	local kf, mf, mb = {}, {}, {}
	local summary: Summary = {
		map = results[1].map,
		lit = results[1].lit,
		runs = #results,
		killerMedian = 0,
		killerP90 = 0,
		killerNever = 0,
		mobMedian = 0,
		mobNever = 0,
		mobsBy180Median = 0,
		killersBy180Mean = 0,
		aliveMean = 0,
		spawnedMean = 0,
		errors = 0,
	}
	local aliveSum, aliveN, kbSum, spawnedSum = 0, 0, 0, 0
	for _, r in results do
		-- a raid that never sees one counts as the horizon for the percentile
		table.insert(kf, r.killerFirst or horizon * 2)
		table.insert(mf, r.mobFirst or horizon * 2)
		summary.killerNever += if r.killerFirst then 0 else 1
		summary.mobNever += if r.mobFirst then 0 else 1
		table.insert(mb, r.mobsBy180)
		kbSum += r.killersBy180
		spawnedSum += r.totalSpawned
		for _, a in r.aliveSamples do
			aliveSum += a
			aliveN += 1
		end
		summary.errors += r.directorErrors
	end
	summary.killerMedian = percentile(kf, 0.5, horizon * 2)
	summary.killerP90 = percentile(kf, 0.9, horizon * 2)
	summary.mobMedian = percentile(mf, 0.5, horizon * 2)
	summary.mobsBy180Median = percentile(mb, 0.5, 0)
	summary.killersBy180Mean = kbSum / #results
	summary.aliveMean = aliveSum / math.max(1, aliveN)
	summary.spawnedMean = spawnedSum / #results
	return summary
end

function Sim.meetsTargets(s: Summary): { string }
	local t = Sim.Targets
	local problems = {}
	if s.killerMedian > t.killerMedianSeconds then
		table.insert(problems, `killer median {s.killerMedian}s > {t.killerMedianSeconds}s`)
	end
	if s.killerP90 > t.killerP90Seconds then
		table.insert(problems, `killer p90 {s.killerP90}s > {t.killerP90Seconds}s`)
	end
	if s.mobMedian > t.mobMedianSeconds then
		table.insert(problems, `mob median {s.mobMedian}s > {t.mobMedianSeconds}s`)
	end
	if s.mobsBy180Median < t.mobsPassedBy180 then
		table.insert(problems, `mobs seen by 180 s {s.mobsBy180Median} < {t.mobsPassedBy180}`)
	end
	if s.errors > 0 then
		table.insert(problems, `director errors {s.errors}`)
	end
	return problems
end

-- ---------------------------------------------------------------- duels (OT-198)
--
-- Straight fights (docs/enemy_levels.md section 8): the player stands and trades blows with a
-- killer: no dodging, doors, darkness or squad. The killer is the REAL levelled archetype
-- (KillerSchema.levelled at its level, as KillerAI does) on the REAL knockout loop
-- (KillerKnockout: each bar emptied is a knockout, the killer revives buffed after
-- KnockoutSeconds; the fourth bar finishes it). The player WINS only by finishing the killer
-- before going down; a knockout alone is not a win ("knockouts stay possible at every level").
--
-- The maxed-for-band player is an upper bound on any player of that level:
--   * every combined cap in progression.md section 3.2 reached: melee damage +15 %, max
--     health +15 (115), damage taken from killers -10 %; plus a Ward (absorb the first 15);
--   * the best weapon available at that level: every catalog weapon as a legendary of item
--     level min(50, level + 20) (the top of the killer finish-loot band), the most damage per
--     second wins, after MaxWeaponDamage; durability is ignored (a fresh copy is always to hand);
--   * the outgrown edge (section 6.1) above the band: dealt x (1 + edge), taken x (1 - edge),
--     never below 60 % of the un-edged hit.
-- The killer's level is drawn uniformly from the band for every duel. Basic attacks only (its
-- abilities are movement and traps, not part of a stand-up fight). Hits land with
-- DuelPlayerAccuracy and DuelKillerAccuracy; each swing waits up to DuelReaction extra.
Sim.DuelTargets = { inBand = 0.90, plus10 = 0.75, plus20 = 0.60 }
Sim.DuelFights = 400 -- duels per row
Sim.DuelPlayerAccuracy = 0.85
Sim.DuelKillerAccuracy = 0.90
Sim.DuelReaction = 0.15 -- seconds, uniform 0 to this, before each swing
Sim.DuelMaxSeconds = 300 -- a duel still going after this is a loss (the killer regenerates)
Sim.DuelDt = 0.05
Sim.DuelPlayer = { baseHealth = 100, healthCap = 15, meleeCap = 0.15, takenCap = 0.10, ward = 15 }
Sim.DuelMaxPlayerLevel = 50
Sim.DuelTiers = { 1, 2, 3, 4, 5, 6 }

local duelData: any = nil
function Sim.duelData(): any
	if duelData then
		return duelData
	end
	local envWithConfig = table.clone(simEnv)
	envWithConfig.script = { Parent = { Config = Config } }
	envWithConfig.require = function(m: any): any
		return m
	end
	local ids: { string } = {}
	local archetypes: { [string]: any } = {}
	for _, file in fs.readDir(SHARED .. "Killers") do
		if string.sub(file, -5) == ".luau" then
			local k = load(SHARED .. "Killers/" .. file)
			if type(k) == "table" and type(k.id) == "string" then
				archetypes[k.id] = k
				table.insert(ids, k.id)
			end
		end
	end
	table.sort(ids)
	duelData = {
		Config = Config,
		KillerSchema = load(SHARED .. "KillerSchema.luau"),
		KillerKnockout = load(SHARED .. "KillerKnockout.luau"),
		EnemyLevel = load(SHARED .. "EnemyLevel.luau", envWithConfig),
		LevelBands = load(SHARED .. "LevelBands.luau", envWithConfig),
		WeaponAffix = load(SHARED .. "WeaponAffix.luau"),
		Weapons = load(SHARED .. "Weapons.luau"),
		ids = ids,
		archetypes = archetypes,
	}
	return duelData
end

-- The maxed-for-band player at `level`, `d` levels above the band's max (edge from d).
function Sim.duelPlayer(level: number, d: number, data: any): any
	local cfg = data.Config
	local P = Sim.DuelPlayer
	local itemLevel = math.min(cfg.WeaponAffix.MaxLevel or 50, level + 20)
	local best, bestDps = nil, -1
	local ids = {}
	for id in data.Weapons do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ids do
		local st = data.WeaponAffix.stats(
			{ id = id, rarity = "legendary", level = itemLevel, prefixes = {} },
			data.Weapons,
			cfg.WeaponAffix
		)
		local dps = st.damage / st.swingTime
		if dps > bestDps then
			best, bestDps = { id = id, damage = st.damage, swingTime = st.swingTime, stun = st.stun }, dps
		end
	end
	local edge = data.EnemyLevel.edge(d)
	return {
		level = level,
		d = d,
		edge = edge,
		weapon = best,
		maxHealth = P.baseHealth + P.healthCap,
		hit = best.damage * (1 + P.meleeCap) * (1 + edge),
		takenMult = math.max(0.6, (1 - P.takenCap) * (1 - edge)),
		ward = P.ward,
	}
end

-- One straight fight. Returns (won, knockouts, seconds).
function Sim.duel(
	player: any,
	archetype: any,
	killerLevel: number,
	rng: () -> number,
	data: any
): (boolean, number, number)
	local cfg = data.Config
	local KS, KK = data.KillerSchema, data.KillerKnockout
	local k = KS.levelled(archetype, KS.levelScale(archetype, killerLevel, cfg.Enemy), cfg.Enemy.KillerHitCap)
	local life = KK.newLife(k.toughness, k.movement, k.attacks, cfg.Knockout, 0)
	local hp, ward = player.maxHealth, player.ward
	local now, dt = 0, Sim.DuelDt
	local nextSwing = rng() * Sim.DuelReaction
	local stunnedUntil, immuneUntil = 0, 0
	local ready: { [number]: number } = {}
	local pending: any = nil -- { at, attack } a windup in progress
	local busyUntil = 0.3 -- the killer closes in first
	while now < Sim.DuelMaxSeconds do
		now += dt
		local event = KK.tick(life, dt, now, cfg.Knockout)
		if event == "revived" then
			pending, busyUntil = nil, now + 0.3
		end
		local harmless = KK.isHarmless(life, now)
		-- the player swings whenever the killer can be hit
		if not harmless and now >= nextSwing then
			nextSwing = now + player.weapon.swingTime + rng() * Sim.DuelReaction
			if rng() < Sim.DuelPlayerAccuracy then
				life.health -= player.hit
				local t = life.toughness
				if now >= immuneUntil and type(t.stunThreshold) == "number" then
					life.stun += player.weapon.stun
					if life.stun >= t.stunThreshold then
						life.stun = 0
						stunnedUntil = now + (t.stunSeconds or 0)
						immuneUntil = stunnedUntil + (t.stunImmunitySeconds or 0)
						pending = nil -- a stun breaks the windup
					end
				end
				if life.health <= 0 then
					local r = KK.onBarEmpty(life, now, cfg.Knockout)
					pending = nil
					if r == "dead" then
						return true, life.knockouts, now
					end
				end
			end
		end
		harmless = KK.isHarmless(life, now)
		-- the killer attacks when it is up, not stunned and not mid-swing
		if not harmless and now >= stunnedUntil then
			if pending and now >= pending.at then
				local a = pending.attack
				pending = nil
				if rng() < Sim.DuelKillerAccuracy then
					local dmg = math.max(a.damage * player.takenMult, 0)
					local absorbed = math.min(ward, dmg)
					ward -= absorbed
					hp -= dmg - absorbed
					if hp <= 0 then
						return false, life.knockouts, now
					end
				end
			elseif not pending and now >= busyUntil then
				local usable = {}
				for i, a in life.attacks do
					if type(a.damage) == "number" and a.damage > 0 and now >= (ready[i] or 0) then
						table.insert(usable, i)
					end
				end
				if #usable > 0 then
					local i = usable[1 + math.floor(rng() * #usable)]
					local a = life.attacks[i]
					pending = { at = now + a.windup, attack = a }
					busyUntil = now + a.windup + a.recovery
					ready[i] = now + math.max(a.cooldown or 0, a.windup + a.recovery)
				end
			end
		end
	end
	return false, life.knockouts, now
end

-- Every killer at every tier's band: rows for a player at band min and band max (in the band),
-- and at band max + 10 and + 20 (outgrown). Returns the rows and the target misses.
function Sim.duels(opts: any?): ({ any }, { string })
	local o = opts or {}
	local data = Sim.duelData()
	local fights = o.fights or Sim.DuelFights
	local rows, misses = {}, {}
	local cases = {
		{ name = "band min", offset = "min", target = Sim.DuelTargets.inBand },
		{ name = "band max", offset = 0, target = Sim.DuelTargets.inBand },
		{ name = "max +10", offset = 10, target = Sim.DuelTargets.plus10 },
		{ name = "max +20", offset = 20, target = Sim.DuelTargets.plus20 },
	}
	for _, id in o.killers or data.ids do
		local archetype = data.archetypes[id]
		for _, tier in o.tiers or Sim.DuelTiers do
			local band = data.LevelBands.bandFor(tier)
			for ci, c in cases do
				local level = if c.offset == "min" then band.min else band.max + c.offset
				if level <= Sim.DuelMaxPlayerLevel then
					local d = level - band.max
					local player = Sim.duelPlayer(level, d, data)
					local rng = newRng(tier * 1000 + ci * 100 + #id)
					local lost, kos, seconds = 0, 0, 0
					for _ = 1, fights do
						local killerLevel = band.min + math.floor(rng() * (band.max - band.min + 1))
						local won, k, t = Sim.duel(player, archetype, killerLevel, rng, data)
						lost += if won then 0 else 1
						kos += if k > 0 then 1 else 0
						seconds += t
					end
					local row = {
						killer = id,
						tier = tier,
						band = band,
						case = c.name,
						level = level,
						d = d,
						edge = player.edge,
						weapon = player.weapon.id,
						hit = player.hit,
						lossRate = lost / fights,
						knockoutRate = kos / fights,
						meanSeconds = seconds / fights,
						target = c.target,
					}
					table.insert(rows, row)
					if row.lossRate < c.target then
						table.insert(
							misses,
							string.format(
								"%s tier %d %s: lost %.1f %% < %d %%",
								id,
								tier,
								c.name,
								row.lossRate * 100,
								c.target * 100
							)
						)
					end
				end
			end
		end
	end
	return rows, misses
end

-- The duel table as markdown (one row per killer and tier; the four cases as columns).
function Sim.duelTable(rows: { any }): { string }
	local out = {
		"| Killer | Tier (band) | Lost at band min | Lost at band max | Lost at max +10 | Lost at max +20 | Knocked out once (band max) |",
		"|---|---|---:|---:|---:|---:|---:|",
	}
	local byKey: { [string]: { [string]: any } } = {}
	local order: { string } = {}
	for _, r in rows do
		local key = `{r.killer}|{r.tier}`
		if not byKey[key] then
			byKey[key] = {}
			table.insert(order, key)
		end
		byKey[key][r.case] = r
	end
	local function pct(r: any?): string
		return if r then string.format("%.0f %%", r.lossRate * 100) else "-"
	end
	for _, key in order do
		local g = byKey[key]
		local any = g["band max"] or g["band min"]
		table.insert(
			out,
			string.format(
				"| %s | %d (%d-%d) | %s | %s | %s | %s | %s |",
				any.killer,
				any.tier,
				any.band.min,
				any.band.max,
				pct(g["band min"]),
				pct(g["band max"]),
				pct(g["max +10"]),
				pct(g["max +20"]),
				if g["band max"] then string.format("%.0f %%", g["band max"].knockoutRate * 100) else "-"
			)
		)
	end
	return out
end

if (...) == "module" then
	return Sim
end

-- CLI -------------------------------------------------------------
local args: { [string]: string } = {}
for _, a in process.args do
	local k, value = string.match(a, "^(%w+)=(.+)$")
	if k then
		args[k] = value
	end
end
if args.mode == "duel" then
	-- OT-198: lune run games/extract/tools/encounter_sim.luau mode=duel [fights=400]
	local rows, misses = Sim.duels({ fights = tonumber(args.fights) })
	print(
		`Straight-fight duels ({tonumber(args.fights) or Sim.DuelFights} per cell; targets: lost at least `
			.. `{Sim.DuelTargets.inBand * 100} % in the band, {Sim.DuelTargets.plus10 * 100} % at +10, `
			.. `{Sim.DuelTargets.plus20 * 100} % at +20; "-" is past the level cap of {Sim.DuelMaxPlayerLevel})`
	)
	print("")
	for _, line in Sim.duelTable(rows) do
		print(line)
	end
	print("")
	if #misses > 0 then
		print(`{#misses} target(s) missed:`)
		for _, m in misses do
			print("  " .. m)
		end
		process.exit(1)
	end
	print("every duel target met (docs/enemy_levels.md section 8)")
	process.exit(0)
end
local maps = if args.maps then string.split(args.maps, ",") else { "slasher_town", "forest_cabin", "dust_creek" }
local seeds = tonumber(args.seeds) or 12
local horizon = tonumber(args.horizon) or 300
local pressure = args.pressure ~= "off"
local failed = false
print(
	"| Map | Flashlight | Raids | Killer seen median / p90 (s) | never | Mob seen median (s) | never | Mobs seen by 3 min | Mobs alive (mean) | Spawned (mean) |"
)
print("|---|---|---:|---|---:|---:|---:|---:|---:|---:|")
for _, name in maps do
	local map = Sim.loadMap(name)
	for _, lit in { false, true } do
		local results = {}
		for seed = 1, seeds do
			table.insert(results, Sim.run(map, { seed = seed, lit = lit, horizon = horizon, pressure = pressure }))
		end
		local s = Sim.summarize(results, horizon)
		print(
			string.format(
				"| %s | %s | %d | %.0f / %.0f | %d | %.0f | %d | %d | %.1f | %.1f |",
				name,
				if lit then "on" else "off",
				s.runs,
				s.killerMedian,
				s.killerP90,
				s.killerNever,
				s.mobMedian,
				s.mobNever,
				s.mobsBy180Median,
				s.aliveMean,
				s.spawnedMean
			)
		)
		if not lit and #Sim.meetsTargets(s) > 0 then
			failed = true
			print("  misses: " .. table.concat(Sim.meetsTargets(s), "; "))
		end
	end
end
if failed then
	process.exit(1)
end
return nil
