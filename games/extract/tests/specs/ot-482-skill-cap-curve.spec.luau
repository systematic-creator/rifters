-- Tests: OT-482 skill cap 100 and one smooth curve for all six skills (spec 04 section 5,
-- D196, D335, D343), with the one-time, versioned conversion of saved skill XP on load.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local S = ctx.loadModule(ctx.SHARED .. "SkillLevels.luau")
	local Config = ctx.Config
	local ItemDb = ctx.ItemDb
	-- Stash as Roblox loads it: script.Parent also holds SkillLevels. (The shared harness copy
	-- stubs only its v5 dependencies, so it leaves skill XP alone and writes no curve.)
	local deps = {
		Config = Config,
		ItemDb = ItemDb,
		Weapons = ctx.loadModule(ctx.SHARED .. "Weapons.luau"),
		WeaponAffix = ctx.loadModule(ctx.SHARED .. "WeaponAffix.luau"),
		SkillLevels = S,
	}
	local Stash = ctx.loadModule(ctx.SHARED .. "Stash.luau", {
		script = {
			Parent = {
				Config = "Config",
				ItemDb = "ItemDb",
				Weapons = "Weapons",
				WeaponAffix = "WeaponAffix",
				SkillLevels = "SkillLevels",
			},
		},
		require = function(name: string): any
			return deps[name] or error("Stash requires an unknown module " .. tostring(name))
		end,
	})
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test

	print("ot-482 skill cap and curve")

	-- the original cap-50 curve, for building old saves
	local legacy = { 0 }
	for level = 1, 49 do
		legacy[level + 1] = legacy[level] + math.floor((level + 300 * 2 ^ (level / 7)) / 4)
	end

	local function load(raw: any): any
		return Stash.sanitize(raw, ItemDb, Config)
	end
	local function oldProfile(skills: { [string]: number }): any
		local p = Stash.defaultProfile(Config)
		p.skills = skills
		p.skillCurve = nil -- a record saved before OT-482 has no curve field
		return p
	end

	test("OT-482 all six skills cap at 100 on the D343 curve", function()
		eq(S.Cap, 100, "skill cap")
		eq(#S.Ids, 6, "six skills")
		for level, xp in { [15] = 3061, [35] = 12879, [50] = 29217, [60] = 48460, [85] = 162007, [100] = 328380 } do
			eq(S.total(level), xp, "cumulative XP at " .. level)
		end
		eq(S.MaxXp, 328380, "max XP")
		eq(S.level(S.MaxXp), 100, "max XP is level 100")
		eq(S.level(S.MaxXp * 10), 100, "never past the cap")
	end)

	test("OT-482 the cost per level follows one formula and never decreases", function()
		local previous = 0
		for level = 1, 99 do
			local cost = S.total(level + 1) - S.total(level)
			eq(cost, math.floor(159.33 * 1.0475 ^ (level - 1)), "cost " .. level)
			check(cost >= previous, "the cost never decreases at " .. level)
			previous = cost
		end
		-- the old D336 drop (9,612 then 286 around level 50) is gone
		check(S.total(51) - S.total(50) >= S.total(50) - S.total(49), "no drop after 50")
	end)

	test("OT-482 conversion keeps each level and the progress fraction (rounded down)", function()
		for level = 1, 49 do
			local cost = legacy[level + 1] - legacy[level]
			for _, earned in { 0, 1, math.floor(cost / 2), cost - 1 } do
				local skills = S.migrateSkills({ combat = legacy[level] + earned }, nil)
				eq(S.level(skills.combat), level, `level {level} kept`)
				local step = S.total(level + 1) - S.total(level)
				eq(skills.combat - S.total(level), math.floor(earned * step / cost), `progress at {level}`)
				check(S.progress(skills.combat) <= earned / cost + 1e-9, "the fraction never rises")
			end
		end
		-- a skill at the old cap stays at 50 with no progress (the old curve stored none)
		for _, xp in { legacy[50], legacy[50] + 12345, 1e9 } do
			local skills = S.migrateSkills({ smithing = xp }, nil)
			eq(skills.smithing, S.total(50), "the old cap stays at 50: " .. xp)
		end
		-- a record already on this curve, or a newer one, is never converted again
		local same, v = S.migrateSkills({ combat = 5000 }, S.CurveVersion)
		eq(same.combat, 5000, "already converted")
		eq(v, S.CurveVersion, "same curve")
		local newer, v2 = S.migrateSkills({ combat = 5000 }, S.CurveVersion + 1)
		eq(newer.combat, 5000, "a newer curve is kept")
		eq(v2, S.CurveVersion + 1, "never lowered")
	end)

	test("OT-482 an old saved profile converts once on load and keeps unknown skills", function()
		local old = oldProfile({
			combat = legacy[20] + 100,
			salvaging = legacy[15],
			foraging = legacy[35],
			smithing = legacy[50],
			alchemy = 0,
			stealth = legacy[49] + 1,
			future_skill = 777, -- from a newer build: kept as it is
		})
		old.coins = 4242
		local loaded = load(old)
		eq(loaded.skillCurve, S.CurveVersion, "the curve version is written with the converted XP")
		eq(S.level(loaded.skills.combat), 20, "combat keeps 20")
		eq(loaded.skills.salvaging, S.total(15), "salvaging keeps 15")
		eq(loaded.skills.foraging, S.total(35), "foraging keeps 35")
		eq(loaded.skills.smithing, S.total(50), "smithing at the old cap stays 50")
		eq(loaded.skills.alchemy, 0, "level 1 stays 1")
		eq(S.level(loaded.skills.stealth), 49, "stealth keeps 49")
		eq(loaded.skills.future_skill, 777, "unknown skills survive")
		eq(loaded.coins, 4242, "the rest of the profile loads normally")
		eq(loaded.version, Stash.Version, "the profile version is unchanged")

		-- saving and reloading does not convert again
		local again = load(load(loaded))
		for id, xp in loaded.skills do
			eq(again.skills[id], xp, "reload keeps " .. id)
		end
		eq(again.skillCurve, S.CurveVersion, "still on the curve")

		-- an old record without a skills block loads empty, on the new curve
		local bare = oldProfile({})
		bare.skills = nil
		local fresh = load(bare)
		eq(next(fresh.skills), nil, "no skills")
		eq(fresh.skillCurve, S.CurveVersion, "and the new curve")
	end)

	test("OT-482 new profiles start on the new curve; newer and bad curve fields", function()
		local p = Stash.defaultProfile(Config)
		eq(p.skillCurve, S.CurveVersion, "a new profile starts on the new curve")
		p.skills = { combat = S.total(60) }
		local reloaded = load(load(p))
		eq(reloaded.skills.combat, S.total(60), "new-curve XP is never converted")
		eq(S.level(reloaded.skills.combat), 60, "level 60 kept")

		-- a record from a newer build keeps its curve and its XP
		local newer = Stash.defaultProfile(Config)
		newer.skillCurve = S.CurveVersion + 3
		newer.skills = { combat = 1234 }
		local kept = load(newer)
		eq(kept.skillCurve, S.CurveVersion + 3, "a newer curve version is never lowered")
		eq(kept.skills.combat, 1234, "and its XP is not converted")

		-- a malformed curve field is an old record (converted once, then marked)
		for _, bad in { "1", 0, -1, 0.5, 0 / 0, true, {} } do
			local r = oldProfile({ combat = legacy[10] })
			r.skillCurve = bad
			local out = load(r)
			eq(out.skillCurve, S.CurveVersion, "bad curve field: " .. tostring(bad))
			eq(out.skills.combat, S.total(10), "converted: " .. tostring(bad))
		end
		-- a loader without SkillLevels changes nothing and marks nothing, so the record
		-- still converts on its next real load
		local plain = ctx.Stash.sanitize(oldProfile({ combat = legacy[10] }), ItemDb, Config)
		eq(plain.skills.combat, legacy[10], "no curve module: XP untouched")
		eq(plain.skillCurve, nil, "and no curve written")
		eq(load(plain).skills.combat, S.total(10), "the next real load converts it")
		eq(Stash.skillCurveOf(nil), 0, "missing is the cap-50 curve")
		eq(Stash.skillCurveOf(2), 2, "a whole number is kept")
	end)
end
