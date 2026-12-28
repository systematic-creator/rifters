-- Tests: OT-140 capture objective
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local ManifestSchema = _ExtractTestCtx.ManifestSchema
	local MapList = _ExtractTestCtx.MapList
	local Markers = _ExtractTestCtx.Markers
	local SHARED = _ExtractTestCtx.SHARED
	local buildMapWithManifest = _ExtractTestCtx.buildMapWithManifest
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local ot137Deps = _ExtractTestCtx.ot137Deps
	local ot137Rules = _ExtractTestCtx.ot137Rules
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	-- the swap prices per pool and tier (as in 52-ot-139-eliminate-objective.spec.luau)
	local OT139_PRICES = {
		horror = { daily = { coins = 56, cp = 23 }, weekly = { coins = 285, cp = 0 } },
		western = { daily = { coins = 82, cp = 42 }, weekly = { coins = 495, cp = 0 } },
	}

	-- the horror and western contract pools (as in 52-ot-139-eliminate-objective.spec.luau)
	local function ot139Pools(): { any }
		return {
			loadModule(SHARED .. "Quests/contracts/horror.luau"),
			loadModule(SHARED .. "Quests/contracts/western.luau"),
		}
	end

	-- OT-140: the capture objective (hold a zone, carry the quest item) and its contracts ---------
	do
		local function ot140Rules(): any
			return loadModule(SHARED .. "Quests/objectives/capture.luau")
		end

		-- Each map's capture markers: zones ({ attrs, node, at }) and items ({ node, at }). They are
		-- Attachments on the ground part; `at` is the world position (WorldPosition in Roblox).
		local function ot140Markers(root: any): ({ any }, { any })
			local zones, items = {}, {}
			for _, node in root:GetDescendants() do
				local isZone, isItem = node:HasTag(Markers.QuestTags.Zone), node:HasTag(Markers.QuestTags.Item)
				if isZone or isItem then
					local at = if node:IsA("Attachment")
						then node.Parent.CFrame:PointToWorldSpace(node.Position)
						else node.Position
					if isZone then
						table.insert(zones, { attrs = node:GetAttributes(), node = node, at = at })
					else
						table.insert(items, { node = node, at = at })
					end
				end
			end
			return zones, items
		end

		test("OT-140 contracts: 3 to 4 capture contracts a pool, valid, on real zones, at most the swap", function()
			local Q = ot137Rules()
			local C = ot140Rules()
			local list, errs = Q.loadPools(ot139Pools(), ot137Deps(), false)
			eq(#errs, 0, "no pool errors: " .. table.concat(errs, "; "))
			local zonesByMap, itemsByMap = {}, {}
			for _, m in MapList do
				local root = buildMapWithManifest(m.id)
				local zones, items = ot140Markers(root)
				zonesByMap[m.id] = {}
				for _, z in zones do
					zonesByMap[m.id][z.attrs.ZoneId] = true
				end
				itemsByMap[m.id] = #items
				root:Destroy()
			end
			local perPool = { horror = 0, western = 0 }
			for _, c in list do
				if c.kind == "capture" then
					perPool[c.faction] += 1
					local ok, problems = C.validTarget(c)
					check(ok, c.id .. ": " .. table.concat(problems, "; "))
					local price = OT139_PRICES[c.faction][c.tier]
					check((c.reward.coins or 0) <= price.coins, `{c.id}: coins {c.reward.coins} <= {price.coins}`)
					check((c.reward.cp or 0) <= price.cp, `{c.id}: CP {c.reward.cp or 0} <= {price.cp}`)
					eq(c.reward.items, nil, c.id .. ": no item rewards")
					local maps = 0
					for _, m in MapList do
						if Q.mapCounts(c, m.id, MapList) then
							maps += 1
							if c.variant == "carry_item" then
								-- OT-334: the joined slasher_town keeps one quest item marker per region.
								if m.id == "slasher_town" then
									eq(itemsByMap[m.id], 2, `{c.id}: {m.id} has its quest item marker in each region`)
								else
									eq(itemsByMap[m.id], 1, `{c.id}: {m.id} has its quest item marker`)
								end
							elseif c.target.zone then
								check(zonesByMap[m.id][c.target.zone], `{c.id}: zone {c.target.zone} is on {m.id}`)
							else
								check(next(zonesByMap[m.id]) ~= nil, `{c.id}: {m.id} has a zone`)
							end
						end
					end
					check(maps >= 1, c.id .. ": counts on at least one map")
				end
			end
			for pool, n in perPool do
				check(n >= 3 and n <= 4, `{pool}: 3 to 4 capture contracts ({n})`)
			end
			-- broken targets are named
			local base = { id = "x", kind = "capture", variant = "hold_zone", tier = "daily", target = { count = 30 } }
			local function rejects(edit: (any) -> (), why: string)
				local c = table.clone(base)
				c.target = table.clone(base.target)
				edit(c)
				check(not (C.validTarget(c)), why)
			end
			check((C.validTarget(base)), "a plain hold is valid")
			rejects(function(c)
				c.target.count = 10
			end, "too short a hold")
			rejects(function(c)
				c.target.count = 46
			end, "too long a daily hold")
			rejects(function(c)
				c.target.zone = "Bad Zone"
			end, "a bad zone id")
			rejects(function(c)
				c.variant = "carry_item"
				c.target.count = 2
			end, "a daily carries one item")
			rejects(function(c)
				c.variant = "plant_flag"
			end, "unknown variant")
			rejects(function(c)
				c.target.family = "gremlin"
			end, "no mob family")
			local weekly = table.clone(base)
			weekly.tier = "weekly"
			weekly.target = { count = 50 }
			check((C.validTarget(weekly)), "a weekly may hold up to 50 seconds")
		end)

		test("OT-140 hold: counts inside and alive, pauses on leave and on death, one squad counts once", function()
			local C = ot140Rules()
			local zone = { id = "crossroads", x = 0, y = 1, z = 0, radius = 10 }
			local far = { id = "church_yard", x = 200, y = 1, z = 0, radius = 8 }
			local function holder(userId: number, squad: string, x: number, alive: boolean?): any
				return {
					userId = userId,
					squad = squad,
					alive = alive ~= false,
					x = x,
					y = 3,
					z = 0,
					wants = { crossroads = true },
					any = false,
				}
			end
			local state = C.newHold()
			local total = 0
			local function advance(holders: { any }, seconds: number): (number, number)
				local got, noise = 0, 0
				for _ = 1, math.floor(seconds / 0.2 + 0.5) do
					local reports, noisy = C.holdStep(state, { zone, far }, holders, 0.2)
					for _, r in reports do
						got += r.event.seconds
						eq(r.event.zone, "crossroads", "only the held zone")
					end
					noise += #noisy
				end
				total += got
				return got, noise
			end
			local got, noise = advance({ holder(1, "a", 5) }, 3)
			eq(got, 3, "three seconds inside")
			check(noise >= 3, "a held zone makes noise every second")
			got, noise = advance({ holder(1, "a", 30) }, 4)
			eq(got, 0, "leaving pauses")
			eq(noise, 0, "an empty zone is silent")
			got = advance({ holder(1, "a", 5, false) }, 4)
			eq(got, 0, "a dead holder does not count")
			got = advance({ holder(1, "a", 5) }, 2)
			eq(got, 2, "coming back resumes (never resets)")
			eq(total, 5, "five seconds in all")
			-- two members of one squad count once; another squad counts on its own
			local reports = {}
			for _ = 1, 5 do
				for _, r in
					(C.holdStep(state, { zone }, { holder(2, "b", 1), holder(3, "b", -2), holder(9, "c", 4) }, 0.2))
				do
					table.insert(reports, r)
				end
			end
			local bySquad = {}
			for _, r in reports do
				bySquad[r.userId] = (bySquad[r.userId] or 0) + r.event.seconds
			end
			eq(bySquad[2], 1, "squad b: one second, credited to its lowest user id")
			eq(bySquad[3], nil, "not twice for squad b")
			eq(bySquad[9], 1, "squad c counts too")
			-- a holder who does not want this zone does not count; any = true wants every zone
			local other = holder(4, "d", 0)
			other.wants = { church_yard = true }
			eq(#(C.holdStep(C.newHold(), { zone }, { other }, 1)), 0, "a contract for another zone")
			other.any = true
			eq(#(C.holdStep(C.newHold(), { zone }, { other }, 1)), 1, "a contract for any zone")
			-- height: a roof far above the zone is not inside it
			check(not C.inZone(zone, 0, 30, 0), "far above is outside")
			-- progress rules
			local named = { kind = "capture", variant = "hold_zone", target = { zone = "crossroads", count = 30 } }
			local anyZone = { kind = "capture", variant = "hold_zone", target = { count = 30 } }
			local ev = { kind = "zone_hold", zone = "crossroads", seconds = 2 }
			eq(C.progress(named, ev), 2, "seconds held")
			eq(C.progress(named, { kind = "zone_hold", zone = "church_yard", seconds = 2 }), 0, "another zone")
			eq(C.progress(anyZone, { kind = "zone_hold", zone = "church_yard", seconds = 1 }), 1, "any zone")
			eq(C.progress({ kind = "eliminate", variant = "hold_zone", target = {} }, ev), 0, "not a capture")
			eq(C.progress(named, { kind = "mob_kill", family = "gremlin" }), 0, "a kill is not a hold")
			-- zone markers
			check(C.zoneFrom({ ZoneId = "crossroads", Radius = 10 }, 0, 0, 0) ~= nil, "a valid marker")
			check(not (ManifestSchema.questMarkers({}, 2)), "two item markers are refused")
			check(
				not (ManifestSchema.questMarkers({ { ZoneId = "a", Radius = 8 }, { ZoneId = "a", Radius = 8 } }, 1)),
				"duplicate zone ids are refused"
			)
			eq((C.zoneFrom({ ZoneId = "crossroads", Radius = 20 }, 0, 0, 0)), nil, "radius too large")
			eq((C.zoneFrom({ Radius = 10 }, 0, 0, 0)), nil, "no id")
		end)

		test("OT-140 carry: the item drops on death, a squad mate picks it up, and only extraction counts", function()
			local C = ot140Rules()
			local carry = C.newCarry()
			eq(C.sync(carry, { [1] = 1 }), nil, "nothing to carry before it spawns")
			eq(C.extract(carry, 1, 1), nil, "nor to extract")
			C.spawned(carry)
			eq(carry.state, "ground", "spawned on the ground")
			eq(C.sync(carry, {}), nil, "nobody has it")
			eq(C.sync(carry, { [1] = 1, [2] = 0 }), 1, "player 1 picked it up")
			eq(carry.state, "carried", "carried")
			-- player 1 dies: their backpack is no longer counted, so it is back on the ground
			eq(C.sync(carry, { [2] = 0 }), nil, "it dropped")
			eq(carry.state, "ground", "on the ground where they fell")
			eq(C.extract(carry, 2, 0), nil, "extracting without it pays nothing")
			eq(C.sync(carry, { [2] = 1 }), 2, "a squad mate picked it up")
			local done = C.extract(carry, 2, 1)
			check(done ~= nil and done.kind == "item_extracted", "carried out: the event")
			eq(carry.state, "done", "done")
			eq(C.extract(carry, 2, 1), nil, "it counts once")
			eq(C.sync(carry, { [3] = 1 }), nil, "a done item is not carried again")
			local c = { kind = "capture", variant = "carry_item", target = { count = 1 } }
			eq(C.progress(c, done), 1, "the carry contract moves")
			eq(C.progress(c, { kind = "zone_hold", zone = "x", seconds = 5 }), 0, "a hold does not")
			eq(C.progress(c, { kind = "item_extracted", item = "gemstone" }), 0, "only the quest item")
			-- disconnect: lost like loot
			local gone = C.newCarry()
			C.spawned(gone)
			C.sync(gone, { [5] = 1 })
			C.lose(gone, 5)
			eq(gone.state, "lost", "the carrier left: lost")
			eq(C.extract(gone, 5, 1), nil, "a lost item never counts")
			-- the item never reaches the stash
			local carried = { quest_item = 1, gemstone = 2 }
			eq(C.stripCarried(carried), 1, "taken out")
			eq(carried.quest_item, nil, "not banked")
			eq(carried.gemstone, 2, "other loot stays")
			-- only extraction commits: a raid's progress is lost on death
			local Q = ot137Rules()
			local list = Q.loadPools(ot139Pools(), ot137Deps(), false)
			local contract
			for _, x in list do
				if x.id == "western_strongbox_run" then
					contract = x
				end
			end
			check(contract ~= nil, "the strongbox contract exists")
			eq(Q.progressFor(contract, done, { capture = C.progress }), 1, "QuestService counts it")
			eq(
				Q.progressFor(contract, { kind = "item_extracted" }, { capture = C.progress }),
				0,
				"a bare event does not"
			)
		end)

		test("OT-140 markers: 1 to 3 zones and one item on each map, on the ground and not in walls", function()
			local C = ot140Rules()
			local limits = ManifestSchema.QuestMarkers
			eq(limits.maxZones, C.MaxZones, "schema and rules agree: zones")
			eq(limits.maxItems, C.MaxItems, "schema and rules agree: items")
			eq(limits.minRadius, C.MinRadius, "schema and rules agree: min radius")
			eq(limits.maxRadius, C.MaxRadius, "schema and rules agree: max radius")
			check(Markers.QuestTags.Zone == "EX_QuestZone" and Markers.QuestTags.Item == "EX_QuestItem", "marker tags")
			local function inside(part: any, v: any): boolean
				local rel = part.CFrame:PointToObjectSpace(v)
				local h = part.Size / 2
				return math.abs(rel.X) <= h.X and math.abs(rel.Y) <= h.Y and math.abs(rel.Z) <= h.Z
			end
			for _, m in MapList do
				local root = buildMapWithManifest(m.id)
				local zones, items = ot140Markers(root)
				-- OT-334: the limits are per region; the joined slasher_town has two regions,
				-- each keeping its own zones (at most 3) and its one quest item marker.
				local groups: { { string } } = { root }
				local forest = root:FindFirstChild("Regions") and root.Regions:FindFirstChild("forest_cabin")
				if m.id == "slasher_town" and forest then
					groups = { root.World, forest }
				end
				for _, group in groups :: { any } do
					local gz, gi = ot140Markers(group)
					if group == root then
						gz, gi = zones, items
					end
					check(#gz >= 1 and #gz <= 3, `{m.id}: 1 to 3 quest zones`)
					eq(#gi, 1, m.id .. ": one quest item marker")
					local attrs = {}
					for _, z in gz do
						table.insert(attrs, z.attrs)
					end
					local ok, problems = ManifestSchema.questMarkers(attrs, #gi)
					check(ok, m.id .. ": " .. table.concat(problems, "; "))
				end
				local solids = {}
				for _, p in root:GetDescendants() do
					if p:IsA("BasePart") and p.CanCollide and p.Transparency < 1 and #p:GetTags() == 0 then
						table.insert(solids, p)
					end
				end
				local spots = {}
				for _, z in zones do
					table.insert(spots, { name = "zone " .. z.attrs.ZoneId, node = z.node, at = z.at })
				end
				for _, item in items do
					table.insert(spots, { name = "item", node = item.node, at = item.at })
				end
				for _, spot in spots do
					local at = spot.at
					-- an Attachment on the ground part: invisible, and no part for the map budgets
					check(
						spot.node:IsA("Attachment") and spot.node.Parent.Name == "Ground",
						`{m.id} {spot.name}: ground attachment`
					)
					-- a player standing on it is not inside a wall (clip_scan's standing check)
					for _, dy in { 1.5, 3, 4.5 } do
						local v = roblox.Vector3.new(at.X, at.Y + dy, at.Z)
						for _, s in solids do
							check(not inside(s, v), `{m.id} {spot.name}: inside {s:GetFullName()}`)
						end
					end
					-- and there is a floor within 3 studs under it
					local floor = false
					for _, s in solids do
						for dy = 0, 3, 0.25 do
							if inside(s, roblox.Vector3.new(at.X, at.Y - dy, at.Z)) then
								floor = true
								break
							end
						end
						if floor then
							break
						end
					end
					check(floor, `{m.id} {spot.name}: on the ground`)
				end
				root:Destroy()
			end
		end)

		test("OT-140 item and server: a bound 2-weight item, server-only markers, stripped before banking", function()
			local item = ItemDb.get("quest_item")
			check(item ~= nil, "quest_item exists")
			check(item.weight <= 2 and item.stack == 1, "weighs 2 at most, one per slot")
			check(item.bound == true and item.exclusiveTo == "quest", "bound and never in loot or shops")
			eq(item.category, "quest", "its own category")
			local src = fs.readFile(GAME .. "/shared/src/server/QuestObjectives/Capture.luau")
			check(string.find(src, "Remotes", 1, true) == nil, "no remote: nothing about markers goes to clients")
			check(string.find(src, 'FindFirstChildOfClass("PlayerGui")', 1, true) ~= nil, "the beacon is per holder")
			check(string.find(src, "LootSpawner.createPickup(", 1, true) ~= nil, "the item is a real pickup")
			check(string.find(src, "Noise.emit(", 1, true) ~= nil, "a held zone is noisy")
			local extractAt = string.find(src, "function Capture.onExtract", 1, true)
			local stripAt = string.find(src, "Rules.stripCarried(carried)", 1, true)
			local reportAt = string.find(src, "QuestService.report(player, event)", 1, true)
			check(extractAt and stripAt and reportAt and stripAt > extractAt, "extraction strips the item")
			local C = ot140Rules()
			eq(C.ItemId, item.id, "the rules name the item")
			eq(C.NoiseRadius, 35, "as loud as an extract")
		end)
	end
end
