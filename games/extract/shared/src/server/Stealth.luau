--!strict
-- Server side of the optional stealth playstyle (OT-293, Bible rev 40 D170). Handles the
-- Crouch and Vanish requests and owns the stealth state; every number is in StealthRules and
-- clients send none (Crouch: on or off; Vanish: nothing).
--
--   * Crouch: Movement walks the Rifter at the crouch speed (no sprint), Noise quiets their
--     own steps, loot and searches, and enemies notice them from a shorter range.
--   * Vanish (smoke-step): 2.5 s unseen by mobs (killers still see them close by), mobs that
--     were after them forget them for a moment and a killer's chase breaks briefly. No
--     movement, so it never takes anyone through a wall. 30 s cooldown.
--
-- State reaches other server modules and the client as player attributes, set only here:
--   Crouching (bool), Vanished (bool), VanishUntil (os.clock time, server only meaning),
--   VanishReadyAt (server time, for the client's cooldown), StealthSight and
--   StealthSightKiller (0..1: how far mobs and killers see the Rifter), AmbushMult and
--   AmbushMultKiller (the ambush multiplier for this Rifter's class).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemoteArgs = require(Shared:WaitForChild("RemoteArgs"))
local StealthRules = require(Shared:WaitForChild("StealthRules"))

local AntiCheat = require(script.Parent.AntiCheat)
local Movement = require(script.Parent.Movement)
local Noise = require(script.Parent.Noise)
local Remotes = require(script.Parent.Remotes)
local Zones = require(script.Parent.Zones)

local Stealth = {}

type State = { crouching: boolean, vanishUntil: number, vanishAt: number? }
local states: { [Player]: State } = setmetatable({}, { __mode = "k" }) :: any

local function state(player: Player): State
	local s = states[player]
	if not s then
		s = { crouching = false, vanishUntil = 0, vanishAt = nil }
		states[player] = s
	end
	return s :: State
end

local function vanished(s: State, now: number): boolean
	return now < s.vanishUntil
end

-- Publishes the factors other modules read (attributes are server-owned).
local function publish(player: Player)
	local s = state(player)
	local now = os.clock()
	local v = vanished(s, now)
	player:SetAttribute("Crouching", s.crouching)
	player:SetAttribute("Vanished", v)
	player:SetAttribute("VanishUntil", if v then s.vanishUntil else nil)
	player:SetAttribute("StealthSight", StealthRules.sightFactor("mob", s.crouching, v))
	player:SetAttribute("StealthSightKiller", StealthRules.sightFactor("killer", s.crouching, v))
	local classId = player:GetAttribute("Class")
	player:SetAttribute("AmbushMult", StealthRules.ambushMult("mob", classId))
	player:SetAttribute("AmbushMultKiller", StealthRules.ambushMult("killer", classId))
end

function Stealth.isCrouching(player: Player): boolean
	local s = states[player]
	return s ~= nil and s.crouching
end

function Stealth.isVanished(player: Player): boolean
	local s = states[player]
	return s ~= nil and vanished(s, os.clock())
end

local function alive(player: Player): boolean
	local humanoid = Zones.humanoidOf(player)
	return humanoid ~= nil and humanoid.Health > 0 and Movement.active(player)
end

-- Crouch on or off. Returns whether the state is now as asked.
function Stealth.setCrouch(player: Player, on: boolean): boolean
	local s = state(player)
	if on and not alive(player) then
		return false
	end
	if s.crouching == on then
		return true
	end
	s.crouching = on
	Movement.setCrouch(player, if on then StealthRules.CrouchSpeedFactor else nil)
	publish(player)
	return true
end

-- Vanish (smoke-step). Returns ok, or false and why ("inactive", "cooldown").
function Stealth.vanish(player: Player): (boolean, string?)
	if not alive(player) then
		return false, "inactive"
	end
	local s = state(player)
	local now = os.clock()
	if StealthRules.vanishLeft(now, s.vanishAt) > 0 then
		return false, "cooldown"
	end
	s.vanishAt = now
	s.vanishUntil = now + StealthRules.VanishSeconds
	player:SetAttribute("VanishReadyAt", workspace:GetServerTimeNow() + StealthRules.VanishCooldown)
	publish(player)
	task.delay(StealthRules.VanishSeconds, function()
		if states[player] == s and player.Parent then
			publish(player)
		end
	end)
	return true, nil
end

-- A new life starts standing and visible (the vanish cooldown carries over).
function Stealth.reset(player: Player)
	local s = state(player)
	s.crouching = false
	s.vanishUntil = 0
	Movement.setCrouch(player, nil)
	publish(player)
end

-- The noise damper: a crouching or vanished Rifter's own steps, loot and searches are quieter.
-- A noise is "theirs" when it starts within NoiseOwnerRadius of them.
local function damper(position: Vector3, radius: number, kind: string): number
	local now = os.clock()
	local factor = 1
	for player, s in states do
		if s.crouching or vanished(s, now) then
			local root = Zones.rootOf(player)
			if root and (root.Position - position).Magnitude <= StealthRules.NoiseOwnerRadius then
				factor = math.min(factor, StealthRules.noiseFactor(kind, s.crouching, vanished(s, now)))
			end
		end
	end
	return radius * factor
end

local started = false
function Stealth.start()
	if started then
		return
	end
	started = true
	Noise.setDamper(damper)
	Remotes.on("Crouch", 0.2, function(player: Player, raw: any, ...: any)
		local on = RemoteArgs.boolean(raw)
		if on == nil or select("#", ...) > 0 then
			AntiCheat.flag(player, "bad_args", "Crouch")
			return
		end
		Stealth.setCrouch(player, on)
	end)
	Remotes.on("Vanish", 0.5, function(player: Player, ...: any)
		if not RemoteArgs.none(...) then
			AntiCheat.flag(player, "bad_args", "Vanish")
			return
		end
		local ok, why = Stealth.vanish(player)
		if ok then
			Remotes.fire("Message", player, "Vanished!")
		elseif why == "cooldown" then
			local left = StealthRules.vanishLeft(os.clock(), state(player).vanishAt)
			Remotes.fire("Message", player, `Vanish ready in {math.ceil(left)} s.`)
		end
	end)
	local function watch(player: Player)
		Stealth.reset(player)
		player.CharacterAdded:Connect(function()
			Stealth.reset(player)
		end)
		-- the class can be picked mid-session: keep the ambush multipliers current
		player:GetAttributeChangedSignal("Class"):Connect(function()
			publish(player)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		task.spawn(watch, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)
end

return Stealth
