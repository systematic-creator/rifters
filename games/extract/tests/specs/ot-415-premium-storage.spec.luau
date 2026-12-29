--!strict
return function(t: any)
	local P = t.loadModule(t.SHARED .. "PremiumStorage.luau")
	local empty = { inbox = {}, items = {}, boundCloth = 0, boosters = {}, receipts = {} }
	local function same(a: any, b: any)
		if type(b) ~= "table" then
			t.eq(a, b, "saved value")
			return
		end
		assert(type(a) == "table", "expected table")
		for key, value in b do
			same(a[key], value)
		end
		for key in a do
			assert(b[key] ~= nil, tostring(key))
		end
	end

	t.test("ot-415: fresh defaults, malformed and partial records", function()
		same(P.default(), empty)
		same(P.sanitize(false), empty)
		same(
			P.sanitize({
				inbox = 1,
				items = { false },
				boundCloth = -1,
				boosters = { xp = math.huge },
				receipts = {
					[1] = true,
					bad = false,
				},
			}),
			empty
		)
		local partial = table.clone(empty)
		partial.boundCloth = 7
		same(P.sanitize({ boundCloth = 7 }), partial)
	end)

	local function fixture()
		return {
			inbox = { { productKey = "retired", definitionVersion = 3, snapshot = { quantity = 4 } } },
			items = { ["premium:a"] = { productKey = "unknown", durability = 15 } },
			boundCloth = 6,
			boosters = { xp = 38 },
			receipts = { ["001"] = { productKey = "retired", spent = 1 } },
		}
	end
	t.test("ot-415: unknown definitions survive unchanged except for availability", function()
		local raw = fixture()
		local expected: any = fixture()
		expected.inbox[1].unavailable = true
		expected.items["premium:a"].unavailable = true
		local cleaned = P.sanitize(raw)
		same(cleaned, expected)
		same(raw, fixture())
		same(P.sanitize(cleaned), expected)
	end)

	t.test("ot-415: normal operations exclude premium ids", function()
		assert(P.isPremiumId("premium:a") and not P.isPremiumId("cloth"), "reserved prefix")
		for _, allowed in { P.canSell, P.canSalvage, P.canRepair, P.canMoveToVault } do
			assert(allowed("cloth") and not allowed("premium:a"), "premium operation blocked")
		end
	end)

	-- Exercise ProfileStore's actual lock, load and save callbacks synchronously.
	t.test("ot-415: old profiles and premium saves round trip through ProfileStore", function()
		local record: any
		local added: any
		local player = { UserId = 42, Parent = true, SetAttribute = function() end }
		local function identity(value: any)
			return value
		end
		local optional = { sanitize = identity }
		local modules = {
			Config = t.Config,
			ItemDb = t.ItemDb,
			Stash = t.Stash,
			PremiumStorage = P,
			ClassProfile = optional,
			Tutorial = optional,
			Settings = optional,
		}
		local services = {
			ReplicatedStorage = {
				WaitForChild = function()
					return {
						WaitForChild = function(_, name)
							return modules[name]
						end,
					}
				end,
			},
			DataStoreService = {
				GetDataStore = function()
					return {
						UpdateAsync = function(_, _, transform)
							record = transform(record)
							return record
						end,
					}
				end,
			},
			Players = {
				PlayerAdded = {
					Connect = function(_, callback)
						added = callback
					end,
				},
				PlayerRemoving = { Connect = function() end },
				GetPlayers = function()
					return {}
				end,
			},
		}
		local store = t.loadModule(t.GAME .. "/shared/src/server/ProfileStore.luau", {
			game = {
				JobId = "test",
				PlaceId = 0,
				GetService = function(_, name)
					return services[name]
				end,
				BindToClose = function() end,
			},
			task = { spawn = function() end },
			require = identity,
		})
		store.start()
		t.eq(t.Stash.Version, 10, "unchanged profile version")
		for version = 0, t.Stash.Version do
			record = { version = if version > 0 then version else nil, coins = 83, class = "knight" }
			local expected = t.Stash.sanitize(record, t.ItemDb, t.Config)
			expected.class = "knight"
			expected.premium = empty
			added(player)
			same(store.get(player), expected)
		end
		local live = store.get(player)
		live.premium = fixture()
		assert(store.save(player), "save succeeds")
		same(record.premium, P.sanitize(fixture()))
		live.premium = nil
		added(player)
		same(store.get(player).premium, P.sanitize(fixture()))
	end)
end
