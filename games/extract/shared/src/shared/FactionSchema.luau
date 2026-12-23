--!strict
-- Validates one faction data file (pure). Used at server start (an invalid faction is
-- skipped with a warning) and by the Lune tests (an invalid faction fails CI).
-- The rules are the FACTION CONTRACT: games/extract/docs/factions.md.
local FactionSchema = {}

FactionSchema.Genres = { "horror", "fantasy", "scifi", "cartoon", "postapoc", "western", "cyberpunk" }
FactionSchema.Statuses = { "open", "stub" }
FactionSchema.QuestKinds = { "extract_items", "deliver_items", "survive_raids", "drive_off" }
FactionSchema.Rotations = { "daily", "weekly" }
FactionSchema.Materials = {
	"Wood",
	"WoodPlanks",
	"Metal",
	"DiamondPlate",
	"Brick",
	"Concrete",
	"Fabric",
	"Neon",
	"SmoothPlastic",
	"Slate",
	"Sand",
	"Ice",
	"Glass",
}
FactionSchema.Hats = { "none", "hood", "wide_hat", "top_hat", "helmet", "cap", "crown", "antenna" }
FactionSchema.TierCount = 5
FactionSchema.RequireCpOnly = true

-- Exact pre-D34 surcharges. Keep the existing coin offers working, but never accept
-- a new two-currency offer. Remove this compatibility path when these offers retire.
local legacySurcharge: { [string]: { string | number } } = {
	horror_fire_axe = { "horror", "fire_axe", 460, 40 },
	horror_ritual_dagger = { "horror", "ritual_dagger", 1400, 200 },
	fantasy_fire_axe = { "fantasy", "fire_axe", 460, 40 },
	fantasy_ritual_dagger = { "fantasy", "ritual_dagger", 1400, 200 },
	scifi_emergency_axe = { "scifi", "fire_axe", 440, 50 },
	cartoon_medkit = { "cartoon", "medkit", 100, 35 },
	postapoc_fire_axe = { "postapoc", "fire_axe", 470, 80 },
	western_fire_axe = { "western", "fire_axe", 480, 125 },
	cyberpunk_medkit = { "cyberpunk", "medkit", 95, 35 },
}
FactionSchema.WeaponMarkup = 2 -- weapons cost at least 2x their sell value

local function num(v: any, lo: number, hi: number): boolean
	return type(v) == "number" and v == v and v >= lo and v <= hi
end
local function int(v: any, lo: number, hi: number): boolean
	return num(v, lo, hi) and v == math.floor(v)
end
local function rgb(v: any): boolean
	return type(v) == "table" and num(v[1], 0, 255) and num(v[2], 0, 255) and num(v[3], 0, 255)
end
local function str(v: any, maxLen: number): boolean
	return type(v) == "string" and #v > 0 and #v <= maxLen
end
local function snake(v: any): boolean
	return type(v) == "string" and string.match(v, "^[a-z][a-z0-9_]*$") ~= nil and #v <= 32
end

