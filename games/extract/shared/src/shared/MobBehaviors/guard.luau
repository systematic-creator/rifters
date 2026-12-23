--!strict
local Behavior = {}

local function distance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

function Behavior.think(brain: any, percept: any, intent: any, params: any): any
	local leash = if type(params.postLeash) == "number" then params.postLeash else brain.mob.senses.leash
	if distance(percept.pos, percept.home) > leash then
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
	return intent
end

return Behavior
