--!strict
-- Genre matrix (pure data): the affinity multiplier between a class genre and a content
-- genre (classes.md section 5, D41 and D44). The old 7 x 7 table below is kept exactly as
-- written there, keyed by the existing genre ids. For any pairing that touches the Rust
-- Lands, the multiplier is instead the D145 value: the average of the old western and
-- post-apoc rows and columns, kept to three decimals, because the western and
-- post-apocalyptic genres are one Rust Lands Realm (D120, D136). Internal ids never
-- change: the merged genre is still `western` or `postapoc` on either side, never a new
-- id. This module only describes the numbers: it has no requires, writes nothing and
-- changes no live behaviour, and nothing calls it yet, so applying it to rewards still
-- needs its own review.
local GenreMatrix = {}

GenreMatrix.Genres = table.freeze({ "horror", "western", "postapoc", "cartoon", "fantasy", "scifi", "cyberpunk" })

-- The old 7 x 7 table (classes.md section 5), before the Rust Lands merge.
GenreMatrix.Matrix = table.freeze({
	horror = table.freeze({
		horror = 1.10,
		western = 1.00,
		postapoc = 1.05,
		cartoon = 0.70,
		fantasy = 1.00,
		scifi = 1.05,
		cyberpunk = 1.00,
	}),
	western = table.freeze({
		horror = 1.00,
		western = 1.10,
		postapoc = 1.10,
		cartoon = 1.00,
		fantasy = 0.85,
		scifi = 0.85,
		cyberpunk = 0.70,
	}),
	postapoc = table.freeze({
		horror = 1.05,
		western = 1.10,
		postapoc = 1.10,
		cartoon = 0.85,
		fantasy = 0.70,
		scifi = 1.05,
		cyberpunk = 1.10,
	}),
	cartoon = table.freeze({
		horror = 0.70,
		western = 1.00,
		postapoc = 0.85,
		cartoon = 1.10,
		fantasy = 1.05,
		scifi = 1.00,
		cyberpunk = 0.60,
	}),
	fantasy = table.freeze({
		horror = 1.00,
		western = 0.85,
		postapoc = 0.70,
		cartoon = 1.05,
		fantasy = 1.10,
		scifi = 0.70,
		cyberpunk = 0.60,
	}),
	scifi = table.freeze({
		horror = 1.05,
		western = 0.85,
		postapoc = 1.05,
		cartoon = 1.00,
		fantasy = 0.70,
		scifi = 1.10,
		cyberpunk = 1.10,
	}),
	cyberpunk = table.freeze({
		horror = 1.00,
		western = 0.70,
		postapoc = 1.10,
		cartoon = 0.60,
		fantasy = 0.60,
		scifi = 1.10,
		cyberpunk = 1.10,
	}),
})

-- The D145 Rust Lands values, keyed by the genre on the other side of the pairing. Both
-- old ids are here so a pairing of the two merged ids with each other also reads 1.10.
GenreMatrix.RustLands = table.freeze({
	horror = 1.025,
	western = 1.10,
	postapoc = 1.10,
	cartoon = 0.925,
	fantasy = 0.775,
	scifi = 0.95,
	cyberpunk = 0.90,
})

local function isRustLands(genre: string): boolean
	return genre == "western" or genre == "postapoc"
end

-- The multiplier for a class genre against a content genre. The matrix is symmetric, so
-- the argument order does not matter. Whenever either side is `western` or `postapoc`,
-- the D145 Rust Lands value for the other side applies; otherwise the old table value
-- applies. An unknown, missing or non-string genre gives 1, never an error.
function GenreMatrix.multiplier(classGenre: any, contentGenre: any): number
	if type(classGenre) ~= "string" or type(contentGenre) ~= "string" then
		return 1
	end
	local row = GenreMatrix.Matrix[classGenre]
	if row == nil or row[contentGenre] == nil then
		return 1
	end
	if isRustLands(classGenre) and isRustLands(contentGenre) then
		return GenreMatrix.RustLands.western
	elseif isRustLands(classGenre) then
		return GenreMatrix.RustLands[contentGenre]
	elseif isRustLands(contentGenre) then
		return GenreMatrix.RustLands[classGenre]
	end
	return row[contentGenre]
end

return table.freeze(GenreMatrix)
