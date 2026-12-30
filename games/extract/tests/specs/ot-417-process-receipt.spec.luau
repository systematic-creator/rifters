--!strict
return function(t: any)
	local src = t.GAME .. "/shared/src/"
	local F = t.loadModule(t.GAME .. "/tests/helpers/premium_fakes.luau")
	local Purchases = t.loadModule(src .. "server/Purchases.luau")
	local function identity(x: any)
		return x
	end
	local optional = { sanitize = identity }
	local modules: any = {
		Config = t.Config,
		Stash = t.Stash,
		ItemDb = t.ItemDb,
		ClassProfile = optional,
		Tutorial = optional,
		Settings = optional,
		PremiumStorage = t.loadModule(src .. "shared/PremiumStorage.luau"),
		PremiumCatalog = t.loadModule(src .. "shared/PremiumCatalog.luau"),
	}
	local folder = {
		WaitForChild = function(_, name)
			return modules[name]
		end,
	}
	modules.Shared = folder
	local config = t.loadModule(
		src .. "server/PremiumConfig.luau",
		{ game = {
			GetService = function()
				return folder
			end,
		}, require = identity }
	)
	local flags = table.clone(config.Default)
	flags.ids = { dev = { xp_booster_1 = F.FAKE_PRODUCT_ID }, prod = {} }
	local function setup()
		local db = F.newProfileStore()
		local market = F.newMarketplace()
		local player = { UserId = F.FAKE_PLAYER_ID, Parent = true, SetAttribute = function() end }
		local key = t.Config.ProfileKeyPrefix .. tostring(player.UserId)
		local x: any = { db = db, market = market, key = key, player = player, r = F.newReceipt() }
		local services: any = {
			ReplicatedStorage = folder,
			RunService = {
				IsStudio = function()
					return true
				end,
			},
			Players = {
				PlayerAdded = {
					Connect = function(_, fn)
						x.load = fn
					end,
				},
				PlayerRemoving = {
					Connect = function(_, fn)
						x.release = fn
					end,
				},
				GetPlayers = function()
					return {}
				end,
				GetPlayerByUserId = function(_, id)
					return if id == player.UserId then player else nil
				end,
			},
			DataStoreService = {
				GetDataStore = function()
					return {
						UpdateAsync = function(_, k, fn)
							if x.pause then
								x.pause = false
								coroutine.yield()
							end
							if x.memory then
								error("Studio API disabled")
							end
							local ok, value = db:UpdateAsync(k, fn)
							if not ok and db.lastError then
								error(db.lastError)
							end
							return value
						end,
					}
				end,
			},
		}
		local store = t.loadModule(src .. "server/ProfileStore.luau", {
			game = {
				JobId = db.serverId,
				PlaceId = 1,
				GetService = function(_, name)
					return services[name]
				end,
				BindToClose = function() end,
			},
			task = {
				spawn = function() end,
				wait = function(delay)
					if not delay then
						coroutine.yield()
					end
				end,
			},
			require = identity,
		})
		x.store = store
		store.start()
		local adapters = {
			marketplace = market,
			players = services.Players,
			profileStore = store,
			clock = F.newClock(42),
			decisions = F,
			universeId = config.DevUniverseId,
			config = {
				productKeyForId = function(id, universe, kind)
					return config.productKeyForId(id, universe, kind, flags)
				end,
			},
		}
		Purchases.start(adapters)
		Purchases.start(adapters)
		x.deliver = function()
			return market:DeliverReceipt(x.r)
		end
		return x
	end
	local function verify(x: any)
		local p = x.db:GetSaved(x.key).premium
		for _, entries in { p.inbox, p.receipts } do
			t.eq(next(entries), x.r.PurchaseId, "one purchase")
			t.eq(next(entries, x.r.PurchaseId), nil, "no extra entries")
			t.eq(entries[x.r.PurchaseId].productKey, "xp_booster_1", "mapped product")
		end
		t.eq(p.inbox[x.r.PurchaseId].receivedAt, 42, "clock")
	end
	t.test("ot-417: disabled sales, full stash, transform replay and duplicate", function()
		local x = setup()
		t.eq(x.market:GetInstallCount(), 1, "installed once")
		x.load(x.player)
		local live = x.store.get(x.player)
		live.stash.cloth = t.Config.StashItemCap
		x.db.runTransformTwice = true
		assert(x.deliver())
		assert(x.deliver())
		t.eq(x.db.persistCount, 2, "lock plus one grant")
		verify(x)
		live.premium = modules.PremiumStorage.default()
		assert(x.store.save(x.player))
		verify(x)
	end)
	t.test("ot-417: failed and ambiguous writes", function()
		local x = setup()
		x.load(x.player)
		x.db.failMode = "beforeWrite"
		local ok, decision = x.deliver()
		assert(not ok, "failed write")
		t.eq(decision, F.NotProcessedYet, "pending")
		t.eq(x.db.transformCalls, 5, "load plus initial attempt and three retries")
		assert(not x.db:GetSaved(x.key).premium, "no grant on failure")
		assert(not next(x.store.get(x.player).premium.inbox), "no grant on failure")
		x.db.failMode = "afterWrite"
		assert(x.deliver())
		t.eq(x.db.persistCount, 2, "ambiguous write persisted once")
		verify(x)
	end)
	t.test("ot-417: absent, unloaded, unknown, foreign lock and memory stay pending", function()
		local x = setup()
		assert(not x.deliver(), "receipt must remain pending")
		x.load(x.player)
		x.r.PlayerId += 1
		assert(not x.deliver(), "receipt must remain pending")
		x.r.PlayerId -= 1
		x.r.ProductId += 1
		assert(not x.deliver(), "receipt must remain pending")
		x.r.ProductId -= 1
		x.db:UpdateAsync(x.key, function(old)
			old.lock.jobId = "other"
			return old
		end)
		assert(not x.deliver(), "receipt must remain pending")
		t.eq(x.db.persistCount, 2, "no unauthorized writes")
		local y = setup()
		y.load(y.player)
		y.memory = true
		assert(not y.deliver(), "receipt must remain pending")
		assert(y.store.isMemoryMode(), "Studio fallback active")
		assert(not y.deliver(), "receipt must remain pending")
	end)
	for _, mode in { "duplicate", "save", "release" } do
		t.test("ot-417: overlapping " .. mode, function()
			local x = setup()
			x.load(x.player)
			x.pause = true
			local first = coroutine.wrap(function()
				assert(x.deliver())
				return true
			end)
			local second = coroutine.wrap(function()
				if mode == "duplicate" then
					assert(x.deliver())
				elseif mode == "save" then
					assert(x.store.save(x.player))
				else
					x.release(x.player)
				end
				return true
			end)
			assert(not first(), "operation should suspend")
			assert(not second(), "operation should suspend")
			if mode == "release" then
				assert(not x.deliver(), "receipt must remain pending")
			end
			assert(first())
			assert(second())
			verify(x)
			t.eq(x.db.persistCount, if mode == "duplicate" then 2 else 3, "serialized writes")
			if mode == "release" then
				assert(not x.db:GetSaved(x.key).lock, "release clears lock")
			end
		end)
	end
end
