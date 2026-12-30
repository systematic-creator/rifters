--!strict
-- Cost matching and the payment planner (spec 01 section 6.1, registry T3). Pure: the tag
-- registry, the item catalog and the holdings are passed in. Nothing here is wired into a live
-- purchase yet; the crafting spec's own builds switch costs over. The server recomputes every
-- plan; a client may only propose one.
--
-- A cost line is { item = "wire", n = 4 } (that exact item) or { swap = "swap.wood", n = 6 }
-- (any item tagged swap.wood). A general line accepts only a swap.* tag, so a broad query can
-- never spend a rare material. One item pays one unit (D282).
--
-- What the planner never spends:
--   * quest items (use.quest);
--   * anything the caller reserves (equipped gear, or a count held back);
--   * premium storage, including bound booster Cloth (Bible 14). Holdings here are the normal
--     item counts only, so bound Cloth keeps its own limits and never reaches the exchange (D194).
local TagCosts = {}

export type Line = { item: string?, swap: string?, n: number }
export type Pay = { id: string, n: number }
export type PlannedLine = { index: number, item: string?, swap: string?, n: number, pays: { Pay } }
export type Plan = { take: { [string]: number }, lines: { PlannedLine } }
export type Short = { index: number, item: string?, swap: string?, missing: number }

local QUEST_TAG = "use.quest"

local function isCount(value: any): boolean
	return type(value) == "number" and value >= 0 and value < math.huge and value % 1 == 0
end

local function isNeed(value: any): boolean
	return isCount(value) and value > 0
end

local function sortedKeys(map: { [string]: any }): { string }
	local out: { string } = {}
	for key in map do
		if type(key) == "string" then
			table.insert(out, key)
		end
	end
	table.sort(out)
	return out
end

local function nameOf(items: any, id: string): string
	local entry = if type(items) == "table" then items[id] else nil
	return if type(entry) == "table" and type(entry.name) == "string" then entry.name else id
end

local function swapName(registry: any, tagId: string): string
	local entry = registry.get(tagId)
	return if type(entry) == "table" and type(entry.label) == "string" then entry.label else tagId
end

local function valueOf(items: any, id: string): number
	local entry = if type(items) == "table" then items[id] else nil
	local value = if type(entry) == "table" then entry.value else nil
	return if type(value) == "number" and value == value then value else math.huge
end

-- Whether the planner may ever spend this item: it is in the catalog and is not a quest item.
function TagCosts.spendable(registry: any, items: any, id: any): boolean
	if type(id) ~= "string" or type(items) ~= "table" or type(items[id]) ~= "table" then
		return false
	end
	return not registry.has("item", id, QUEST_TAG)
end

-- Checks a cost: a list of lines, each naming exactly one known item or one active swap.* tag,
-- with a whole positive count. Returns true, or false and the first problem.
function TagCosts.validateLines(lines: any, registry: any, items: any): (boolean, string?)
	if type(lines) ~= "table" then
		return false, "cost is not a list"
	end
	local count = 0
	for _ in lines do
		count += 1
	end
	if count ~= #lines then
		return false, "cost is not a list"
	end
	for index, line in lines do
		if type(line) ~= "table" then
			return false, `line {index} is not a table`
		end
		if not isNeed(line.n) then
			return false, `line {index} needs a whole count above 0`
		end
		if (line.item == nil) == (line.swap == nil) then
			return false, `line {index} names one item or one swap tag`
		end
		if line.item ~= nil then
			if not TagCosts.spendable(registry, items, line.item) then
				return false, `line {index} names an item that cannot be spent: {tostring(line.item)}`
			end
		else
			local tagId = line.swap
			if type(tagId) ~= "string" or string.sub(tagId, 1, 5) ~= "swap." then
				return false, `line {index}: a general line accepts only a swap.* tag`
			end
			local entry = registry.get(tagId)
			if type(entry) ~= "table" or entry.status ~= "active" then
				return false, `line {index}: {tagId} is not an active tag`
			end
		end
	end
	return true, nil
end

-- What may be spent: the normal counts, less anything reserved and any quest item.
local function available(holdings: any, reserved: any, registry: any, items: any): { [string]: number }
	local left: { [string]: number } = {}
	if type(holdings) ~= "table" then
		return left
	end
	for id, n in holdings do
		if type(id) == "string" and isNeed(n) and TagCosts.spendable(registry, items, id) then
			local held = if type(reserved) == "table" and isCount(reserved[id]) then reserved[id] else 0
			if n > held then
				left[id] = n - held
			end
		end
	end
	return left
end

-- The items that can pay a swap line, cheapest first, then by item ID (owner answer Q3 A).
function TagCosts.candidates(registry: any, items: any, tagId: string, left: { [string]: number }): { string }
	local out: { string } = {}
	for _, id in sortedKeys(left) do
		if left[id] > 0 and registry.has("item", id, tagId) then
			table.insert(out, id)
		end
	end
	table.sort(out, function(a: string, b: string): boolean
		local va, vb = valueOf(items, a), valueOf(items, b)
		if va ~= vb then
			return va < vb
		end
		return a < b
	end)
	return out
end

