--!strict
-- Tests: container search noise Searching reactions (spec 06 section 22.4).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local Rules = ctx.loadModule(ctx.SHARED .. "SearchReactionRules.luau")
	local test, check, eq = ctx.test, ctx.check, ctx.eq

	local function pos(x: number, z: number?): any
		return { x = x, z = z or 0 }
	end

	local function noise(x: number, radius: number, normalRadius: number, now: number?): any
		return { position = pos(x), radius = radius, normalRadius = normalRadius, now = now or 100 }
	end

	local function mob(id: string, kind: string, x: number, extra: any?): any
		local m: any = {
			id = id,
			kind = kind,
			position = pos(x),
			home = pos(0),
			leash = 100,
			fighting = false,
		}
		if extra then
			for k, v in extra do
				m[k] = v
			end
		end
		return m
	end

	local function boss(id: string, kind: string, x: number, extra: any?): any
		local b: any = mob(id, kind, x, extra)
		-- By default the arena is centred on home and covers the test area.
		if b.arena == nil and b.arenaCenter == nil then
			b.arena = { center = pos(0), radius = 100 }
		end
		return b
	end

	local function joined(ids: any): string
		return table.concat(ids, ",")
	end

	test("search reaction: regular mob hears within the final radius, not beyond it", function()
		local n = noise(0, 20, 20)
		eq(joined(Rules.chooseListeners(n, { mob("near", "mob", 20) })), "near", "at the radius edge")
		eq(joined(Rules.chooseListeners(n, { mob("far", "mob", 21) })), "", "beyond the radius")
	end)

	test("search reaction: elite chosen within 50% of the normal radius and not beyond it", function()
		-- A loud search: final radius 40, normal radius 40, so elites hear within 20.
		local n = noise(0, 40, 40)
		eq(joined(Rules.chooseListeners(n, { mob("elite_in", "elite", 20) })), "elite_in", "elite at 50%")
		eq(joined(Rules.chooseListeners(n, { mob("elite_out", "elite", 21) })), "", "elite beyond 50%")
		-- A mob at the same distance still hears through the full final radius.
		eq(joined(Rules.chooseListeners(n, { mob("plain", "mob", 30) })), "plain", "mob uses the final radius")
		-- The elite limit follows the normal radius, not the amplified final radius.
		local loud = noise(0, 100, 40)
		eq(joined(Rules.chooseListeners(loud, { mob("elite_loud", "elite", 25) })), "", "elite ignores amplification")
	end)

	test("search reaction: elite counts toward the 3-searcher cap and searches like a regular mob", function()
		local n = noise(0, 40, 40)
		local mobs = {
			mob("elite_near", "elite", 5),
			mob("mob_a", "mob", 10),
			mob("mob_b", "mob", 15),
			mob("mob_c", "mob", 18),
		}
		local picked = Rules.chooseListeners(n, mobs)
		eq(#picked, 3, "elite plus mobs capped at 3")
		eq(joined(picked), "elite_near,mob_a,mob_b", "elite is one of the 3 nearest")
		-- An elite in Searching runs the same walk, look, return, done phases.
		local state = Rules.new(pos(0), pos(5), 0)
		eq(Rules.step(state, 0, false, false), "walk", "elite walk")
		eq(Rules.step(state, 1, true, false), "look", "elite look")
		eq(Rules.step(state, 9, false, false), "return", "elite return after 8 s")
		eq(Rules.step(state, 10, true, false), "done", "elite done")
	end)

	test("search reaction: at most 3 nearest mobs react, nearest first", function()
		local n = noise(0, 60, 60)
		local mobs = {
			mob("fifth", "mob", 50),
			mob("second", "mob", 10),
			mob("fourth", "mob", 30),
			mob("first", "mob", 5),
			mob("third", "mob", 20),
		}
		eq(joined(Rules.chooseListeners(n, mobs)), "first,second,third", "3 nearest in distance order")
	end)

	test("search reaction: fighting, out-of-radius and beyond-leash mobs are skipped", function()
		local n = noise(0, 20, 20)
		eq(joined(Rules.chooseListeners(n, { mob("busy", "mob", 5, { fighting = true }) })), "", "fighting mob")
		eq(joined(Rules.chooseListeners(n, { mob("far", "mob", 25) })), "", "out of radius")
		-- The noise is 30 studs from this mob's home, past its 20-stud leash.
		local leashed = mob("leashed", "mob", 5, { home = pos(30), leash = 20 })
		eq(joined(Rules.chooseListeners(n, { leashed })), "", "noise beyond leash of home")
		-- Boss tiers never come from the mob listener list.
		eq(joined(Rules.chooseListeners(n, { mob("bossy", "boss", 5) })), "", "boss excluded")
		eq(joined(Rules.chooseListeners(n, { mob("odd", "prop", 5) })), "", "unknown kind excluded")
	end)

	test("search reaction: 6 s ignore window after the last search reaction", function()
		local n = noise(0, 20, 20, 100)
		eq(joined(Rules.chooseListeners(n, { mob("recent", "mob", 5, { lastSearchReactAt = 95 }) })), "", "5 s ago")
		eq(joined(Rules.chooseListeners(n, { mob("ready", "mob", 5, { lastSearchReactAt = 94 }) })), "ready", "6 s ago")
		eq(joined(Rules.chooseListeners(n, { mob("fresh", "mob", 5) })), "fresh", "never reacted")
	end)

	test("search reaction: bosses react only within 50% and inside their arena, separately from the cap", function()
		local n = noise(0, 40, 40)
		for _, kind in { "boss", "quest_boss", "region_boss" } do
			eq(joined(Rules.chooseBossListeners(n, { boss("b_in", kind, 20) })), "b_in", kind .. " at 50%")
			eq(joined(Rules.chooseBossListeners(n, { boss("b_out", kind, 21) })), "", kind .. " beyond 50%")
		end
		-- Noise outside the arena does not pull the boss, even when the boss is close.
		local outside = boss("b_arena", "boss", 5, { arena = { center = pos(60), radius = 10 } })
		eq(joined(Rules.chooseBossListeners(n, { outside })), "", "noise outside the arena")
		-- Without arena data the leash of home decides, and the boss never leaves it.
		local leashed = boss("b_leash", "region_boss", 5, { arena = false, home = pos(30), leash = 20 })
		leashed.arena = nil
		eq(joined(Rules.chooseBossListeners(n, { leashed })), "", "noise beyond the boss leash")
		local inLeash = boss("b_home", "quest_boss", 5, { home = pos(10), leash = 20 })
		inLeash.arena = nil
		eq(joined(Rules.chooseBossListeners(n, { inLeash })), "b_home", "noise inside the boss leash")
		-- Four bosses can all react: bosses do not count toward the 3-searcher cap.
		local bosses = {
			boss("boss_1", "boss", 5),
			boss("boss_2", "quest_boss", 8),
			boss("boss_3", "region_boss", 12),
			boss("boss_4", "boss", 18),
		}
		eq(joined(Rules.chooseBossListeners(n, bosses)), "boss_1,boss_2,boss_3,boss_4", "bosses uncapped")
		-- The same noise still caps mobs and elites at 3.
		local mobs = { mob("m1", "mob", 5), mob("m2", "elite", 8), mob("m3", "mob", 12), mob("m4", "mob", 18) }
		eq(#Rules.chooseListeners(n, mobs), 3, "mob cap unchanged by bosses")
		-- Elites and mobs never come from the boss list.
		eq(
			joined(Rules.chooseBossListeners(n, { boss("e", "elite", 5), boss("m", "mob", 5) })),
			"",
			"non-boss excluded"
		)
	end)

	test("search reaction: walk, look 8 s, return, done in order", function()
		eq(Rules.MaxSearchers, 3, "searcher cap")
		eq(Rules.LookSeconds, 8, "look duration")
		eq(Rules.ReactCooldownSeconds, 6, "ignore window")
		local state = Rules.new(pos(10), pos(0), 100)
		eq(state.phase, "walk", "starts walking to the noise")
		eq(Rules.step(state, 101, false, false), "walk", "still walking before arrival")
		eq(Rules.step(state, 102, true, false), "look", "looks on arrival")
		eq(Rules.step(state, 109, false, false), "look", "still looking at 7 s")
		eq(Rules.step(state, 110, false, false), "return", "returns after 8 s")
		eq(Rules.step(state, 111, false, false), "return", "still returning before its post")
		eq(Rules.step(state, 112, true, false), "done", "done at its post")
		eq(Rules.step(state, 113, false, false), "done", "stays done")
	end)

	test("search reaction: spotted hands over from any Searching phase", function()
		for _, phase in { "walk", "look", "return" } do
			local state = Rules.new(pos(10), pos(0), 0)
			state.phase = phase
			if phase == "look" then
				state.lookStartedAt = 0
				state.lookUntil = 8
			end
			eq(Rules.step(state, 1, false, true), "spotted", "spotted in " .. phase)
			eq(state.phase, "spotted", "state records spotted in " .. phase)
			check(not Rules.isUnaware(state), "not unaware once spotted in " .. phase)
		end
	end)

	test("search reaction: unaware only while Searching and not spotted", function()
		local state = Rules.new(pos(10), pos(0), 0)
		check(Rules.isUnaware(state), "unaware while walking")
		Rules.step(state, 1, true, false)
		check(Rules.isUnaware(state), "unaware while looking")
		Rules.step(state, 9, false, false)
		check(Rules.isUnaware(state), "unaware while returning")
		Rules.step(state, 10, true, false)
		check(not Rules.isUnaware(state), "not unaware when done")
		local spotted = Rules.new(pos(10), pos(0), 0)
		Rules.step(spotted, 0, false, true)
		check(not Rules.isUnaware(spotted), "not unaware when spotted")
		check(not Rules.isUnaware(nil), "no state is not unaware")
		check(not Rules.isUnaware({ phase = "done" }), "done state is not unaware")
	end)
end
