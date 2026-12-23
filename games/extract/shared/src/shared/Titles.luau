--!strict
-- Unlockable titles (OT-291, Bible rev 39 D169 and rev 40 D170): player-facing names earned at
-- skill and character level milestones. Pure: nothing is stored; a title is unlocked when its
-- requirement holds for the levels given (SkillLevels.levels and the character level). Titles
-- are cosmetic: no stats, never sold, never tied to faction CP. Showing and choosing one is
-- follow-up work.
local Titles = {}

export type Requirement = { skill: string?, character: boolean?, level: number, all: boolean? }
export type Title = { id: string, name: string, requires: Requirement }

local function t(id: string, name: string, requires: Requirement): Title
	return table.freeze({ id = id, name = name, requires = table.freeze(requires) })
end

-- In unlock order within each group. `all` means every skill at that level.
Titles.List = table.freeze({
	-- character level (LevelCurve, cap 50)
	t("fresh_rifter", "Fresh Rifter", { character = true, level = 1 }),
	t("seasoned_rifter", "Seasoned Rifter", { character = true, level = 15 }),
	t("veteran_rifter", "Veteran Rifter", { character = true, level = 30 }),
	t("realm_warden", "Realm Warden", { character = true, level = 50 }),
	-- skills (SkillLevels, cap 50)
	t("brawler", "Brawler", { skill = "combat", level = 20 }),
	t("rift_champion", "Rift Champion", { skill = "combat", level = 50 }),
	t("scrapper", "Scrapper", { skill = "salvaging", level = 20 }),
	t("salvage_king", "Salvage Master", { skill = "salvaging", level = 50 }),
	t("pathfinder", "Pathfinder", { skill = "foraging", level = 20 }),
	t("wildkeeper", "Wildkeeper", { skill = "foraging", level = 50 }),
	t("forgehand", "Forgehand", { skill = "smithing", level = 20 }),
	t("master_smith", "Master Smith", { skill = "smithing", level = 50 }),
	t("tinkerer", "Tinkerer", { skill = "alchemy", level = 20 }),
	t("rift_alchemist", "Rift Alchemist", { skill = "alchemy", level = 50 }),
	t("quiet_step", "Quiet Step", { skill = "stealth", level = 20 }),
	t("unseen", "The Unseen", { skill = "stealth", level = 50 }),
	-- every skill
	t("jack_of_trades", "Jack of All Trades", { all = true, level = 20 }),
	t("rift_legend", "Rift Legend", { all = true, level = 50 }),
})

local byId: { [string]: Title } = {}
for _, title in Titles.List do
	byId[title.id] = title
end

function Titles.get(id: any): Title?
	return if type(id) == "string" then byId[id] else nil
end

-- Whether a title's requirement holds. `skills` is { [skill] = level } (SkillLevels.levels),
-- `character` the character level.
function Titles.meets(title: Title, skills: { [string]: number }, character: number): boolean
	local r = title.requires
	if r.character then
		return (character or 1) >= r.level
	elseif r.all then
		local any = false
		for _, level in skills do
			any = true
			if level < r.level then
				return false
			end
		end
		return any
	elseif r.skill then
		return (skills[r.skill] or 1) >= r.level
	end
	return false
end

-- Every unlocked title, in List order.
function Titles.unlocked(skills: { [string]: number }, character: number): { Title }
	local out: { Title } = {}
	for _, title in Titles.List do
		if Titles.meets(title, skills, character) then
			table.insert(out, title)
		end
	end
	return out
end

return table.freeze(Titles)
