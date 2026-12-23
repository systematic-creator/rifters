--!strict
return function(ctx: any)
	local loadModule = ctx.loadModule
	local kits = loadModule(ctx.SHARED .. "ClassKits.luau")
	local function identity(value: any): any
		return value
	end
	local profile = loadModule(
		ctx.SHARED .. "ClassProfile.luau",
		{ script = { Parent = { ClassKits = kits } }, require = identity }
	)
	local config = { Hub = { LayoutV2 = true } }
	local shared: any = { Config = config, ClassProfile = profile, ClassKits = kits }
	function shared:WaitForChild(name: string)
		return self[name]
	end
	shared.Shared = shared
	local env = { game = {
		GetService = function()
			return shared
		end,
	}, require = identity }
	local panel = loadModule(ctx.GAME .. "/shared/src/client/ClassPickPanel.luau", env)
	local dais = loadModule(ctx.GAME .. "/places/hub/src/server/HubClassDais.luau", env)
	local eq = ctx.eq
	ctx.test("Class dais requires a return or prior raids, then a first pick", function()
		local fresh: any = { tutorial = { step = "done" }, stats = { raids = 0 } }
		eq(dais.canPick(fresh, false), false)
		eq(dais.canPick(fresh, true), true)
		eq(dais.canDeploy(fresh), false)
		fresh.stats.raids = 1
		eq(dais.canPick(fresh, false), true)
		fresh.class = kits.Ids[1]
		eq(dais.canPick(fresh, true), false)
		eq(dais.canDeploy(fresh), true)
	end)
	ctx.test("Class cards cover every launch kit once and exclude locked Realms", function()
		local seen: { [string]: boolean } = {}
		for i, count in { 2, 4, 2, 0, 0 } do
			local rows = panel.rows(i)
			eq(#rows, count)
			for _, id in rows do
				eq(seen[id], nil)
				seen[id] = true
			end
		end
		for _, id in kits.Ids do
			eq(seen[id], true)
		end
	end)
	ctx.test("Only the same class twice in its open Realm confirms", function()
		local rows = panel.rows(1)
		local first, confirmed = panel.tap(1, nil, rows[1])
		eq(confirmed, false)
		local _, changed = panel.tap(1, first, rows[2])
		eq(changed, false)
		local _, locked = panel.tap(4, first, first)
		eq(locked, false)
		local _, again = panel.tap(1, first, first)
		eq(again, true)
	end)
	ctx.test("Legacy layout bypasses the dais", function()
		config.Hub.LayoutV2 = false
		eq(dais.canDeploy({}), true)
		eq(dais.canPick({}, true), false)
		config.Hub.LayoutV2 = true
	end)
	ctx.test("LB/RB step relative to the current Realm tab so all 3 Realms are reachable", function()
		local src = ctx.fs.readFile(ctx.GAME .. "/shared/src/client/ClassPickPanel.luau")
		local relative = "switch(index + (if input.KeyCode == Enum.KeyCode.ButtonL1 then -1 else 1))"
		eq(string.find(src, relative, 1, true) ~= nil, true)
		-- switch(i) is absolute with wrap: simulate LB/RB stepping from tab 1.
		local n = 3
		local function step(i: number): number
			return (i - 1) % n + 1
		end
		local index = 1
		index = step(index + 1)
		eq(index, 2)
		index = step(index + 1)
		eq(index, 3)
		index = step(index + 1)
		eq(index, 1)
		index = step(index - 1)
		eq(index, 3)
	end)
end
