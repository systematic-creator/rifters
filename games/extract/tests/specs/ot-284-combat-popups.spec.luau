-- Tests: OT-284 combat popups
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
	local seeded = _ExtractTestCtx.seeded
	local test = _ExtractTestCtx.test

	local PopupRules = loadModule(SHARED .. "PopupRules.luau")

	test("OT-284: crit bounds stay inside the +15% combined damage cap", function()
		eq(PopupRules.CritChance, 0.10, "crit chance is 10%")
		eq(PopupRules.CritMultiplier, 1.5, "crit multiplier is x1.5")
		check(math.abs(PopupRules.expectedUplift() - 0.05) < 1e-9, "expected lift is +5%")
		check(PopupRules.expectedUplift() <= PopupRules.CombinedDamageCap, "inside the cap")
		eq(PopupRules.CombinedDamageCap, 0.15, "combined damage cap is +15% (Bible 3.15)")
		check(PopupRules.isCritRoll(0), "roll 0 crits")
		check(PopupRules.isCritRoll(0.0999), "a roll just under the chance crits")
		check(not PopupRules.isCritRoll(0.10), "a roll at the chance does not crit")
		check(not PopupRules.isCritRoll(0.999), "a high roll does not crit")
		check(not PopupRules.isCritRoll(-0.1), "a negative roll never crits")
		check(not PopupRules.isCritRoll(1), "a roll of 1 never crits")
		check(not PopupRules.isCritRoll(0 / 0), "a NaN roll never crits")
		check(not PopupRules.isCritRoll(math.huge), "an infinite roll never crits")
		check(not PopupRules.isCritRoll("0"), "a non-number roll never crits")
		local rng = seeded(284)
		local crits = 0
		for _ = 1, 2000 do
			if PopupRules.rollCrit(rng) then
				crits += 1
			end
		end
		check(crits > 120 and crits < 290, `seeded crit rate is near 10% (got {crits}/2000)`)
		eq(PopupRules.critDamage(20, false), 20, "a normal hit is unchanged")
		eq(PopupRules.critDamage(20, true), 30, "a crit hit is x1.5")
		eq(PopupRules.critDamage(0, true), 0, "zero base deals zero")
		eq(PopupRules.critDamage(-5, true), 0, "a negative base deals zero")
		eq(PopupRules.critDamage(0 / 0, true), 0, "a NaN base deals zero")
	end)

	test("OT-284: popup text marks crits with a word and XP with +N XP", function()
		eq(PopupRules.damageText(12, false), "12", "a normal damage number")
		eq(PopupRules.damageText(18, true), "CRIT 18", "a crit says CRIT, not colour alone")
		eq(PopupRules.damageText(12.6, false), "13", "damage rounds to whole numbers")
		eq(PopupRules.damageText(0, false), nil, "no popup for zero damage")
		eq(PopupRules.damageText(-3, true), nil, "no popup for negative damage")
		eq(PopupRules.damageText(0 / 0, false), nil, "no popup for NaN damage")
		eq(PopupRules.damageText("12", false), nil, "no popup for non-number damage")
		eq(PopupRules.xpText(50), "+50 XP", "an XP popup")
		eq(PopupRules.xpText(0), nil, "no XP popup for no gain")
		eq(PopupRules.xpText(-1), nil, "no XP popup for a loss")
		eq(PopupRules.xpFromResult({ result = "extracted", value = 120 }), 120, "extraction XP")
		eq(PopupRules.xpFromResult({ result = "dead", value = 120 }), nil, "death gains no XP popup")
		eq(PopupRules.xpFromResult({ result = "mia", value = 120 }), nil, "MIA gains no XP popup")
		eq(PopupRules.xpFromResult({ result = "extracted", value = 0 }), nil, "a valueless extraction")
		eq(PopupRules.xpFromResult(nil), nil, "a malformed result gains nothing")
		local damage, crit = PopupRules.hitFromConfirm({ damage = 30, crit = true })
		eq(damage, 30, "HitConfirm damage is read")
		check(crit, "HitConfirm crit is read")
		local oldDamage, oldCrit = PopupRules.hitFromConfirm({ x = 1, y = 2, z = 3, kind = "mob" })
		eq(oldDamage, nil, "an older payload without damage shows nothing")
		check(not oldCrit, "an older payload is not a crit")
	end)

	test("OT-284: popup caps, merging and the three modes", function()
		eq(PopupRules.normalizeMode("Full"), "Full", "Full mode")
		eq(PopupRules.normalizeMode("Reduced"), "Reduced", "Reduced mode")
		eq(PopupRules.normalizeMode("Off"), "Off", "Off mode")
		eq(PopupRules.normalizeMode(nil), "Full", "no setting defaults to Full")
		eq(PopupRules.normalizeMode("loud"), "Full", "an unknown setting defaults to Full")
		local full = PopupRules.style("Full", false)
		check(full.visible, "Full shows popups")
		eq(full.maxDamage, 3, "Full: at most 3 damage popups (D96)")
		eq(full.maxXp, 2, "Full: at most 2 XP popups (D96)")
		check(full.textSize >= 18 and full.textSize <= 22, "Full damage size is 18 to 22 px (D96)")
		local fullCrit = PopupRules.style("Full", true)
		check(fullCrit.textSize > full.textSize, "crits are larger in Full")
		local reduced = PopupRules.style("Reduced", false)
		check(reduced.visible, "Reduced still shows popups")
		check(reduced.maxDamage < full.maxDamage, "Reduced shows fewer damage popups")
		check(reduced.maxXp < full.maxXp, "Reduced shows fewer XP popups")
		check(reduced.textSize < full.textSize, "Reduced popups are smaller")
		check(PopupRules.style("Reduced", true).textSize > reduced.textSize, "crits are larger in Reduced")
		local off = PopupRules.style("Off", false)
		check(not off.visible, "Off shows no popups")
		eq(off.maxDamage, 0, "Off: no damage popups")
		eq(off.maxXp, 0, "Off: no XP popups")
		check(PopupRules.canShow(2, "Full", "damage"), "a third damage popup may show in Full")
		check(not PopupRules.canShow(3, "Full", "damage"), "a fourth damage popup may not")
		check(PopupRules.canShow(1, "Full", "xp"), "a second XP popup may show in Full")
		check(not PopupRules.canShow(2, "Full", "xp"), "a third XP popup may not")
		check(not PopupRules.canShow(0, "Off", "damage"), "Off shows no damage popup")
		check(not PopupRules.canShow(0, "Off", "xp"), "Off shows no XP popup")
		check(PopupRules.shouldMerge(1.0, 1.3), "hits within 0.3 s merge (D96)")
		check(not PopupRules.shouldMerge(1.0, 1.31), "hits after 0.3 s do not merge")
		check(not PopupRules.shouldMerge(0, 1.0), "no popup yet: nothing to merge into")
		eq(PopupRules.mergedDamage(12, 30), 42, "merged damage adds up")
	end)

	test("OT-284: Melee rolls crits on the server and CombatPopups draws without a new remote", function()
		local melee = fs.readFile(GAME .. "/shared/src/server/Melee.luau")
		check(string.find(melee, 'require(Shared:WaitForChild("PopupRules"))', 1, true) ~= nil, "Melee uses PopupRules")
		check(string.find(melee, "PopupRules.rollCrit(math.random)", 1, true) ~= nil, "the server rolls the crit")
		check(
			string.find(melee, "PopupRules.critDamage(", 1, true) ~= nil,
			"the crit multiplier is applied server-side"
		)
		local _, fires = string.gsub(melee, 'Remotes%.fire%("HitConfirm", player, ', "")
		eq(fires, 1, "still one HitConfirm fire to the swinging player")
		check(string.find(melee, "damage = damage, crit = crit", 1, true) ~= nil, "HitConfirm carries damage and crit")
		local popups = fs.readFile(GAME .. "/shared/src/client/CombatPopups.luau")
		check(string.find(popups, "--!strict", 1, true) == 1, "CombatPopups is strict")
		check(string.find(popups, '"BillboardGui"', 1, true) ~= nil, "damage popups are BillboardGuis at the hit point")
		check(string.find(popups, '"RaidResult"', 1, true) ~= nil, "XP popups come from RaidResult")
		check(
			string.find(popups, "PopupRules.damageText", 1, true) ~= nil,
			"crit text comes from PopupRules (CRIT word)"
		)
		check(string.find(popups, "FireServer", 1, true) == nil, "CombatPopups sends nothing to the server")
		check(string.find(popups, "rbxassetid", 1, true) == nil, "no invented asset ids")
		check(string.find(popups, "Danger", 1, true) == nil, "popups never use the danger (red) colour")
		local hitFx = fs.readFile(GAME .. "/shared/src/client/HitFx.luau")
		check(
			string.find(hitFx, "popups.showHit(data)", 1, true) ~= nil,
			"HitFx passes HitConfirm data to CombatPopups"
		)
		check(string.find(hitFx, "CombatPopups) :: any).start()", 1, true) ~= nil, "HitFx starts CombatPopups")
		check(string.find(hitFx, "pcall(function()", 1, true) ~= nil, "the start is pcall-guarded")
	end)
end
