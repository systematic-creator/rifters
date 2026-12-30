-- Tests: OT-445 all four active skill slots are open from level 1 (D175)
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	local K = loadModule(SHARED .. "ClassKits.luau")

	test("OT-445 every active slot opens at level 1", function()
		eq(#K.SlotLevels, 4, "four active slots")
		for i, at in K.SlotLevels do
			eq(at, 1, `slot {i} opens at level 1`)
		end
		eq(K.slotsOpen(1), 4, "level 1: all four slots")
		for _, level in { 2, 4, 5, 14, 15, 25, 50, 100 } do
			eq(K.slotsOpen(level), 4, `level {level}: four slots`)
		end
	end)

	test("OT-445 every kit's skills are usable at level 1", function()
		local kits = 0
		for id, kit in K.Kits do
			kits += 1
			for slot, skill in kit.skills do
				eq(K.skillAt(kit, slot, 1), skill, `{id}: slot {slot} at level 1`)
			end
			eq(K.skillAt(kit, #kit.skills + 1, 1), nil, `{id}: no skill past the kit`)
		end
		check(kits > 0, "the kits are listed")
		local kit = K.Kits.sexton
		eq(K.skillAt(kit, 2, 1), kit.skills[2], "slot 2 at level 1")
		eq(K.skillAt(kit, 3, 1), kit.skills[3], "slot 3 at level 1")
	end)

	test("OT-445 bad input behaves as before", function()
		eq(K.slotsOpen(0 / 0), 1, "NaN: one slot")
		eq(K.slotsOpen(nil :: any), 1, "no level: one slot")
		eq(K.slotsOpen("5" :: any), 1, "a string: one slot")
		eq(K.slotsOpen(0), 1, "level 0: one slot (never below one)")
		local kit = K.Kits.sexton
		eq(K.skillAt(kit, 2, 0 / 0), nil, "NaN level: slot 2 stays closed")
		eq(K.skillAt(kit, 0, 1), nil, "slot 0")
		eq(K.skillAt(kit, 1.5, 1), nil, "a fractional slot")
		eq(K.skillAt(kit, 5, 1), nil, "no fifth slot")
	end)
end
