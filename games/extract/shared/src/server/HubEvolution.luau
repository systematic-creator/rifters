--!strict
-- Server-owned Convergence prompt, pillar lighting, ritual loop and completion (OT-044,
-- docs/hub-world.md section 8). Hub only: started by the hub's Main.server.luau. It lives in
-- the shared server Framework so its `EvolutionAction` handler sits with every other
-- client -> server handler (tests/run.luau checks that folder).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Evolution = require(Shared:WaitForChild("Evolution"))
local FactionRegistry = require(Shared:WaitForChild("FactionRegistry"))
local ItemDb = require(Shared:WaitForChild("ItemDb"))
local MapList = require(Shared:WaitForChild("MapList"))
local RemoteArgs = require(Shared:WaitForChild("RemoteArgs"))

local AntiCheat = require(script.Parent.AntiCheat)
local HubServer = require(script.Parent.HubServer)
local ProfileStore = require(script.Parent.ProfileStore)
local Remotes = require(script.Parent.Remotes)
local Zones = require(script.Parent.Zones)

local HubEvolution = {}

local function evolutionConfig(): any
	local out: any = table.clone(Config.Hub.Evolution)
	out.MapList = MapList
	out.ItemDb = ItemDb
	out.StashItemCap = Config.StashItemCap
	out.GameId = game.GameId
	return out
end

-- Pure (D382): whether this player's own FP unlocks the Convergence.
function HubEvolution.personalReady(profile: any, factions: { any }): boolean
	return Evolution.unlockReady(profile, factions, evolutionConfig())
end

local function personalReady(profile: any, factions: { any }, config: any): boolean
	return Evolution.unlockReady(profile, factions, config)
end

-- The `evolution` field of the HubState payload (HubServer calls this through its hook).
-- D382: ready/missing are per player, from that player's own FP only.
function HubEvolution.view(profile: any): any
	local config = evolutionConfig()
	local factions = FactionRegistry.all()
	local view = Evolution.view(profile, MapList, config, factions)
	view.ready = personalReady(profile, factions, config)
	view.missing = table.concat(Evolution.missingFactions(profile, factions, config), ",")
	return view
end

local function world(): Instance?
	return workspace:FindFirstChild("HubWorld")
end

-- OT-097 (docs/analytics.md): Convergence telemetry, through HubServer's Analytics. A missing
-- hook or a failure only skips the event (Analytics.log is fail-open itself).
local function logEvent(player: Player, name: string, fields: { [string]: any })
	local log = (HubServer :: any).logConvergence
	if log then
		pcall(log, player, name, fields)
	end
end

local function message(player: Player, text: string)
	Remotes.fire("Message", player, text)
end

local function prompt(beacon: Instance): ProximityPrompt
	local existing = beacon:FindFirstChild("ConvergencePrompt")
	if existing and existing:IsA("ProximityPrompt") then
		return existing
	end
	local p = Instance.new("ProximityPrompt")
	p.Name = "ConvergencePrompt"
	p.ActionText = "Open Convergence"
	p.ObjectText = "Beacon"
	p.MaxActivationDistance = 12
	p.RequiresLineOfSight = false
	p.GamepadKeyCode = Enum.KeyCode.ButtonX
	p.ClickablePrompt = true
	p.HoldDuration = 0
	p.Parent = beacon
	return p
end

-- Pure: which pillars are lit for the given island stages (`stageOf[factionId]`).
-- Stubs stay dark; an open faction is lit at or above `threshold`.
function HubEvolution.litPillars(
	factions: { any },
	stageOf: { [string]: number },
	threshold: number
): { [string]: boolean }
	local lit = {}
	for _, faction in factions do
		lit[faction.id] = faction.status ~= "stub" and (stageOf[faction.id] or 0) >= threshold
	end
	return lit
end

local function updatePillars(root: Instance)
	local islands = root:FindFirstChild("Islands")
	local stageOf = {}
	for _, faction in FactionRegistry.all() do
		local island = islands and islands:FindFirstChild(faction.id)
		stageOf[faction.id] = if island then (island:GetAttribute("Stage") or 0) :: number else 0
	end
	local lit = HubEvolution.litPillars(FactionRegistry.all(), stageOf, Config.Hub.EvolutionStage)
	for _, faction in FactionRegistry.all() do
		local pillar = root:FindFirstChild("Pillar_" .. faction.id, true)
		if pillar and pillar:IsA("BasePart") then
			pillar:SetAttribute("Lit", lit[faction.id])
			pillar.Color = if lit[faction.id]
				then Color3.fromRGB(faction.npc.accent[1], faction.npc.accent[2], faction.npc.accent[3])
				else Color3.fromRGB(48, 48, 49)
			pillar.Material = Enum.Material.Neon
		end
	end
end

