--!strict
-- Spec 09 §8. Claims are separate from the compact CodexSave. Persist the
-- returned claims together with the Credits and titles in one update.
local Catalog = require(script.Parent.CodexCatalog)
local Model = require(script.Parent.CodexModel)

local CodexRewards = {}
export type Claims = { [string]: boolean }

local realmByRegion: { [string]: string } = {
	slasher_town = "lanterns_rest",
	forest_cabin = "lanterns_rest",
	dust_creek = "rust_lands",
	rust_junction = "rust_lands",
}

local function percent(done: number, total: number): number
	return if total == 0 then 0 else 100 * done / total
end

function CodexRewards.completion(save: Model.CodexSave, realm: string)
	local known, creatures = 0, 0
	for _, entry in Catalog.creatures() do
		if realmByRegion[entry.region] == realm then
			creatures += 1
			if Model.stage(save, entry.enemyId) >= 2 then
				known += 1
			end
		end
	end

	-- Count published pages only. Hidden quest unlocks can exist in the
	-- save, and Rust Junction has a region page but no boss page yet.
	local unlocked, pages = 0, 0
	for _, page in Catalog.lore() do
		local regional = page.region ~= nil and realmByRegion[page.region] == realm
		if
			(page.group == "realm" and page.id == "realm_" .. realm)
			or (regional and (page.group == "region" or page.group == "boss"))
		then
			pages += 1
			if Model.hasLore(save, page.id) then
				unlocked += 1
			end
		end
	end
	return { bestiary = percent(known, creatures), lore = percent(unlocked, pages) }
end

-- D391: these Credits bypass all caps. Each title ID doubles as the claim key.
function CodexRewards.claim(save: Model.CodexSave, realm: string, claimed: Claims)
	local progress = CodexRewards.completion(save, realm)
	local claims = table.clone(claimed)
	local titleIds: { string } = {}
	local credits = 0

	local function award(track: string, completed: number, threshold: number, amount: number)
		local id = `codex_{realm}_{track}_{threshold}`
		if completed >= threshold and not claims[id] then
			claims[id] = true
			table.insert(titleIds, id)
			credits += amount
		end
	end

	award("bestiary", progress.bestiary, 25, 50)
	award("bestiary", progress.bestiary, 50, 100)
	award("bestiary", progress.bestiary, 100, 150)
	award("lore", progress.lore, 50, 100)
	award("lore", progress.lore, 100, 150)
	return { claims = claims, titleIds = titleIds, credits = credits, fp = 0 }
end

return CodexRewards
