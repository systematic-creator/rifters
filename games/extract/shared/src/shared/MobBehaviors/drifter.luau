--!strict
local Behavior = {}

local function away(from: Vector3, light: Vector3, distance: number): Vector3
	local d = Vector3.new(from.X - light.X, 0, from.Z - light.Z)
	return if d.Magnitude > 0.01 then from + d.Unit * distance else from + Vector3.new(distance, 0, 0)
end

function Behavior.think(brain: any, percept: any, intent: any, params: any): any
	for _, seen in percept.visible or {} do
		if seen.id == brain.targetId and seen.lit then
			return {
				state = "wander",
				moveTo = away(percept.pos, seen.pos, params.avoidDistance or 10),
				speed = brain.mob.stats.walkSpeed,
				faceTo = seen.pos,
				targetId = nil,
				attack = nil,
			}
		end
	end
	return intent
end

function Behavior.onAttackLanded(brain: any, _percept: any, attack: any, _result: any): ()
	if attack and attack.kind == "drain" then
		brain.targetId = nil
		brain.pending = nil
	end
end

return Behavior
