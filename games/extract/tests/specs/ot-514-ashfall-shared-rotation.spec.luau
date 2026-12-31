-- Tests: OT-514 the Ashfall Union's one shared quest rotation (spec 07 section 6, D347, D120,
-- D132, D136). Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local Config = ctx.Config
	local ItemDb = ctx.ItemDb
	local MapList = ctx.MapList
	local Stash = ctx.Stash
	local SHARED = ctx.SHARED
	local Faction = ctx.loadModule(SHARED .. "Faction.luau")
	local western = ctx.loadModule(SHARED .. "Factions/western.luau")
	local postapoc = ctx.loadModule(SHARED .. "Factions/postapoc.luau")
	local others: { any } = {}
	for _, id in { "horror", "fantasy", "cartoon", "scifi", "cyberpunk" } do
		table.insert(others, ctx.loadModule(SHARED .. "Factions/" .. id .. ".luau"))
	end

	local DAY = Faction.DaySeconds
	local T0 = 20000 * DAY + 3600

	local function offered(rotation: string, period: number): ({ any }, { any })
		return Faction.rotationPick(western, rotation, period, ItemDb, MapList),
			Faction.rotationPick(postapoc, rotation, period, ItemDb, MapList)
	end

	test("OT-514 the Ashfall Union offers 3 daily and 2 weekly quests in all", function()
		for d = 0, 40 do
			local w, p = offered("daily", 20000 + d)
			eq(#w + #p, 3, `day {d}: 3 daily quests across both records`)
		end
		for wk = 0, 12 do
			local w, p = offered("weekly", 2850 + wk)
			eq(#w + #p, 2, `week {wk}: 2 weekly quests across both records`)
		end
		local now = T0 + 5 * DAY
		local current = 0
		for _, f in { western, postapoc } do
			for _, a in Faction.activeQuests(f, now, ItemDb, MapList) do
				if a.current then
					current += 1
				end
			end
		end
		eq(current, 5, "5 current quests on the Union's board, not 10")
	end)

	test("OT-514 the shared rotation draws from both records, deterministically", function()
		local fromWestern, fromPostapoc = 0, 0
		for d = 0, 60 do
			local w, p = offered("daily", 20000 + d)
			fromWestern += #w
			fromPostapoc += #p
			for _, q in w do
				check(table.find(western.quests, q) ~= nil, "western quests stay on the western record")
			end
			for _, q in p do
				check(table.find(postapoc.quests, q) ~= nil, "postapoc quests stay on the postapoc record")
			end
			local again = Faction.rotationPick(western, "daily", 20000 + d, ItemDb, MapList)
			eq(#again, #w, "same pick for the same day")
			for i, q in w do
				eq(again[i].id, q.id, "same order for the same day")
			end
		end
		check(fromWestern > 0, "some days offer western quests")
		check(fromPostapoc > 0, "some days offer postapoc quests")
		local w2, p2 = 0, 0
		for wk = 0, 30 do
			local w, p = offered("weekly", 2850 + wk)
			w2 += #w
			p2 += #p
		end
		check(w2 > 0 and p2 > 0, "weekly quests come from both records too")
		-- one pick: both records see the same shared draw
		local shared = Faction.ashfallPick(western, "daily", 20010, ItemDb, MapList)
		local viaPostapoc = Faction.ashfallPick(postapoc, "daily", 20010, ItemDb, MapList)
		eq(#shared, 3, "the shared pick has 3 dailies")
		for i, entry in shared do
			eq(viaPostapoc[i].quest.id, entry.quest.id, "either record computes the same shared pick")
			eq(viaPostapoc[i].source, entry.source, "and the same source record")
		end
	end)

	-- A current-period quest from a record's own pre-OT-514 rotation that the shared pick
	-- does not offer, and the time it is current.
	local function carriedCandidate(): (any, any, number)
		for d = 0, 60 do
			local now = T0 + d * DAY
			local period = Faction.period("daily", now)
			for _, f in { western, postapoc } do
				local sharedIds: { [string]: boolean } = {}
				for _, q in Faction.rotationPick(f, "daily", period, ItemDb, MapList) do
					sharedIds[q.id] = true
				end
				for _, q in Faction.legacyPick(f, "daily", period, ItemDb, MapList) do
					if not sharedIds[q.id] and q.kind == "extract_items" then
						return f, q, now
					end
				end
			end
		end
		error("no carried candidate in 60 days")
	end

	test("OT-514 quests in progress from before the shared rotation are kept", function()
		local f, q, now = carriedCandidate()
		local key = Faction.questKey(q, Faction.period("daily", now))
		local p = Stash.defaultProfile(Config)
		local s = Faction.standing(p, f.id)
		s.quests[key] = { progress = 1, claimed = false }
		-- it keeps taking progress this period
		local carried = Faction.carriedQuests(p, f, now, ItemDb, MapList)
		eq(#carried, 1, "one carried quest")
		eq(carried[1].key, key, "the saved key")
		Faction.recordRaid(
			p,
			{ f },
			{ mapId = "slasher_town", result = "extracted", carried = { [q.items[1]] = q.count } },
			now,
			ItemDb,
			MapList
		)
		eq(s.quests[key].progress, q.count, "progress continues to the count")
		-- the board shows it, not as expiring
		local shown
		for _, v in Faction.view(p, f, now, ItemDb, MapList).quests do
			if v.key == key then
				shown = v
			end
		end
		check(shown ~= nil, "the board lists the carried quest")
		eq(shown.expiring, false, "in its own period it is not expiring")
		-- prune keeps it, and it can be claimed once
		Faction.prune(p, { f }, now, ItemDb, MapList)
		check(s.quests[key] ~= nil, "prune keeps it")
		local ok, err = Faction.claim(p, f, key, now, ItemDb, MapList, Config.StashItemCap)
		check(ok, err or "claimed")
		check(not (Faction.claim(p, f, key, now, ItemDb, MapList, Config.StashItemCap)), "never twice")
		-- without a saved entry an old-rotation quest cannot be started or claimed
		local fresh = Stash.defaultProfile(Config)
		eq(#Faction.carriedQuests(fresh, f, now, ItemDb, MapList), 0, "nothing carried without progress")
		check(not (Faction.claim(fresh, f, key, now, ItemDb, MapList, Config.StashItemCap)), "no claim")
		-- after its claim window it is gone
		local late = Stash.defaultProfile(Config)
		Faction.standing(late, f.id).quests[key] = { progress = q.count, claimed = false }
		local later = now + 9 * DAY
		eq(#Faction.carriedQuests(late, f, later, ItemDb, MapList), 0, "no longer carried")
		check(not (Faction.claim(late, f, key, later, ItemDb, MapList, Config.StashItemCap)), "expired")
		Faction.prune(late, { f }, later, ItemDb, MapList)
		eq(Faction.standing(late, f.id).quests[key], nil, "pruned")
	end)

	test("OT-514 a contracts swap takes slots once from the shared rotation", function()
		local Quests = ctx.loadModule(SHARED .. "Quests/init.luau")
		local take = Config.Quests.Offers
		local function swapped(f: any): any
			local copy = table.clone(f)
			copy.rotation = Quests.swappedRotation(f, Config)
			return copy
		end
		local w, p = swapped(western), swapped(postapoc)
		for _, rotation in { "daily", "weekly" } do
			local want = math.max(0, Faction.AshfallRotation[rotation] - take[rotation])
			eq(Faction.ashfallCount(w, rotation), want, rotation .. ": the swap is taken once for the Union")
			eq(Faction.ashfallCount(western, rotation), Faction.AshfallRotation[rotation], "unswapped: 3 + 2")
			for n = 0, 20 do
				local period = (if rotation == "daily" then 20000 else 2850) + n
				local a = Faction.rotationPick(w, rotation, period, ItemDb, MapList)
				local b = Faction.rotationPick(p, rotation, period, ItemDb, MapList)
				eq(#a + #b, want, `{rotation} {n}: the swapped shared rotation`)
				-- both records compute the same swapped pick, and it is part of the normal one
				local viaW = Faction.ashfallPick(w, rotation, period, ItemDb, MapList)
				local viaP = Faction.ashfallPick(p, rotation, period, ItemDb, MapList)
				local full = Faction.ashfallPick(western, rotation, period, ItemDb, MapList)
				eq(#viaW, #viaP, "same size from either record")
				for i, entry in viaW do
					eq(viaP[i].quest.id, entry.quest.id, "same swapped pick from either record")
					eq(full[i].quest.id, entry.quest.id, "the swap removes slots, it does not reshuffle")
				end
			end
		end
		-- other factions swap from their own rotation, as before
		for _, f in others do
			local copy = swapped(f)
			for _, rotation in { "daily", "weekly" } do
				local a = Faction.rotationPick(copy, rotation, 20005, ItemDb, MapList)
				local b = Faction.legacyPick(copy, rotation, 20005, ItemDb, MapList)
				eq(#a, #b, f.id .. ": its own swapped rotation")
			end
		end
	end)

	test("OT-514 other factions keep their own rotation", function()
		for _, f in others do
			for d = 0, 20 do
				local period = 20000 + d
				local pick = Faction.rotationPick(f, "daily", period, ItemDb, MapList)
				local legacy = Faction.legacyPick(f, "daily", period, ItemDb, MapList)
				eq(#pick, #legacy, f.id .. ": same count as before")
				for i, q in pick do
					eq(q.id, legacy[i].id, f.id .. ": the same quests as before")
				end
			end
			local p = Stash.defaultProfile(Config)
			Faction.standing(p, f.id).quests["anything@d20000"] = { progress = 1, claimed = false }
			eq(#Faction.carriedQuests(p, f, T0, ItemDb, MapList), 0, f.id .. ": nothing is carried")
			check(Faction.ashfallPick ~= nil and Faction.AshfallRotation.daily == 3, "the Union rotation is 3 daily")
		end
	end)
end
