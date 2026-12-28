--!strict

return function(ctx: any)
	local src = ctx.GAME .. "/shared/src/"

	-- String literals only: comments and internal identifiers may still use the old name.
	local function literals(source: string): { string }
		local out = {}
		local i = 1
		local n = #source
		while i <= n do
			local c = string.sub(source, i, i)
			local isComment = string.sub(source, i, i + 1) == "--"
			local start = if isComment then i + 2 else i
			local _, longEnd, equals = string.find(source, "^%[(=*)%[", start)
			if longEnd then
				local close = "]" .. (equals :: string) .. "]"
				local a, b = string.find(source, close, longEnd + 1, true)
				local stop = if a then a - 1 else n
				if not isComment then
					table.insert(out, string.sub(source, longEnd + 1, stop))
				end
				i = if b then b + 1 else n + 1
			elseif isComment then
				local newline = string.find(source, "\n", i, true)
				i = if newline then newline + 1 else n + 1
			elseif c == '"' or c == "'" or c == "`" then
				local j = i + 1
				while j <= n do
					local d = string.sub(source, j, j)
					if d == "\\" then
						j += 2
					elseif d == c then
						break
					else
						j += 1
					end
				end
				table.insert(out, string.sub(source, i + 1, j - 1))
				i = j + 1
			else
				i += 1
			end
		end
		return out
	end

	local function oldWording(text: string): boolean
		local padded = " " .. text .. " "
		return string.find(padded, "%f[%w]CPs?%f[^%w]") ~= nil
			or string.find(string.lower(text), "contribution point", 1, true) ~= nil
	end

	ctx.test("Faction currency text no longer shows the old player-facing name", function()
		local files = {
			"client/ContractBoard.luau",
			"client/FactionPanel.luau",
			"client/HubHud.luau",
			"client/LoadingScreen.luau",
			"server/HubServer.luau",
			"server/KillerLoot.luau",
			"server/QuestService.luau",
			"shared/Faction.luau",
			"shared/GridLayout.luau",
			"shared/Strings.luau",
		}
		for _, rel in files do
			for _, text in literals(ctx.fs.readFile(src .. rel)) do
				ctx.check(not oldWording(text), rel .. " has old faction currency wording: " .. text)
			end
		end
	end)

	ctx.test("Faction and quest data use current faction currency wording", function()
		local function walk(value: any, path: string, seen: { [any]: boolean })
			if type(value) == "string" then
				ctx.check(not oldWording(value), path .. " has old faction currency wording: " .. value)
			elseif type(value) == "table" and not seen[value] then
				seen[value] = true
				for key, child in value do
					walk(child, path .. "." .. tostring(key), seen)
				end
			end
		end
		for _, factionId in { "cartoon", "cyberpunk", "fantasy", "horror", "postapoc", "scifi", "western" } do
			local faction = ctx.loadModule(ctx.SHARED .. "Factions/" .. factionId .. ".luau")
			walk(faction, factionId, {})
		end
		for _, name in ctx.fs.readDir(src .. "shared/Quests/contracts") do
			if string.sub(name, -5) == ".luau" then
				walk(ctx.loadModule(ctx.SHARED .. "Quests/contracts/" .. name), "contracts/" .. name, {})
			end
		end
	end)

	ctx.test("Faction balances, rewards, prices and errors say FP or faction points", function()
		local expected: { [string]: { string } } = {
			["client/ContractBoard.luau"] = { "{card.cp} FP" },
			["client/FactionPanel.luau"] = {
				"{rewards.cp} FP",
				"{f.cp} FP",
				"{o.cpPrice} FP",
				"{cp} FP",
				"lifetime FP",
			},
			["server/HubServer.luau"] = { "+{cp} FP with {faction.name}" },
			["server/KillerLoot.luau"] = { "+{share.cp} FP on extract." },
		}
		for rel, tokens in expected do
			local source = ctx.fs.readFile(src .. rel)
			for _, token in tokens do
				ctx.check(string.find(source, token, 1, true) ~= nil, rel .. " is missing: " .. token)
			end
		end

		local grids = ctx.loadModule(ctx.SHARED .. "GridLayout.luau")
		ctx.eq(grids.offerState({ cpPrice = 350 }, 347).reason, "Need 3 more FP", "FP shortfall")
		ctx.eq(grids.offerState({ price = 350 }, 347).reason, "Need 3 more Credits", "Credits shortfall")

		local Faction = ctx.loadModule(ctx.SHARED .. "Faction.luau")
		local Stash = ctx.Stash
		local Config = ctx.Config
		local profile = Stash.defaultProfile(Config)
		local horror = ctx.loadModule(ctx.SHARED .. "Factions/horror.luau")
		local standing = Faction.standing(profile, "horror")
		Faction.addCp(standing, 5000)
		standing.cp = 0
		local ok, err = Faction.buy(profile, horror, "horror_ritual_dagger", 1, ctx.ItemDb, Config.StashItemCap, Stash)
		ctx.check(not ok, "purchase without FP fails")
		ctx.eq(err, "Not enough faction points.", "insufficient FP message")
		ctx.eq(profile.factions.horror.cp, 0, "internal cp field kept")
		ctx.eq(profile.factions.horror.cpTotal, 5000, "internal cpTotal field kept")
	end)
end
