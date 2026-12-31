-- Tests: OT-532 the server-written lastExtract snapshot (spec 09 section 3, D208, D360):
-- ExtractionReadoutService writes it on a successful extraction only, markViewed flips
-- `viewed` without touching any value, failed raids never clobber it, and ProfileStore keeps
-- and sanitizes the field on load. Loaded by games/extract/tests/run.luau. Do not run this
-- file directly.
return function(ctx: any)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local SHARED = ctx.SHARED
	local SERVER = ctx.GAME .. "/shared/src/server/"

	print("ot-532 extraction readout server")

	local Readout = ctx.loadModule(SHARED .. "ExtractionReadout.luau")
	-- the service as Roblox loads it, with ReplicatedStorage.Shared stubbed to the pure module
	local folder = {}
	function folder:WaitForChild(name: string): any
		return if name == "Shared" then folder else name
	end
	local Service = ctx.loadModule(SERVER .. "ExtractionReadoutService.luau", {
		game = {
			GetService = function(_self: any, _name: string): any
				return folder
			end,
		},
		require = function(name: string): any
			if name == "ExtractionReadout" then
				return Readout
			end
			error("ExtractionReadoutService requires an unknown module " .. tostring(name))
		end,
	})

	local function payload(overrides: { [string]: any }?): { [string]: any }
		local p: { [string]: any } = {
			result = "extracted",
			raidId = "raid_42",
			xpBySource = { combat = 120, extraction = 300 },
			loot = { { name = "Old Lantern", count = 2, quality = "fine", rarity = "rare" } },
			quests = { { name = "Clear the Mill", progress = 2, target = 3 } },
			fpGains = { { faction = "Ashfall Union", amount = 14 } },
			skillGains = { { skill = "combat", xp = 80, levelUps = 1 } },
			codexUnlocks = { "mob_ghoul", "mob_ghoul", "lore_mill_1" },
		}
		for k, v in overrides or {} do
			p[k] = v
		end
		return p
	end

	local function deepEq(a: any, b: any): boolean
		if type(a) ~= type(b) then
			return false
		end
		if type(a) ~= "table" then
			return a == b
		end
		for k, v in a do
			if not deepEq(v, b[k]) then
				return false
			end
		end
		for k in b do
			if a[k] == nil then
				return false
			end
		end
		return true
	end

	test("OT-532 an extraction writes an unviewed, server-stamped lastExtract", function()
		local profile: any = { coins = 500 }
		local ok, why = Service.recordExtraction(profile, payload(), 1_800_000_000)
		check(ok, "written: " .. tostring(why))
		local snap = profile.lastExtract
		check(type(snap) == "table", "the profile holds the snapshot")
		eq(snap.viewed, false, "viewed = false")
		eq(snap.raidId, "raid_42", "raid id")
		eq(snap.writtenAt, 1_800_000_000, "stamped with the server time")
		eq(snap.xpTotal, 420, "XP by source")
		eq(#snap.loot, 1, "loot row")
		eq(snap.fpTotal, 14, "FP")
		eq(snap.codexCount, 2, "codex keys deduplicated")
		eq(profile.coins, 500, "nothing else in the profile changes")
		check(Readout.isServerStamped(snap), "valid for the hub")
		check(Service.shouldAutoOpen(profile), "opens once in the hub (D360)")
		check(deepEq(Service.getLastExtract(profile), snap), "getLastExtract returns it")

		-- the payload's own stamp is never trusted: the server time wins
		local p2: any = {}
		Service.recordExtraction(p2, payload({ writtenAt = 5, viewed = true }), 1_900_000_000)
		eq(p2.lastExtract.writtenAt, 1_900_000_000, "server stamp")
		eq(p2.lastExtract.viewed, false, "always unviewed when written")
		-- a newer extraction replaces the old snapshot
		Service.recordExtraction(profile, payload({ raidId = "raid_43" }), 1_800_000_100)
		eq(profile.lastExtract.raidId, "raid_43", "the next extraction replaces it")
	end)

	test("OT-532 markViewed flips viewed without altering loot or XP", function()
		local profile: any = {}
		Service.recordExtraction(profile, payload(), 1_800_000_000)
		local before = table.clone(profile.lastExtract)
		check(Service.markViewed(profile), "marked")
		local after = profile.lastExtract
		eq(after.viewed, true, "viewed")
		check(not Service.shouldAutoOpen(profile), "no second auto-open")
		for _, field in { "raidId", "writtenAt", "xpBySource", "xpRows", "xpTotal", "loot", "quests" } do
			check(deepEq(after[field], before[field]), "unchanged: " .. field)
		end
		for _, field in { "fpGains", "fpTotal", "skillGains", "codexUnlocks", "codexCount" } do
			check(deepEq(after[field], before[field]), "unchanged: " .. field)
		end
		check(Service.markViewed(profile), "marking twice is harmless")
		eq(profile.lastExtract.viewed, true, "still viewed")
		check(not Service.markViewed({}), "nothing to mark")
		check(not Service.markViewed(nil), "no profile")
		eq(Service.getLastExtract({}), nil, "no snapshot")
	end)

	test("OT-532 failed raids and untrusted payloads never clobber lastExtract", function()
		local profile: any = {}
		Service.recordExtraction(profile, payload(), 1_800_000_000)
		local kept = profile.lastExtract
		for _, result in { "dead", "failed", "timeout", "collapsed", "", nil } do
			local ok, why = Service.recordExtraction(profile, payload({ result = result }), 1_800_000_500)
			check(not ok, "refused: " .. tostring(result))
			eq(why, "not_extracted", "reason: " .. tostring(result))
			check(profile.lastExtract == kept, "kept after " .. tostring(result))
		end
		-- teleport or client payloads, or a missing raid id, are refused too
		for _, bad in
			{
				payload({ fromTeleport = true }),
				payload({ source = "client" }),
				payload({ raidId = "" }),
			}
		do
			local ok = Service.recordExtraction(profile, bad, 1_800_000_500)
			check(not ok, "untrusted payload refused")
			check(profile.lastExtract == kept, "snapshot kept")
		end
		check(not Service.recordExtraction(profile, "x", 1), "not a table")
		check(not Service.recordExtraction(nil, payload(), 1), "no profile")
		-- a failed raid with no earlier extraction leaves none
		local fresh: any = {}
		Service.recordExtraction(fresh, payload({ result = "dead" }), 1)
		eq(fresh.lastExtract, nil, "nothing written")
	end)

	test("OT-532 ProfileStore round-trips and sanitizes lastExtract", function()
		-- the stored snapshot survives sanitize unchanged (load -> save -> load)
		local profile: any = {}
		Service.recordExtraction(profile, payload(), 1_800_000_000)
		Service.markViewed(profile)
		local once = Readout.sanitize(profile.lastExtract)
		local twice = Readout.sanitize(once)
		check(deepEq(once, profile.lastExtract), "a stored snapshot loads as it was")
		check(deepEq(twice, once), "and again")
		eq(once.viewed, true, "viewed survives a reload")

		-- corrupt or unknown fields are dropped; an unstamped record loads as none
		local dirty = table.clone(profile.lastExtract)
		dirty.injected = { coins = 1e9 }
		dirty.loot = { { name = "Old Lantern", count = 2, rarity = "rare", price = 1e9 } }
		for _ = 1, 40 do
			table.insert(dirty.loot, { name = "Spam", count = 1 })
		end
		local cleaned = Readout.sanitize(dirty)
		eq(cleaned.injected, nil, "unknown field dropped")
		eq(cleaned.loot[1].price, nil, "unknown row field dropped")
		check(#cleaned.loot <= Readout.MaxLootRows, "bounded")
		eq(Readout.sanitize({ raidId = "r" }), nil, "unstamped: none")
		eq(Readout.sanitize("junk"), nil, "junk: none")
		eq(Readout.sanitize(nil), nil, "missing: none")

		-- ProfileStore's load path runs exactly this on the stored field
		local src = ctx.fs.readFile(SERVER .. "ProfileStore.luau")
		local cleanAt = src:find("local function clean(data: any): any", 1, true)
		check(cleanAt ~= nil, "ProfileStore.clean")
		local body = src:sub(cleanAt :: number, src:find("\nend\n", cleanAt :: number, true) :: number)
		check(
			body:find("ExtractionReadout.sanitize(raw and raw.lastExtract)", 1, true) ~= nil,
			"lastExtract is sanitized on load"
		)
		check(body:find("profile.lastExtract = lastExtract", 1, true) ~= nil, "and kept on the profile")
		check(src:find('require(Shared:WaitForChild("ExtractionReadout"))', 1, true) ~= nil, "uses the pure module")
		-- saveNow writes a clone of the whole profile, so the field is saved with the payout
		check(src:find("local record = table.clone(profile)", 1, true) ~= nil, "saved with the profile")
	end)
end
