--!strict
local Sheet = require(script.Parent.CharacterSheetModel)
local GearSlots = require(script.Parent.GearSlots)
local SkillLevels = require(script.Parent.SkillLevels)
local ClassKits = require(script.Parent.ClassKits)
local ClassProfile = require(script.Parent.ClassProfile)
local ItemDb = if script == nil or (type(script.Parent) == "table" and not (script.Parent :: any).ItemDb)
	then nil
	else require(script.Parent.ItemDb)

local Menu = {}
Menu.Tabs = table.freeze({ "character", "loadout", "inventory", "skills" })
Menu.Labels = table.freeze({
	character = "Character",
	loadout = "Loadout",
	inventory = "Inventory",
	skills = "Skills",
})

local blank = "—"
local pageSize = 6

local function record(v: any): { [string]: any }
	return if type(v) == "table" then v else {}
end

local function count(v: any): number?
	return if type(v) == "number" and v >= 0 and v < math.huge and v == v and v % 1 == 0 then v else nil
end

local function amount(v: any): number?
	return if type(v) == "number" and v >= 0 and v < math.huge and v == v then v else nil
end

local function skillLevel(v: any): number?
	local n = count(v)
	if not n or n < 1 then
		return nil
	end
	if type(SkillLevels) == "table" and type(SkillLevels.Cap) == "number" and n > SkillLevels.Cap then
		return nil
	end
	return n
end

local function itemDef(id: any): any
	if type(id) ~= "string" or type(ItemDb) ~= "table" or type(ItemDb.get) ~= "function" then
		return nil
	end
	local def = ItemDb.get(id)
	return if type(def) == "table" then def else nil
end

local function itemName(id: any): string
	local def = itemDef(id)
	if def and type(def.name) == "string" and def.name ~= "" then
		return def.name
	end
	return if type(id) == "string" and id ~= "" then id else blank
end

local function itemCategory(id: any): string?
	local def = itemDef(id)
	return if def and type(def.category) == "string" then def.category else nil
end

-- Faction healing and battery items are consumables wherever their genre files them
-- (spec 01 section 8.2).
local function fieldUse(id: any): boolean
	local def = itemDef(id)
	return def ~= nil and (def.use == "heal" or def.use == "battery")
end

local function sortedCounts(v: any): { { id: string, n: number, name: string } }
	local out: { { id: string, n: number, name: string } } = {}
	for id, raw in record(v) do
		local n = count(raw)
		if type(id) == "string" and n and n > 0 then
			table.insert(out, { id = id, n = n, name = itemName(id) })
		end
	end
	table.sort(out, function(a, b)
		if a.name ~= b.name then
			return a.name < b.name
		end
		return a.id < b.id
	end)
	return out
end

local function gearList(snapshot: { [string]: any }): { any }
	local out: { any } = {}
	if type(snapshot.gear) == "table" then
		for _, g in snapshot.gear do
			if type(g) == "table" then
				table.insert(out, g)
			end
		end
	end
	return out
end

local function loadoutUids(snapshot: { [string]: any }): { [string]: boolean }
	local out: { [string]: boolean } = {}
	if type(snapshot.loadoutGear) == "table" then
		for _, uid in snapshot.loadoutGear do
			if type(uid) == "string" then
				out[uid] = true
			end
		end
	end
	return out
end

local function isPacked(g: any, uids: { [string]: boolean }): boolean
	if g.packed == true then
		return true
	end
	return type(g.uid) == "string" and uids[g.uid] == true
end

local function gearName(g: any): string
	if type(g.name) == "string" and g.name ~= "" then
		return g.name
	end
	return itemName(g.id)
end

