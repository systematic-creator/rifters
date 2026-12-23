--!strict
-- Salvage yields and rules (OT-177; docs/loot_layers.md section 3). Pure data and rules, no
-- UI: the bench (OT-178) asks the server, which reads this module. Breaking an item at a bench
-- gives a fixed set of base components (no random rolls in phase 1), grouped by what a player
-- would expect the thing to be made of. The rules that stop salvage loops are tested
-- invariants:
--   1. a yield's trader value is at most 60 % of the item's own value (salvage never beats
--      selling), counted per item: a few cheap keepsakes break down in pairs (`per = 2`);
--   2. for anything a shop sells, at most 50 % of the lowest coin price it can be bought for;
--   3. components, bound or crafted items, `exclusiveTo` items (CP-bought faction stock) and
--      bound weapon instances cannot be salvaged; an instanced weapon's affixes give nothing
--      extra (the bench consumes that instance);
--   4. components cannot be salvaged (and no shop sells them, OT-176).
local ItemDb = require(script.Parent.ItemDb)

local Salvage = {}

export type Yield = { [string]: number }
export type Entry = { gives: Yield, per: number }

Salvage.MaxShareOfValue = 0.6 -- rule 1
Salvage.MaxShareOfPrice = 0.5 -- rule 2

-- itemId -> components for one item ({ per = n, ... }: the yield of n items together).
local yields: { [string]: { [string]: number } } = {
	-- supplies and consumables
	canned_food = { plastic = 1 },
	battery = { wire = 1 },
	bandage = { cloth = 1 },
	medkit = { cloth = 2, plastic = 1, chemicals = 1 },
	-- valuables
	old_coin = { scrap_metal = 1 },
	gold_watch = { precious_metal = 1, mech_parts = 1, glass = 1 },
	data_drive = { electronics = 2, plastic = 1, wire = 1 },
	gemstone = { precious_metal = 2, glass = 1 },
	strange_idol = { precious_metal = 2, essence_lantern_ash = 1 },
	gold_bar = { precious_metal = 4 },
	-- horror keepsakes (the rare ones hold Lantern Ash)
	cassette_tape = { plastic = 1 },
	carnival_token = { per = 2, plastic = 1 },
	bramble_knot = { per = 2, lumber = 1 },
	wisp_glass = { per = 2, glass = 1 },
	gnawed_button = { per = 2, plastic = 1 },
	porcelain_doll = { cloth = 2, glass = 1 },
	polaroid_photo = { paper = 1, glass = 1 },
	antique_locket = { precious_metal = 1, glass = 1 },
	music_box = { mech_parts = 1, lumber = 1, glass = 1 },
	cracked_mask = { essence_lantern_ash = 1, plastic = 2, cloth = 1 },
	cursed_film_reel = { essence_lantern_ash = 2, plastic = 2, chemicals = 1 },
	carnival_ticket_stub = { per = 2, paper = 1 },
	faded_playbill = { paper = 1 },
	porcelain_fragment = { glass = 1 },
	unmarked_vhs_tape = { plastic = 2, wire = 1 },
	cursed_charm = { essence_lantern_ash = 1, cloth = 1 },
	mourning_mirror = { glass = 3, lumber = 1, essence_lantern_ash = 1 },
	midnight_grandfather_clock = { lumber = 4, mech_parts = 3, glass = 1, essence_lantern_ash = 1 },
	-- western keepsakes (the rare ones hold Prospector's Brass)
	weathered_horseshoe = { per = 2, scrap_metal = 1 },
	saloon_token = { per = 2, scrap_metal = 1 },
	coyote_charm = { cloth = 1 },
	prospector_pan = { scrap_metal = 1 },
	trail_badge = { scrap_metal = 1, leather = 1 },
	mine_lantern = { scrap_metal = 1, glass = 1, chemicals = 1 },
	engraved_spurs = { scrap_metal = 2, leather = 1, essence_brass = 1 },
	railroad_pocket_watch = { mech_parts = 1, glass = 1, scrap_metal = 1, essence_brass = 1 },
	sealed_assay_ledger = { paper = 3, leather = 1, essence_brass = 1 },
	-- weapons (an unbound found instance; the bench consumes it)
	crowbar = { scrap_metal = 2, rubber = 1 },
	nail_bat = { lumber = 2, scrap_metal = 1 },
	machete = { scrap_metal = 2, leather = 1 },
	fire_axe = { scrap_metal = 2, lumber = 2 },
	ritual_dagger = { precious_metal = 1, scrap_metal = 1, essence_lantern_ash = 1 },
	ritual_tallow_candle = { cloth = 1 },
	silver_herald_token = { paper = 1 },
	moonleaf_resin = { lumber = 1 }, -- plant sap; chemicals (12) would break the 60 % cap at value 13
	ward_scroll = { paper = 1 },
	wayfarer_runestone = { paper = 1 },
	oathsworn_crest_shield = { precious_metal = 2 },
	astral_grimoire = { paper = 2, precious_metal = 1 },
	gilded_relinquary_chalice = { precious_metal = 4 },
	sunforged_astrolabe = { precious_metal = 4, mech_parts = 1 },
	sovereign_crown_relic = { precious_metal = 8, essence_rune_dust = 2 },
	-- OT-157: the Rust Lands pack (the rare toolkit holds the genre essence, like the other rares)
	fuel_can = { per = 2, scrap_metal = 1 },
	spare_tyre = { rubber = 1 },
	tin_can = { per = 3, scrap_metal = 1 },
	shortwave_radio = { wire = 2, plastic = 1 },
	scrap_toolkit = { scrap_metal = 1, leather = 1, essence_cell = 1 },
	-- Cartoon loot pack (OT-182)
	rubber_duck = { per = 2, rubber = 1 },
	party_popper = { per = 3, paper = 1 },
	wind_up_key = { mech_parts = 1 },
	patchwork_plush = { cloth = 2 },
	coil_spring = { scrap_metal = 1, mech_parts = 1 },
	golden_kazoo = { precious_metal = 2 },
	ringmaster_figurine = { mech_parts = 2, plastic = 1, essence_putty = 1 },
	gumball_machine = { precious_metal = 4, glass = 2, essence_putty = 2 },
}

local entries: { [string]: Entry } = {}
for id, raw in yields do
	local gives: Yield = {}
	for k, n in raw do
		if k ~= "per" then
			gives[k] = n
		end
	end
	entries[id] = table.freeze({ gives = table.freeze(gives), per = raw.per or 1 })
end
Salvage.Yields = table.freeze(entries)

-- The yield of one salvage action and how many of the item it takes, or nil when the item
-- has no yield (unknown ids, components, faction-exclusive stock).
function Salvage.yield(itemId: string): (Yield?, number)
	local e = entries[itemId]
	if not e then
		return nil, 0
	end
	return e.gives, e.per
end

-- The trader value of a yield (sum of component value x count).
function Salvage.value(gives: Yield): number
	local total = 0
	for id, n in gives do
		local c = ItemDb.get(id)
		total += (if c then c.value else 0) * n
	end
	return total
end

-- Whether this can go on the bench. `item` is an item id, or a stash entry or weapon instance
-- ({ id = catalogId, bound = true?, crafted = true? }).
function Salvage.canSalvage(item: any): boolean
	local id = if type(item) == "string" then item elseif type(item) == "table" then item.id else nil
	if type(id) ~= "string" then
		return false
	end
	if type(item) == "table" and (item.bound == true or item.crafted == true) then
		return false
	end
	local def = ItemDb.get(id)
	if not def or def.category == "component" or def.exclusiveTo ~= nil then
		return false
	end
	return entries[id] ~= nil
end

return Salvage
