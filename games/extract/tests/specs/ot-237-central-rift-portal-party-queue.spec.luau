-- Tests: OT-237 (H7, D178), the Single Central Rift Portal and the Ready-Up / Party Queue.
-- PartyQueueRules: request shape, mode caps, leader-only actions, ready checks, launch
-- conditions, the Fill On merge, Launch Now timing, invites, leaving, the Realm and map cards.
-- ReadyUpPanel's pure parts, HubRiftPortal's prompt placement, and the wiring (LayoutV2 only,
-- own remotes, X on a controller, no parts).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	print("ot-237 central rift portal and party queue")

	local R = loadModule(GAME .. "/shared/src/shared/PartyQueueRules.luau")
	local MapList = _ExtractTestCtx.MapList
	local Districts = loadModule(SHARED .. "HubDistricts.luau", {
		script = { Parent = { MapList = "MapList" } },
		require = function()
			return MapList
		end,
	})
	local cards = R.cards(MapList, Districts.wedges)
	local function capOf(p: any): number
		local _, card = R.mapOpen(cards, p.mapId or "")
		return R.cap(p, card and card.cap)
	end
	local function isOpen(id: string): boolean
		return (R.mapOpen(cards, id))
	end
	local openMap = nil
	for _, realm in cards do
		if realm.open and openMap == nil then
			openMap = realm.maps[1].id
		end
	end

	-- a party of `uids` (first leads), in `mode`, fill `fill`, on the open map
	local function party(book: any, uids: { number }, mode: string, fill: boolean, now: number?): any
		local t = now or 0
		local leader = uids[1]
		local p = R.ensure(book, leader)
		assert(R.setMode(book, leader, "party"))
		for i = 2, #uids do
			assert(R.invite(book, leader, uids[i], t))
			assert(R.accept(book, uids[i], p.id, t))
		end
		assert(R.setMode(book, leader, mode))
		assert(R.setFill(book, leader, fill))
		assert(R.pickMap(book, leader, openMap, isOpen))
		return p
	end
	local function readyAll(book: any, p: any)
		for _, uid in p.members do
			assert(R.setReady(book, uid, true))
		end
	end

	test("ot-237: requests are checked for shape before meaning", function()
		local good = {
			{ action = "invite", target = 12 },
			{ action = "accept", partyId = 3 },
			{ action = "ready", on = true },
			{ action = "mode", mode = "duos" },
			{ action = "fill", on = false },
			{ action = "map", mapId = "slasher_town" },
			{ action = "launch" },
			{ action = "leave" },
		}
		for i, req in good do
			check(R.parseRequest(req) ~= nil, `good request {i}`)
		end
		local bad: { any } = {
			nil,
			42,
			"invite",
			{},
			setmetatable({ action = "leave" }, {}),
			{ action = "explode" },
			{ action = "leave", extra = 1 },
			{ action = "invite" }, -- no target
			{ action = "invite", target = 1.5 },
			{ action = "invite", target = -4 },
			{ action = "invite", target = 0 / 0 },
			{ action = "invite", target = "12" },
			{ action = "ready" }, -- no on
			{ action = "ready", on = "yes" },
			{ action = "mode", mode = "squad" },
			{ action = "map", mapId = "../evil" },
			{ action = "map", mapId = string.rep("a", 64) },
			{ action = "map", mapId = { "nested" } },
			{ action = "accept" },
			{ [1] = "leave" },
		}
		for i, req in bad do
			local ok, out = pcall(R.parseRequest, req)
			check(ok and out == nil, `bad request {i} rejected without erroring`)
		end
	end)

	test("ot-237: mode caps (Solo 1, Duos 2, Party 4) and the map's cap", function()
		eq(R.Modes.solo, 1, "solo")
		eq(R.Modes.duos, 2, "duos")
		eq(R.Modes.party, 4, "party")
		local book = R.newBook()
		local p = R.ensure(book, 1)
		eq(p.mode, "solo", "a new party is Solo")
		check(not R.invite(book, 1, 2, 0), "Solo has no seat to invite into")
		assert(R.setMode(book, 1, "duos"))
		check(R.invite(book, 1, 2, 0), "Duos invites one")
		check(not R.invite(book, 1, 3, 0), "a pending invite holds the second seat")
		assert(R.accept(book, 2, p.id, 0))
		check(not R.setMode(book, 1, "solo"), "two members cannot go Solo")
		eq(p.mode, "duos", "the mode did not change")
		assert(R.setMode(book, 1, "party"))
		for uid = 3, 4 do
			assert(R.invite(book, 1, uid, 0))
			assert(R.accept(book, uid, p.id, 0))
		end
		eq(#p.members, 4, "Party holds 4")
		check(not R.invite(book, 1, 5, 0), "a fifth is refused")
		-- an invite accepted after the party filled is refused
		local book2 = R.newBook()
		local q = R.ensure(book2, 10)
		assert(R.setMode(book2, 10, "duos"))
		assert(R.invite(book2, 10, 11, 0))
		q.invites[12] = 30 -- a stale second invite
		assert(R.accept(book2, 11, q.id, 0))
		check(not R.accept(book2, 12, q.id, 0), "full party")
		eq(R.cap({ mode = "party" }, 2), 2, "never above the map's player cap")
		eq(R.cap({ mode = "duos" }, nil), 2, "no map: the mode's cap")
	end)

	test("ot-237: leader-only actions, promote, and leaving", function()
		local book = R.newBook()
		local p = party(book, { 1, 2, 3 }, "party", false)
		for name, fn in
			{
				invite = function()
					return R.invite(book, 2, 9, 0)
				end,
				kick = function()
					return R.kick(book, 2, 3)
				end,
				promote = function()
					return R.promote(book, 2, 3)
				end,
				mode = function()
					return R.setMode(book, 2, "party")
				end,
				fill = function()
					return R.setFill(book, 2, true)
				end,
				map = function()
					return R.pickMap(book, 2, openMap, isOpen)
				end,
				launch = function()
					return R.launchNow(book, 2, 999, capOf)
				end,
			}
		do
			local ok, err = fn()
			check(not ok, `{name}: a member is refused`)
			check(type(err) == "string", `{name}: says why`)
		end
		check(not R.kick(book, 1, 1), "no kicking yourself")
		check(not R.kick(book, 1, 99), "no kicking strangers")
		assert(R.promote(book, 1, 2))
		eq(p.leader, 2, "promoted")
		check(not R.setFill(book, 1, true), "the old leader is a member now")
		assert(R.kick(book, 2, 3))
		eq(#p.members, 2, "kicked")
		eq(book.partyOf[3], nil, "the kicked player has no party")
		R.leave(book, 2) -- the leader leaves the server
		eq(p.leader, 1, "the next member leads")
		R.leave(book, 1)
		eq(book.parties[p.id], nil, "an empty party is gone")
	end)

	test("ot-237: ready checks and launch conditions (Solo, Fill Off, full party)", function()
		local book = R.newBook()
		local solo = R.ensure(book, 1)
		check(not R.setReady(book, 1, true), "no Ready before a map")
		eq(R.launchState(solo), "need_map", "needs a map")
		check(not R.pickMap(book, 1, "no_such_map", isOpen), "unknown map refused")
		assert(R.pickMap(book, 1, openMap, isOpen))
		eq(R.launchState(solo), "not_ready", "not ready")
		eq(#R.tick(book, 0, capOf), 0, "nothing launches before Ready")
		assert(R.setReady(book, 1, true))
		local launches = R.tick(book, 0, capOf)
		eq(#launches, 1, "Solo launches at once")
		eq(launches[1][1], solo, "the solo party")
		-- Fill Off with open seats launches at once once everyone is ready
		local book2 = R.newBook()
		local off = party(book2, { 1, 2 }, "party", false)
		assert(R.setReady(book2, 1, true))
		eq(R.launchState(off, 4), "not_ready", "one of two ready")
		eq(#R.tick(book2, 0, capOf), 0, "still waiting")
		assert(R.setReady(book2, 2, true))
		eq(R.launchState(off, 4), "launch", "Fill Off launches")
		eq(#R.tick(book2, 0, capOf), 1, "launched")
		-- any change clears Ready
		local book3 = R.newBook()
		local full = party(book3, { 1, 2 }, "duos", true)
		readyAll(book3, full)
		eq(R.launchState(full, 2), "launch", "a full ready party launches even with Fill On")
		assert(R.setFill(book3, 1, false))
		eq(R.launchState(full, 2), "not_ready", "changing fill clears Ready")
		readyAll(book3, full)
		assert(R.pickMap(book3, 1, openMap, isOpen))
		eq(R.launchState(full, 2), "not_ready", "picking a map clears Ready")
		readyAll(book3, full)
		assert(R.setReady(book3, 2, false))
		eq(R.launchState(full, 2), "not_ready", "un-ready")
		local ms = R.members({ full })
		check(#ms == 2 and ms[1] == 1 and ms[2] == 2, "members in order")
	end)

	test("ot-237: Fill On merges same-Hub groups for the same map and mode", function()
		local book = R.newBook()
		local a = party(book, { 1, 2 }, "party", true)
		local b = party(book, { 3 }, "party", true)
		local c = party(book, { 4 }, "party", true)
		readyAll(book, a)
		readyAll(book, b)
		eq(#R.tick(book, 0, capOf), 0, "3 of 4: waiting")
		eq(R.launchState(a, 4), "queue", "queued")
		check(a.queuedAt ~= nil and b.queuedAt ~= nil, "both in the fill queue")
		local pack = R.packOf(book, a, capOf)
		check(pack ~= nil and pack.size == 3, "packed together")
		readyAll(book, c)
		local launches = R.tick(book, 1, capOf)
		eq(#launches, 1, "the pack filled and launches")
		eq(#R.members(launches[1]), 4, "four Rifters in one server")
		-- a different map or mode is never merged; never above the cap
		local book2 = R.newBook()
		local x = party(book2, { 1, 2, 3 }, "party", true)
		local y = party(book2, { 4, 5 }, "party", true)
		local z = party(book2, { 6 }, "duos", true)
		readyAll(book2, x)
		readyAll(book2, y)
		readyAll(book2, z)
		eq(#R.tick(book2, 0, capOf), 0, "3 + 2 would be 5: no merge; a Duos party never joins Party")
		eq(#R.packs(book2, capOf), 3, "three separate packs")
		-- leaving the queue: un-ready drops the queue time
		assert(R.setReady(book2, 4, false))
		eq(y.queuedAt, nil, "un-ready leaves the queue")
	end)

	test("ot-237: Launch Now after 15 to 20 s, leader only", function()
		check(R.LaunchNowSeconds >= 15 and R.LaunchNowSeconds <= 20, "D178: 15 to 20 s")
		local book = R.newBook()
		local a = party(book, { 1, 2 }, "party", true)
		local b = party(book, { 3 }, "party", true)
		readyAll(book, a)
		readyAll(book, b)
		R.tick(book, 100, capOf)
		eq(R.launchNowIn(a, 100), R.LaunchNowSeconds, "the countdown starts")
		local none, err = R.launchNow(book, 1, 100 + R.LaunchNowSeconds - 1, capOf)
		eq(none, nil, "too early")
		check(type(err) == "string" and string.find(err, "Launch Now in", 1, true) ~= nil, "says how long")
		check(R.launchNow(book, 2, 100 + R.LaunchNowSeconds, capOf) == nil, "a member cannot")
		local group = R.launchNow(book, 1, 100 + R.LaunchNowSeconds, capOf)
		check(group ~= nil, "the leader launches")
		eq(#R.members(group), 3, "with whoever is in the pack")
		for _, p in group do
			R.dissolve(book, p)
		end
		eq(next(book.parties), nil, "launched parties are gone")
		eq(book.partyOf[3], nil, "their members come back with a fresh party")
		local fresh = R.ensure(book, 1)
		check(R.launchNow(book, 1, 1000, capOf) == nil, "not queued: no Launch Now")
		eq(fresh.mode, "solo", "fresh party")
	end)

	test("ot-237: invites expire, decline, accepting leaves your old party", function()
		local book = R.newBook()
		local p = R.ensure(book, 1)
		assert(R.setMode(book, 1, "party"))
		assert(R.invite(book, 1, 2, 0))
		check(not R.accept(book, 2, p.id, R.InviteSeconds), "expired")
		assert(R.invite(book, 1, 2, 100))
		R.tick(book, 100 + R.InviteSeconds, capOf)
		eq(p.invites[2], nil, "the tick drops expired invites")
		assert(R.invite(book, 1, 3, 200))
		assert(R.decline(book, 3, p.id))
		check(not R.accept(book, 3, p.id, 201), "a declined invite is gone")
		check(not R.decline(book, 3, p.id), "nothing to decline")
		local own = R.ensure(book, 4)
		assert(R.setMode(book, 4, "party"))
		assert(R.invite(book, 4, 5, 300))
		assert(R.accept(book, 5, own.id, 300))
		assert(R.invite(book, 1, 5, 300))
		assert(R.accept(book, 5, p.id, 300))
		eq(#own.members, 1, "left the old party")
		eq(book.partyOf[5], p.id, "joined the new one")
		R.leave(book, 5)
		eq(#p.members, 1, "leaving the server leaves the party")
		local view = R.view(book, 6, 300, capOf)
		eq(#view.invites, 0, "no invites")
		assert(R.invite(book, 1, 6, 300))
		view = R.view(book, 6, 301, capOf)
		eq(#view.invites, 1, "the invite shows to the invited player")
		eq(view.invites[1].leader, 1, "from the leader")
		eq(view.isLeader, true, "leads their own Solo party")
	end)

	test("ot-237: Realm and map cards: unlocked maps pick, locked Realms show why", function()
		eq(#cards, #Districts.wedges, "one card per Realm")
		local open, locked = 0, 0
		for _, realm in cards do
			if realm.open then
				open += 1
				check(#realm.maps > 0, `{realm.name}: an open Realm has maps`)
				for _, m in realm.maps do
					check(isOpen(m.id), `{m.id} is pickable`)
				end
			else
				locked += 1
				check(type(realm.requirement) == "string" and #realm.requirement > 0, `{realm.name}: says why`)
				for _, m in realm.maps do
					check(not isOpen(m.id), `{m.id} in a locked Realm is not pickable`)
				end
			end
		end
		check(open >= 1, "at least one Realm is open")
		-- a Realm with no registered map reads as locked
		local fake = R.cards({}, Districts.wedges)
		for _, realm in fake do
			eq(realm.open, false, `{realm.name} with no maps`)
		end
		local book = R.newBook()
		R.ensure(book, 1)
		check(not R.pickMap(book, 1, "neon_unknown", isOpen), "an unknown map is refused")
	end)

	test("ot-237: the panel's pure parts", function()
		local env = {
			game = {
				GetService = function()
					return {
						WaitForChild = function()
							return {
								WaitForChild = function(_, key)
									return key
								end,
							}
						end,
					}
				end,
			},
			require = function(name: any): any
				if name == "SafeArea" then
					return loadModule(SHARED .. "SafeArea.luau")
				end
				return {}
			end,
		}
		local Panel = loadModule(GAME .. "/places/hub/src/client/ReadyUpPanel.luau", env)
		local view = {
			roster = { { userId = 1, ready = true, leader = true }, { userId = 2, ready = false, leader = false } },
			cap = 3,
			state = "not_ready",
			isLeader = true,
		}
		local slots = Panel.slots(view, 2, function(uid)
			return `P{uid}`
		end)
		eq(#slots, 4, "always 4 slots")
		eq(slots[1].leader, true, "leader first")
		eq(slots[2].me, true, "me")
		eq(slots[3].open, true, "one open seat (cap 3)")
		eq(slots[4].open, false, "the fourth is closed")
		eq(Panel.statusText(view, "Slasher Town"), "1 of 2 ready for Slasher Town.", "ready count")
		eq(
			Panel.statusText({ state = "need_map", isLeader = false }),
			"Waiting for the leader to pick a map.",
			"member"
		)
		local q = { state = "queue", roster = { {} }, cap = 4, filling = 3, launchNowIn = 4.2, isLeader = true }
		check(string.find(Panel.statusText(q, "X"), "Filling 3 of 4", 1, true) ~= nil, "fill count")
		check(string.find(Panel.statusText(q, "X"), "Launch Now in 5 s", 1, true) ~= nil, "countdown")
		q.launchNowIn = 0
		check(string.find(Panel.statusText(q, "X"), "Launch Now is ready", 1, true) ~= nil, "ready to launch")
		check(not Panel.isMuted(7), "not muted")
		Panel.setMuted(7, true)
		check(Panel.isMuted(7), "muted on this client")
		Panel.setMuted(7, false)
		check(not Panel.isMuted(7), "unmuted")
		check(string.find(Panel.MuteHint, "Roblox", 1, true) ~= nil, "points to Roblox's own mute")
		eq(Panel.modeLabel("duos"), "Duos", "labels")
	end)

	test("ot-237: portal placement and wiring (LayoutV2 only, own remotes, no parts)", function()
		local Portal = loadModule(GAME .. "/places/hub/src/server/HubRiftPortal.luau", { Vector3 = roblox.Vector3 })
		local at = Portal.promptPosition(roblox.Vector3.new(0, 1.65, 0), 3)
		check(at.Z > 3, "on the south face, toward the spawn")
		check(math.abs(at.X) < 1e-6, "centred")
		local function code(path: string): string
			return (string.gsub(fs.readFile(GAME .. path), "%-%-[^\n]*", ""))
		end
		local portal = code("/places/hub/src/server/HubRiftPortal.luau")
		check(string.find(portal, "GamepadKeyCode = Enum.KeyCode.ButtonX", 1, true) ~= nil, "X on a controller")
		check(string.find(portal, "ClickablePrompt = true", 1, true) ~= nil, "touch-clickable")
		check(string.find(portal, '"Delve"', 1, true) ~= nil, "Delve")
		for _, path in
			{
				"/places/hub/src/server/HubRiftPortal.luau",
				"/places/hub/src/server/HubRiftPortalBoot.server.luau",
				"/shared/src/server/PartyQueue.luau",
			}
		do
			local src = code(path)
			check(string.find(src, 'Instance.new("Part")', 1, true) == nil, `{path}: no server parts`)
			check(string.find(src, "Transparency", 1, true) == nil, `{path}: nothing transparent`)
			check(string.find(src, "rbxassetid", 1, true) == nil, `{path}: no asset ids`)
		end
		local boot = code("/places/hub/src/server/HubRiftPortalBoot.server.luau")
		check(string.find(boot, "LayoutV2 == true", 1, true) ~= nil, "only with LayoutV2 on")
		local service = code("/shared/src/server/PartyQueue.luau")
		check(string.find(service, "parseRequest", 1, true) ~= nil, "shape checked")
		check(string.find(service, "AntiCheat.flag", 1, true) ~= nil, "floods and bad args flagged")
		check(string.find(service, "Stash.beginRaid", 1, true) ~= nil, "deploys like a gateway squad")
		check(string.find(service, "Teleport.toMap(mapId, ready)", 1, true) ~= nil, "default region and rift")
		local clientBoot = code("/places/hub/src/client/ReadyUpBoot.client.luau")
		check(string.find(clientBoot, '"PartyQueue"', 1, true) ~= nil, "waits for the portal's remotes")
		local panel = code("/places/hub/src/client/ReadyUpPanel.luau")
		check(string.find(panel, "PromptGameInvite", 1, true) ~= nil, "Roblox friends")
		check(string.find(panel, "Nav.open", 1, true) ~= nil, "opened through Nav")
		local lower = string.lower(panel .. portal .. service)
		for _, banned in { "whiskey", "whisky", "saloon", "beer", "tavern" } do
			check(string.find(lower, banned, 1, true) == nil, `no {banned}`)
		end
	end)
end
