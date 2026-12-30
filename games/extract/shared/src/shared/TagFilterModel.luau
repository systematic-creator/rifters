--!strict
-- Inventory filter chips (spec 01 section 5.6, OT-458). Pure: no requires, no Instances.
-- The caller passes the client tag registry (built from the public TagData only, so no
-- internal tag can ever appear) and the Character Menu snapshot. Filters change display
-- only: they narrow a copy of the snapshot and never touch saves or the server.
--
--   * Chips offered: active public tags with the inventory_filter consumer that something in
--     the current list carries. swap.* and genre.* are never offered.
--   * At most 4 selected. OR within a family, AND across families. A Realm filter also keeps
--     genre.all items.
--   * Cards show at most 2 chips; details list every public tag.
--   * Rarity chips keep the plain names (D95) with a small marker beyond colour (D280).
local TagFilterModel = {}

TagFilterModel.MaxSelected = 4
TagFilterModel.MaxSuggested = 3
TagFilterModel.MaxCardChips = 2
TagFilterModel.Consumer = "inventory_filter"
TagFilterModel.EmptyText = "No matching items."
TagFilterModel.AllText = "All"
TagFilterModel.MoreText = "More filters"
TagFilterModel.ClearText = "Clear all"
TagFilterModel.LimitText = "Up to 4 filters at once."
TagFilterModel.Check = "✓ "

-- Families offered on the inventory, in display order. Card chips prefer the earlier ones.
TagFilterModel.Families = table.freeze({ "rarity", "material", "use", "source", "realm" })
-- Every public family's label, for the details list (mirrors TagData.families).
TagFilterModel.FamilyLabels = table.freeze({
	use = "Use",
	material = "Material",
	swap = "Interchangeable",
	source = "Source",
	rarity = "Rarity",
	genre = "Genre",
	realm = "Realm",
	creature = "Creature",
	tier = "Threat",
	quest = "Quest",
	role = "Role",
	station = "Station",
})
local DETAIL_ORDER = {
	"rarity",
	"material",
	"swap",
	"use",
	"source",
	"realm",
	"genre",
	"creature",
	"tier",
	"quest",
	"role",
	"station",
}
-- Rarity markers beyond colour: the approved set from spec 09 section 9 (D280, D365), the
-- same glyphs ItemPanelFormat uses, so a symbol means one rarity on every screen.
TagFilterModel.RarityMarkers = table.freeze({
	["rarity.common"] = "●",
	["rarity.uncommon"] = "◆",
	["rarity.rare"] = "▲",
	["rarity.epic"] = "★",
	["rarity.legendary"] = "⬡",
})

local RARITY_RANK: { [string]: number } = {
	["rarity.common"] = 1,
	["rarity.uncommon"] = 2,
	["rarity.rare"] = 3,
	["rarity.epic"] = 4,
	["rarity.legendary"] = 5,
}

export type State = { selected: { string } }
export type Choice = { tag: string, label: string, family: string, count: number }
export type Entry = { id: string, rarity: string? }

local function familyOf(tagId: string): string
	return string.match(tagId, "^([^%.]+)%.") or ""
end

