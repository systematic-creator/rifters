--!strict
-- Tests: genre matrix data (the old 7 x 7 table and the averaged Rust Lands values).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local GenreMatrix = ctx.loadModule(ctx.SHARED .. "GenreMatrix.luau")
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test

	print("genre matrix data")

	local genres = { "horror", "western", "postapoc", "cartoon", "fantasy", "scifi", "cyberpunk" }

	-- The old 7 x 7 table from classes.md section 5, exactly as written there.
	local old: { [string]: { [string]: number } } = {
		horror = {
			horror = 1.10,
			western = 1.00,
			postapoc = 1.05,
			cartoon = 0.70,
			fantasy = 1.00,
			scifi = 1.05,
			cyberpunk = 1.00,
		},
		western = {
			horror = 1.00,
			western = 1.10,
			postapoc = 1.10,
			cartoon = 1.00,
			fantasy = 0.85,
			scifi = 0.85,
			cyberpunk = 0.70,
		},
		postapoc = {
			horror = 1.05,
			western = 1.10,
			postapoc = 1.10,
			cartoon = 0.85,
			fantasy = 0.70,
			scifi = 1.05,
			cyberpunk = 1.10,
		},
		cartoon = {
			horror = 0.70,
			western = 1.00,
			postapoc = 0.85,
			cartoon = 1.10,
			fantasy = 1.05,
			scifi = 1.00,
			cyberpunk = 0.60,
		},
		fantasy = {
			horror = 1.00,
			western = 0.85,
			postapoc = 0.70,
			cartoon = 1.05,
			fantasy = 1.10,
			scifi = 0.70,
			cyberpunk = 0.60,
		},
		scifi = {
			horror = 1.05,
			western = 0.85,
			postapoc = 1.05,
			cartoon = 1.00,
			fantasy = 0.70,
			scifi = 1.10,
			cyberpunk = 1.10,
		},
		cyberpunk = {
			horror = 1.00,
			western = 0.70,
			postapoc = 1.10,
			cartoon = 0.60,
			fantasy = 0.60,
			scifi = 1.10,
			cyberpunk = 1.10,
		},
	}

	-- The D145 Rust Lands values, keyed by the genre on the other side.
	local rustLands: { [string]: number } = {
		horror = 1.025,
		cartoon = 0.925,
		fantasy = 0.775,
		scifi = 0.95,
		cyberpunk = 0.90,
	}

	local function isRustLands(genre: string): boolean
		return genre == "western" or genre == "postapoc"
	end

	test("the genre ids are the seven existing ids, unchanged", function()
		eq(#GenreMatrix.Genres, 7, "seven genre ids")
		for i, genre in genres do
			eq(GenreMatrix.Genres[i], genre, "genre id " .. i)
		end
	end)

	test("the stored matrix holds every old table cell exactly", function()
		for _, classGenre in genres do
			for _, contentGenre in genres do
				eq(
					GenreMatrix.Matrix[classGenre][contentGenre],
					old[classGenre][contentGenre],
					classGenre .. " against " .. contentGenre
				)
			end
		end
	end)

	test("pairings with no Rust Lands side return the old table value", function()
		for _, classGenre in genres do
			for _, contentGenre in genres do
				if not isRustLands(classGenre) and not isRustLands(contentGenre) then
					eq(
						GenreMatrix.multiplier(classGenre, contentGenre),
						old[classGenre][contentGenre],
						classGenre .. " against " .. contentGenre
					)
				end
			end
		end
	end)

	test("every Rust Lands pairing returns the averaged value in both directions", function()
		for other, expected in rustLands do
			eq(GenreMatrix.RustLands[other], expected, "stored Rust Lands value against " .. other)
			for _, rustId in { "western", "postapoc" } do
				eq(GenreMatrix.multiplier(rustId, other), expected, rustId .. " against " .. other)
				eq(GenreMatrix.multiplier(other, rustId), expected, other .. " against " .. rustId)
			end
		end
	end)

	test("two Rust Lands sides give 1.10 however the old ids are paired", function()
		eq(GenreMatrix.RustLands.western, 1.10, "stored Rust Lands value against western")
		eq(GenreMatrix.RustLands.postapoc, 1.10, "stored Rust Lands value against postapoc")
		eq(GenreMatrix.multiplier("western", "western"), 1.10, "western against western")
		eq(GenreMatrix.multiplier("western", "postapoc"), 1.10, "western against postapoc")
		eq(GenreMatrix.multiplier("postapoc", "western"), 1.10, "postapoc against western")
		eq(GenreMatrix.multiplier("postapoc", "postapoc"), 1.10, "postapoc against postapoc")
	end)

	test("the lookup is symmetric for every pair of genres", function()
		for _, classGenre in genres do
			for _, contentGenre in genres do
				eq(
					GenreMatrix.multiplier(classGenre, contentGenre),
					GenreMatrix.multiplier(contentGenre, classGenre),
					classGenre .. " and " .. contentGenre .. " in both directions"
				)
			end
		end
	end)

	test("western and postapoc give the same result against every genre", function()
		for _, other in genres do
			eq(
				GenreMatrix.multiplier("western", other),
				GenreMatrix.multiplier("postapoc", other),
				"western and postapoc against " .. other
			)
			eq(
				GenreMatrix.multiplier(other, "western"),
				GenreMatrix.multiplier(other, "postapoc"),
				other .. " against western and postapoc"
			)
		end
	end)

	test("unknown, missing or non-string genres return 1 and never error", function()
		eq(GenreMatrix.multiplier("unknown", "horror"), 1, "unknown class genre")
		eq(GenreMatrix.multiplier("horror", "unknown"), 1, "unknown content genre")
		eq(GenreMatrix.multiplier("unknown", "also_unknown"), 1, "two unknown genres")
		eq(GenreMatrix.multiplier("rustlands", "horror"), 1, "a merged display id is not a genre id")
		eq(GenreMatrix.multiplier("Horror", "horror"), 1, "genre ids are case-sensitive")
		eq(GenreMatrix.multiplier("sci-fi", "horror"), 1, "a hyphenated spelling is not a genre id")
		eq(GenreMatrix.multiplier("", "horror"), 1, "empty class genre")
		eq(GenreMatrix.multiplier("horror", ""), 1, "empty content genre")
		eq(GenreMatrix.multiplier(nil, "horror"), 1, "missing class genre")
		eq(GenreMatrix.multiplier("horror", nil), 1, "missing content genre")
		eq(GenreMatrix.multiplier(nil, nil), 1, "two missing genres")
		eq(GenreMatrix.multiplier(), 1, "no arguments")
		eq(GenreMatrix.multiplier(5, "horror"), 1, "numeric class genre")
		eq(GenreMatrix.multiplier("horror", 5), 1, "numeric content genre")
		eq(GenreMatrix.multiplier(true, "horror"), 1, "boolean class genre")
		eq(GenreMatrix.multiplier("horror", false), 1, "boolean content genre")
		eq(GenreMatrix.multiplier({}, "horror"), 1, "table class genre")
		eq(GenreMatrix.multiplier("horror", {}), 1, "table content genre")
		eq(GenreMatrix.multiplier("western", "unknown"), 1, "Rust Lands against an unknown genre")
		eq(GenreMatrix.multiplier("unknown", "postapoc"), 1, "an unknown genre against Rust Lands")
		eq(GenreMatrix.multiplier("western", nil), 1, "Rust Lands against a missing genre")
		check(GenreMatrix.multiplier("horror", "fantasy") == 1.00, "known genres still resolve after bad input")
	end)
end
