--!strict
-- Findable melee weapons. Equipping resolves one server-owned raid gear instance; swings use
-- WeaponAffix.stats for scaled damage, stun, range, timing, noise and durability. Weapons stun
-- and knock killers out (three knockouts, then a final death, D31); mobs are also valid targets.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Combat = require(Shared:WaitForChild("Combat"))
local Config = require(Shared:WaitForChild("Config"))
local PopupRules = require(Shared:WaitForChild("PopupRules"))
local WeaponAffix = require(Shared:WaitForChild("WeaponAffix"))
local Weapons = require(Shared:WaitForChild("Weapons"))

local KillerAI = require(script.Parent.KillerAI)
local MobRuntime = require(script.Parent.MobRuntime)
local Movement = require(script.Parent.Movement)
local Noise = require(script.Parent.Noise)
local ProfileStore = require(script.Parent.ProfileStore)
local Remotes = require(script.Parent.Remotes)
local SoundFx = require(script.Parent.SoundFx)
local WeaponEffects = require(script.Parent.WeaponEffects)
local Zones = require(script.Parent.Zones)

local Melee = {}

type Gear = WeaponAffix.Instance
type State = { itemId: string?, gear: Gear?, grip: BasePart?, lastSwing: number }

local states: { [Player]: State } = setmetatable({}, { __mode = "k" }) :: any

local function state(player: Player): State
	local s = states[player]
	if not s then
		s = { itemId = nil, gear = nil, grip = nil, lastSwing = 0 }
		states[player] = s
	end
	return s :: State
end

local function publish(player: Player, s: State)
	player:SetAttribute("Weapon", s.itemId)
	player:SetAttribute("WeaponUid", if s.gear then s.gear.uid else nil)
	player:SetAttribute("WeaponDurability", if s.gear then s.gear.durability else nil)
	player:SetAttribute("WeaponLevel", if s.gear then s.gear.level else nil)
	player:SetAttribute("WeaponRarity", if s.gear then s.gear.rarity else nil)
end

function Melee.isWeapon(itemId: string): boolean
	return Weapons[itemId] ~= nil
end

function Melee.equipped(player: Player): string?
	return state(player).itemId
end

function Melee.unequip(player: Player)
	local s = state(player)
	if s.grip then
		s.grip:Destroy()
	end
	s.grip = nil -- the Luminous light is a child of the grip and goes with it
	s.itemId = nil
	s.gear = nil
	Movement.setBonus(player, nil) -- Swift ends with the weapon in hand
	publish(player, s)
end

local GILDED_TINT = Color3.fromRGB(230, 190, 90)
local LUMINOUS_COLOR = Color3.fromRGB(225, 235, 255)

-- Held-weapon prefix effects (OT-071): Swift speed, the Luminous grip light (pale and dim:
-- not a flashlight, so it never makes the holder "lit" for killer senses) and the Gilded tint.
local function applyHeld(player: Player, gear: Gear, grip: BasePart?)
	local stats = WeaponAffix.stats(gear, Weapons, Config.WeaponAffix)
	if stats.walkBonus or stats.sprintBonus then
		Movement.setBonus(player, {
			walk = stats.walkBonus or 0,
			sprint = stats.sprintBonus or 0,
			walkCap = stats.walkCap or Config.WalkSpeed,
			sprintCap = stats.sprintCap or Config.SprintSpeed,
		})
	end
	if grip and stats.lightRadius then
		local light = Instance.new("PointLight")
		light.Name = "EX_LuminousLight"
		light.Range = stats.lightRadius
		light.Brightness = 0.6
		light.Color = LUMINOUS_COLOR
		light.Shadows = false
		light.Parent = grip
	end
	if grip and table.find(gear.prefixes or {}, "gilded") then
		grip.Color = grip.Color:Lerp(GILDED_TINT, 0.45)
	end
end

local function findRaidGear(player: Player, itemId: string): Gear?
	local profile = ProfileStore.get(player)
	local raid = profile and profile.raid
	if not raid or type(raid.gear) ~= "table" then
		return nil
	end
	for _, gear in raid.gear do
		if
			type(gear) == "table"
			and gear.id == itemId
			and type(gear.durability) == "number"
			and gear.durability > 0
		then
			return gear :: Gear
		end
	end
	return nil
end

-- Toggles: using the equipped catalog item again puts it away. The selected instance is
-- resolved entirely from the server-owned raid record; the client never supplies a uid.
function Melee.equip(player: Player, itemId: string): boolean
	local w = Weapons[itemId]
	local character = player.Character
	local gear = if w then findRaidGear(player, itemId) else nil
	if not w or not gear or not character then
		return false
	end
	local s = state(player)
	if s.itemId == itemId then
		Melee.unequip(player)
		return true
	end
	Melee.unequip(player)
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	if hand and hand:IsA("BasePart") then
		local grip = Instance.new("Part")
		grip.Name = "EX_Weapon"
		grip.Size = Vector3.new(w.grip.size[1], w.grip.size[2], w.grip.size[3])
		grip.Color = Color3.fromRGB(w.grip.color[1], w.grip.color[2], w.grip.color[3])
		grip.Material = Enum.Material.Wood
		grip.CanCollide = false
		grip.CanQuery = false
		grip.Massless = true
		grip.CFrame = hand.CFrame * CFrame.new(0, -hand.Size.Y / 2, -w.grip.size[3] / 2 + 0.3)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hand
		weld.Part1 = grip
		weld.Parent = grip
		grip.Parent = character
		s.grip = grip
	end
	s.itemId = itemId
	s.gear = gear
	applyHeld(player, gear, s.grip)
	publish(player, s)
	return true
