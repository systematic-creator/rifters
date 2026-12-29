--!strict
-- Tests: premium purchase fakes (receipts, profile store, marketplace, clock)
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.

return function(ctx: any)
	local test = ctx.test
	local check = ctx.check
	local eq = ctx.eq

	-- Under the Lune runner specs are loaded in memory, so a plain relative
	-- require cannot resolve; existing specs load modules through the
	-- harness loader with a game-relative path. Prefer the relative
	-- require when it works and fall back to that loader.
	local requiredOk, required = pcall(require, "../helpers/premium_fakes")
	local Fakes = if requiredOk and type(required) == "table"
		then required
		else ctx.loadModule(ctx.GAME .. "/tests/helpers/premium_fakes.luau")

	print("premium fakes")

	test("premium fakes: receipt builder makes fake receipts with all fields", function()
		local receipt = Fakes.newReceipt()
		check(type(receipt.PurchaseId) == "string" and #receipt.PurchaseId > 0, "receipt has a PurchaseId")
		check(
			string.sub(receipt.PurchaseId, 1, #Fakes.PURCHASE_ID_PREFIX) == Fakes.PURCHASE_ID_PREFIX,
			"PurchaseId is a test-only fake id"
		)
		eq(receipt.PlayerId, Fakes.FAKE_PLAYER_ID, "receipt PlayerId")
		eq(receipt.ProductId, Fakes.FAKE_PRODUCT_ID, "receipt ProductId")
		eq(receipt.CurrencySpent, Fakes.FAKE_CURRENCY_SPENT, "receipt CurrencySpent")

		local second = Fakes.newReceipt()
		check(second.PurchaseId ~= receipt.PurchaseId, "each built receipt gets a new PurchaseId")

		local custom = Fakes.newReceipt({
			PurchaseId = "fake-purchase-custom",
			PlayerId = 910099,
			ProductId = 920099,
			CurrencySpent = 25,
		})
		eq(custom.PurchaseId, "fake-purchase-custom", "override PurchaseId")
		eq(custom.PlayerId, 910099, "override PlayerId")
		eq(custom.ProductId, 920099, "override ProductId")
		eq(custom.CurrencySpent, 25, "override CurrencySpent")
	end)

	test("premium fakes: duplicate delivery of one receipt reaches the handler twice", function()
		local market = Fakes.newMarketplace()
		local seen: { string } = {}
		local granted: { [string]: boolean } = {}
		market.ProcessReceipt = function(receipt: any): string
			table.insert(seen, receipt.PurchaseId)
			if granted[receipt.PurchaseId] then
				return Fakes.NotProcessedYet
			end
			granted[receipt.PurchaseId] = true
			return Fakes.PurchaseGranted
		end

		local receipt = Fakes.newReceipt()
		local firstOk, firstDecision = market:DeliverReceipt(receipt)
		local secondOk, secondDecision = market:DeliverReceipt(receipt)

		eq(#seen, 2, "handler saw both deliveries")
		eq(seen[1], receipt.PurchaseId, "first delivery carries the PurchaseId")
		eq(seen[2], receipt.PurchaseId, "duplicate delivery carries the same PurchaseId")
		eq(market:GetDeliveryCount(receipt.PurchaseId), 2, "marketplace counted both deliveries")
		eq(#market.deliveries, 2, "both deliveries are recorded")
		check(firstOk and firstDecision == Fakes.PurchaseGranted, "first delivery is granted")
		check(not secondOk and secondDecision == Fakes.NotProcessedYet, "duplicate is not granted twice")
	end)

	test("premium fakes: a transform that runs twice commits only the last run", function()
		local store = Fakes.newProfileStore({ coins = 10 })
		store.runTransformTwice = true
		local runs = 0
		local ok, value = store:UpdateAsync("coins", function(old: any): any
			runs += 1
			return (old or 0) + 5
		end)
		check(ok, "update succeeds")
		eq(runs, 2, "transform ran twice")
		eq(store.transformCalls, 2, "store counted both transform runs")
		eq(value, 15, "only the last run commits, so the value moves once")
		eq(store:GetAsync("coins"), 15, "stored value moved once")
		eq(store:GetSaved("coins"), 15, "saved value moved once")
	end)

	test("premium fakes: a failed write leaves the stored value unchanged", function()
		local store = Fakes.newProfileStore({ coins = 10 })
		store.failMode = "beforeWrite"
		local ok = store:UpdateAsync("coins", function(old: any): any
			return (old or 0) + 5
		end)
		check(not ok, "update reports failure")
		check(store.lastError ~= nil, "failure records an error")
		eq(store:GetAsync("coins"), 10, "live value is unchanged")
		eq(store:GetSaved("coins"), 10, "saved value is unchanged")
		eq(store.writeCount, 0, "nothing was written")
		eq(store.persistCount, 0, "nothing was persisted")
	end)

	test("premium fakes: a write that succeeds but reports an error still lands", function()
		local store = Fakes.newProfileStore({ coins = 10 })
		store.failMode = "afterWrite"
		local ok = store:UpdateAsync("coins", function(old: any): any
			return (old or 0) + 5
		end)
		check(not ok, "update reports an error")
		check(store.lastError ~= nil, "reported error is recorded")
		eq(store:GetAsync("coins"), 15, "live value landed despite the error")
		eq(store:GetSaved("coins"), 15, "saved value landed despite the error")
		eq(store.writeCount, 1, "the write happened")
	end)

	test("premium fakes: a lock owned by another server blocks writes", function()
		local store = Fakes.newProfileStore({ coins = 10 })
		check(store:TryAcquireLock("profile", "fake-server-b"), "another server takes the lock")
		eq(store:GetLockOwner("profile"), "fake-server-b", "lock owner is recorded")
		check(not store:TryAcquireLock("profile"), "this server cannot take the held lock")

		local lockedOk = store:UpdateAsync("profile", function(_old: any): any
			return { coins = 99 }
		end)
		check(not lockedOk, "write under another server's lock fails")
		eq(store:GetAsync("profile"), nil, "locked write stored nothing")

		store:ReleaseLock("profile", "fake-server-b")
		eq(store:GetLockOwner("profile"), nil, "lock is released")
		local ok = store:UpdateAsync("profile", function(_old: any): any
			return { coins = 99 }
		end)
		check(ok, "write succeeds once the lock is free")
		eq(store:GetAsync("profile").coins, 99, "value lands after release")
	end)

	test("premium fakes: memory-only mode keeps writes out of saved data", function()
		local store = Fakes.newProfileStore({ coins = 10 })
		store.memoryOnly = true
		check(store.memoryOnly, "memory-only flag is readable")
		local ok = store:UpdateAsync("coins", function(old: any): any
			return (old or 0) + 5
		end)
		check(ok, "memory-only update succeeds")
		eq(store:GetAsync("coins"), 15, "live value moves in memory")
		eq(store:GetSaved("coins"), 10, "saved value does not move in memory-only mode")
		eq(store.persistCount, 0, "memory-only mode never persists")

		store.memoryOnly = false
		local persistedOk = store:UpdateAsync("coins", function(old: any): any
			return (old or 0) + 1
		end)
		check(persistedOk, "update succeeds after leaving memory-only mode")
		eq(store:GetSaved("coins"), 16, "saved value moves once persistence is back")
		eq(store.persistCount, 1, "one persisted write")
	end)

	test("premium fakes: a second ProcessReceipt install is counted and replaces the first", function()
		local market = Fakes.newMarketplace()
		eq(market:GetInstallCount(), 0, "no installs yet")
		eq(market:GetProcessReceipt(), nil, "no callback yet")

		local firstCalls = 0
		local first = function(_receipt: any): string
			firstCalls += 1
			return Fakes.PurchaseGranted
		end
		market.ProcessReceipt = first
		eq(market:GetInstallCount(), 1, "first install is counted")
		eq(market:GetProcessReceipt(), first, "first callback is recorded")
		eq(market.ProcessReceipt, first, "first callback reads back through the field")

		local secondCalls = 0
		local second = function(_receipt: any): string
			secondCalls += 1
			return Fakes.NotProcessedYet
		end
		market.ProcessReceipt = second
		eq(market:GetInstallCount(), 2, "second install is counted")
		eq(market.installCount, 2, "install count field agrees")
		eq(market:GetProcessReceipt(), second, "second callback replaces the first")

		local receipt = Fakes.newReceipt()
		local ok, decision = market:DeliverReceipt(receipt)
		check(not ok and decision == Fakes.NotProcessedYet, "delivery uses the second callback")
		eq(firstCalls, 0, "first callback is no longer called")
		eq(secondCalls, 1, "second callback was called once")
	end)

	test("premium fakes: delivery with no ProcessReceipt is not processed", function()
		local market = Fakes.newMarketplace()
		local receipt = Fakes.newReceipt()
		local ok, decision = market:DeliverReceipt(receipt)
		check(not ok, "delivery without a handler does not succeed")
		eq(decision, Fakes.NotProcessedYet, "delivery without a handler is not processed")
		eq(market:GetDeliveryCount(receipt.PurchaseId), 1, "the attempt is still recorded")
	end)

	test("premium fakes: the clock only moves when told to advance", function()
		local clock = Fakes.newClock(100)
		eq(clock:Now(), 100, "clock starts at the given time")
		eq(clock:Now(), 100, "reading the clock does not move it")
		eq(clock:Advance(30), 130, "advance returns the new time")
		eq(clock:Now(), 130, "clock holds the advanced time")
		eq(clock:Advance(0), 130, "advancing by zero does not move the clock")

		local backwardsOk = pcall(function()
			clock:Advance(-1)
		end)
		check(not backwardsOk, "the clock refuses to move backwards")
		eq(clock:Now(), 130, "a refused advance leaves the clock unchanged")

		local fresh = Fakes.newClock()
		eq(fresh:Now(), 0, "a new clock starts at zero")
	end)
end
