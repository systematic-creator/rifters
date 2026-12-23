--!strict
-- Existing high-rarity items used by the one-time Convergence reward.
-- Keep this table data-only so it can be validated and rolled offline.

local EvolutionLoot = {
	legendary = {
		entries = {
			{ item = "strange_idol", weight = 3 },
			{ item = "cursed_film_reel", weight = 2 },
			{ item = "midnight_grandfather_clock", weight = 1 },
		},
	},
	epic = {
		entries = {
			{ item = "gemstone", weight = 4 },
			{ item = "gold_bar", weight = 3 },
			{ item = "cracked_mask", weight = 2 },
			{ item = "mourning_mirror", weight = 2 },
			{ item = "sealed_assay_ledger", weight = 2 },
			{ item = "ritual_dagger", weight = 1 },
		},
	},
}

function EvolutionLoot.validate(itemDb: any): (boolean, string?)
	for _, rarity in { "legendary", "epic" } do
		local pool: any = EvolutionLoot[rarity]
		if not pool or #pool.entries == 0 then
			return false, `Missing {rarity} reward pool.`
		end
		for _, entry in pool.entries do
			local item = itemDb.get(entry.item)
			if not item then
				return false, `Unknown reward item {entry.item}.`
			end
			if item.rarity ~= rarity then
				return false, `{entry.item} is not {rarity}.`
			end
			if entry.weight <= 0 then
				return false, `{entry.item} has no positive weight.`
			end
		end
	end
	return true, nil
end

return EvolutionLoot
