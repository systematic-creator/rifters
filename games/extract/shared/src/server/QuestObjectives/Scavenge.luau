--!strict
-- Scavenge objective, server side (OT-166; docs/quests.md section 2.4). "Bring out N of these
-- items": the items are real loot the server rolled in this raid, and a raider is credited
-- when they extract with them. Shared/Quests decides everything (Quests.scavengeTake / Give /
-- Leave keep one ledger for the raid server, see the comment there); this module only feeds it
-- and reports the credit to QuestService, which shares it with every squad member who holds
-- the contract and commits it at extraction like any other progress.
-- No remote: every call below comes from the raid server's own pickup, drop, use and
-- extraction code, never from a client. Wiring for the raid boot (RaidManager, the lead's):
--   * Scavenge.start() once;
--   * onPickup, after Inventory.add:            Scavenge.onTaken(player, itemId, added)
--   * DropItem and UseItem, after the removal:  Scavenge.onGiven(player, itemId, n)
--   * finish(player, "extracted"), BEFORE QuestService.onExtract:
--                                               Scavenge.onExtract(player, r.inv.items)
--   * finish(player, any other result):         Scavenge.onLost(player, r.inv.items)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Quests = require(Shared:WaitForChild("Quests"))

local Server = script.Parent.Parent
local QuestService = require(Server:WaitForChild("QuestService"))

local Scavenge = {}

local finds = Quests.newFinds() -- one raid per server
local started = false

function Scavenge.start()
	if started then
		return
	end
	started = true
	QuestService.registerObjective("scavenge", Quests.scavengeProgress)
end

-- A raider took n of an item from the world (any pickup).
function Scavenge.onTaken(_player: Player, itemId: string, n: number)
	Quests.scavengeTake(finds, itemId, n)
end

-- n of an item left a raider's bag into the world or was used.
function Scavenge.onGiven(_player: Player, itemId: string, n: number)
	Quests.scavengeGive(finds, itemId, n)
end

-- The raider extracts carrying `carried`: report the credit (before QuestService.onExtract,
-- so it is committed in the same save). Returns the credited items.
function Scavenge.onExtract(player: Player, carried: { [string]: number }): { [string]: number }
	local credit = Quests.scavengeLeave(finds, carried)
	if next(credit) ~= nil then
		QuestService.report(player, { kind = Quests.Scavenge.Event, items = credit })
	end
	return credit
end

-- Downed, timed out or gone: what they carried leaves the ledger and counts for no one.
function Scavenge.onLost(_player: Player, carried: { [string]: number })
	Quests.scavengeLeave(finds, carried)
end

return Scavenge
