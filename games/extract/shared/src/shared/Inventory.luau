--!strict
-- Raid backpack: limited by slots (stacks) and weight. Pure functions over a plain
-- table so the server can test, save and send it. The item database is passed in.

export type Counts = { [string]: number }
export type Capacity = { slots: number, maxWeight: number }
export type Inventory = { items: Counts, capacity: Capacity }

local Inventory = {}

function Inventory.new(capacity: Capacity): Inventory
	return { items = {}, capacity = { slots = capacity.slots, maxWeight = capacity.maxWeight } }
end

-- A whole count of 1 or more. Rejects NaN, +-infinity, fractions and non-positives.
local function isWholeCount(count: number): boolean
	return type(count) == "number"
		and count == count
		and count ~= math.huge
		and count == math.floor(count)
		and count >= 1
end

local function slotsFor(item: any, count: number): number
	if count <= 0 then
		return 0
	end
	return math.ceil(count / item.stack)
end

function Inventory.slotsUsed(inv: Inventory, itemDb: any): number
	local used = 0
	for id, count in inv.items do
		local item = itemDb.get(id)
		if item then
			used += slotsFor(item, count)
		end
	end
	return used
end

function Inventory.weight(inv: Inventory, itemDb: any): number
	local w = 0
	for id, count in inv.items do
		local item = itemDb.get(id)
		if item then
			w += item.weight * count
		end
	end
	return w
end

-- `gear` (optional): weapon instances, each worth valueOf(instance) when given (the
-- WeaponAffix instance value), else its catalog value.
function Inventory.value(items: Counts, itemDb: any, gear: { any }?, valueOf: ((any) -> number)?): number
	local v = 0
	for id, count in items do
		local item = itemDb.get(id)
		if item then
			v += item.value * count
		end
	end
	local list: { any } = gear or {}
	for _, g in list do
		if valueOf then
			v += valueOf(g)
		else
			local item = itemDb.get(g.id)
			v += if item then item.value else 0
		end
	end
	return v
end

-- Gear (weapon instances, Stash v5): every instance is one unstackable slot at its
-- catalog weight, whatever the item's `stack`. Counts are unchanged.
function Inventory.gearSlots(gear: { any }): number
	return #gear
end

function Inventory.gearWeight(gear: { any }, itemDb: any): number
	local w = 0
	for _, g in gear do
		local item = itemDb.get(g.id)
		if item then
			w += item.weight
		end
	end
	return w
end

-- Slots and weight of counts plus gear together.
function Inventory.usage(inv: Inventory, gear: { any }, itemDb: any): (number, number)
	return Inventory.slotsUsed(inv, itemDb) + Inventory.gearSlots(gear),
		Inventory.weight(inv, itemDb) + Inventory.gearWeight(gear, itemDb)
end

-- Whether the counts in `inv` and the instances in `gear` fit its capacity together.
function Inventory.fitsWithGear(inv: Inventory, gear: { any }, itemDb: any): (boolean, string?)
	local slots, weight = Inventory.usage(inv, gear, itemDb)
	if slots > inv.capacity.slots then
		return false, "backpack full"
	end
	if weight > inv.capacity.maxWeight + 1e-9 then
		return false, "too heavy"
	end
	return true, nil
end

function Inventory.canAdd(inv: Inventory, itemDb: any, id: string, count: number): (boolean, string?)
	local item = itemDb.get(id)
	if not item then
		return false, "unknown item"
	end
	if not isWholeCount(count) then
		return false, "bad count"
	end
	local current = inv.items[id] or 0
	local extraSlots = slotsFor(item, current + count) - slotsFor(item, current)
	if Inventory.slotsUsed(inv, itemDb) + extraSlots > inv.capacity.slots then
		return false, "backpack full"
	end
	if Inventory.weight(inv, itemDb) + item.weight * count > inv.capacity.maxWeight + 1e-9 then
		return false, "too heavy"
	end
	return true, nil
end

-- Adds as many as fit (up to count). Returns how many were added and a reason if not all.
function Inventory.add(inv: Inventory, itemDb: any, id: string, count: number): (number, string?)
	local added = 0
	local reason: string? = nil
	for _ = 1, count do
		local ok, why = Inventory.canAdd(inv, itemDb, id, 1)
		if not ok then
			reason = why
			break
		end
		inv.items[id] = (inv.items[id] or 0) + 1
		added += 1
	end
	return added, reason
end

function Inventory.remove(inv: Inventory, id: string, count: number): boolean
	if not isWholeCount(count) then
		return false
	end
	local current: number = inv.items[id] or 0
	if current < count then
		return false
	end
	local left = current - count
	if left > 0 then
		inv.items[id] = left
	else
		inv.items[id] = nil
	end
	return true
end

-- Builds an inventory from untrusted counts, keeping only known items and whatever fits.
function Inventory.fromCounts(counts: any, capacity: Capacity, itemDb: any): Inventory
	local inv = Inventory.new(capacity)
	if type(counts) ~= "table" then
		return inv
	end
	local ids = {}
	for id in counts do
		if type(id) == "string" then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	for _, id in ids do
		local n = counts[id]
		if itemDb.get(id) and type(n) == "number" and n >= 1 then
			Inventory.add(inv, itemDb, id, math.floor(n))
		end
	end
	return inv
end

return Inventory
