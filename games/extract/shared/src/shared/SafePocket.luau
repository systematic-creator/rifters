--!strict
local ItemDb = require(script.Parent.ItemDb)

-- An empty pocket is nil. One occupied slot holds the whole selected stack.
export type Stack = { id: string, count: number }

local SafePocket = { Slots = 1 }

function SafePocket.eligible(item: any): boolean
	if type(item) ~= "table" or type(item.id) ~= "string" then
		return false
	end

	local definition = ItemDb.get(item.id)
	local count = item.count
	return definition ~= nil
		and definition.rarity ~= "legendary"
		and definition.exclusiveTo ~= "quest"
		and type(count) == "number"
		and count >= 1
		and count <= definition.stack
		and count == math.floor(count)
end

function SafePocket.put(pocket: Stack?, item: Stack): (Stack?, Stack?)
	if not SafePocket.eligible(item) then
		return pocket, nil
	end
	return item, pocket
end

-- Reporting a protected stack does not remove it from the pocket.
function SafePocket.keptOnLoss(pocket: Stack?, result: string): Stack?
	if result == "died" or result == "mia" or result == "disconnected" then
		return if SafePocket.eligible(pocket) then pocket else nil
	end
	return nil
end

return SafePocket
