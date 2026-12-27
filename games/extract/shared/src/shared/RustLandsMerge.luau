--!strict
-- Rust Lands merge rules (pure): the western and post-apocalyptic genres are one Rust Lands
-- Realm and one faction, the Ashfall Union (D120, D136). Existing players' western and
-- post-apoc faction progress is added together into the merged ledger (D132), and the shop
-- keeps both old shop lists side by side (D141). This module only describes that merge: it
-- has no requires, writes no profile and changes no live behaviour, so later wiring can use
-- it from the hub, a map server or the offline tests. Internal ids never change.
local RustLandsMerge = {}

RustLandsMerge.Ids = { "western", "postapoc" }
RustLandsMerge.Name = "Ashfall Union"

-- The lore names of the two old factions, kept as the labels of their shop lists (D141).
local LORE_NAMES: { [string]: string } = {
	western = "Dust Creek Outfit",
	postapoc = "Rust Caravan",
}

-- Lifetime CP needed for each merged tier (1 to 5). Both old factions use the same ladder
-- (0 / 100 / 300 / 800 / 2000), so the merged tier reads straight off the summed total.
local TIER_CP = { 0, 100, 300, 800, 2000 }

export type CombinedStanding = { cp: number, cpTotal: number, tier: number }

export type ShopList = { id: string, label: string, shop: { any } }

local function amount(v: any): number
	if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge or v < 0 then
		return 0
	end
	return v
end

local function standingOf(factions: any, id: string): any
	if type(factions) ~= "table" then
		return nil
	end
	local s = factions[id]
	return if type(s) == "table" then s else nil
end

function RustLandsMerge.isMergedId(id: any): boolean
	return id == "western" or id == "postapoc"
end

-- The merged standing for a `profile.factions` table: spendable CP and lifetime CP are each
-- the sum of the two old ledgers, and the tier comes from the summed lifetime CP. Missing,
-- malformed or negative values count as 0. The input is only read, never written, so calling
-- this twice on the same table gives the same result (no double counting).
function RustLandsMerge.combinedStanding(factions: any): CombinedStanding
	local cp, cpTotal = 0, 0
	for _, id in RustLandsMerge.Ids do
		local s = standingOf(factions, id)
		if s then
			cp += amount(s.cp)
			cpTotal += amount(s.cpTotal)
		end
	end
	local tier = 1
	for i, need in TIER_CP do
		if cpTotal >= need then
			tier = i
		end
	end
	return { cp = cp, cpTotal = cpTotal, tier = tier }
end

local function shopOf(faction: any): { any }
	if type(faction) ~= "table" then
		return {}
	end
	if type(faction.shop) == "table" then
		return faction.shop
	end
	-- A bare shop list may be passed instead of its faction.
	return if #faction > 0 then faction else {}
end

-- The two old shop lists side by side (D141): each labelled with its lore name, entries
-- unchanged and in their original order. Accepts the two faction tables (or their shop
-- lists); anything malformed yields an empty list under that side's label.
function RustLandsMerge.shopLists(western: any, postapoc: any): { ShopList }
	return {
		{ id = "western", label = LORE_NAMES.western, shop = shopOf(western) },
		{ id = "postapoc", label = LORE_NAMES.postapoc, shop = shopOf(postapoc) },
	}
end

return RustLandsMerge