local function paginate(name: string, rows: { string }): { any }
	if #rows == 0 then
		return { { name = name, rows = { blank } } }
	end
	local pages: { any } = {}
	for i = 1, #rows, pageSize do
		local chunk: { string } = {}
		for j = i, math.min(i + pageSize - 1, #rows) do
			table.insert(chunk, rows[j])
		end
		table.insert(pages, { name = name, rows = chunk })
	end
	return pages
end

-- Extra data the client already has: skill levels (levels, not XP) and the
-- latest Blacksmith view. Both may arrive as fields of `extra`, as a bare
-- skill-level map, as a bare Blacksmith view, or as the fifth argument.
local function resolveExtra(snapshot: { [string]: any }, extra: any, fifth: any): (any, any)
	local levels: any = nil
	local view: any = nil
	local function absorb(source: any)
		if type(source) ~= "table" then
			return
		end
		if type(source.pieces) == "table" then
			view = source
		elseif type(source[1]) == "table" and type((source[1] :: any).slot) == "string" then
			view = { pieces = source }
		end
		for _, key in { "blacksmith", "blacksmithView", "blacksmithState", "view" } do
			if type(source[key]) == "table" then
				absorb(source[key])
			end
		end
		for _, key in { "skillLevels", "skillLevel", "levels" } do
			if type(source[key]) == "table" then
				levels = source[key]
			end
		end
		if levels == nil and type(SkillLevels) == "table" and type(SkillLevels.Ids) == "table" then
			for _, id in SkillLevels.Ids do
				if source[id] ~= nil then
					levels = source
					break
				end
			end
		end
	end
	absorb(extra)
	absorb(fifth)
	if view == nil then
		absorb(record(snapshot.blacksmith))
		if view == nil then
			absorb(record(snapshot.blacksmithView))
		end
	end
	if levels == nil and type(snapshot.skillLevels) == "table" then
		levels = snapshot.skillLevels
	end
	return levels, view
end

local function loadoutPages(snapshot: { [string]: any }, view: any): { any }
	local rows: { string } = {}
	local slots = count(snapshot.loadoutSlots)
	local weight = amount(snapshot.loadoutWeight)
	local capacity = record(snapshot.capacity)
	local capSlots = count(capacity.slots)
	local capWeight = amount(capacity.maxWeight)
	if slots ~= nil or weight ~= nil or capSlots ~= nil or capWeight ~= nil then
		local slotText = `Slots {slots or blank}`
		if capSlots ~= nil then
			slotText ..= ` / {capSlots}`
		end
		local weightText = `Weight {weight or blank}`
		if capWeight ~= nil then
			weightText ..= ` / {capWeight}`
		end
		table.insert(rows, if weight ~= nil or capWeight ~= nil then `{slotText} · {weightText}` else slotText)
	end

	local gear = gearList(snapshot)
	local uids = loadoutUids(snapshot)
	local packed: { any } = {}
	local packedById: { [string]: number } = {}
	local seenUid: { [string]: boolean } = {}
	for _, g in gear do
		if isPacked(g, uids) then
			table.insert(packed, g)
			if type(g.uid) == "string" then
				seenUid[g.uid] = true
			end
			if type(g.id) == "string" then
				packedById[g.id] = (packedById[g.id] or 0) + 1
			end
		end
	end
	for uid in uids do
		if not seenUid[uid] then
			table.insert(packed, { uid = uid })
		end
	end
	table.sort(packed, function(a, b)
		local an, bn = gearName(a), gearName(b)
		if an ~= bn then
			return an < bn
		end
		return tostring(a.uid or "") < tostring(b.uid or "")
	end)

	local itemRows: { string } = {}
	for _, entry in sortedCounts(snapshot.loadout) do
		local left = entry.n - (packedById[entry.id] or 0)
		if left > 0 then
			table.insert(itemRows, `{entry.name} x{left}`)
		end
	end
	for _, row in itemRows do
		table.insert(rows, row)
	end
	for _, g in packed do
		table.insert(rows, gearName(g))
	end
	if #itemRows == 0 and #packed == 0 then
		table.insert(rows, blank)
	end

	local pieces: { any } = {}
	if type(view) == "table" and type(view.pieces) == "table" then
		pieces = view.pieces
	end
	local hasView = type(view) == "table" and type(view.pieces) == "table"
	for _, slot in GearSlots.Slots do
		local value = blank
		if hasView then
			for _, p in pieces do
				if type(p) == "table" and p.slot == slot and p.equipped == true then
					if type(p.name) == "string" and p.name ~= "" then
						value = p.name
					elseif type(p.rarity) == "string" or amount(p.itemLevel) ~= nil then
						local rarity = if type(p.rarity) == "string" then p.rarity else blank
						local lvl = amount(p.itemLevel)
						value = if lvl then `{rarity} Lv {lvl}` else rarity
					end
					break
				end
			end
		end
		table.insert(rows, `{GearSlots.SlotNames[slot]}  {value}`)
	end
	if not hasView then
		table.insert(rows, "Equipped gear: see the Blacksmith")
	end
	return paginate(Menu.Labels.loadout, rows)
end

local function inventoryPages(snapshot: { [string]: any }): { any }
	local gear = gearList(snapshot)
	local uids = loadoutUids(snapshot)
	local totalById: { [string]: number } = {}
	local stashedGear: { any } = {}
	for _, g in gear do
		if type(g.id) == "string" then
			totalById[g.id] = (totalById[g.id] or 0) + 1
		end
		if not isPacked(g, uids) then
			table.insert(stashedGear, g)
		end
	end
	table.sort(stashedGear, function(a, b)
		local an, bn = gearName(a), gearName(b)
		if an ~= bn then
			return an < bn
		end
		return tostring(a.uid or "") < tostring(b.uid or "")
	end)

	local buckets: { [string]: { string } } = {
		Gear = {},
		Consumables = {},
		Materials = {},
		Loot = {},
	}
	for _, g in stashedGear do
		table.insert(buckets.Gear, gearName(g))
	end
	for _, entry in sortedCounts(snapshot.stash) do
		local category = itemCategory(entry.id)
		local bucket: string
		local n = entry.n
		if category == "weapon" then
			bucket = "Gear"
			n = entry.n - (totalById[entry.id] or 0)
			if n <= 0 then
				continue
			end
		elseif category == "consumable" or category == "supply" or fieldUse(entry.id) then
			bucket = "Consumables"
		elseif category == "component" then
			bucket = "Materials"
		else
			bucket = "Loot"
		end
		table.insert(buckets[bucket], `{entry.name} x{n}`)
	end
	-- Gear instances come first; keep each bucket sorted after merging counts.
	for _, name in { "Consumables", "Materials", "Loot" } do
		table.sort(buckets[name])
	end
	-- Gear: instances (already sorted) followed by sorted plain weapon counts.
	local gearCounts: { string } = {}
	local gearInstances: { string } = {}
	for _, row in buckets.Gear do
		-- Rows from counts carry an " xN" suffix; instances do not.
		if string.find(row, " x%d+$") then
			table.insert(gearCounts, row)
		else
			table.insert(gearInstances, row)
		end
	end
	table.sort(gearCounts)
	buckets.Gear = gearInstances
	for _, row in gearCounts do
		table.insert(buckets.Gear, row)
	end

	local pages: { any } = {}
	for _, name in { "Gear", "Consumables", "Materials", "Loot" } do
		for _, page in paginate(name, buckets[name]) do
			table.insert(pages, page)
		end
	end
	return pages
end

local function skillsPages(snapshot: { [string]: any }, class: any, levelsRaw: any): { any }
	local rows: { string } = {}
	local explicit: { [string]: any } = record(levelsRaw)
	local hasExplicit = levelsRaw ~= nil
	for _, id in SkillLevels.Ids do
		local value: number? = nil
		if hasExplicit then
			value = skillLevel(explicit[id])
		elseif type(snapshot.skills) == "table" and type(record(snapshot.skills)[id]) == "number" then
			local xp = amount(record(snapshot.skills)[id])
			if xp ~= nil and type(SkillLevels.level) == "function" then
				value = SkillLevels.level(xp)
			end
		end
		local row = `{SkillLevels.Names[id]}  {value or blank}`
		if value then
			local goal = "All unlocks earned"
			for _, unlock in SkillLevels.Unlocks[id] do
				if unlock.level > value and unlock.level <= SkillLevels.Cap then
					goal = `Next: {unlock.name} (Lv {unlock.level})`
					break
				end
			end
			row ..= ` · {goal}`
		end
		table.insert(rows, row)
	end
	local pages = paginate(Menu.Labels.skills, rows)
	local picked = ClassProfile.of(snapshot) or ClassProfile.sanitize(class)
	if picked then
		local kit = ClassKits.forClass(picked)
		local kitRows: { string } = {}
		for i, skill in kit.skills do
			local unlock = ClassKits.SlotLevels[i] or 1
			table.insert(kitRows, `{skill.name} · Level {unlock}`)
		end
		if #kitRows > 0 then
			for _, page in paginate(`Kit · {kit.name}`, kitRows) do
				table.insert(pages, page)
			end
		end
	end
	return pages
end

function Menu.step(tab: string, delta: number): string
	local index = table.find(Menu.Tabs, tab) or 1
	return Menu.Tabs[(index - 1 + delta) % #Menu.Tabs + 1]
end

function Menu.build(tab: string, snapshot: any, class: any?, extra: any?, fifth: any?)
	if tab == "character" then
		local sheet = Sheet.build(snapshot, class)
		return sheet.pages, sheet.progress
	end
	local state = record(snapshot)
	local levelsRaw, view = resolveExtra(state, extra, fifth)
	if tab == "loadout" then
		return loadoutPages(state, view), nil
	elseif tab == "inventory" then
		return inventoryPages(state), nil
	elseif tab == "skills" then
		return skillsPages(state, class, levelsRaw), nil
	end
	return { { name = Menu.Labels[tab] or blank, rows = { blank } } }, nil
end

return Menu
