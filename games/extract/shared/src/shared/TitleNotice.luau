--!strict
-- Title unlock notice rules (OT-317, Bible rev 46, D169 follow-up to OT-291). Pure: compares
-- the titles unlocked before and after a level change and returns the newly unlocked titles
-- and the notice text ("Title unlocked: <name>"). Nothing is stored and no title is changed:
-- Titles.luau still decides what is unlocked, this module only decides what is new.
--
-- The first read of the skill attributes and the first character level (from HubState) only
-- record the baseline, so joining never shows old titles. A missing character level (in a
-- raid) only skips character-level titles; missing or malformed skill attributes count as
-- level 1 and a missing or malformed character level is ignored, never an error.
local SkillLevels = require(script.Parent.SkillLevels)
local Titles = require(script.Parent.Titles)

local TitleNotice = {}

export type Title = Titles.Title

export type State = {
	skillsSeen: boolean,
	characterSeen: boolean,
	seen: { [string]: boolean },
}

-- At most a few lines at once, so a big jump never crowds a phone screen (D96 caps).
TitleNotice.MaxLines = 3
-- About 2 to 3 seconds in Full; Reduced shows the same lines for less time (D96).
TitleNotice.DurationFull = 2.5
TitleNotice.DurationReduced = 1.8

local function finite(n: any): boolean
	return type(n) == "number" and n == n and math.abs(n) < math.huge
end

-- One skill level from a raw attribute or snapshot value: a whole level in 1..Cap, and
-- anything missing or malformed counts as level 1.
function TitleNotice.cleanSkillLevel(raw: any): number
	if not finite(raw) then
		return 1
	end
	return math.clamp(math.floor(raw), 1, SkillLevels.Cap)
end

-- The character level from a raw value or a HubState-like table ({ level = n }), or nil
-- when it is missing or malformed: character-level titles are then skipped, never guessed.
function TitleNotice.cleanCharacterLevel(raw: any): number?
	local value = if type(raw) == "table" then raw.level else raw
	if not finite(value) then
		return nil
	end
	local level = math.floor(value)
	if level < 1 or level > SkillLevels.Cap then
		return nil
	end
	return level
end

-- Clean levels for every skill from a raw table keyed by skill id ("combat") or by the
-- player attribute name ("SkillLevel_combat"); a non-table gives every skill at level 1.
function TitleNotice.skillsFrom(raw: any): { [string]: number }
	local out: { [string]: number } = {}
	local source = if type(raw) == "table" then raw else {}
	for _, id in SkillLevels.Ids do
		local value = source[id]
		if value == nil then
			value = source["SkillLevel_" .. id]
		end
		out[id] = TitleNotice.cleanSkillLevel(value)
	end
	return out
end

-- Every title unlocked by raw skill levels and a raw character level, in Titles.List order.
-- A missing character level is passed as 0, which meets no character requirement.
function TitleNotice.unlockedFor(skills: any, character: any): { Title }
	local clean = TitleNotice.skillsFrom(skills)
	local level = TitleNotice.cleanCharacterLevel(character)
	return Titles.unlocked(clean, level or 0)
end

-- The notice line for one title.
function TitleNotice.textFor(title: Title): string
	return `Title unlocked: {title.name}`
end

-- Notice lines for titles, capped at MaxLines so several at once stay a few lines.
function TitleNotice.linesFor(titles: { Title }): { string }
	local lines: { string } = {}
	for _, title in titles do
		if #lines >= TitleNotice.MaxLines then
			break
		end
		table.insert(lines, TitleNotice.textFor(title))
	end
	return lines
end

-- Titles unlocked after a change that were not unlocked before it, in List order, with
-- their notice lines (capped at MaxLines).
function TitleNotice.diff(
	beforeSkills: any,
	beforeCharacter: any,
	afterSkills: any,
	afterCharacter: any
): ({ Title }, { string })
	local before: { [string]: boolean } = {}
	for _, title in TitleNotice.unlockedFor(beforeSkills, beforeCharacter) do
		before[title.id] = true
	end
	local newly: { Title } = {}
	for _, title in TitleNotice.unlockedFor(afterSkills, afterCharacter) do
		if not before[title.id] then
			table.insert(newly, title)
		end
	end
	return newly, TitleNotice.linesFor(newly)
end

-- The Popups mode for a raw setting value; anything unknown is Full.
function TitleNotice.normalizeMode(raw: any): string
	if raw == "Reduced" or raw == "Off" then
		return raw
	end
	return "Full"
end

-- How long the notice stays up in a Popups mode: 0 in Off (hidden), shorter in Reduced.
function TitleNotice.durationFor(raw: any): number
	local mode = TitleNotice.normalizeMode(raw)
	if mode == "Off" then
		return 0
	end
	return if mode == "Reduced" then TitleNotice.DurationReduced else TitleNotice.DurationFull
end

function TitleNotice.newState(): State
	return { skillsSeen = false, characterSeen = false, seen = {} }
end

local function linesOrNil(state: State, newly: { Title }, mode: string): { string }?
	-- Always record what is unlocked, even while Off, so turning popups back on later
	-- never replays a title that unlocked while muted (same rule as HubLevelCard).
	for _, title in newly do
		state.seen[title.id] = true
	end
	if mode == "Off" or #newly == 0 then
		return nil
	end
	return TitleNotice.linesFor(newly)
end

-- Records a skill-attribute read. The first read only records the skill and every-skill
-- titles already unlocked; later reads return the notice lines for newly unlocked ones.
function TitleNotice.observeSkills(state: State, skills: any, popups: any): (State, { string }?)
	local unlocked = TitleNotice.unlockedFor(skills, nil)
	if not state.skillsSeen then
		state.skillsSeen = true
		for _, title in unlocked do
			state.seen[title.id] = true
		end
		return state, nil
	end
	local newly: { Title } = {}
	for _, title in unlocked do
		if not state.seen[title.id] then
			table.insert(newly, title)
		end
	end
	return state, linesOrNil(state, newly, TitleNotice.normalizeMode(popups))
end

-- Records a character level (a raw level or a HubState-like table). The first level only
-- records the character titles already unlocked; a missing or malformed level is ignored
-- and leaves the baseline untouched, so the first real HubState still counts as first.
function TitleNotice.observeCharacter(state: State, character: any, popups: any): (State, { string }?)
	local level = TitleNotice.cleanCharacterLevel(character)
	if level == nil then
		return state, nil
	end
	local unlocked = Titles.unlocked({}, level)
	if not state.characterSeen then
		state.characterSeen = true
		for _, title in unlocked do
			state.seen[title.id] = true
		end
		return state, nil
	end
	local newly: { Title } = {}
	for _, title in unlocked do
		if not state.seen[title.id] then
			table.insert(newly, title)
		end
	end
	return state, linesOrNil(state, newly, TitleNotice.normalizeMode(popups))
end

-- Records one combined read of skills and character level: each side baselines on its own
-- first read, and the notice lines from both sides are merged and capped at MaxLines.
function TitleNotice.observe(state: State?, skills: any, character: any, popups: any): (State, { string }?)
	local current = state or TitleNotice.newState()
	local _, skillLines = TitleNotice.observeSkills(current, skills, popups)
	local _, characterLines = TitleNotice.observeCharacter(current, character, popups)
	local lines: { string } = {}
	if skillLines then
		for _, line in skillLines do
			table.insert(lines, line)
		end
	end
	if characterLines then
		for _, line in characterLines do
			if #lines >= TitleNotice.MaxLines then
				break
			end
			table.insert(lines, line)
		end
	end
	return current, if #lines > 0 then lines else nil
end

return table.freeze(TitleNotice)
