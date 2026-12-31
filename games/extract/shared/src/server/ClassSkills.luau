--!strict
-- Server side of the class combat kits (OT-286, Bible rev 39 D169): the Dodge and UseSkill
-- requests. Every check is here: the Rifter is alive in the raid (Movement.active), off
-- cooldown and has the stamina; the slot is open at their level and their kit fills it.
-- Clients send no values (Dodge: none; UseSkill: the slot number only); every number comes
-- from DodgeRules and ClassKits.
--
-- Skill effects stay inside the combined caps (Bible 3.15): strikes hit mobs only (never
-- killers or bosses), heals never pass max health, nothing changes sprint speed. Each cast
-- makes noise, so fighting stays louder than sneaking (D170).
--
-- Cooldowns reach the client as player attributes holding a server time
-- (workspace:GetServerTimeNow()): DodgeReadyAt and SkillReadyAt1..4. SkillSlots says how
-- many slots are open and ClassKit names the kit.
--
-- Class resource pools (OT-294, D171): each cast also checks and spends the class resource
-- (ClassResources), once, and a refused cast spends nothing. Regen, Build & Spend gains and
-- decay, and pip recovery all run here; clients never send a resource value. The pool
-- reaches the client as ClassResource, ClassResourceMax, ClassResourceName and
-- ClassResourceFamily.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClassKits = require(Shared:WaitForChild("ClassKits"))
local ClassResources = require(Shared:WaitForChild("ClassResources"))
local DodgeRules = require(Shared:WaitForChild("DodgeRules"))
local LevelCurve = require(Shared:WaitForChild("LevelCurve"))
local RemoteArgs = require(Shared:WaitForChild("RemoteArgs"))

local AntiCheat = require(script.Parent.AntiCheat)
local MobLoot = require(script.Parent.MobLoot)
local MobRuntime = require(script.Parent.MobRuntime)
local Movement = require(script.Parent.Movement)
local Noise = require(script.Parent.Noise)
local ProfileStore = require(script.Parent.ProfileStore)
local Remotes = require(script.Parent.Remotes)
local SoundFx = require(script.Parent.SoundFx)
local Stealth = require(script.Parent.Stealth)
local Zones = require(script.Parent.Zones)

local ClassSkills = {}

type State = {
	used: { [string]: number },
	healing: number,
	pool: ClassResources.Pool?,
	tickAt: number,
	vanishSlot: number, -- OT-486: where Vanish sits (1 to 3, 0 = swapped out)
}
local states: { [Player]: State } = setmetatable({}, { __mode = "k" }) :: any

local function state(player: Player): State
	local s = states[player]
	if not s then
		s = { used = {}, healing = 0, pool = nil, tickAt = os.clock(), vanishSlot = ClassKits.DefaultVanishSlot }
		states[player] = s
	end
	return s :: State
end

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

-- The Rifter's kit and level. The class profile field does not exist yet: a `Class`
-- attribute (set by the future class pick) chooses the kit, else the Default kit.
function ClassSkills.kitOf(player: Player): ClassKits.Kit
	return ClassKits.forClass(player:GetAttribute("Class"))
end

function ClassSkills.levelOf(player: Player): number
	local profile = ProfileStore.get(player)
	local xp = if type(profile) == "table" and type(profile.xp) == "number" then profile.xp else 0
	return LevelCurve.level(xp)
end

-- The shared Resource stat (D171) from gear and consumables. Nothing feeds it yet: gear
-- affixes (OT-288) and tonics add their Mods here once a Rifter can equip them.
function ClassSkills.resourceMods(_player: Player): { ClassResources.Mods }
	return {}
end

local function publishPool(player: Player, pool: ClassResources.Pool)
	player:SetAttribute("ClassResource", ClassResources.shown(pool))
	player:SetAttribute("ClassResourceMax", pool.max)
	player:SetAttribute("ClassResourceName", pool.name)
	player:SetAttribute("ClassResourceFamily", pool.family)
end

