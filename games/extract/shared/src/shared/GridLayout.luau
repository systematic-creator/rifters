--!strict
-- Slot-grid maths for the backpack, the stash and the trader (docs/ui-style.md). Pure: plain
-- tables in, plain tables out, so Lune tests it. One cell per stack, like Inventory slots.
export type Cell = { id: string?, count: number? } -- id nil = an empty slot
export type Rect = { x: number, y: number, w: number, h: number }

local GridLayout = {}

-- How many columns fit in `width` (at least 1).
function GridLayout.columns(width: number, slot: number, gap: number): number
	return math.max(1, math.floor((width + gap) / (slot + gap)))
end

function GridLayout.rows(count: number, columns: number): number
	return math.max(1, math.ceil(count / math.max(1, columns)))
end

-- Cell `index` (1-based) of a grid, relative to the grid's top-left corner.
function GridLayout.cellRect(index: number, columns: number, slot: number, gap: number): Rect
	local col = (index - 1) % columns
	local row = (index - 1) // columns
	return { x = col * (slot + gap), y = row * (slot + gap), w = slot, h = slot }
end

function GridLayout.hit(rect: Rect, x: number, y: number): boolean
	return x >= rect.x and x <= rect.x + rect.w and y >= rect.y and y <= rect.y + rect.h
end

-- The cells for an item-count map: items sorted by rarity (best first) then name, each stack of
-- `item.stack` one cell (25 scrap with a stack of 10 is cells of 10, 10 and 5; with `split`
-- false each item is one cell holding its whole count, for the unlimited stash). Then padded
-- with empty cells up to `minCells`, and up to the next full row when `columns` is given.
-- Unknown ids and counts below 1 are skipped; the input is never mutated.
function GridLayout.cells(
	items: { [string]: number },
	itemDb: any,
	minCells: number?,
	columns: number?,
	split: boolean?
): { Cell }
	local ids: { string } = {}
	for id, count in items do
		if type(count) == "number" and count >= 1 and itemDb.get(id) then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a: string, b: string): boolean
		local ia, ib = itemDb.get(a), itemDb.get(b)
		local ra, rb = itemDb.Rarities[ia.rarity].order, itemDb.Rarities[ib.rarity].order
		if ra ~= rb then
			return ra > rb
		end
		if ia.name ~= ib.name then
			return ia.name < ib.name
		end
		return a < b
	end)
	local out: { Cell } = {}
	for _, id in ids do
		local item = itemDb.get(id)
		local left = math.floor(items[id])
		local stack = if split == false then math.max(1, left) else math.max(1, item.stack)
		while left > 0 do
			local n = math.min(left, stack)
			table.insert(out, { id = id, count = n })
			left -= n
		end
	end
	local target = math.max(minCells or 0, #out)
	if columns and columns > 0 then
		target = math.ceil(target / columns) * columns
	end
	while #out < target do
		table.insert(out, {})
	end
	return out
end

-- The id under a point, given the cells and the grid's geometry (drag and drop hit test).
function GridLayout.idAt(cells: { Cell }, columns: number, slot: number, gap: number, x: number, y: number): string?
	for i, cell in cells do
		if cell.id and GridLayout.hit(GridLayout.cellRect(i, columns, slot, gap), x, y) then
			return cell.id
		end
	end
	return nil
end

-- Shop cards use a larger face for a two-line name, state and price. Width
-- is in UI units; the minimum also honors the physical touch target after UIScale.
function GridLayout.offerGrid(width: number, count: number, scale: number, touch: boolean, gap: number): any
	local s = math.max(scale, 0.1)
	local minimum = if touch then math.max(72, math.ceil(64 / s)) else 72
	local target = math.max(96, minimum)
	local cols = GridLayout.columns(width, target, gap)
	local cell = math.max(1, math.floor((width - (cols - 1) * gap) / cols))
	local height = math.max(if touch then math.ceil(64 / s) else 72, 110)
	local rows = if count > 0 then GridLayout.rows(count, cols) else 0
	return { columns = cols, w = cell, h = height, height = rows * height + math.max(0, rows - 1) * gap }
end

-- Presentation state, not authorization. Rank has priority over balance;
-- an already owned beam can always be equipped without another purchase.
function GridLayout.offerState(offer: any, balance: number, equippedBeam: string?): any
	if offer.cosmeticId and offer.owned then
		if offer.cosmeticId == equippedBeam then
			return { mode = "equipped", action = "Equipped", reason = "Owned · equipped", enabled = false }
		end
		return { mode = "owned", action = "Equip", reason = "Owned", enabled = true }
	end
	if offer.locked then
		local rank = offer.tierName or ("Tier " .. tostring(offer.tier))
		return { mode = "locked", action = "Buy", reason = "Needs " .. rank, enabled = false }
	end
	if offer.maxed then
		return { mode = "maxed", action = "Max level", reason = "Backpack already at max level", enabled = false }
	end
	local cost = offer.price or offer.cpPrice or 0
	local missing = math.max(0, cost - balance)
	if missing > 0 then
		local unit = if offer.price ~= nil then "Credits" else "CP"
		return { mode = "unaffordable", action = "Buy", reason = `Need {missing} more {unit}`, enabled = false }
	end
	return { mode = "affordable", action = "Buy", reason = "", enabled = true }
end

return GridLayout
