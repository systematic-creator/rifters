--!strict
-- Data-only matching for future map variants. Nothing in the live loot,
-- spawn or audio paths calls this. A candidate pool must already respect
-- the caller's unlock, drop, budget and faction restrictions.
local GenreTags = {}

GenreTags.All = "all"
GenreTags.Genres = table.freeze({ "horror", "western", "postapoc", "cartoon", "fantasy" })
local known: { [string]: boolean } = {}
for _, genre in GenreTags.Genres do
	known[genre] = true
end
local universal = table.freeze({ GenreTags.All })

function GenreTags.isGenre(value: any): boolean
	return type(value) == "string" and known[value] == true
end

-- Untagged entries are compatible with all five map genres. A singular
-- genre is for prop kinds/presets, while catalogs can supply many tags.
function GenreTags.tags(entry: any): { string }
	if type(entry) == "table" then
		if entry.genres ~= nil then
			return entry.genres
		elseif entry.genre ~= nil then
			return { entry.genre }
		end
	end
	return universal
end

-- Reject holes, unknown tags, duplicates, and combinations with the wildcard.
function GenreTags.valid(tags: any): boolean
	if type(tags) ~= "table" or #tags == 0 then
		return false
	end
	local seen = {}
	for index, tag in tags do
		if
			type(index) ~= "number"
			or index < 1
			or index > #tags
			or index % 1 ~= 0
			or not (GenreTags.isGenre(tag) or (tag == GenreTags.All and #tags == 1))
			or seen[tag]
		then
			return false
		end
		seen[tag] = true
	end
	for _, tag in ipairs(tags) do
		seen[tag] = nil
	end
	return next(seen) == nil
end

-- Union selection: a candidate matches if any requested genre matches.
-- Omission means all; an explicit empty/invalid request fails closed.
function GenreTags.matches(entry: any, genres: { string }?): boolean
	local wanted: { string } = genres or universal
	local available = GenreTags.tags(entry)
	if not (GenreTags.valid(wanted) and GenreTags.valid(available)) then
		return false
	end
	if available[1] == GenreTags.All or wanted[1] == GenreTags.All then
		return true
	end
	for _, genre in ipairs(wanted) do
		if table.find(available, genre) then
			return true
		end
	end
	return false
end

-- kind is the supplied family (keyed catalog or ordered list) of candidate
-- entries. rng returns a unit sample [0, 1); passing a seeded sampler gives
-- the same result regardless of dictionary insertion order. Nil if no match.
function GenreTags.pick<T>(
	kind: { [string | number]: T },
	genres: { string }?,
	rng: () -> number
): (T?, (string | number)?)
	local keys: { string | number } = {}
	for id, entry in kind do
		if type(entry) == "table" and GenreTags.matches(entry, genres) then
			table.insert(keys, id)
		end
	end
	if #keys == 0 then
		return nil, nil
	end
	table.sort(keys, function(a, b)
		if type(a) == "number" then
			return type(b) ~= "number" or a < b
		end
		return type(b) == "string" and a < b
	end)
	local u = rng()
	assert(u >= 0 and u < 1, "expected one random sample in [0, 1)")
	local key = keys[math.floor(u * #keys) + 1]
	return kind[key], key
end

return table.freeze(GenreTags)
