-- Tests: OT-405, dodge i-frames: boss and mob hits that land while the Rifter's
-- `Dodging` attribute is exactly true deal no damage and send no hit message.
-- The server modules need live Roblox services, so they cannot run offline;
-- this spec checks the guard in their source (before any TakeDamage or hit
-- message, with an early return) and that the normal damage code is unchanged
-- behind it. A guard written as `GetAttribute("Dodging") == true` with an
-- early return skips only when the value is exactly true: nil and false fall
-- through to the damage below, which is the "otherwise" case.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-405 dodge i-frames")

	local SERVER = GAME .. "/shared/src/server/"
	local DodgeRules = loadModule(SHARED .. "DodgeRules.luau")

	local function noComments(src: string): string
		return (src:gsub("%-%-[^\n]*", ""))
	end

	-- The slice of `src` from `startPat` up to the next TakeDamage after it,
	-- with the positions of the dodge guard and the hit message inside it.
	local function path(src: string, startPat: string): (string, number?, number?, number?)
		local startAt = src:find(startPat, 1, true)
		check(startAt ~= nil, "damage path exists: " .. startPat)
		local rest = src:sub(startAt :: number)
		local guardAt = rest:find('player:GetAttribute("Dodging") == true', 1, true)
		local damageAt = rest:find("humanoid:TakeDamage", 1, true)
		local messageAt = rest:find('Remotes.fire("Message"', 1, true)
		return rest, guardAt, damageAt, messageAt
	end

	-- A guard skips the hit only when it sits at the top of the path, returns
	-- early, and comes before both the damage and the hit message.
	local function checkGuard(rest: string, guardAt: number?, damageAt: number?, messageAt: number?, label: string)
		check(guardAt ~= nil, label .. ": reads the Dodging attribute with an exact true check")
		check(damageAt ~= nil, label .. ": still deals damage when not dodging")
		check(messageAt ~= nil, label .. ": still sends its hit message when not dodging")
		check((guardAt :: number) < (damageAt :: number), label .. ": the guard comes before TakeDamage")
		check((guardAt :: number) < (messageAt :: number), label .. ": the guard comes before the hit message")
		local between = rest:sub(guardAt :: number, damageAt :: number)
		check(between:find("return", 1, true) ~= nil, label .. ": the guard returns before any damage")
		check(between:find("TakeDamage", 1, true) == nil, label .. ": no damage before the guard returns")
	end

	local raid = noComments(fs.readFile(SERVER .. "RaidManager.luau"))
	local rift = noComments(fs.readFile(SERVER .. "RiftChallengeServer.luau"))

	test("ot-405: RaidManager boss hits skip damage and the hit message while Dodging is true", function()
		local rest, guardAt, damageAt, messageAt = path(raid, "local function damagePlayer(player")
		checkGuard(rest, guardAt, damageAt, messageAt, "boss damagePlayer")
		check(rest:find("cut you. Run!", 1, true) ~= nil, "boss hit message text unchanged")
		check(rest:find("humanoid:TakeDamage(amount)", 1, true) ~= nil, "boss damage amount unchanged")
	end)

	test("ot-405: RaidManager mob hits skip damage and the hit message while Dodging is true", function()
		local rest, guardAt, damageAt, messageAt = path(raid, "local function damagePlayerByMob(player")
		checkGuard(rest, guardAt, damageAt, messageAt, "mob damagePlayerByMob")
		check(rest:find("hit you.", 1, true) ~= nil, "mob hit message text unchanged")
		check(
			rest:find("MobRules.clampDamage(humanoid.Health, amount, Config.Mobs.PlayerHealthFloor)", 1, true) ~= nil,
			"mob health floor clamp unchanged"
		)
		check(rest:find("humanoid:TakeDamage(damage)", 1, true) ~= nil, "mob deals the clamped damage")
	end)

	test("ot-405: Rift Challenge boss hits skip damage and the hit message while Dodging is true", function()
		local rest, guardAt, damageAt, messageAt = path(rift, "damagePlayer = function(player")
		checkGuard(rest, guardAt, damageAt, messageAt, "Rift Challenge damagePlayer")
		check(rest:find("cut you. Run!", 1, true) ~= nil, "Rift Challenge hit message text unchanged")
		check(rest:find("humanoid:TakeDamage(amount)", 1, true) ~= nil, "Rift Challenge damage amount unchanged")
	end)

	test("ot-405: exactly the three scoped paths read Dodging, and only exactly true skips", function()
		local _, raidGuards = raid:gsub('player:GetAttribute%("Dodging"%) == true', "")
		eq(raidGuards, 2, "RaidManager guards its boss and mob paths, no more")
		local _, riftGuards = rift:gsub('player:GetAttribute%("Dodging"%) == true', "")
		eq(riftGuards, 1, "RiftChallengeServer guards its boss path, no more")
		-- The predicate itself: only the boolean true counts as dodging.
		for _, case in { { true, true }, { false, false }, { "true", false }, { 1, false } } do
			eq(case[1] == true, case[2], "Dodging value " .. tostring(case[1]) .. " skips only when exactly true")
		end
		eq(nil == true, false, "a nil Dodging attribute never skips")
	end)

	test("ot-405: the dodge mark and hazard damage are unchanged", function()
		eq(DodgeRules.IFrames, 0.2, "the i-frame window stays 0.2 s")
		local movement = noComments(fs.readFile(SERVER .. "Movement.luau"))
		check(movement:find('player:SetAttribute("Dodging", true)', 1, true) ~= nil, "Movement still marks Dodging")
		check(movement:find('player:SetAttribute("Dodging", nil)', 1, true) ~= nil, "Movement still clears Dodging")
		local hazards = noComments(fs.readFile(SERVER .. "Hazards.luau"))
		check(hazards:find("Dodging", 1, true) == nil, "hazard damage does not read Dodging")
		check(hazards:find("humanoid:TakeDamage", 1, true) ~= nil, "hazard damage itself unchanged")
	end)
end
