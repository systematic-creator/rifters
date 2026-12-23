--!strict
-- A single raid-owned 5 Hz loop (docs/mobs.md sections 4, 5 and 11). Each tick, for every
-- mob near a player: build the percept (line of sight only within aggro range), run
-- MobBrain.step with the behavior's think hook, call MobRuntime.act once, then steer with
-- MobSteering. Dormant mobs do no work.
--
-- Spawning (t57u fix): there is no one-shot first wave. Every tick the director offers the
-- markers inside a ring around the living players ([SpawnClearRadius, SpawnRingMax]) to
-- spawn, at most one spawn event per SpawnGapSeconds, until the alive cap is reached. The old
-- first wave spawned half the cap at the raid's first tick, mostly at markers farther than
-- the despawn radius from the squad's spawn; those mobs were culled 20 s later and, being
-- culled rather than killed, were never replaced, so most raids had no mobs after a minute.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local MobBrain = require(Shared:WaitForChild("MobBrain"))
local MobRegistry = require(Shared:WaitForChild("MobRegistry"))
local MobRules = require(Shared:WaitForChild("MobRules"))
local Weighted = require(Shared:WaitForChild("Weighted"))
local MobRuntime = require(script.Parent.MobRuntime)
-- The OT-048 test harnesses load this module with a spawn-only MobRuntime and none of the
-- three modules below; then mobs keep the bare idle / wander MoveTo (see `wired`).
local MobSteering = require(script.Parent.MobSteering)
local Noise = require(script.Parent.Noise)
local Flashlight = require(script.Parent.Flashlight)
-- MobSounds (OT-093) by name: harnesses whose script.Parent lacks it get nil and no sounds.
local requireByName: (any) -> any = require :: any
local soundsModule = (script.Parent :: any).MobSounds
local MobSounds: any = if soundsModule then requireByName(soundsModule) else nil

local MobDirector = {}

-- Quest hook (OT-139): set by Server/QuestObjectives/Eliminate; called once per killed mob.
MobDirector.onMobKilled = nil :: ((any) -> ())?
local MAX_MARKER_CHECKS = 4 -- at most four sets of spawn sight rays per tick
local HUSH_CLEARANCE = 40 -- OT-204: no ring spawn this close to a rift zone during a hush

-- OT-204: a player's arrival hush flags (Rifts.startHush); harness players without attributes
-- are never hushed.
local function hushFlag(player: any, name: string): boolean
	local get = player.GetAttribute
	return get ~= nil and get(player, name) == true
end
-- OT-293 (D170): how far mobs see a crouching or vanished Rifter, a share of the usual range
-- (Stealth sets StealthSight on the server; 1 for anyone else).
local MOB_FORGET_SECONDS = 4 -- StealthRules.MobForgetSeconds
local function stealthSight(player: any): number
	local get = player.GetAttribute
	local v = if get ~= nil then get(player, "StealthSight") else nil
	return if type(v) == "number" and v >= 0 and v <= 1 then v else 1
end
local rules = Config.Mobs

export type Context = {
	manifest: any,
	markers: { mobs: { BasePart } },
	alivePlayers: () -> { Player },
	isActive: () -> boolean,
	worldFolder: Instance,
	damagePlayerByMob: ((Player, number, string) -> ())?,
	-- The hooks MobRuntime reads (MobRuntime.configure); RaidManager passes all five.
	inventoryOf: ((Player) -> any)?,
	equippedOf: ((Player) -> string?)?,
	stealsSoFar: ((Player) -> number)?,
	sendInventory: ((Player) -> ())?,
	noteSteal: ((any, Player, string, number) -> boolean)?,
	-- OT-266: the raid's current time stage (TimeStageRules.stageOf); nil or absent: no change
	timeStage: (() -> string?)?,
}
-- steps: mobs stepped this tick; sightRays: spawn sight rays plus percept line-of-sight rays
-- this tick; losRays: the percept part of sightRays; acts: MobRuntime.act calls this tick.
export type Stats = {
	alive: number,
	total: number,
	steps: number,
	sightRays: number,
	losRays: number,
	acts: number,
	errors: number, -- ticks that raised an error (caught: the loop keeps running)
}
-- `safeStep` is `step` under pcall (what the 5 Hz loop runs); tests use `step` to see errors.
export type Director = { stop: () -> (), step: () -> (), safeStep: (() -> ())?, stats: () -> Stats }
type Hooks = {
	now: (() -> number)?,
	random: (() -> number)?,
	manual: boolean?,
	visible: ((Vector3, Vector3, RaycastParams) -> boolean)?,
}
type Marker = { part: BasePart, uses: number, lastSpawnAt: number?, fails: number?, retryAt: number? }
type Pack = { live: number, size: number, deathAt: number?, marker: Marker, data: any }
type Agent = {
	mob: MobRuntime.Mob,
	brain: MobBrain.Brain,
	pack: Pack,
	radius: number,
	farSince: number?,
	retired: boolean,
	think: (any, any, any, any) -> any,
}
-- A killed pack's replacement: its slots stay reserved until `due`, then any ring marker may fill.
type Debt = { due: number, size: number }

