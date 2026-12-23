--!strict
local Behavior = {}

local function flat(a: Vector3, b: Vector3): Vector3
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z)
end

function Behavior.think(brain: any, percept: any, intent: any, params: any): any
	local giveUp = if type(params.giveUpSeconds) == "number" then params.giveUpSeconds else 12
	if brain.targetId and percept.now - brain.lastSeenAt > giveUp then
		brain.targetId = nil
		brain.lastSeenPos = nil
		return {
			state = "wander",
			moveTo = percept.home,
			speed = brain.mob.stats.walkSpeed,
			faceTo = percept.home,
			targetId = nil,
			attack = nil,
		}
	end
	if brain.targetId and brain.lastSeenPos and intent.state ~= "attack" then
		local radius = if type(params.circleRadius) == "number" then params.circleRadius else 14
		local d = flat(percept.pos, brain.lastSeenPos)
		local tangent = if d.Magnitude > 0.01 then Vector3.new(-d.Z, 0, d.X).Unit else Vector3.new(1, 0, 0)
		return {
			state = "chase",
			moveTo = brain.lastSeenPos + tangent * radius,
			speed = brain.mob.stats.chaseSpeed,
			faceTo = brain.lastSeenPos,
			targetId = brain.targetId,
			attack = nil,
		}
	end
	return intent
end

return Behavior
