--!strict
local Behavior = {}

local function flat(a: Vector3, b: Vector3): Vector3
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z)
end

function Behavior.think(brain: any, percept: any, intent: any, params: any): any
	local trigger = if type(params.triggerRange) == "number" then params.triggerRange else 8
	local retreatUntil = brain.retreatUntil or -math.huge
	if percept.now < retreatUntil then
		local target = brain.lastSeenPos or percept.home
		local d = flat(percept.pos, target)
		local goal = if d.Magnitude > 0.01
			then percept.pos + d.Unit * (params.retreatDistance or 20)
			else percept.pos + Vector3.new(20, 0, 0)
		return {
			state = "flee",
			moveTo = goal,
			speed = brain.mob.stats.fleeSpeed,
			faceTo = goal,
			targetId = brain.targetId,
			attack = nil,
		}
	end
	if brain.lastSeenPos and flat(percept.pos, brain.lastSeenPos).Magnitude > trigger then
		return {
			state = "idle",
			moveTo = nil,
			speed = 0,
			faceTo = brain.lastSeenPos,
			targetId = brain.targetId,
			attack = nil,
		}
	end
	return intent
end

function Behavior.onAttackLanded(brain: any, percept: any, attack: any, _result: any): ()
	if attack then
		brain.retreatUntil = percept.now + (brain.mob.behavior.params.rearmSeconds or 6)
		brain.targetId = nil
		brain.lastSeenPos = nil
	end
end

return Behavior
