--!strict
-- Asset-free, server-owned rigs. The director calls stepEffects; no per-mob tasks.
local Physics = game:GetService("PhysicsService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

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

local MobRuntime = {}
local GROUP = "ExtractMobs"
local groupReady = false
local pool: { [string]: { Model } } = {}
local serial = 0
export type Hit = { damage: number, killed: boolean, staggered: boolean, ignored: boolean }
export type Mob = {
	id: string,
	uid: number,
	spawnedAt: number, -- the spawn clock's time (MobLoot: no drop from a mob killed right after it spawned)
	data: any,
	model: Model,
	root: BasePart,
	home: Vector3,
	humanoid: Humanoid,
	damageByUserId: { [number]: number },
	staggerUntil: number,
	carrying: boolean,
	carriedItem: string?,
	dormant: boolean,
	isAlive: () -> boolean,
	takeHit: (any, Player) -> Hit,
	despawn: () -> (),
}
export type Options = { data: any, position: Vector3, worldFolder: Instance, now: (() -> number)? }
type Fade = { mob: Mob, started: number, motes: { Part } }
local alive: { [number]: Mob } = {}
local fades: { [number]: Fade } = {}
local behaviorModules: { [string]: any }? = nil
local runtimeContext: any = nil
-- Attack bookkeeping. Every table is keyed by number; nothing here runs on its own clock:
-- the director's tick calls MobRuntime.act (or windup / attack / notice) with its `now`.
type Windup = { mob: Mob, attack: any, targetId: number, hitAt: number }
local attackers: { [number]: { [number]: number } } = {} -- target UserId -> mob uid -> engaged until
local windups: { [number]: Windup } = {} -- by mob uid
local noticed: { [number]: boolean } = {} -- by mob uid: already alerted for its current target
local lastAlertAt: number? = nil -- raid-wide (MobRules.alertAllowed)
local affected: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local deathHooked: { [Humanoid]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function rgb(v: { number }): Color3
	return Color3.fromRGB(v[1], v[2], v[3])
end

-- Static require map: behavior types are the fixed MobSchema.BehaviorTypes list.
local function behaviorFor(id: string): any?
	local modules = behaviorModules
	if not modules then
		local folder = Shared:WaitForChild("MobBehaviors")
		modules = {
			pack_thief = require(folder:WaitForChild("pack_thief")),
			shambler = require(folder:WaitForChild("shambler")),
			ambusher = require(folder:WaitForChild("ambusher")),
			drifter = require(folder:WaitForChild("drifter")),
			guard = require(folder:WaitForChild("guard")),
			circler = require(folder:WaitForChild("circler")),
		}
		behaviorModules = modules
	end
	return (modules :: { [string]: any })[id]
end

-- MobSounds (OT-093). Looked up by name so the older test harnesses, which give this module
-- a script.Parent without it, keep working: there it is nil and every call is skipped.
local requireByName: (any) -> any = require :: any
local function sound(mob: Mob, slot: string, now: number)
	local module = (script.Parent :: any).MobSounds
	if module then
		requireByName(module).play(mob, slot, now)
	end
end

-- EnemyLevelService (OT-192), looked up the same way: a harness without it spawns unlevelled.
local function levelService(): any?
	local ok, module = pcall(function()
		return (script.Parent :: any).EnemyLevelService
	end)
	return if ok and module then requireByName(module) else nil
end

local function rules(): any
	return require(Shared:WaitForChild("MobRules"))
end

local function effects(): any
	return require(script.Parent.MobEffects)
end

-- The windup tell: a MobTell attribute (clients may pose or flash on it) and glowing eyes.
local function setTell(mob: Mob, attackId: string?)
	mob.model:SetAttribute("MobTell", attackId)
	for _, part in mob.model:GetChildren() do
		if part:IsA("BasePart") and string.sub(part.Name, 1, 3) == "Eye" then
			part.Material = if attackId then Enum.Material.Neon else Enum.Material.Plastic
		end
	end
end

local function forgetMob(mob: Mob)
	if windups[mob.uid] then
		windups[mob.uid] = nil
		setTell(mob, nil)
	end
	noticed[mob.uid] = nil
	for _, byTarget in attackers do
		byTarget[mob.uid] = nil
	end
end

-- Restores a player's mob effects and frees their attacker slots (death, extraction).
function MobRuntime.clearPlayer(player: Player)
	affected[player] = nil
	attackers[player.UserId] = nil
	effects().clear(player)
end

-- Raid end (and a new raid): every effect is restored and all attack state is dropped.
function MobRuntime.reset()
	local players: { Player } = {}
	for player in affected do
		table.insert(players, player)
	end
	for _, player in players do
		MobRuntime.clearPlayer(player)
	end
	for _, pending in windups do
		setTell(pending.mob, nil)
	end
	table.clear(windups)
	table.clear(attackers)
	table.clear(noticed)
	lastAlertAt = nil
end

function MobRuntime.configure(context: any)
	MobRuntime.reset()
	runtimeContext = context
end

-- OT-194: the brain was made from the registry data; a levelled mob's brain reads its levelled
-- copy (senses, attack damage and cooldowns) from its first think or act on.
local function useLevelled(mob: Mob, brain: any)
	if type(brain) == "table" and brain.mob ~= mob.data and brain.mob ~= nil and brain.mob.id == mob.data.id then
		brain.mob = mob.data
	end
end

function MobRuntime.think(mob: Mob, brain: any, percept: any, intent: any): any
	useLevelled(mob, brain)
	local behavior = mob.data.behavior
	local module = behavior and behaviorFor(behavior.type)
	if module and module.think then
		return module.think(brain, percept, intent, behavior.params) or intent
	end
	return intent
end

local function targetOf(userId: number): Player?
	if not runtimeContext or not runtimeContext.alivePlayers then
		return nil
	end
	for _, player in runtimeContext.alivePlayers() do
		if player.UserId == userId then
			return player
		end
	end
	return nil
end

-- Marks the mob as engaged on a target until `untilAt`. MobRules.attackersAllowed caps the
-- other mobs already engaged on that player: a fourth mob is refused and has to wait.
local function engage(userId: number, uid: number, now: number, untilAt: number): boolean
	local byTarget = attackers[userId]
	if not byTarget then
		byTarget = {}
		attackers[userId] = byTarget
	end
	local others = 0
	for id, engagedUntil in byTarget do
		if engagedUntil <= now then
			byTarget[id] = nil
		elseif id ~= uid then
			others += 1
		end
	end
	if byTarget[uid] == nil and not rules().attackersAllowed(others, Config.Mobs.MaxAttackersPerTarget) then
		return false
	end
	byTarget[uid] = math.max(byTarget[uid] or -math.huge, untilAt)
	return true
end

local function hookDeath(player: Player)
	affected[player] = true
	local Zones = require(script.Parent.Zones)
	local humanoid = Zones.humanoidOf(player)
	if humanoid and not deathHooked[humanoid] then
		deathHooked[humanoid] = true
		humanoid.Died:Once(function()
			MobRuntime.clearPlayer(player)
		end)
	end
end

-- One mob_alert Noise when a mob first notices a player, through the raid-wide limiter.
function MobRuntime.notice(mob: Mob, brain: any, now: number): boolean
	if brain.targetId == nil then
		noticed[mob.uid] = nil
		return false
	end
	if noticed[mob.uid] then
		return false
	end
	noticed[mob.uid] = true
	local alert = mob.data.noise and mob.data.noise.alert
	if not alert or not rules().alertAllowed(lastAlertAt, now, Config.Mobs) then
		return false
	end
	lastAlertAt = now
	local Noise = require(script.Parent.Noise)
	Noise.emit(mob.root.Position, alert.radius, "mob_alert")
	sound(mob, "alert", now)
	return true
end

-- Starts an attack's windup: the tell shows now and the hit may land at now + windup.
function MobRuntime.windup(mob: Mob, attack: any, targetId: any, now: number): boolean
	if not runtimeContext or type(targetId) ~= "number" or type(attack) ~= "table" or not mob.isAlive() then
		return false
	end
	local player = targetOf(targetId)
	if not player then
		return false
	end
	local windup = math.max(0, attack.windup or 0)
	if not engage(player.UserId, mob.uid, now, now + windup + math.max(attack.recovery or 0.5, 0.5)) then
		return false
	end
	windups[mob.uid] = { mob = mob, attack = attack, targetId = targetId, hitAt = now + windup }
	setTell(mob, attack.id or attack.kind)
	sound(mob, "attack", now)
	return true
end

function MobRuntime.cancelWindup(mob: Mob)
	if windups[mob.uid] then
		windups[mob.uid] = nil
		setTell(mob, nil)
	end
end

local function applyEffect(mob: Mob, brain: any, effect: any, player: Player, root: BasePart): string?
	local MobEffects = effects()
	if effect.kind == "slow" then
		MobEffects.slow(player, effect.factor, effect.seconds)
	elseif effect.kind == "knockback" then
		-- Push the player away from the mob.
		MobEffects.knockback(player, root.Position - mob.root.Position, effect.studs)
	elseif effect.kind == "drain_battery" then
		MobEffects.drainBattery(player, effect.seconds)
	elseif effect.kind == "steal" then
		local ctx = runtimeContext
		local inv = if ctx.inventoryOf then ctx.inventoryOf(player) else nil
		if not inv then
			return nil
		end
		local stealCtx = {
			inv = inv,
			equipped = ctx.equippedOf,
			stealsSoFar = if ctx.stealsSoFar then ctx.stealsSoFar(player) else 0,
			sendInventory = ctx.sendInventory,
		}
		local itemId = MobEffects.steal(player, mob, stealCtx)
		if not itemId then
			return nil
		end
		-- MobLoot books the steal (per-raid cap; the item drops for the victim if the thief dies).
		if ctx.noteSteal and not ctx.noteSteal(mob, player, itemId, 1) then
			local Inventory = require(Shared:WaitForChild("Inventory"))
			local ItemDb = require(Shared:WaitForChild("ItemDb"))
			Inventory.add(inv, ItemDb, itemId, 1)
			mob.carriedItem = nil
			if ctx.sendInventory then
				ctx.sendInventory(player)
			end
			return nil
		end
		mob.carrying = true
		brain.carrying = true
		return itemId
	end
	return nil
end

-- Lands the attack whose windup started earlier. The hit needs that windup to be over, the
-- real distance from the mob to the target's root at this moment, and a free attacker slot.
-- Damage only goes through damagePlayerByMob (the health floor applies).
function MobRuntime.attack(mob: Mob, brain: any, attack: any, targetId: any, now: number): boolean
	local pending = windups[mob.uid]
	if not pending or pending.attack ~= attack or pending.targetId ~= targetId or now + 1e-6 < pending.hitAt then
		return false
	end
	MobRuntime.cancelWindup(mob)
	if not runtimeContext or not mob.isAlive() then
		return false
	end
	local player = targetOf(targetId)
	local Zones = require(script.Parent.Zones)
	local root = player and Zones.rootOf(player)
	if not player or not root or (root.Position - mob.root.Position).Magnitude > attack.range + 0.5 then
		return false
	end
	if not engage(player.UserId, mob.uid, now, now + math.max(attack.recovery or 0.5, 0.5)) then
		return false
	end
	if runtimeContext.damagePlayerByMob then
		runtimeContext.damagePlayerByMob(player, attack.damage or 0, mob.data.name)
	end
	hookDeath(player)
	local stolen = if attack.effect then applyEffect(mob, brain, attack.effect, player, root) else nil
	local module = behaviorFor(mob.data.behavior.type)
	if module and module.onAttackLanded then
		module.onAttackLanded(brain, { now = now }, attack, { hit = true, stolen = stolen ~= nil })
	end
	return true
end

-- The director's one call per mob per tick, after MobBrain.step: alert, windup, hit, cancel.
function MobRuntime.act(mob: Mob, brain: any, intent: any, now: number): boolean
	useLevelled(mob, brain)
	MobRuntime.notice(mob, brain, now)
	if intent.attack then
		return MobRuntime.attack(mob, brain, intent.attack, intent.targetId, now)
	end
	if brain.pending then
		if not windups[mob.uid] and not MobRuntime.windup(mob, brain.pending, brain.targetId, now) then
			brain.pending = nil -- over the attacker cap: circle or wait and try again later
		end
	elseif windups[mob.uid] then
		MobRuntime.cancelWindup(mob)
	end
	return false
end

local function primitive(name: string, size: Vector3, tint: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color = name, size, tint
	p.Shape = shape or Enum.PartType.Block
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	return p
end

function MobRuntime.buildRig(data: any): Model
	-- OT-091: the optional look.light becomes one shadowless PointLight (never a SpotLight), off
	-- until syncLights turns it on, on the orb's Core or else the `lantern` part. It adds no part.
	local function withLight(rig: Model): Model
		local spec = data.look.light
		if type(spec) ~= "table" then
			return rig
		end
		local orb = data.look.shape == "orb"
		local holder = rig:FindFirstChild(if orb then "Core" else "lantern")
		if not (holder and holder:IsA("BasePart")) then
			return rig
		end
		local light = Instance.new("PointLight")
		light.Name = MobRuntime.LightName
		light.Color = rgb(spec.color)
		light.Brightness = math.min(spec.brightness or (if orb then 0.5 else 1), Config.Mobs.MaxLightBrightness)
		light.Range = math.min(spec.range or 8, Config.Mobs.MaxLightRange)
		light.Shadows = false
		light.Enabled = false
		light.Parent = holder
		return rig
	end
	-- A real Shared tree provides the authored registry. Older stock-only
	-- Lune harnesses supply a table in its place and keep the fallback path.
	if typeof(Shared) == "Instance" then
		local custom = require(Shared:WaitForChild("MobRigs")).build(data)
		if custom then
			return withLight(custom)
		end
	end
	local m = Instance.new("Model")
	local look = data.look
	local h: number = look.height
	local body, accent = rgb(look.body), rgb(look.accent)
	local orb = look.shape == "orb"
	local four = look.shape == "quadruped"
	local low = four or look.shape == "crawler"
	local root = primitive(
		"HumanoidRootPart",
		Vector3.new(math.max(0.65, h * 0.22), math.max(0.65, h * 0.22), math.max(0.65, h * 0.22)),
		body,
		nil
	)
	root.Transparency, root.CanCollide, root.CanQuery, root.Massless = 1, true, true, false
	root.Parent, m.PrimaryPart = m, root
	local count = 1
	local function append(name: string, dim: Vector3, offset: Vector3, tint: Color3, shape: Enum.PartType?)
		if count >= Config.Mobs.MaxPartsPerMob then
			return
		end
		count += 1
		local p = primitive(name, h * dim, tint, shape)
		p.CFrame = root.CFrame * CFrame.new(h * offset)
		p.Parent = m
		local joint = Instance.new("Motor6D")
		joint.Name = name .. "Joint"
		joint.Part0, joint.Part1, joint.C0 = root, p, CFrame.new(h * offset)
		joint.Parent = root
	end
	if orb then
		append("Core", Vector3.new(0.54, 0.54, 0.54), Vector3.zero, body, Enum.PartType.Ball)
		append("Rim", Vector3.new(0.66, 0.12, 0.66), Vector3.new(0, -0.06, 0), accent, Enum.PartType.Ball)
	elseif low then
		append("Body", Vector3.new(0.45, 0.25, if four then 0.73 else 0.58), Vector3.zero, body, nil)
		append("Head", Vector3.new(0.31, 0.3, 0.31), Vector3.new(0, 0.10, -0.32), accent, nil)
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				append(
					"Paw" .. x .. "_" .. z,
					Vector3.new(0.15, if four then 0.3 else 0.15, 0.18),
					Vector3.new(0.22 * x, -0.14, 0.22 * z),
					body,
					nil
				)
			end
		end
	else
		append("Body", Vector3.new(0.38, 0.4, 0.26), Vector3.new(0, 0.06, 0), body, nil)
		append("Head", Vector3.new(0.27, 0.27, 0.25), Vector3.new(0, 0.38, 0), accent, Enum.PartType.Ball)
		for _, x in { -1, 1 } do
			append("Arm" .. x, Vector3.new(0.15, 0.37, 0.15), Vector3.new(0.27 * x, 0.045, 0), body, nil)
			append("Leg" .. x, Vector3.new(0.17, 0.37, 0.18), Vector3.new(0.11 * x, -0.31, 0), accent, nil)
		end
	end
	if look.eyes then
		for _, x in { -1, 1 } do
			append(
				"Eye" .. x,
				Vector3.new(0.06, 0.06, 0.04),
				if orb
					then Vector3.new(0.09 * x, 0.07, -0.24)
					elseif low then Vector3.new(0.10 * x, 0.15, -0.47)
					else Vector3.new(0.075 * x, 0.42, -0.11),
				rgb(look.eyes),
				Enum.PartType.Ball
			)
		end
	end
	local headY, headZ = if low then 0.28 elseif orb then 0.27 else 0.52, if low then -0.32 else 0
	local specs: { [string]: { Vector3 } } = {
		hat = { Vector3.new(0.35, 0.11, 0.28), Vector3.new(0, headY, headZ) },
		ears = { Vector3.new(0.32, 0.12, 0.11), Vector3.new(0, headY + 0.05, headZ) },
		horns = { Vector3.new(0.28, 0.13, 0.09), Vector3.new(0, headY + 0.15, headZ) },
		antlers = { Vector3.new(0.42, 0.08, 0.10), Vector3.new(0, headY + 0.23, headZ) },
		leaves = { Vector3.new(0.36, 0.07, 0.25), Vector3.new(0, headY - 0.08, headZ + 0.2) },
		spikes = { Vector3.new(0.16, 0.15, 0.44), Vector3.new(0, 0.23, 0.24) },
		sack = { Vector3.new(0.36, 0.3, 0.19), Vector3.new(0, 0.05, 0.23) },
		tail = { Vector3.new(0.08, 0.09, 0.34), Vector3.new(0, -0.03, 0.46) },
		lantern = { Vector3.new(0.13, 0.18, 0.13), Vector3.new(-0.23, -0.12, -0.14) },
		pickaxe = { Vector3.new(0.10, 0.41, 0.12), Vector3.new(0.32, -0.08, -0.17) },
	}
	local extras: { string } = look.extras or {}
	for _, extra in extras do
		local spec = specs[extra]
		if spec then
			append(extra, spec[1], spec[2], accent, nil)
		end
	end
	local humanoid = Instance.new("Humanoid")
	humanoid.RequiresNeck = false
	humanoid.BreakJointsOnDeath = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HipHeight = h * (if orb then 0.42 elseif low then 0.19 else 0.35)
	humanoid.Parent = m
	return withLight(m)
end

function MobRuntime.spawn(opts: Options): Mob
	if not groupReady then
		groupReady = pcall(function()
			if not Physics:IsCollisionGroupRegistered(GROUP) then
				Physics:RegisterCollisionGroup(GROUP)
			end
			Physics:CollisionGroupSetCollidable(GROUP, GROUP, false)
		end)
	end
	serial += 1
	local uid, data, now = serial, opts.data, opts.now or os.clock
	local stack = pool[data.id] or {}
	pool[data.id] = stack
	local m = table.remove(stack) or MobRuntime.buildRig(data)
	local root = m.PrimaryPart :: BasePart
	local hum = m:FindFirstChildOfClass("Humanoid") :: Humanoid
	for _, v in
		{
			Enum.HumanoidStateType.Jumping,
			Enum.HumanoidStateType.Climbing,
			Enum.HumanoidStateType.Swimming,
			Enum.HumanoidStateType.FallingDown,
			Enum.HumanoidStateType.Ragdoll,
			Enum.HumanoidStateType.Seated,
			Enum.HumanoidStateType.Dead,
		}
	do
		hum:SetStateEnabled(v, false)
	end
	-- OT-192: the spawn's level from the raid's roll. OT-194 (enemy_levels.md section 4.2): the
	-- level's scale is applied once, here: the mob runs on a levelled copy of its data (more or
	-- less health, harder or softer hits, keener senses, shorter cooldowns, within MobRules'
	-- caps). A mob with no level, and any level-5 mob, runs on its data unchanged.
	local service = levelService()
	local level: number? = if service then service.levelForSpawn("mob", data.id, opts.position) else nil
	if level ~= nil then
		local EnemyLevel = require(Shared:WaitForChild("EnemyLevel")) :: any
		data = rules().levelled(data, EnemyLevel.mobScale(level))
	end
	local health: number = data.stats.health
	local released = false
	local credit: { [number]: number } = {}
	m.Name = data.name
	m:SetAttribute("MobId", data.id)
	m:SetAttribute("MobUid", uid)
	m:SetAttribute("MobHealth", health)
	m:SetAttribute("MobState", "idle")
	m:SetAttribute("ex_level", level) -- a pooled rig drops its old one; the debug overlay reads it
	if groupReady then
		root.CollisionGroup = GROUP
	end
	root.Anchored, root.CanCollide, root.CanQuery = false, true, true
	hum.MaxHealth, hum.Health, hum.WalkSpeed = health, health, data.stats.walkSpeed
	m:PivotTo(CFrame.new(opts.position))
	m.Parent = opts.worldFolder
	root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	pcall(function()
		root:SetNetworkOwner(nil)
	end)

	local mob: Mob
	mob = {
		id = data.id,
		uid = uid,
		spawnedAt = now(),
		data = data,
		model = m,
		root = root,
		home = opts.position,
		humanoid = hum,
		damageByUserId = credit,
		staggerUntil = -math.huge,
		carrying = false,
		carriedItem = nil,
		dormant = false,
		isAlive = function()
			return not released and health > 0 and m.Parent ~= nil
		end,
		despawn = function()
			if released then
				return
			end
			released = true
			alive[uid] = nil
			forgetMob(mob)
			local fade = fades[uid]
			if fade then
				for _, p in fade.motes do
					p:Destroy()
				end
				fades[uid] = nil
			end
			m.Parent = nil
			m:ScaleTo(1)
			for _, p in m:GetChildren() do
				if p:IsA("BasePart") and p ~= root then
					p.Transparency = 0
				end
			end
			if #stack < Config.Mobs.MaxAlive then
				table.insert(stack, m)
			else
				m:Destroy()
			end
		end,
		takeHit = function(weapon, player)
			local amount = weapon.damage
			if not mob.isAlive() or type(amount) ~= "number" or not (amount > 0 and amount < math.huge) then
				return { damage = 0, killed = false, staggered = false, ignored = true }
			end
			-- OT-293: an ambush (unaware mob, Rifter crouched or behind) hits harder, on the server
			local ambush = ambushMult("mob", root, m:GetAttribute("MobState"), nil, player)
			if ambush > 1 then
				amount *= ambush
				m:SetAttribute("Ambushed", os.clock())
			end
			local damage = math.min(health, amount)
			health -= damage
			credit[player.UserId] = (credit[player.UserId] or 0) + damage
			m:SetAttribute("MobHealth", health)
			hum.Health = math.max(1, health) -- do not permanently kill a pooled Humanoid
			local killed = health <= 0
			sound(mob, if killed then "death" else "hurt", now())
			mob.staggerUntil = now() + 0.4
			if killed then
				alive[uid] = nil
				forgetMob(mob)
				m:SetAttribute("MobState", "defeated")
				root.CanCollide, root.CanQuery, root.Anchored = false, false, true
				hum.WalkSpeed = 0
				local motes: { Part } = {}
				for i = 1, 3 do
					local mote =
						primitive("MobMote", Vector3.new(0.15, 0.15, 0.15), rgb(data.look.accent), Enum.PartType.Ball)
					mote.Anchored, mote.Material = true, Enum.Material.Neon
					mote.Position = root.Position + Vector3.new((i - 2) * 0.3, 0.2, 0)
					mote.Parent = opts.worldFolder
					table.insert(motes, mote)
				end
				fades[uid] = { mob = mob, started = now(), motes = motes }
			end
			return { damage = damage, killed = killed, staggered = not killed, ignored = false }
		end,
	}
	alive[uid] = mob
	return mob
end

function MobRuntime.stepEffects(now: number)
	for _, fade in fades do
		local t = math.clamp((now - fade.started) / 0.6, 0, 1)
		if t == 1 then
			fade.mob.despawn()
			continue
		end
		local mob = fade.mob
		mob.model:ScaleTo(1 - 0.68 * t)
		for _, p in mob.model:GetChildren() do
			if p:IsA("BasePart") and p ~= mob.root then
				p.Transparency = t
			end
		end
		for i, p in fade.motes do
			p.Transparency = t
			p.Position = mob.root.Position + Vector3.new((i - 2) * (0.3 + t), 0.2 + t * 1.3, 0)
		end
	end
end

-- Mob lights (OT-091, docs/mobs.md section 11): the name of the one PointLight buildRig adds,
-- how near a player a mob must be for its light to show, and the lights lit last call.
MobRuntime.LightName = "MobLight"
MobRuntime.LightRadius = 60
local litLights: { [PointLight]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- Once per director tick: light at most Config.Mobs.MaxLitMobs mob lights, only for live,
-- awake mobs within LightRadius studs of a player, nearest first (ties by lowest uid). Every
-- other mob light, including a dead or pooled mob's, is switched off. `mobs` defaults to the
-- live mobs. Graphics-quality gating stays client-side (a follow-up).
function MobRuntime.syncLights(mobs: { Mob }?, playerPositions: { Vector3 })
	type Candidate = { light: PointLight, dist: number, uid: number }
	local candidates: { Candidate } = {}
	local list: { Mob } = mobs or MobRuntime.list()
	for _, mob in list do
		if mob.isAlive() and not mob.dormant then
			local found = mob.model:FindFirstChild(MobRuntime.LightName, true)
			if found and found:IsA("PointLight") then
				local nearest = math.huge
				for _, pos in playerPositions do
					nearest = math.min(nearest, (mob.root.Position - pos).Magnitude)
				end
				if nearest <= MobRuntime.LightRadius then
					table.insert(candidates, { light = found, dist = nearest, uid = mob.uid })
				end
			end
		end
	end
	table.sort(candidates, function(a: Candidate, b: Candidate): boolean
		if a.dist ~= b.dist then
			return a.dist < b.dist
		end
		return a.uid < b.uid
	end)
	local chosen: { [PointLight]: boolean } = {}
	for i = 1, math.min(#candidates, Config.Mobs.MaxLitMobs) do
		chosen[candidates[i].light] = true
	end
	for light in litLights do
		if not chosen[light] then
			light.Enabled = false
			litLights[light] = nil
		end
	end
	for light in chosen do
		light.Enabled = true
		litLights[light] = true
	end
end

function MobRuntime.list(): { Mob }
	local result: { Mob } = {}
	for _, mob in alive do
		if mob.isAlive() then
			table.insert(result, mob)
		end
	end
	return result
end

return MobRuntime
