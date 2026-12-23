-- Tests: OT-205 Drop Select (hub)
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	local function ot205Tests()
		local LastDrop = loadModule(SHARED .. "LastDrop.luau")
		local DropSelect = loadModule(SHARED .. "DropSelect.luau", {
			script = { Parent = { LastDrop = "LastDrop" } },
			require = function(name: string): any
				return if name == "LastDrop" then LastDrop else error("DropSelect requires an unknown module " .. name)
			end,
		})
		local function selectInfo(): any
			return {
				id = "dust_creek",
				name = "Dust Creek",
				regions = { "dust_creek", "mesa", "quarry" },
				unlocks = { mesa = { kind = "open" }, quarry = { kind = "date", utc = "2027-01-01" } },
				rifts = {
					dust_creek = { { id = "town_gate" }, { id = "rail_yard", default = true } },
					mesa = { { id = "mesa_top" }, { id = "mesa_foot" } },
				},
			}
		end
		local today = "2026-12-07"
		local a, b, c = { UserId = 1 }, { UserId = 2 }, { UserId = 3 }

		test(
			"OT-205 DropSelect: only the leader picks; a locked region and another region's rift are refused",
			function()
				local sel = DropSelect.new(selectInfo(), { a, b }, 100, 20)
				eq(sel.regionId, "dust_creek", "starts at the default region")
				eq(sel.riftId, "rail_yard", "starts at the region's default rift")
				check(not DropSelect.pick(sel, b, "region", "mesa", today), "a non-leader is ignored")
				eq(sel.regionId, "dust_creek", "a non-leader changes nothing")
				check(
					not DropSelect.pick(sel, a, "region", "quarry", today),
					"a region before its unlock date is refused"
				)
				check(DropSelect.pick(sel, a, "region", "quarry", "2027-01-01"), "on its unlock date it opens")
				check(DropSelect.pick(sel, a, "region", "mesa", today), "an open region is accepted")
				eq(sel.riftId, "mesa_foot", "a new region resets to its default rift (first by id)")
				check(not DropSelect.pick(sel, a, "rift", "town_gate", today), "another region's rift is refused")
				check(not DropSelect.pick(sel, a, "region", "elsewhere", today), "an unknown region is refused")
				check(
					not DropSelect.regionOpen({ id = "x", regions = { "x", "y" } }, "y", today),
					"no unlock data: fail closed"
				)
				check(DropSelect.pick(sel, a, "rift", "mesa_top", today), "a rift of the region is accepted")
				eq(sel.riftId, "mesa_top", "the rift pick holds")
				check(DropSelect.pick(sel, a, "confirm", nil, today), "the leader can drop in early")
				check(DropSelect.due(sel, 101), "confirmed: due at once")
				check(not DropSelect.pick(sel, a, "rift", "mesa_foot", today), "nothing changes after confirm")
			end
		)

		test(
			"OT-205 DropSelect: the timer launches the current pick, or the defaults; a stale pick is replaced",
			function()
				local sel = DropSelect.new(selectInfo(), { a, b }, 100, 20)
				check(not DropSelect.due(sel, 119.5), "not due before the timer")
				eq(DropSelect.secondsLeft(sel, 105.2), 15, "seconds left rounds up")
				check(DropSelect.due(sel, 120), "due when the timer ends")
				local region, rift, replaced = DropSelect.final(sel, today)
				eq(region, "dust_creek", "no pick: the default region")
				eq(rift, "rail_yard", "no pick: the default rift")
				check(not replaced, "the default is not a replacement")
				DropSelect.pick(sel, a, "region", "mesa", today)
				DropSelect.pick(sel, a, "rift", "mesa_top", today)
				region, rift, replaced = DropSelect.final(sel, today)
				eq(`{region}/{rift}`, "mesa/mesa_top", "the pick launches")
				sel.info.unlocks.mesa = nil -- the region closed during the select
				region, rift, replaced = DropSelect.final(sel, today)
				eq(`{region}/{rift}`, "dust_creek/rail_yard", "a closed region falls back to the standard default")
				check(replaced, "the squad is told")
				local bare = DropSelect.new({ id = "forest_cabin", name = "Forest Cabin" }, { a }, 0, 20)
				local r2, rift2, rep2 = DropSelect.final(bare, today)
				check(
					r2 == "forest_cabin" and rift2 == nil and not rep2,
					"no regions or rifts: the map, no rift (map server default)"
				)
			end
		)

		test("OT-205 DropSelect: leader hand-over keeps the timer; an empty squad dissolves; state payload", function()
			local sel = DropSelect.new(selectInfo(), { a, b, c }, 100, 20)
			eq(DropSelect.leave(sel, a), 2, "two left")
			eq(sel.leader, b, "the next member leads")
			eq(sel.endsAt, 120, "the timer does not reset")
			check(DropSelect.pick(sel, b, "region", "mesa", today), "the new leader picks")
			local st = DropSelect.state(sel, 110, 4)
			eq(st.phase, "select", "phase")
			eq(st.leaderId, 2, "leader id")
			eq(st.count, 2, "count")
			eq(st.secondsLeft, 10, "seconds left")
			eq(st.regionId, "mesa", "region")
			eq(DropSelect.leave(sel, c), 1, "one left")
			eq(DropSelect.leave(sel, b), 0, "empty: the hub drops the select")
			eq(sel.leader, nil, "no leader")
		end)

		test("OT-205 DropSelect: opens on the leader's last drop when still valid (LastDrop.openingPick)", function()
			local sel = DropSelect.new(selectInfo(), { a, b }, 100, 20, { region = "mesa", rift = "mesa_top" }, today)
			eq(`{sel.regionId}/{sel.riftId}`, "mesa/mesa_top", "a still-valid last drop opens the select")
			eq(sel.lastRiftId, "mesa_top", "the last rift is remembered for the Last drop tag")
			eq(DropSelect.state(sel, 100, 4).lastRiftId, "mesa_top", "SquadState carries the last rift")
			local locked = DropSelect.new(selectInfo(), { a, b }, 100, 20, { region = "quarry", rift = "pit" }, today)
			eq(`{locked.regionId}/{locked.riftId}`, "dust_creek/rail_yard", "a locked last region: standard default")
			eq(locked.lastRiftId, nil, "no Last drop tag after the fallback")
			local gone = DropSelect.new(
				selectInfo(),
				{ a, b },
				100,
				20,
				{ region = "dust_creek", rift = "removed" },
				today
			)
			eq(`{gone.regionId}/{gone.riftId}`, "dust_creek/rail_yard", "a removed last rift: standard default")
			local hostile = DropSelect.new(selectInfo(), { a, b }, 100, 20, { region = 7, rift = {} }, today)
			eq(`{hostile.regionId}/{hostile.riftId}`, "dust_creek/rail_yard", "a hostile last drop: standard default")
			local none = DropSelect.new(selectInfo(), { a, b }, 100, 20, nil, today)
			eq(`{none.regionId}/{none.riftId}`, "dust_creek/rail_yard", "no last drop: standard default")
			eq(sel.endsAt, 120, "the opening pick does not change the timer")
		end)

		test("OT-205 hub: Drop Select wiring (queue freed, DropPick validated, rift in TeleportData)", function()
			local hub = fs.readFile(GAME .. "/shared/src/server/HubServer.luau")
			local loopAt = string.find(hub, "DropSelect.new(", 1, true)
			check(loopAt ~= nil, "the gather countdown starts Drop Select")
			local after = string.sub(hub, (loopAt or 1) - 500, loopAt or 1)
			check(
				string.find(after, "squads[HubServer.queueKey(squad.mapId, squad.regionId)] = nil", 1, true) ~= nil,
				"the squad leaves the queue table first, so a new squad can gather"
			)
			check(string.find(hub, 'Remotes.on("DropPick"', 1, true) ~= nil, "DropPick has a handler")
			check(
				string.find(hub, "RemoteArgs.enum(request.kind, DropSelect.Kinds)", 1, true) ~= nil,
				"the kind is an enum"
			)
			check(
				string.find(hub, "DropSelect.pick(sel, player", 1, true) ~= nil,
				"meaning is checked by DropSelect.pick"
			)
			check(string.find(hub, "DropSelect.final(sel, todayUtc())", 1, true) ~= nil, "launch re-checks the pick")
			check(string.find(hub, "DropSelect.leave(sel, player)", 1, true) ~= nil, "leaving hands the lead on")
			local tp = fs.readFile(GAME .. "/shared/src/server/Teleport.luau")
			check(string.find(tp, "riftId = riftId", 1, true) ~= nil, "the rift goes into TeleportData")
			check(
				string.find(hub, "Teleport.toMap(squad.mapId, ready, squad.regionId, riftId)", 1, true) ~= nil,
				"launch passes the rift"
			)
			check(
				string.find(hub, "LastDrop", 1, true) ~= nil or string.find(hub, "lastDrop", 1, true) ~= nil,
				"the select opens from the leader's saved last drop"
			)
			check(
				string.find(hub, "leaderProfile.lastDrop", 1, true) ~= nil,
				"last drop comes from the leader's profile, not a client argument"
			)
			local doc = fs.readFile(GAME .. "/docs/anticheat.md")
			check(string.find(doc, "| `DropPick` |", 1, true) ~= nil, "anticheat row")
		end)

		test("OT-205 hub: gateway status counts squads choosing a drop", function()
			local hub = fs.readFile(GAME .. "/shared/src/server/HubServer.luau")
			local s = string.find(hub, "function HubServer.gatewayStatus", 1, true)
			check(s ~= nil, "gatewayStatus exists")
			check(string.find(hub, "squads choosing a drop", s or 1, true) ~= nil, "plural text")
			check(string.find(hub, "1 squad choosing a drop", s or 1, true) ~= nil, "singular text")
			local controls = fs.readFile(SHARED .. "Controls.luau")
			check(
				string.find(controls, 'Controls.DropSelectHints = { "dropIn", "leave", "region" }', 1, true) ~= nil,
				"hints"
			)
		end)
	end
	ot205Tests()
end
