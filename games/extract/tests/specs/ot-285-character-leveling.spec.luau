--!strict
return function(ctx: any)
	local test, eq = ctx.test, ctx.eq
	local curve = ctx.loadModule(ctx.SHARED .. "LevelCurve.luau")
	local deps = table.clone(ctx.stashDeps)
	deps.LevelCurve = curve
	deps.Cosmetics = ctx.Cosmetics
	deps.LastDrop = ctx.loadModule(ctx.SHARED .. "LastDrop.luau")
	local stash = ctx.loadModule(ctx.SHARED .. "Stash.luau", {
		script = { Parent = deps },
		require = function(module: any)
			return module
		end,
	})

	test("ot-285: D38 cumulative XP and every boundary", function()
		eq(curve.total(10), 5137, "10")
		eq(curve.total(25), 41374, "25")
		eq(curve.total(50), 194435, "50")
		local xp = 0
		for level = 1, 49 do
			eq(stash.level(xp), level, "threshold")
			eq(curve.progress(xp), 0, "reset")
			xp += math.round(80 * level ^ 1.2)
			eq(stash.level(xp - 1), level, "one short")
		end
		eq(stash.level(xp), 50, "live cap")
		eq(curve.progress(40), 0.5, "halfway")
		eq(curve.progress(-1), 0, "negative")
		eq(curve.progress(xp), 1, "full at cap")
	end)

	test("ot-285: old profiles retain lifetime XP and Credits", function()
		for xp, level in { [5137] = 10, [250000] = 50 } do
			local profile = stash.sanitize({ version = 9, xp = xp, coins = 321 }, ctx.ItemDb, ctx.Config)
			eq(profile.xp, xp, "saved XP")
			eq(profile.coins, 321, "Credits")
			eq(stash.level(profile.xp), level, "derived level")
		end
	end)

	test("ot-285: class and free points count earned levels", function()
		eq(curve.statPoints(1, 2).total, 0, "new character")
		for rate = 2, 3 do
			local points = curve.statPoints(10, rate)
			eq(points.free, 9, "one free per gain")
			eq(points.automatic, 9 * (rate - 1), "class allocation")
			eq(points.total, 9 * rate, "total")
		end
	end)

	test("ot-285: only rises show the banner and a stale timer cannot hide a newer rise", function()
		local env = table.clone(ctx.buildEnv)
		local label: any = {}
		local timers: { () -> () } = {}
		env.script = { Parent = { Ui = "Ui" } }
		env.require = function()
			return {
				Colors = {},
				chip = function(_, _, _, props)
					label = props
					label.Parent = true
					return label
				end,
			}
		end
		env.task = {
			delay = function(seconds, callback)
				eq(seconds, 1.2, "duration")
				table.insert(timers, callback)
			end,
		}
		local banner = ctx.loadModule(ctx.GAME .. "/shared/src/client/LevelBanner.luau", env)
		local update = banner.start({}, 0)
		update(3)
		update(3)
		eq(label.Visible, false, "first snapshot and repeat")
		update(4)
		update(6)
		update(6)
		eq(#timers, 2, "only rises")
		timers[1]()
		eq(label.Visible, true, "newer banner stays")
		eq(label.Text, "Level up!  LV 6", "latest level")
		timers[2]()
		eq(label.Visible, false, "expired")
		update(5)
		eq(label.Visible, false, "decrease")
	end)
end
