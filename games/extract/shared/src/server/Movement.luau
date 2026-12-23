--!strict
-- Survivor movement: walk, sprint with stamina, and timed slows (traps and killer
-- abilities use Movement.slow). The server owns WalkSpeed; clients only ask to sprint.
-- Attributes on the Player for the HUD: Stamina (0..max), Sprinting (bool), Slowed (bool).
-- A held Swift weapon (OT-071) adds a capped walk / sprint bonus here, on the server, so the
-- anti-cheat keeps reading the WalkSpeed the server set.
-- A dodge (OT-286, DodgeRules) is a short server-set WalkSpeed burst in the direction the
-- Rifter already moves: no teleport (walls still block it) and the anti-cheat sees the speed.
-- Crouch (OT-293, D170): Stealth sets a server-owned crouch factor; a crouching Rifter walks at
-- that share of walk speed and cannot sprint, so WalkSpeed only ever drops (the anti-cheat sees it).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local DodgeRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DodgeRules"))
local Zones = require(script.Parent.Zones)

local Movement = {}

type State = {
	wantSprint: boolean,
	stamina: number,
	lastSprintAt: number,
	exhausted: boolean,
	slows: { { factor: number, untilAt: number } },
	bonus: Bonus?,
	lastDodgeAt: number?,
	dodgeUntil: number,
	crouch: number?, -- the crouch speed factor while crouching (nil: standing)
	tickedAt: number, -- the last loop tick that saw this Rifter alive in the raid
}

-- A held weapon's speed bonus (Swift): added to the base speed, capped (never below base).
export type Bonus = { walk: number, sprint: number, walkCap: number, sprintCap: number }

local states: { [Player]: State } = setmetatable({}, { __mode = "k" }) :: any

local function state(player: Player): State
	local s = states[player]
	if not s then
		s = {
			wantSprint = false,
			stamina = Config.StaminaMax,
			lastSprintAt = 0,
			exhausted = false,
			slows = {},
			dodgeUntil = 0,
			tickedAt = -math.huge,
		}
		states[player] = s
	end
	return s :: State
end

function Movement.setSprint(player: Player, on: boolean)
	state(player).wantSprint = on
end

-- Crouch on (`factor`: a share of walk speed, 0.2..1) or off (nil). Server only (Stealth).
function Movement.setCrouch(player: Player, factor: number?)
	state(player).crouch = if factor then math.clamp(factor, 0.2, 1) else nil
end

function Movement.isCrouching(player: Player): boolean
	local s = states[player]
	return s ~= nil and s.crouch ~= nil
end

-- Multiplies speed by `factor` (0..1) for `seconds`. Several slows stack multiplicatively.
function Movement.slow(player: Player, factor: number, seconds: number)
	table.insert(state(player).slows, { factor = math.clamp(factor, 0, 1), untilAt = os.clock() + seconds })
end

-- Sets (or with nil clears) the held weapon's speed bonus. Melee sets it on equip and clears
-- it on unequip and break; Movement.reset (death, extract) clears it too.
function Movement.setBonus(player: Player, bonus: Bonus?)
	state(player).bonus = bonus
end

function Movement.bonusOf(player: Player): Bonus?
	local s = states[player]
	return if s then s.bonus else nil
end

-- The base speed before slows: walk or sprint, plus the bonus up to its cap.
function Movement.baseSpeed(sprinting: boolean, bonus: Bonus?): number
	local base = if sprinting then Config.SprintSpeed else Config.WalkSpeed
	if not bonus then
		return base
	end
	local add = if sprinting then bonus.sprint else bonus.walk
	local cap = if sprinting then bonus.sprintCap else bonus.walkCap
	return math.max(base, math.min(base + math.max(0, add), cap))
end

function Movement.isSprinting(player: Player): boolean
	return player:GetAttribute("Sprinting") == true
end

function Movement.refillStamina(player: Player): boolean
	local s = state(player)
	if s.stamina >= Config.StaminaMax then
		return false
	end
	s.stamina = Config.StaminaMax
	s.exhausted = false
	player:SetAttribute("Stamina", Config.StaminaMax)
	return true
end

-- Whether the movement loop saw this Rifter alive in the raid just now (dodges and class
-- skills only run for them).
function Movement.active(player: Player): boolean
	local s = states[player]
	return s ~= nil and os.clock() - s.tickedAt <= 0.5
