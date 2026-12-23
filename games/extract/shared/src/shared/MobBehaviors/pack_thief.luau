--!strict
local Behavior = {}

local function flat(a: Vector3, b: Vector3): Vector3
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z)
end

local function away(from: Vector3, target: Vector3, distance: number): Vector3
	local d = flat(from, target)
	return if d.Magnitude > 0.01 then from + d.Unit * distance else from + Vector3.new(distance, 0, 0)
end

function Behavior.think(brain: any, percept: any, intent: any, params: any): any
	local tether = if type(params.tether) == "number" then params.tether else 25
	if percept.carrying == true or brain.carrying == true then
		local target = percept.lastSeenPos or brain.lastSeenPos or percept.home
		return {
			state = "flee",
			moveTo = away(percept.pos, target, math.max(16, tether)),
			speed = brain.mob.stats.fleeSpeed,
			faceTo = away(percept.pos, target, 1),
			targetId = brain.targetId,
			attack = nil,
		}
	end
	if percept.packMates and #percept.packMates > 0 then
		local centre = Vector3.zero
		for _, mate in percept.packMates do
			centre += mate
		end
		centre /= #percept.packMates
		if flat(percept.pos, centre).Magnitude > tether then
			return {
				state = "wander",
				moveTo = centre,
				speed = brain.mob.stats.walkSpeed,
				faceTo = centre,
				targetId = brain.targetId,
				attack = nil,
			}
		end
	end
	return intent
end

function Behavior.onAttackLanded(brain: any, _percept: any, attack: any, result: any): ()
	if attack and attack.kind == "steal" and result and result.stolen then
		brain.carrying = true
		brain.targetId = nil
		brain.lastSeenPos = nil
	end
end

return Behavior
