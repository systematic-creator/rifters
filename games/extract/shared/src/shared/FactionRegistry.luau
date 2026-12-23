--!strict
-- Loads every faction in Shared/Factions (one ModuleScript per faction), validates it with
-- FactionSchema and returns them sorted by `order`. Invalid factions are skipped with a
-- warning (the Lune tests fail on them). Used by the hub, map servers and the hub UI.
local FactionSchema = require(script.Parent:WaitForChild("FactionSchema"))
local ItemDb = require(script.Parent:WaitForChild("ItemDb"))
local MapList = require(script.Parent:WaitForChild("MapList"))

local FactionRegistry = {}

local list: { any }? = nil
local byId: { [string]: any } = {}

function FactionRegistry.all(): { any }
	if list then
		return list
	end
	local out = {}
	for _, m in script.Parent:WaitForChild("Factions"):GetChildren() do
		if m:IsA("ModuleScript") then
			local ok, f = pcall(require, m)
			if not ok then
				warn(`[Factions] {m.Name} failed to load: {f}`)
				continue
			end
			local valid, errs = FactionSchema.validate(f, ItemDb, MapList)
			if valid and f.id == m.Name and not byId[f.id] then
				table.insert(out, f)
				byId[f.id] = f
			else
				warn(`[Factions] {m.Name} skipped: {table.concat(errs, "; ")}`)
			end
		end
	end
	table.sort(out, function(a, b)
		return a.order < b.order
	end)
	list = out
	return out
end

function FactionRegistry.get(id: any): any
	FactionRegistry.all()
	return if type(id) == "string" then byId[id] else nil
end

return FactionRegistry
