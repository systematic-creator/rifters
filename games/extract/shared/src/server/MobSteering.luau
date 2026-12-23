--!strict
local PathfindingService = game:GetService("PathfindingService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

local MobSteering = {}

type Cache = { path: Path?, waypoints: { PathWaypoint }, index: number, lastPathAt: number, goal: Vector3? }
local cache: { [number]: Cache } = {}
local windowAt = 0
local usedThisWindow = 0

local function resetBudget(now: number)
	if now - windowAt >= 1 then
		windowAt = now
		usedThisWindow = 0
	end
end

function MobSteering.reset()
	table.clear(cache)
	windowAt = 0
	usedThisWindow = 0
end

function MobSteering.stats(now: number): { used: number, budget: number }
	resetBudget(now)
	return { used = usedThisWindow, budget = Config.Mobs.PathBudgetPerSecond }
end

local function lineBlocked(mob: any, goal: Vector3, params: RaycastParams): boolean
	local delta = goal - mob.root.Position
	if delta.Magnitude <= 0.1 then
		return false
	end
	local hit = workspace:Raycast(mob.root.Position, delta, params)
	return hit ~= nil and not hit.Instance:IsDescendantOf(mob.model)
end

local function directGoal(mob: any, goal: Vector3, params: RaycastParams): Vector3
	local delta = goal - mob.root.Position
	if delta.Magnitude <= 0.1 then
		return goal
	end
	-- The one steering ray is deliberately short and forward-facing. A blocked
	-- side is replaced by a tangent vector, so MoveTo still makes progress.
	local forward = delta.Unit * math.min(4, delta.Magnitude)
	local hit = workspace:Raycast(mob.root.Position, forward, params)
	if hit then
		local slide = forward - hit.Normal * forward:Dot(hit.Normal)
		if slide.Magnitude > 0.05 then
			return mob.root.Position + slide.Unit * math.min(4, delta.Magnitude)
		end
	end
	return goal
end

function MobSteering.step(mob: any, goal: Vector3?, speed: number, now: number, rayParams: RaycastParams): boolean
	if not goal or speed <= 0 or mob.dormant or not mob.isAlive() then
		mob.humanoid:MoveTo(mob.root.Position)
		return false
	end
	resetBudget(now)
	local state = cache[mob.uid]
	if not state then
		state = { path = nil, waypoints = {}, index = 1, lastPathAt = -math.huge, goal = nil }
		cache[mob.uid] = state
	end
	local chosen = directGoal(mob, goal, rayParams)
	if lineBlocked(mob, goal, rayParams) and (goal - mob.root.Position).Magnitude <= Config.Mobs.PathNearRadius then
		if now - state.lastPathAt >= 1.5 and usedThisWindow < Config.Mobs.PathBudgetPerSecond then
			usedThisWindow += 1
			state.lastPathAt = now
			state.goal = goal
			state.path = PathfindingService:CreatePath({ AgentRadius = 1.5, AgentHeight = 4, AgentCanJump = false })
			local ok = pcall(function()
				(state.path :: Path):ComputeAsync(mob.root.Position, goal)
			end)
			if ok and (state.path :: Path).Status == Enum.PathStatus.Success then
				state.waypoints = (state.path :: Path):GetWaypoints()
				state.index = math.min(2, #state.waypoints)
			else
				state.waypoints = {}
			end
		end
		local waypoint = state.waypoints[state.index]
		if waypoint then
			if (waypoint.Position - mob.root.Position).Magnitude < 2 then
				state.index += 1
				waypoint = state.waypoints[state.index]
			end
			chosen = if waypoint then waypoint.Position else chosen
		end
	end
	mob.humanoid.WalkSpeed = speed
	mob.humanoid:MoveTo(chosen)
	return true
end

return MobSteering
