-- Tests: OT-306, the Ready-Up panel phone layout (stacked layout below about
-- 700 px, pinned Ready / Launch Now footer, roster actions only on the selected
-- row, clearer locked Realm cards). Pure parts and source wiring only; the
-- panel stays display only and sends the same PartyQueue requests as before.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-306 ready-up phone layout")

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

	test("ot-306: layout switch at narrow, short-landscape and wide sizes", function()
		eq(Panel.layoutMode(640, 360), "stacked", "640 px wide phone")
		eq(Panel.layoutMode(699, 900), "stacked", "just below 700 px")
		eq(Panel.layoutMode(1024, 473), "stacked", "landscape phone 1024x473")
		eq(Panel.layoutMode(800, 480), "stacked", "short landscape phone")
		eq(Panel.layoutMode(473, 1024), "stacked", "portrait phone")
		eq(Panel.layoutMode(700, 600), "columns", "700 px is not below the switch")
		eq(Panel.layoutMode(1280, 720), "columns", "wide laptop")
		eq(Panel.layoutMode(1920, 1080), "columns", "Xbox / TV size")
		eq(Panel.layoutMode(1024, 768), "columns", "tablet landscape is not short")
	end)

	test("ot-306: the panel rect stays inside the TV safe area at Xbox sizes", function()
		local SafeArea = loadModule(SHARED .. "SafeArea.luau")
		for _, size in { { 1920, 1080 }, { 1280, 720 } } do
			local area = SafeArea.area(size[1], size[2], 0.05)
			local r = Panel.rect(size[1], size[2], 0.05)
			check(SafeArea.inside(r, area), "centred panel inside the 5% safe area")
			eq(Panel.layoutMode(area.w, area.h), "columns", "Xbox keeps two columns")
		end
		eq(Panel.MinText, 12, "text floor stays 12 (consoles raise it through Ui)")
	end)

	test("ot-306: pinned footer holds Ready, Launch Now when offered, and Leave", function()
		local queued = {
			isLeader = true,
			state = "queue",
			launchNowIn = 0,
			roster = { { userId = 1 }, { userId = 2 } },
		}
		local footer = Panel.footerButtons(queued)
		eq(#footer, 3, "three footer buttons")
		eq(footer[1], "Ready", "Ready first")
		eq(footer[2], "Launch Now", "Launch Now when offered")
		eq(footer[3], "Leave", "Leave last")
		queued.launchNowIn = 5
		footer = Panel.footerButtons(queued)
		eq(#footer, 2, "no Launch Now while counting down")
		eq(footer[1], "Ready", "Ready stays")
		eq(footer[2], "Leave", "Leave stays")
		queued.launchNowIn = 0
		queued.isLeader = false
		footer = Panel.footerButtons(queued)
		eq(#footer, 2, "a member gets no Launch Now")
		check(footer[1] == "Ready" and footer[2] == "Leave", "member footer")
		footer = Panel.footerButtons({ isLeader = true, state = "not_ready", roster = { { userId = 1 } } })
		eq(#footer, 1, "a solo Rifter has no party to leave")
		eq(footer[1], "Ready", "Ready alone")
		eq(#Panel.footerButtons(nil), 0, "no view, no footer buttons")
	end)

	test("ot-306: roster actions show only on the selected row", function()
		local other = { userId = 2, name = "P2", ready = false, leader = false, me = false, open = false }
		local leader = Panel.rosterActions(other, true, true)
		eq(#leader, 3, "a leader keeps every action on the selected row")
		eq(leader[1], "Kick", "kick")
		eq(leader[2], "Promote", "promote")
		eq(leader[3], "Mute", "mute")
		eq(#Panel.rosterActions(other, true, false), 0, "unselected row shows nothing")
		local member = Panel.rosterActions(other, false, true)
		eq(#member, 1, "a member sees no leader-only actions")
		eq(member[1], "Mute", "mute is not leader-only")
		local me = { userId = 1, name = "P1", ready = false, leader = true, me = true, open = false }
		eq(#Panel.rosterActions(me, true, true), 0, "your own row shows nothing")
		local seat = { userId = nil, name = "Open seat", ready = false, leader = false, me = false, open = true }
		eq(#Panel.rosterActions(seat, true, true), 0, "an open seat shows nothing")
	end)

	test("ot-306: locked Realm cards keep the requirement and say when they open", function()
		local neon = Panel.lockedText({
			id = "scifi",
			name = "Neon Spire",
			open = false,
			requirement = "Opens when its first map arrives",
		})
		check(string.find(neon, "Opens when its first map arrives", 1, true) ~= nil, "requirement kept")
		check(string.find(neon, "Opens after launch", 1, true) ~= nil, "Neon Spire says when it opens")
		local byName = Panel.lockedText({
			id = "other",
			name = "Neon Spire",
			open = false,
			requirement = "Opens when its first map arrives",
		})
		check(string.find(byName, "Opens after launch", 1, true) ~= nil, "matched by Realm name too")
		local otherRealm = Panel.lockedText({
			id = "fantasy",
			name = "Lumenwild",
			open = false,
			requirement = "Opens when its first map arrives",
		})
		eq(otherRealm, "Locked: Opens when its first map arrives", "every other Realm keeps the server text")
		local otherRule = Panel.lockedText({
			id = "scifi",
			name = "Neon Spire",
			open = false,
			requirement = "Finish the main questline",
		})
		eq(otherRule, "Locked: Finish the main questline", "no invented unlock rule or date")
		eq(Panel.lockedText({ id = "scifi", name = "Neon Spire", open = false }), "Locked: not open yet", "fallback")
	end)

	test("ot-306: once a map is picked the default selection is Ready", function()
		eq(Panel.defaultFocus({ mapId = "slasher_town" }), "Ready", "Ready after a map pick")
		eq(Panel.defaultFocus({ mapId = nil }), nil, "no default before a map")
		eq(Panel.defaultFocus(nil), nil, "no view, no default")
	end)

	test("ot-306: pure parts tested before keep their results", function()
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
		eq(slots[3].open, true, "one open seat (cap 3)")
		eq(Panel.statusText(view, "Slasher Town"), "1 of 2 ready for Slasher Town.", "ready count")
		eq(Panel.modeLabel("duos"), "Duos", "labels")
		check(not Panel.isMuted(7), "not muted")
		Panel.setMuted(7, true)
		check(Panel.isMuted(7), "muted on this client")
		Panel.setMuted(7, false)
		check(not Panel.isMuted(7), "unmuted")
	end)

	test("ot-306: panel wiring (stacked order, pinned footer, same requests, Nav trap)", function()
		local src = (string.gsub(fs.readFile(GAME .. "/places/hub/src/client/ReadyUpPanel.luau"), "%-%-[^\n]*", ""))
		local function has(needle: string, msg: string)
			check(string.find(src, needle, 1, true) ~= nil, msg)
		end
		has("ReadyUpPanel.layoutMode", "layout switch is a pure function")
		has('"stacked"', "stacked layout exists")
		has('"columns"', "columns layout kept")
		has('Name = "Stacked"', "one stacked scrolling list")
		has('Name = "Footer"', "a pinned footer frame")
		has("ReadyUpPanel.footerButtons", "footer contents come from the pure helper")
		has("ReadyUpPanel.rosterActions", "roster actions come from the pure helper")
		has("selectedUid", "only the selected roster row shows actions")
		has("ReadyUpPanel.lockedText", "locked cards come from the pure helper")
		has("Opens after launch", "Neon Spire opening copy")
		has("ReadyUpPanel.defaultFocus", "Ready default selection is pure")
		local stackedAt = string.find(src, "buildRealms(stacked", 1, true)
		local partyAt = string.find(src, "buildParty(stacked", 1, true)
		check(stackedAt ~= nil and partyAt ~= nil and stackedAt < partyAt, "stacked: Realms before party")
		has("Nav.open", "opened through Nav")
		has("trap = true", "focus stays trapped in the panel")
		for _, req in
			{
				'action = "map"',
				'action = "mode"',
				'action = "fill"',
				'action = "kick"',
				'action = "promote"',
				'action = "ready"',
				'action = "launch"',
				'action = "leave"',
				'action = "invite"',
				'action = "accept"',
				'action = "decline"',
			}
		do
			has(req, `same request kept: {req}`)
		end
		local lower = string.lower(src)
		for _, banned in { "whiskey", "whisky", "saloon", "beer", "tavern" } do
			check(string.find(lower, banned, 1, true) == nil, `no {banned}`)
		end
	end)
end
