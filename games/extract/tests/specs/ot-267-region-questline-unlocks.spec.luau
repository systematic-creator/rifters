-- Tests: OT-267, personal region unlocks by main questline (D167): Shared/RegionUnlocks.luau,
-- the Drop Select gating (Shared/DropSelect.luau), the last-drop opening and the screen's lock
-- text. Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local SafeArea = _ExtractTestCtx.SafeArea
	local Strings = _ExtractTestCtx.Strings
	local UiTheme = _ExtractTestCtx.UiTheme
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	local function ot267Tests()
		local RU = loadModule(SHARED .. "RegionUnlocks.luau")
		local LastDrop = loadModule(SHARED .. "LastDrop.luau")
		local DropSelect = loadModule(SHARED .. "DropSelect.luau", {
			script = { Parent = { LastDrop = "LastDrop" } },
			require = function(name: string): any
				return if name == "LastDrop" then LastDrop else error("unexpected require " .. name)
			end,
		})
		local today = "2027-02-01"
		-- a test map: mesa is gated by the creek's main questline, quarry by the mesa's (and a
		-- date), ridge has a community lock behind the quarry's line, and the gulch follows a
		-- region with no main questline, so it keeps the old rule
		local function info(): any
			return {
				id = "dust_creek",
				name = "Dust Creek",
				regions = { "dust_creek", "mesa", "quarry", "ridge", "gulch" },
				unlocks = {
					quarry = { kind = "date", utc = "2027-03-01" },
					ridge = { kind = "community" },
					gulch = { kind = "open" },
				},
				rifts = {
					dust_creek = { { id = "south_track", name = "South Track", default = true } },
					mesa = { { id = "mesa_top", name = "Mesa Top" } },
				},
			}
		end
		local mains = {
			dust_creek = { dust_creek = "creek_main", mesa = "mesa_main", quarry = "quarry_main" },
		}
		local function finished(...: string): any
			local lines = {}
			for _, id in { ... } do
				lines[id] = { step = 3, doneSteps = { 1, 2, 3 }, claimed = true }
			end
			return { active = {}, lines = lines }
		end
		local none = { active = {}, lines = {} }

		test("OT-267 first region open; later region locked until the previous main questline is done", function()
			local m = info()
			check(RU.isUnlocked(m, "dust_creek", none, mains), "the first region is open for everyone")
			check(RU.isUnlocked(m, "dust_creek", nil, mains), "even with no quests block")
			check(not RU.isUnlocked(m, "mesa", none, mains), "mesa is locked before the creek line")
			check(RU.isUnlocked(m, "mesa", finished("creek_main"), mains), "mesa opens after the creek line")
			check(not RU.isUnlocked(m, "quarry", finished("creek_main"), mains), "quarry needs the mesa line")
			check(RU.isUnlocked(m, "quarry", finished("creek_main", "mesa_main"), mains), "quarry unlocked")
			check(not RU.isUnlocked(m, "nowhere", finished("creek_main"), mains), "unknown regions never unlock")
			local gate = RU.gateOf(m, "mesa", mains)
			eq(gate and gate.line, "creek_main", "mesa's gate line")
			eq(gate and gate.after, "dust_creek", "mesa's gate region")
			eq(RU.gateOf(m, "gulch", mains), nil, "the gulch is not questline-gated")
			eq(RU.gateOf(m, "dust_creek", mains), nil, "the default region is never gated")
		end)

		test("OT-267 an unfinished line or an unclaimed finale stays locked", function()
			local m = info()
			local function block(line: any): any
				return { active = {}, lines = { creek_main = line } }
			end
			check(
				not RU.isUnlocked(m, "mesa", block({ step = 3, doneSteps = { 1, 2, 3 }, claimed = false }), mains),
				"finale unclaimed"
			)
			check(
				not RU.isUnlocked(m, "mesa", block({ step = 2, doneSteps = { 1, 2 }, claimed = false }), mains),
				"mid-line"
			)
			check(
				not RU.isUnlocked(m, "mesa", block({ step = 3, doneSteps = { 1, 3 }, claimed = true }), mains),
				"a step missing"
			)
			check(not RU.isUnlocked(m, "mesa", block({ step = 0, doneSteps = {}, claimed = true }), mains), "no steps")
			check(not RU.isUnlocked(m, "mesa", block("junk"), mains), "malformed line")
			check(not RU.isUnlocked(m, "mesa", { lines = "junk" }, mains), "malformed block")
			check(
				RU.isUnlocked(m, "mesa", block({ step = 3, doneSteps = { 3, 1, 2 }, claimed = true }), mains),
				"any order"
			)
		end)

		test(
			"OT-267 Drop Select: no main questline keeps the old rule; dates still apply; community no longer gates",
			function()
				local m = info()
				-- without any unlock state the rule is exactly today's
				check(not DropSelect.regionOpen(m, "mesa", today), "no unlocks entry: closed, as today")
				check(DropSelect.regionOpen(m, "gulch", today), "open stays open")
				check(not DropSelect.regionOpen(m, "ridge", today), "community without a state: closed, as today")
				-- with the leader's state
				local locked = RU.stateFor(m, none, mains)
				eq(locked.mesa, false, "mesa gated and locked")
				eq(locked.gulch, nil, "the gulch is not in the state")
				check(not DropSelect.regionOpen(m, "mesa", today, locked), "mesa locked for a fresh leader")
				check(DropSelect.regionOpen(m, "gulch", today, locked), "the gulch keeps the old open rule")
				local all = RU.stateFor(m, finished("creek_main", "mesa_main", "quarry_main"), mains)
				check(DropSelect.regionOpen(m, "mesa", today, all), "mesa opens after the line")
				check(not DropSelect.regionOpen(m, "quarry", today, all), "the quarry's date lock still applies")
				check(DropSelect.regionOpen(m, "quarry", "2027-03-01", all), "and opens on its day")
				check(DropSelect.regionOpen(m, "ridge", today, all), "community does not lock a gated region")
				local noRidge = RU.stateFor(m, finished("creek_main", "mesa_main"), mains)
				check(not DropSelect.regionOpen(m, "ridge", "2030-01-01", noRidge), "nor does it unlock one")
				-- a region with no designated main questline in front of it, community-locked: the old rule
				local m2 = info()
				m2.unlocks.gulch = { kind = "community" }
				check(not DropSelect.regionOpen(m2, "gulch", today, all), "community without a gate stays closed")
			end
		)

		test("OT-267 Drop Select: the leader decides, on the server, at pick and at launch", function()
			local m = info()
			local leader, member = { UserId = 1 }, { UserId = 2 }
			local blocks: { [any]: any } = { [leader] = none, [member] = finished("creek_main") }
			local function unlockOf(p: any)
				return RU.stateFor(m, blocks[p], mains), RU.lockedBy(m, blocks[p], mains)
			end
			local sel = DropSelect.new(m, { leader, member }, 0, 20, nil, today, unlockOf)
			check(not DropSelect.pick(sel, leader, "region", "mesa", today), "the leader has not unlocked mesa")
			check(not DropSelect.pick(sel, member, "region", "mesa", today), "only the leader picks")
			eq(sel.regionId, "dust_creek", "the pick is unchanged")
			local st = DropSelect.state(sel, 0, 4)
			eq(st.questLocks and st.questLocks.mesa, "dust_creek", "the screen learns what to finish")
			eq(st.questUnlocks and st.questUnlocks.mesa, false, "and that mesa is locked")
			-- the leader finishes the line mid-select: the next pick reads the new state
			blocks[leader] = finished("creek_main")
			check(DropSelect.pick(sel, leader, "region", "mesa", today), "unlocked now")
			eq(sel.regionId, "mesa", "picked")
			-- launch validation rejects a locked pick: the profile changed back (a stale pick)
			blocks[leader] = none
			local region, _, replaced = DropSelect.final(sel, today)
			eq(region, "dust_creek", "a locked pick drops at the default")
			check(replaced, "and says so")
			-- the leader leaves: the member leads, and their unlocks count
			local sel2 = DropSelect.new(m, { leader, member }, 0, 20, nil, today, unlockOf)
			DropSelect.leave(sel2, leader)
			check(DropSelect.pick(sel2, member, "region", "mesa", today), "the new leader's state")
			local r2, _, replaced2 = DropSelect.final(sel2, today)
			eq(r2, "mesa", "launches at mesa")
			check(not replaced2, "not replaced")
			-- a state that errors fails closed
			local sel3 = DropSelect.new(m, { leader }, 0, 20, nil, today, function()
				error("profile not loaded")
			end)
			check(not DropSelect.pick(sel3, leader, "region", "mesa", today), "an unreadable state locks gated regions")
			check(DropSelect.pick(sel3, leader, "region", "gulch", today), "ungated regions keep their rule")
		end)

		test("OT-267 the last drop never opens on a region the leader has not unlocked", function()
			local m = info()
			local leader = { UserId = 1 }
			local opening = { region = "mesa", rift = "mesa_top" }
			local locked = DropSelect.new(m, { leader }, 0, 20, opening, today, function()
				return RU.stateFor(m, none, mains), RU.lockedBy(m, none, mains)
			end)
			eq(locked.regionId, "dust_creek", "a locked last drop falls back to the default")
			eq(locked.riftId, "south_track", "and its default rift")
			eq(locked.lastRiftId, nil, "no last rift marker")
			local open = DropSelect.new(m, { leader }, 0, 20, opening, today, function()
				return RU.stateFor(m, finished("creek_main"), mains), nil
			end)
			eq(open.regionId, "mesa", "an unlocked last drop is used")
			eq(open.riftId, "mesa_top", "with its rift")
			local regions = DropSelect.lastDropRegions(m, RU.stateFor(m, none, mains))
			eq(regions[2].unlock.kind, "closed", "LastDrop sees the locked region as closed")
		end)

		test("OT-267 the screen shows 'Finish <region>'s main questline' for a locked region", function()
			local deps: { [string]: any } = {
				Controls = loadModule(SHARED .. "Controls.luau"),
				SafeArea = SafeArea,
				Strings = Strings,
				UiTheme = UiTheme,
			}
			local env = table.clone(buildEnv)
			local shared = {
				WaitForChild = function(_, name)
					return name
				end,
			}
			env.game = {
				GetService = function(_, _name)
					return {
						WaitForChild = function()
							return shared
						end,
					}
				end,
			}
			env.script = { Parent = {} }
			env.require = function(name)
				return deps[name] or error("unexpected require " .. tostring(name))
			end
			env.os = os
			local Screen = loadModule(GAME .. "/shared/src/client/DropSelect.luau", env)
			local m = info()
			local open, note = Screen.regionStatus(m, "mesa", today, { mesa = false }, { mesa = "dust_creek" })
			check(not open, "locked")
			eq(note, "Locked · Finish Dust Creek's main questline", "lock text")
			check(not string.find(note or "", "%d%d%d%d"), "no date on a questline lock")
			local open2 = Screen.regionStatus(m, "mesa", today, { mesa = true }, nil)
			check(open2, "unlocked by the questline, no unlocks entry needed")
			local open3, note3 = Screen.regionStatus(m, "quarry", today, { quarry = true }, nil)
			check(not open3 and note3 == Strings.get("drop.opens", { date = "2027-03-01" }), "a date lock on top")
			local open4, note4 = Screen.regionStatus(m, "quarry", today)
			check(not open4 and note4 == Strings.get("drop.opens", { date = "2027-03-01" }), "no state: as today")
			local v = Screen.view({
				phase = "select",
				mapId = "dust_creek",
				leaderId = 1,
				regionId = "dust_creek",
				questUnlocks = { mesa = false },
				questLocks = { mesa = "dust_creek" },
				secondsLeft = 10,
			}, m, 1, "Alex", today, 20)
			local mesa: any = nil
			for _, c in v.cards do
				if c.id == "mesa" then
					mesa = c
				end
			end
			check(mesa ~= nil and mesa.open == false, "the mesa card is locked")
			eq(mesa and mesa.note, "Locked · Finish Dust Creek's main questline", "card note")
		end)

		test("OT-267 the hub passes the leader's server-loaded unlocks; no live map is gated yet", function()
			local hub = fs.readFile(GAME .. "/shared/src/server/HubServer.luau")
			check(string.find(hub, "local profile = ProfileStore.get(leader)", 1, true) ~= nil, "from the profile")
			check(string.find(hub, "mod.stateFor(info, quests), mod.lockedBy(info, quests)", 1, true) ~= nil, "state")
			check(string.find(hub, "unlockOfFor(info or { id = mapId })", 1, true) ~= nil, "handed to DropSelect.new")
			-- no new remote: picks still go through DropPick
			check(string.find(hub, 'Remotes.on("DropPick"', 1, true) ~= nil, "picks use DropPick")
			for mapId, byRegion in RU.MainLines do
				check(type(mapId) == "string" and type(byRegion) == "table", "MainLines shape")
			end
			eq(next(RU.MainLines), nil, "no live map has a designated main questline yet")
		end)
	end
	ot267Tests()
end
