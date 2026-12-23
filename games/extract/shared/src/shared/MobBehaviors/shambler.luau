--!strict
local Behavior = {}

function Behavior.think(_brain: any, _percept: any, intent: any, _params: any): any
	-- MobBrain already selects lit targets using aggroLit; this hook keeps the slow
	-- archetype from inventing a second attack and leaves its telegraph untouched.
	return intent
end

return Behavior
