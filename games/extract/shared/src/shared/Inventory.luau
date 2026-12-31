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

-- One gear inventory (OT-489, spec 05 section 2, D224, D302, D328) ------------------------

-- One row of the unified gear view. `kind` is "catalog" for a catalog weapon instance (the
-- profile's `gear`, WeaponAffix prefixes) and "gear" for a rolled piece (`ownedGear`,
-- GearAffixes). Rows copy what is saved: nothing is clamped, rerolled or renamed, and the
-- saved records are never changed (no save change, D328 step 1).
export type GearRow = {
	key: string, -- kind .. ":" .. uid, unique across both collections
	kind: string,
	uid: string,
	slot: string,
	base: string, -- the catalog id for a catalog weapon (ids never change, D15)
	name: string,
	rarity: string,
	level: number,
	durability: number?,
	legacyPrefixes: { string }, -- catalog weapons only, as saved (D328 step 3)
	affixes: { { id: string, value: number } }, -- rolled pieces only, as saved
	bound: boolean,
	packed: boolean,
	equipped: boolean,
}

local function nameOf(itemDb: any, gearSlots: any, slot: string, base: string): string
	local item = if type(itemDb) == "table" and type(itemDb.get) == "function" then itemDb.get(base) else nil
	if type(item) == "table" and type(item.name) == "string" then
		return item.name
	end
	local b = if type(gearSlots) == "table" and type(gearSlots.baseOf) == "function"
		then gearSlots.baseOf(slot, base)
		else nil
	if type(b) == "table" and type(b.name) == "string" then
		return b.name
	end
	return base
end

local function savedLevel(v: any): number
	-- the saved level as it is (D302: the D49 clamp is for new upgrades only); only a
	-- missing or broken value reads as 1
	if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then
		return 1
	end
	return v
end

-- Both collections in one list: every catalog weapon instance (`gear`) and every rolled
-- piece (`ownedGear`), each exactly once, in their saved order (catalog first). `equipped`
-- is the profile's { [slot] = uid }; `itemDb` and `gearSlots` only supply names. Entries
-- without a uid or id are skipped from the view, never from the save.
function Inventory.gearView(catalog: any, owned: any, equipped: any, itemDb: any, gearSlots: any): { GearRow }
	local rows: { GearRow } = {}
	local worn: { [string]: boolean } = {}
	if type(equipped) == "table" then
		for slot, uid in equipped do
			if type(slot) == "string" and type(uid) == "string" then
				worn[slot .. "\0" .. uid] = true
			end
		end
	end
	if type(catalog) == "table" then
		for _, g in catalog do
			if type(g) == "table" and type(g.uid) == "string" and type(g.id) == "string" then
				local prefixes: { string } = {}
				if type(g.prefixes) == "table" then
					for _, pid in g.prefixes do
						if type(pid) == "string" then
							table.insert(prefixes, pid)
						end
					end
				end
				table.insert(rows, {
					key = "catalog:" .. g.uid,
					kind = "catalog",
					uid = g.uid,
					slot = "weapon",
					base = g.id,
					name = nameOf(itemDb, gearSlots, "weapon", g.id),
					rarity = if type(g.rarity) == "string" then g.rarity else "common",
					level = savedLevel(g.level),
					durability = if type(g.durability) == "number" then g.durability else nil,
					legacyPrefixes = prefixes,
					affixes = {},
					bound = g.bound == true,
					packed = g.packed == true,
					equipped = false,
				})
			end
		end
	end
	if type(owned) == "table" then
		for _, p in owned do
			if
				type(p) == "table"
				and type(p.uid) == "string"
				and type(p.slot) == "string"
				and type(p.base) == "string"
			then
				local affixes: { { id: string, value: number } } = {}
				if type(p.affixes) == "table" then
					for _, r in p.affixes do
						if type(r) == "table" and type(r.id) == "string" and type(r.value) == "number" then
							table.insert(affixes, { id = r.id, value = r.value })
						end
					end
				end
				table.insert(rows, {
					key = "gear:" .. p.uid,
					kind = "gear",
					uid = p.uid,
					slot = p.slot,
					base = p.base,
					name = nameOf(itemDb, gearSlots, p.slot, p.base),
					rarity = if type(p.rarity) == "string" then p.rarity else "common",
					level = savedLevel(p.itemLevel),
					durability = if type(p.durability) == "number" then p.durability else nil,
					legacyPrefixes = {},
					affixes = affixes,
					bound = p.bound == true,
					packed = false,
					equipped = worn[p.slot .. "\0" .. p.uid] == true,
				})
			end
		end
	end
	return rows
end

-- What HubState sends the hub inventory for the rolled pieces (OT-489): copies of the
-- profile's `ownedGear` with their saved values, and `equipped` ({ [slot] = uid }, only uids
-- of pieces the player owns). Read-only: the profile is never changed and no saved table is
-- handed out, so nothing the client echoes back can reach the save.
function Inventory.ownedGearPayload(profile: any): ({ any }, { [string]: string })
	local pieces: { any } = {}
	local equipped: { [string]: string } = {}
	if type(profile) ~= "table" or type(profile.ownedGear) ~= "table" then
		return pieces, equipped
	end
	local worn = if type(profile.equipped) == "table" then profile.equipped else {}
	for _, p in profile.ownedGear do
		if type(p) == "table" and type(p.uid) == "string" and type(p.slot) == "string" then
			local affixes = {}
			if type(p.affixes) == "table" then
				for _, r in p.affixes do
					if type(r) == "table" then
						table.insert(affixes, { id = r.id, value = r.value })
					end
				end
			end
			table.insert(pieces, {
				uid = p.uid,
				slot = p.slot,
				base = p.base,
				rarity = p.rarity,
				itemLevel = p.itemLevel,
				durability = p.durability,
				affixes = affixes,
			})
			if worn[p.slot] == p.uid then
				equipped[p.slot] = p.uid
			end
		end
	end
	return pieces, equipped
end

-- The one weapon Combat reads (D328 step 2). When a catalog weapon and a rolled Weapon piece
-- are both selected, the player's `choice` ("catalog" or "gear") picks one; without a choice
-- the catalog weapon stays in hand, as before. Bonuses never stack: this returns one weapon
-- and its kind, or nil when neither is selected.
function Inventory.heldWeapon(catalogWeapon: any, gearWeapon: any, choice: any): (any, string?)
	local hasCatalog = type(catalogWeapon) == "table"
	local hasGear = type(gearWeapon) == "table"
	if hasCatalog and hasGear then
		if choice == "gear" then
			return gearWeapon, "gear"
		end
		return catalogWeapon, "catalog"
	elseif hasGear then
		return gearWeapon, "gear"
	elseif hasCatalog then
		return catalogWeapon, "catalog"
	end
	return nil, nil
end

return Inventory
