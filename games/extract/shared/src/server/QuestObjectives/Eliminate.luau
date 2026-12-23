--!strict
-- Eliminate objective, server side (OT-139). Turns the existing kill and knockout results into
-- quest events (Shared/Quests/objectives/eliminate decides everything) and reports them to
-- QuestService, which shares them with every squad member holding the contract and commits
-- them at extraction. It hooks the single call site in MobDirector (a killed mob is retired)
-- and in KillerAI (a knockout or finish is emitted); neither changes behaviour. Call start()
-- on a raid server, once.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("Quests"):WaitForChild("objectives"):WaitForChild("eliminate"))

local Server = script.Parent.Parent
local KillerAI = require(Server:WaitForChild("KillerAI"))
local MobDirector = require(Server:WaitForChild("MobDirector"))
local QuestService = require(Server:WaitForChild("QuestService"))

local Eliminate = {}

local ledger = Rules.newLedger() -- one raid per server: each kill and knockout counts once
local started = false

local function present(): ({ [number]: boolean }, { [number]: Player })
	local ids: { [number]: boolean } = {}
	local byId: { [number]: Player } = {}
	for _, player in Players:GetPlayers() do
		ids[player.UserId] = true
		byId[player.UserId] = player
	end
	return ids, byId
end

local function report(event: any, key: string?, userId: number?)
	if not event or not key or not userId or not Rules.firstTime(ledger, key) then
		return
	end
	local _, byId = present()
	local player = byId[userId]
	if player then
		QuestService.report(player, event)
	end
end

-- MobDirector: a mob was killed (retired as killed, once per mob).
function Eliminate.onMobKilled(mob: any)
	report(Rules.mobKill(mob, (present())))
end

-- KillerAI: a knockout or finish life event.
function Eliminate.onLifeEvent(life: any)
	report(Rules.knockout(life, (present())))
end

function Eliminate.start()
	if started then
		return
	end
	started = true
	QuestService.registerObjective(Rules.Kind, Rules.progress)
	MobDirector.onMobKilled = Eliminate.onMobKilled
	KillerAI.onQuestEvent = Eliminate.onLifeEvent
end

return Eliminate