-- Plans a payment. ctx = { registry, items, reserved?, choice? }:
--   registry  a built TagRegistry;
--   items     the item catalog by ID (ItemDb.ById), for values and names;
--   reserved  { [itemId] = count } that must not be spent (equipped gear, held-back counts);
--   choice    { [lineIndex] = { [itemId] = count } }, the player's own pick for a swap line,
--             replacing the automatic order for that line. It must pay the line exactly.
-- Exact lines are allocated first, in order; then swap lines in tag ID order. The whole plan is
-- worked out before anything is removed. Returns the plan, or nil, a player-facing reason and
-- the short lines (nothing is ever spent from a short plan).
function TagCosts.plan(lines: any, holdings: any, ctx: any): (Plan?, string, { Short })
	local registry = if type(ctx) == "table" then ctx.registry else nil
	local items = if type(ctx) == "table" then ctx.items else nil
	if type(registry) ~= "table" or type(items) ~= "table" then
		return nil, "Costs are unavailable right now.", {}
	end
	local ok, problem = TagCosts.validateLines(lines, registry, items)
	if not ok then
		return nil, `That cost is invalid ({problem}).`, {}
	end
	local choice = if type(ctx.choice) == "table" then ctx.choice else {}
	local left = available(holdings, ctx.reserved, registry, items)
	local take: { [string]: number } = {}
	local planned: { PlannedLine } = {}
	local shorts: { Short } = {}

	local function spend(id: string, n: number, pays: { Pay })
		left[id] -= n
		take[id] = (take[id] or 0) + n
		table.insert(pays, { id = id, n = n })
	end

	local order: { number } = {}
	for index, line in lines do
		if line.item ~= nil then
			if choice[index] ~= nil then
				return nil, "Only a general cost line can be paid with other items.", {}
			end
			table.insert(order, index)
		end
	end
	local swaps: { number } = {}
	for index, line in lines do
		if line.swap ~= nil then
			table.insert(swaps, index)
		end
	end
	table.sort(swaps, function(a: number, b: number): boolean
		if lines[a].swap ~= lines[b].swap then
			return lines[a].swap < lines[b].swap
		end
		return a < b
	end)
	for _, index in swaps do
		table.insert(order, index)
	end

	for _, index in order do
		local line = lines[index]
		local pays: { Pay } = {}
		local missing = 0
		if line.item ~= nil then
			local id = line.item :: string
			local have = left[id] or 0
			local paid = math.min(have, line.n)
			if paid > 0 then
				spend(id, paid, pays)
			end
			missing = line.n - paid
		else
			local tagId = line.swap :: string
			local picked = choice[index]
			if picked ~= nil then
				if type(picked) ~= "table" then
					return nil, "That choice of items is invalid.", {}
				end
				local total = 0
				for _, id in sortedKeys(picked) do
					local n = picked[id]
					if
						not isNeed(n)
						or not registry.has("item", id, tagId)
						or not TagCosts.spendable(registry, items, id)
					then
						return nil, `{nameOf(items, id)} cannot pay a {swapName(registry, tagId)} cost.`, {}
					end
					total += n
				end
				if total ~= line.n then
					return nil, `Choose exactly {line.n} {swapName(registry, tagId)}.`, {}
				end
				for _, id in sortedKeys(picked) do
					local paid = math.min(left[id] or 0, picked[id])
					if paid > 0 then
						spend(id, paid, pays)
					end
					missing += picked[id] - paid
				end
			else
				local need = line.n
				for _, id in TagCosts.candidates(registry, items, tagId, left) do
					if need <= 0 then
						break
					end
					local paid = math.min(left[id], need)
					spend(id, paid, pays)
					need -= paid
				end
				missing = need
			end
		end
		if missing > 0 then
			table.insert(shorts, { index = index, item = line.item, swap = line.swap, missing = missing })
		end
		table.insert(planned, { index = index, item = line.item, swap = line.swap, n = line.n, pays = pays })
	end

	if #shorts > 0 then
		table.sort(shorts, function(a: Short, b: Short): boolean
			return a.index < b.index
		end)
		local first = shorts[1]
		local what = if first.item then nameOf(items, first.item) else swapName(registry, first.swap :: string)
		return nil, `Needs {first.missing} more {what}.`, shorts
	end
	table.sort(planned, function(a: PlannedLine, b: PlannedLine): boolean
		return a.index < b.index
	end)
	return { take = take, lines = planned }, "", {}
end

-- The player-facing preview of a plan: one line per item, in item ID order.
function TagCosts.preview(plan: Plan, items: any): { string }
	local out: { string } = {}
	for _, id in sortedKeys(plan.take) do
		table.insert(out, `{plan.take[id]} × {nameOf(items, id)}`)
	end
	return out
end

-- Applies a plan to a copy of the holdings. All or nothing: if any count is short, it returns
-- nil and the holdings are untouched. The input table is never changed.
function TagCosts.apply(holdings: any, plan: any): ({ [string]: number }?, string)
	if type(holdings) ~= "table" or type(plan) ~= "table" or type(plan.take) ~= "table" then
		return nil, "Nothing to pay."
	end
	for id, n in plan.take do
		if type(id) ~= "string" or not isNeed(n) then
			return nil, "That payment is invalid."
		end
		local have = holdings[id]
		if not isCount(have) or have < n then
			return nil, "Those items are no longer there."
		end
	end
	local out: { [string]: number } = table.clone(holdings)
	for id, n in plan.take do
		local rest = out[id] - n
		out[id] = if rest > 0 then rest else nil
	end
	return out, ""
end

-- Today's costs as exact lines: a { [itemId] = count } map becomes one line per item, in ID
-- order. Used to show the planner pays existing costs exactly as before (spec 01 7.1 #5).
function TagCosts.exactLines(counts: { [string]: number }): { Line }
	local out: { Line } = {}
	for _, id in sortedKeys(counts) do
		if isNeed(counts[id]) then
			table.insert(out, { item = id, n = counts[id] })
		end
	end
	return out
end

return TagCosts
