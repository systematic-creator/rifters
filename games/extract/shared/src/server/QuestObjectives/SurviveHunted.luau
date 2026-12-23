--!strict
-- Survive while hunted, server side (OT-163; docs/quests.md section 2.3). Quests.huntStep
-- decides everything (windows, who is hunted, when a window ends and whether it counts); this
-- module only reads the raid for it once a second and points the existing killer pressure lure
-- at the holder through KillerPressure.setHunt. The killer is the map's normal roaming killer:
-- no extra killer, no new stats, no new remote (progress rides on ex_quest / QuestState and the
-- warnings on the existing Message remote).
-- Opt-in: only raiders who accepted the contract (its card carries warn = "hunted") hold it, so
-- a squad mate who declined a shared hunted contract is never the target.
-- Call start() on a raid server, once, after the killers exist (the raid's pressure loop calls
-- KillerPressure.step every second; this module only sets its target).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local KillerPressure = require(Shared:WaitForChild("KillerPressure"))
local MapList = require(Shared:WaitForChild("MapList"))
local Quests = require(Shared:WaitForChild("Quests"))

local Server = script.Parent.Parent
local ProfileStore = require(Server:WaitForChild("ProfileStore"))
local QuestService = require(Server:WaitForChild("QuestService"))
local Remotes = require(Server:WaitForChild("Remotes"))
local Zones = require(Server:WaitForChild("Zones"))

local SurviveHunted = {}

export type Options = {
	mapId: string,
	raidSeconds: number, -- the raid's length
	elapsed: () -> number, -- raid seconds so far (the same clock KillerPressure.step gets)
	isActive: () -> boolean,
	raiders: () -> { Player }, -- players alive in the raid
	isDown: ((Player) -> boolean)?, -- knocked out (default: no live humanoid)
	atExtract: ((Player) -> boolean)?, -- standing in an extract zone
}

local started = false

-- Windows the player's survive contracts on this map still want (the largest), or 0.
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
			c.kind == "survive"
			and type(e) == "table"
			and e.state == "active"
			and Quests.mapCounts(c, mapId, MapList)
		then
			local p = if type(e.progress) == "number" then e.progress else 0
			most = math.max(most, math.clamp(c.target.count - p, 0, Quests.Hunt.Windows))
		end
	end
	return most
end

local function tell(players: { Player }, text: string)
	for _, p in players do
		Remotes.fire("Message", p, text)
	end
end

function SurviveHunted.start(opts: Options)
	if started then
		return
	end
	started = true
	QuestService.registerObjective("survive", Quests.huntProgress)
	local state = Quests.newHunt()
	local target: Player? = nil
	local straggle = Config.Pressure.MinRoamRadius * Quests.Hunt.StraggleFactor

	KillerPressure.setHunt({
		target = function(_now: number): Vector3?
			local root = if target and target.Parent then Zones.rootOf(target) else nil
			return if root then root.Position else nil
		end,
		lured = function(_index: number)
			Quests.huntLured(state)
		end,
	})

	task.spawn(function()
		while true do
			task.wait(1)
			if not opts.isActive() then
				target = nil
				continue
			end
			local ok, err = pcall(function()
				local alive = opts.raiders()
				local positions: { [Player]: Vector3 } = {}
				for _, player in alive do
					local root = Zones.rootOf(player)
					if root then
						positions[player] = root.Position
					end
				end
				local holders: { Quests.Hunted } = {}
				local byId: { [number]: Player } = {}
				for _, player in alive do
					local wants = need(player, opts.mapId)
					local at = positions[player]
					if wants > 0 and at then
						byId[player.UserId] = player
						local others: { Vector3 } = {}
						for other, pos in positions do
							if other ~= player then
								table.insert(others, pos)
							end
						end
						local down = if opts.isDown then opts.isDown(player) else Zones.humanoidOf(player) == nil
						table.insert(holders, {
							userId = player.UserId,
							need = wants,
							alive = not down,
							atExtract = if opts.atExtract then opts.atExtract(player) else false,
							straggling = Quests.straggling(at, others, straggle),
						})
					end
				end
				local before = state.active
				local reports, who = Quests.huntStep(
					state,
					opts.elapsed(),
					opts.raidSeconds,
					holders,
					KillerPressure.HuntBusy,
					Config.Pressure
				)
				for _, r in reports do
					local player = byId[r.userId] or Players:GetPlayerByUserId(r.userId)
					if player then
						QuestService.report(player, r.event)
						tell({ player }, "You survived the hunt. Extract to bank it.")
					end
				end
				local now = if who then byId[who] else nil
				if now and not before then
					local mates = {}
					for _, p in alive do
						if p ~= now then
							table.insert(mates, p)
						end
					end
					tell({ now }, `You are being hunted. Stay alive for {Config.Pressure.LureSeconds} s.`)
					tell(mates, `{now.DisplayName} is being hunted.`)
				end
				target = now
			end)
			if not ok then
				target = nil
				warn(`[SurviveHunted] tick failed, continuing: {err}`)
			end
		end
	end)
end

return SurviveHunted
