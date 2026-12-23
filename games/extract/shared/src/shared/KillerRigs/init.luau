--!strict
-- Primitive killer rig dispatch. Unknown archetypes keep KillerAI's stock body.
local KillerRigs = {}

local builders = {
	masked_slasher = require(script:WaitForChild("masked_slasher")),
	carnival_clown = require(script:WaitForChild("carnival_clown")),
	killer_doll = require(script:WaitForChild("killer_doll")),
	butcher = require(script:WaitForChild("butcher")),
	trapper = require(script:WaitForChild("trapper")),
	phantom_bride = require(script:WaitForChild("phantom_bride")),
	shade = require(script:WaitForChild("shade")),
	windup_mayor = require(script:WaitForChild("windup_mayor")),
	jack_in_the_box = require(script:WaitForChild("jack_in_the_box")),
	thornmother = require(script:WaitForChild("thornmother")), -- OT-275
}

function KillerRigs.build(killer: any, position: Vector3): Model?
	local builder = builders[killer.id]
	return if builder then builder.build(killer, position) else nil
end

return KillerRigs
