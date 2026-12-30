--!strict
-- Hidden quests, part 1 (OT-406; games/extract/docs/quests.md section 7.5, spec 08
-- section 8): the pure tell roll, starter and one-at-a-time rules. No items, saves or
-- live raids are wired here; the server will own the roll and the starter conversion
-- in a later part.
--
-- Hidden block shape (profile.quests.hidden, sanitized by Stash.cleanQuests):
--   { ["<questId>"] = { step = n, found = bool } }
-- A quest starts as { step = 1, found = true }. An entry with step >= 1 is in
-- progress; the kept entry with found = true and step < 1 is the paid-once marker
-- for a finished quest, so it blocks that same quest again but no other.
local HiddenQuests = {}

HiddenQuests.TellChance = 0.025
HiddenQuests.MaxHidden = 10

-- The tell shown on the marked container, per Realm genre (western and postapoc are
-- both Rust Lands). Genres without a tell never roll one.
local tells: { [string]: string } = {
	horror = "chalk mark",
	western = "tied red ribbon",
	postapoc = "tied red ribbon",
	cartoon = "painted star",
	fantasy = "carved rune",
}

-- The suggested bound starter ids from quests.md section 7.5. The Sundered Realm
-- and Neon Spire starters come with their maps, so fantasy and later genres have
-- none yet. These ids are not in ItemDb; this module only names them.
local starters: { [string]: string } = {
	horror = "torn_ticket_letter",
	western = "ledger_page",
	postapoc = "ledger_page",
	cartoon = "wind_up_note",
}

-- Own salt, so the tell roll is independent of the event and time-of-day rolls.
local TELL_SALT = 0x7E11CA7E

-- Mix the seed locally, as RaidEvents.unit does. Products stay below 2^53 for
-- exact integer arithmetic.
local function unit(seed: number, salt: number): number
	local x = bit32.bxor(seed, salt)
	for _ = 1, 2 do
		x = bit32.bxor(x, bit32.rshift(x, 16)) * 0x1F123B % 2 ^ 32
	end
	return bit32.bxor(x, bit32.rshift(x, 16)) / 2 ^ 32
end

function HiddenQuests.tellFor(genre: string?): string?
	if type(genre) ~= "string" then
		return nil
	end
	return tells[genre]
end

function HiddenQuests.starterFor(genre: string?): string?
	if type(genre) ~= "string" then
		return nil
	end
	return starters[genre]
end

-- Rolled at raid start: true about 2.5% of the time, deterministic for a seed.
-- Maps without a genre (the hub, test places) and genres without a tell never roll.
function HiddenQuests.rollTell(seed: number, mapEntry: any): boolean
	if type(mapEntry) ~= "table" then
		return false
	end
	local genre = mapEntry.genre
	if type(genre) ~= "string" or HiddenQuests.tellFor(genre) == nil then
		return false
	end
	if type(seed) ~= "number" or seed ~= seed then
		return false
	end
	return unit(seed, TELL_SALT) < HiddenQuests.TellChance
end

local function entriesOf(hiddenBlock: any): { [string]: any }
	if type(hiddenBlock) ~= "table" then
		return {}
	end
	-- Accept the hidden block itself, or a whole quests block holding one.
	if type(hiddenBlock.hidden) == "table" then
		return hiddenBlock.hidden
	end
	return hiddenBlock
end

local function isInProgress(entry: any): boolean
	if type(entry) ~= "table" then
		return false
	end
	if type(entry.step) == "number" then
		return entry.step >= 1
	end
	-- No usable step: a found marker without one still reads as started.
	return entry.found == true
end

-- May this profile be given the starter for `questId`? False while any hidden
-- quest is in progress, false if that quest was ever found (found = true stays),
-- and false when the block already holds MaxHidden entries. Malformed blocks and
-- entries are treated as empty.
function HiddenQuests.canReceiveStarter(hiddenBlock: any, questId: string): boolean
	if type(questId) ~= "string" or questId == "" then
		return false
	end
	local entries = entriesOf(hiddenBlock)
	local count = 0
	for id, entry in entries do
		if type(entry) == "table" then
			count += 1
			if id == questId and entry.found == true then
				return false
			end
			if isInProgress(entry) then
				return false
			end
		end
	end
	return count < HiddenQuests.MaxHidden
end

return HiddenQuests
