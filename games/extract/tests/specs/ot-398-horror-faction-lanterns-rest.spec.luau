--!strict

return function(ctx: any)
	local faction = ctx.loadModule(ctx.SHARED .. "Factions/horror.luau")

	ctx.test("The Lantern Wake booth and Town Regular name Lantern's Rest", function()
		ctx.eq(
			faction.description,
			"Night watchers who keep the lanterns lit in Lantern's Rest. They pay for what the dark leaves behind."
		)
		local function checkCopy(value: any)
			if type(value) == "table" then
				for _, child in value do
					checkCopy(child)
				end
			elseif type(value) == "string" then
				ctx.check(not string.find(value, "Slasher Town", 1, true), value)
			end
		end
		checkCopy(faction)
		for _, quest in faction.quests do
			if quest.id == "town_regular" then
				ctx.eq(quest.text, "Extract from Lantern's Rest 5 times this week.")
				ctx.eq(quest.rotation, "weekly")
				ctx.eq(quest.kind, "survive_raids")
				ctx.eq(quest.count, 5)
				ctx.eq(#quest.maps, 1)
				ctx.eq(quest.maps[1], "slasher_town")
				return
			end
		end
		error("Missing town_regular")
	end)

	ctx.test("Horror faction and quest IDs and rewards stay unchanged", function()
		ctx.eq(faction.id, "horror")
		ctx.eq(faction.homeMap, "slasher_town")
		local expected: { [string]: any } = {
			lost_footage = { coins = 120, cp = 30 },
			porcelain_pieces = { coins = 100, cp = 30 },
			night_shift = { coins = 90, cp = 25 },
			lights_out = { coins = 150, cp = 40 },
			carnival_leftovers = { coins = 60, cp = 35, items = { battery = 2 } },
			posted_bills = { coins = 110, cp = 30 },
			town_regular = { coins = 600, cp = 150 },
			stand_your_ground = { coins = 700, cp = 200, items = { medkit = 1 } },
			the_curator = { coins = 500, cp = 300 },
			keepsakes = { coins = 450, cp = 160 },
			last_order = { coins = 95, cp = 26 },
			back_of_house = { coins = 90, cp = 24 },
			wind_up_delivery = { coins = 150, cp = 40 },
			prize_counter = { coins = 125, cp = 34 },
			night_of_the_masks = { coins = 700, cp = 220 },
			through_the_funhouse = { coins = 440, cp = 160 },
			the_quiet_relic = { coins = 520, cp = 235 },
		}
		local function checkRewards(actual: any, wanted: any, path: string)
			for key, value in wanted do
				if type(value) == "table" then
					checkRewards(actual[key], value, path .. "." .. key)
				else
					ctx.eq(actual[key], value, path .. "." .. key)
				end
			end
			for key in actual do
				ctx.check(wanted[key] ~= nil, path .. " unexpected reward " .. key)
			end
		end
		for _, quest in faction.quests do
			ctx.check(expected[quest.id], "Unexpected or duplicate quest " .. quest.id)
			checkRewards(quest.rewards, expected[quest.id], quest.id)
			expected[quest.id] = nil
		end
		ctx.eq(next(expected), nil, "Missing horror quest")
	end)
end
