-- Tests: OT-295 (section 3.19, D65), the class profile field and the raid `Class`
-- attribute: ClassProfile sanitizes the saved choice to exactly the 8 launch ids,
-- old profiles load unpicked with no version bump, ProfileStore.setClass validates
-- on the server, and the `Class` attribute follows the saved class after load.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local SHARED = _ExtractTestCtx.SHARED
	local Stash = _ExtractTestCtx.Stash
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-295 class profile field")

	local K = loadModule(SHARED .. "ClassKits.luau")
	local CP = loadModule(SHARED .. "ClassProfile.luau", {
		script = { Parent = { ClassKits = K } },
		require = function(module: any): any
			return module
		end,
	})

	-- The ProfileStore.clean step for the class field, mirrored: Stash.sanitize first,
	-- then the optional field is sanitized outside Stash (Stash stays dependency-free).
	local function loadProfile(raw: any): any
		local profile: any = Stash.sanitize(raw, ItemDb, Config)
		profile.class = CP.sanitize(if type(raw) == "table" then raw.class else nil)
		return profile
	end

	-- The attribute value ProfileStore publishes for a profile (nil clears it).
	local function attributeOf(profile: any): any
		return CP.sanitize(if type(profile) == "table" then profile.class else nil)
	end

	test("ot-295: valid ids are exactly the 8 launch ids in ClassKits.Ids", function()
		eq(#CP.Ids, 8, "eight launch classes")
		eq(
			table.concat(CP.Ids, ","),
			"lamplighter,sexton,drover,prospector,scrapper,wayfarer,knight,runecaller",
			"launch roster, internal ids unchanged"
		)
		eq(table.concat(K.Ids, ","), table.concat(CP.Ids, ","), "same roster as ClassKits")
		for _, id in CP.Ids do
			check(CP.isValid(id), id .. " is valid")
			eq(CP.sanitize(id), id, id .. " sanitizes to itself")
		end
		check(not CP.isValid("default"), "the Default kit is not a class")
		check(not CP.isValid("void_salvager"), "a locked class is not valid yet")
	end)

	test("ot-295: sanitize keeps valid ids and drops missing, unknown and hostile values", function()
		eq(CP.sanitize("knight"), "knight", "a saved valid id survives")
		eq(CP.sanitize(nil), nil, "missing: unpicked")
		eq(CP.sanitize(""), nil, "empty: unpicked")
		eq(CP.sanitize("nope"), nil, "unknown id dropped")
		eq(CP.sanitize("Knight"), nil, "ids are exact lowercase")
		eq(CP.sanitize(" knight"), nil, "leading space dropped")
		eq(CP.sanitize("knight "), nil, "trailing space dropped")
		eq(CP.sanitize("knight\n"), nil, "trailing newline dropped")
		eq(CP.sanitize(42), nil, "a number dropped")
		eq(CP.sanitize(0 / 0), nil, "NaN dropped")
		eq(CP.sanitize(true), nil, "a boolean dropped")
		eq(CP.sanitize({}), nil, "an empty table dropped")
		eq(CP.sanitize({ "knight" }), nil, "a table holding an id dropped")
		eq(CP.sanitize({ class = "knight" }), nil, "a profile table is not a class value")
	end)

	test("ot-295: helpers tell whether a class is picked, from a profile or a raw value", function()
		check(CP.isPicked({ class = "sexton" }), "a profile with a class is picked")
		check(not CP.isPicked({ class = "nope" }), "an invalid stored value is unpicked")
		check(not CP.isPicked({}), "a profile without the field is unpicked")
		check(not CP.isPicked(nil), "no profile is unpicked")
		check(CP.isPicked("drover"), "a raw valid id is picked")
		check(not CP.isPicked(nil), "a raw missing value is unpicked")
		eq(CP.of({ class = "wayfarer" }), "wayfarer", "of() reads the profile field")
		eq(CP.of({}), nil, "of() is nil when unpicked")
		eq(CP.of(nil), nil, "of() is nil without a profile")
	end)

	test("ot-295: an old record without the field loads unpicked, unchanged, no version bump", function()
		local old = Stash.defaultProfile(Config)
		old.coins = 777
		old.xp = 4321
		old.version = 7
		local loaded = loadProfile(old)
		eq(loaded.class, nil, "no class field: unpicked")
		check(not CP.isPicked(loaded), "unpicked")
		eq(attributeOf(loaded), nil, "the Class attribute is cleared")
		eq(K.forClass(attributeOf(loaded)).id, "default", "an unpicked Rifter keeps the Default kit")
		eq(loaded.coins, 777, "Credits kept")
		eq(loaded.xp, 4321, "character xp kept")
		eq(loaded.version, Stash.Version, "migrated by sanitize, as before")
		eq(Stash.Version, 10, "no version bump for the optional class field")
		eq(loadProfile(nil).class, nil, "a non-table record loads unpicked")
		eq(loadProfile("junk").class, nil, "a hostile record loads unpicked")
	end)

	test("ot-295: a saved valid id survives save and reload; an invalid stored value is dropped", function()
		local picked = loadProfile({ class = "runecaller", coins = 50 })
		eq(picked.class, "runecaller", "the pick is kept on load")
		local reloaded = loadProfile(loadProfile(picked))
		eq(reloaded.class, "runecaller", "the pick survives save and reload")
		eq(attributeOf(reloaded), "runecaller", "the Class attribute matches the saved class")
		eq(K.forClass(attributeOf(reloaded)).id, "runecaller", "the real kit is picked")
		eq(loadProfile({ class = "hacker" }).class, nil, "an unknown stored id is dropped to nil")
		eq(loadProfile({ class = 123 }).class, nil, "a stored number is dropped to nil")
		eq(loadProfile({ class = {} }).class, nil, "a stored table is dropped to nil")
		for _, id in CP.Ids do
			eq(loadProfile({ class = id }).class, id, id .. " round-trips")
		end
	end)

	test("ot-295: ProfileStore keeps, publishes and sets the class on the server only", function()
		local src = fs.readFile(GAME .. "/shared/src/server/ProfileStore.luau")
		local code = src:gsub("%-%-[^\n]*", "")
		check(
			code:find('local ClassProfile = require(Shared:WaitForChild("ClassProfile"))', 1, true) ~= nil,
			"ProfileStore loads ClassProfile"
		)
		check(
			code:find("profile.class = ClassProfile.sanitize(raw and raw.class)", 1, true) ~= nil,
			"the saved class is kept and sanitized in clean"
		)
		check(code:find('player:SetAttribute("Class", ClassProfile.sanitize(', 1, true) ~= nil, "load publishes Class")
		local storedAt = code:find("profiles[player] = profile", 1, true)
		local publishedAt = code:find("publishClass(player, profile)", 1, true)
		check(storedAt ~= nil and publishedAt ~= nil and publishedAt > storedAt, "Class is set when the profile loads")
		check(
			code:find("function ProfileStore.setClass(player: Player, classId: any)", 1, true) ~= nil,
			"server setter"
		)
		check(code:find('return false, "not_loaded"', 1, true) ~= nil, "the setter refuses before the profile loads")
		check(code:find('return false, "unknown_class"', 1, true) ~= nil, "the setter refuses unknown ids")
		check(
			code:find("local cleanId = ClassProfile.sanitize(classId)", 1, true) ~= nil,
			"the setter validates the id"
		)
		check(code:find("profile.class = cleanId", 1, true) ~= nil, "the setter saves the choice to the profile")
		check(
			code:find('player:SetAttribute("Class", cleanId)', 1, true) ~= nil,
			"the setter updates the Class attribute"
		)
		check(code:find("ProfileStore.save(player)", 1, true) ~= nil, "the setter saves now")
		check(code:find("Stash.Version", 1, true) == nil, "ProfileStore never bumps the profile version")

		local pure = fs.readFile(SHARED .. "ClassProfile.luau"):gsub("%-%-[^\n]*", "")
		check(pure:find("SetAttribute", 1, true) == nil, "ClassProfile never sets attributes itself")
		check(pure:find("FireServer", 1, true) == nil, "clients never set the class")
		check(pure:find("require(script.Parent.ClassKits)", 1, true) ~= nil, "valid ids come from ClassKits")
	end)
end