local function noOp() end

-- OT-266: TimeStageRules, loaded on first use and only when the raid hands in a time stage (the
-- offline test loaders build this module with a fixed module map and pass no stage).
local stageRules: any = nil
local function timeStageRules(): any
	if stageRules == nil then
		local ok, mod = pcall(function()
			return require(Shared:WaitForChild("TimeStageRules"))
		end)
		stageRules = if ok and type(mod) == "table" then mod else false
	end
	return stageRules or nil
end

function MobDirector.start(ctx: Context, hooks: Hooks?): Director
	local spec = ctx.manifest.mobs
	local markerParts = ctx.markers.mobs
	local stats: Stats = { alive = 0, total = 0, steps = 0, sightRays = 0, losRays = 0, acts = 0, errors = 0 }
	local function snapshot(): Stats
		return table.clone(stats)
	end
	-- No allocations beyond the no-op controller; no task, service subscription, or raycasts.
	if not spec or #markerParts == 0 then
		return { stop = noOp, step = noOp, stats = snapshot }
	end
	local now: () -> number = if hooks and hooks.now
		then hooks.now
		else function()
			return os.clock()
		end
	local rng: () -> number = if hooks and hooks.random
		then hooks.random
		else function()
			return math.random()
		end
	local isVisible: (Vector3, Vector3, RaycastParams) -> boolean = if hooks and hooks.visible
		then hooks.visible
		else function(from: Vector3, to: Vector3, filter: RaycastParams)
			return workspace:Raycast(from, to - from, filter) == nil
		end
	local points: { Marker } = {}
	for _, marker in markerParts do
		table.insert(points, { part = marker, uses = 0 })
	end
	local entries: { Weighted.Entry } = {}
	local pool: { [string]: any } = {}
	for _, row in spec.spawns do
		local data = MobRegistry.get(row.mob)
		if data and row.weight > 0 and data.spawn.weight > 0 then
			pool[data.id] = data
			table.insert(entries, { item = data.id, weight = row.weight })
		end
	end
	if #entries == 0 then
		return { stop = noOp, step = noOp, stats = snapshot }
	end
	local actors: { Agent } = {}
	local debts: { Debt } = {}
	local cursor = 0
	local stopped, began = false, false
	local lastSpawnEventAt = -math.huge
	local lastWarnAt = -math.huge
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.IgnoreWater = true
	-- Full wiring needs the OT-049 runtime and the steering, noise and flashlight modules.
	local wired = type((MobRuntime :: any).act) == "function"
		and MobSteering ~= nil
		and Noise ~= nil
		and Flashlight ~= nil
	if wired then
		MobRuntime.configure(ctx)
	end

	local function stop()
		if stopped then
			return
		end
		stopped = true
		for _, agent in actors do
			agent.mob.despawn()
		end
		table.clear(actors)
		table.clear(debts)
		stats.alive = 0
		if wired then
			-- raid end: every slow, knockback record, windup and attacker slot is released
			MobRuntime.reset()
			MobSteering.reset()
			if MobSounds then
				MobSounds.reset() -- every mob sound stopped and destroyed
			end
		end
	end

	local function spawn(point: Marker, data: any, positions: { Vector3 }, clock: number): number
		local pack = data.pack
		local override = point.part:GetAttribute("PackSize")
		local count = if pack ~= nil
			then (if type(override) == "number"
					and override % 1 == 0
					and override >= pack.min
					and override <= pack.max
				then override
				else pack.min + math.floor(rng() * (pack.max - pack.min + 1)))
			else 1
		-- slots reserved for packs that were killed and are not yet due count as alive
		local reserved = 0
		for _, debt in debts do
			if clock < debt.due then
				reserved += debt.size
			end
		end
		local state = {
			alive = stats.alive + reserved,
			total = stats.total,
			cap = spec.cap,
			raidTotalCap = spec.raidTotalCap,
			count = count,
		}
		local markerState =
			{ uses = point.uses, perMarkerMax = data.spawn.perMarkerMax, lastSpawnAt = point.lastSpawnAt }
		local observations: { MobRules.Proximity } = {}
		local anchor = point.part.Position
		local target = anchor + Vector3.new(0, math.max(1, data.look.height * 0.46), 0)
		-- Check numeric caps and proximity before using any raycasts. The clear
		-- envelope includes the pack placement radius, not just the marker center.
		local spread = if count > 1 then math.min(3, pack.tether / 3) else 0
		for _, pos in positions do
			local flat = Vector3.new(pos.X - anchor.X, 0, pos.Z - anchor.Z).Magnitude
			table.insert(observations, { distance = math.max(0, flat - spread), inSight = false })
		end
		if not MobRules.spawnAllowed(state, markerState, observations, clock, rules) then
			return 0
		end
		for i, pos in positions do
			stats.sightRays += 1
			local from = pos + Vector3.new(0, 1.3, 0)
			observations[i].inSight = isVisible(from, target, rayParams)
			if observations[i].inSight then
				return 0
			end
			-- A marker can hide its center while a pack member protrudes beyond
			-- the corner; check each proposed member before building the pack.
			if count > 1 then
				for j = 1, count do
					local angle = (j - 1) * 2 * math.pi / count
					local offset = Vector3.new(math.cos(angle), 0, math.sin(angle)) * spread
					stats.sightRays += 1
					if isVisible(from, target + offset, rayParams) then
						return 0
					end
				end
			end
		end
		if not MobRules.spawnAllowed(state, markerState, observations, clock, rules) then
			return 0
		end
		local group: Pack = { live = count, size = count, marker = point, data = data }
		-- OT-266: the stage's small, capped shifts (notice range, ambush patience) for this pack;
		-- the pack's own data (respawns, loot) is untouched
		local spawnData = data
		if ctx.timeStage then
			local timeRules = timeStageRules()
			if timeRules then
				spawnData = timeRules.mobData(data, ctx.timeStage())
			end
		end
		local rawRadius = point.part:GetAttribute("Radius")
		local radius = if type(rawRadius) == "number" and rawRadius > 0 and rawRadius < math.huge then rawRadius else 25
		for i = 1, count do
			local angle = (i - 1) * 2 * math.pi / count
			local offset = Vector3.new(math.cos(angle), 0, math.sin(angle)) * spread
			local mob = MobRuntime.spawn({
				data = spawnData,
				position = target + offset,
				worldFolder = ctx.worldFolder,
				now = now,
			})
			-- the behavior's think hook, made once per mob rather than once per tick
			local function think(b: any, p: any, intent: any, _params: any): any
				return MobRuntime.think(mob, b, p, intent)
			end
			table.insert(actors, {
				mob = mob,
				brain = MobBrain.new(spawnData, rng),
				pack = group,
				radius = radius,
				retired = false,
				think = think,
			})
		end
		point.uses += 1
		point.lastSpawnAt = clock
		stats.alive += count
		stats.total += count
		lastSpawnEventAt = clock
		-- this spawn pays off the oldest due replacement
		for i, debt in debts do
			if clock >= debt.due then
				table.remove(debts, i)
				break
			end
		end
		return count
	end

	local function retire(agent: Agent, clock: number, killed: boolean)
		if agent.retired then
			return
		end
		agent.retired = true
		stats.alive -= 1
		local pack = agent.pack
		pack.live -= 1
		if killed then
			pack.deathAt = clock
			local questHook = MobDirector.onMobKilled -- the one quest report site (OT-139)
			if questHook then
				local ok, err = pcall(function(): any
					questHook(agent.mob)
					return nil
				end)
				if not ok then
					warn(`[MobDirector] quest report failed: {err}`)
				end
			end
		else
			agent.mob.despawn()
		end
		if pack.live == 0 and pack.deathAt and stats.total < spec.raidTotalCap then
			-- A whole pack gets one replacement, not one full pack for every member.
			-- Both the map's cadence and the mob's own respawn delay are lower bounds.
			local rr = spec.respawnSeconds
			local mapDelay = rr[1] + (rr[2] - rr[1]) * rng()
			local delay = math.max(mapDelay, MobRules.respawnDelay(pack.data, rng))
			table.insert(debts, { due = pack.deathAt + delay, size = pack.size })
		end
	end

	local function step()
		if stopped then
			return
		end
		stats.steps, stats.sightRays, stats.losRays, stats.acts = 0, 0, 0, 0
		if not ctx.isActive() then
			if began then
				stop()
			end
			return
		end
		began = true
		local clock = now()
		MobRuntime.stepEffects(clock)
		local positions: { Vector3 } = {}
		local targets: { Player } = {} -- the player at the same index as `positions`
		local filtered: { Instance } = {}
		for _, p in ctx.alivePlayers() do
			local character = p.Character
			if character then
				local root = character:FindFirstChild("HumanoidRootPart")
				local hum = character:FindFirstChildOfClass("Humanoid")
				if root and root:IsA("BasePart") and hum and hum.Health > 0 then
					table.insert(positions, root.Position)
					table.insert(targets, p)
					table.insert(filtered, character)
				end
			end
		end
		-- OT-091: once per tick, light the nearest mob lanterns and glows (at most MaxLitMobs).
		if (MobRuntime :: any).syncLights then
			MobRuntime.syncLights(nil, positions)
		end
		local lit: { boolean } = {}
		if wired then
			for i, p in targets do
				lit[i] = Flashlight.isOn(p)
			end
			if MobSounds then
				MobSounds.step(clock, positions) -- once per tick: sweep and player positions
			end
		end
		local anchors: { [Pack]: Vector3 } = {}
		local mates: { [Pack]: { Vector3 } } = {}
		-- Use one stable pack anchor per tick; no pairwise nearest-neighbor pass.
		for _, agent in actors do
			if not agent.retired and agent.mob.isAlive() then
				local at = agent.mob.root.Position
				anchors[agent.pack] = anchors[agent.pack] or at
				if agent.mob.data.pack then
					local list = mates[agent.pack]
					if not list then
						list = {}
						mates[agent.pack] = list
					end
					table.insert(list, at)
				end
				table.insert(filtered, agent.mob.model)
			end
		end
		rayParams.FilterDescendantsInstances = filtered
		for i = #actors, 1, -1 do
			local agent = actors[i]
			local mob = agent.mob
			if not agent.retired and not mob.isAlive() then
				retire(agent, clock, mob.model:GetAttribute("MobState") == "defeated")
			end
			if agent.retired then
				if mob.model.Parent == nil or mob.model:GetAttribute("MobUid") ~= mob.uid then
					table.remove(actors, i)
				end
				continue
			end
			local pos = mob.root.Position
			local nearest = math.huge
			for _, other in positions do
				nearest = math.min(nearest, (pos - other).Magnitude)
			end
			if nearest > rules.DespawnRadius then
				agent.farSince = agent.farSince or clock
				if clock - (agent.farSince :: number) >= rules.DespawnSeconds then
					retire(agent, clock, false)
					table.remove(actors, i)
					continue
				end
			else
				agent.farSince = nil
			end
			if nearest > rules.DormantRadius then
				if not mob.dormant then
					if wired then
						MobRuntime.cancelWindup(mob) -- a dormant mob holds no tell or attacker slot
					end
					mob.dormant = true
					mob.model:SetAttribute("MobState", "dormant")
					mob.humanoid.WalkSpeed = 0
					mob.humanoid:MoveTo(pos)
				end
				continue
			end
			mob.dormant = false
			stats.steps += 1
			if not wired then
				-- OT-048 harnesses: no targets, no behavior hook, bare MoveTo below
				local intent = MobBrain.step(agent.brain, {
					now = clock,
					pos = pos,
					home = mob.home,
					nearestPlayerDistance = nearest,
					wanderRadius = agent.radius,
					visible = {},
					staggered = clock < mob.staggerUntil,
					config = rules,
				})
				local speed, goal = intent.speed, intent.moveTo
				local mate = anchors[agent.pack]
				if
					mob.data.pack
					and mate
					and intent.state ~= "stagger"
					and (mate - pos).Magnitude > mob.data.pack.tether
				then
					goal, speed = mate, mob.data.stats.walkSpeed
				end
				if mob.model:GetAttribute("MobState") ~= intent.state then
					mob.model:SetAttribute("MobState", intent.state)
				end
				mob.humanoid.WalkSpeed = speed
				mob.humanoid:MoveTo(goal or pos)
				continue
			end
			-- Percept. Line of sight: one ray from the mob's eye to each player within aggro
			-- range (aggroLit for a lit flashlight), and none for players farther away.
			local senses = mob.data.senses
			local eye = pos + Vector3.new(0, math.max(0.5, mob.data.look.height * 0.4), 0)
			local visible: { MobBrain.Seen } = {}
			for pi, other in positions do
				if hushFlag(targets[pi], "RiftHush") then
					continue -- OT-204: not noticed during the arrival hush
				end
				if hushFlag(targets[pi], "Vanished") then
					-- OT-293: a vanish drops this mob's aggro on the Rifter for a moment
					local brain = agent.brain :: any
					local id = targets[pi].UserId
					if brain.targetId == id or brain.breakOffId == id then
						brain.breakOffId = id
						brain.breakOffUntil = math.max(brain.breakOffUntil, clock + MOB_FORGET_SECONDS)
						brain.targetId = nil
					end
				end
				local dist = (other - pos).Magnitude
				local range = (if lit[pi] then senses.aggroLit else senses.aggro) * stealthSight(targets[pi])
				if dist <= range then
					stats.sightRays += 1
					stats.losRays += 1
					if isVisible(eye, other, rayParams) then
						table.insert(visible, { id = targets[pi].UserId, pos = other, dist = dist, lit = lit[pi] })
					end
				end
			end
			local heard: Vector3? = nil
			if senses.hearing > 0 then
				local event = Noise.heardAt(pos, clock - rules.StepSeconds, senses.hearing)
				heard = if event then event.position else nil
			end
			local packMates: { Vector3 } = {}
			local mateList = mates[agent.pack]
			if mateList then
				for _, at in mateList do
					if at ~= pos then
						table.insert(packMates, at)
					end
				end
			end
			local staggered = clock < mob.staggerUntil
			local intent = MobBrain.step(agent.brain, {
				now = clock,
				pos = pos,
				home = mob.home,
				nearestPlayerDistance = nearest,
				wanderRadius = agent.radius,
				visible = visible,
				heard = heard,
				hurt = staggered,
				carrying = mob.carrying,
				staggered = staggered,
				leashDistance = Vector3.new(pos.X - mob.home.X, 0, pos.Z - mob.home.Z).Magnitude,
				packMates = packMates,
				config = rules,
			}, agent.think)
			local speed, goal = intent.speed, intent.moveTo
			local mate = anchors[agent.pack]
			-- the pack tether never drags back a thief running with an item or a mob mid-attack
			if
				mob.data.pack
				and mate
				and intent.state ~= "stagger"
				and intent.state ~= "flee"
				and intent.state ~= "attack"
				and (mate - pos).Magnitude > mob.data.pack.tether
			then
				goal, speed = mate, mob.data.stats.walkSpeed
			end
			if mob.model:GetAttribute("MobState") ~= intent.state then
				mob.model:SetAttribute("MobState", intent.state)
			end
			-- alert, windup, hit or cancel: exactly once per mob per tick
			stats.acts += 1
			MobRuntime.act(mob, agent.brain, intent, clock)
			if not mob.isAlive() then
				continue
			end
			MobSteering.step(mob, goal, speed, clock, rayParams)
			if MobSounds then
				MobSounds.idle(mob, nearest, clock)
				MobSounds.footstep(mob, speed, clock)
			end
		end
		if #positions == 0 or stats.total >= spec.raidTotalCap then
			return
		end
		if clock - lastSpawnEventAt < Config.MobSpawning.GapSeconds then
			return
		end
		-- Offer the markers around the squad, in turn, so a marker that is in sight (or an
		-- unlucky pick) never starves the others. Cheap numeric filters come first: only a
		-- marker that is inside the ring, has uses and cooldown left, and fits the caps costs rays.
		-- OT-204: while anyone is in an arrival hush (or its grace), no ring spawn near a rift zone
		-- and none whose nearest player is the hushed one
		local graced: { boolean } = {}
		local anyGrace = false
		for i, p in targets do
			graced[i] = hushFlag(p, "RiftHushGrace")
			anyGrace = anyGrace or graced[i]
		end
		local riftZones: { BasePart } = if anyGrace then (ctx.markers :: any).rifts or {} else {}
		local checks, visited = 0, 0
		while visited < #points and checks < MAX_MARKER_CHECKS do
			visited += 1
			cursor = cursor % #points + 1
			local marker = points[cursor]
			local ring = math.huge
			local anchor = marker.part.Position
			local nearestGraced = false
			for i, pos in positions do
				local d = Vector3.new(pos.X - anchor.X, 0, pos.Z - anchor.Z).Magnitude
				if d < ring then
					ring, nearestGraced = d, graced[i] == true
				end
			end
			if ring < rules.SpawnClearRadius or ring > Config.MobSpawning.RingMax then
				continue
			end
			if anyGrace then
				local nearRift = nearestGraced
				for _, zone in riftZones do
					local z = zone.Position
					nearRift = nearRift or Vector3.new(z.X - anchor.X, 0, z.Z - anchor.Z).Magnitude < HUSH_CLEARANCE
				end
				if nearRift then
					continue
				end
			end
			local id = marker.part:GetAttribute("Mob")
			local row = if id == nil then Weighted.pick(entries, rng) else nil
			local data = if type(id) == "string" then pool[id] elseif row and row.item then pool[row.item] else nil
			if
				not data
				or marker.uses >= data.spawn.perMarkerMax
				or (marker.lastSpawnAt ~= nil and clock - marker.lastSpawnAt < rules.MarkerCooldown)
				or (marker.retryAt ~= nil and clock < marker.retryAt)
			then
				continue
			end
			checks += 1
			if spawn(marker, data, positions, clock) > 0 then
				marker.fails, marker.retryAt = nil, nil
				break
			end
			-- A marker a player can see is tried again at once only the first time; then it waits
			-- 1 s, 2 s, ... up to 4 s, so one visible marker costs few rays.
			local fails = (marker.fails or 0) + 1
			marker.fails = fails
			if fails >= 2 then
				marker.retryAt = clock + math.min(4, fails - 1)
			end
		end
	end

	-- One error must not end the raid's mobs: the loop used to be a bare `step()`, so any error
	-- inside it silently killed the director until the server closed.
	local function guardedStep()
		local ok, err = pcall(function(): any
			step()
			return nil
		end)
		if not ok then
			stats.errors += 1
			local t = now()
			if t - lastWarnAt >= 10 then
				lastWarnAt = t
				warn("[MobDirector] tick failed, continuing: " .. tostring(err))
			end
		end
	end

	if not (hooks and hooks.manual) then
		task.spawn(function()
			while not stopped do
				guardedStep()
				if not stopped then
					task.wait(rules.StepSeconds)
				end
			end
		end)
	end
	return { stop = stop, step = step, safeStep = guardedStep, stats = snapshot }
end

return MobDirector
