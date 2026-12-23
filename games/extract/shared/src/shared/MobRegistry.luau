--!strict
-- Load data modules, not behavior scripts. Invalid modules never enter the registry.
local shared = script.Parent
local MobSchema = require(script.Parent.MobSchema)
local Config = require(script.Parent.Config)
local ItemDb = require(script.Parent.ItemDb)
local Sounds = require(script.Parent.Sounds)
local Weapons = require(script.Parent.Weapons)

local MobRegistry = {}
local byId: { [string]: any } = {}
local list: { any }? = nil

function MobRegistry.all(): { any }
	if list then
		return list
	end
	local mobs: { any } = {}
	for _, module in shared:WaitForChild("Mobs"):GetChildren() do
		if not module:IsA("ModuleScript") then
			continue
		end
		local ok, mob = pcall(require, module)
		if not ok then
			warn("[Mobs] " .. module.Name .. " failed to load: " .. tostring(mob))
			continue
		end
		local valid, problems = MobSchema.validate(mob, ItemDb, Sounds, Weapons, Config, MobSchema.BehaviorTypes)
		if not valid then
			warn("[Mobs] " .. module.Name .. " skipped: " .. table.concat(problems, "; "))
		elseif mob.id ~= module.Name or byId[mob.id] ~= nil then
			warn("[Mobs] " .. module.Name .. " skipped: id must match its filename and be unique")
		else
			byId[mob.id] = mob
			table.insert(mobs, mob)
		end
	end
	table.sort(mobs, function(a, b)
		return a.id < b.id
	end)
	list = mobs
	return mobs
end

function MobRegistry.get(id: any): any
	MobRegistry.all()
	return if type(id) == "string" then byId[id] else nil
end

function MobRegistry.ids(): { string }
	local ids: { string } = {}
	for _, mob in MobRegistry.all() do
		table.insert(ids, mob.id)
	end
	return ids
end

return MobRegistry
