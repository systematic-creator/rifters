--!strict
return function(ctx: any)
	local rules = ctx.loadModule(ctx.SHARED .. "ContractBoardRules.luau")
	local eq = ctx.eq
	local pool: { any } = {}
	for i = 1, 30 do
		table.insert(pool, { id = tostring(i), region = if i % 2 == 0 then "a" else "b", kind = "scavenge", count = 4 })
	end

	ctx.test("Contract board changes at midnight, 06, 12 and 18 UTC", function()
		for p = 4, 7 do
			eq(rules.period(p * 21600 - 1), p - 1)
			eq(rules.period(p * 21600), p)
		end
	end)

	ctx.test("Board order is shared across servers and independent of pool order", function()
		local reversed = {}
		for i = #pool, 1, -1 do
			table.insert(reversed, pool[i])
		end
		local first = rules.board(123, pool)
		local second = rules.board(123, reversed)
		local nextBoard = rules.board(124, pool)
		local changed = false
		for i, row in first.listings do
			eq(row.id, second.listings[i].id)
			eq(row.rarity, second.listings[i].rarity)
			changed = changed or row.task.id ~= nextBoard.listings[i].task.id
		end
		eq(changed, true)
		eq(pool[1].id, "1")
		eq(pool[1].count, 4)
	end)

	ctx.test(
		"Board slots scale risk, counts and provisional rewards with a legendary every eight periods or sooner",
		function()
			local expected: { [string]: { any } } = {
				common = { "Low", 4, 20, 35, 2, 4, 8, 12 },
				uncommon = { "Moderate", 6, 35, 55, 4, 6, 12, 18 },
				rare = { "High", 8, 55, 90, 6, 9, 18, 28 },
				epic = { "Severe", 10, 90, 140, 8, 12, 28, 40 },
				legendary = { "Extreme", 12, 140, 200, 10, 15, 40, 60 },
			}
			local gap, longest = 0, 0
			for p = 1, 256 do
				local rows = rules.board(p, pool).listings
				eq(#rows, 10)
				for i, row in rows do
					if i <= 9 then
						eq(row.rarity, if i <= 4 then "common" elseif i <= 7 then "uncommon" else "rare")
					else
						eq(row.rarity == "epic" or row.rarity == "legendary", true)
						gap = if row.rarity == "legendary" then 0 else gap + 1
						longest = math.max(longest, gap)
					end
					local r = row.rewards
					local actual = {
						row.risk,
						row.task.count,
						r.credits.min,
						r.credits.max,
						r.materials.min,
						r.materials.max,
						r.fp.min,
						r.fp.max,
					}
					for j, value in expected[row.rarity] do
						eq(actual[j], value)
					end
				end
			end
			eq(longest, 7)
		end
	)

	ctx.test("Contract view preserves reachable rows and fills from distinct reachable reserves", function()
		local board = rules.board(42, pool)
		local rows = rules.view(board, { a = true })
		eq(#rows, 10)
		local seen: { [string]: boolean } = {}
		for i, row in rows do
			eq(row.task.region, "a")
			eq(seen[row.id], nil)
			seen[row.id] = true
			local original = board.listings[i]
			eq(row.rarity, original.rarity)
			if original.task.region == "a" then
				eq(row.id, original.id)
			end
		end
		eq(#rules.view(board, {}), 0)
		eq(#rules.view(board, { a = true, b = true }), 10)
	end)

	ctx.test("Contract caps clamp both ends and acceptance history survives release", function()
		local rows = rules.board(2, pool, { MaxRewardCoins = 30, MaxRewardCp = 5 }).listings
		eq(rows[1].rewards.credits.min, 20)
		eq(rows[1].rewards.credits.max, 30)
		eq(rows[10].rewards.credits.min, 30)
		eq(rows[10].rewards.credits.max, 30)
		eq(rows[10].rewards.fp.min, 5)
		eq(rows[10].rewards.fp.max, 5)
		local row = rules.board(2, { pool[1] }).listings[1]
		local accepted = { [row.id] = true }
		eq(rules.canAccept(row, 2, {}), true)
		eq(rules.canAccept(row, 3, {}), false)
		eq(rules.canAccept(row, 0, accepted), false)
		eq(rules.canAccept(rules.board(3, { pool[1] }).listings[1], 0, accepted), true)
	end)
end