-- The Rifter's class resource pool, made fresh for their class (and again if it changes).
function ClassSkills.poolOf(player: Player): ClassResources.Pool
	local s = state(player)
	local classId = ClassSkills.kitOf(player).id
	local pool = s.pool
	if not pool or pool.classId ~= classId then
		local made = ClassResources.new(classId, ClassResources.modifiers(ClassSkills.resourceMods(player)), os.clock())
		s.pool = made
		s.tickAt = os.clock()
		publishPool(player, made)
		return made
	end
	return pool
end

-- A new life (a new raid) starts with a fresh pool.
function ClassSkills.resetPool(player: Player)
	state(player).pool = nil
	ClassSkills.poolOf(player)
end

local function gain(player: Player, kind: string, times: number)
	local pool = ClassSkills.poolOf(player)
	local now = os.clock()
	for _ = 1, times do
		ClassResources.gain(pool, kind, now)
	end
	player:SetAttribute("ClassResource", ClassResources.shown(pool))
end

-- OT-485 (spec 04 section 8, D318): a basic (weapon) hit that damaged an enemy builds class
-- resource on the server: 4 for Build & Spend, a third of a pip for Charges, scaled by the
-- capped gain modifier. `swing` is the result of Melee.swing (nil, a miss, a hit the target
-- ignored, a mob hit or a killer hit); Melee only aims at living mobs and targetable killers,
-- never at players, so a landed hit was on a living enemy. Returns the amount gained.
function ClassSkills.basicHit(player: Player, swing: any): number
	if type(swing) ~= "table" then
		return 0
	end
	local target = if swing.mob ~= nil then "mob" elseif swing.killer ~= nil then "killer" else nil
	if not ClassResources.basicHitCounts({ landed = swing.hit == true, target = target, wasAlive = true }) then
		return 0
	end
	local pool = ClassSkills.poolOf(player)
	local before = ClassResources.shown(pool)
	local got = ClassResources.gain(pool, "basic", os.clock())
	if ClassResources.shown(pool) ~= before then
		player:SetAttribute("ClassResource", ClassResources.shown(pool))
	end
	return got
end

-- OT-486 (spec 04 section 10, D243, D319): where Vanish sits for this Rifter (slot 3 by
-- default), and the swap: 1 to 3 places it in place of that signature skill, 0 swaps it
-- back out. Any other value is refused. Returns the placement now in force.
function ClassSkills.vanishSlotOf(player: Player): number
	return state(player).vanishSlot
end

-- Republish SkillReadyAt1..4 for what each slot now holds, from the cooldowns already
-- running: a swap moves skills between slots but never starts or clears a cooldown.
local function publishReadyAt(player: Player, s: State)
	local kit = ClassSkills.kitOf(player)
	local level = ClassSkills.levelOf(player)
	local now = os.clock()
	for slot = 1, #ClassKits.SlotLevels do
		local placed = ClassKits.slotSkill(kit, slot, level, s.vanishSlot)
		local left = 0
		if placed and placed.effect.kind == "vanish" then
			local at = player:GetAttribute("VanishReadyAt")
			left = if type(at) == "number" then math.max(0, at - serverNow()) else 0
		elseif placed then
			left = ClassKits.cooldownLeft(placed, now, s.used[placed.id])
		end
		player:SetAttribute("SkillReadyAt" .. slot, serverNow() + left)
	end
end

function ClassSkills.setVanishSlot(player: Player, slot: any): (boolean, number)
	local s = state(player)
	if slot ~= ClassKits.NoVanish and not (type(slot) == "number" and table.find(ClassKits.VanishSlots, slot)) then
		return false, s.vanishSlot
	end
	s.vanishSlot = slot
	player:SetAttribute("VanishSlot", slot)
	publishReadyAt(player, s)
	return true, slot
end

