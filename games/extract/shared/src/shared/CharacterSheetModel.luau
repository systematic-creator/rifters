--!strict
local LevelCurve = require(script.Parent.LevelCurve)
local GearSlots = require(script.Parent.GearSlots)
local ClassProfile = require(script.Parent.ClassProfile)
local ClassKits = require(script.Parent.ClassKits)
local SkillLevels = require(script.Parent.SkillLevels)
local Titles = require(script.Parent.Titles)

local CharacterSheetModel = {}
local blank = "—"
export type Page = { name: string, rows: { string } }

local function record(v: any): any
	return if type(v) == "table" then v else {}
end

local function count(v: any): number?
	return if type(v) == "number" and v >= 0 and v < math.huge and v % 1 == 0 then v else nil
end

function CharacterSheetModel.build(raw: any, replicatedClass: any?)
	local state = record(raw)
	local xp = count(state.xp)
	local level = if xp then LevelCurve.level(xp) else count(state.level)
	if level and (level < 1 or level > LevelCurve.Cap) then
		level = nil
	end
	local progress = if xp then LevelCurve.progress(xp) else nil
	local xpText = blank
	if xp and level then
		local start = LevelCurve.total(level)
		xpText = if level == LevelCurve.Cap
			then `{xp} · Max level`
			else `{xp - start} / {LevelCurve.total(level + 1) - start}`
	end
	local pages: { Page } = {}
	local function page(name: string, rows: { string })
		table.insert(pages, { name = name, rows = rows })
	end
	local stats = record(state.stats)
	-- D39 grants one free point per level gained regardless of class growth.
	local earned = if level then LevelCurve.statPoints(level, 2).free else nil
	page("Overview", {
		`Level  {level or blank}`,
		`XP  {xpText}`,
		`Free points earned  {earned or blank}`,
		`Raids  {count(stats.raids) or blank}   Extracts  {count(stats.extracts) or blank}   Deaths  {count(
			stats.deaths
		) or blank}`,
	})
	local attributes = record(state.attributes or stats)
	local rows: { string } = {}
	for _, name in { "Might", "Agility", "Vigor", "Wits", "Craft", "Arcana" } do
		table.insert(rows, `{name}  {count(attributes[string.lower(name)]) or blank}`)
	end
	page("Stats", rows)

	-- Packed inventory UIDs are separate from OT-288 equipment.
	local equipped = record(state.equipped or state.equippedGear)
	local valid: any = {}
	local gearRows: { string } = {}
	for _, slot in GearSlots.Slots do
		local piece = equipped[slot]
		local value = blank
		if GearSlots.valid(piece) and piece.slot == slot and count(GearSlots.power(piece)) then
			valid[slot] = piece
			value = `{GearSlots.displayName(piece)} · {GearSlots.power(piece)} power`
		end
		table.insert(gearRows, `{GearSlots.SlotNames[slot]}  {value}`)
	end
	local power = if next(valid) then GearSlots.loadoutPower(valid) else nil
	page(`Gear power  {power or blank}`, gearRows)

	local class = ClassProfile.of(state) or ClassProfile.sanitize(replicatedClass)
	if class then
		local kit = ClassKits.forClass(class)
		local skills: { string } = {}
		for i, skill in kit.skills do
			local unlock = ClassKits.SlotLevels[i]
			local status = if level and level >= unlock then `{skill.cooldown}s cooldown` else `Level {unlock}`
			table.insert(skills, `{skill.name} · {status}`)
		end
		page(`Kit · {kit.name}`, skills)
	else
		page("Class kit", { blank })
	end

	local levels: { [string]: number } = {}
	local skillRows: { string } = {}
	for _, id in SkillLevels.Ids do
		local points = count(record(state.skills)[id])
		levels[id] = if points then SkillLevels.level(points) else 0
		table.insert(skillRows, `{SkillLevels.Names[id]}  {if points then levels[id] else blank}`)
	end
	page("Skill levels", skillRows)
	local known: { [string]: boolean } = {}
	for key, id in record(state.titles) do
		local title = Titles.get(if id == true then key else id)
		if title then
			known[title.id] = true
		end
	end
	local names: { string } = {}
	for _, title in Titles.List do
		if known[title.id] or Titles.meets(title, levels, level or 0) then
			table.insert(names, title.name)
		end
	end
	if #names == 0 then
		table.insert(names, blank)
	end
	for i = 1, #names, 6 do
		page("Titles", { table.unpack(names, i, math.min(i + 5, #names)) })
	end
	return { pages = pages, level = level, progress = progress, gearPower = power }
end
return CharacterSheetModel
