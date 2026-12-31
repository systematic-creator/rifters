-- Tests: OT-511 faction panel weekly FP text (spec 07 section 3, D209, D344, D345).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local fs = ctx.fs
	local GAME = ctx.GAME
	local Cap = ctx.loadModule(ctx.SHARED .. "FactionWeeklyCap.luau")
	local PANEL = GAME .. "/shared/src/client/FactionPanel.luau"

	-- The panel with stub Roblox services: only its pure helpers are used here.
	local function stubService(name: string): any
		local service: any = { Name = name }
		service.WaitForChild = function(_, child: string)
			return stubService(child)
		end
		return service
	end
	local signal: any = {
		Connect = function()
			return nil
		end,
	}
	local modules: { [string]: any } = {
		FactionWeeklyCap = Cap,
		Net = {
			get = function()
				return { OnClientEvent = signal }
			end,
		},
	}
	local Panel = ctx.loadModule(PANEL, {
		game = {
			GetService = function(_, name: string)
				return stubService(name)
			end,
		},
		script = { Parent = { ContractBoard = "ContractBoard", Device = "Device", Ui = "Ui" } },
		require = function(target: any): any
			local name = if type(target) == "table" then target.Name else target
			return modules[name] or {}
		end,
	})

	local MON = 1798416000 -- Monday 2026-12-28 00:00 UTC
	local NEXT_MON = 1799020800 -- Monday 2027-01-04 00:00 UTC
	local function view(id: string, left: number?): any
		return { id = id, fpLeft = left, fpAllowance = if left then 600 else nil }
	end

	test("OT-511 under the weekly cap: FP left and full previews", function()
		local horror = view("horror", 240)
		eq(Panel.weeklyText(horror), "240 of 600 FP left this week", "FP left")
		local paid, text = Panel.capPreview(horror, 240)
		eq(paid, 240, "exactly the FP left pays in full")
		eq(text, nil, "no reduced text")
		local paid2, text2 = Panel.capPreview(horror, 30)
		eq(paid2, 30, "a small sale pays in full")
		eq(text2, nil, "no reduced text")
		eq(Panel.weeklyText(view("horror", nil)), nil, "an older server without an allowance shows nothing")
		eq(select(2, Panel.capPreview(view("horror", nil), 500)), nil, "and no preview")
	end)

	test("OT-511 a sale or claim past the cap shows the reduced FP", function()
		local horror = view("horror", 25)
		local paid, text = Panel.capPreview(horror, 60)
		eq(paid, 25, "only the FP left")
		eq(text, "25 of 60 FP (weekly limit)", "reduced FP text")
	end)

	test("OT-511 at the weekly cap: Credits only, and the reset time", function()
		local horror = view("horror", 0)
		eq(
			Panel.weeklyText(horror),
			"Weekly FP limit reached: sales and claims pay Credits and items only",
			"limit text"
		)
		local paid, text = Panel.capPreview(horror, 12)
		eq(paid, 0, "no FP")
		eq(text, "0 of 12 FP (weekly limit)", "reduced to 0")
		eq(Panel.weekReset(MON + 3600), NEXT_MON, "resets the next Monday 00:00 UTC")
		eq(Panel.weekReset(NEXT_MON - 1), NEXT_MON, "Sunday night resets in a second")
		eq(Panel.weekReset(NEXT_MON), NEXT_MON + 7 * 86400, "a reset moment points at the next week")
		local function utc(t: number): any
			return os.date("!*t", t)
		end
		eq(Panel.resetText(MON + 3600, utc), "Weekly FP resets Monday 12:00 AM", "UTC device")
		local function alaska(t: number): any
			return os.date("!*t", t - 9 * 3600)
		end
		eq(Panel.resetText(MON + 3600, alaska), "Weekly FP resets Sunday 3:00 PM", "local time zone")
		local function tokyo(t: number): any
			return os.date("!*t", t + 9 * 3600 + 30 * 60)
		end
		eq(Panel.resetText(MON + 3600, tokyo), "Weekly FP resets Monday 9:30 AM", "minutes kept")
	end)

	test("OT-511 the Ashfall Union is counted once", function()
		check(Panel.sharedAllowance(view("western", 100)), "western shares")
		check(Panel.sharedAllowance(view("postapoc", 100)), "postapoc shares")
		check(not Panel.sharedAllowance(view("horror", 100)), "horror has its own")
		-- the server counts both records under one key, so both views carry the same FP left
		local _, counts = Cap.pay(nil, "western", 500, MON)
		local westernLeft, postapocLeft = Cap.remaining(counts, "western", MON), Cap.remaining(counts, "postapoc", MON)
		eq(westernLeft, 100, "western sees its own FP")
		eq(postapocLeft, 100, "postapoc sees the same allowance")
		local western, postapoc = view("western", westernLeft), view("postapoc", postapocLeft)
		eq(Panel.weeklyText(western), "100 of 600 FP left this week (shared by the Ashfall Union)", "western text")
		eq(Panel.weeklyText(postapoc), Panel.weeklyText(western), "postapoc shows the same line")
		eq(select(2, Panel.capPreview(postapoc, 150)), "100 of 150 FP (weekly limit)", "one allowance, not two")
		eq(
			Panel.weeklyText(view("postapoc", 0)),
			"Weekly FP limit reached (shared by the Ashfall Union): sales and claims pay Credits and items only",
			"shared limit text"
		)
	end)

	test("OT-511 the panel shows the weekly line, the reset and the previews", function()
		local src = fs.readFile(PANEL)
		check(string.find(src, "FactionPanel.weeklyText(f)", 1, true) ~= nil, "standing card shows FP left")
		check(string.find(src, "FactionPanel.resetText(os.time())", 1, true) ~= nil, "and the reset time")
		check(string.find(src, "FactionPanel.capPreview(f, cp * count)", 1, true) ~= nil, "sell all preview")
		check(string.find(src, "FactionPanel.capPreview(f, cp)", 1, true) ~= nil, "sell one preview")
		check(string.find(src, "FactionPanel.capPreview(f, fp)", 1, true) ~= nil, "claim preview")
		check(string.find(src, "Credits", 1, true) ~= nil, "Credits wording")
	end)
end
