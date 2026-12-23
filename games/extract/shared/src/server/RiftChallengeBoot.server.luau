--!strict
-- Starts the optional Rift Challenges (OT-299, D173) in raid places. This Script lives in
-- shared/src/server, which every place mounts as ServerScriptService.Framework, the hub
-- included. A raid place also mounts its map as ServerScriptService.Map (with its Manifest)
-- and builds workspace.Map; the hub has neither, so there this script returns at once.
-- Guarded so a failure can never take the raid down.
local ServerScriptService = game:GetService("ServerScriptService")

local mapFolder = ServerScriptService:FindFirstChild("Map")
local manifestModule = if mapFolder then mapFolder:FindFirstChild("Manifest") else nil
if not manifestModule or not manifestModule:IsA("ModuleScript") then
	return -- the hub (or a place without a map): no Rift Challenges
end

local ok, err = pcall(function()
	local manifest = (require :: any)(manifestModule)
	local world = workspace:WaitForChild("Map", 120)
	if not world then
		error("the map was never built")
	end
	require(script.Parent:WaitForChild("RiftChallengeServer")).start(manifest, world)
end)
if not ok then
	warn(`[EX] rift challenges failed: {err}`)
end
