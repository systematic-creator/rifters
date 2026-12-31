--!strict
-- Hub place entry point. Startup order matters (see tests/run.luau "hub boot"):
--   1. Remotes.init(): the clients' HUD waits on EX_Remotes, so it comes before anything else.
--   2. Early extras: void safety (catches falls while the terrain builds) and the sky.
--   3. Core: the terrain (plaza disc, central chunk, the rest) and the hub content + HubServer.
--   4. Later extras: bridges, Beacon, plaza dressing, island visuals, stage service, the Convergence and
--      the evolved island's visuals (HubEvolved).
--   5. EX_HubReady, always, so the loading screen never hangs.
-- Every step runs in its own pcall: one failing subsystem (a bad property write, a missing
-- module) logs a warning and can never stop the island, the remotes or the rest of the hub
-- from building. Live bug (Dec 4): HubSky wrote workspace.FallenPartsDestroyHeight, which
-- scripts may not do, and the hub never built.
local ServerScriptService = game:GetService("ServerScriptService")

local function step(name: string, fn: () -> ())
	local ok, err = (pcall :: any)(fn)
	if not ok then
		warn(`[Hub] {name} failed: {err}`)
	end
end

step("Remotes", function()
	require(ServerScriptService:WaitForChild("Framework"):WaitForChild("Remotes")).init()
end)

step("HubSafety", function()
	require(script.Parent:WaitForChild("HubSafety")).start()
end)

step("HubSky", function()
	require(script.Parent:WaitForChild("HubSky")).apply()
end)

step("HubTerrain", function()
	require(script.Parent:WaitForChild("HubTerrain")).build()
end)

step("HubServer", function()
	local HubServer = require(ServerScriptService:WaitForChild("Framework"):WaitForChild("HubServer"))
	local HubWorld = require(script.Parent:WaitForChild("HubWorld"))
	HubServer.start(HubWorld.build())
end)

-- OT-467: server-validated Personal Realm entry and return (waits for the Homestead slots).
-- Indexed like HubBlacksmith: a missing module is skipped quietly instead of yielding the boot.
step("PersonalRealmService", function()
	local module = (ServerScriptService:WaitForChild("Framework") :: any).PersonalRealmService
	if module then
		local requireModule: (any) -> any = require :: any
		task.spawn(step, "PersonalRealmService.start", requireModule(module).start)
	end
end)

-- OT-289: the Hub Blacksmith (station, remotes and the server Blacksmith), after HubServer.
-- Indexed like HubDressing: a missing module is skipped quietly instead of yielding the boot.
step("HubBlacksmith", function()
	local module = (script.Parent :: any).HubBlacksmith
	local world = (workspace :: any).HubWorld
	if module and world then
		local requireModule: (any) -> any = require :: any
		local HubBlacksmith = requireModule(module)
		HubBlacksmith.wire(HubBlacksmith.build(world))
	end
end)

step("HubBridges", function()
	require(script.Parent:WaitForChild("HubBridges")).build()
end)

step("HubBeacon", function()
	require(script.Parent:WaitForChild("HubBeacon")).build()
end)

-- OT-103: plaza props. Indexed rather than WaitForChild: a Rojo-built place always has the
-- module, and a missing one is skipped quietly instead of yielding the boot.
step("HubDressing", function()
	local module = (script.Parent :: any).HubDressing
	if module then
		local requireModule: (any) -> any = require :: any
		requireModule(module).build()
	end
end)

step("HubIslands", function()
	require(script.Parent:WaitForChild("HubIslands")).build()
end)

step("HubTornIslands", function()
	local module = (script.Parent :: any).HubTornIslands
	if module then
		local requireModule: (any) -> any = require :: any
		requireModule(module).build()
	end
end)

step("HubStageService", function()
	require(script.Parent:WaitForChild("HubStageService")).start()
end)

step("HubEvolution", function()
	require(ServerScriptService:WaitForChild("Framework"):WaitForChild("HubEvolution")).start()
end)

-- OT-045: the evolved island's visuals, built once when HubEvolution flips HubWorld.Evolved.
step("HubEvolved", function()
	require(script.Parent:WaitForChild("HubEvolved")).start()
end)

workspace:SetAttribute("EX_HubReady", true)
