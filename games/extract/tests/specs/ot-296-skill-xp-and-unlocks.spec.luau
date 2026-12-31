-- Tests: OT-296 (D169, D174), skill XP from play and the unlock checks: the D174 rarity
-- ladder and labels, award clamping and the cap, the SkillXp hook (server only, unknown skills
-- ignored, levels published), the unlock-check helpers, and the two call sites (a finished
-- container search, a credited mob kill).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-296 skill xp and unlocks")

	local S = loadModule(SHARED .. "SkillLevels.luau")
	local SERVER = GAME .. "/shared/src/server/"

	local function codeOf(path: string): string
		local src = fs.readFile(path)
		src = src:gsub("%-%-%[%[.-%]%]", "")
		return (src:gsub("%-%-[^\n]*", ""))
	end

	-- SkillXp with a stub profile store and remotes (no Roblox services)
	local function loadSkillXp(profiles: { [any]: any }, messages: { string })
		local shared = {
			WaitForChild = function(_self: any, name: string): any
				assert(name == "SkillLevels", "SkillXp needs only SkillLevels from Shared")
				return "SkillLevels"
			end,
		}
		local rs = {
			WaitForChild = function(_self: any, name: string): any
				assert(name == "Shared", "only Shared")
				return shared
			end,
		}
		local deps = {
			SkillLevels = S,
			ProfileStore = {
				get = function(player: any): any
					return profiles[player]
				end,
				onLoaded = function(_cb: any) end,
			},
			Remotes = {
				fire = function(name: string, _player: any, text: string)
					assert(name == "Message", "only Message")
					table.insert(messages, text)
				end,
			},
		}
		return loadModule(SERVER .. "SkillXp.luau", {
			game = {
				GetService = function(_self: any, name: string): any
					assert(name == "ReplicatedStorage", "only ReplicatedStorage")
					return rs
				end,
			},
			script = { Parent = { ProfileStore = "ProfileStore", Remotes = "Remotes" } },
			require = function(key: any): any
				return deps[key] or error("SkillXp requires an unknown module " .. tostring(key))
			end,
			type = type,
			math = math,
			table = table,
			string = string,
			tostring = tostring,
		})
	end

	local function fakePlayer(): any
		local attrs = {}
		return {
			attrs = attrs,
			SetAttribute = function(_self: any, k: string, v: any)
				attrs[k] = v
			end,
			GetAttribute = function(_self: any, k: string): any
				return attrs[k]
			end,
		}
	end

	test("ot-296: the D174 rarity ladder and its labels", function()
		local names, levels = {}, {}
		for _, r in S.RarityLadder do
			table.insert(names, r.rarity)
			table.insert(levels, tostring(r.level))
		end
		eq(table.concat(names, ","), "common,uncommon,rare,epic,legendary", "five rarities")
		eq(table.concat(levels, ","), "1,15,35,60,85", "D174 levels")
		local lastCap = 0
		for i, r in S.RarityLadder do
			eq(r.rank, i, r.rarity .. " rank")
			check(r.upgradeCap > lastCap, r.rarity .. ": a higher upgrade cap")
			lastCap = r.upgradeCap
		end
		eq(S.Cap, 100, "the cap is 100 (OT-482, D335), so Epic 60 and Legendary 85 are reachable")
		check(S.RarityLadder[#S.RarityLadder].level <= S.Cap, "every rung sits at or under the cap")
		for _, id in S.Ids do
			for _, u in S.Unlocks[id] do
				check(not u.name:lower():find("tier", 1, true), `{u.id}: no "tier N gear" text: {u.name}`)
			end
		end
		eq(S.Unlocks.combat[1].name, "Wield Uncommon gear", "combat label")
		eq(S.Unlocks.combat[2].name, "Wield Rare gear", "combat label")
		eq(S.Unlocks.smithing[1].name, "Forge Uncommon gear", "smithing label")
		eq(S.Unlocks.smithing[2].name, "Forge Rare gear", "smithing label")
		eq(S.Unlocks.combat[1].id, "combat_gear_2", "ids kept")
		eq(S.Unlocks.smithing[2].id, "smith_gear_3", "ids kept")
		for _, list in { S.Unlocks.combat, S.Unlocks.smithing } do
			for _, u in list do
				local r = S.RarityLadder[u.value]
				eq(u.level, r.level, u.id .. " sits on its D174 rung")
			end
		end
	end)

	test("ot-296: unlock-check helpers", function()
		eq(S.rungAt("smithing", 0).rarity, "common", "Common at level 1")
		eq(S.rungAt("smithing", S.total(14)).rarity, "common", "level 14: still Common")
		eq(S.rungAt("smithing", S.total(15)).rarity, "uncommon", "level 15: Uncommon")
		eq(S.rungAt("smithing", S.total(35)).rarity, "rare", "level 35: Rare")
		eq(S.rungAt("smithing", S.total(59)).rarity, "rare", "level 59: still Rare")
		eq(S.rungAt("smithing", S.total(60)).rarity, "epic", "level 60: Epic")
		eq(S.rungAt("smithing", S.total(85)).rarity, "legendary", "level 85: Legendary")
		eq(S.rungAt("smithing", S.MaxXp).rarity, "legendary", "the cap (100) reaches Legendary")
		eq(S.rungAt("salvaging", S.MaxXp).rarity, "common", "not a ladder skill")
		check(S.allows("combat", S.total(15), "uncommon"), "wield Uncommon at 15")
		check(not S.allows("combat", S.total(15), "rare"), "not Rare at 15")
		check(not S.allows("combat", S.total(59), "epic"), "not Epic below 60")
		check(S.allows("combat", S.total(60), "epic"), "Epic at 60 under the cap of 100")
		check(not S.allows("combat", S.MaxXp, "mythic"), "unknown rarity")
		eq(S.upgradeCap(0), 2, "upgrade cap at level 1")
		eq(S.upgradeCap(S.total(35)), 6, "upgrade cap at Rare")
		eq(S.alchemyTier(0), 1, "Common brews")
		eq(S.alchemyTier(S.total(20)), 2, "Uncommon brews at 20")
		eq(S.salvageBonus(0), 0, "no bonus at level 1")
		check(math.abs(S.salvageBonus(S.total(26)) - 0.1) < 1e-9, "+10 % at level 26")
		check(S.salvageBonus(S.MaxXp) <= S.MaxSalvageBonus, "never past the max")
	end)

	test("ot-296: awards are clamped, never pass the cap, and stay slow", function()
		local xp, added, before, after = S.addXp(0, 12)
		eq(xp, 12, "added")
		eq(added, 12, "reported")
		eq(before, 1, "level before")
		eq(after, 1, "level after")
		eq(select(2, S.addXp(0, 1e9)), S.MaxAward, "one award is at most MaxAward")
		eq(select(2, S.addXp(0, -50)), 0, "negative: nothing")
		eq(select(2, S.addXp(0, 0 / 0)), 0, "NaN: nothing")
		eq(select(2, S.addXp(0, "12")), 0, "a string: nothing")
		eq(select(2, S.addXp(0 / 0, 12)), 12, "bad stored XP counts as 0")
		eq(S.addXp(S.MaxXp - 5, 12), S.MaxXp, "never past the cap")
		eq(select(2, S.addXp(S.MaxXp, 12)), 0, "nothing at the cap")
		local _, _, b, a = S.addXp(S.total(15) - 1, 12)
		check(b == 14 and a == 15, "a level-up is reported")
		-- slow: a steady hour of searching (about one a minute between fights) stays near the plan
		check(S.Awards.search * 120 <= S.PlannedXpPerHour * 1.2, "searches stay near the planned rate")
		check(S.Awards.kill * 60 <= S.PlannedXpPerHour * 1.2, "kills stay near the planned rate")
		check(S.MaxXp / S.PlannedXpPerHour > 50, "the cap still takes more than 50 hours in one skill")
	end)

	test("ot-296: search skill by container type", function()
		eq(S.searchSkill("fridge"), "foraging", "food is foraged")
		for _, id in { "drawer", "cabinet", "crate", "locker", "toolbox", "safe", "cash_box", "reliquary_chest" } do
			eq(S.searchSkill(id), "salvaging", id .. " is salvaged")
		end
		eq(S.searchSkill(nil), "salvaging", "unknown: salvaging")
		local types = loadModule(SHARED .. "ContainerTypes.luau")
		for id in S.ForageContainers do
			check(types.Types[id] ~= nil, id .. " is a real container type")
		end
	end)

	test("ot-296: SkillXp awards on the server only, ignores unknown skills and publishes levels", function()
		local profiles, messages = {}, {}
		local X = loadSkillXp(profiles, messages)
		local p = fakePlayer()
		eq(X.award(p, "combat", 15, "kill"), 0, "no profile yet: nothing")
		profiles[p] = {}
		eq(X.award(p, "mining", 15, "kill"), 0, "unknown skill ignored")
		eq(X.award(p, nil, 15, "kill"), 0, "nil skill ignored")
		eq(profiles[p].skills, nil, "nothing written for an unknown skill")
		eq(X.award(p, "combat", 15, "kill"), 15, "awarded")
		eq(profiles[p].skills.combat, 15, "written to the profile")
		eq(p.attrs.SkillLevel_combat, 1, "level published")
		eq(p.attrs.SkillLevel_stealth, 1, "every skill published on the first award")
		eq(X.award(p, "salvaging", 1e9, "search"), S.MaxAward, "clamped")
		profiles[p].skills.combat = S.total(15) - 5
		eq(X.award(p, "combat", 15, "kill"), 15, "awarded")
		eq(p.attrs.SkillLevel_combat, 15, "the new level")
		check(messages[#messages]:find("Combat level 15!", 1, true) ~= nil, "a level-up message")
		check(messages[#messages]:find("Wield Uncommon gear", 1, true) ~= nil, "names the unlock")
		profiles[p].skills.combat = S.MaxXp
		local before = #messages
		eq(X.award(p, "combat", 15, "kill"), 0, "nothing at the cap")
		eq(#messages, before, "no message at the cap")
		eq(X.attribute("alchemy"), "SkillLevel_alchemy", "attribute name")
	end)

	test("ot-296: a finished search and a credited kill award the right skill", function()
		local containers = codeOf(SERVER .. "Containers.luau")
		local searched = containers:find("ctx.onSearched(player, box.typeId, #made)", 1, true)
		local award =
			containers:find('xp.award(player, xp.searchSkill(box.typeId), xp.awards().search, "search")', 1, true)
		check(searched ~= nil and award ~= nil and award > searched, "the search awards after it finishes")
		local mobs = codeOf(SERVER .. "MobLoot.luau")
		local farm = mobs:find("if outcome.farmFlag then", 1, true)
		local kill = mobs:find('xp.award(owner, "combat", xp.awards().kill, "kill")', 1, true)
		check(farm ~= nil and kill ~= nil and kill > farm, "a credited kill awards Combat")
		local between = mobs:sub(farm :: number, kill :: number)
		check(between:find("else", 1, true) ~= nil, "never for a farm-flagged kill")
		for _, src in { containers, mobs } do
			check(src:find("(script.Parent :: any).SkillXp", 1, true) ~= nil, "looked up by name")
			check(src:find("pcall(function()", 1, true) ~= nil, "a harness without it still runs")
		end
		-- the client never sends XP: no remote carries it
		local net = fs.readFile(SHARED .. "Net.luau")
		check(not net:lower():find("skillxp", 1, true), "no SkillXp remote")
	end)
end
