--!strict
-- Mob sound playback (OT-093, docs/mobs.md section 10). A mob's data names a sound for each
-- slot (`mob.data.sounds.idle`, `alert`, `attack`, `hurt`, `death`, `step`); this module
-- looks it up in `Sounds` and plays it as a positional Sound on the mob's root. A sound whose
-- id is nil (not uploaded yet) creates no Instance at all, so until the lead uploads the mob
-- sounds the game is exactly as silent as before.
--
-- Rules:
-- - At most MAX_PLAYING mob sounds at once, raid-wide. When one more starts, the sound
--   whose mob is farthest from every player is muted (MobRules.soundsToMute).
-- - `idle` is a loop, playing only while a player is within LOOP_RADIUS studs.
-- - `step` is quiet, only for a mob moving faster than its walk speed, at most once per
--   STEP_INTERVAL seconds per mob.
-- - Nothing plays for a dormant mob, and its sounds stop.
-- - The director's tick calls `step` once (sweep and player positions), plus `idle` and
--   `footstep` for each awake mob. MobRuntime calls `play` at hurt, death, windup and alert.
--   There is no thread, connection or Debris here: finished one-shots are removed by the
--   sweep, and `reset` (raid end) destroys everything.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Sounds = require(Shared:WaitForChild("Sounds"))
local MobRules = require(Shared:WaitForChild("MobRules"))

local MobSounds = {}

local MAX_PLAYING = 12
local ROLL_OFF = 60
local LOOP_RADIUS = 60
local STEP_INTERVAL = 0.5
local STEP_VOLUME = 0.5 -- footsteps are quiet: half the entry's volume
local ONE_SHOT_MAX = 3 -- a one-shot whose length is unknown is removed after this
local LOOP_RETRY = 1 -- a muted loop waits this long before it tries again

type Entry = { sound: any, mob: any, slot: string, looped: boolean, startedAt: number }

local playing: { Entry } = {}
local loops: { [number]: Entry } = {} -- idle loop by mob uid
local lastStep: { [number]: number } = {} -- by mob uid
local loopRetryAt: { [number]: number } = {} -- by mob uid
local players: { Vector3 } = {}

local MobSoundsLimits = {
	MaxPlaying = MAX_PLAYING,
	RollOff = ROLL_OFF,
	LoopRadius = LOOP_RADIUS,
	StepInterval = STEP_INTERVAL,
}
MobSounds.Limits = MobSoundsLimits

local function nearestPlayer(mob: any): number
	local best = math.huge
	local at = mob.root.Position
	for _, pos in players do
		best = math.min(best, (pos - at).Magnitude)
	end
	return best
end

local function remove(index: number)
	local entry = table.remove(playing, index) :: Entry
	if entry.looped and loops[entry.mob.uid] == entry then
		loops[entry.mob.uid] = nil
	end
	entry.sound:Stop()
	entry.sound:Destroy()
end

local function create(mob: any, slot: string, looped: boolean, now: number): Entry?
	if mob.dormant then
		return nil
	end
	local names = mob.data.sounds
	local name = names and names[slot]
	local def = if type(name) == "string" then Sounds[name] else nil
	if not def or not def.id then
		return nil -- unknown or not uploaded yet: silent, and no Instance
	end
	local s = Instance.new("Sound")
	s.Name = "MobSound_" .. slot
	s.SoundId = "rbxassetid://" .. tostring(def.id)
	s.Volume = def.volume * (if slot == "step" then STEP_VOLUME else 1)
	s.Looped = looped
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMaxDistance = ROLL_OFF
	s.Parent = mob.root
	local entry: Entry = { sound = s, mob = mob, slot = slot, looped = looped, startedAt = now }
	table.insert(playing, entry)
	-- the cap: mute the farthest sounds over MAX_PLAYING (possibly the new one)
	if #playing > MAX_PLAYING then
		local distances: { number } = {}
		for i, e in playing do
			distances[i] = nearestPlayer(e.mob)
		end
		local mute = MobRules.soundsToMute(distances, MAX_PLAYING)
		table.sort(mute, function(a: number, b: number): boolean
			return a > b -- remove from the end so the other indices stay valid
		end)
		local kept = true
		for _, i in mute do
			if playing[i] == entry then
				kept = false
				if looped then
					loopRetryAt[mob.uid] = now + LOOP_RETRY
				end
			end
			remove(i)
		end
		if not kept then
			return nil
		end
	end
	s:Play()
	return entry
end

-- A one-shot (`hurt`, `death`, `attack`, `alert`, `step`).
function MobSounds.play(mob: any, slot: string, now: number)
	create(mob, slot, false, now)
end

-- The idle loop: started within LOOP_RADIUS of a player, stopped beyond it.
function MobSounds.idle(mob: any, nearest: number, now: number)
	local current = loops[mob.uid]
	if nearest > LOOP_RADIUS or mob.dormant or not mob.isAlive() then
		if current then
			local i = table.find(playing, current)
			if i then
				remove(i)
			end
			loops[mob.uid] = nil
		end
		return
	end
	if current or now < (loopRetryAt[mob.uid] or -math.huge) then
		return
	end
	local entry = create(mob, "idle", true, now)
	if entry then
		loops[mob.uid] = entry
	end
end

-- A quiet footstep for a mob moving faster than its walk speed, once per STEP_INTERVAL.
function MobSounds.footstep(mob: any, speed: number, now: number)
	if speed <= mob.data.stats.walkSpeed then
		return
	end
	if now - (lastStep[mob.uid] or -math.huge) < STEP_INTERVAL then
		return
	end
	lastStep[mob.uid] = now
	create(mob, "step", false, now)
end

-- Once per director tick: remember where the players are, remove finished one-shots and
-- stop every sound of a mob that is dormant, gone or pooled.
function MobSounds.step(now: number, playerPositions: { Vector3 })
	players = playerPositions
	for i = #playing, 1, -1 do
		local e = playing[i]
		local mob = e.mob
		local gone = mob.dormant or mob.model.Parent == nil -- dormant, despawned or pooled
		local done = false
		if e.looped then
			done = gone or not mob.isAlive()
		else
			local length = e.sound.TimeLength
			local limit = if type(length) == "number" and length > 0
				then math.min(length + 0.1, ONE_SHOT_MAX)
				else ONE_SHOT_MAX
			done = gone or now - e.startedAt >= limit
		end
		if done then
			remove(i)
		end
	end
end

-- Mob sounds playing now (tests and the budget tool).
function MobSounds.count(): number
	return #playing
end

-- Raid end: every sound is stopped and destroyed, every book cleared.
function MobSounds.reset()
	for i = #playing, 1, -1 do
		remove(i)
	end
	table.clear(loops)
	table.clear(lastStep)
	table.clear(loopRetryAt)
	players = {}
end

return MobSounds
