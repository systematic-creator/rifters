--!strict
-- Contracts on the client (OT-137): sends the one QuestAction request and keeps the last
-- QuestState snapshot (display data only). No UI here: the contract board and the raid
-- tracker (OT-138) are built on request / state / onChanged. The server decides everything.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))

local QuestClient = {}

local latest: any = nil
local listeners: { (any) -> () } = {}
local started = false

-- action: "accept" | "abandon" | "claim" | "share"; id: an offer key from QuestState.
function QuestClient.request(action: string, id: string)
	Net.get("QuestAction"):FireServer({ action = action, id = id })
end

-- The last QuestState snapshot, or nil before the server sent one.
function QuestClient.state(): any
	return latest
end

function QuestClient.onChanged(fn: (any) -> ())
	table.insert(listeners, fn)
end

function QuestClient.start()
	if started then
		return
	end
	started = true
	Net.get("QuestState").OnClientEvent:Connect(function(payload: any)
		latest = payload
		for _, fn in listeners do
			task.spawn(fn, payload)
		end
	end)
end

return QuestClient
