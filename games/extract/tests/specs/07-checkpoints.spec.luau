-- Tests: checkpoints
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local ItemDb = _ExtractTestCtx.ItemDb
	local Stash = _ExtractTestCtx.Stash
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local test = _ExtractTestCtx.test

	print("checkpoints")

	local function freshProfile(): any
		local p = Stash.defaultProfile(Config)
		p.stash = { bandage = 3, crowbar = 1 }
		p.loadout = { bandage = 2, crowbar = 1 }
		return p
	end

	test("checkpoint records a copy of what is carried", function()
		local p = freshProfile()
		check(Stash.beginRaid(p, "slasher_town", "r1", 100), "deploy")
		eq(p.raid.checkpointAt, 100, "deploy is the first checkpoint")
		local carried = { bandage = 2, crowbar = 1, gold_bar = 1 }
		Stash.checkpoint(p, carried, 130)
		carried.gold_bar = 5
		eq(p.raid.items.gold_bar, 1, "a copy, not the live table")
		eq(p.raid.checkpointAt, 130, "time")
	end)

	test("recover: a crashed raid returns its checkpoint once (idempotent)", function()
		local p = freshProfile()
		Stash.beginRaid(p, "slasher_town", "r1", 100)
		Stash.checkpoint(p, { bandage = 1, crowbar = 1, gold_bar = 1 }, 130)
		local n = Stash.recover(p, 200, Config.StashItemCap, "recovered")
		eq(n, 3, "items returned")
		eq(p.stash.gold_bar, 1, "loot back in the stash")
		eq(p.stash.bandage, 2, "1 left in stash + 1 carried")
		check(p.raid == nil, "raid cleared")
		eq(p.lastRaid.result, "recovered", "result")
		eq(Stash.recover(p, 201, Config.StashItemCap), 0, "second recover returns nothing")
		eq(p.stash.gold_bar, 1, "still one")
		eq(p.stats.deaths, 0, "not a death")
		eq(p.stats.extracts, 0, "not an extract")
	end)

	test("recover with no checkpoint returns the loadout (failed teleport)", function()
		local p = freshProfile()
		Stash.beginRaid(p, "slasher_town", "r1", 100)
		check(p.stash.crowbar == nil, "loadout left the stash")
		Stash.recover(p, 101, Config.StashItemCap)
		eq(Stash.gearCounts(p.gear).crowbar, 1, "crowbar back (as gear, v5)")
		eq(p.stash.bandage, 3, "bandages back")
	end)

	test("no double credit: extraction saved, or crash before the save", function()
		-- saved after extraction: the raid is gone, nothing to recover
		local p = freshProfile()
		Stash.beginRaid(p, "slasher_town", "r1", 100)
		Stash.checkpoint(p, { gold_bar = 1 }, 130)
		Stash.extract(p, { gold_bar = 1 }, 500, "slasher_town", 140, Config.StashItemCap)
		eq(Stash.recover(p, 150, Config.StashItemCap), 0, "nothing after a saved extraction")
		eq(p.stash.gold_bar, 1, "credited once")
		-- crash right after extracting but before the save: the stored record is the
		-- checkpoint copy (no extraction in it), so recovery credits it exactly once
		local stored = freshProfile()
		Stash.beginRaid(stored, "slasher_town", "r2", 100)
		Stash.checkpoint(stored, { gold_bar = 1 }, 130)
		local reloaded = Stash.sanitize(stored, ItemDb, Config)
		Stash.recover(reloaded, 200, Config.StashItemCap)
		eq(reloaded.stash.gold_bar, 1, "credited once after the crash")
		eq(reloaded.xp, 0, "no XP for a recovered raid")
	end)

	test("death still loses everything (and leaves nothing to recover)", function()
		local p = freshProfile()
		Stash.beginRaid(p, "slasher_town", "r1", 100)
		Stash.checkpoint(p, { gold_bar = 1, crowbar = 1 }, 130)
		Stash.lose(p, "slasher_town", "died", 140)
		eq(Stash.recover(p, 150, Config.StashItemCap), 0, "nothing")
		check(p.stash.gold_bar == nil and p.stash.crowbar == nil, "gone")
	end)

	test("profile v1 -> v4 migration keeps everything and adds the new fields", function()
		local v1 = {
			version = 1,
			coins = 250,
			xp = 900,
			backpackLevel = 2,
			stash = { gold_bar = 2 },
			loadout = {},
			raid = { id = "x", mapId = "slasher_town", items = { bandage = 1 }, startedAt = 5 },
			stats = { raids = 3, extracts = 2, deaths = 1 },
		}
		local p = Stash.sanitize(v1, ItemDb, Config)
		eq(p.version, Stash.Version, "upgraded version")
		eq(Stash.Version, 10, "v10 (contracts v7, last drop v10)")
		eq(p.coins, 250, "coins")
		eq(p.stash.gold_bar, 2, "stash")
		eq(p.raid.checkpointAt, 0, "checkpointAt defaults")
		eq(p.raid.items.bandage, 1, "raid items")
		check(type(p.factions) == "table" and next(p.factions) == nil, "factions default")
		check(type(p.flags) == "table", "flags default")
		-- round trip of a v2 record
		p.factions.horror =
			{ cp = 40, cpTotal = 120, quests = { ["lights_out@d1"] = { progress = 1, claimed = true } } }
		p.flags.speed = 2
		local again = Stash.sanitize(p, ItemDb, Config)
		eq(again.factions.horror.cpTotal, 120, "cpTotal kept")
		eq(again.factions.horror.quests["lights_out@d1"].claimed, true, "quest kept")
		eq(again.flags.speed, 2, "flags kept")
	end)

	test("faction standing is sanitized (no CP above lifetime, bad keys dropped)", function()
		local f = Stash.cleanFactions({
			horror = { cp = 999, cpTotal = 50, quests = { ok = { progress = -3, claimed = "yes" } } },
			["Bad Id"] = { cp = 5 },
			[3] = {},
			fantasy = "nope",
		})
		eq(f.horror.cp, 50, "cp capped at cpTotal")
		eq(f.horror.quests.ok.progress, 0, "progress clamped")
		eq(f.horror.quests.ok.claimed, false, "claimed must be true")
		check(f["Bad Id"] == nil and f[3 :: any] == nil and f.fantasy == nil, "bad entries dropped")
	end)

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.freshProfile = freshProfile
end
