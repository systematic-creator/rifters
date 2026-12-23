-- Tests: OT-293 (D170), the optional stealth playstyle: crouch (slower, quieter, seen from
-- less far), ambush and backstab on unaware enemies (small on killers), vanish (drops aggro,
-- breaks a killer chase only briefly), all server-validated; a Rifter who never uses them is
-- unchanged.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	print("ot-293 stealth viability")

	local S = loadModule(SHARED .. "StealthRules.luau")
	local SERVER = GAME .. "/shared/src/server/"
	local CLIENT = GAME .. "/shared/src/client/"
	local MAPS = GAME .. "/places/maps/"

	local function noComments(src: string): string
		return (src:gsub("%-%-[^\n]*", ""))
	end

	test("ot-293: a Rifter who never crouches or vanishes is unchanged", function()
		for _, kind in { "step", "sprint", "loot", "search", "swing", "skill", "extract" } do
			eq(S.noiseFactor(kind, false, false), 1, kind .. ": full noise when standing")
		end
		eq(S.sightFactor("mob", false, false), 1, "mobs see a standing Rifter at the usual range")
		eq(S.sightFactor("killer", false, false), 1, "killers too")
		-- a hit that is not an ambush is never changed
		eq(S.ambushDamage(20, false, "mob", "wayfarer"), 20, "no ambush: same damage")
		eq(S.hitMult("mob", "chase", 7, 7, false, 0, 1, 0, -1, nil), 1, "a mob chasing the Rifter: no bonus")
		eq(S.vanishLeft(100, nil), 0, "vanish is ready before its first use")
	end)

	test("ot-293: crouch is slower and quieter; fighting stays loud", function()
		check(S.CrouchSpeedFactor > 0.3 and S.CrouchSpeedFactor < 1, "crouch is slower, but still moves")
		check(S.noiseFactor("step", true, false) < 0.5, "crouched steps are much quieter")
		check(S.noiseFactor("sprint", true, false) < 0.5, "a crouching Rifter cannot sprint loudly")
		check(S.noiseFactor("loot", true, false) < 1, "careful looting is quieter")
		eq(S.noiseFactor("swing", true, false), 1, "a swing is as loud as ever")
		eq(S.noiseFactor("skill", true, true), 1, "a skill is as loud as ever, even vanished")
		check(S.noiseFactor("step", false, true) <= S.noiseFactor("step", true, false), "vanished is quietest")
		check(S.sightFactor("mob", true, false) < 1, "mobs see a crouching Rifter from less far")
		check(S.sightFactor("killer", true, false) > 0, "a killer still sees a crouching Rifter")
	end)

	test("ot-293: an ambush needs an unaware enemy and crouch or a backstab", function()
		check(S.unaware("mob", "wander", nil, 1), "a wandering mob is unaware")
		check(S.unaware("mob", "idle", nil, 1), "an idle mob is unaware")
		check(not S.unaware("mob", "chase", 1, 1), "a chasing mob is aware")
		check(not S.unaware("mob", "attack", 2, 1), "an attacking mob is aware of everyone")
		check(not S.unaware("mob", nil, nil, 1), "unknown state: no ambush")
		check(S.unaware("killer", "wander", nil, 1), "a wandering killer is unaware")
		check(not S.unaware("killer", "stalk", 1, 1), "a stalking killer is aware")
		check(not S.unaware("killer", "chase", 2, 1), "a chasing killer is aware")
		-- behind: the target looks along +Z, so the attacker at -Z is behind it
		check(S.behind(0, 1, 0, -1), "straight behind")
		check(S.behind(0, 1, 0.5, -1), "behind and a little to the side")
		check(not S.behind(0, 1, 1, 0), "beside is not behind")
		check(not S.behind(0, 1, 0, 1), "in front is not behind")
		check(not S.behind(0, 0, 0, -1), "no facing: not behind")
		check(not S.behind(0 / 0, 1, 0, -1), "NaN: not behind")
		check(S.isAmbush(true, true, false), "unaware and crouched")
		check(S.isAmbush(true, false, true), "unaware and from behind")
		check(not S.isAmbush(true, false, false), "unaware, standing, in front: no")
		check(not S.isAmbush(false, true, true), "aware: never")
		eq(S.hitMult("mob", "wander", nil, 1, true, 0, 1, 0, 1, nil), S.MobAmbush, "crouched ambush on a mob")
		eq(S.hitMult("mob", "wander", nil, 1, false, 0, 1, 0, -1, nil), S.MobAmbush, "a backstab on a mob")
	end)

	test("ot-293: ambush bonuses stay inside the caps; killers and bosses stay dangerous", function()
		check(S.MobAmbush > 1, "an ambush on a mob is a real bonus")
		check(S.KillerAmbush > 1 and S.KillerAmbush < S.MobAmbush, "an ambush on a killer is a small bonus")
		for _, classId in { "wayfarer", "knight", "lamplighter", "nope", 42 } do
			check(S.ambushMult("mob", classId) <= S.MaxAmbush, tostring(classId) .. ": mob ambush capped")
			check(S.ambushMult("killer", classId) <= 1.35, tostring(classId) .. ": killer ambush stays small")
		end
		check(S.ambushMult("mob", "wayfarer") > S.ambushMult("mob", "knight"), "stealth kits scale ambush more")
		check(S.ambushMult("killer", "wayfarer") >= S.ambushMult("killer", "knight"), "a stealth kit's edge on killers")
		eq(S.ambushDamage(20, true, "mob", "knight"), 20 * S.MobAmbush, "ambush damage")
		eq(S.ambushDamage(-5, true, "mob", "knight"), -5, "bad damage is never scaled")
		check(S.KillerVanishSight > 0, "a vanished Rifter is still seen by a killer up close")
		check(S.KillerBreakSeconds < S.MobForgetSeconds, "a killer's chase breaks only briefly")
	end)

	test("ot-293: vanish is short with a short cooldown", function()
		check(S.VanishSeconds >= 1.5 and S.VanishSeconds <= 4, "a moment unseen")
		check(S.VanishCooldown >= 15 and S.VanishCooldown <= 45, "a short cooldown")
		eq(S.sightFactor("mob", false, true), S.VanishSight, "mobs do not see a vanished Rifter")
		eq(S.vanishLeft(100, 100), S.VanishCooldown, "just used: full cooldown")
		eq(S.vanishLeft(100 + S.VanishCooldown, 100), 0, "ready again after the cooldown")
	end)

	test("ot-293: Noise takes a damper that only ever quiets", function()
		local Noise = loadModule(SERVER .. "Noise.luau", {
			os = os,
			table = table,
			math = math,
			pcall = pcall,
			type = type,
		})
		local V = roblox.Vector3
		local here = V.new(0, 0, 0)
		local at = V.new(10, 0, 0)
		Noise.emit(here, 14, "step")
		check(Noise.heardAt(at, os.clock() - 1, 1) ~= nil, "no damper: a step is heard 10 studs away")
		Noise.setDamper(function(_pos, radius, kind)
			return if kind == "step" then radius * 0.35 else radius * 5
		end)
		local before = os.clock()
		Noise.emit(here, 14, "step")
		local event = Noise.heardAt(at, before, 1)
		check(event == nil or event.at < before, "a damped step is not heard 10 studs away")
		Noise.emit(here, 4, "swing")
		local swing = Noise.heardAt(V.new(15, 0, 0), before, 1)
		check(swing == nil, "a damper can never make a noise louder")
		Noise.setDamper(function()
			error("boom")
		end)
		Noise.emit(here, 14, "sprint")
		check(Noise.heardAt(at, before, 1) ~= nil, "a failing damper leaves the radius as it was")
		Noise.setDamper(nil)
	end)

	test("ot-293: the server owns crouch and vanish; remotes are validated", function()
		local net = fs.readFile(SHARED .. "Net.luau")
		check(net:find('"Crouch"', 1, true) ~= nil, "Net has Crouch")
		check(net:find('"Vanish"', 1, true) ~= nil, "Net has Vanish")
		local src = noComments(fs.readFile(SERVER .. "Stealth.luau"))
		check(src:find('Remotes.on("Crouch"', 1, true) ~= nil, "Crouch handler")
		check(src:find("RemoteArgs.boolean(raw)", 1, true) ~= nil, "Crouch takes only a boolean")
		check(src:find('Remotes.on("Vanish"', 1, true) ~= nil, "Vanish handler")
		check(src:find("RemoteArgs.none(...)", 1, true) ~= nil, "Vanish takes nothing")
		check(src:find("Noise.setDamper(damper)", 1, true) ~= nil, "Stealth quiets crouched noise")
		check(src:find("Movement.setCrouch", 1, true) ~= nil, "crouch speed is server-owned")
		local doc = fs.readFile(GAME .. "/docs/anticheat.md")
		check(doc:find("`Crouch`", 1, true) ~= nil and doc:find("`Vanish`", 1, true) ~= nil, "anticheat rows")
		-- crouch only lowers the speed: no sprint, and a factor below 1
		local movement = noComments(fs.readFile(SERVER .. "Movement.luau"))
		check(movement:find("s.crouch == nil", 1, true) ~= nil, "no sprinting while crouched")
		check(movement:find("math.clamp(factor, 0.2, 1)", 1, true) ~= nil, "a crouch factor never speeds up")
	end)

	test("ot-293: enemies apply crouch, vanish and ambush on the server", function()
		local director = noComments(fs.readFile(SERVER .. "MobDirector.luau"))
		check(director:find('hushFlag(targets[pi], "Vanished")', 1, true) ~= nil, "a vanish drops mob aggro")
		check(director:find("stealthSight(targets[pi])", 1, true) ~= nil, "mobs see crouched Rifters from less far")
		local runtime = noComments(fs.readFile(SERVER .. "MobRuntime.luau"))
		check(runtime:find('ambushMult("mob"', 1, true) ~= nil, "mob takeHit applies the ambush")
		local killer = noComments(fs.readFile(SERVER .. "KillerAI.luau"))
		check(killer:find('ambushMult("killer"', 1, true) ~= nil, "killer takeHit applies the small ambush")
		check(killer:find("KILLER_BREAK_SECONDS", 1, true) ~= nil, "a vanish breaks a killer chase briefly")
		check(killer:find("* sightMult", 1, true) ~= nil, "killers see crouched Rifters from less far")
		-- the ambush helper reads crouch from the server's attribute, never from the client
		check(killer:find('GetAttribute("Crouching")', 1, true) ~= nil, "crouch is the server's attribute")
	end)

	test("ot-293: the client binds free inputs and every raid map starts stealth", function()
		local client = noComments(fs.readFile(CLIENT .. "StealthClient.luau"))
		check(client:find('Net.get("Crouch"):FireServer', 1, true) ~= nil, "client asks to crouch")
		check(client:find('Net.get("Vanish"):FireServer', 1, true) ~= nil, "client asks to vanish")
		check(client:find("DPad", 1, true) == nil, "no D-pad binds")
		check(client:find("Nav.active()", 1, true) ~= nil, "binds step aside while a panel is open")
		check(client:find("MobileControls.manage", 1, true) ~= nil, "touch buttons")
		for _, map in { "slasher_town", "forest_cabin", "dust_creek", "sundered_realm" } do
			local server = fs.readFile(MAPS .. map .. "/src/server/Main.server.luau")
			check(server:find('WaitForChild("Stealth")', 1, true) ~= nil, map .. ": server starts Stealth")
			local clientMain = fs.readFile(MAPS .. map .. "/src/client/Main.client.luau")
			check(
				clientMain:find('WaitForChild("StealthClient")', 1, true) ~= nil,
				map .. ": client starts StealthClient"
			)
		end
	end)
end