end

-- Starts a dodge burst if DodgeRules allow it. Returns ok and the reason when refused
-- ("inactive", "cooldown", "still", "stamina"). The burst applies at once and lasts
-- DodgeRules.Duration; slows shorten it like any other movement.
function Movement.dodge(player: Player): (boolean, string?)
	local s = states[player]
	local humanoid = Zones.humanoidOf(player)
	if not s or not humanoid or not Movement.active(player) or humanoid.Health <= 0 then
		return false, "inactive"
	end
	local now = os.clock()
	local moving = humanoid.MoveDirection.Magnitude > 0.1
	local ok, why = DodgeRules.check(now, s.lastDodgeAt, s.stamina, s.exhausted, moving, Config.StaminaMinToSprint)
	if not ok then
		return false, why
	end
	s.lastDodgeAt = now
	s.dodgeUntil = now + DodgeRules.Duration
	s.stamina -= DodgeRules.StaminaCost
	s.lastSprintAt = now -- regen waits as after a sprint
	humanoid.WalkSpeed = DodgeRules.speed() * Movement.slowFactor(s, now)
	player:SetAttribute("Stamina", math.floor(s.stamina * 10) / 10)
	player:SetAttribute("Dodging", true)
	task.delay(DodgeRules.IFrames, function()
		if states[player] == s then
			player:SetAttribute("Dodging", nil)
		end
	end)
	task.delay(DodgeRules.Duration, function()
		-- end the burst now rather than at the next tick (at most 0.1 s later)
		if states[player] == s and humanoid.Parent and os.clock() >= s.dodgeUntil then
			humanoid.WalkSpeed = Movement.baseSpeed(player:GetAttribute("Sprinting") == true, s.bonus)
				* Movement.slowFactor(s, os.clock())
		end
	end)
	return true, nil
end

-- The product of the live slows (expired ones are left for the loop to drop).
function Movement.slowFactor(s: any, now: number): number
	local factor = 1
	for _, slow in s.slows do
		if now < slow.untilAt then
			factor *= slow.factor
		end
	end
	return factor
end

function Movement.reset(player: Player)
	local s = states[player]
	if s and s.dodgeUntil > 0 then
		player:SetAttribute("Dodging", nil)
	end
	states[player] = nil
end

function Movement.start(players: () -> { Player })
	local step = 0.1
	task.spawn(function()
		while true do
			task.wait(step)
			local now = os.clock()
			for _, player in players() do
				local s = state(player)
				local humanoid = Zones.humanoidOf(player)
				local root = Zones.rootOf(player)
				if humanoid and root then
					s.tickedAt = now
					local v = root.AssemblyLinearVelocity
					local moving = Vector3.new(v.X, 0, v.Z).Magnitude > 2
					if s.exhausted and s.stamina >= Config.StaminaMinToSprint then
						s.exhausted = false
					end
					local sprinting = s.wantSprint and moving and not s.exhausted and s.stamina > 0 and s.crouch == nil
					if sprinting then
						s.stamina = math.max(0, s.stamina - step)
						s.lastSprintAt = now
						if s.stamina <= 0 then
							s.exhausted = true
						end
					elseif now - s.lastSprintAt >= Config.StaminaRegenDelay then
						s.stamina = math.min(Config.StaminaMax, s.stamina + Config.StaminaRegenPerSecond * step)
					end
					local factor = 1
					for i = #s.slows, 1, -1 do
						if now >= s.slows[i].untilAt then
							table.remove(s.slows, i)
						else
							factor *= s.slows[i].factor
						end
					end
					local base = Movement.baseSpeed(sprinting, s.bonus)
					if s.crouch then
						base *= s.crouch -- crouching (OT-293): slower, never faster
					end
					if now < s.dodgeUntil then
						base = math.max(base, DodgeRules.speed()) -- the dodge burst (OT-286)
					end
					humanoid.WalkSpeed = base * factor
					player:SetAttribute("Stamina", math.floor(s.stamina * 10) / 10)
					player:SetAttribute("Sprinting", sprinting)
					player:SetAttribute("Slowed", factor < 1)
				end
			end
		end
	end)
end

return Movement