-- Optional dependency injection for the standalone Luau tests; Roblox resolves the
-- catalogs through sibling modules. Coin-only factions need neither.
function FactionSchema.validate(f: any, itemDb: any, mapList: { any }, deps: any?): (boolean, { string })
	local errs: { string } = {}
	local function check(cond: boolean, msg: string)
		if not cond then
			table.insert(errs, msg)
		end
	end
	if type(f) ~= "table" then
		return false, { "faction must be a table" }
	end
	local id = tostring(f.id)
	check(snake(f.id), "id: lowercase a-z0-9_")
	check(str(f.name, 40), id .. ".name: 1-40 chars")
	check(
		table.find(FactionSchema.Genres, f.genre) ~= nil,
		id .. ".genre: one of " .. table.concat(FactionSchema.Genres, ", ")
	)
	check(table.find(FactionSchema.Statuses, f.status) ~= nil, id .. ".status: open | stub")
	check(str(f.description, 200), id .. ".description: 1-200 chars")
	check(int(f.order, 1, 7), id .. ".order: 1-7 (booth position in the hub)")
	if f.homeMap ~= nil then
		local found = false
		for _, m in mapList do
			found = found or m.id == f.homeMap
		end
		check(found, id .. ".homeMap: not in MapList")
	end

	local npc = f.npc
	check(type(npc) == "table", id .. ".npc")
	if type(npc) == "table" then
		check(str(npc.name, 30), id .. ".npc.name: 1-30 chars")
		check(str(npc.title, 30), id .. ".npc.title: 1-30 chars")
		check(rgb(npc.body) and rgb(npc.head) and rgb(npc.accent), id .. ".npc: body, head, accent {r,g,b}")
		check(
			table.find(FactionSchema.Hats, npc.hat) ~= nil,
			id .. ".npc.hat: one of " .. table.concat(FactionSchema.Hats, ", ")
		)
		check(type(npc.greeting) == "string" and #npc.greeting <= 120, id .. ".npc.greeting: up to 120 chars")
	end
	local booth = f.booth
	check(type(booth) == "table", id .. ".booth")
	if type(booth) == "table" then
		check(rgb(booth.color) and rgb(booth.accent), id .. ".booth: color, accent {r,g,b}")
		check(str(booth.sign, 16), id .. ".booth.sign: 1-16 chars")
		check(
			table.find(FactionSchema.Materials, booth.material) ~= nil,
			id .. ".booth.material: one of " .. table.concat(FactionSchema.Materials, ", ")
		)
	end

	-- tiers: exactly 5, the first at 0 CP, strictly ascending
	local tiers = f.tiers
	check(type(tiers) == "table" and #tiers == FactionSchema.TierCount, id .. ".tiers: exactly 5")
	if type(tiers) == "table" then
		local last = -1
		for i, t in tiers do
			check(type(t) == "table" and str(t.name, 24), `{id}.tiers[{i}].name`)
			local minCp = if i == 1 then 0 else last + 50
			check(type(t) == "table" and int(t.cp, 0, 1e7) and t.cp >= minCp, `{id}.tiers[{i}].cp: 0, then +50 or more`)
			if type(t) == "table" and type(t.cp) == "number" then
				last = t.cp
			end
		end
		check(type(tiers[1]) == "table" and tiers[1].cp == 0, id .. ".tiers[1].cp: 0")
	end

	check(num(f.cpPerCoin, 0, 1), id .. ".cpPerCoin: 0-1")
	check(type(f.sellItems) == "table", id .. ".sellItems: list of item ids")
	for _, itemId in f.sellItems or {} do
		check(itemDb.get(itemId) ~= nil, `{id}.sellItems: unknown item {itemId}`)
	end
	check(
		type(f.rotation) == "table" and int(f.rotation.daily, 0, 5) and int(f.rotation.weekly, 0, 3),
		id .. ".rotation: daily 0-5, weekly 0-3"
	)

	-- All offers in the same shop must use the same payment mode.
	local offerIds: { [string]: boolean } = {}
	local sold: { [string]: boolean } = {}
	local hasCoins, hasCp = false, false
	check(type(f.shop) == "table", id .. ".shop: list")
	local shop = if type(f.shop) == "table" then f.shop else {}
	for i, o in shop do
		local where = `{id}.shop[{i}]`
		if type(o) ~= "table" then
			check(false, where .. ": offer must be a table")
			continue
		end
		check(snake(o.id) and not offerIds[o.id], where .. ".id: unique snake_case")
		if type(o.id) == "string" then
			offerIds[o.id] = true
		end
		local item = if type(o.itemId) == "string" then itemDb.get(o.itemId) else nil
		if type(o.itemId) == "string" then
			sold[o.itemId] = true
		end
		local tierOK = int(o.tier, 1, FactionSchema.TierCount)
		check(tierOK, where .. ".tier: 1-5")
		local hasWeaponSpec = o.rarity ~= nil or o.level ~= nil or o.prefixes ~= nil
		if o.price == nil then
			hasCp = true
			check(int(o.cpPrice, 1, 5000), where .. ".cpPrice: whole CP 1-5000")
			check((o.itemId ~= nil) ~= (o.cosmeticId ~= nil), where .. ": exactly one of itemId or cosmeticId")
			if not deps and script ~= nil then
				deps = {
					cosmetics = require(script.Parent.Cosmetics),
					affix = require(script.Parent.WeaponAffix),
					config = require(script.Parent.Config).WeaponAffix,
				}
			end
			if o.itemId ~= nil then
				check(item ~= nil, where .. ".itemId: unknown item")
				if item then
					check(
						item.exclusiveTo == f.id or (f.id == "horror" and o.itemId == "ritual_dagger"),
						where .. ".itemId: not exclusive to this faction"
					)
					if item.category == "weapon" then
						if tierOK and deps then
							local spec, err = deps.affix.checkOffer(o, item, deps.config)
							check(spec ~= nil, where .. "." .. (err or "weapon spec"))
						else
							check(deps ~= nil, where .. ": weapon rules unavailable")
						end
					else
						check(not hasWeaponSpec, where .. ": affixes apply only to weapons")
						if int(o.cpPrice, 1, 5000) then
							check(item.value * 100 <= o.cpPrice * 35, where .. ": sell value exceeds 35% of CP price")
						end
					end
				end
			elseif o.cosmeticId ~= nil then
				local cosmetic = if deps and type(o.cosmeticId) == "string"
					then deps.cosmetics.get(o.cosmeticId)
					else nil
				check(cosmetic ~= nil and cosmetic.faction == f.id, where .. ".cosmeticId: not from this faction")
				check(not hasWeaponSpec, where .. ": affixes apply only to weapons")
			end
		else
			hasCoins = true
			check(item ~= nil, where .. ".itemId: unknown item")
			check(o.cosmeticId == nil and not hasWeaponSpec, where .. ": not a legacy coin offer")
			check(int(o.price, 1, 1e6), where .. ".price: whole coins")
			if o.cpPrice ~= nil then
				local old = if type(o.id) == "string" then legacySurcharge[o.id] else nil
				check(
					old ~= nil and old[1] == f.id and old[2] == o.itemId and old[3] == o.price and old[4] == o.cpPrice,
					where .. ": a CP offer cannot also have a coin price"
				)
			end
			if item and type(o.price) == "number" then
				check(o.price > item.value, where .. ".price: above the trader's price")
				if item.category == "weapon" then
					check(
						o.price >= item.value * FactionSchema.WeaponMarkup,
						where .. ".price: weapons at least 2x value"
					)
				end
			end
		end
	end
	check(not (hasCoins and hasCp), id .. ".shop: cannot mix coin and CP offers")
	if FactionSchema.RequireCpOnly and f.status == "open" then
		check(hasCp and not hasCoins, id .. ".shop: open factions must use CP only")
	end

	-- quests
	local questIds: { [string]: boolean } = {}
	check(type(f.quests) == "table", id .. ".quests: list")
	for i, q in f.quests or {} do
		local where = `{id}.quests[{i}]`
		check(snake(q.id) and not questIds[q.id], where .. ".id: unique snake_case")
		questIds[q.id] = true
		check(str(q.name, 40), where .. ".name: 1-40 chars")
		check(str(q.text, 160), where .. ".text: 1-160 chars")
		check(table.find(FactionSchema.Rotations, q.rotation) ~= nil, where .. ".rotation: daily | weekly")
		check(table.find(FactionSchema.QuestKinds, q.kind) ~= nil, where .. ".kind")
		check(int(q.count, 1, 100), where .. ".count: 1-100")
		if q.kind == "extract_items" or q.kind == "deliver_items" then
			check(type(q.items) == "table" and #q.items > 0, where .. ".items: at least one item id")
			for _, itemId in q.items or {} do
				local item = itemDb.get(itemId)
				check(item ~= nil, `{where}.items: unknown item {itemId}`)
				check(not item or item.exclusiveTo == nil, `{where}.items: {itemId} is faction-exclusive`)
				-- same-faction buy-then-deliver: never accept an item this shop sells
				if q.kind == "deliver_items" then
					check(not sold[itemId], `{where}.items: {itemId} is sold in this shop (buy-then-deliver loop)`)
				end
			end
		end
		if q.maps ~= nil then
			check(q.kind == "survive_raids", where .. ".maps: only for survive_raids")
			for _, mapId in q.maps do
				local found = false
				for _, m in mapList do
					found = found or m.id == mapId
				end
				check(found, `{where}.maps: unknown map {mapId}`)
			end
		end
		local r = q.rewards
		check(type(r) == "table", where .. ".rewards")
		if type(r) == "table" then
			check(r.coins == nil or int(r.coins, 0, 5000), where .. ".rewards.coins: 0-5000")
			check(r.cp == nil or int(r.cp, 0, 1000), where .. ".rewards.cp: 0-1000")
			check((r.coins or 0) + (r.cp or 0) > 0 or r.items ~= nil, where .. ".rewards: give something")
			for itemId, n in r.items or {} do
				local item = itemDb.get(itemId)
				check(item ~= nil and not item.exclusiveTo and int(n, 1, 20), `{where}.rewards.items: {itemId}`)
			end
		end
	end
	if f.status == "open" then
		check(#shop >= 4, id .. ": an open faction sells at least 4 offers")
		check(#(f.quests or {}) >= 6, id .. ": an open faction has at least 6 quests")
		check(#(f.sellItems or {}) >= 1, id .. ": an open faction buys at least one genre item")
	end
	return #errs == 0, errs
end

return FactionSchema
