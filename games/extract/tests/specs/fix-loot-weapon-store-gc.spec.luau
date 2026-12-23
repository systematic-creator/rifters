-- Tests: weapon pickups keep their instances across garbage collection
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local loadLootSpawner = _ExtractTestCtx.loadLootSpawner
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	-- Regression for the CI flake "weapon rolls: map loot rolls each weapon into its own
	-- pickup; stackables stay counts" (the pickup holds its instance: expected 1, got 0).
	-- LootSpawner kept its weapon instances in a table with weak pickup keys. Luau can collect
	-- an Instance's userdata while the instance is still in the DataModel, so the entry
	-- vanished whenever a GC ran between spawning the pickup and reading it.

	-- Allocation pressure so Luau's collector runs and clears dead userdata.
	local function pressure()
		local held = 0
		for _ = 1, 40 do
			held += #table.create(2000000, 1.5)
		end
		check(held > 0, "allocation pressure ran")
	end

	test("weapon store: a weapon pickup keeps its instance after garbage collection", function()
		local LootSpawner, world = loadLootSpawner()
		do
			local rolled = LootSpawner.rollWeapon("fire_axe", "world", "slasher_town", 5, 42)
			local p = LootSpawner.createPickup(
				"fire_axe",
				1,
				roblox.Vector3.new(0, 0, 0),
				function() end,
				{ weapons = { rolled } }
			)
			eq(LootSpawner.weaponCount(p), 1, "holds its instance when made")
		end
		pressure()
		local found = 0
		for _, p in (world :: any).Loot:GetChildren() do
			if p:GetAttribute("ItemId") == "fire_axe" then
				found += 1
				eq(LootSpawner.weaponCount(p), 1, "still holds its instance after GC")
				local taken = LootSpawner.takeWeapons(p, 1)
				eq(#taken, 1, "the instance can still be taken")
				eq(LootSpawner.weaponCount(p), 0, "emptied after taking")
			end
		end
		eq(found, 1, "one axe pickup")
		world:Destroy()
	end)

	test("weapon store: map loot weapon pickups keep their instances after garbage collection", function()
		local LootSpawner, world = loadLootSpawner()
		local markers = {}
		for i = 1, 3 do
			-- Lune parts have no Position: a marker is only read for Position and LootTable
			table.insert(markers, {
				Position = roblox.Vector3.new(i * 10, 0, 0),
				GetAttribute = function()
					return nil
				end,
			})
		end
		local manifest = {
			id = "slasher_town",
			lootLevel = 5,
			defaultLootTable = "fixture",
			lootTableOverrides = {
				fixture = {
					rolls = 2,
					entries = {
						{ item = "fire_axe", weight = 1, min = 1, max = 1 },
						{ item = "battery", weight = 1, min = 3, max = 3 },
					},
				},
			},
		}
		local made = LootSpawner.spawnAll(markers, manifest, function() end)
		markers = nil
		pressure()
		local axes, batteries, seen = 0, 0, 0
		for _, p in (world :: any).Loot:GetChildren() do
			seen += 1
			local id = p:GetAttribute("ItemId")
			if id == "fire_axe" then
				axes += 1
				eq(LootSpawner.weaponCount(p), 1, "the axe pickup holds its instance after GC")
			elseif id == "battery" then
				batteries += 1
				eq(LootSpawner.weaponCount(p), 0, "a battery holds no instance")
			end
		end
		eq(seen, made, "every pickup made is in the Loot folder")
		check(axes > 0 and batteries > 0, "the seeded fixture makes both")
		world:Destroy()
	end)
end
