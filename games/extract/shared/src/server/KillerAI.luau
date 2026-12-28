--!strict
-- Runtime for data-driven killers (the KILLER CONTRACT is games/extract/docs/killers.md).
--
--   archetype (Shared/Killers/<id>)  -> what the killer is (pure data)
--   KillerBrain (Shared)             -> what it decides each tick (pure, tested)
--   Combat + KillerKnockout (Shared) -> how weapons stun, knock out and finish it (pure, tested)
--   KillerAbilities/<id> (server)    -> extra powers, through the `ctx` API below
--   this file                        -> senses, model, pathfinding, attacks, sounds
--
-- New killers should not need changes here: add an archetype + ability modules.
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Combat = require(Shared:WaitForChild("Combat"))
local Config = require(Shared:WaitForChild("Config"))
local KillerBrain = require(Shared:WaitForChild("KillerBrain"))
local KillerKnockout = require(Shared:WaitForChild("KillerKnockout"))
local KillerSchema = require(Shared:WaitForChild("KillerSchema"))
local KillerWatch = require(Shared:WaitForChild("KillerWatch"))
local KillerRigs = require(Shared:WaitForChild("KillerRigs"))
local Net = require(Shared:WaitForChild("Net"))
local Sounds = require(Shared:WaitForChild("Sounds"))

local Movement = require(script.Parent.Movement)
local Noise = require(script.Parent.Noise)
local SoundFx = require(script.Parent.SoundFx)
local Zones = require(script.Parent.Zones)

-- OT-293 (D170): StealthRules, looked up on the first hit; nil where a harness gives none (then
-- no hit is an ambush).
local stealthRules: any = nil
local function stealth(): any?
	if stealthRules == nil then
		local ok, module = pcall(function()
			return require(Shared:WaitForChild("StealthRules")) :: any
		end)
		stealthRules = if ok and type(module) == "table" then module else false
	end
	return stealthRules or nil
end

-- The ambush multiplier for `player` hitting an enemy whose root is `root` (1: no ambush).
local function ambushMult(kind: string, root: BasePart, state: any, targetId: any, player: Player): number
	local S = stealth()
	if not S then
		return 1
	end
	local ok, mult = pcall(function()
		local character = player.Character
		local proot = character and character:FindFirstChild("HumanoidRootPart")
		if not proot or not proot:IsA("BasePart") then
			return 1
		end
		local look = root.CFrame.LookVector
		local to = proot.Position - root.Position
		return S.hitMult(
			kind,
			state,
			targetId,
			player.UserId,
			player:GetAttribute("Crouching") == true,
			look.X,
			look.Z,
			to.X,
			to.Z,
			player:GetAttribute("Class")
		)
	end)
	return if ok and type(mult) == "number" and mult >= 1 then mult else 1
end

local KILLER_BREAK_SECONDS = 2 -- StealthRules.KillerBreakSeconds: a vanish breaks a chase briefly

local KillerAI = {}

-- EnemyLevelService (OT-192), looked up by name so a harness without it still loads this.
local requireByName: (any) -> any = require :: any
local function levelService(): any?
	local module = (script.Parent :: any):FindFirstChild("EnemyLevelService")
	return if module then requireByName(module) else nil
end

-- Quest hook (OT-139): set by Server/QuestObjectives/Eliminate; gets every life event.
KillerAI.onQuestEvent = nil :: ((any) -> ())?

-- Humanoid states a killer never uses (see KillerAI.spawn).
KillerAI.lockedStates = {
	Enum.HumanoidStateType.Jumping,
	Enum.HumanoidStateType.Climbing,
	Enum.HumanoidStateType.Swimming,
	Enum.HumanoidStateType.FallingDown,
	Enum.HumanoidStateType.Ragdoll,
	Enum.HumanoidStateType.Seated,
	Enum.HumanoidStateType.PlatformStanding,
	Enum.HumanoidStateType.Dead,
}

local STEP = 0.1
local FOOTSTEP_EVERY = 0.45

-- Handed to Options.onLifeEvent (the hook OT-059 payouts, OT-060 quests and OT-058 effects use).
-- Pure data, copied: nothing here is live state. `camped` is true for a spawn-camped
-- knockout or finish (D31 section 8: no pay, no loot, no drive-off credit).
export type LifeEvent = {
	kind: string, -- "knockout" | "finished" | "revived" | "respawned"
	killerUid: number, -- unique per spawned killer in this raid (receipts key)
	killerId: string,
	killerName: string,
	stage: number, -- stage after this event (a knockout already shows the post-knockout stage)
	barIndex: number, -- the bar that just emptied (knockout, finished); the new bar otherwise
	position: Vector3, -- where the killer fell / stood up / respawned
	camped: boolean,
	lastHit: Player?, -- the attacker whose hit emptied the bar (knockout, finished)
	damageByUserId: { [number]: number }, -- this bar
	totalDamageByUserId: { [number]: number }, -- the whole life
}

