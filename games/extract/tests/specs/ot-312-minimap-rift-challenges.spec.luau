-- Tests: OT-312 (D172 / D173), Rift Challenges on the minimap and full map: which
-- states show, the shape (and glyph and label) per rarity, the colour-blind
-- palette, malformed attributes, the pointer cap priority, and that the
-- existing MapView results are unchanged.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-312 minimap rift challenges")

	local M = loadModule(SHARED .. "MapView.luau")
	local R = loadModule(SHARED .. "RiftChallenges.luau")
	local ItemDb = loadModule(SHARED .. "ItemDb.luau")
	local CLIENT = GAME .. "/shared/src/client/"

	local function noComments(src: string): string
		return (src:gsub("%-%-[^\n]*", ""))
	end
	local function near(a: number, b: number, msg: string)
		check(math.abs(a - b) < 1e-6, msg .. ` ({a} vs {b})`)
	end

	test("ot-312: only waiting and running challenges show", function()
		check(M.challengeShows("waiting"), "waiting shows")
		check(M.challengeShows("running"), "running shows")
		for _, state in { "won", "lost", "faded", "sealed", "open", "", "WAITING" } do
			check(not M.challengeShows(state), `state {state} shows nothing`)
		end
		check(not M.challengeShows(nil), "a missing state shows nothing")
		check(not M.challengeShows(42), "a malformed state shows nothing")
		check(not M.challengeShows(true), "a boolean state shows nothing")
		check(M.challengeMarker("waiting", "rare", nil) ~= nil, "waiting gives a marker")
		check(M.challengeMarker("running", "rare", nil) ~= nil, "running gives a marker")
		eq(M.challengeMarker("won", "rare", nil), nil, "won gives no marker")
		eq(M.challengeMarker("lost", "rare", nil), nil, "lost gives no marker")
		eq(M.challengeMarker("faded", "rare", nil), nil, "faded gives no marker")
		eq(M.challengeMarker(nil, "rare", nil), nil, "no state gives no marker")
		eq(M.challengeMarker("mystery", "rare", nil), nil, "an unknown state gives no marker")
		check(M.challengeActive("running"), "running is active")
		check(not M.challengeActive("waiting"), "waiting is not active")
		check(not M.challengeActive("won"), "won is not active")
		check(not M.challengeActive(nil), "no state is not active")
		local waiting = M.challengeMarker("waiting", "epic", nil)
		check(waiting ~= nil and not waiting.active, "a waiting marker is not flagged active")
		local running = M.challengeMarker("running", "epic", nil)
		check(running ~= nil and running.active, "a running marker is flagged active (more than colour)")
	end)

	test("ot-312: every rarity is told apart by shape, glyph and label as well as colour", function()
		local shapes, glyphs, labels = {}, {}, {}
		for _, id in R.Rarities do
			eq(M.challengeRarity(id), id, id .. ": the rarity keeps itself")
			eq(M.challengeShape(id), R.Look[id].shape, id .. ": the shape matches RiftChallenges.Look")
			eq(M.challengeShape(id), M.ChallengeShapes[id], id .. ": the shape table agrees")
			eq(M.challengeLabel(id), R.Look[id].label, id .. ": the label matches RiftChallenges.Look")
			eq(M.challengeGlyph(id), M.ChallengeGlyphs[id], id .. ": the glyph table agrees")
			check(type(M.challengeGlyph(id)) == "string" and M.challengeGlyph(id) ~= "", id .. ": a glyph")
			check(not glyphs[M.challengeGlyph(id)], id .. ": a distinct glyph per rarity")
			glyphs[M.challengeGlyph(id)] = true
			check(not labels[M.challengeLabel(id)], id .. ": a distinct label per rarity")
			labels[M.challengeLabel(id)] = true
			shapes[M.challengeShape(id)] = true
			local marker = M.challengeMarker("waiting", id, nil)
			check(marker ~= nil, id .. ": a marker")
			eq(marker.rarity, id, id .. ": marker rarity")
			eq(marker.shape, R.Look[id].shape, id .. ": marker shape")
			eq(marker.glyph, M.challengeGlyph(id), id .. ": marker glyph")
			eq(marker.label, R.Look[id].label, id .. ": marker label")
		end
		check(
			shapes.crack and shapes.diamond and shapes.star and shapes.crown,
			"crack, diamond, star and crown all appear"
		)
		eq(M.challengeShape("common"), "crack", "common: crack")
		eq(M.challengeShape("uncommon"), "crack", "uncommon: crack")
		eq(M.challengeShape("rare"), "diamond", "rare: diamond")
		eq(M.challengeShape("epic"), "star", "epic: star")
		eq(M.challengeShape("legendary"), "crown", "legendary: crown")
		check(
			M.challengeGlyph("common") ~= M.challengeGlyph("uncommon"),
			"the two crack rarities still read apart by glyph"
		)
		-- colours match the ItemDb palettes, normal and colour-blind
		for _, id in R.Rarities do
			local normal = M.challengeColor(id, false)
			local want = ItemDb.Rarities[id].color
			eq(normal[1], want[1], id .. ": normal colour r")
			eq(normal[2], want[2], id .. ": normal colour g")
			eq(normal[3], want[3], id .. ": normal colour b")
			local blind = M.challengeColor(id, true)
			local wantBlind = ItemDb.RaritiesColorblind[id].color
			eq(blind[1], wantBlind[1], id .. ": colour-blind colour r")
			eq(blind[2], wantBlind[2], id .. ": colour-blind colour g")
			eq(blind[3], wantBlind[3], id .. ": colour-blind colour b")
		end
		check(M.challengeColor("uncommon", true)[1] ~= M.challengeColor("uncommon", false)[1], "the palettes differ")
		-- a returned colour is a copy: mutating it must not poison the palette
		local copy = M.challengeColor("rare", false)
		copy[1] = -1
		eq(M.challengeColor("rare", false)[1], ItemDb.Rarities.rare.color[1], "colours are copies")
	end)

	test("ot-312: malformed attributes fall back to the common look or hide, never an error", function()
		for _, raw in { nil, 42, true, "mythic", "", "Common", {} } do
			eq(M.challengeRarity(raw), "common", "a malformed rarity falls back to common")
			eq(M.challengeShape(raw), "crack", "a malformed rarity gets the common crack")
			eq(M.challengeGlyph(raw), M.challengeGlyph("common"), "a malformed rarity gets the common glyph")
			eq(M.challengeLabel(raw), "Common Rift", "a malformed rarity gets the common label")
			local c = M.challengeColor(raw, false)
			eq(c[1], ItemDb.Rarities.common.color[1], "a malformed rarity gets the common colour")
		end
		local fallback = M.challengeMarker("waiting", "mythic", nil)
		check(fallback ~= nil, "a waiting challenge with a bad rarity still shows")
		eq(fallback.rarity, "common", "with the common rarity")
		eq(fallback.shape, "crack", "with the common shape")
		eq(fallback.label, "Common Rift", "with the common label")
		local noLabel = M.challengeMarker("waiting", "rare", nil)
		eq(noLabel.label, "Rare Rift", "a missing label falls back to the rarity label")
		local badLabel = M.challengeMarker("waiting", "rare", 42)
		eq(badLabel.label, "Rare Rift", "a malformed label falls back to the rarity label")
		local emptyLabel = M.challengeMarker("waiting", "rare", "")
		eq(emptyLabel.label, "Rare Rift", "an empty label falls back to the rarity label")
		local named = M.challengeMarker("waiting", "rare", "Rare Rift")
		eq(named.label, "Rare Rift", "a good label is kept")
		eq(M.challengeMarker("waiting", nil, nil).rarity, "common", "no rarity at all: common")
		-- a malformed state still hides the marker, whatever the rarity
		eq(M.challengeMarker(42, "legendary", nil), nil, "a malformed state hides the marker")
		eq(M.challengeMarker({}, "legendary", nil), nil, "a table state hides the marker")
	end)

	test("ot-312: challenge markers count toward the cap and evac and rift keep priority", function()
		eq(M.pointerPriority("challenge"), 2, "challenges are the low priority")
		eq(M.pointerPriority("evac"), 1, "evac keeps priority")
		eq(M.pointerPriority("rift"), 1, "rift points keep priority")
		eq(M.pointerPriority("quest"), 1, "quest markers keep priority")
		local function kinds(list: { any }): string
			local out = {}
			for _, item in list do
				table.insert(out, item.kind)
			end
			return table.concat(out, ",")
		end
		-- under the cap nothing drops and the order is untouched
		local few = {
			{ kind = "evac", name = "Evac A" },
			{ kind = "challenge", name = "Rare Rift" },
			{ kind = "rift", name = "Rift A" },
		}
		eq(kinds(M.capPointers(few, 8)), "evac,rift,challenge", "under the cap: evac and rift first, order kept")
		eq(#M.capPointers(few, 8), 3, "under the cap: all three draw")
		-- over the cap: challenges fill only the seats evac, rift and quest leave
		local many: { any } = {}
		for i = 1, 6 do
			table.insert(many, { kind = "evac", name = "Evac " .. i })
		end
		table.insert(many, { kind = "rift", name = "Rift A" })
		table.insert(many, { kind = "quest", name = "Quest A" })
		for i = 1, 5 do
			table.insert(many, { kind = "challenge", name = "Rift " .. i })
		end
		local capped = M.capPointers(many, M.MaxPointers)
		eq(#capped, M.MaxPointers, "the cap is the existing MaxPointers")
		eq(kinds(capped), "evac,evac,evac,evac,evac,evac,rift,quest", "evac, rift and quest fill the cap first")
		local room = M.capPointers(many, M.MaxPointers + 2)
		eq(#room, M.MaxPointers + 2, "a bigger cap lets challenges in")
		eq(room[#room].kind, "challenge", "challenges come last")
		eq(room[#room].name, "Rift 2", "challenges keep their order among themselves")
		-- the default cap is MaxPointers, and edge caps are safe
		eq(#M.capPointers(many), M.MaxPointers, "no cap given: MaxPointers")
		eq(#M.capPointers(many, 0), 0, "a zero cap draws nothing")
		eq(#M.capPointers({}, 8), 0, "no pointers: none")
		eq(#M.capPointers(many, 0 / 0), M.MaxPointers, "a NaN cap falls back to MaxPointers")
		eq(M.capPointers(many, 3)[1].name, "Evac 1", "the first evac stays first")
		-- the input list is not reordered in place
		eq(many[2].kind, "evac", "the caller's list keeps its order")
		eq(few[2].kind, "challenge", "the small list keeps its order too")
	end)

	test("ot-312: existing MapView results are unchanged", function()
		-- the OT-298 numbers, re-checked here so adding helpers cannot drift them
		eq(M.MinimapSize, 148, "minimap size unchanged")
		eq(M.MinimapMinSize, 112, "minimap minimum unchanged")
		eq(M.MinimapRadius, 90, "minimap radius unchanged")
		eq(M.MaxPointers, 8, "the pointer cap is still 8")
		eq(M.MaxPings, 12, "the ping cap unchanged")
		eq(M.MaxShapes, 90, "the layout cap unchanged")
		local c = M.project(10, 20, 10, 20, 90, 140)
		near(c.px, 70, "projection centre x unchanged")
		near(c.py, 70, "projection centre y unchanged")
		check(c.inside, "the centre is still inside")
		local far = M.project(0, 0, 900, 0, 90, 140)
		check(not far.inside, "a far point is still outside")
		near(far.px, 140, "and still clamps to the rim")
		near(M.heading(0, -1), 0, "heading north unchanged")
		near(M.heading(1, 0), 90, "heading east unchanged")
		eq(M.pingRadius(0), M.PingBase, "the Wits base radius unchanged")
		eq(M.pingRadius(1000), math.min(M.PingCap, M.PingBase + 10 * M.PingPerWits), "the Wits cap unchanged")
		check(M.shouldPing("chase", M.PingBase + 1, M.PingBase), "chase pings still reach further")
		check(not M.shouldPing("defeated", 1, M.PingBase), "defeated enemies still never ping")
		local b = { minX = -220, minZ = -220, maxX = 1100, maxZ = 220 }
		local f = M.fit(b, 800, 400, 20)
		near(f.scale, 760 / 1320, "the full map fit unchanged")
		local regions = M.regions({
			{ id = "sundered_realm", origin = { 0, 0, 0 }, size = { 440, 440 } },
		}, nil)
		eq(regions[1].label, "Sundered Realm", "region labels unchanged")
		check(not regions[1].locked, "no unlock state still means open")
		eq(M.lockedFromRifts({}), nil, "lockedFromRifts still returns nil for no rifts")
		local rect = M.minimapRect({ x = 0, y = 0, w = 1280, h = 720 }, 1, 126, 8, nil)
		eq(rect.x, 8, "minimap placement x unchanged")
		eq(rect.y, 134, "minimap placement y unchanged")
		eq(rect.w, M.MinimapSize, "minimap placement size unchanged")
		local markers = M.questMarkers({ { id = "shown" }, { id = "hidden" } }, {
			shown = { id = "shown", title = "Hold the tower", showMarker = true, target = { zone = "tower" } },
			hidden = { id = "hidden", title = "Hold the barn", target = { zone = "barn" } },
		}, { tower = { x = 5, z = 6 }, barn = { x = 1, z = 1 } })
		eq(#markers, 1, "quest markers still show only for opted-in contracts")
		eq(markers[1].id, "shown", "the opted-in quest is still the one shown")
	end)

	test("ot-312: the client draws challenges on both maps, display only", function()
		local client = noComments(fs.readFile(CLIENT .. "MapClient.luau"))
		check(client:find("EX_RiftChallenge", 1, true) ~= nil, "the client reads tagged Rift Challenges")
		check(client:find("MapView.challengeMarker", 1, true) ~= nil, "marker visibility comes from MapView")
		check(client:find('"RiftState"', 1, true) ~= nil, "the replicated RiftState decides")
		check(client:find('"RiftRarity"', 1, true) ~= nil, "the replicated RiftRarity colours the marker")
		check(client:find('"RiftLabel"', 1, true) ~= nil, "the replicated RiftLabel names the marker")
		check(client:find("RiftChallenges.Look", 1, true) ~= nil, "the shape comes from RiftChallenges.Look")
		check(client:find("RaritiesColorblind", 1, true) ~= nil, "the colour-blind palette is used when set")
		check(client:find("colorblindMarkers", 1, true) ~= nil, "from the colour-blind markers setting")
		check(client:find("MapView.capPointers", 1, true) ~= nil, "challenges count toward the pointer cap")
		check(client:find("MapView.MaxPointers", 1, true) ~= nil, "against the existing MaxPointers cap")
		check(client:find("Active", 1, true) ~= nil, "a running challenge is marked Active in words")
		check(client:find("UIStroke", 1, true) ~= nil, "a running challenge also gets a ring on the full map")
		check(client:find('kind = "challenge"', 1, true) ~= nil, "challenges are their own pointer kind")
		check(client:find('kind = "evac"', 1, true) ~= nil, "evac markers are still drawn")
		check(client:find("FireServer", 1, true) == nil, "the map sends nothing to the server")
		check(client:find("InvokeServer", 1, true) == nil, "nor asks it anything")
		check(client:find("SetAttribute", 1, true) == nil, "and changes no attribute")
		-- both maps share the one pois() list, so a challenge lands on each
		local poisAt = client:find("local function pois", 1, true)
		local fullAt = client:find("for _, poi in pois()", 1, true)
		local miniAt = client:find("for _, poi in pois()", (fullAt or 0) + 1, true)
		check(poisAt ~= nil and fullAt ~= nil and miniAt ~= nil, "the full map and the minimap both walk pois()")
		local poisBody = client:sub(poisAt :: number, fullAt)
		check(poisBody:find("EX_RiftChallenge", 1, true) ~= nil, "pois() itself collects the challenges")
	end)
end
