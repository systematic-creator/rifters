--!strict
-- Server side of the optional Rift Challenges (OT-299, Bible rev 42 D173). Every rule is in
-- shared/RiftChallenges.luau; this module spawns the floating rifts, waits for a Rifter to
-- choose one (a hold prompt), runs the objective and its timer, spawns and steers the
-- challenge enemies, decides the result and grants the reward through MobLoot (the normal
-- mob loot path and its caps, taper and Rift Escalation shift), changing none of them.
--
-- State reaches clients as attributes on the rift part (tag EX_RiftChallenge), set only here:
--   RiftRarity, RiftLabel, RiftObjective, RiftState ("waiting" | "running" | "won" | "lost"),
--   RiftEndsAt (server time), RiftProgress, RiftGoal, RiftWave, RiftBoss (bool).
-- Challenge enemies carry RiftChallenge = true (and RiftElite = true for an elite) on their
-- model, so a client can tell them apart; their own drops are ordinary mob drops.
--
-- Bosses: a Legendary rift may roll a boss: a region boss of the rift's genre, spawned through
-- the public KillerAI.spawn with this module's own damage callback (TakeDamage on a living
-- Rifter, as RaidManager's). Its first knockdown defeats it: it sinks back into the rift
-- (stop) and pays no killer loot (the challenge reward is the payout). A genre with no region
-- boss archetype gets an elite stand-in. RiftChallengeServer.setBossSpawner can override this.
--
-- Rewards: one MobLoot.onKill pass per participant per won challenge, its table holding all
-- the reward rolls, so MobLoot's per-raid loot-kill and value caps, the taper and the
-- escalation shift apply. MobLoot counts that pass as one kill (Combat XP, kill count): loot
-- only, with no kill credit, needs a small MobLoot API (out of this task's Scope).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Markers = require(Shared:WaitForChild("Markers"))
local MobBrain = require(Shared:WaitForChild("MobBrain"))
local MobRegistry = require(Shared:WaitForChild("MobRegistry"))
local RiftChallenges = require(Shared:WaitForChild("RiftChallenges"))

local MobLoot = require(script.Parent.MobLoot)
local MobRuntime = require(script.Parent.MobRuntime)
local MobSteering = require(script.Parent.MobSteering)
local Flashlight = require(script.Parent.Flashlight)
local KillerAI = require(script.Parent.KillerAI)
local Movement = require(script.Parent.Movement)
local Remotes = require(script.Parent.Remotes)
local Zones = require(script.Parent.Zones)

local requireByName: (any) -> any = require :: any

local RiftChallengeServer = {}

RiftChallengeServer.Tag = "EX_RiftChallenge"
RiftChallengeServer.TickSeconds = 0.2
RiftChallengeServer.HoldSeconds = 1.5

type BossSpawner = (position: Vector3, onDefeated: () -> ()) -> boolean
local bossSpawner: BossSpawner? = nil

-- RaidManager may hand in a real boss spawner later (returns true when it spawned one).
function RiftChallengeServer.setBossSpawner(fn: BossSpawner?)
	bossSpawner = fn
end

type Actor = { mob: MobRuntime.Mob, brain: any }
type Challenge = {
	part: BasePart,
	prompt: ProximityPrompt,
	plan: RiftChallenges.Plan,
	seed: number,
	spawnedAt: number,
	startedAt: number?,
	activator: Player?,
	participants: { [Player]: boolean },
	boss: any?, -- the KillerAI.Killer a Legendary boss roll spawned
	bossDown: boolean,
	actors: { Actor },
	killed: number,
	wave: number,
	spawnedThisWave: number,
	lastTopUp: number,
	done: boolean,
}

local function v3(p: { number }): Vector3
	return Vector3.new(p[1], p[2], p[3])
end

local function points(tag: string): { { number } }
	local out: { { number } } = {}
	for _, p in CollectionService:GetTagged(tag) do
		if p:IsA("BasePart") then
			local at = p.Position
			table.insert(out, { at.X, at.Y, at.Z })
		end
	end
	return out
end

local function activePlayers(): { Player }
	local out: { Player } = {}
	for _, p in Players:GetPlayers() do
		local hum = Zones.humanoidOf(p)
		if hum and hum.Health > 0 and Movement.active(p) then
			table.insert(out, p)
		end
	end
	return out
end

-- The raid's Rift Escalation tier (EnemyLevelService keeps its level bonus); 0 when unknown.
local function escalationTier(): number
	local ok, tier = pcall(function()
		local ELS = requireByName((script.Parent :: any).EnemyLevelService)
		local RE = requireByName(Shared:WaitForChild("RiftEscalation"))
		local raid = ELS.current()
		return if raid then math.floor((raid.escalation or 0) / RE.LevelsPerTier) else 0
	end)
	return if ok and type(tier) == "number" then tier else 0
end

-- Mob pools from the manifest: the rift's region, the map's other regions, other genres.
local function poolsFor(manifest: any, at: Vector3): RiftChallenges.Pools
	local region: { string } = {}
	local seen: { [string]: boolean } = {}
	local spawns = if type(manifest.mobs) == "table" then manifest.mobs.spawns else nil
	for _, s in if type(spawns) == "table" then spawns else {} do
		if type(s.mob) == "string" and MobRegistry.get(s.mob) and not seen[s.mob] then
			seen[s.mob] = true
			table.insert(region, s.mob)
		end
	end
	-- region-specific lists (a region's own mobs block), when the manifest has them
	local regionId: string? = nil
	pcall(function()
		local ELS = requireByName((script.Parent :: any).EnemyLevelService)
		regionId = ELS.regionAt(manifest, at.X, at.Z)
	end)
	local other: { string } = {}
	for _, r in if type(manifest.regions) == "table" then manifest.regions else {} do
		local rs = if type(r.mobs) == "table" then r.mobs.spawns else nil
		for _, s in if type(rs) == "table" then rs else {} do
			if type(s.mob) == "string" and MobRegistry.get(s.mob) then
				if r.id == regionId then
					if not seen[s.mob] then
						seen[s.mob] = true
						table.insert(region, s.mob)
					end
				elseif not seen[s.mob] then
					table.insert(other, s.mob)
				end
			end
		end
	end
	local genre = manifest.genre or manifest.theme
	local cross: { string } = {}
	for _, data in MobRegistry.all() do
		local genres = if type(data.genres) == "table" then data.genres else {}
		local mine = false
		for _, g in genres do
			mine = mine or g == genre
		end
		if not mine and not seen[data.id] and data.id ~= "training_dummy" then
			table.insert(cross, data.id)
		end
	end
	table.sort(cross)
	return { region = region, otherRegions = other, crossGenre = cross }
end

-- An elite copy of a mob's data: more health and damage, same speed and windups (still a mob).
local function eliteOf(data: any): any
	local copy = table.clone(data)
	copy.stats = table.clone(data.stats)
	copy.stats.health = math.floor(data.stats.health * RiftChallenges.Elite.health)
	if type(data.attacks) == "table" then
		local attacks = {}
		for i, a in data.attacks do
			local c = table.clone(a)
			if type(c.damage) == "number" then
				c.damage = math.floor(c.damage * RiftChallenges.Elite.damage + 0.5)
			end
			attacks[i] = c
		end
		copy.attacks = attacks
	end
	return copy
end

function RiftChallengeServer.start(manifest: any, worldFolder: Instance)
	local raidSeconds = manifest.raidSeconds or Config.DefaultRaidSeconds
	local seed = math.floor(os.time() + math.random(1, 100000))
	local schedule = RiftChallenges.schedule(seed, raidSeconds)
	local nextIndex = 1
	local clockStart: number? = nil
	local current: Challenge? = nil
	local rng = Random.new(seed)
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude

	-- The genre at a point: its region's genre, else the map's.
	local function genreOf(at: Vector3): string
		local g = manifest.genre or manifest.theme
		pcall(function()
			local ELS = requireByName((script.Parent :: any).EnemyLevelService)
			local id = ELS.regionAt(manifest, at.X, at.Z)
			for _, r in manifest.regions or {} do
				if r.id == id and type(r.genre) == "string" then
					g = r.genre
				end
			end
		end)
		return if type(g) == "string" then g else "all"
	end

	local function publish(c: Challenge, state: string)
		local p = c.part
		p:SetAttribute("RiftState", state)
		p:SetAttribute("RiftRarity", c.plan.rarity)
		p:SetAttribute("RiftLabel", c.plan.label)
		p:SetAttribute("RiftObjective", c.plan.objective)
		p:SetAttribute("RiftBoss", c.plan.boss)
		local goal = if c.plan.objective == "defeat"
			then c.plan.perWave
			elseif c.plan.objective == "waves" then c.plan.waves
			else 0
		p:SetAttribute("RiftGoal", goal)
		p:SetAttribute("RiftProgress", if c.plan.objective == "defeat" then c.killed else c.wave)
		p:SetAttribute("RiftWave", c.wave)
		if c.startedAt then
			local left = c.plan.seconds - (os.clock() - (c.startedAt :: number))
			p:SetAttribute("RiftEndsAt", workspace:GetServerTimeNow() + math.max(0, left))
		end
	end

	local function clear(c: Challenge)
		local boss = c.boss
		if boss and not c.bossDown then
			c.bossDown = true
			pcall(boss.stop)
		end
		for _, a in c.actors do
			if a.mob.isAlive() then
				a.mob.despawn()
			end
		end
		c.actors = {}
		c.done = true
		task.delay(4, function()
			if c.part.Parent then
				c.part:Destroy()
			end
			if current == c then
				current = nil
			end
		end)
	end

	local function spawnOne(c: Challenge, pools: RiftChallenges.Pools, r: () -> number, forceElite: boolean?)
		local alive = 0
		for _, a in c.actors do
			if a.mob.isAlive() then
				alive += 1
			end
		end
		if alive >= RiftChallenges.MaxAlive then
			return
		end
		local e = RiftChallenges.enemyFor(c.plan.rarity, pools, r)
		if not e then
			return
		end
		local data = MobRegistry.get(e.id)
		if not data then
			return
		end
		local elite = e.elite or forceElite == true
		local angle = r() * 2 * math.pi
		local at = c.part.Position + Vector3.new(math.cos(angle) * 6, 0, math.sin(angle) * 6)
		local ok, mob = pcall(MobRuntime.spawn, {
			data = if elite then eliteOf(data) else data,
			position = at,
			worldFolder = worldFolder,
		})
		if not ok or not mob then
			warn(`[RiftChallenge] could not spawn {e.id}: {mob}`)
			return
		end
		mob.model:SetAttribute("RiftChallenge", true)
		if elite then
			mob.model:SetAttribute("RiftElite", true)
		end
		table.insert(
			c.actors,
			{ mob = mob, brain = MobBrain.new(mob.data, function()
				return rng:NextNumber()
			end) }
		)
		c.spawnedThisWave += 1
	end

	local function startWave(c: Challenge, pools: RiftChallenges.Pools, r: () -> number)
		c.spawnedThisWave = 0
		for _ = 1, c.plan.perWave do
			spawnOne(c, pools, r)
		end
	end

	-- A real boss (see the header): a region boss of the rift's genre via KillerAI.spawn.
	local function spawnBoss(c: Challenge): boolean
		local archetypes = {}
		for _, id in KillerAI.archetypeIds() do
			local a = KillerAI.getArchetype(id)
			if a then
				table.insert(archetypes, { id = a.id, genres = a.genres })
			end
		end
		local placed = {}
		for _, entry in if type(manifest.killers) == "table" then manifest.killers else {} do
			if type(entry) == "table" and type(entry.archetype) == "string" then
				table.insert(placed, entry.archetype)
			end
		end
		local id = RiftChallenges.bossFor(archetypes, genreOf(c.part.Position), rng:NextNumber(), placed)
		local archetype = if id then KillerAI.getArchetype(id) else nil
		if not archetype then
			return false
		end
		local ok, boss = pcall(KillerAI.spawn, {
			archetype = archetype,
			position = c.part.Position + Vector3.new(0, -1, 0),
			territoryRadius = RiftChallenges.SurviveRadius * 2,
			wanderPoints = { c.part.Position },
			targets = activePlayers,
			isActive = function()
				return not c.done
			end,
			isLit = Flashlight.isOn,
			damagePlayer = function(player: Player, amount: number, killerName: string)
				if player:GetAttribute("Dodging") == true then
					return
				end
				local humanoid = Zones.humanoidOf(player)
				if Movement.active(player) and humanoid and humanoid.Health > 0 then
					humanoid:TakeDamage(amount)
					if humanoid.Health > 0 then
						Remotes.fire("Message", player, `{killerName} cut you. Run!`)
					end
				end
			end,
			worldFolder = worldFolder,
			onLifeEvent = function(event: any)
				if (event.kind == "knockout" or event.kind == "finished") and not c.bossDown then
					c.bossDown = true
					c.killed += 1
					for userId in event.totalDamageByUserId or {} do
						local p = Players:GetPlayerByUserId(userId)
						if p then
							c.participants[p] = true
						end
					end
					task.defer(function()
						pcall((c.boss :: any).stop) -- it sinks back into the rift
					end)
				end
			end,
		})
		if not ok or not boss then
			warn(`[RiftChallenge] could not spawn boss {id}: {boss}`)
			return false
		end
		c.boss = boss
		boss.model:SetAttribute("RiftChallenge", true)
		boss.model:SetAttribute("RiftBoss", true)
		pcall(boss.rollLevel)
		return true
	end

	local function reward(c: Challenge)
		local rolls = RiftChallenges.rewardRolls(c.plan.rarity, escalationTier())
		local table_: any = nil
		pcall(function()
			local LootTables = requireByName(Shared:WaitForChild("LootTables"))
			table_ =
				RiftChallenges.rewardTableFor(LootTables[RiftChallenges.RewardTable], genreOf(c.part.Position), rolls)
		end)
		if not table_ then
			return
		end
		for player in c.participants do
			if player.Parent and Movement.active(player) then
				-- one pass through MobLoot holding every roll (its caps, taper and escalation apply)
				MobLoot.onKill({
					uid = -c.seed,
					data = { id = "rift_challenge", loot = { chance = 1, table = table_ } },
					damageByUserId = { [player.UserId] = 1 },
					root = c.part,
					model = nil,
					spawnedAt = (c.startedAt or os.clock()) - 60,
				})
				Remotes.fire("Message", player, `{c.plan.label} sealed! Its reward spills out.`)
			end
		end
	end

	local function activate(c: Challenge, player: Player)
		if c.startedAt or c.done or not Movement.active(player) then
			return
		end
		local startedAt = os.clock()
		c.startedAt = startedAt
		c.activator = player
		c.participants[player] = true
		c.prompt.Enabled = false
		local pools = poolsFor(manifest, c.part.Position)
		local r = RiftChallenges.rng(c.seed + 7)
		publish(c, "running")
		for _, p in activePlayers() do
			local root = Zones.rootOf(p)
			if root and (root.Position - c.part.Position).Magnitude <= 60 then
				Remotes.fire("Message", p, `{c.plan.label} opened: {c.plan.objective}!`)
			end
		end
		if c.plan.boss then
			local spawned = false
			if bossSpawner then
				local ok, res = pcall(bossSpawner :: BossSpawner, c.part.Position, function()
					c.killed += 1
				end)
				spawned = ok and res == true
			else
				spawned = spawnBoss(c)
			end
			if not spawned then
				spawnOne(c, pools, r, true) -- the elite stand-in (see the header)
			end
		end
		if c.plan.objective ~= "survive" then
			startWave(c, pools, r)
		end
		if c.plan.objective ~= "survive" and #c.actors == 0 and not c.boss then
			-- nothing could answer the rift (no mob for this map): no fight, no free reward
			publish(c, "faded")
			Remotes.fire("Message", player, `{c.plan.label} flickers out.`)
			clear(c)
			return
		end
		c.lastTopUp = os.clock() - RiftChallenges.WaveSeconds -- survive: the first batch at once
		-- the run loop
		task.spawn(function()
			while not c.done do
				local now = os.clock()
				local alive, positions, visible = 0, {}, {}
				for _, p in activePlayers() do
					local root = Zones.rootOf(p)
					if root then
						table.insert(positions, { player = p, pos = root.Position })
						if (root.Position - c.part.Position).Magnitude <= RiftChallenges.SurviveRadius then
							c.participants[p] = true
						end
					end
				end
				if c.boss and not c.bossDown then
					alive += 1 -- the boss holds the wave until it is down
				end
				local stillActors = {}
				for _, a in c.actors do
					for userId, dmg in a.mob.damageByUserId do
						local hurter = Players:GetPlayerByUserId(userId)
						if hurter and type(dmg) == "number" and dmg > 0 then
							c.participants[hurter] = true
						end
					end
					if a.mob.isAlive() then
						alive += 1
						table.insert(stillActors, a)
						local pos = a.mob.root.Position
						table.clear(visible)
						local nearest = math.huge
						for _, e in positions do
							local d = (e.pos - pos).Magnitude
							nearest = math.min(nearest, d)
							if d <= 60 then
								table.insert(visible, { id = e.player.UserId, pos = e.pos, dist = d, lit = false })
							end
						end
						local ok = pcall(function()
							local intent = MobBrain.step(a.brain, {
								now = now,
								pos = pos,
								home = c.part.Position,
								nearestPlayerDistance = nearest,
								wanderRadius = 10,
								visible = visible,
								staggered = now < a.mob.staggerUntil,
								hurt = now < a.mob.staggerUntil,
								config = Config.Mobs,
							})
							MobRuntime.act(a.mob, a.brain, intent, now)
							if a.mob.isAlive() then
								MobSteering.step(a.mob, intent.moveTo, intent.speed, now, rayParams)
							end
						end)
						if not ok then
							a.mob.despawn()
						end
					else
						c.killed += 1
					end
				end
				c.actors = stillActors
				local near = false
				for _, e in positions do
					if
						c.participants[e.player]
						and (e.pos - c.part.Position).Magnitude <= RiftChallenges.SurviveRadius
					then
						near = true
					end
				end
				-- waves and survive top-ups
				if c.plan.objective == "waves" and alive == 0 and c.wave < c.plan.waves then
					c.wave += 1
					if c.wave < c.plan.waves then
						startWave(c, pools, r)
						alive = c.spawnedThisWave
					end
				elseif c.plan.objective == "defeat" and alive == 0 and c.wave == 0 and c.killed > 0 then
					c.wave = 1
				elseif c.plan.objective == "survive" and now - c.lastTopUp >= RiftChallenges.WaveSeconds then
					c.lastTopUp = now
					for _ = 1, math.max(0, c.plan.perWave - alive) do
						spawnOne(c, pools, r)
					end
				end
				local status = RiftChallenges.status(c.plan, {
					now = now,
					startedAt = startedAt,
					killed = c.killed,
					alive = alive,
					near = near,
					wave = c.wave,
				})
				if status == "running" then
					publish(c, "running")
				else
					publish(c, status)
					if status == "won" then
						reward(c)
					else
						for p in c.participants do
							if p.Parent then
								Remotes.fire("Message", p, `{c.plan.label} closed. The challenge was lost.`)
							end
						end
					end
					clear(c)
					break
				end
				task.wait(RiftChallengeServer.TickSeconds)
			end
		end)
	end

	local function appear(elapsed: number)
		local exits = points(Markers.Tags.Extract)
		for _, p in points(Markers.Tags.RiftPoint) do
			table.insert(exits, p)
		end
		local candidates = points(Markers.Tags.MobSpawn)
		for _, p in points(Markers.Tags.PatrolPoint) do
			table.insert(candidates, p)
		end
		local playersAt: { { number } } = {}
		for _, p in activePlayers() do
			local root = Zones.rootOf(p)
			if root then
				table.insert(playersAt, { root.Position.X, root.Position.Y, root.Position.Z })
			end
		end
		local cseed = seed + nextIndex * 7919
		local spot = RiftChallenges.pickSpot(cseed, candidates, exits, playersAt)
		if not spot then
			return
		end
		local plan = RiftChallenges.plan(cseed)
		local part = Instance.new("Part")
		part.Name = "RiftChallenge"
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.Transparency = 1
		part.Size = Vector3.new(2, 2, 2)
		part.Position = v3(spot) + Vector3.new(0, 4, 0)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Open the rift"
		prompt.ObjectText = plan.label
		prompt.HoldDuration = RiftChallengeServer.HoldSeconds
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonX -- Controls.PromptGamepadKey
		prompt.Parent = part
		part.Parent = worldFolder
		CollectionService:AddTag(part, RiftChallengeServer.Tag)
		local c: Challenge = {
			part = part,
			prompt = prompt,
			plan = plan,
			seed = cseed,
			spawnedAt = elapsed,
			startedAt = nil,
			activator = nil,
			participants = {},
			boss = nil,
			bossDown = false,
			actors = {},
			killed = 0,
			wave = 0,
			spawnedThisWave = 0,
			lastTopUp = 0,
			done = false,
		}
		current = c
		publish(c, "waiting")
		prompt.Triggered:Connect(function(player: Player)
			activate(c, player)
		end)
	end

	task.spawn(function()
		while true do
			task.wait(1)
			local anyone = #activePlayers() > 0
			if anyone and clockStart == nil then
				clockStart = os.clock()
			end
			if clockStart then
				local elapsed = os.clock() - (clockStart :: number)
				local c = current
				-- an unopened rift fades after Linger seconds
				if c and not c.startedAt and not c.done and elapsed - c.spawnedAt >= RiftChallenges.Linger then
					publish(c, "faded")
					clear(c)
				end
				if anyone and RiftChallenges.mayAppear(elapsed, raidSeconds, schedule[nextIndex], current ~= nil) then
					appear(elapsed)
					nextIndex += 1
				end
			end
		end
	end)
end

return RiftChallengeServer
