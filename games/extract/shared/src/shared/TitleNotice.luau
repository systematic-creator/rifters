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
-- Past the cap the last line counts every title not named above it, so no unlock
-- is silently dropped from the notice.
function TitleNotice.linesFor(titles: { Title }): { string }
	local lines: { string } = {}
	if #titles > TitleNotice.MaxLines then
		local named = TitleNotice.MaxLines - 1
		for i = 1, named do
			table.insert(lines, TitleNotice.textFor(titles[i]))
		end
		table.insert(lines, `+{#titles - named} more titles unlocked`)
		return lines
	end
	for _, title in titles do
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

-- Titles in `unlocked` that were not seen before, recorded as seen. Recording
-- always happens, even while Off, so turning popups back on later never replays
-- a title that unlocked while muted (same rule as HubLevelCard).
local function recordNewly(state: State, unlocked: { Title }): { Title }
	local newly: { Title } = {}
	for _, title in unlocked do
		if not state.seen[title.id] then
			state.seen[title.id] = true
			table.insert(newly, title)
		end
	end
	return newly
end

local function linesOrNil(newly: { Title }, mode: string): { string }?
	if mode == "Off" or #newly == 0 then
		return nil
	end
	return TitleNotice.linesFor(newly)
end

local function stepSkills(state: State, skills: any): { Title }
	local unlocked = TitleNotice.unlockedFor(skills, nil)
	if not state.skillsSeen then
		state.skillsSeen = true
		for _, title in unlocked do
			state.seen[title.id] = true
		end
		return {}
	end
	return recordNewly(state, unlocked)
end

local function stepCharacter(state: State, character: any): { Title }
	local level = TitleNotice.cleanCharacterLevel(character)
	if level == nil then
		return {}
	end
	local unlocked = Titles.unlocked({}, level)
	if not state.characterSeen then
		state.characterSeen = true
		for _, title in unlocked do
			state.seen[title.id] = true
		end
		return {}
	end
	return recordNewly(state, unlocked)
end

-- Records a skill-attribute read. The first read only records the skill and every-skill
-- titles already unlocked; later reads return the notice lines for newly unlocked ones.
function TitleNotice.observeSkills(state: State, skills: any, popups: any): (State, { string }?)
	return state, linesOrNil(stepSkills(state, skills), TitleNotice.normalizeMode(popups))
end

-- Records a character level (a raw level or a HubState-like table). The first level only
-- records the character titles already unlocked; a missing or malformed level is ignored
-- and leaves the baseline untouched, so the first real HubState still counts as first.
function TitleNotice.observeCharacter(state: State, character: any, popups: any): (State, { string }?)
	return state, linesOrNil(stepCharacter(state, character), TitleNotice.normalizeMode(popups))
end

-- Records one combined read of skills and character level: each side baselines on its own
-- first read, and the titles from both sides are counted together before the notice is
-- built, so the overflow line counts every title not named above it on either side.
function TitleNotice.observe(state: State?, skills: any, character: any, popups: any): (State, { string }?)
	local current = state or TitleNotice.newState()
	local newly: { Title } = {}
	for _, title in stepSkills(current, skills) do
		table.insert(newly, title)
	end
	for _, title in stepCharacter(current, character) do
		table.insert(newly, title)
	end
	return current, linesOrNil(newly, TitleNotice.normalizeMode(popups))
end

return table.freeze(TitleNotice)
