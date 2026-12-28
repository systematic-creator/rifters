-- Tests: OT-227, the Thornmother, Forest Cabin's region boss (docs/bosses.md, D116, D124).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local KillerSchema = _ExtractTestCtx.KillerSchema
	local MAPS_DIR = GAME .. "/places/maps"
	local SHARED = _ExtractTestCtx.SHARED
	local Sounds = _ExtractTestCtx.Sounds
	local abilityIds = _ExtractTestCtx.abilityIds
	local archetypes = _ExtractTestCtx.archetypes
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-227 the Thornmother")

	local K = assert(archetypes.thornmother, "the Thornmother archetype is loaded")

	test("ot-227: the Thornmother validates as a horror killer with verified sounds", function()
		local ok, errs = KillerSchema.validate(K, abilityIds, Sounds)
		check(ok, table.concat(errs, "; "))
		eq(K.id, "thornmother", "id")
		eq(K.name, "The Thornmother", "name")
		eq(table.concat(K.genres, ","), "horror", "horror only")
		for key, name in K.sounds do
			local s = Sounds[name]
			check(s ~= nil, `{key}: {name} exists`)
		end
		eq(K.sounds.footsteps, "mob_thorn_creak", "the Thornling's creak for her steps")
	end)

	test("ot-227: related to the Thornling, not a copy (D124)", function()
		local thornling = loadModule(SHARED .. "Mobs/thornling.luau")
		local function same(a: { number }, b: { number }): boolean
			return a[1] == b[1] and a[2] == b[2] and a[3] == b[3]
		end
		check(same(K.look.body, thornling.look.body), "the Thornling's bark brown")
		check(same(K.look.mask, thornling.look.accent), "the Thornling's moss green")
		check(same(K.look.eyes, thornling.look.eyes), "the Thornling's amber eyes")
		check(K.look.height >= 4 * thornling.look.height, "far larger than a Thornling")
		check(K.look.crawl ~= true, "she walks; the Thornling crawls")
		check(K.attacks[1].kind ~= thornling.attacks[1].kind, "a slam, not the Thornling's dart")
	end)

	test("ot-227: a slow, readable region boss with about 1400 health", function()
		eq(K.toughness.health, 1400, "bosses.md: about 1400")
		local slasher = archetypes.masked_slasher
		check(K.movement.runSpeed < slasher.movement.runSpeed, "slower on foot than the Masked Slasher")
		check(K.movement.runSpeed < KillerSchema.SprintSpeed, "below sprint")
		local slam = K.attacks[1]
		eq(slam.id, "root_slam", "the root slam")
		eq(slam.kind, "swipe", "a wide sweep")
		local longest = 0
		for _, id in { "masked_slasher", "trapper" } do -- the other region bosses
			for _, a in archetypes[id].attacks do
				longest = math.max(longest, a.windup)
			end
		end
		check(slam.windup > longest, "the longest telegraph of any region boss")
		check(slam.damage <= 40, "no harder than the Masked Slasher's lunge")
		for _, a in K.abilities do
			if a.speed then
				check(a.speed < KillerSchema.SprintSpeed, a.id .. ": a surge below sprint speed")
			end
		end
		eq(K.behavior.stalk.freezeWhenWatched, true, "a tree while watched")
	end)

	test("ot-227: she replaces the Masked Slasher at Forest Cabin, not at Slasher Town", function()
		local forest = loadModule(MAPS_DIR .. "/forest_cabin/src/map/Manifest.luau")
		local ids = {}
		for _, k in forest.killers do
			ids[k.archetype] = k.count
		end
		eq(ids.thornmother, 1, "one Thornmother")
		eq(ids.masked_slasher, nil, "no Masked Slasher at Forest Cabin")
		local town = loadModule(MAPS_DIR .. "/slasher_town/src/map/Manifest.luau")
		local slasherThere = false
		for _, k in town.killers do
			slasherThere = slasherThere or k.archetype == "masked_slasher"
		end
		-- OT-334: Forest Cabin joins Slasher Town as region 2, so the Thornmother is placed there,
		-- but only in the forest region; Slasher Town's own region keeps the Masked Slasher.
		for _, region in town.regions do
			for _, k in region.killers or {} do
				if region.id == "slasher_town" then
					check(k.archetype ~= "thornmother", "not in the Slasher Town region")
				end
			end
		end
		check(slasherThere, "the Masked Slasher stays Slasher Town's region boss")
		local build = fs.readFile(MAPS_DIR .. "/forest_cabin/src/map/Build.luau")
		check(string.find(build, '{ Killer = "thornmother", TerritoryRadius = 200 }', 1, true) ~= nil, "spawn marker")
		check(string.find(build, 'Killer = "masked_slasher"', 1, true) == nil, "no Slasher marker left")
	end)

	test("ot-227: a region boss in the sim, the analytics enums and the docs", function()
		local sim = fs.readFile(GAME .. "/tools/economy_sim.luau")
		check(string.find(sim, 'thornmother = "region_boss"', 1, true) ~= nil, "Sim.BossTiers")
		local Events = loadModule(SHARED .. "AnalyticsEvents.luau")
		check(
			Events.validate("killer_drive_off", { map = "forest_cabin", killer = "thornmother" }) ~= nil,
			"killer events accept her"
		)
		local bosses = fs.readFile(GAME .. "/docs/bosses.md")
		check(
			string.find(bosses, "| The Thornmother (`thornmother`) | horror | Forest Cabin | live", 1, true) ~= nil,
			"roster row"
		)
		local levels = fs.readFile(GAME .. "/docs/enemy_levels.md")
		check(string.find(levels, "| thornmother | 1 (1-8) |", 1, true) ~= nil, "duel results")
	end)
end
