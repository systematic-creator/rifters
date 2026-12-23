-- Tests: OT-066 raid HUD geometry
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local UiTheme = _ExtractTestCtx.UiTheme
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test
	local unconstrainedText = _ExtractTestCtx.unconstrainedText

	-- OT-066: geometry is shared by the live raid HUD and the CAS layout.
	test("raid HUD content leaves the jump button, touch actions and move-stick zone free", function()
		local raidInput = loadModule(SHARED .. "InputMode.luau")
		local actions = { "EX_Swing", "EX_Sprint", "EX_Flashlight", "EX_Interact", "EX_Drop", "EX_Bag" }
		for _, viewport in { { 1024, 473 }, { 812, 375 }, { 1280, 720 } } do
			for _, inset in { 0, 36 } do
				local w, h = viewport[1], viewport[2] - inset
				for _, leftHanded in { false, true } do
					for _, scalePair in { { 0.85, 0.8 }, { 1, 1 }, { 1.35, 1.3 } } do
						local buttonScale, hudScale = scalePair[1], raidInput.hudScale(w, h, scalePair[2], false)
						local controls = { raidInput.jumpRect(w, h), raidInput.thumbZone(w, h) }
						for _, button in raidInput.layout(actions, w, h, 0, buttonScale, leftHanded) do
							table.insert(controls, raidInput.rectOf(button))
						end
						local rects = raidInput.raidHudRects(actions, w, h, "touch", buttonScale, leftHanded, hudScale)
						local context = `{w}x{h} left={leftHanded} button={buttonScale} HUD={hudScale}`
						local count = 0
						for name, rect in rects do
							count += 1
							check(rect.w >= 90 and rect.h > 0, name .. " stays visible: " .. context)
							check(
								rect.x >= 0 and rect.y >= 0 and rect.x + rect.w <= w and rect.y + rect.h <= h,
								name .. " fits screen: " .. context
							)
							for _, control in controls do
								check(not raidInput.overlaps(rect, control), name .. " covers a control: " .. context)
							end
						end
						eq(count, 7, "all raid HUD content regions tested")
						check(
							rects.timer.y + rects.timer.h <= rects.status.y,
							"timer and the single status line have separate rows"
						)
						check(
							not raidInput.overlaps(rects.extract, rects.meters),
							"extract countdown stays above meter strip"
						)
						eq(rects.extract.h, 64 * hudScale, "extract frame is 64 UI pixels high")
					end
				end
			end
		end
	end)

	test("OT-080 offer cards map rank, funds, ownership and equipment without spending anything", function()
		local grids = loadModule(SHARED .. "GridLayout.luau")
		local weapon = { cpPrice = 350, locked = true, tier = 3, tierName = "Deputy" }
		local locked = grids.offerState(weapon, 4999)
		eq(locked.mode, "locked", "rank wins over affordability")
		eq(locked.reason, "Needs Deputy", "named rank")
		check(not locked.enabled, "locked detail cannot buy")
		weapon.locked = false
		local short = grids.offerState(weapon, 347)
		eq(short.mode, "unaffordable", "low contribution balance")
		eq(short.reason, "Need 3 more CP", "exact shortfall")
		check(not short.enabled, "shortfall disables Buy")
		check(grids.offerState(weapon, 350).enabled, "exact balance is enough")
		eq(weapon.cpPrice, 350, "presentation does not change the offer")
		local beam = { cpPrice = 150, cosmeticId = "beam_amber", owned = false }
		eq(grids.offerState(beam, 150).action, "Buy", "unowned cosmetic")
		beam.owned = true
		local owned = grids.offerState(beam, 0, "beam_moonsilver")
		eq(owned.mode, "owned", "different beam equipped")
		eq(owned.action, "Equip", "equip without buying again")
		check(owned.enabled, "owned beam needs no balance")
		local equipped = grids.offerState(beam, 0, "beam_amber")
		eq(equipped.action, "Equipped", "selected beam acknowledged")
		check(not equipped.enabled, "equipped already")
		eq(grids.offerState({ price = 30 }, 28).reason, "Need 2 more Credits", "store uses coins")
		check(not grids.offerState({ price = 500, maxed = true }, 5000).enabled, "max bag does not buy")
	end)

	test("OT-080 grid math keeps shop cards inside the phone panel and thumb-sized", function()
		local grids = loadModule(SHARED .. "GridLayout.luau")
		local input = loadModule(SHARED .. "InputMode.luau")
		local phone = input.panelRect({}, 1024, 473, "touch", 1, false)
		for _, userScale in { 0.8, 1, 1.3 } do
			local scale = input.hudScale(1024, 473, userScale, false)
			-- The panel is capped at 420 UI units, with 12 on each side and an 8-unit scroll inset.
			local width = math.min(420, phone.w / scale) - 32
			local single = grids.offerGrid(width, 1, scale, true, UiTheme.SlotGap)
			eq(single.w, grids.offerGrid(width, 4, scale, true, UiTheme.SlotGap).w, "a bag card stays one column wide")
			for _, count in { 1, 4, 8 } do
				local gap = UiTheme.SlotGap
				local grid = grids.offerGrid(width, count, scale, true, gap)
				check(grid.columns >= 1, "has columns")
				check(grid.w * scale >= 64 and grid.h * scale >= 64, "64 physical pixels, above touch minimum")
				check(grid.columns * grid.w + (grid.columns - 1) * gap <= width, "cards and gaps fit the panel")
				local rows = math.ceil(count / grid.columns)
				eq(grid.height, rows * grid.h + (rows - 1) * gap, "scroll reaches last row")
				if count == 4 then
					check(grid.columns > 1, "the faction shop is a grid on a phone")
				end
			end
		end
	end)

	test("OT-080 shop cards use constrained text and themed colours", function()
		local client = GAME .. "/shared/src/client/"
		for _, file in { "FactionPanel", "HubHud" } do
			local src = fs.readFile(client .. file .. ".luau")
			eq(#unconstrainedText(src), 0, file .. " has no uncapped scaled text")
			for _, literal in { "Color3.fromRGB", "Color3.new", "Color3.fromHex", "Color3.fromHSV", "BrickColor.new" } do
				check(
					not string.find(src, literal, 1, true),
					file .. " uses shared colour tokens or the cosmetic swatch"
				)
			end
		end
		local ui = fs.readFile(client .. "Ui.luau")
		local helper = assert(string.match(ui, "function Ui%.offerCard.-\nend\n"), "shop card helper")
		eq(#unconstrainedText(helper), 0, "card helper uses constrained labels and buttons")
	end)
end