export type Options = {
	archetype: any,
	position: Vector3,
	territoryRadius: number?,
	wanderPoints: { Vector3 },
	targets: () -> { Player }, -- survivors alive in the raid
	isActive: () -> boolean,
	isLit: (Player) -> boolean,
	damagePlayer: (Player, number, string) -> (), -- (player, amount, killer name)
	worldFolder: Instance, -- where abilities may put parts (traps)
	-- Optional: called on every knockout, final death, revive and respawn (see LifeEvent).
	-- Errors in the callback are caught and warned; they never stop the killer.
	onLifeEvent: ((LifeEvent) -> ())?,
	-- Optional: spawn-like points a chaser stuck behind geometry may be put back at (killer
	-- spawns, patrol and mob markers), and the hush / rift clearance for one of them. Server only.
	repositionPoints: { Vector3 }?,
	repositionOk: ((Vector3) -> boolean)?,
}

export type Killer = {
	id: string,
	uid: number,
	name: string,
	model: Model,
	root: BasePart,
	-- Called by the melee code. Returns the Combat.HitResult.
	takeHit: (weapon: any, attacker: Player) -> any,
	isPresent: () -> boolean, -- the model is in the world (a downed killer is still present)
	isTargetable: () -> boolean, -- present and not downed: a swing can land
	life: () -> Combat.CombatState, -- the knockout life (read-only for callers)
	stop: () -> (),
	-- Pressure (Config.Pressure): where the killer lives, so the raid can lure it toward the squad.
	home: Vector3,
	radius: number, -- the territory radius in use (marker override or archetype)
	reach: number, -- radius x the archetype's leash: farther than this from `home` it walks back
	state: () -> string, -- the brain state ("wander", "investigate", "stalk", "chase", ...)
	-- Send the killer to look at a spot (as if it had heard something there). Only a wandering or
	-- investigating killer accepts; returns whether it did.
	lure: (Vector3) -> boolean,
	-- OT-192: ask EnemyLevelService for this killer's level (once; nil before a raid has
	-- begun) and tag the model with the numeric attribute `ex_level`. No stat reads it yet.
	rollLevel: () -> number?,
}

local active: { Killer } = {}
local nextKillerUid = 0

-- ---------------------------------------------------------------- archetypes

local archetypes: { [string]: any } = {}
local abilities: { [string]: any } = {}

local function loadAll()
	if next(archetypes) then
		return
	end
	for _, m in script.Parent:WaitForChild("KillerAbilities"):GetChildren() do
		if m:IsA("ModuleScript") then
			local a = require(m) :: any
			abilities[a.id] = a
		end
	end
	local abilityIds = {}
	for id in abilities do
		table.insert(abilityIds, id)
	end
	for _, m in Shared:WaitForChild("Killers"):GetChildren() do
		if m:IsA("ModuleScript") then
			local k = require(m) :: any
			local ok, errs = KillerSchema.validate(k, abilityIds, Sounds)
			if ok then
				archetypes[k.id] = k
			else
				warn(`[KillerAI] archetype {m.Name} is invalid and was skipped:\n  ` .. table.concat(errs, "\n  "))
			end
		end
	end
end

function KillerAI.archetypeIds(): { string }
	loadAll()
	local ids = {}
	for id in archetypes do
		table.insert(ids, id)
	end
	table.sort(ids)
	return ids
end

function KillerAI.getArchetype(id: string): any
	loadAll()
	return archetypes[id]
end

function KillerAI.list(): { Killer }
	return active
end

function KillerAI.clear()
	for _, k in active do
		k.stop()
	end
	table.clear(active)
end

-- ---------------------------------------------------------------- model

