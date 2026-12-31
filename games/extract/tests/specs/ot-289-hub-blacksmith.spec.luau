--!strict
-- Tests: OT-289, the Hub Blacksmith (D169, D174): salvage returns components by rarity and is
-- never worth more than 60 % of a piece's value or of what crafting it costs; craft, upgrade and
-- reroll costs rise with rarity and level and follow the Smithing ladder; the server rejects
-- malformed requests, a raid in progress, a far Rifter, unknown or equipped pieces and short
-- wallets without changing anything, and saves a crafted piece that survives a reload; the
-- panel's pure parts; the station is primitives inside its budget with an X prompt; wiring.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local check, eq, test = ctx.check, ctx.eq, ctx.test
	local fs = ctx.fs
	local GAME = ctx.GAME

	print("ot-289 hub blacksmith")

	local deps: { [string]: any } = { Config = ctx.Config, ItemDb = ctx.ItemDb }
	for _, name in
		{
			"Weapons",
			"WeaponAffix",
			"LevelCurve",
			"GearAffixes",
			"GearSlots",
			"ClassKits",
			"ClassProfile",
			"Stash",
			"SkillLevels",
			"BlacksmithRules",
		}
	do
		deps[name] = ctx.loadModule(ctx.SHARED .. name .. ".luau", {
			script = { Parent = deps },
			require = function(m: any)
				return m
			end,
		})
	end
	local R, S, G, A, K = deps.BlacksmithRules, deps.Stash, deps.GearSlots, deps.GearAffixes, deps.SkillLevels
	local ItemDb = ctx.ItemDb

	local shared = {
		WaitForChild = function(_, name: string)
			return assert(deps[name], "unexpected module " .. name)
		end,
	}
	local Blacksmith = ctx.loadModule(GAME .. "/shared/src/server/Blacksmith.luau", {
		game = {
			GetService = function(_, _name: string)
				return {
					WaitForChild = function()
						return shared
					end,
					PlayerRemoving = { Connect = function() end },
				}
			end,
		},
		require = function(m: any)
			return m
		end,
	})

	local function worth(items: { [string]: number }): number
		local sum = 0
		for id, n in items do
			sum += ItemDb.get(id).value * n
		end
		return sum
	end
	local function piece(rarity: string, level: number, slot: string?, uid: string?): any
		local g = G.roll(level * 31 + #rarity, level, slot or "weapon", rarity)
		g.uid = uid or "g_0001"
		g.durability = 100
		return g
	end
	local function deep(v: any): any
		if type(v) ~= "table" then
			return v
		end
		local out = {}
		for k, x in v do
			out[k] = deep(x)
		end
		return out
	end
	local function same(a: any, b: any): boolean
		if type(a) ~= type(b) then
			return false
		elseif type(a) ~= "table" then
			return a == b
		end
		for k, x in a do
			if not same(x, b[k]) then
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
	-- a profile with Smithing and Salvaging at the cap, rich in Credits and components
	local function rich(): any
		local p = S.defaultProfile(ctx.Config)
		p.coins = 10000000
		p.xp = 0 -- character level 1: room to upgrade
		p.skills = { smithing = K.MaxXp, salvaging = K.MaxXp }
		for _, id in
			{ "scrap_metal", "cloth", "mech_parts", "wire", "electronics", "precious_metal", "essence_rune_dust" }
		do
			p.stash[id] = 5000
		end
		return p
	end
	local near = { near = true, seed = 4242 }

	test("ot-289: salvage gives components by rarity, never more than 60 % of value or of the craft cost", function()
		local last = 0
		for _, rarity in G.Rarities do
			local yieldWorth = worth(R.salvageYield(piece(rarity, 1), K.MaxSalvageBonus))
			check(yieldWorth > last, rarity .. " gives more than the rarity below")
			last = yieldWorth
			for _, level in { 1, 10, 25, 50 } do
				local p = piece(rarity, level)
				local w = worth(R.salvageYield(p, K.MaxSalvageBonus))
				check(w <= R.MaxShareOfValue * R.value(p), `{rarity} L{level}: at most 60 % of its value`)
				local cost = R.craftCost(rarity, level)
				check(
					w <= R.MaxShareOfValue * (cost.coins + worth(cost.items)),
					`{rarity} L{level}: no profit over crafting`
				)
				local back = R.salvageYield(p, 0)
				for id, n in cost.items do
					check((back[id] or 0) < n, `{rarity}: salvage returns less {id} than crafting took`)
				end
			end
		end
	end)

	test("ot-289: craft, upgrade and reroll costs rise; Smithing gates rarity and the level cap", function()
		local prev = 0
		for _, rarity in G.Rarities do
			local c = R.craftCost(rarity, 10)
			check(c.coins > prev, rarity .. " craft costs more")
			prev = c.coins
			check(R.craftCost(rarity, 40).coins > c.coins, rarity .. " costs more at a higher level")
		end
		local p = piece("rare", 10)
		local u1 = R.upgradeCost(p)
		p.itemLevel = 30
		check(R.upgradeCost(p).coins > u1.coins, "upgrades cost more as the level rises")
		check(R.rerollCost(piece("epic", 10)).coins > R.rerollCost(piece("rare", 10)).coins, "rerolls rise with rarity")
		-- Smithing 1: only Common
		local craftCommon = R.craft("armor", "common", 5, 0, 7, "g_0002")
		check(
			craftCommon ~= nil and craftCommon.rarity == "common" and craftCommon.itemLevel == 5,
			"Common at Smithing 1"
		)
		local none, why = R.craft("armor", "rare", 5, 0, 7, "g_0002")
		check(none == nil and type(why) == "string", "Rare needs Smithing 35")
		check(R.craft("armor", "rare", 5, K.total(35), 7, "g_0002") ~= nil, "Rare at Smithing 35")
		check(R.craft("hat", "common", 5, 0, 7, "g_0002") == nil, "unknown slot")
		check(R.craft("armor", "mythic", 5, 0, 7, "g_0002") == nil, "unknown rarity")
		-- the level cap: character level + the Smithing upgrade cap, never past the max
		eq(R.levelCap(10, 0), 12, "Smithing 1 allows two levels above yours")
		eq(R.levelCap(49, K.MaxXp), A.MaxItemLevel, "never past the max item level")
		local c = piece("common", 12)
		local top, reason = R.upgrade(c, 10, 0)
		check(top == nil and type(reason) == "string", "no upgrade past the cap")
		local up, cost = R.upgrade(piece("common", 11), 10, 0)
		check(up ~= nil and up.itemLevel == 12 and cost.coins > 0, "one level up")
		-- an upgraded piece stays valid (affixes inside the new range) and never mutates the input
		-- OT-482 (D335): Smithing caps at 100, so Epic (60) and Legendary (85) are reachable
		check(not K.allows("smithing", K.total(59), "epic"), "Epic needs Smithing 60")
		check(K.allows("smithing", K.total(60), "epic"), "Epic at Smithing 60")
		check(not K.allows("smithing", K.total(84), "legendary"), "Legendary needs Smithing 85")
		check(K.allows("smithing", K.total(85), "legendary"), "Legendary at Smithing 85")
		check(K.allows("smithing", K.MaxXp, "legendary"), "the Smithing cap (100) reaches Legendary")
		local r = piece("rare", 20)
		local before = deep(r)
		local up2 = assert(R.upgrade(r, 40, K.MaxXp), "rare upgrade")
		check(same(r, before), "upgrade never mutates its input")
		check(G.valid(up2), "the upgraded piece is valid")
		local rolled = assert(R.reroll(r, 1, K.MaxXp, A.rng(99)), "reroll")
		check(same(r, before), "reroll never mutates its input")
		check(G.valid(rolled) and rolled.affixes[1].id == r.affixes[1].id, "same affix, a value inside its range")
		check(R.reroll(piece("common", 5), 1, K.MaxXp, A.rng(1)) == nil, "common gear has nothing to reroll")
		check(R.reroll(r, 9, K.MaxXp, A.rng(1)) == nil, "no such affix")
	end)

	test("ot-289: the server rejects malformed requests and never trusts a value", function()
		check(Blacksmith.parse("craft", "weapon", "rare") ~= nil, "a craft request")
		check(Blacksmith.parse("salvage", "g_0001") ~= nil, "a salvage request")
		check(Blacksmith.parse("reroll", "g_0001", 2) ~= nil, "a reroll request")
		for i, args in
			{
				{ "forge", "weapon", "rare" },
				{ "craft", "hat", "rare" },
				{ "craft", "weapon", "mythic" },
				{ "craft", "weapon", "rare", 5000 },
				{ "salvage", "gold_watch" },
				{ "salvage", "g_0001", 3 },
				{ "upgrade", { "g_0001" } },
				{ "reroll", "g_0001", 1.5 },
				{ "reroll", "g_0001", 9 },
				{ "reroll", "g_0001", "1" },
				{ nil, nil, nil },
				{ "salvage", "g_0001", nil, { value = 999 } },
			}
		do
			eq(Blacksmith.parse(args[1], args[2], args[3], args[4]), nil, `malformed request {i} dropped`)
		end
		local src = fs.readFile(GAME .. "/shared/src/server/Blacksmith.luau")
		check(not string.find(src, "OnServerEvent", 1, true), "no remote binding in shared/src/server (spec 15)")
	end)

	test("ot-289: rejections change nothing; craft, upgrade and salvage charge once and save", function()
		local p = rich()
		local ok, text = Blacksmith.apply(p, Blacksmith.parse("craft", "relic", "rare"), near)
		check(ok and type(text) == "string", "crafted")
		eq(#p.ownedGear, 1, "one piece owned")
		local g = p.ownedGear[1]
		check(g.slot == "relic" and g.rarity == "rare" and S.isUid(g.uid), "the crafted piece")
		local cost = R.craftCost("rare", S.level(p.xp))
		eq(p.coins, 10000000 - cost.coins, "Credits charged once")
		for id, n in cost.items do
			eq(p.stash[id], 5000 - n, id .. " charged once")
		end
		-- the crafted piece survives a save and reload
		local back = S.sanitize(deep(p), ItemDb, ctx.Config)
		eq(#back.ownedGear, 1, "kept after a reload")
		eq(back.ownedGear[1].uid, g.uid, "same uid")

		local cases = {
			{
				label = "a raid in progress",
				mutate = function(q: any)
					q.raid = { mapId = "forest_cabin" }
				end,
				req = { "upgrade", g.uid },
				ctx = near,
			},
			{ label = "far from the station", req = { "upgrade", g.uid }, ctx = { near = false, seed = 1 } },
			{ label = "a piece you don't own", req = { "upgrade", "g_zzzz" }, ctx = near },
			{
				label = "not enough Credits",
				mutate = function(q: any)
					q.coins = 10
				end,
				req = { "craft", "weapon", "common" },
				ctx = near,
			},
			{
				label = "not enough components",
				mutate = function(q: any)
					q.stash.scrap_metal = 1
				end,
				req = { "craft", "weapon", "common" },
				ctx = near,
			},
			{
				label = "Smithing too low",
				mutate = function(q: any)
					q.skills = {}
				end,
				req = { "craft", "weapon", "epic" },
				ctx = near,
			},
			{
				label = "salvaging what you wear",
				mutate = function(q: any)
					q.equipped = { relic = g.uid }
				end,
				req = { "salvage", g.uid },
				ctx = near,
			},
		}
		for _, case in cases do
			local q = deep(p)
			if case.mutate then
				case.mutate(q)
			end
			local before = deep(q)
			local accepted, reason = Blacksmith.apply(q, Blacksmith.parse(table.unpack(case.req)), case.ctx)
			check(not accepted and type(reason) == "string", case.label .. " rejected")
			check(same(q, before), case.label .. ": nothing changed")
		end
		check(not Blacksmith.apply(nil, Blacksmith.parse("salvage", g.uid), near), "no profile")

		-- upgrade: one level, charged once
		local coins = p.coins
		local up = R.upgradeCost(g)
		check(Blacksmith.apply(p, Blacksmith.parse("upgrade", g.uid), near), "upgraded")
		eq(p.ownedGear[1].itemLevel, g.itemLevel + 1, "one level up")
		eq(p.coins, coins - up.coins, "upgrade charged once")
		-- reroll keeps the piece valid
		check(Blacksmith.apply(p, Blacksmith.parse("reroll", g.uid, 1), near), "rerolled")
		check(G.valid(p.ownedGear[1]), "still valid")
		-- salvage removes the piece and adds its yield
		local yield = R.salvageYield(p.ownedGear[1], K.salvageBonus(p.skills.salvaging))
		local stashBefore = deep(p.stash)
		check(Blacksmith.apply(p, Blacksmith.parse("salvage", g.uid), near), "salvaged")
		eq(#p.ownedGear, 0, "the piece is gone")
		for id, n in yield do
			eq(p.stash[id], stashBefore[id] + n, id .. " added")
		end
	end)

	test("ot-289: the panel's view, tiles and costs", function()
		local p = rich()
		check(Blacksmith.apply(p, Blacksmith.parse("craft", "weapon", "rare"), near), "crafted a weapon")
		check(Blacksmith.apply(p, Blacksmith.parse("craft", "armor", "common"), near), "crafted armor")
		p.equipped = { armor = p.ownedGear[2].uid }
		local view = Blacksmith.view(p)
		eq(#view.pieces, 2, "two pieces")
		eq(#view.craft, 15, "three slots, five rarities")
		local P = ctx.loadModule(GAME .. "/shared/src/client/BlacksmithPanel.luau", {
			Color3 = {
				fromRGB = function(r: number, g: number, b: number)
					return { r, g, b }
				end,
			},
			game = {
				GetService = function()
					return {
						WaitForChild = function()
							return {
								WaitForChild = function(_, name: string)
									return name
								end,
							}
						end,
					}
				end,
			},
			require = function(name: string)
				if name == "Controls" then
					return { PanelHints = {} }
				elseif name == "ItemDb" then
					return ItemDb
				elseif name == "SafeArea" then
					return ctx.loadModule(ctx.SHARED .. "SafeArea.luau")
				elseif name == "UiTheme" then
					return { Touch = 44 }
				end
				error("unexpected require " .. tostring(name))
			end,
		})
		eq(#P.tiles(view, "salvage"), 1, "salvage leaves out what you wear")
		eq(#P.tiles(view, "upgrade"), 2, "upgrade shows everything")
		eq(
			P.costText({ coins = 1500, items = { wire = 4, scrap_metal = 10 } }),
			"1,500 C + 10 Scrap Metal, 4 Wire",
			"cost text"
		)
		eq(P.costText({ coins = 600, items = {} }), "600 C", "Credits only")
		local rows = P.craftRows(view, "relic")
		eq(#rows, 5, "five rarities")
		check(rows[1].allowed and rows[1].affordable, "Common is allowed and affordable")
		check(not P.canPay({ coins = 1, components = {} }, { coins = 5, items = {} }), "short wallet")
		for _, c in { { 844, 390, 0 }, { 1920, 1080, 96 } } do
			local r = P.rect(c[1], c[2], c[3])
			check(r.w > 0 and r.h > 0 and r.x >= 0 and r.y >= 0, "docks inside the safe area")
		end
		local src = fs.readFile(GAME .. "/shared/src/client/BlacksmithPanel.luau")
		check(string.find(src, "Nav.open(", 1, true) ~= nil, "opens through Nav")
		check(string.find(src, "trap = true", 1, true) ~= nil, "traps the selection; B closes")
		check(string.find(src, " C", 1, true) ~= nil, "costs in Credits (C)")
	end)

	test("ot-289: the station is primitives inside its budget, with an X prompt; wired in a pcall", function()
		local roblox = ctx.roblox
		if roblox then
			local H = ctx.loadModule(GAME .. "/places/hub/src/server/HubBlacksmith.luau", {
				Instance = roblox.Instance,
				Vector3 = roblox.Vector3,
				CFrame = roblox.CFrame,
				Color3 = roblox.Color3,
				UDim2 = roblox.UDim2,
				Enum = roblox.Enum,
			})
			local root = roblox.Instance.new("Folder")
			local anvil = H.build(root)
			local model = root:FindFirstChild("Blacksmith")
			local parts, lights, transparent, neon = 0, 0, 0, 0
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					parts += 1
					if d.Transparency > 0 then
						transparent += 1
					end
					if d.Material == roblox.Enum.Material.Neon then
						neon += 1
					end
				elseif d:IsA("Light") then
					lights += 1
				end
			end
			check(parts <= H.Limits.parts, `{parts} parts within {H.Limits.parts}`)
			eq(lights, 0, "no lights")
			eq(transparent, 0, "no transparency")
			eq(neon, 0, "no Neon")
			local prompt = anvil:FindFirstChildOfClass("ProximityPrompt")
			check(prompt ~= nil and prompt.GamepadKeyCode == roblox.Enum.KeyCode.ButtonX, "an X prompt")
		end
		local src = fs.readFile(GAME .. "/places/hub/src/server/HubBlacksmith.luau")
		check(string.find(src, "GamepadKeyCode = Enum.KeyCode.ButtonX", 1, true) ~= nil, "X on a controller")
		check(not string.find(string.lower(src), "rbxassetid", 1, true), "no asset ids")
		local main = fs.readFile(GAME .. "/places/hub/src/server/Main.server.luau")
		check(string.find(main, 'step("HubBlacksmith"', 1, true) ~= nil, "built and wired in a step (pcall)")
		local client = fs.readFile(GAME .. "/places/hub/src/client/Main.client.luau")
		check(string.find(client, 'extra("BlacksmithPanel"', 1, true) ~= nil, "the panel starts in a pcall")
	end)
end