local function familyRank(family: string): number
	return table.find(TagFilterModel.Families, family) or (#TagFilterModel.Families + 1)
end

local function record(v: any): { [any]: any }
	return if type(v) == "table" then v else {}
end

local function positiveCount(v: any): boolean
	return type(v) == "number" and v > 0 and v < math.huge and v % 1 == 0
end

-- True when the tag may be offered as an inventory chip.
function TagFilterModel.isOffered(registry: any, tagId: any): boolean
	if type(tagId) ~= "string" then
		return false
	end
	local family = familyOf(tagId)
	if family == "swap" or family == "genre" or family == "internal" then
		return false
	end
	if table.find(TagFilterModel.Families, family) == nil then
		return false
	end
	local def = registry.get(tagId)
	if type(def) ~= "table" or def.status ~= "active" then
		return false
	end
	return type(def.consumers) == "table" and table.find(def.consumers, TagFilterModel.Consumer) ~= nil
end

-- A chip's caption: the tag label, with the rarity marker in front for rarity tags.
function TagFilterModel.label(registry: any, tagId: string): string
	local def = registry.get(tagId)
	local text = if type(def) == "table" and type(def.label) == "string" then def.label else tagId
	local marker = TagFilterModel.RarityMarkers[tagId]
	return if marker then `{marker} {text}` else text
end

-- Effective public tags of one inventory entry (a gear instance carries its own rarity).
function TagFilterModel.tagsOf(registry: any, entry: Entry): { string }
	if entry.rarity ~= nil then
		return registry.forInstance("item", entry.id, entry.rarity)
	end
	return registry.tagsOf("item", entry.id)
end

local function packedUids(snapshot: { [any]: any }): { [string]: boolean }
	local out: { [string]: boolean } = {}
	for _, uid in record(snapshot.loadoutGear) do
		if type(uid) == "string" then
			out[uid] = true
		end
	end
	return out
end

local function isPacked(g: any, uids: { [string]: boolean }): boolean
	return g.packed == true or (type(g.uid) == "string" and uids[g.uid] == true)
end

-- What the Inventory lists: stash stacks and the gear instances that are not packed.
function TagFilterModel.entries(snapshot: any): { Entry }
	local state = record(snapshot)
	local out: { Entry } = {}
	local ids: { string } = {}
	for id, n in record(state.stash) do
		if type(id) == "string" and positiveCount(n) then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	for _, id in ids do
		table.insert(out, { id = id })
	end
	local uids = packedUids(state)
	for _, g in record(state.gear) do
		if type(g) == "table" and type(g.id) == "string" and not isPacked(g, uids) then
			table.insert(out, { id = g.id, rarity = if type(g.rarity) == "string" then g.rarity else nil })
		end
	end
	return out
end

function TagFilterModel.new(): State
	return { selected = {} }
end

function TagFilterModel.isSelected(state: State, tagId: string): boolean
	return table.find(state.selected, tagId) ~= nil
end

-- Selects or clears one chip. Returns false and a message when a fifth chip is asked for.
function TagFilterModel.toggle(state: State, tagId: string): (boolean, string?)
	local at = table.find(state.selected, tagId)
	if at then
		table.remove(state.selected, at)
		return true, nil
	end
	if #state.selected >= TagFilterModel.MaxSelected then
		return false, TagFilterModel.LimitText
	end
	table.insert(state.selected, tagId)
	return true, nil
end

function TagFilterModel.clear(state: State)
	table.clear(state.selected)
end

-- Every chip the current list supports, in family order, then label.
function TagFilterModel.choices(registry: any, entries: { Entry }): { Choice }
	local counts: { [string]: number } = {}
	for _, entry in entries do
		for _, tagId in TagFilterModel.tagsOf(registry, entry) do
			if TagFilterModel.isOffered(registry, tagId) then
				counts[tagId] = (counts[tagId] or 0) + 1
			end
		end
	end
	local out: { Choice } = {}
	for tagId, n in counts do
		table.insert(out, {
			tag = tagId,
			label = TagFilterModel.label(registry, tagId),
			family = familyOf(tagId),
			count = n,
		})
	end
	table.sort(out, function(a, b)
		local ra, rb = familyRank(a.family), familyRank(b.family)
		if ra ~= rb then
			return ra < rb
		end
		-- rarity reads in rarity order, everything else by label
		local ka, kb = RARITY_RANK[a.tag], RARITY_RANK[b.tag]
		if ka and kb and ka ~= kb then
			return ka < kb
		end
		if a.label ~= b.label then
			return a.label < b.label
		end
		return a.tag < b.tag
	end)
	return out
end

-- Drops selections the current list no longer offers (the stash changed under them).
function TagFilterModel.prune(state: State, choices: { Choice })
	local offered: { [string]: boolean } = {}
	for _, c in choices do
		offered[c.tag] = true
	end
	for i = #state.selected, 1, -1 do
		if not offered[state.selected[i]] then
			table.remove(state.selected, i)
		end
	end
end

-- Up to 3 chips for the row: selected ones first, then the most common, in family order.
function TagFilterModel.suggested(state: State, choices: { Choice }): { Choice }
	local out: { Choice } = {}
	local byTag: { [string]: Choice } = {}
	for _, c in choices do
		byTag[c.tag] = c
	end
	for _, tagId in state.selected do
		if #out >= TagFilterModel.MaxSuggested then
			break
		end
		if byTag[tagId] then
			table.insert(out, byTag[tagId])
		end
	end
	local rest: { Choice } = {}
	for _, c in choices do
		if not TagFilterModel.isSelected(state, c.tag) then
			table.insert(rest, c)
		end
	end
	table.sort(rest, function(a, b)
		if a.count ~= b.count then
			return a.count > b.count
		end
		local ra, rb = familyRank(a.family), familyRank(b.family)
		if ra ~= rb then
			return ra < rb
		end
		return a.tag < b.tag
	end)
	for _, c in rest do
		if #out >= TagFilterModel.MaxSuggested then
			break
		end
		table.insert(out, c)
	end
	return out
end

-- OR within a family, AND across families; a Realm filter also keeps genre.all items.
function TagFilterModel.matchesTags(tags: { string }, selected: { string }): boolean
	if #selected == 0 then
		return true
	end
	local has: { [string]: boolean } = {}
	for _, tagId in tags do
		has[tagId] = true
	end
	local need: { [string]: boolean } = {}
	for _, tagId in selected do
		local family = familyOf(tagId)
		if need[family] == nil then
			need[family] = false
		end
		if has[tagId] then
			need[family] = true
		end
	end
	if need.realm == false and has["genre.all"] then
		need.realm = true
	end
	for _, ok in need do
		if not ok then
			return false
		end
	end
	return true
end

function TagFilterModel.matches(registry: any, entry: Entry, state: State): boolean
	return TagFilterModel.matchesTags(TagFilterModel.tagsOf(registry, entry), state.selected)
end

-- A copy of the snapshot with only the matching stash stacks and gear instances. Everything
-- else is copied by reference; the original snapshot is never changed.
function TagFilterModel.apply(registry: any, snapshot: any, state: State): any
	local source = record(snapshot)
	if #state.selected == 0 then
		return snapshot
	end
	local out: { [any]: any } = table.clone(source)
	local stash: { [string]: number } = {}
	for id, n in record(source.stash) do
		if type(id) == "string" and TagFilterModel.matches(registry, { id = id }, state) then
			stash[id] = n
		end
	end
	out.stash = stash
	local gear: { any } = {}
	for _, g in record(source.gear) do
		if type(g) == "table" and type(g.id) == "string" then
			local rarity = if type(g.rarity) == "string" then g.rarity else nil
			if TagFilterModel.matches(registry, { id = g.id, rarity = rarity }, state) then
				table.insert(gear, g)
			end
		end
	end
	out.gear = gear
	return out
end

-- At most 2 chips for a result card, in family preference order.
function TagFilterModel.cardChips(registry: any, tags: { string }): { string }
	local offered: { string } = {}
	for _, tagId in tags do
		if TagFilterModel.isOffered(registry, tagId) then
			table.insert(offered, tagId)
		end
	end
	table.sort(offered, function(a, b)
		local ra, rb = familyRank(familyOf(a)), familyRank(familyOf(b))
		if ra ~= rb then
			return ra < rb
		end
		return a < b
	end)
	local out: { string } = {}
	for i = 1, math.min(TagFilterModel.MaxCardChips, #offered) do
		table.insert(out, TagFilterModel.label(registry, offered[i]))
	end
	return out
end

-- Every public tag of an item for its details, as "Family: Label" lines.
function TagFilterModel.details(registry: any, tags: { string }): { string }
	local sorted: { string } = {}
	for _, tagId in tags do
		local family = familyOf(tagId)
		if TagFilterModel.FamilyLabels[family] and registry.get(tagId) ~= nil then
			table.insert(sorted, tagId)
		end
	end
	table.sort(sorted, function(a, b)
		local ra = table.find(DETAIL_ORDER, familyOf(a)) or #DETAIL_ORDER + 1
		local rb = table.find(DETAIL_ORDER, familyOf(b)) or #DETAIL_ORDER + 1
		if ra ~= rb then
			return ra < rb
		end
		return a < b
	end)
	local out: { string } = {}
	for _, tagId in sorted do
		table.insert(out, `{TagFilterModel.FamilyLabels[familyOf(tagId)]}: {TagFilterModel.label(registry, tagId)}`)
	end
	return out
end

-- The Character Menu prints a stack as "Name xN" and a gear instance by its name. This maps a
-- printed row back to its tags so a card can show chips. A name shared by items with different
-- tags maps to false (the card then shows no chips rather than the wrong ones).
function TagFilterModel.rowTags(registry: any, snapshot: any, nameOf: (string) -> string): { [string]: any }
	local out: { [string]: any } = {}
	local function put(name: string, tags: { string })
		local prior = out[name]
		if prior == nil then
			out[name] = tags
		elseif prior ~= false and table.concat(prior, ",") ~= table.concat(tags, ",") then
			out[name] = false
		end
	end
	local state = record(snapshot)
	for id, n in record(state.stash) do
		if type(id) == "string" and positiveCount(n) then
			put(nameOf(id), registry.tagsOf("item", id))
		end
	end
	for _, g in record(state.gear) do
		if type(g) == "table" and type(g.id) == "string" then
			local name = if type(g.name) == "string" and g.name ~= "" then g.name else nameOf(g.id)
			local rarity = if type(g.rarity) == "string" then g.rarity else nil
			put(name, TagFilterModel.tagsOf(registry, { id = g.id, rarity = rarity }))
		end
	end
	return out
end

-- The printed row's name (the " xN" count suffix removed).
function TagFilterModel.rowName(row: string): string
	return (string.gsub(row, " x%d+$", ""))
end

-- Result count: printed rows across the pages, not counting the empty-category dash.
function TagFilterModel.resultCount(pages: { any }): number
	local n = 0
	for _, page in pages do
		for _, row in record(page.rows) do
			if row ~= "—" then
				n += 1
			end
		end
	end
	return n
end

-- The pages to show: re-chunked to fit, and while filtering, empty categories are dropped and
-- no result at all reads "No matching items."
function TagFilterModel.view(pages: { any }, perPage: number, filtering: boolean): { any }
	local out = TagFilterModel.repage(pages, perPage)
	if not filtering then
		return out
	end
	local kept: { any } = {}
	for _, page in out do
		if not (#page.rows == 1 and page.rows[1] == "—") then
			table.insert(kept, page)
		end
	end
	if #kept == 0 then
		return { { name = "Inventory", rows = { TagFilterModel.EmptyText } } }
	end
	return kept
end

function TagFilterModel.countText(n: number): string
	return if n == 1 then "1 item" else `{n} items`
end

-- Re-chunks pages so each holds at most `perPage` rows (the chip row leaves less room).
-- Category names stay; an empty category keeps one page.
function TagFilterModel.repage(pages: { any }, perPage: number): { any }
	local size = math.max(1, math.floor(perPage))
	local order: { string } = {}
	local rowsByName: { [string]: { string } } = {}
	for _, page in pages do
		local name = page.name
		if rowsByName[name] == nil then
			rowsByName[name] = {}
			table.insert(order, name)
		end
		for _, row in record(page.rows) do
			if row ~= "—" then
				table.insert(rowsByName[name], row)
			end
		end
	end
	local out: { any } = {}
	for _, name in order do
		local rows = rowsByName[name]
		if #rows == 0 then
			table.insert(out, { name = name, rows = { "—" } })
		end
		for i = 1, #rows, size do
			local chunk: { string } = {}
			for j = i, math.min(i + size - 1, #rows) do
				table.insert(chunk, rows[j])
			end
			table.insert(out, { name = name, rows = chunk })
		end
	end
	return out
end

-- Layout and text fit (Bible 9: never clipped, text always fits). Widths are estimated
-- conservatively for the bold UI font: 0.75 em per letter, a full em per symbol glyph, and
-- 1.2 em per wrapped line. Captions may wrap onto as many lines as their box holds.
TagFilterModel.LetterEm = 0.75
TagFilterModel.GlyphEm = 1
TagFilterModel.LineEm = 1.2
TagFilterModel.PhoneMinText = 11 -- the smallest size a scaled caption shrinks to off-console
TagFilterModel.ChipPad = 8 -- Ui.chip side padding
TagFilterModel.ChipPadY = 4 -- Ui.chip top and bottom padding

-- Estimated width in pixels of `text` at `size`.
function TagFilterModel.textWidth(text: string, size: number): number
	local em = 0
	for _, code in utf8.codes(text) do
		em += if code < 128 then TagFilterModel.LetterEm else TagFilterModel.GlyphEm
	end
	return em * size
end

-- True when `text` wraps into the box at `size` without clipping a word or a line.
function TagFilterModel.fits(text: string, width: number, height: number, size: number): boolean
	local maxLines = math.floor(height / (size * TagFilterModel.LineEm))
	if maxLines < 1 or width <= 0 then
		return false
	end
	local space = TagFilterModel.textWidth(" ", size)
	local lines, used = 1, 0
	for word in string.gmatch(text, "%S+") do
		local w = TagFilterModel.textWidth(word, size)
		if w > width then
			return false
		end
		if used == 0 then
			used = w
		elseif used + space + w <= width then
			used += space + w
		else
			lines += 1
			used = w
		end
	end
	return lines <= maxLines
end

export type Layout = {
	width: number, -- inner panel width
	textSize: number, -- the smallest size captions shrink to
	controls: { all: number, more: number, count: number, clear: number }, -- row 1 fractions
	chipBox: { w: number, h: number }, -- a suggested chip (row 2, three across)
	moreBox: { w: number, h: number }, -- a chip in More filters (two across)
	cardHeight: number,
	nameHeight: number,
	cardChipBox: { w: number, h: number }, -- the text box inside a card chip (two across)
}

-- The Inventory filter layout for an inner panel `width` and the text floor (`minText`, 0 off
-- console). Row 1: All, More filters, the count and Clear all. Row 2: up to 3 suggested chips.
-- A result card is a name line over a strip of up to 2 chips, each half the card.
function TagFilterModel.layout(width: number, minText: number, touch: number): Layout
	local size = math.max(TagFilterModel.PhoneMinText, minText)
	local strip = math.ceil(size * TagFilterModel.LineEm + 2 * TagFilterModel.ChipPadY + 2)
	local nameHeight = math.max(strip, math.ceil(size * TagFilterModel.LineEm) + 6)
	local cardHeight = math.max(touch, nameHeight + strip)
	return {
		width = width,
		textSize = size,
		controls = { all = 0.18, more = 0.3, count = 0.24, clear = 0.28 },
		chipBox = { w = width / 3 - 4, h = touch },
		moreBox = { w = width / 2 - 4, h = touch },
		cardHeight = cardHeight,
		nameHeight = cardHeight - strip,
		cardChipBox = {
			w = width / 2 - 4 - 2 * TagFilterModel.ChipPad,
			h = strip - 2 - 2 * TagFilterModel.ChipPadY,
		},
	}
end

return TagFilterModel
