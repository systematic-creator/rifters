--!strict
-- Validators for client -> server remote arguments (OT-028, docs/anticheat.md). Pure: no
-- Roblox API, Lune-tested. Each returns the cleaned value, or nil if the argument is bad.
-- Note: boolean() returns false for a valid `false`, so test its result with `== nil`.
--
-- Server handlers call these first and drop a bad call silently, counting it with
-- AntiCheat.flag(player, "bad_args", remoteName). Ownership, unknown ids and the raid or
-- hub phase are still checked by the handler itself after this.

local RemoteArgs = {}

RemoteArgs.IdMaxLen = 64 -- the old Remotes.isShortString limit
RemoteArgs.StringMaxLen = 64 -- strings inside shallowTable

local function finite(v: any): boolean
	return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

-- true/false, or nil for anything else (nil, numbers, "true", tables).
function RemoteArgs.boolean(v: any): boolean?
	if type(v) == "boolean" then
		return v
	end
	return nil
end

-- A whole number in [min, max]. Rejects NaN, +-infinity, fractions and anything outside
-- the safe integer range (2^53 and up are not exact).
function RemoteArgs.integer(v: any, min: number, max: number): number?
	if not finite(v) or v ~= math.floor(v) or math.abs(v) >= 2 ^ 53 then
		return nil
	end
	if v < min or v > max then
		return nil
	end
	return v
end

-- A count of things: a whole number in [1, max].
function RemoteArgs.count(v: any, max: number): number?
	return RemoteArgs.integer(v, 1, max)
end

-- An id (item, offer, faction): a string of 1..maxLen characters from a-z, 0-9 and _.
function RemoteArgs.id(v: any, maxLen: number?): string?
	local limit = maxLen or RemoteArgs.IdMaxLen
	if type(v) ~= "string" or #v < 1 or #v > limit then
		return nil
	end
	if string.match(v, "^[a-z0-9_]+$") == nil then
		return nil
	end
	return v
end

-- A faction quest key, as built by Faction.questKey: "<questId>@<d|w><period>".
function RemoteArgs.questKey(v: any): string?
	if type(v) ~= "string" or #v < 4 or #v > RemoteArgs.IdMaxLen then
		return nil
	end
	if string.match(v, "^[a-z0-9_]+@[dw]%d+$") == nil then
		return nil
	end
	return v
end

-- One of a fixed set of strings. `list` is an array ({ "a", "b" }) or a set ({ a = true }).
function RemoteArgs.enum(v: any, list: { [any]: any }): string?
	if type(v) ~= "string" or #v < 1 or #v > RemoteArgs.IdMaxLen then
		return nil
	end
	if list[v] == true or table.find(list :: { any }, v) ~= nil then
		return v
	end
	return nil
end

-- The one QuestAction argument (OT-137, docs/quests.md section 8): a flat table
-- { action = "accept" | "abandon" | "claim" | "share", id = "<contractId>@<d|w|l><n>" }.
-- Both fields are required; anything else (extra keys, nested tables, a metatable, numbers,
-- an unknown action or a malformed key) is rejected.
function RemoteArgs.questAction(v: any): { action: string, id: string }?
	local t = RemoteArgs.shallowTable(v, { action = "string", id = "string" })
	if not t then
		return nil
	end
	local action = RemoteArgs.enum(t.action, { accept = true, abandon = true, claim = true, share = true })
	local id = t.id
	if not action or type(id) ~= "string" or #id > RemoteArgs.IdMaxLen then
		return nil
	end
	if string.match(id, "^[a-z0-9_]+@[dwl]%d+$") == nil then
		return nil
	end
	return { action = action, id = id }
end

-- The one BaseAction argument (OT-178; docs/base_plots.md section 9): a flat table
-- { action = "salvage", id = "<itemId>" | "<gear uid>", count = n? }. The remote will carry
-- every base action later; today only "salvage" is accepted and every other action, extra
-- key, nested table, metatable, bad id or count is rejected. `count` defaults to 1 and is
-- whole, 1 to `maxCount`; a gear uid always salvages that one instance.
RemoteArgs.BaseActions = table.freeze({ salvage = true })

function RemoteArgs.baseAction(v: any, maxCount: number): { action: string, id: string, count: number }?
	local t = RemoteArgs.shallowTable(v, { action = "string", id = "string", count = "number" })
	if not t then
		return nil
	end
	local action = RemoteArgs.enum(t.action, RemoteArgs.BaseActions)
	local id = RemoteArgs.id(t.id)
	local count = if t.count == nil then 1 else RemoteArgs.count(t.count, maxCount)
	if not action or not id or not count then
		return nil
	end
	return { action = action, id = id, count = count }
end

function RemoteArgs.evolutionAction(v: any): string?
	return RemoteArgs.enum(v, { start = true, tribute = true })
end

-- A call that takes no arguments: pass the handler's `...`. Returns true, or nil if the
-- client sent anything.
function RemoteArgs.none(...: any): boolean?
	if select("#", ...) == 0 then
		return true
	end
	return nil
end

export type FieldType = "boolean" | "number" | "string"

-- A flat table of known fields: `schema` maps each allowed key to its type. Rejects
-- non-tables, metatables, unknown or non-string keys, nested tables and wrong types
-- (numbers must be finite, strings at most StringMaxLen). Missing fields are allowed.
-- Returns a fresh copy without a metatable, so later reads cannot run client code.
function RemoteArgs.shallowTable(v: any, schema: { [string]: FieldType }): { [string]: any }?
	if type(v) ~= "table" or getmetatable(v) ~= nil then
		return nil
	end
	local out: { [string]: any } = {}
	local k, value = next(v)
	while k ~= nil do
		if type(k) ~= "string" then
			return nil
		end
		local want = schema[k]
		if want == nil or type(value) ~= want then
			return nil
		end
		if want == "number" and not finite(value) then
			return nil
		end
		if want == "string" and #value > RemoteArgs.StringMaxLen then
			return nil
		end
		out[k] = value
		k, value = next(v, k)
	end
	return out
end

return RemoteArgs
