-- Tests: OT-441 refuse newer save profiles unchanged, and validate the base and progress blocks
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(t)
	local Stash = t.Stash
	local Config = t.Config
	local ItemDb = t.ItemDb
	local check = t.check
	local eq = t.eq
	local test = t.test

	local function deepEq(a: any, b: any): boolean
		if type(a) ~= "table" or type(b) ~= "table" then
			return a == b
		end
		for k, v in a do
			if not deepEq(v, b[k]) then
				return false
			end
		end
		for k in b do
			if a[k] == nil then
				return false
			end
		end
		return true
	end

	local function validBase(): any
		return {
			realm = { tier = 2, stations = { stash = true, craft = false }, pedestals = { 1, 2, 3 } },
			archive = { vault = { cloth = 4 }, note = 'a "quoted" line' },
			plots = { { x = 1, y = 2, id = "crate" } },
		}
	end

	test("OT-441 save guard: newer records are detected, v10 and older are not", function()
		eq(Stash.Version, 10, "Stash.Version stays 10")
		for _, v in { 11, 12, 99, 10.5 } do
			check(Stash.isNewerRecord({ version = v, coins = 5 }), `v{v} is newer`)
		end
		for _, raw in { { version = 10 }, { version = 9 }, { version = 1 }, {}, { version = "99" } } do
			check(not Stash.isNewerRecord(raw), "not newer: " .. tostring(raw.version))
		end
		for _, raw in { nil :: any, 5, "x", true } do
			check(not Stash.isNewerRecord(raw), "a non-table is not newer")
		end
	end)

	test("OT-441 save guard: v10 and older records sanitize exactly as before", function()
		for _, version in { 10, 9, 7, 5 } do
			local raw = { version = version, coins = 83, xp = 12, base = validBase(), progress = { stats = { a = 1 } } }
			local p = Stash.sanitize(raw, ItemDb, Config)
			eq(p.version, 10, `v{version} loads at version 10`)
			eq(p.coins, 83, "coins kept")
			check(deepEq(p.base, raw.base), "a valid base is kept whole")
			check(deepEq(p.progress, raw.progress), "a valid progress is kept whole")
		end
		local none = Stash.sanitize({ version = 10 }, ItemDb, Config)
		eq(none.base, nil, "no base block stays missing")
		eq(none.progress, nil, "no progress block stays missing")
	end)

	test("OT-441 save guard: a valid base with realm and archive keys is kept whole, as a copy", function()
		local raw = { version = 10, base = validBase() }
		local p = Stash.sanitize(raw, ItemDb, Config)
		check(deepEq(p.base, validBase()), "every key kept, unknown ones included")
		check(p.base ~= raw.base, "the block is copied, not kept by reference")
		check(p.base.realm.pedestals ~= raw.base.realm.pedestals, "nested tables are copied")
		eq(p.base.archive.note, 'a "quoted" line', "strings are kept")
	end)

	test("OT-441 save guard: non-table, cyclic, too-deep and oversized blocks are dropped", function()
		local cyclic: any = { a = {} }
		cyclic.a.back = cyclic
		local deep: any = {}
		local node = deep
		for _ = 1, Stash.BlockMaxDepth + 2 do
			node.next = {}
			node = node.next
		end
		local big = { blob = string.rep("x", Stash.BlockMaxBytes) }
		local manyKeys: any = {}
		for i = 1, 2000 do
			manyKeys[`key{i}`] = i
		end
		-- built in two steps: a mixed table literal is itself a lint warning
		local mixed: any = { 1, 2 }
		mixed.x = 3
		local bad: { [string]: any } = {
			["a string"] = "base",
			["a number"] = 7,
			["a boolean"] = true,
			cyclic = cyclic,
			["too deep"] = deep,
			oversized = big,
			["many keys"] = manyKeys,
			["mixed keys"] = mixed,
			["a function"] = { f = function() end },
			["a table key"] = { [{}] = 1 },
			["a fractional key"] = { [1.5] = 1 },
		}
		for label, block in bad do
			local ok, p =
				pcall(Stash.sanitize, { version = 10, coins = 9, base = block, progress = block }, ItemDb, Config)
			check(ok, label .. ": never raises")
			if ok then
				eq(p.base, nil, label .. ": base dropped")
				eq(p.progress, nil, label .. ": progress dropped")
				eq(p.coins, 9, label .. ": the rest of the profile loads")
			end
		end
		-- the depth limit itself still loads
		local atLimit: any = {}
		node = atLimit
		for _ = 1, Stash.BlockMaxDepth - 1 do
			node.next = {}
			node = node.next
		end
		check(Stash.cleanBlock(atLimit) ~= nil, "a block at the depth limit is kept")
		-- a shared (not cyclic) sub-table is fine
		local shared = { 1, 2 }
		check(Stash.cleanBlock({ a = shared, b = shared }) ~= nil, "a shared sub-table is not a cycle")
	end)

	test("OT-441 save guard: NaN and infinite numbers are rejected", function()
		for label, n in { nan = 0 / 0, inf = math.huge, ninf = -math.huge } do
			eq(Stash.cleanBlock({ v = n }), nil, label .. " value")
			if n == n then -- a NaN table key cannot be built in Luau at all
				eq(Stash.cleanBlock({ [n] = 1 }), nil, label .. " key")
			end
			eq(Stash.cleanBlock({ deep = { list = { 1, n } } }), nil, label .. " nested")
			local p = Stash.sanitize({ version = 10, base = { v = n }, progress = { v = n } }, ItemDb, Config)
			eq(p.base, nil, label .. ": base dropped")
			eq(p.progress, nil, label .. ": progress dropped")
		end
		check(Stash.cleanBlock({ v = 1.25, w = -3, z = 0 }) ~= nil, "finite numbers are fine")
	end)

	-- Drive ProfileStore's real load path offline (the same fakes as the OT-415 spec).
	test("OT-441 save guard: ProfileStore refuses a newer record, releases its lock and kicks", function()
		local record: any
		local writes = 0
		local added: any
		local kicked: string? = nil
		local function identity(value: any)
			return value
		end
		local optional = { sanitize = identity }
		local modules = {
			Config = Config,
			ItemDb = ItemDb,
			Stash = Stash,
			PremiumStorage = { sanitize = identity },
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
							local new = transform(record)
							if new ~= nil then
								record = new
								writes += 1
							end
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
			task = { spawn = function() end, wait = function() end },
			require = identity,
		})
		store.start()
		local function player(present: boolean): any
			return {
				UserId = 441,
				Parent = present,
				SetAttribute = function() end,
				Kick = function(_, msg)
					kicked = msg
				end,
			}
		end
		local function newer(): any
			return {
				version = 11,
				coins = 77,
				futureField = { keep = "me" },
				base = validBase(),
				gear = { { uid = "g1", id = "not_a_weapon_yet" } },
			}
		end

		-- the player is present: kicked, nothing loaded, record unchanged apart from the lock
		record = newer()
		local p1 = player(true)
		added(p1)
		eq(store.get(p1), nil, "a newer profile is not kept in memory")
		eq(kicked, store.NewerSaveMessage, "the player is kicked with the friendly message")
		check(string.find(store.NewerSaveMessage, "newer version", 1, true) ~= nil, "the message says why")
		eq(record.lock, nil, "the lock this server took is released")
		check(deepEq(record, newer()), "every field is left exactly as stored")
		eq(record.version, 11, "the version is not lowered")

		-- the player already left: still released untouched, never rebuilt
		kicked = nil
		record = newer()
		local p2 = player(false)
		added(p2)
		eq(kicked, nil, "no kick for a player who left")
		eq(store.get(p2), nil, "not kept in memory")
		check(deepEq(record, newer()), "the left-player path does not write a rebuilt copy")

		-- another server's lock is never cleared by the release
		record = newer()
		record.lock = { jobId = "other", time = os.time() - 10 * Config.SessionLockSeconds }
		added(player(true))
		eq(record.lock, nil, "a stale lock taken over by this server is released")
		check(deepEq(record, newer()), "unchanged")

		-- a v10 record loads as before
		kicked = nil
		writes = 0
		record = { version = 10, coins = 83, base = validBase() }
		local p3 = player(true)
		added(p3)
		eq(kicked, nil, "a v10 profile is not kicked")
		local live = store.get(p3)
		check(live ~= nil, "a v10 profile loads")
		eq(live.coins, 83, "coins load")
		check(deepEq(live.base, validBase()), "its base block loads whole")
		eq(record.lock.jobId, "test", "the session lock is held")
	end)
end
