--!strict
return function(t: any)
	local ps = t.loadModule(t.SHARED .. "PlotState.luau")
	local rules = t.loadModule(t.SHARED .. "BaseRules.luau", {
		script = { Parent = { PlotState = ps } },
		require = function(x)
			return x
		end,
	})
	local args = t.loadModule(t.SHARED .. "RemoteArgs.luau")
	t.test("ot-189: single flat Realm request, salvage still accepts quantities", function()
		for _, raw in
			{
				{ action = "station", id = "stash", count = 2 },
				{ action = "theme", id = "horror", slot = 2 },
				{ action = "theme", id = {} },
				setmetatable({ action = "color", id = "western" }, {}),
				{ action = "unknown", id = "stash" },
			}
		do
			t.eq(args.baseAction(raw, 99), nil, "bad request")
		end
		t.eq(args.baseAction({ action = "salvage", id = "old_coin", count = 3 }, 99).count, 3, "salvage")
	end)
	t.test("ot-189: immutable progression, ordered purchases and caps", function()
		local base: any = {}
		local coins, scrap = 30750, 570
		local prices = { 1500, 3000, 6000, 12000, 500, 750, 1000, 1500, 2000, 2500 }
		local materials = { 30, 60, 120, 300, 10, 10, 10, 10, 10, 10 }
		for i, item in rules.Upgrades do
			t.eq(item.coins, prices[i], "Credits")
			t.eq(item.scrap, materials[i], "Scrap Metal")
			local before = ps.encode(rules.state(base))
			local result = assert(rules.apply(base, item.action, item.id, coins, scrap))
			t.eq(ps.encode(rules.state(base)), before, "immutable")
			base.realm = result.realm
			coins, scrap = result.coins, result.scrap
			t.eq(rules.apply(base, item.action, item.id, 30750, 570), nil, "duplicate")
		end
		t.eq(coins, 0, "total Credits")
		t.eq(scrap, 0, "total materials")
		t.eq(base.realm.pocketTier, 3, "max tier")
		t.eq(base.realm.pedestals, 6, "all pedestals")
		t.eq(rules.apply(base, "pocket", "4", 30750, 570), nil, "tier cap")
		t.eq(rules.apply(base, "pedestal", "7", 30750, 570), nil, "pedestal cap")
		for _, id in ps.Themes do
			local styled =
				rules.apply({ realm = { theme = if id == "western" then "fantasy" else "western" } }, "theme", id, 0, 0)
			t.eq(styled.realm.theme, id, "genre")
		end
	end)
	t.test("ot-189: owner, range, costs, one save, reload and pad lifecycle", function()
		local vec = t.roblox.Vector3
		local owner, changed, loaded, encoded
		local saves = 0
		local profile = t.Stash.defaultProfile(t.Config)
		profile.base = { archive = "keep" }
		local root = {
			Position = vec.zero,
			IsA = function()
				return true
			end,
		}
		local player = {
			UserId = 7,
			GetAttribute = function()
				return 1
			end,
			Character = {
				FindFirstChild = function()
					return root
				end,
			},
		}
		local pad = {
			Position = vec.zero,
			IsA = root.IsA,
			GetAttribute = function()
				return owner
			end,
			SetAttribute = function(_, key, value)
				t.eq(key, ps.Attribute, "attribute")
				encoded = value
			end,
			GetAttributeChangedSignal = function()
				return {
					Connect = function(_, cb)
						changed = cb
					end,
				}
			end,
		}
		local model = {
			GetAttribute = player.GetAttribute,
			FindFirstChild = function()
				return pad
			end,
		}
		local shared = {
			BaseRules = rules,
			PlotState = ps,
			WaitForChild = function(self, key)
				return self[key]
			end,
		}
		local services = {
			Players = {
				GetPlayerByUserId = function(_, id)
					return if id == 7 then player else nil
				end,
			},
			ReplicatedStorage = {
				WaitForChild = function()
					return shared
				end,
			},
		}
		local service = t.loadModule(t.GAME .. "/shared/src/server/BaseService.luau", {
			game = {
				GetService = function(_, name)
					return services[name]
				end,
			},
			require = function(x)
				return x
			end,
			workspace = {
				WaitForChild = function(self)
					return self
				end,
				GetChildren = function()
					return { model }
				end,
			},
		})
		local function act(action, id)
			service.handle(player, profile, assert(args.baseAction({ action = action, id = id }, 99)))
		end
		local ready = false
		service.start({
			get = function()
				return if ready then profile else nil
			end,
			onLoaded = function(cb)
				loaded = cb
			end,
			save = function()
				saves += 1
				if saves == 1 then
					act("theme", "cartoon")
				end
				return true
			end,
		})
		owner = 8
		changed()
		act("station", "stash")
		owner = 7
		changed()
		t.eq(encoded, nil, "waiting for profile")
		ready = true
		loaded(player)
		local initial = encoded
		t.eq(ps.decode(initial).theme, ps.fixture(1).theme, "slot theme")
		t.check(not ps.decode(initial).stations.stash, "Stash starts locked")
		profile.coins = 1500
		profile.stash.scrap_metal = 30
		root.Position = vec.new(100, 0, 0)
		act("station", "stash")
		root.Position = vec.zero
		act("theme", "fake")
		act("color", "fake")
		act("pocket", "3")
		act("pedestal", "2")
		profile.coins = 1499
		act("station", "stash")
		t.eq(profile.stash.scrap_metal, 30, "no material charged")
		profile.coins = 1500
		profile.stash.scrap_metal = 29
		act("station", "stash")
		t.eq(profile.coins, 1500, "no Credits charged")
		t.eq(saves, 0, "no rejection saves")
		t.eq(encoded, initial, "unchanged")
		profile.stash.scrap_metal = 30
		act("station", "stash")
		t.eq(saves, 1, "one save even during reentry")
		t.eq(profile.coins, 0, "charged once")
		t.eq(profile.stash.scrap_metal, nil, "spent stack")
		t.eq(ps.decode(encoded).theme, ps.fixture(1).theme, "purchase preserves slot theme")
		t.eq(ps.decode(encoded).stations.stash, true, "station replicated")
		act("theme", "fantasy")
		act("color", "western")
		t.eq(saves, 3, "free styling saves once each")
		t.eq(ps.decode(encoded).color, ps.DefaultColor.western, "palette")
		t.eq(ps.decode(encoded).theme, "fantasy", "theme")
		t.check(#encoded <= 1024, "compact")
		local saved = encoded
		owner = nil
		changed()
		t.eq(encoded, nil, "cleared")
		profile = t.Stash.sanitize(profile, t.ItemDb, t.Config)
		t.eq(profile.base.archive, "keep", "other base data")
		owner = 7
		changed()
		t.eq(encoded, saved, "reassigned after reload")
	end)
end
