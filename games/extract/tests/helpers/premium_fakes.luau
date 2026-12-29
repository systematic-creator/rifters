--!strict
-- Pure fakes for premium purchase tests. Nothing here talks to Roblox
-- services, DataStores or the network, and game code never requires it.
-- Every id in this file exists only inside test fixtures.

export type Receipt = {
	PurchaseId: string,
	PlayerId: number,
	ProductId: number,
	CurrencySpent: number,
}

export type ReceiptOverrides = {
	PurchaseId: string?,
	PlayerId: number?,
	ProductId: number?,
	CurrencySpent: number?,
}

export type ReceiptHandler = (receipt: Receipt) -> any

export type ProfileTransform = (oldValue: any) -> any

export type ProfileStore = {
	serverId: string,
	memoryOnly: boolean,
	failMode: string,
	runTransformTwice: boolean,
	transformCalls: number,
	writeCount: number,
	persistCount: number,
	lastError: string?,
	UpdateAsync: (self: ProfileStore, key: string, transform: ProfileTransform) -> (boolean, any),
	GetAsync: (self: ProfileStore, key: string) -> any,
	GetSaved: (self: ProfileStore, key: string) -> any,
	TryAcquireLock: (self: ProfileStore, key: string, owner: string?) -> boolean,
	ReleaseLock: (self: ProfileStore, key: string, owner: string?) -> (),
	GetLockOwner: (self: ProfileStore, key: string) -> string?,
}

export type MarketplaceFake = {
	ProcessReceipt: ReceiptHandler?,
	installCount: number,
	deliveries: { Receipt },
	DeliverReceipt: (self: MarketplaceFake, receipt: Receipt) -> (boolean, string),
	GetInstallCount: (self: MarketplaceFake) -> number,
	GetProcessReceipt: (self: MarketplaceFake) -> ReceiptHandler?,
	GetDeliveryCount: (self: MarketplaceFake, purchaseId: string) -> number,
	ClearDeliveries: (self: MarketplaceFake) -> (),
}

export type Clock = {
	Now: (self: Clock) -> number,
	Advance: (self: Clock, seconds: number) -> number,
}

local FAKE_PLAYER_ID = 910001
local FAKE_PRODUCT_ID = 920001
local FAKE_CURRENCY_SPENT = 100
local PURCHASE_ID_PREFIX = "fake-purchase-"

local PurchaseGranted = "PurchaseGranted"
local NotProcessedYet = "NotProcessedYet"

local receiptCounter = 0

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy: { [any]: any } = {}
	for key, item in value do
		copy[deepCopy(key)] = deepCopy(item)
	end
	return copy
end

local function newReceipt(overrides: ReceiptOverrides?): Receipt
	receiptCounter += 1
	local receipt: Receipt = {
		PurchaseId = PURCHASE_ID_PREFIX .. string.format("%04d", receiptCounter),
		PlayerId = FAKE_PLAYER_ID,
		ProductId = FAKE_PRODUCT_ID,
		CurrencySpent = FAKE_CURRENCY_SPENT,
	}
	if overrides ~= nil then
		if overrides.PurchaseId ~= nil then
			receipt.PurchaseId = overrides.PurchaseId
		end
		if overrides.PlayerId ~= nil then
			receipt.PlayerId = overrides.PlayerId
		end
		if overrides.ProductId ~= nil then
			receipt.ProductId = overrides.ProductId
		end
		if overrides.CurrencySpent ~= nil then
			receipt.CurrencySpent = overrides.CurrencySpent
		end
	end
	return receipt
end