local function color(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function part(name: string, size: Vector3, c: Color3, cf: CFrame, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = c
	p.CFrame = cf
	p.CanCollide = false
	p.Massless = true
	p.Parent = parent
	return p
end

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

-- A simple blocky body built from the archetype's `look`. Replace with a real rig later
-- (keep a Humanoid + HumanoidRootPart, and parts named Head and Weapon).
local function buildModel(k: any, position: Vector3): (Model, Humanoid, BasePart, BasePart, BasePart?)
	local custom = KillerRigs.build(k, position)
	if custom then
		local customHumanoid = custom:FindFirstChildOfClass("Humanoid") :: Humanoid?
		local customRoot = custom:FindFirstChild("HumanoidRootPart") :: BasePart?
		local customHead = custom:FindFirstChild("Head") :: BasePart?
		local customWeapon = custom:FindFirstChild("Weapon") :: BasePart?
		if customHumanoid and customRoot and customHead then
			return custom, customHumanoid, customRoot, customHead, customWeapon
		end
		custom:Destroy()
	end
	local look = k.look
	local h: number = look.height
	local model = Instance.new("Model")
	model.Name = k.name
	local hip = if look.crawl then 0.5 else 2
	local root = part("HumanoidRootPart", Vector3.new(2, 2, 1), Color3.new(0, 0, 0), CFrame.new(position), model)
	root.Transparency = 1
	root.CanCollide = true
	root.Massless = false
	local ground = -(hip + 1)
	local bodyColor = color(look.body)
	local body, head
	if look.crawl then
		body =
			part("Body", Vector3.new(1.8, 1.2, h * 0.7), bodyColor, root.CFrame * CFrame.new(0, ground + 0.6, 0), model)
		head = part(
			"Head",
			Vector3.new(1.2, 1.2, 1.2),
			bodyColor,
			root.CFrame * CFrame.new(0, ground + 0.9, -h * 0.35 - 0.6),
			model
		)
	else
		body = part(
			"Body",
			Vector3.new(2.2, h - 1.6, 1.2),
			bodyColor,
			root.CFrame * CFrame.new(0, ground + (h - 1.6) / 2, 0),
			model
		)
		head =
			part("Head", Vector3.new(1.4, 1.6, 1.3), bodyColor, root.CFrame * CFrame.new(0, ground + h - 0.8, 0), model)
	end
	body.Material = Enum.Material.Fabric
	weld(root, body)
	weld(root, head)
	if look.mask then
		local mask =
			part("Mask", Vector3.new(1.3, 1.4, 0.15), color(look.mask), head.CFrame * CFrame.new(0, 0, -0.7), model)
		mask.Material = Enum.Material.SmoothPlastic
		weld(head, mask)
		for _, x in { -0.3, 0.3 } do
			local hole = part(
				"EyeHole",
				Vector3.new(0.25, 0.12, 0.05),
				Color3.new(0, 0, 0),
				mask.CFrame * CFrame.new(x, 0.2, -0.08),
				model
			)
			weld(mask, hole)
		end
	end
	if look.eyes then
		for _, x in { -0.35, 0.35 } do
			local eye = part(
				"Eye",
				Vector3.new(0.25, 0.15, 0.1),
				color(look.eyes),
				head.CFrame * CFrame.new(x, 0.15, -0.72),
				model
			)
			eye.Material = Enum.Material.Neon
			weld(head, eye)
		end
	end
	local weapon: BasePart? = nil
	if look.weapon then
		local s = look.weapon.size
		local w = part(
			"Weapon",
			Vector3.new(s[1], s[2], s[3]),
			color(look.weapon.color),
			root.CFrame * CFrame.new(1.4, ground + h * 0.45, -s[3] / 2),
			model
		)
		w.Material = Enum.Material.Metal
		weld(body, w)
		weapon = w
	end
	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.HipHeight = hip
	humanoid.RequiresNeck = false
	humanoid.BreakJointsOnDeath = false
	humanoid.MaxHealth = math.huge
	humanoid.Health = math.huge
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.Parent = model
	model.PrimaryPart = root
	model:SetAttribute("Killer", k.id)
	model:AddTag("EX_Killer")
	return model, humanoid, root, head, weapon
end

-- ---------------------------------------------------------------- spawn

local seed = os.clock() * 1000 // 1

local function lcg(): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end

function KillerAI.spawn(opts: Options): Killer
	loadAll()
	local k = opts.archetype
	local model, humanoid, root, head, weapon = buildModel(k, opts.position)
	-- The engine's own state machine must never take a killer over: a bump into FallingDown or
	-- Ragdoll, a Seat, a ladder or water leaves the humanoid frozen for seconds (it then looks
	-- like a killer that never spawned). Mobs already turn these off (MobRuntime.spawn).
	for _, state in KillerAI.lockedStates do
		pcall(function()
			humanoid:SetStateEnabled(state, false)
		end)
	end
	model.Parent = workspace
	pcall(function()
		root:SetNetworkOwner(nil)
	end)

	local home = opts.position
	local radius = opts.territoryRadius or k.territory.radius
	nextKillerUid += 1
	local uid = nextKillerUid
	local brain = KillerBrain.new(k, lcg)
	local combat = Combat.newState(k.toughness, {
		movement = k.movement,
		attacks = k.attacks,
		abilities = k.abilities,
		now = os.clock(),
	})
	combat.killerUid = uid
	-- Ability params are cloned so a buffed revive can raise burst speed / damage in place
	-- without touching the shared archetype data.
	local abilityDefs: { any } = {}
	for i, def in k.abilities do
		abilityDefs[i] = table.clone(def)
	end
	local present = true
	local running = true
	local lastHeard = os.clock()
	local hitThisAttack = false
	local chasing: Player? = nil
	local speedOverride: number? = nil
	local overrideUntil = 0
	local heading = Vector3.new(0, 0, -1) -- flat facing, turned slowly during bursts
	local lastFootstep = 0
	local watch = KillerWatch.new()
	local warnState = KillerWatch.newWarn()
	local stuckHoldUntil = 0 -- the chase warning stays off until then (a stuck killer is not chasing)
	local byPlayer: { [number]: Player } = setmetatable({}, { __mode = "v" }) :: any
	local lastHitBy: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { model }

	-- pathfinding (non-blocking waypoint follower)
	local agentHeight = if k.look.crawl then 3 else math.ceil(k.look.height + 0.5)
	local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = agentHeight, AgentCanJump = false })
	local waypoints: { PathWaypoint } = {}
	local wpIndex = 1
	local pathGoal: Vector3? = nil
	local lastPathAt = 0
	-- Is the way to the current goal known to work? (a good path, or a clear line to it)
	local pathOk = true
	local pathFails = 0 -- paths in a row that failed or came back empty
	local forcePath = false -- a stuck chaser walks the path even where it can see its target

	local function setGoal(pos: Vector3)
		local now = os.clock()
		if pathGoal and (pathGoal - pos).Magnitude < 4 and now - lastPathAt < 2 then
			return
		end
		pathGoal = pos
		lastPathAt = now
		local ok = pcall(function()
			path:ComputeAsync(root.Position, pos)
		end)
		if ok and path.Status == Enum.PathStatus.Success and #path:GetWaypoints() > 0 then
			waypoints = path:GetWaypoints()
			wpIndex = math.min(2, #waypoints)
			pathOk, pathFails = true, 0
		else
			-- no path (NoPath, a timeout, an error): walk straight at the goal and say so
			waypoints = {}
			pathOk = false
			pathFails += 1
			humanoid:MoveTo(pos)
		end
	end

	local function followPath()
		local wp = waypoints[wpIndex]
		if not wp then
			return
		end
		if (Vector3.new(wp.Position.X, root.Position.Y, wp.Position.Z) - root.Position).Magnitude < 3 then
			wpIndex += 1
			wp = waypoints[wpIndex]
		end
		if wp then
			humanoid:MoveTo(wp.Position)
		end
	end

	local function lineOfSight(player: Player, to: Vector3): boolean
		local hit = workspace:Raycast(head.Position, to - head.Position, rayParams)
		return hit == nil or (player.Character ~= nil and hit.Instance:IsDescendantOf(player.Character))
	end

	-- A clear line from the killer's head to a point (a survivor's character does not block it).
	local function clearTo(to: Vector3): boolean
		local from = head.Position
		local hit = workspace:Raycast(from, to - from, rayParams)
		if hit == nil then
			return true
		end
		if (hit.Position - to).Magnitude < 3 then
			return true
		end
		local hitModel = hit.Instance:FindFirstAncestorOfClass("Model")
		return hitModel ~= nil and hitModel:FindFirstChildOfClass("Humanoid") ~= nil
	end

	local function sense(): { any }
		local seen = {}
		local look = root.CFrame.LookVector
		local cosHalf = math.cos(math.rad(k.senses.fov / 2))
		for _, player in opts.targets() do
			local troot = Zones.rootOf(player)
			-- OT-204: a player in their arrival hush is not noticed (noise still is)
			if troot and Zones.humanoidOf(player) and player:GetAttribute("RiftHush") ~= true then
				byPlayer[player.UserId] = player
				-- OT-293: a vanish breaks this killer's chase on the Rifter, only briefly
				if player:GetAttribute("Vanished") == true and brain.targetId == player.UserId then
					brain.breakOffId = player.UserId
					brain.breakOffUntil = math.max(brain.breakOffUntil, os.clock() + KILLER_BREAK_SECONDS)
					brain.targetId = nil
				end
				local sight = player:GetAttribute("StealthSightKiller")
				local sightMult = if type(sight) == "number" and sight >= 0 and sight <= 1 then sight else 1
				local to = troot.Position
				local delta = to - head.Position
				local dist = delta.Magnitude
				local visible = false
				if dist <= k.senses.close then
					visible = true
				else
					local range = (if opts.isLit(player) then k.senses.sightLit else k.senses.sightDark) * sightMult
					local flat = Vector3.new(delta.X, 0, delta.Z)
					local inCone = flat.Magnitude < 0.01 or look:Dot(flat.Unit) >= cosHalf
					visible = dist <= range and inCone and lineOfSight(player, to)
				end
				if visible then
					-- "watching": the survivor faces the killer (their camera is client-side,
					-- so the character's facing is used) and has line of sight.
					local back = head.Position - to
					local facing = Vector3.new(back.X, 0, back.Z)
					local pl = troot.CFrame.LookVector
					local watching = facing.Magnitude > 0.01 and pl:Dot(facing.Unit) > 0.75
					table.insert(seen, {
						id = player.UserId,
						pos = to,
						dist = (Vector3.new(to.X, 0, to.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude,
						watching = watching,
						sprinting = Movement.isSprinting(player),
					})
				end
			end
		end
		return seen
	end

	local function targetPlayer(): Player?
		return if brain.targetId then byPlayer[brain.targetId] else nil
	end

	local function setChasing(p: Player?)
		if p == chasing then
			return
		end
		if chasing then
			Net.get("KillerChase"):FireClient(chasing, { active = false, killer = k.name })
		end
		chasing = p
		if p then
			Net.get("KillerChase"):FireClient(p, { active = true, killer = k.name, sound = k.sounds.chase })
		end
	end

	local function setPresent(on: boolean)
		present = on
		if on then
			model:PivotTo(CFrame.new(home))
			model.Parent = workspace
			pcall(function()
				root:SetNetworkOwner(nil)
			end)
		else
			setChasing(nil)
			model.Parent = nil
		end
	end

	-- ------------------------------------------------------------ ability ctx
	local ctx = {
		archetype = k,
		model = model,
		root = root,
		humanoid = humanoid,
		brain = brain,
		home = home,
		radius = radius,
		worldFolder = opts.worldFolder,
		now = os.clock,
		target = targetPlayer,
		targetDistance = function(): number?
			local p = targetPlayer()
			local troot = p and Zones.rootOf(p)
			return if troot then (troot.Position - root.Position).Magnitude else nil
		end,
		players = opts.targets,
		position = function(): Vector3
			return root.Position
		end,
		positionOf = function(player: Player): Vector3?
			local troot = Zones.rootOf(player)
			return if troot then troot.Position else nil
		end,
		setSpeedOverride = function(speed: number, seconds: number)
			-- Faster than a sprinting survivor only with a turn-rate limit (KillerSchema).
			if speed >= Config.SprintSpeed and not k.movement.burstTurnRate then
				speed = Config.SprintSpeed - 1
			end
			speedOverride = speed
			overrideUntil = os.clock() + seconds
		end,
		clearSpeedOverride = function()
			speedOverride = nil
		end,
		setAttribute = function(name: string, value: any)
			model:SetAttribute(name, value)
		end,
		after = function(seconds: number, fn: () -> ())
			task.delay(seconds, fn)
		end,
		playSoundAt = function(name: string, pos: Vector3)
			-- The trap part is destroyed on trigger. Keep its sound at the point of contact.
			local emitter = Instance.new("Attachment")
			emitter.Parent = workspace.Terrain
			emitter.WorldPosition = pos
			SoundFx.play(name, emitter)
			game:GetService("Debris"):AddItem(emitter, 30)
		end,
		playSound = function(name: string)
			SoundFx.play(name, root)
		end,
		noise = function(pos: Vector3, r: number)
			Noise.emit(pos, r, k.id)
		end,
		reveal = function(player: Player)
			local troot = Zones.rootOf(player)
			if troot then
				byPlayer[player.UserId] = player
				KillerBrain.provoke(brain, player.UserId, troot.Position, os.clock())
			end
		end,
		slowPlayer = function(player: Player, factor: number, seconds: number)
			Movement.slow(player, factor, seconds)
		end,
		damagePlayer = function(player: Player, amount: number)
			opts.damagePlayer(player, amount, k.name)
		end,
		teleportTo = function(pos: Vector3)
			model:PivotTo(CFrame.new(pos + Vector3.new(0, 3, 0)) * root.CFrame.Rotation)
			waypoints = {}
			pathGoal = nil
		end,
		isWatched = function(): boolean
			for _, s in sense() do
				if s.watching then
					return true
				end
			end
			return false
		end,
	}

	local handles = {}
	for _, def in abilityDefs do
		local mod = abilities[def.id]
		if mod then
			table.insert(handles, mod.new(ctx, def))
		end
	end

	-- ------------------------------------------------------------ knockout life (D31)
	local knockoutConfig = Config.Knockout
	model:SetAttribute("KnockedOut", false)
	model:SetAttribute("KnockoutStage", 0)
	model:SetAttribute("MaxHealth", combat.maxHealth)
	model:SetAttribute("Health", combat.health)

	local function publishLife(now: number)
		model:SetAttribute("Health", combat.health)
		model:SetAttribute("MaxHealth", combat.maxHealth)
		model:SetAttribute("KnockedOut", Combat.isKnockedOut(combat, now))
		model:SetAttribute("KnockoutStage", combat.stage)
	end

	-- Buffs for the current stage (stage 0 is the base): the brain reads speeds and attack
	-- damage from its archetype, so it gets a buffed copy; ability params are raised in place.
	local function applyStats()
		local buffed = KillerKnockout.buffedStats({
			toughness = k.toughness,
			movement = k.movement,
			attacks = k.attacks,
			abilities = k.abilities,
		}, combat.stage, knockoutConfig)
		local arch = table.clone(k)
		arch.toughness = buffed.toughness
		arch.movement = buffed.movement
		arch.attacks = buffed.attacks
		brain.archetype = arch
		for i, def in abilityDefs do
			for key, value in buffed.abilities[i] do
				if type(value) == "number" then
					def[key] = value
				end
			end
		end
	end

	local function emit(kind: string, camped: boolean, lastHit: Player?)
		local callback = opts.onLifeEvent
		local questHook = KillerAI.onQuestEvent
		if not callback and not questHook then
			return
		end
		local event: LifeEvent = {
			kind = kind,
			killerUid = uid,
			killerId = k.id,
			killerName = k.name,
			stage = combat.stage,
			barIndex = combat.barIndex,
			position = root.Position,
			camped = camped,
			lastHit = lastHit,
			damageByUserId = table.clone(combat.damageByUserId),
			totalDamageByUserId = table.clone(combat.totalDamageByUserId),
		}
		if questHook then -- the one quest report site (OT-139)
			local questOk, questErr = pcall(function(): any
				questHook(event)
				return nil
			end)
			if not questOk then
				warn(`[KillerAI] quest report failed: {questErr}`)
			end
		end
		if callback then
			local ok, err = pcall(function(): any
				callback(event)
				return nil
			end)
			if not ok then
				warn(`[KillerAI] onLifeEvent({kind}) failed: {err}`)
			end
		end
	end

	-- OT-193 (enemy_levels.md section 4.1): the level's scale, applied once, when the level
	-- arrives (at spawn, or at raid start for a killer placed before anyone deployed, before
	-- anything can hit it). Health, attack damage (never past Config.Enemy.KillerHitCap),
	-- senses and ability cooldowns move; speeds, windup, recovery, ranges and the knockout loop
	-- do not. A killer with no level stays level 5: exactly today's numbers.
	local function applyLevel(lv: number)
		local scaled = KillerSchema.levelled(k, KillerSchema.levelScale(k, lv, Config.Enemy), Config.Enemy.KillerHitCap)
		if scaled == k then
			return
		end
		k = scaled
		local life = combat :: any
		local ratio = if life.maxHealth > 0 then life.health / life.maxHealth else 1
		life.baseToughness = k.toughness
		life.baseAttacks = k.attacks
		life.baseAbilities = k.abilities
		local buffed = KillerKnockout.buffedStats({
			toughness = life.baseToughness,
			movement = life.baseMovement,
			attacks = life.baseAttacks,
			abilities = life.baseAbilities,
		}, life.stage, knockoutConfig)
		life.toughness = buffed.toughness
		life.attacks = buffed.attacks
		life.abilities = buffed.abilities
		life.maxHealth = buffed.maxHealth
		life.health = life.maxHealth * ratio
		applyStats() -- the brain's archetype and the ability params follow the levelled data
		publishLife(os.clock())
	end

	local level: number? = nil
	local function rollLevel(): number?
		if level == nil then
			local service = levelService()
			level = if service then service.levelForSpawn("killer", k.id, home) else nil
			if level ~= nil then
				model:SetAttribute("ex_level", level)
				applyLevel(level)
			end
		end
		return level
	end
	rollLevel() -- a killer spawned once the raid has begun; else RaidManager asks at raid start

	local self: Killer
	self = {
		rollLevel = rollLevel,
		id = k.id,
		uid = uid,
		name = k.name,
		model = model,
		root = root,
		home = home,
		radius = radius,
		reach = radius * k.territory.leash,
		state = function()
			return if present then brain.state else "dead"
		end,
		lure = function(pos: Vector3): boolean
			return present and KillerBrain.lure(brain, pos, os.clock())
		end,
		isPresent = function()
			return present
		end,
		isTargetable = function()
			return present and not Combat.isHarmless(combat, os.clock())
		end,
		life = function()
			return combat
		end,
		stop = function()
			running = false
			setChasing(nil)
			model:Destroy()
		end,
		takeHit = function(w: any, attacker: Player)
			local now = os.clock()
			local last = lastHitBy[attacker]
			if last and now - last < Config.KillerHitInvulnerability then
				return {
					damage = 0,
					stunAdded = 0,
					stunned = false,
					knockedOut = false,
					finished = false,
					retreated = false,
					stage = combat.stage,
					ignored = true,
				}
			end
			lastHitBy[attacker] = now
			local healthBefore = combat.health
			-- OT-293: an ambush on an unaware killer is a small bonus (bosses stay dangerous)
			local ambush = ambushMult("killer", root, brain.state, brain.targetId, attacker)
			if ambush > 1 and type(w) == "table" and type(w.damage) == "number" then
				w = table.clone(w)
				w.damage *= ambush
			end
			local r = Combat.hit(combat, k.toughness, w, now)
			if not r.ignored then
				local troot = Zones.rootOf(attacker)
				local state = brain.state
				local fighting = state == "chase" or state == "windup" or state == "attack" or state == "recover"
				KillerKnockout.recordDamage(
					combat,
					attacker.UserId,
					math.min(r.damage, healthBefore),
					if troot then troot.Position else nil,
					home,
					fighting
				)
				local downed = r.knockedOut or r.finished
				if troot and not downed then
					byPlayer[attacker.UserId] = attacker
					KillerBrain.provoke(brain, attacker.UserId, troot.Position, now)
				end
				if downed then
					local camped = KillerKnockout.isSpawnCamped(combat, home, now, knockoutConfig)
					r.camped = camped
					-- a camped finish earns no drive-off credit (RaidManager reads `retreated`)
					r.retreated = r.finished and not camped
					speedOverride = nil
					setChasing(nil)
					publishLife(now)
					if r.finished then
						-- final death: record it, tell the hook (loot is OT-059), then leave the map
						model:SetAttribute("State", "dead")
						for _, hnd in handles do
							if hnd.onState then
								hnd.onState(state, "dead")
							end
						end
						emit("finished", camped, attacker)
						setPresent(false)
					else
						emit("knockout", camped, attacker)
					end
				else
					model:SetAttribute("Health", combat.health)
				end
			end
			return r
		end,
	}
	table.insert(active, self)

	-- ------------------------------------------------------------ loop
	-- One loop iteration. It runs under pcall below: an error used to end this killer's loop for
	-- good (the thread died, the killer stood still), which looks like a killer that never shows up.
	local function tick()
		if not opts.isActive() then
			setChasing(nil)
			humanoid:MoveTo(root.Position)
			return
		end
		local now = os.clock()
		local lifeEvent = Combat.tick(combat, k.toughness, STEP, now)
		if lifeEvent == "revived" then
			-- up where it fell, at full buffed health
			waypoints = {}
			pathGoal = nil
			applyStats()
			publishLife(now)
			if k.sounds and k.sounds.chase then
				SoundFx.play(k.sounds.chase, root)
			else
				-- Bosses without their own sounds (cartoon bosses) keep the uploaded stinger.
				SoundFx.play("chase_stinger", root)
			end
			emit("revived", false, nil)
		elseif lifeEvent == "respawned" then
			-- 5 minutes after the final death: back at home, base power, empty books
			brain = KillerBrain.new(k, lcg)
			ctx.brain = brain
			speedOverride = nil
			waypoints = {}
			pathGoal = nil
			applyStats()
			setPresent(true)
			model:SetAttribute("State", "wander")
			publishLife(now)
			emit("respawned", false, nil)
		end
		if not present then
			return
		end
		local harmless = Combat.isHarmless(combat, now)
		local heard = Noise.heardAt(root.Position, lastHeard, k.senses.hearing)
		lastHeard = now
		local intent = KillerBrain.step(brain, {
			now = now,
			dt = STEP,
			pos = root.Position,
			home = home,
			radius = radius,
			wanderPoints = opts.wanderPoints,
			visible = sense(),
			heard = if heard then heard.position else nil,
			stunned = Combat.isStunned(combat, now),
			knockedOut = Combat.isKnockedOut(combat, now),
			dead = Combat.isDead(combat, now),
		})
		local state = intent.state
		if state == "chase" or state == "windup" or state == "attack" or state == "recover" then
			combat.enteredChaseThisLife = true
		end
		if intent.changed then
			model:SetAttribute("State", state)
			if k.id == "shade" and state == "chase" and intent.previous ~= "recover" then
				local target = targetPlayer()
				if target and opts.isLit(target) then
					SoundFx.play("shade_flicker", root)
				end
			end
			if state == "windup" then
				hitThisAttack = false
				if weapon then
					weapon.Material = Enum.Material.Neon -- telegraph
				end
			elseif state == "attack" then
				SoundFx.play(k.sounds.attack, root)
			elseif intent.previous == "attack" and weapon then
				weapon.Material = Enum.Material.Metal
			end
			for _, hnd in handles do
				if hnd.onState then
					hnd.onState(intent.previous, state)
				end
			end
		end
		if not harmless then -- a downed killer runs no ability: no reveal, blink, burst or new trap
			for _, hnd in handles do
				if hnd.tick then
					hnd.tick(STEP, intent)
				end
			end
		end

		local hunting = state == "chase" or state == "windup" or state == "attack" or state == "recover"

		-- attack hit check
		if state == "attack" and not hitThisAttack and intent.attack then
			local target = targetPlayer()
			local troot = target and Zones.rootOf(target)
			if
				target
				and troot
				and (troot.Position - root.Position).Magnitude <= intent.attack.hitRange
				and lineOfSight(target, troot.Position) -- no hits through walls
			then
				hitThisAttack = true
				opts.damagePlayer(target, intent.attack.damage, k.name)
			end
		end

		-- movement
		if speedOverride and now >= overrideUntil then
			speedOverride = nil
		end
		if not (speedOverride and state == "chase") then
			-- outside a burst the heading simply follows the body
			local lv = root.CFrame.LookVector
			if math.abs(lv.X) + math.abs(lv.Z) > 1e-3 then
				heading = Vector3.new(lv.X, 0, lv.Z).Unit
			end
		end
		local speed = if speedOverride and state == "chase" then speedOverride else intent.speed
		if state == "attack" and intent.attack and intent.attack.kind == "lunge" then
			speed = intent.attack.lungeSpeed
		end
		humanoid.WalkSpeed = speed

		-- Watchdog (KillerWatch): a killer outside the world, or one that keeps trying to walk and goes
		-- nowhere, is helped. While chasing the window is short (a survivor is waiting): recompute the
		-- path, then put it back near its target at an unseen spawn-like point, then give the chase up.
		-- Never in front of a survivor: a repositioned killer lands out of every survivor's sight.
		local inChase = state == "chase"
		local verdict = KillerWatch.step(
			watch,
			now,
			root.Position,
			home,
			intent.moveTo ~= nil,
			speed,
			inChase,
			if inChase then pathFails else 0
		)
		if verdict then
			local survivors: { Vector3 } = {}
			local nearest = math.huge
			for _, player in opts.targets() do
				local troot = Zones.rootOf(player)
				if troot then
					table.insert(survivors, troot.Position)
					nearest = math.min(nearest, (troot.Position - root.Position).Magnitude)
				end
			end
			waypoints = {}
			pathGoal = nil
			local function putBack(at: Vector3, why: string)
				warn(`[KillerAI] {k.id} was {why} at {root.Position}, putting it back at {at}`)
				model:PivotTo(CFrame.new(at))
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero
				watch = KillerWatch.new()
				pathFails, pathOk, forcePath = 0, true, false
				stuckHoldUntil = 0
			end
			if verdict == "lost" then
				putBack(home, "lost")
				return
			elseif inChase then
				stuckHoldUntil = now + 3
				local action = KillerWatch.chaseAction(watch.strikes)
				if action == "repath" then
					forcePath = true -- walk the path, not the straight line, from now on
					lastPathAt = -math.huge
					pathFails = 0
				elseif action == "reposition" then
					local target = intent.moveTo or home
					local spot = KillerWatch.pickReposition(
						opts.repositionPoints or {},
						target,
						survivors,
						home,
						radius * k.territory.leash,
						opts.repositionOk or function(_: Vector3): boolean
							return true
						end,
						function(p: Vector3): boolean -- seen by any survivor?
							for _, player in opts.targets() do
								local troot = Zones.rootOf(player)
								if troot then
									local eye = troot.Position + Vector3.new(0, 1.5, 0)
									local seenParams = RaycastParams.new()
									seenParams.FilterType = Enum.RaycastFilterType.Exclude
									local ignore: { Instance } = { model }
									if player.Character then
										table.insert(ignore, player.Character)
									end
									seenParams.FilterDescendantsInstances = ignore
									local blocked = workspace:Raycast(eye, p - eye, seenParams)
									if blocked == nil then
										return true
									end
								end
							end
							return false
						end
					)
					if spot then
						putBack(spot, "stuck chasing")
						forcePath = true
						watch.strikes = 2 -- still stuck after this: the chase is given up
						return
					end
				else
					-- it keeps failing: the survivor is out of reach, so the chase is over
					warn(`[KillerAI] {k.id} gave up a chase it could not make progress in at {root.Position}`)
					KillerBrain.abandon(brain, now, Config.Pressure.EngagedDelay / 3)
					setChasing(nil)
					model:SetAttribute("State", brain.state)
					watch = KillerWatch.new()
					pathFails, pathOk, forcePath = 0, true, false
					return
				end
			elseif watch.strikes >= 2 and nearest > 50 then
				putBack(home, "stuck")
				return
			end
		end
		if not inChase then
			forcePath = false
		end
		-- reachable: a straight line (or a short hop) or a path that works
		local reachable = true
		if intent.moveTo and speed > 0 then
			local gap = (intent.moveTo - root.Position).Magnitude
			local close = gap < 12
			-- windup, attack and recover are short straight-line moves; a chase walks straight only
			-- where it can see its goal (otherwise the path, and the path's detours, take it round walls)
			local straight = close
				or (hunting and not inChase)
				or (inChase and not forcePath and clearTo(intent.moveTo))
			reachable = straight or pathOk
			local turnRate = k.movement.burstTurnRate
			if straight and speedOverride and state == "chase" and turnRate then
				-- Burst: the heading turns slowly toward the target (jukeable).
				waypoints = {}
				pathGoal = nil
				local to = intent.moveTo - root.Position
				local hx, hz = KillerBrain.turnToward(heading.X, heading.Z, to.X, to.Z, math.rad(turnRate) * STEP)
				heading = Vector3.new(hx, 0, hz)
				humanoid:MoveTo(root.Position + heading * 10)
			elseif straight then
				waypoints = {}
				pathGoal = nil
				pathOk = true
				humanoid:MoveTo(intent.moveTo)
			else
				setGoal(intent.moveTo)
				followPath()
				if #waypoints == 0 then
					humanoid:MoveTo(intent.moveTo) -- no path: still walk at it (and say it is not reachable)
				end
			end
		else
			humanoid:MoveTo(root.Position)
			if intent.faceTo then
				local f = intent.faceTo
				local flat = Vector3.new(f.X, root.Position.Y, f.Z)
				if (flat - root.Position).Magnitude > 0.5 then
					root.CFrame = CFrame.lookAt(root.Position, flat)
				end
			end
		end

		-- The chase warning (music, "you are hunted"): only while this killer really pursues a survivor
		-- it can reach, near enough, and is not stuck (KillerWatch.warn). Not merely "its brain says chase".
		local target = if hunting then targetPlayer() else nil
		local troot = if target then Zones.rootOf(target) else nil
		local warned = KillerWatch.warn(warnState, now, {
			hunting = target ~= nil,
			distance = if troot then (troot.Position - root.Position).Magnitude else nil,
			reachable = reachable,
			stuck = now < stuckHoldUntil,
		})
		setChasing(if warned then target else nil)

		-- footsteps (silent while stalking if the archetype is stealthy)
		local stealthy = k.behavior.stealthWhileStalking and state == "stalk"
		local v = root.AssemblyLinearVelocity
		if not stealthy and Vector3.new(v.X, 0, v.Z).Magnitude > 2 and now - lastFootstep > FOOTSTEP_EVERY then
			lastFootstep = now
			SoundFx.play(k.sounds.footsteps, root)
		end
	end
	local lastWarnAt = -math.huge
	task.spawn(function()
		while running do
			task.wait(STEP)
			if not running then
				break
			end
			local ok, err = pcall(function(): any
				tick()
				return nil
			end)
			if not ok and os.clock() - lastWarnAt >= 10 then
				lastWarnAt = os.clock()
				warn(`[KillerAI] {k.id} tick failed, continuing: {err}`)
			end
		end
		setChasing(nil)
	end)

	return self
end

return KillerAI