local function publish(player: Player)
	local kit = ClassSkills.kitOf(player)
	player:SetAttribute("ClassKit", kit.id)
	player:SetAttribute("VanishSlot", state(player).vanishSlot)
	player:SetAttribute("SkillSlots", math.min(#kit.skills, ClassKits.slotsOpen(ClassSkills.levelOf(player))))
end

-- Mobs alive within `radius` of `origin` with a clear line (no hits through walls).
local function mobsAround(player: Player, origin: Vector3, radius: number): { any }
	local out = {}
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	for _, mob in MobRuntime.list() do
		if mob.isAlive() then
			local d = mob.root.Position - origin
			if Vector3.new(d.X, 0, d.Z).Magnitude <= radius and math.abs(d.Y) <= 8 then
				local filter: { Instance } = { mob.model }
				if player.Character then
					table.insert(filter, player.Character)
				end
				params.FilterDescendantsInstances = filter
				if not workspace:Raycast(origin, d, params) then
					table.insert(out, mob)
				end
			end
		end
	end
	return out
end

local function applyStrike(player: Player, root: BasePart, effect: any): number
	local damage = math.min(effect.damage or 0, ClassKits.MaxStrikeDamage)
	local radius = math.min(effect.radius or 0, ClassKits.MaxStrikeRadius)
	local stun = math.min(effect.stun or 0, ClassKits.MaxStun)
	SoundFx.play("weapon_swing", root)
	Noise.emit(root.Position, effect.noise or 30, "skill")
	local hits = 0
	for _, mob in mobsAround(player, root.Position, radius) do
		local r = mob.takeHit({ damage = damage, stun = stun }, player)
		if not r.ignored then
			hits += 1
			if not r.killed then
				mob.staggerUntil = math.max(mob.staggerUntil, os.clock() + stun)
			else
				MobLoot.onKill(mob) -- the same loot path as a swing kill
			end
		end
	end
	if hits > 0 then
		SoundFx.play("weapon_hit", root)
	end
	return hits
end

local function applyHeal(player: Player, humanoid: Humanoid, effect: any)
	local s = state(player)
	local total = math.min(effect.amount or 0, ClassKits.MaxHeal)
	local seconds = math.max(0.5, effect.seconds or 1)
	local ticks = math.max(1, math.floor(seconds / 0.5))
	s.healing += 1
	local token = s.healing
	task.spawn(function()
		for _ = 1, ticks do
			task.wait(seconds / ticks)
			-- a newer heal, death or leaving the raid ends this one
			if states[player] ~= s or s.healing ~= token or humanoid.Health <= 0 or not Movement.active(player) then
				return
			end
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + total / ticks)
		end
	end)
end

local function applyDecoy(root: BasePart, effect: any)
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	local dir = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
	local at = root.Position + dir * (effect.distance or 15)
	Noise.emit(at, effect.noise or 40, "decoy")
end

-- Casts the skill in `slot`. Returns the skill and nil, or nil and why it was refused.
function ClassSkills.use(player: Player, slot: number): (ClassKits.Skill?, string?)
	local humanoid = Zones.humanoidOf(player)
	local root = Zones.rootOf(player)
	if not humanoid or not root or humanoid.Health <= 0 or not Movement.active(player) then
		return nil, "inactive"
	end
	local kit = ClassSkills.kitOf(player)
	local skill = ClassKits.skillAt(kit, slot, ClassSkills.levelOf(player))
	local s = state(player)
	-- OT-486: Vanish in its slot replaces that signature skill. Stealth owns its cooldown
	-- and stealth rules (shared with the old Vanish control, so one cooldown for both), and
	-- it costs no class resource, as before.
	local placed = ClassKits.slotSkill(kit, slot, ClassSkills.levelOf(player), s.vanishSlot)
	if placed and placed.effect.kind == "vanish" then
		local ok, why = Stealth.vanish(player)
		if not ok then
			return nil, why
		end
		player:SetAttribute("SkillReadyAt" .. slot, serverNow() + placed.cooldown)
		return placed, nil
	end
	if not skill then
		return nil, "locked"
	end
	local now = os.clock()
	if ClassKits.cooldownLeft(skill, now, s.used[skill.id]) > 0 then
		return nil, "cooldown"
	end
	local pool = ClassSkills.poolOf(player)
	local cost = ClassResources.costOf(pool.family, skill)
	if not ClassResources.canSpend(pool, cost) then
		return nil, "resource"
	end
	local effect = skill.effect
	local hits = 0
	if effect.kind == "strike" then
		hits = applyStrike(player, root, effect)
	elseif effect.kind == "heal" then
		applyHeal(player, humanoid, effect)
	elseif effect.kind == "stamina" then
		Movement.refillStamina(player)
	elseif effect.kind == "decoy" then
		applyDecoy(root, effect)
	else
		return nil, "unknown"
	end
	-- spent exactly once, after the cast went through
	ClassResources.spend(pool, cost, now)
	player:SetAttribute("ClassResource", ClassResources.shown(pool))
	if hits > 0 then
		gain(player, "hit", math.min(hits, 3)) -- Build & Spend: up to 3 mobs count
	end
	s.used[skill.id] = now
	player:SetAttribute("SkillReadyAt" .. slot, serverNow() + skill.cooldown)
	return skill, nil
end

function ClassSkills.dodge(player: Player): (boolean, string?)
	local ok, why = Movement.dodge(player)
	if ok then
		player:SetAttribute("DodgeReadyAt", serverNow() + DodgeRules.Cooldown)
		gain(player, "dodge", 1)
		local root = Zones.rootOf(player)
		if root then
			Noise.emit(root.Position, 12, "dodge")
		end
	end
	return ok, why
end

local started = false
function ClassSkills.start()
	if started then
		return
	end
	started = true
	Remotes.on("Dodge", 0.2, function(player: Player, ...: any)
		if not RemoteArgs.none(...) then
			AntiCheat.flag(player, "bad_args", "Dodge")
			return
		end
		ClassSkills.dodge(player)
	end)
	Remotes.on("UseSkill", 0.2, function(player: Player, rawSlot: any, ...: any)
		local slot = RemoteArgs.integer(rawSlot, 1, #ClassKits.SlotLevels)
		if not slot or select("#", ...) > 0 then
			AntiCheat.flag(player, "bad_args", "UseSkill")
			return
		end
		local skill, why = ClassSkills.use(player, slot)
		if skill then
			Remotes.fire("Message", player, skill.name .. "!")
		elseif why == "locked" then
			Remotes.fire("Message", player, `Slot {slot} opens at level {ClassKits.SlotLevels[slot]}.`)
		elseif why == "resource" then
			Remotes.fire("Message", player, `Not enough {ClassSkills.poolOf(player).name}.`)
		end
	end)
	Remotes.on("SetVanishSlot", 0.5, function(player: Player, rawSlot: any, ...: any)
		local slot = RemoteArgs.integer(rawSlot, ClassKits.NoVanish, ClassKits.VanishSlots[#ClassKits.VanishSlots])
		if slot == nil or select("#", ...) > 0 then
			AntiCheat.flag(player, "bad_args", "SetVanishSlot")
			return
		end
		local was = ClassSkills.vanishSlotOf(player)
		local ok, at = ClassSkills.setVanishSlot(player, slot)
		if not ok then
			return
		end
		if at == ClassKits.NoVanish then
			-- the signature skill Vanish was standing in for is back in its slot
			local back = ClassKits.skillAt(ClassSkills.kitOf(player), was, math.huge)
			Remotes.fire(
				"Message",
				player,
				if back then `Vanish swapped out: {back.name} is back in slot {was}.` else "Vanish swapped out."
			)
		else
			Remotes.fire("Message", player, `Vanish is in slot {at}.`)
		end
	end)
	local function watch(player: Player)
		publish(player)
		ClassSkills.resetPool(player)
		player.CharacterAdded:Connect(function()
			ClassSkills.resetPool(player)
		end)
		-- the level can rise mid-session (the profile loads late, or XP is banked)
		task.spawn(function()
			while player.Parent do
				task.wait(5)
				publish(player)
				ClassSkills.poolOf(player) -- a class change makes a fresh pool
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		task.spawn(watch, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)
	-- Class resource regen, decay and pip recovery, four times a second. Attributes only
	-- change when the shown value does.
	task.spawn(function()
		while true do
			task.wait(0.25)
			local now = os.clock()
			for player, s in states do
				local pool = s.pool
				if pool and player.Parent then
					if ClassResources.tick(pool, s.tickAt, now) then
						player:SetAttribute("ClassResource", ClassResources.shown(pool))
					end
				end
				s.tickAt = now
			end
		end
	end)
end

return ClassSkills
