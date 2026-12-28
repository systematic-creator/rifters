--!strict
-- Tests: OT-325, the Blacksmith Craft tab names the Smithing level a locked rarity needs
-- (D174 ladder: Common 1, Uncommon 15, Rare 35, Epic 60, Legendary 85). Allowed rows keep
-- their slot and cost text; an unknown rarity keeps the vague "needs more Smithing".
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local check, eq, test = ctx.check, ctx.eq, ctx.test
	local fs = ctx.fs
	local GAME = ctx.GAME

	print("ot-325 blacksmith locked craft level")

	local SkillLevels = ctx.loadModule(ctx.SHARED .. "SkillLevels.luau")
	local ItemDb = ctx.ItemDb
	local P = ctx.loadModule(GAME .. "/shared/src/client/BlacksmithPanel.luau", {
		Color3 = {
			fromRGB = function(r: number, g: number, b: number)
				return { r, g, b }
			end,
		},
		game = {
			GetService = function()
				return {
					WaitForChild = function()
						return {
							WaitForChild = function(_, name: string)
								return name
							end,
						}
					end,
				}
			end,
		},
		require = function(name: string)
			if name == "Controls" then
				return { PanelHints = {} }
			elseif name == "ItemDb" then
				return ItemDb
			elseif name == "SafeArea" then
				return ctx.loadModule(ctx.SHARED .. "SafeArea.luau")
			elseif name == "UiTheme" then
				return { Touch = 44 }
			end
			error("unexpected require " .. tostring(name))
		end,
	})

	local function viewWith(rarity: string, allowed: boolean): any
		return {
			coins = 100000,
			components = {},
			craft = {
				{
					slot = "weapon",
					rarity = rarity,
					allowed = allowed,
					cost = { coins = 600, items = {} },
				},
			},
		}
	end

	test("ot-325: each locked rarity names the Smithing level it needs", function()
		local expected = {
			{ rarity = "common", text = "Common: needs Smithing 1" },
			{ rarity = "uncommon", text = "Uncommon: needs Smithing 15" },
			{ rarity = "rare", text = "Rare: needs Smithing 35" },
			{ rarity = "epic", text = "Epic: needs Smithing 60" },
			{ rarity = "legendary", text = "Legendary: needs Smithing 85" },
		}
		for _, case in expected do
			local rows = P.craftRows(viewWith(case.rarity, false), "weapon")
			eq(#rows, 1, case.rarity .. " gives one craft row")
			eq(P.craftRowText(rows[1], "Weapon"), case.text, case.rarity .. " locked text")
		end
	end)

	test("ot-325: the panel levels match the Smithing rarity ladder", function()
		for _, rung in SkillLevels.RarityLadder do
			eq(P.SmithingLevels[rung.rarity], rung.level, rung.rarity .. " Smithing level")
		end
	end)

	test("ot-325: an unknown rarity keeps the vague locked text", function()
		local rows = P.craftRows(viewWith("mythic", false), "weapon")
		eq(#rows, 1, "unknown rarity gives one craft row")
		eq(P.craftRowText(rows[1], "Weapon"), "mythic: needs more Smithing", "unknown rarity fallback")
		eq(
			P.craftRowText({ label = "Mythic", rarity = "mythic", allowed = false, cost = "" }, "Weapon"),
			"Mythic: needs more Smithing",
			"unknown rarity fallback from a row"
		)
	end)

	test("ot-325: allowed rows keep their slot and cost text", function()
		local rows = P.craftRows(viewWith("common", true), "weapon")
		eq(#rows, 1, "allowed rarity gives one craft row")
		eq(P.craftRowText(rows[1], "Weapon"), "Common Weapon: 600 C", "allowed text")
		eq(
			P.craftRowText(
				{ label = "Uncommon", rarity = "uncommon", allowed = true, cost = "1,500 C + 10 Scrap Metal" },
				"Armor"
			),
			"Uncommon Armor: 1,500 C + 10 Scrap Metal",
			"allowed text with components"
		)
		check(rows[1].allowed and rows[1].affordable, "allowed row stays affordable")
	end)

	test("ot-325: the craft tab renders rows through the helper", function()
		local src = fs.readFile(GAME .. "/shared/src/client/BlacksmithPanel.luau")
		check(
			string.find(src, "BlacksmithPanel.craftRowText(row", 1, true) ~= nil,
			"craft rows render through craftRowText"
		)
		check(string.find(src, "needs Smithing", 1, true) ~= nil, "locked text names Smithing")
	end)
end
