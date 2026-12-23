--!strict
-- Basic server-side anti-cheat (v1: log and correct, never ban). Cheap checks only:
--   * speed: horizontal speed over a 1 s window above the server-set WalkSpeed (with
--     tolerance) -> strike; StrikesBeforeCorrect strikes in a row -> teleport back to the
--     last good position.
--   * noclip: the root moved through a tall collidable anchored wall between two samples
--     -> teleport back.
--   * remote flood, pickup range and interaction cooldowns: see AntiCheat.flag/cooldown.
-- Every detection increments profile.flags[kind] (saved with the profile) and a Player
-- attribute EX_Flags, and logs a warning (rate-limited). The pure maths is in
-- Shared/AntiCheatRules (Lune-tested).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AntiCheatRules = require(Shared:WaitForChild("AntiCheatRules"))
local Config = require(Shared:WaitForChild("Config"))

local ProfileStore = require(script.Parent.ProfileStore)

local AntiCheat = {}

local C = Config.AntiCheat

type Track = {
	samples: { { t: number, pos: Vector3 } },
	lastGood: Vector3?,
	strikes: number,
	graceUntil: number,
	maxSpeedSeen: number, -- highest server WalkSpeed in the window (sprint toggles)
	maxSpeedAt: number,
	-- OT-029 movement rules
	hover: number, -- seconds airborne with a near-zero vertical speed
	lastMovedAt: number, -- when the root last changed position (lag-proof teleport timing)
	lastGrounded: Vector3?, -- last position standing on something (fly corrections go here)
	sprintStrikes: number,
}

local tracks: { [Player]: Track } = setmetatable({}, { __mode = "k" }) :: any
local cooldowns: { [Player]: { [string]: number } } = setmetatable({}, { __mode = "k" }) :: any
local lastWarn: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
local started = false

function AntiCheat.flag(player: Player, kind: string, detail: string?)
	local profile = ProfileStore.get(player)
	if profile and profile.flags then
		profile.flags[kind] = math.min(1e9, (profile.flags[kind] or 0) + 1)
	end
	player:SetAttribute("EX_Flags", ((player:GetAttribute("EX_Flags") :: number?) or 0) + 1)
	local now = os.clock()
	if now - (lastWarn[player] or -math.huge) > 10 then
		lastWarn[player] = now
		warn(`[AntiCheat] {player.Name} ({player.UserId}) {kind}: {detail or ""}`)
	end
end

-- true if `key` is off cooldown for this player (and starts the cooldown).
-- A call during the cooldown is ignored, not flagged (double taps are normal).
function AntiCheat.cooldown(player: Player, key: string, seconds: number): boolean
	local c = cooldowns[player]
	if not c then
		c = {}
		cooldowns[player] = c
	end
	local now = os.clock()
	if c[key] and now - c[key] < seconds then
		return false
	end
	c[key] = now
	return true
end

-- Call after the server moves a character (spawn, PivotTo): skips checks for a moment.
function AntiCheat.allowTeleport(player: Player)
	local t = tracks[player]
	if t then
		t.samples = {}
		t.lastGood = nil
		t.strikes = 0
		t.graceUntil = os.clock() + C.SpawnGraceSeconds
	end
end

local function track(player: Player): Track
	local t = tracks[player]
	if not t then
		t = {
			samples = {},
			lastGood = nil,
			strikes = 0,
			graceUntil = os.clock() + C.SpawnGraceSeconds,
			maxSpeedSeen = 0,
			maxSpeedAt = 0,
			hover = 0,
			lastMovedAt = os.clock(),
			lastGrounded = nil,
			sprintStrikes = 0,
		}
		tracks[player] = t
	end
	return t :: Track
end

-- `target` defaults to the last good position (speed and noclip).
local function correct(player: Player, root: BasePart, t: Track, kind: string, detail: string, target: Vector3?)
	AntiCheat.flag(player, kind, detail)
	local to = target or t.lastGood
	if to then
		root.AssemblyLinearVelocity = Vector3.zero
		local character = player.Character
		if character then
			character:PivotTo(CFrame.new(to) * root.CFrame.Rotation)
		end
	end
	t.samples = {}
	t.strikes = 0
	t.hover = 0
	t.sprintStrikes = 0
	t.graceUntil = os.clock() + 0.5
end

-- Is there anything to stand on just below the root? A character hanging on a ledge edge
-- is "airborne" to the humanoid but supported: rays from the centre and four corners.
local function supportedBelow(character: Model, pos: Vector3): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	for _, offset in
		{
			Vector3.zero,
			Vector3.new(1.5, 0, 1.5),
			Vector3.new(-1.5, 0, 1.5),
			Vector3.new(1.5, 0, -1.5),
			Vector3.new(-1.5, 0, -1.5),
		}
	do
		if workspace:Raycast(pos + offset, Vector3.new(0, -6, 0), params) then
			return true
		end
	end
	return false
end

local NOT_AIRBORNE = {
	[Enum.HumanoidStateType.Climbing] = true,
	[Enum.HumanoidStateType.Swimming] = true,
	[Enum.HumanoidStateType.Seated] = true,
}