end

export type SwingResult = {
	hit: boolean,
	killer: string?,
	result: any?,
	mob: MobRuntime.Mob?,
	killed: boolean?,
	broke: boolean,
}

type Target = { killer: KillerAI.Killer?, mob: MobRuntime.Mob?, root: BasePart, model: Model, name: string }

local function weaponSounds(itemId: string): (string, string)
	if itemId == "ritual_dagger" then
		return "scissors_snip", "weapon_hit"
	elseif itemId == "road_hook" then
		return "hook_swing", "weapon_hit"
	elseif itemId == "machete" or itemId == "fire_axe" or itemId == "oath_blade" or itemId == "arc_cutter" then
		return "cleaver_swing", "weapon_hit"
	end
	-- Blunt weapons and heavy tools.
	return "weapon_swing", "mallet_hit"
end

-- `onBroken(itemId)` removes the mirrored count from the raid backpack. This module removes
-- the broken instance from raid.gear first, so the same instance cannot return on extraction.
function Melee.swing(player: Player, onBroken: (string) -> (), message: (string) -> ()): SwingResult?
	local s = state(player)
	local itemId, gear = s.itemId, s.gear
	local root = Zones.rootOf(player)
	if not itemId or not gear or not root then
		return nil
	end
	local stats = WeaponAffix.stats(gear, Weapons, Config.WeaponAffix)
	local now = os.clock()
	if now - s.lastSwing < stats.swingTime then
		return nil
	end
	s.lastSwing = now
	local swingSound, hitSound = weaponSounds(itemId)
	SoundFx.play(swingSound, root)
	Noise.emit(root.Position, stats.noiseRadius, "swing")

	-- nearest present killer or living mob within range and in front (60 degree half-cone)
	local best: Target?, bestDist = nil, math.huge
	local look = root.CFrame.LookVector
	local function consider(target: Target)
		local d = target.root.Position - root.Position
		local flat = Vector3.new(d.X, 0, d.Z)
		local dist = flat.Magnitude
		if dist <= stats.range + 1 and dist < bestDist and (dist < 1.5 or look:Dot(flat.Unit) > 0.5) then
			best, bestDist = target, dist
		end
	end
	for _, k in KillerAI.list() do
		if k.isTargetable() then
			consider({ killer = k, root = k.root, model = k.model, name = k.name })
		end
	end
	for _, m in MobRuntime.list() do
		if m.isAlive() then
			consider({ mob = m, root = m.root, model = m.model, name = m.data.name })
		end
	end
	local target = best
	if target ~= nil then
		-- no hits through walls or closed doors
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local filter: { Instance } = { target.model }
		if player.Character then
			table.insert(filter, player.Character)
		end
		params.FilterDescendantsInstances = filter
		local blocked = workspace:Raycast(root.Position, target.root.Position - root.Position, params)
		if blocked then
			target = nil
		end
	end
	if not target then
		return { hit = false, broke = false }
	end
	local killer, mob = target.killer, target.mob
	-- OT-284: the server rolls the crit; only the damage changes (PopupRules keeps the
	-- expected lift inside the +15 % combined cap). Older clients ignore the new fields.
	local crit = PopupRules.rollCrit(math.random)
	if crit then
		stats.damage = PopupRules.critDamage(stats.damage, true)
		stats.mobDamage = PopupRules.critDamage(stats.mobDamage, true)
	end
	local damage = if killer then stats.damage else stats.mobDamage
	local r: any
	if killer then
		r = killer.takeHit({ damage = stats.damage, stun = stats.stun }, player)
	else
		r = (mob :: MobRuntime.Mob).takeHit({ damage = stats.mobDamage, stun = stats.stun }, player)
	end
	if r.ignored then
		return { hit = false, broke = false }
	end
	SoundFx.play(if killer then hitSound else "mob_hit", target.root)
	-- the hit landed: sparks and a camera kick for the swinging player only (HitFx)
	local at = target.root.Position
	local kind = if killer then "killer" else "mob"
	Remotes.fire("HitConfirm", player, { x = at.X, y = at.Y, z = at.Z, kind = kind, damage = damage, crit = crit })
	-- Searing and Warding run on after the hit (WeaponEffects)
	if stats.dot or stats.slow then
		WeaponEffects.start()
		WeaponEffects.onHit(player, killer, mob, stats, now)
	end
	gear.durability = Combat.wear(gear.durability)
	local broke = gear.durability <= 0
	if r.finished then
		message(`{target.name} is finished. Take what it dropped.`)
	elseif r.knockedOut then
		message(`{target.name} is down! It isn't finished.`)
	elseif r.stunned then
		message(`{target.name} is stunned! Run!`)
	end
	if broke then
		message(`Your {itemId:gsub("_", " ")} broke.`)
		local profile = ProfileStore.get(player)
		local raid = profile and profile.raid
		if raid and type(raid.gear) == "table" then
			for i, candidate in raid.gear do
				if type(candidate) == "table" and (candidate == gear or candidate.uid == gear.uid) then
					table.remove(raid.gear, i)
					break
				end
			end
		end
		Melee.unequip(player)
		onBroken(itemId)
	else
		publish(player, s)
	end
	if mob then
		return { hit = true, mob = mob, killed = r.killed, broke = broke }
	end
	return { hit = true, killer = (killer :: KillerAI.Killer).id, result = r, broke = broke }
end

function Melee.reset(player: Player)
	Melee.unequip(player)
	states[player] = nil
end

return Melee
