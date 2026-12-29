--!strict
-- Separate from catalog counts. No purchase definitions ship in this build.
local PremiumStorage = {}

type Records = { [any]: any }
export type Block = {
	inbox: Records,
	items: Records,
	boundCloth: number,
	boosters: Records,
	receipts: { [string]: any },
}

function PremiumStorage.default(): Block
	return { inbox = {}, items = {}, boundCloth = 0, boosters = {}, receipts = {} }
end

local function validKey(key: any): boolean
	return type(key) == "string" and key ~= ""
end

local function count(value: any): boolean
	return type(value) == "number" and value >= 0 and value < math.huge and value % 1 == 0
end

-- Keep snapshots opaque, including retired fields. Until a catalog can
-- confirm both product and definition version, every snapshot is unavailable.
local function entries(raw: any, timers: boolean): Records
	local result: Records = {}
	if type(raw) == "table" then
		for key, value in raw do
			if validKey(key) or (count(key) and key > 0) then
				if type(value) == "table" and next(value) ~= nil then
					local entry: any = table.clone(value)
					entry.unavailable = true
					result[key] = entry
				elseif timers and validKey(key) and count(value) then
					result[key] = value
				end
			end
		end
	end
	return result
end

function PremiumStorage.sanitize(raw: any): Block
	local block = PremiumStorage.default()
	if type(raw) ~= "table" then
		return block
	end
	block.inbox = entries(raw.inbox, false)
	block.items = entries(raw.items, false)
	block.boosters = entries(raw.boosters, true)
	if count(raw.boundCloth) then
		block.boundCloth = raw.boundCloth
	end
	-- Receipt history is independent of availability. Never expire or re-key it.
	if type(raw.receipts) == "table" then
		for purchaseId, receipt in raw.receipts do
			if validKey(purchaseId) then
				if type(receipt) == "table" and next(receipt) ~= nil then
					block.receipts[purchaseId] = table.clone(receipt)
				elseif receipt == true then
					block.receipts[purchaseId] = true
				end
			end
		end
	end
	return block
end

function PremiumStorage.isPremiumId(id: any): boolean
	return type(id) == "string" and string.sub(id, 1, 8) == "premium:"
end

local function normalId(id: any): boolean
	return not PremiumStorage.isPremiumId(id)
end

PremiumStorage.canSell = normalId
PremiumStorage.canSalvage = normalId
PremiumStorage.canRepair = normalId
PremiumStorage.canMoveToVault = normalId

return PremiumStorage