-- Pure: one ritual second. `present` is the number of qualifying players in the ring
-- (`ritualOpen`). Returns the next charge, the surges to flash, the `RitualState` to
-- publish and whether the ritual completed this second. A completed charge resets to
-- zero, so other players on the same server can still run and finish their own ritual
-- after it has evolved (owner decision on PR #53); `Evolved` itself only flips once.
function HubEvolution.ritualTick(
	ritual: any,
	dt: number,
	present: number,
	ready: boolean,
	evolved: boolean,
	config: any
): (any, { number }, string, boolean)
	local nextRitual, surges, complete = Evolution.ritualStep(ritual, dt, present, ready, config)
	local minPlayers = Evolution.minRitualPlayers(config, if config then config.GameId or 0 else 0)
	local label
	if complete then
		label = "complete"
		nextRitual = { progress = 0, brokenFor = 0 }
	elseif present >= minPlayers and ready then
		label = "charging"
	elseif evolved and present == 0 then
		label = "complete"
	elseif not ready then
		label = "idle"
	else
		label = "paused"
	end
	return nextRitual, surges, label, complete
end

local function insideRing(player: Player, ring: BasePart): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and root:IsA("BasePart") and Zones.contains(ring, root.Position)
end

-- Pure: how many players charge the ritual. Players whose own ritual is open qualify; a
-- player who already finished can stand in the ring and add to the count (no second
-- reward, hub-world.md section 8), but only while someone who still qualifies is there.
-- Pure (OT-097): the players to log as having joined this ritual charge, added to `joined`.
-- A qualifying player in the ring counts once per charge, from the first second they are
-- there while it charges (or on the second it completes).
function HubEvolution.ritualJoins(joined: { [any]: boolean }, players: { any }, label: string): { any }
	local out = {}
	if label ~= "charging" and label ~= "complete" then
		return out
	end
	for _, player in players do
		if not joined[player] then
			joined[player] = true
			table.insert(out, player)
		end
	end
	return out
end

-- Pure (OT-097): whether a started charge has drained back to nothing (the ritual failed).
function HubEvolution.ritualFailed(before: number, after: number, complete: boolean): boolean
	return not complete and before > 0 and after <= 0
end

-- Pure (OT-447): the waiting notice for a ring that needs more players. When the ritual is
-- ready and the ring holds at least one but fewer than `minPlayers` charging players, each
-- qualifying player in it is told once. `told` remembers who was told and keeps only the
-- players still in the ring, so a player who leaves and returns is told again; it empties
-- when the ring empties, when the ritual charges, or when it is not ready. Never shown where
-- one player is enough. Returns the players to tell now.
function HubEvolution.ritualWaitNotices(
	told: { [any]: boolean },
	players: { any },
	charging: number,
	ready: boolean,
	minPlayers: number
): { any }
	local out = {}
	if not ready or minPlayers <= 1 or charging <= 0 or charging >= minPlayers then
		table.clear(told)
		return out
	end
	local inRing = {}
	for _, player in players do
		inRing[player] = true
	end
	for player in told do
		if not inRing[player] then
			told[player] = nil
		end
	end
	for _, player in players do
		if not told[player] then
			told[player] = true
			table.insert(out, player)
		end
	end
	return out
end

-- Pure (OT-447): the waiting notice text for a ritual that needs `minPlayers` players.
function HubEvolution.ritualWaitText(minPlayers: number): string
	local count = if minPlayers == 2 then "two players" else `{minPlayers} players`
	return `The Convergence ritual needs {count}. Waiting for someone to join.`
end

function HubEvolution.chargeCount(qualifying: number, helpers: number): number
	return if qualifying > 0 then qualifying + helpers else 0
end

-- The players inside the ring whose ritual is open, and how many finished players help.
local function present(root: Instance): ({ Player }, number)
	local ring = root:FindFirstChild("Beacon")
	local ringPart = ring and ring:FindFirstChild("RitualRing")
	if not ringPart or not ringPart:IsA("BasePart") then
		return {}, 0
	end
	local result, helpers = {}, 0
	local config = evolutionConfig()
	local factions = FactionRegistry.all()
	for _, player in Players:GetPlayers() do
		local profile = ProfileStore.get(player)
		if profile and insideRing(player, ringPart) then
			local view = Evolution.view(profile, MapList, config)
			if view.ritualOpen and personalReady(profile, factions, config) then
				table.insert(result, player)
			elseif view.state == "done" then
				helpers += 1
			end
		end
	end
	return result, helpers
end

local function rewardText(ids: { string }): string
	local names = {}
	for _, id in ids do
		local item = ItemDb.get(id)
		table.insert(names, if item then item.name else id)
	end
	return table.concat(names, ", ")
end

function HubEvolution.start()
	local root = world()
	if not root then
		return
	end
	local beacon = root:FindFirstChild("Beacon")
	if not beacon then
		return
	end
	local config = evolutionConfig()
	local state = { progress = 0, brokenFor = 0 }
	local lastProgress = -1
	-- OT-097: the players who joined the current charge (weak keys: a player who leaves goes).
	local joined: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	local waitTold: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any -- OT-447

	HubServer.evolutionView = HubEvolution.view
	local function refresh(player: Player)
		local send = HubServer.refresh
		if send then
			send(player)
		end
	end
	local function open(player: Player)
		refresh(player)
		Remotes.fire("OpenPanel", player, "convergence")
	end
	prompt(beacon).Triggered:Connect(function(player)
		if AntiCheat.cooldown(player, "convergence_prompt", Config.AntiCheat.PromptCooldown) then
			open(player)
		end
	end)

	Remotes.on("EvolutionAction", 0.5, function(player: Player, rawAction: any)
		local action = RemoteArgs.evolutionAction(rawAction)
		if not action then
			AntiCheat.flag(player, "bad_args", "EvolutionAction")
			return
		end
		local profile = ProfileStore.get(player)
		if not profile then
			return
		end
		local ok, err
		if action == "start" then
			ok, err =
				Evolution.start(profile, personalReady(profile, FactionRegistry.all(), config), os.time(), MapList)
		else
			ok, err = Evolution.tribute(profile, ItemDb, config)
		end
		if not ok then
			message(player, err or "That action is not available.")
			return
		end
		if action == "tribute" then
			logEvent(player, "convergence_chapter", { chapter = 3 }) -- OT-097: Tribute paid
		end
		ProfileStore.save(player)
		open(player)
	end)

	root:SetAttribute("RitualState", "idle")
	root:SetAttribute("RitualProgress", 0)
	root:SetAttribute("RitualPlayers", 0)
	task.spawn(function()
		local ticks = 0
		while root.Parent do
			task.wait(0.5)
			ticks += 1
			if ticks % 4 == 1 then
				-- Every 2 s: pillars, and the Evolved ratchet from a finished player present.
				updatePillars(root)
				if root:GetAttribute("Evolved") ~= true then
					for _, player in Players:GetPlayers() do
						local profile = ProfileStore.get(player)
						if profile and Evolution.view(profile, MapList, config).state == "done" then
							root:SetAttribute("Evolved", true)
							break
						end
					end
				end
			end
			local players, helpers = present(root)
			local charging = HubEvolution.chargeCount(#players, helpers)
			-- D382: the ritual runs while at least one player in the ring personally qualifies.
			local ready = #players > 0
			local ring = beacon:FindFirstChild("RitualRing")
			if ring and ring:IsA("BasePart") then
				ring.Transparency = if ready then 0.3 else 1
			end
			root:SetAttribute("RitualPlayers", charging)
			local progress = math.round(state.progress * 50) / 50
			if progress ~= lastProgress then
				lastProgress = progress
				root:SetAttribute("RitualProgress", progress)
			end
			if ticks % 2 ~= 0 then
				continue
			end
			-- Once a second: the ritual itself. It keeps running after the server has
			-- evolved, so every player can still finish their own Convergence here.
			local evolved = root:GetAttribute("Evolved") == true
			local before = state.progress
			local nextState, surges, label, complete =
				HubEvolution.ritualTick(state, 1, charging, ready, evolved, config)
			state = nextState
			for _, player in HubEvolution.ritualJoins(joined, players, label) do
				logEvent(player, "convergence_ritual", { result = "joined" })
			end
			-- OT-447: tell a lone player once that the ritual needs another player
			local minPlayers = Evolution.minRitualPlayers(config, if config then config.GameId or 0 else 0)
			for _, player in HubEvolution.ritualWaitNotices(waitTold, players, charging, ready, minPlayers) do
				message(player, HubEvolution.ritualWaitText(minPlayers))
			end
			if HubEvolution.ritualFailed(before, state.progress, complete) then
				for player in joined do
					logEvent(player, "convergence_ritual", { result = "failed" })
				end
				table.clear(joined)
			end
			root:SetAttribute("RitualState", label)
			for _, surge in surges do
				root:SetAttribute("RitualSurge", math.round(surge * 3))
			end
			if complete then
				-- Show the full bar once; the charge itself has reset for the next ritual.
				lastProgress = 1
				root:SetAttribute("RitualProgress", 1)
				for _, player in players do
					local profile = ProfileStore.get(player)
					-- D382 lead default: check the player's own FP again before the reward.
					if profile and personalReady(profile, FactionRegistry.all(), config) then
						local ok, rewards =
							Evolution.complete(profile, ItemDb, math.random, config, FactionRegistry.all(), os.time())
						if ok then
							joined[player] = nil
							logEvent(player, "convergence_ritual", { result = "completed" })
							ProfileStore.save(player)
							message(player, "Convergence complete. Rewards: " .. rewardText(rewards :: { string }))
							refresh(player)
						end
					end
				end
				-- OT-097: a joined player who was not rewarded (left the ring) failed this ritual.
				for player in joined do
					logEvent(player, "convergence_ritual", { result = "failed" })
				end
				table.clear(joined)
				if not evolved then
					root:SetAttribute("Evolved", true)
				end
			end
		end
	end)
end

return HubEvolution
