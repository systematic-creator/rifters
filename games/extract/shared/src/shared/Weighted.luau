--!strict
-- Weighted random picks and loot-table rolls. Pure: pass in a random function
-- (returns a number in [0, 1)) so results are testable and deterministic.

export type Entry = { item: string?, weight: number, min: number?, max: number? }
export type LootTable = { rolls: number?, entries: { Entry } }

local Weighted = {}

function Weighted.pick(entries: { Entry }, random: () -> number): Entry?
	local total = 0
	for _, e in entries do
		if e.weight > 0 then
			total += e.weight
		end
	end
	if total <= 0 then
		return nil
	end
	local r = random() * total
	for _, e in entries do
		if e.weight > 0 then
			r -= e.weight
			if r < 0 then
				return e
			end
		end
	end
	return entries[#entries]
end

-- Returns a list of { item, count } for one roll of a loot table. An entry with no
-- item means "nothing" and lets tables control how often a spot is empty.
function Weighted.roll(lootTable: LootTable, random: () -> number): { { item: string, count: number } }
	local results = {}
	for _ = 1, lootTable.rolls or 1 do
		local e = Weighted.pick(lootTable.entries, random)
		if e and e.item then
			local min = e.min or 1
			local max = e.max or min
			local count = min + math.floor(random() * (max - min + 1))
			table.insert(results, { item = e.item, count = math.max(1, count) })
		end
	end
	return results
end

return Weighted
