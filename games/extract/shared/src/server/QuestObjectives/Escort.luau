--!strict
-- Escort objective, server side (OT-165; docs/quests.md section 2.4). Lead a slow ward from
-- the map's escort start to its end marker or an extract. Quests.escortStep decides everything
-- (start, follow, wait, delivered, hidden); this module builds the ward (EscortWard), steps the
-- rules twice a second and walks the ward with the existing MobSteering. No new remote (the
-- messages ride on Message), no killer and no mob: nothing targets the ward.
-- Wiring for the raid boot (the lead's): Escort.start({ mapId, start, finish, extracts,
-- raiders, isActive }) once, where `start` is the map's EX_QuestEscortStart marker, `finish`
-- its EX_QuestEscortEnd marker (optional: without it only "extract" contracts can finish) and
-- `extracts` the map's extract zone parts. OT-203: `rifts` (optional) are the map's rift zones;
-- they count as extracts for "extract" goals whatever their state (a sealed rift still counts
-- for delivery; leaving through it needs it open).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MapList = require(Shared:WaitForChild("MapList"))
local Quests = require(Shared:WaitForChild("Quests"))

local Server = script.Parent.Parent
local MobSteering = require(Server:WaitForChild("MobSteering"))
local ProfileStore = require(Server:WaitForChild("ProfileStore"))
local QuestService = require(Server:WaitForChild("QuestService"))
local Remotes = require(Server:WaitForChild("Remotes"))
local Zones = require(Server:WaitForChild("Zones"))
local EscortWard = require(script.Parent:WaitForChild("EscortWard"))

local Escort = {}

export type Options = {
	mapId: string,
	start: BasePart, -- EX_QuestEscortStart
	finish: BasePart?, -- EX_QuestEscortEnd
	extracts: { BasePart },
	rifts: { BasePart }?, -- OT-203: rift points are extracts too
	raiders: () -> { Player }, -- players alive in the raid
	isActive: () -> boolean,
}

local E = Quests.Escort
local WARD_UID = -1650 -- MobSteering keys its path cache by uid; mobs count up from 1
local started = false

-- The goals this player's escort contracts on this map still want ("marker" / "extract").
local function wants(player: Player, mapId: string): { [string]: boolean }
	local out: { [string]: boolean } = {}
	local profile = ProfileStore.get(player)
	if not profile then
		return out
	end
	local block = Quests.block(profile)
	for key, c in QuestService.byKey(block) do
		local e = block.active[key]
		if
			c.kind == "escort"
			and type(e) == "table"
			and e.state == "active"
			and Quests.mapCounts(c, mapId, MapList)
		then
			out[c.target.to] = true
		end
	end
	return out
end

local function tell(players: { Player }, text: string)
	for _, p in players do
		Remotes.fire("Message", p, text)
	end
end

function Escort.start(opts: Options)
	if started then
		return
	end
	started = true
	QuestService.registerObjective("escort", Quests.escortProgress)
	local ward = EscortWard.build(opts.start.Position, workspace)
	local root = ward.PrimaryPart :: BasePart
	local humanoid = ward:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	humanoid.HealthChanged:Connect(function()
		humanoid.Health = humanoid.MaxHealth -- it cannot be hurt (the ForceField already blocks damage)
	end)
	local mob = {
		uid = WARD_UID,
		model = ward,
		root = root,
		humanoid = humanoid,
		dormant = false,
		isAlive = function(): boolean
			return ward.Parent ~= nil
		end,
	}
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { ward }
	local state = Quests.newEscort()
	local leader: Player? = nil

	task.spawn(function()
		while state.phase ~= "delivered" and state.phase ~= "hidden" do
			task.wait(0.5)
			if not opts.isActive() then
				continue
			end
			local ok, err = pcall(function()
				local alive = opts.raiders()
				local holders: { Vector3 } = {}
				local holderPlayers: { Player } = {}
				local goalKinds: { [string]: boolean } = {}
				for _, player in alive do
					local want = wants(player, opts.mapId)
					local r = Zones.rootOf(player)
					if next(want) ~= nil and r then
						table.insert(holders, r.Position)
						table.insert(holderPlayers, player)
						for k in want do
							goalKinds[k] = true
						end
					end
				end
				local goals: { Vector3 } = {}
				if goalKinds.marker and opts.finish then
					table.insert(goals, opts.finish.Position)
				end
				if goalKinds.extract then
					for _, part in opts.extracts do
						table.insert(goals, part.Position)
					end
					if opts.rifts then
						for _, part in opts.rifts do
							table.insert(goals, part.Position)
						end
					end
				end
				local move, event = Quests.escortStep(state, os.clock(), root.Position, holders, goals)
				MobSteering.step(mob, move, E.WalkSpeed, os.clock(), rayParams)
				if event == "started" then
					leader = holderPlayers[1]
					tell(alive, "The ward will follow you. Walk, don't sprint, and keep it close.")
				elseif event == "waiting" then
					tell(holderPlayers, "The ward stopped. Go back for it.")
				elseif event == "delivered" then
					local who = holderPlayers[1] or leader
					if who and who.Parent then
						QuestService.report(who, { kind = E.Event })
					end
					tell(alive, "The ward is safe. Extract to finish the contract.")
				elseif event == "hidden" then
					tell(alive, "The ward hid. The escort failed for this raid.")
					ward:Destroy()
				end
			end)
			if not ok then
				warn(`[Escort] tick failed, continuing: {err}`)
			end
		end
	end)
end

return Escort
