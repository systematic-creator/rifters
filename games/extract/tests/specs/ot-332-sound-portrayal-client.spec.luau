--!strict
return function(ctx: any)
	local function source(name: string): string
		return ctx.fs.readFile(ctx.GAME .. "/shared/src/client/" .. name .. ".luau")
	end
	local panel = source("FactionPanel")
	local hub = source("HubHud")
	ctx.test("hub buttons and local steps use uploaded sounds", function()
		ctx.check(hub:find("Activated:Connect(FactionPanel.click)", 1, true))
		ctx.check(panel:find('play("ui_click")', 1, true))
		for _, hud in { hub, source("RaidHud") } do
			ctx.check(hud:find("require(script.Parent.PlayerSteps).start()", 1, true))
		end
		local steps = source("PlayerSteps")
		ctx.check(steps:find("Sounds.footsteps_soft", 1, true))
		ctx.check(steps:find("Players.LocalPlayer.Character", 1, true))
		for _, key in { "ui_click", "quest_claimed", "shop_purchase", "footsteps_soft" } do
			ctx.check(ctx.Sounds[key] and ctx.Sounds[key].id ~= nil, key)
		end
	end)
	ctx.test("hub rewards require a pending action and confirming state change", function()
		ctx.check(hub:find("FactionPanel.onState(state, s)", 1, true))
		local logic = assert(panel:match("type Request = .-\nfunction FactionPanel.onState.-\nend"))
		local actions, played, claim = ctx.luau.load([[
			local FactionPanel, played = {}, {}
			local function play(key) table.insert(played,key) end
		]] .. logic .. [[
			return FactionPanel, played, function()
				expect({expires=os.clock()+10, faction="a", quest="daily"})
			end
		]])()
		local function state(coins: number, count: number, claimed: boolean, cp: number)
			return {
				coins = coins,
				stash = { wood = count },
				factions = {
					{ id = "a", cp = cp, quests = { { key = "daily", claimed = claimed } } },
				},
			}
		end
		local initial = state(10, 2, false, 5)
		local done = state(20, 2, true, 7)
		actions.onState(initial, done)
		claim()
		actions.onState(initial, initial)
		actions.onState(initial, done)
		actions.buy(4, nil, nil)
		actions.onState(initial, initial)
		actions.sell("wood")
		actions.onState(initial, done)
		claim()
		ctx.eq(#played, 0)
		actions.onState(initial, done)
		ctx.eq(played[1], "quest_claimed")
		actions.buy(4, nil, nil)
		ctx.eq(#played, 1)
		actions.onState(initial, state(6, 3, false, 5))
		actions.sell("wood")
		actions.onState(initial, state(12, 1, false, 5))
		actions.buy(nil, "a", 3)
		actions.onState(initial, state(10, 3, false, 2))
		ctx.eq(table.concat(played, ","), "quest_claimed,shop_purchase,shop_purchase,shop_purchase")
	end)
end