local function newProfileStore(initial: { [string]: any }?): ProfileStore
	local live: { [string]: any } = {}
	local saved: { [string]: any } = {}
	local locks: { [string]: string } = {}
	if initial ~= nil then
		for key, value in initial do
			live[key] = deepCopy(value)
			saved[key] = deepCopy(value)
		end
	end

	local store: ProfileStore = {
		serverId = "fake-server-a",
		memoryOnly = false,
		failMode = "none",
		runTransformTwice = false,
		transformCalls = 0,
		writeCount = 0,
		persistCount = 0,
		lastError = nil,
		UpdateAsync = function(self: ProfileStore, key: string, transform: ProfileTransform): (boolean, any)
			local owner = locks[key]
			if owner ~= nil and owner ~= self.serverId then
				self.lastError = "session lock is owned by another server"
				return false, nil
			end
			local runs = if self.runTransformTwice then 2 else 1
			local newValue: any = nil
			for run = 1, runs do
				self.transformCalls += 1
				-- A contended retry starts again from the stored value,
				-- so only the last run can commit.
				local candidate = transform(deepCopy(live[key]))
				if run == runs then
					newValue = candidate
				end
			end
			if newValue == nil then
				self.lastError = nil
				return false, nil
			end
			if self.failMode == "beforeWrite" then
				self.lastError = "fake write failed before writing"
				return false, nil
			end
			live[key] = deepCopy(newValue)
			self.writeCount += 1
			if not self.memoryOnly then
				saved[key] = deepCopy(newValue)
				self.persistCount += 1
			end
			if self.failMode == "afterWrite" then
				self.lastError = "fake write succeeded but reported an error"
				return false, nil
			end
			self.lastError = nil
			return true, deepCopy(newValue)
		end,
		GetAsync = function(_self: ProfileStore, key: string): any
			return deepCopy(live[key])
		end,
		GetSaved = function(_self: ProfileStore, key: string): any
			return deepCopy(saved[key])
		end,
		TryAcquireLock = function(self: ProfileStore, key: string, owner: string?): boolean
			local wanted = owner or self.serverId
			local current = locks[key]
			if current ~= nil and current ~= wanted then
				return false
			end
			locks[key] = wanted
			return true
		end,
		ReleaseLock = function(self: ProfileStore, key: string, owner: string?): ()
			local wanted = owner or self.serverId
			if locks[key] == wanted then
				locks[key] = nil
			end
		end,
		GetLockOwner = function(_self: ProfileStore, key: string): string?
			return locks[key]
		end,
	}
	return store
end

local function newMarketplace(): MarketplaceFake
	local handler: ReceiptHandler? = nil
	local deliveryCounts: { [string]: number } = {}

	local market: MarketplaceFake = {
		ProcessReceipt = nil,
		installCount = 0,
		deliveries = {},
		DeliverReceipt = function(self: MarketplaceFake, receipt: Receipt): (boolean, string)
			table.insert(self.deliveries, deepCopy(receipt))
			deliveryCounts[receipt.PurchaseId] = (deliveryCounts[receipt.PurchaseId] or 0) + 1
			if handler == nil then
				return false, NotProcessedYet
			end
			local result = handler(deepCopy(receipt))
			if result == true or result == PurchaseGranted then
				return true, PurchaseGranted
			end
			return false, NotProcessedYet
		end,
		GetInstallCount = function(self: MarketplaceFake): number
			return self.installCount
		end,
		GetProcessReceipt = function(_self: MarketplaceFake): ReceiptHandler?
			return handler
		end,
		GetDeliveryCount = function(_self: MarketplaceFake, purchaseId: string): number
			return deliveryCounts[purchaseId] or 0
		end,
		ClearDeliveries = function(self: MarketplaceFake): ()
			table.clear(self.deliveries)
			table.clear(deliveryCounts)
		end,
	}

	-- Count every ProcessReceipt install, including a second one that
	-- replaces the first, like assigning the real service field. The
	-- callback stays in an upvalue so every assignment is counted.
	setmetatable(market, {
		__index = function(_self: MarketplaceFake, key: string): any
			if key == "ProcessReceipt" then
				return handler
			end
			return nil
		end,
		__newindex = function(self: MarketplaceFake, key: string, value: any)
			if key == "ProcessReceipt" then
				handler = value
				self.installCount += 1
			else
				rawset(self, key, value)
			end
		end,
	})

	return market
end

local function newClock(start: number?): Clock
	local now = start or 0
	if now ~= now or now < 0 then
		error("fake clock start must be a non-negative number", 2)
	end
	local clock: Clock = {
		Now = function(_self: Clock): number
			return now
		end,
		Advance = function(_self: Clock, seconds: number): number
			if seconds ~= seconds or seconds < 0 then
				error("fake clock only advances forward", 2)
			end
			now += seconds
			return now
		end,
	}
	return clock
end

local PremiumFakes = {
	FAKE_PLAYER_ID = FAKE_PLAYER_ID,
	FAKE_PRODUCT_ID = FAKE_PRODUCT_ID,
	FAKE_CURRENCY_SPENT = FAKE_CURRENCY_SPENT,
	PURCHASE_ID_PREFIX = PURCHASE_ID_PREFIX,
	PurchaseGranted = PurchaseGranted,
	NotProcessedYet = NotProcessedYet,
	newReceipt = newReceipt,
	newProfileStore = newProfileStore,
	newMarketplace = newMarketplace,
	newClock = newClock,
}

return PremiumFakes
