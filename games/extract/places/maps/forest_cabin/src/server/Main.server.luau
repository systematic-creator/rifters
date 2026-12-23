--!strict
-- Map place entry point. Same for every map: start the shared raid framework with this
-- map's manifest and build function.
local ServerScriptService = game:GetService("ServerScriptService")

local RaidManager = require(ServerScriptService:WaitForChild("Framework"):WaitForChild("RaidManager"))
local Map = ServerScriptService:WaitForChild("Map")

-- Class combat kits (OT-286): Dodge and UseSkill. Optional: the raid runs without them.
local classSkillsOk, classSkillsErr = pcall(function()
	require(ServerScriptService:WaitForChild("Framework"):WaitForChild("ClassSkills")).start()
end)
if not classSkillsOk then
	warn(`[EX] class skills failed: {classSkillsErr}`)
end

-- Stealth (OT-293): Crouch and Vanish. Optional: the raid runs without it.
local stealthOk, stealthErr = pcall(function()
	require(ServerScriptService:WaitForChild("Framework"):WaitForChild("Stealth")).start()
end)
if not stealthOk then
	warn(`[EX] stealth failed: {stealthErr}`)
end

RaidManager.start(require(Map:WaitForChild("Manifest")), require(Map:WaitForChild("Build")))
