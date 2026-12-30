--!strict
local Purchases = {}
local installed: { [any]: boolean } = {}

type Adapters = {
	marketplace: any,
	players: any,
	profileStore: any,
	config: any,
	universeId: number,
	clock: { Now: (any) -> number },
	decisions: any?,
}

local function deliver(a: Adapters, receipt: any): boolean
	local id = receipt.PurchaseId
	if type(id) ~= "string" or id == "" then
		return false
	end
	local player = a.players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return false
	end
	-- Sales switches govern prompts only. Honor outstanding developer products.
	local key = a.config.productKeyForId(receipt.ProductId, a.universeId, "product")
	if not key then
		return false
	end
	local now = a.clock:Now()
	local function grant(block: any): boolean
		if block.receipts[id] then
			return false
		end
		block.inbox[id] = { purchaseId = id, productKey = key, receivedAt = now, unavailable = true }
		block.receipts[id] = { productKey = key, productId = receipt.ProductId, receivedAt = now }
		return true
	end
	-- Each retry reads the stored receipt again, including after an ambiguous error.
	for _ = 1, 4 do
		if a.players:GetPlayerByUserId(receipt.PlayerId) ~= player then
			return false
		end
		if a.profileStore.updatePremium(player, grant) then
			return true
		end
	end
	return false
end

function Purchases.start(adapters: Adapters)
	local market = adapters.marketplace
	if installed[market] then
		return
	end
	local decisions = adapters.decisions or Enum.ProductPurchaseDecision
	market.ProcessReceipt = function(receipt: any)
		local ok, granted = pcall(deliver, adapters, receipt)
		return if ok and granted then decisions.PurchaseGranted else decisions.NotProcessedYet
	end
	installed[market] = true
end
return Purchases