local function wallBetween(character: Model, a: Vector3, b: Vector3): BasePart?
	local d = b - a
	if d.Magnitude < 1 then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	local hit = workspace:Raycast(a, d, params)
	if not hit then
		return nil
	end
	local part = hit.Instance
	if not part:IsA("BasePart") then
		return nil
	end
	if
		AntiCheatRules.isWall(
			part.Anchored,
			part.CanCollide,
			part.Size.Y,
			hit.Normal.Y,
			hit.Distance,
			d.Magnitude,
			C.NoclipMinWallHeight
		)
		and part.Parent
		and not part.Parent:FindFirstChildOfClass("Humanoid")
	then
		return part
	end
	return nil
end

local function step(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or not root or not root:IsA("BasePart") or humanoid.Health <= 0 then
		AntiCheat.allowTeleport(player)
		return
	end
	local t = track(player)
	local now = os.clock()
	if humanoid.Sit or now < t.graceUntil then
		t.samples = {}
		t.lastGood = root.Position
		t.lastGrounded = root.Position
		t.lastMovedAt = now
		t.hover = 0
		return
	end
	-- the highest server-set speed in the last window (sprint can just have ended)
	if humanoid.WalkSpeed >= t.maxSpeedSeen or now - t.maxSpeedAt > C.SpeedWindow then
		t.maxSpeedSeen = humanoid.WalkSpeed
		t.maxSpeedAt = now
	end
	local pos = root.Position
	local prev = t.samples[#t.samples]
	if prev then
		local wall = wallBetween(character, prev.pos, pos)
		if wall then
			correct(player, root, t, "noclip", `through {wall:GetFullName()}`)
			return
		end
		-- teleport: one sample to the next, timed from when the root last moved (lag-proof)
		local jump = AntiCheatRules.jumpDistance(prev.pos, pos)
		local since = now - t.lastMovedAt
		if AntiCheatRules.teleportJump(jump, since, C.TeleportMaxSpeed) then
			correct(player, root, t, "teleport", string.format("%.0f studs in %.2f s", jump, since), prev.pos)
			return
		end
	end
	if not prev or (pos - prev.pos).Magnitude > 0.05 then
		t.lastMovedAt = now
	end
	-- fly: airborne with a near-zero vertical speed for too long, and nothing underneath
	local airborne = humanoid.FloorMaterial == Enum.Material.Air and not NOT_AIRBORNE[humanoid:GetState()]
	if not airborne then
		t.lastGrounded = pos
	end
	t.hover = AntiCheatRules.hoverStep(
		t.hover,
		if prev then now - prev.t else 0,
		airborne,
		root.AssemblyLinearVelocity.Y,
		C.HoverVerticalSpeed
	)
	if AntiCheatRules.airborneTooLong(t.hover, C.MaxJumpAirSeconds, C.FlySlack) then
		if supportedBelow(character, pos) then
			t.hover = 0
		else
			correct(player, root, t, "fly", string.format("hovering %.1f s", t.hover), t.lastGrounded)
			return
		end
	end
	table.insert(t.samples, { t = now, pos = pos })
	while #t.samples > 1 and now - t.samples[1].t > C.SpeedWindow do
		table.remove(t.samples, 1)
	end
	local first = t.samples[1]
	local elapsed = now - first.t
	-- fly (rising): more height over the window than a jump, a ledge and climbing explain
	if AntiCheatRules.verticalTooFast(pos.Y - first.pos.Y, elapsed, C.MaxJumpRise, C.VerticalSlack) then
		correct(
			player,
			root,
			t,
			"fly",
			string.format("rose %.0f studs in %.2f s", pos.Y - first.pos.Y, elapsed),
			t.lastGrounded
		)
		return
	end
	if elapsed >= C.SpeedWindow * 0.75 then
		local speed = AntiCheatRules.horizontalSpeed(first.pos, pos, elapsed)
		-- sprint with an empty bar (raid only: Movement sets the Stamina attribute). Flag only.
		local stamina = player:GetAttribute("Stamina")
		local staminaEmpty = type(stamina) == "number" and stamina < Config.StaminaMinToSprint
		if AntiCheatRules.sprintWithoutStamina(speed, t.maxSpeedSeen, staminaEmpty, C.SprintStaminaTolerance) then
			t.sprintStrikes += 1
			if t.sprintStrikes == C.SprintStrikesBeforeFlag then
				AntiCheat.flag(
					player,
					"sprint_no_stamina",
					string.format("%.1f studs/s, walk %.1f, stamina %.1f", speed, t.maxSpeedSeen, stamina :: number)
				)
			end
		else
			t.sprintStrikes = 0
		end
		if AntiCheatRules.tooFast(speed, t.maxSpeedSeen, C.SpeedTolerance, C.SpeedSlack) then
			t.strikes += 1
			if t.strikes >= C.StrikesBeforeCorrect then
				correct(player, root, t, "speed", string.format("%.1f studs/s (allowed %.1f)", speed, t.maxSpeedSeen))
				return
			end
		else
			t.strikes = 0
			t.lastGood = pos
		end
	elseif t.strikes == 0 then
		t.lastGood = pos
	end
end

-- Start the movement checks for every player in the place (hub and maps).
function AntiCheat.start()
	if started then
		return
	end
	started = true
	local function watch(player: Player)
		player.CharacterAdded:Connect(function()
			track(player)
			AntiCheat.allowTeleport(player)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	task.spawn(function()
		while true do
			task.wait(C.SampleSeconds)
			for _, player in Players:GetPlayers() do
				local ok, err = pcall(function()
					step(player)
				end)
				if not ok then
					warn(`[AntiCheat] check failed for {player.Name}: {err}`)
				end
			end
		end
	end)
end

return AntiCheat
