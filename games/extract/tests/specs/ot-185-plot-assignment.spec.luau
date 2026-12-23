-- Tests: OT-185, Homestead Isle plot assignment (docs/base_plots.md 2 and 2.1): 14 joins fill
-- 14 slots, leave and rejoin, friend adjacency, the 15th join, and the server size of 14.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-185 plot assignment")

	local Config = loadModule(SHARED .. "Config.luau")
	local SERVER = GAME .. "/shared/src/server/"
	local function service(): any
		local stub = {
			WaitForChild = function(_, _name: string)
				return {
					WaitForChild = function(_, mod: string)
						return mod
					end,
				}
			end,
		}
		return loadModule(SERVER .. "PlotService.luau", {
			game = {
				GetService = function(_, _name: string)
					return stub
				end,
			},
			require = function(mod: any)
				if mod == "Config" then
					return Config
				end
				error("unexpected require " .. tostring(mod))
			end,
			math = math,
			table = table,
			string = string,
			type = type,
			tostring = tostring,
		})
	end
	local P = service()

	test("ot-185: the server size and the slots are both 14", function()
		eq(Config.Hub.MaxPlayers, 14, "Hub.MaxPlayers")
		eq(Config.Hub.PlotSlots, 14, "Hub.PlotSlots")
		eq(Config.Hub.MaxPlayers, Config.Hub.PlotSlots, "every player on a server has a plot")
		eq(Config.Hub.PlotReleaseSeconds, 5, "a slot clears 5 s after its owner leaves")
		local HubLayout = loadModule(SHARED .. "HubLayout.luau")
		eq(#HubLayout.Homestead.slots, Config.Hub.PlotSlots, "Homestead Isle has that many slots")
	end)

	test("ot-185: 14 joins fill 14 slots, deterministically, never twice", function()
		local function fill(): { number }
			local book = P.newBook(14)
			local got = {}
			for i = 1, 14 do
				got[i] = P.assign(book, 1000 + i, {}, 0)
			end
			return got
		end
		local a, b = fill(), fill()
		local seen = {}
		for i = 1, 14 do
			eq(a[i], b[i], "the same joins give the same slots")
			check(type(a[i]) == "number" and not seen[a[i]], `join {i}: a fresh slot`)
			seen[a[i]] = true
		end
		eq(a[1], 1, "no friends: the lowest free slot")
		eq(a[14], 14, "every slot filled")
		local book = P.newBook(14)
		local s1 = P.assign(book, 7, {}, 0)
		eq(P.assign(book, 7, {}, 1), s1, "the same player twice keeps one slot")
		eq(book.owner[2], nil, "and takes no second slot")
	end)

	test("ot-185: leave and rejoin", function()
		local book = P.newBook(14)
		for i = 1, 3 do
			P.assign(book, i, {}, 0)
		end
		P.leave(book, 2, 10, 5)
		eq(book.owner[2], 2, "held for 5 s after leaving")
		eq(P.assign(book, 2, {}, 12), 2, "back inside 5 s: the same slot")
		eq(book.releaseAt[2], nil, "and the release is cancelled")
		P.leave(book, 2, 20, 5)
		eq(#P.tick(book, 24.9), 0, "not cleared before 5 s")
		local freed = P.tick(book, 25)
		eq(#freed, 1, "cleared at 5 s")
		eq(freed[1], 2, "slot 2 is free")
		eq(book.owner[2], nil, "no owner")
		eq(book.slotOf[2], nil, "the player has no slot")
		eq(P.assign(book, 9, {}, 26), 2, "a newcomer takes the lowest free slot")
		eq(P.assign(book, 2, {}, 27), 4, "the old owner, back late, gets another")
		-- a slot held for a leaver is not given away inside the 5 s
		P.leave(book, 1, 30, 5)
		check(P.assign(book, 50, {}, 31) ~= 1, "a held slot is not handed out")
	end)

	test("ot-185: next to a friend when one is on the server", function()
		local book = P.newBook(14)
		for i = 1, 5 do
			P.assign(book, i, {}, 0) -- slots 1-5
		end
		eq(P.assign(book, 100, { 3 }, 0), 6, "next to friend 3? 2 and 4 are taken: the nearest free is 6")
		local ring = P.newBook(14)
		P.assign(ring, 1, {}, 0) -- slot 1
		eq(P.assign(ring, 2, { 1 }, 0), 2, "beside the friend on slot 1")
		eq(P.assign(ring, 3, { 1 }, 0), 14, "the ring wraps: slot 14 is next to slot 1")
		eq(P.ringDistance(1, 14, 14), 1, "1 and 14 are neighbours")
		eq(P.ringDistance(1, 8, 14), 7, "the far side")
		-- two friends: the nearest free slot to either, ties to the lower friend
		local two = P.newBook(14)
		for i = 1, 10 do
			P.assign(two, i, {}, 0)
		end
		eq(
			P.assign(two, 200, { 10, 1 }, 0),
			14,
			"slot 14 (next to friend 1) and 11 (next to friend 10) tie: the lower friend wins"
		)
		-- a friend who has left (slot held) does not pull a newcomer
		local gone = P.newBook(14)
		P.assign(gone, 1, {}, 0)
		P.assign(gone, 2, {}, 0)
		P.leave(gone, 2, 0, 5)
		eq(P.assign(gone, 3, { 2 }, 1), 3, "a friend who left counts for nothing")
	end)

	test("ot-185: the 15th join gets no plot, never an error", function()
		local book = P.newBook(14)
		for i = 1, 14 do
			P.assign(book, i, {}, 0)
		end
		local ok, slot = pcall(P.assign, book, 15, { 1 }, 0)
		check(ok, "no error")
		eq(slot, nil, "no plot")
		eq(book.slotOf[15], nil, "nothing recorded")
		check(type(P.FullMessage) == "string" and #P.FullMessage > 10, "a message to show")
		eq(#book.waiting, 1, "the 15th waits for a plot")
		eq(book.waiting[1], 15, "in join order")
		P.assign(book, 16, {}, 0)
		eq(book.waiting[2], 16, "a 16th waits behind them")
		P.leave(book, 3, 0, 5)
		local early = P.drain(book, 4)
		eq(#early, 0, "nothing given while the slot is still held")
		local given, freed = P.drain(book, 5)
		eq(#freed, 1, "slot 3 cleared")
		eq(#given, 1, "and went to a waiting player")
		eq(given[1].userId, 15, "the first to wait")
		eq(given[1].slot, 3, "slot 3")
		eq(book.slotOf[15], 3, "recorded")
		eq(#book.waiting, 1, "the 16th still waits")
		P.leave(book, 16, 6, 5)
		eq(#book.waiting, 0, "a waiting player who leaves stops waiting")
		P.leave(book, 4, 7, 5)
		local none = P.drain(book, 12)
		eq(#none, 0, "nobody left waiting: the slot just clears")
		eq(book.owner[4], nil, "slot 4 is free")
	end)

	test("ot-185: a player who leaves while their join is still running loses the slot", function()
		local book = P.newBook(14)
		-- PlayerRemoving ran first (no slot yet, nothing to release), then assign finished
		P.leave(book, 5, 0, 5)
		eq(P.assign(book, 5, {}, 0), 1, "assign still hands out a slot")
		-- the wiring then sees the player gone and releases it at once
		P.leave(book, 5, 0, 5)
		local freed = P.tick(book, 5)
		eq(freed[1], 1, "the slot clears 5 s later instead of staying taken forever")
		local src = fs.readFile(SERVER .. "PlotService.luau")
		local _, after = src:find("PlotService.assign(book, player.UserId, friends, os.clock())", 1, true)
		check(after ~= nil, "onJoin assigns after the friend checks")
		local rest = src:sub(after or 1)
		local gone = rest:find("if player.Parent ~= Players then", 1, true)
		local leave = rest:find("PlotService.leave(book, player.UserId, os.clock())", 1, true)
		check(gone ~= nil and leave ~= nil and leave > gone, "a player gone by then is released at once")
		check(
			src:find("return -- left before the Homestead was ready", 1, true) ~= nil,
			"a player gone before start is skipped"
		)
		check(src:find("PlotService.drain(book, os.clock())", 1, true) ~= nil, "cleared slots go to waiting players")
	end)

	test("ot-185: the plot board lists owners in slot order", function()
		local book = P.newBook(14)
		eq(P.boardText(book, tostring), "Homestead Isle\n14 plots, all free", "empty board")
		P.assign(book, 42, {}, 0)
		P.assign(book, 7, {}, 0)
		eq(
			P.boardText(book, function(id: number): string
				return "R" .. id
			end),
			"Homestead Isle\n1. R42\n2. R7",
			"owners by slot"
		)
		P.leave(book, 42, 0, 5)
		eq(
			P.boardText(book, function(id: number): string
				return "R" .. id
			end),
			"Homestead Isle\n2. R7",
			"a leaver drops off the board at once"
		)
	end)

	test("ot-185: HubServer starts PlotService, guarded; it marks slots and players", function()
		local hub = fs.readFile(SERVER .. "HubServer.luau")
		check(hub:find("require(script.Parent.PlotService).start()", 1, true) ~= nil, "started from HubServer")
		check(hub:find("plots failed", 1, true) ~= nil, "inside a pcall")
		local src = fs.readFile(SERVER .. "PlotService.luau")
		check(src:find('"ex_plot_owner"', 1, true) ~= nil, "the slot attribute OT-187 reads")
		check(src:find("player:SetAttribute(PlotService.SlotAttribute", 1, true) ~= nil, "the player's own slot")
		check(src:find("prompt.Enabled = live", 1, true) ~= nil, "a taken slot's prompt turns on")
	end)
end
