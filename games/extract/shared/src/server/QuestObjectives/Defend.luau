--!strict
-- Defend objective, server side (OT-164; docs/quests.md section 2.4). Keep a beacon alive
-- through 3 waves of mobs. Quests.defendStep decides everything (when a wave is telegraphed,
-- spawned and over, the beacon's health, failure and success); this module builds the beacon,
-- feeds the step once a second and does what it returns.
--   * Waves use the map's own mob families through MobDirector: one director per wave, in
--     manual mode, whose only markers are this wave's points on the far side of the beacon
--     (Quests.defendSpawnPoints). It is stepped only while the wave has mobs, and its markers
--     are closed when the wave is over, so a wave never respawns. stop() is never called: it
--     resets the shared mob runtime, which belongs to the raid's own director.
--   * No new remote, killer or mob archetype: messages ride on the Message remote, the sound
--     is an existing key, and progress is one "defend_held" event to QuestService (banked at
--     extraction, shared with squad members who hold the contract).
-- Wiring for the raid boot (the lead's): Defend.start({ mapId, site, raiders, isActive, mobs })
-- once, after the raid's MobDirector, where `site` is the map's EX_QuestDefend marker part and
-- `mobs` the same context table passed to MobDirector.start. A map without the marker has no
-- defend site, so no defend contract may name it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MapList = require(Shared:WaitForChild("MapList"))
local Quests = require(Shared:WaitForChild("Quests"))

local Server = script.Parent.Parent
local AntiCheat = require(Server:WaitForChild("AntiCheat"))
local MobDirector = require(Server:WaitForChild("MobDirector"))
local ProfileStore = require(Server:WaitForChild("ProfileStore"))
local QuestService = require(Server:WaitForChild("QuestService"))
local Remotes = require(Server:WaitForChild("Remotes"))
local SoundFx = require(Server:WaitForChild("SoundFx"))
local Zones = require(Server:WaitForChild("Zones"))

local Defend = {}

export type Options = {
	mapId: string,
	site: BasePart, -- the map's EX_QuestDefend marker
	raiders: () -> { Player }, -- players alive in the raid
	isActive: () -> boolean,
	mobs: any, -- the MobDirector.start context of the raid
}

local D = Quests.Defend
local CLOSED = "__defend_closed" -- a Mob attribute no registry entry has: the marker spawns nothing
local started = false

-- The beacon: a primitive lantern post with a Health attribute and a hold-to-repair prompt
-- (disabled until a defense starts). No lights, no Neon, no asset ids.
function Defend.buildBeacon(site: BasePart, parent: Instance?): (Model, ProximityPrompt)
	local model = Instance.new("Model")
	model.Name = "EX_DefendBeacon"
	local base = site.Position
	local function part(name: string, size: Vector3, offset: Vector3, color: Color3, shape: Enum.PartType?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.Metal
		p.Position = base + offset
		if shape then
			p.Shape = shape
		end
		p.Parent = model
		return p
	end
	part("Foot", Vector3.new(4, 1, 4), Vector3.new(0, 0.5, 0), Color3.fromRGB(70, 66, 60))
	local core = part("Core", Vector3.new(2, 6, 2), Vector3.new(0, 4, 0), Color3.fromRGB(120, 112, 96))
	part("Cap", Vector3.new(3, 1, 3), Vector3.new(0, 7.5, 0), Color3.fromRGB(70, 66, 60))
	model.PrimaryPart = core
	model:SetAttribute("Health", D.Health)
	model:SetAttribute("MaxHealth", D.Health)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Repair"
	prompt.ActionText = "Repair"
	prompt.ObjectText = "Beacon"
	prompt.HoldDuration = D.RepairHold
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = core
	model.Parent = parent
	return model, prompt
end

-- Defenses the player's defend contracts on this map still want (the largest), or 0.
local function need(player: Player, mapId: string): number
	local profile = ProfileStore.get(player)
	if not profile then
		return 0
	end
	local block = Quests.block(profile)
	local most = 0
	for key, c in QuestService.byKey(block) do
		local e = block.active[key]
		if
			c.kind == "defend"
			and type(e) == "table"
			and e.state == "active"
			and Quests.mapCounts(c, mapId, MapList)
		then
			local p = if type(e.progress) == "number" then e.progress else 0
			most = math.max(most, c.target.count - p)
		end
	end
	return most
end

local function tell(players: { Player }, text: string)
	for _, p in players do
		Remotes.fire("Message", p, text)
	end
end

local function flat(v: Vector3): number
	return Vector3.new(v.X, 0, v.Z).Magnitude
end

function Defend.start(opts: Options)
	if started then
		return
	end
	started = true
	QuestService.registerObjective("defend", Quests.defendProgress)
	local spawns = opts.mobs and opts.mobs.manifest and opts.mobs.manifest.mobs
	if not spawns or #spawns.spawns == 0 then
		warn(`[Defend] {opts.mapId} has no mobs: the defend site is inactive`)
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "EX_Defend"
	folder.Parent = workspace
	local beacon, prompt = Defend.buildBeacon(opts.site, folder)
	local center = opts.site.Position
	local defense = Quests.newDefense()
	local wave: any = nil -- { director, markers, folder }
	local holderSeen: Player? = nil

	local function showHealth()
		beacon:SetAttribute("Health", math.floor(defense.health + 0.5))
		prompt.ObjectText = `Beacon {math.floor(defense.health / D.Health * 100 + 0.5)}%`
	end

	prompt.Triggered:Connect(function(player: Player)
		if not opts.isActive() or not table.find(opts.raiders(), player) then
			return
		end
		if not AntiCheat.cooldown(player, "defend_repair", D.RepairHold) then
			return
		end
		if Quests.defendRepair(defense) then
			showHealth()
			SoundFx.play("mob_hit", beacon.PrimaryPart)
		end
	end)

	local function startWave(count: number, squad: { Vector3 })
		local flatSquad = {}
		for _, p in squad do
			table.insert(flatSquad, { x = p.X, z = p.Z })
		end
		local points = Quests.defendSpawnPoints({ x = center.X, z = center.Z }, flatSquad, count, math.random)
		local markers: { BasePart } = {}
		for _, o in points do
			local m = Instance.new("Part")
			m.Name = "DefendSpawn"
			m.Anchored, m.CanCollide, m.CanQuery, m.CanTouch = true, false, false, false
			m.Transparency = 1
			m.Size = Vector3.new(1, 1, 1)
			m.Position = center + Vector3.new(o.x, 0, o.z)
			m:SetAttribute("Radius", D.RingMin)
			table.insert(markers, m)
		end
		local waveFolder = Instance.new("Folder")
		waveFolder.Name = "Wave"
		waveFolder.Parent = folder
		local ctx = table.clone(opts.mobs)
		ctx.manifest = {
			id = opts.mobs.manifest.id,
			mobs = { spawns = spawns.spawns, cap = count, raidTotalCap = count, respawnSeconds = { 1e6, 1e6 } },
		}
		ctx.markers = { mobs = markers }
		ctx.worldFolder = waveFolder
		-- telegraphed waves may spawn in sight: the banner already told the squad
		local director = MobDirector.start(ctx, {
			manual = true,
			visible = function()
				return false
			end,
		})
		wave = { director = director, markers = markers, folder = waveFolder }
	end

	local function closeWave()
		if wave then
			for _, m in wave.markers do
				m:SetAttribute("Mob", CLOSED)
			end
		end
	end

	local function atBeacon(): number
		local n = 0
		if wave then
			for _, m in wave.folder:GetChildren() do
				if m:IsA("Model") and flat(m:GetPivot().Position - center) <= D.Reach then
					n += 1
				end
			end
		end
		return n
	end

	-- the wave's mobs think and move at the raid director's rate while any are left
	task.spawn(function()
		while true do
			task.wait(0.2)
			if wave and wave.director.safeStep and opts.isActive() then
				local s = wave.director.stats()
				if s.alive > 0 or defense.phase == "wave" then
					wave.director.safeStep()
				end
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(1)
			if not opts.isActive() or defense.phase == "held" or defense.phase == "failed" then
				continue
			end
			local ok, err = pcall(function()
				local alive = opts.raiders()
				local squad: { Vector3 } = {}
				local near, guarded = 0, false
				local holder: Player? = nil
				for _, player in alive do
					local root = Zones.rootOf(player)
					if root then
						table.insert(squad, root.Position)
						if need(player, opts.mapId) > 0 then
							local d = flat(root.Position - center)
							if d <= D.ActivateRadius then
								near += 1
								holder = holder or player
							end
							if d <= D.GuardRadius then
								guarded = true
								holder = holder or player
							end
						end
					end
				end
				holderSeen = holder or holderSeen
				local stats = if wave then wave.director.stats() else nil
				local actions = Quests.defendStep(defense, os.clock(), {
					near = near,
					guarded = guarded,
					spawned = if stats then stats.total else 0,
					alive = if stats then stats.alive else 0,
					atBeacon = atBeacon(),
				})
				for _, a in actions do
					if a.kind == "warn" then
						prompt.Enabled = true
						SoundFx.play(D.WaveSound, beacon.PrimaryPart)
						tell(alive, `Wave {a.wave} of {#D.WaveSizes} is coming for the beacon. Hold it!`)
					elseif a.kind == "spawn" then
						startWave(a.count, squad)
					elseif a.kind == "cleared" then
						closeWave()
						tell(alive, `Wave {a.wave} held.`)
					elseif a.kind == "held" then
						prompt.Enabled = false
						local who = holderSeen
						if who and who.Parent then
							QuestService.report(who, { kind = D.Event })
						end
						tell(alive, "The beacon held. Extract to finish the contract.")
					elseif a.kind == "failed" then
						closeWave()
						prompt.Enabled = false
						tell(alive, "The beacon fell. The defense failed for this raid.")
					end
				end
				showHealth()
			end)
			if not ok then
				warn(`[Defend] tick failed, continuing: {err}`)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		if holderSeen == player then
			holderSeen = nil
		end
	end)
end

return Defend
