-- Tests: killer balance bands
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Combat = _ExtractTestCtx.Combat
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local Weapons = _ExtractTestCtx.Weapons
	local archetypes = _ExtractTestCtx.archetypes
	local check = _ExtractTestCtx.check
	local fs = _ExtractTestCtx.fs
	local killerIds = _ExtractTestCtx.killerIds
	local luau = _ExtractTestCtx.luau
	local test = _ExtractTestCtx.test

	print("killer balance bands")

	local KillerBalance =
		luau.load(fs.readFile(GAME .. "/tools/killer_balance.luau"), { debugName = "killer_balance" })("module")
	local balanceRows: { any } = {}
	for _, id in killerIds do
		table.insert(balanceRows, KillerBalance.metrics(archetypes[id], Weapons, Combat, Config))
	end
	-- The OT-022 proposed numbers are applied (Clown burstTurnRate 120, Doll runSpeed 17,
	-- Masked Slasher sightDark 26), so every archetype is asserted with no exemptions.

	test("killer balance: the report script runs on every archetype", function()
		check(#balanceRows == #killerIds, "a row per killer")
		local text = KillerBalance.report(balanceRows, Config)
		for _, id in killerIds do
			check(string.find(text, "| " .. id .. " |", 1, true) ~= nil, "report lists " .. id)
		end
	end)

	test("killer balance: survivors can outrun and outlast every killer", function()
		for _, r in balanceRows do
			-- at least 2 studs/s slower than a sprint; a burst above sprint needs a turn limit (D17)
			check(r.escapeMargin >= 2, r.id .. ": escape margin at least 2")
			check(
				r.burstMargin == nil or r.burstMargin > 0 or r.hasTurnRate,
				r.id .. ": burst over sprint needs burstTurnRate"
			)
			check(not r.burstClamped, r.id .. ": an ability speed is clamped by the runtime (dead number)")
			check(
				r.sprintDark ~= nil and r.sprintDark <= Config.StaminaMax,
				`{r.id}: one stamina bar must get out of its dark sight range`
			)
		end
	end)

	test("killer balance: attacks are readable and never too fast", function()
		for _, r in balanceRows do
			check(r.hitsToDown >= 2, r.id .. ": at least 2 hits to down a survivor")
			check(r.windup >= 0.35, r.id .. ": wind-up at least 0.35 s")
			check(r.counterplayWindow >= 1.2, r.id .. ": wind-up + recovery at least 1.2 s")
			check(r.dps <= 15, r.id .. ": main attack at most 15 damage per second")
		end
	end)

	test("killer balance: a knockout takes a team effort, a finish takes much more, both are possible", function()
		for _, r in balanceRows do
			check(r.minSwings >= 10 and r.minSwings <= 60, `{r.id}: best weapon needs 10-60 hits (got {r.minSwings})`)
			for w, n in r.weaponsNeeded do
				check(n == nil or n >= 2, `{r.id}: one {w} alone cannot drive it off (D16)`)
			end
			check(r.stunRatio >= 0.08 and r.stunRatio <= 0.2, r.id .. ": stun threshold 8-20% of health")
			-- retreatSeconds is unused since D31 (advisory in the archetype data); no band is asserted.
			check(r.minFinishSwings ~= nil, r.id .. ": some weapon can finish a whole life")
			check(
				r.minFinishSwings ~= nil and r.minFinishSwings > 3 * r.minSwings,
				r.id .. ": finishing takes more than three stage-0 bars of hits"
			)
		end
	end)

	-- Sound coverage (OT-027). See games/extract/docs/audio-plan.md.
end
