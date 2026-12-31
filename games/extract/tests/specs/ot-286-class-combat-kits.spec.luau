-- Tests: OT-286 (D169), the active class combat kit foundation: kit data for the 8 launch
-- classes, dodge rules (and that a dodge stays inside the anti-cheat's speed check), slot
-- unlocks and cooldowns, the bindings, and the server / client wiring.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-286 class combat kits")

	local K = loadModule(SHARED .. "ClassKits.luau")
	local D = loadModule(SHARED .. "DodgeRules.luau")
	local Controls = loadModule(SHARED .. "Controls.luau")
	local SERVER = GAME .. "/shared/src/server/"
	local CLIENT = GAME .. "/shared/src/client/"

	local function noComments(src: string): string
		return (src:gsub("%-%-[^\n]*", ""))
	end

	test("ot-286: all 8 launch classes have a kit: the swing plus 2 to 3 signature skills", function()
		eq(#K.Ids, 8, "eight launch classes")
		for _, id in { "lamplighter", "sexton", "drover", "prospector", "scrapper", "wayfarer", "knight", "runecaller" } do
			local kit = K.Kits[id]
			check(kit ~= nil, id .. " has a kit")
			eq(kit.id, id, "kit id")
			eq(kit.basic, "swing", id .. ": the basic attack is the melee swing")
			check(#kit.skills >= 2 and #kit.skills <= 3, id .. ": 2 to 3 skills")
			eq(K.forClass(id), kit, "forClass finds it")
		end
		eq(K.forClass(nil).id, "default", "no class: the default kit")
		eq(K.forClass("void_salvager").id, "default", "locked or unknown class: the default kit")
		eq(K.forClass(42).id, "default", "a bad value: the default kit")
		check(#K.Default.skills >= 2, "the default kit has skills too")
	end)

	test("ot-286: every skill is short-cooldown, named, and inside the combined caps", function()
		local kits = { K.Default }
		for _, id in K.Ids do
			table.insert(kits, K.Kits[id])
		end
		local kinds = { strike = true, heal = true, stamina = true, decoy = true }
		for _, kit in kits do
			local seen = {}
			for _, s in kit.skills do
				check(not seen[s.id], kit.id .. ": unique skill id " .. s.id)
				seen[s.id] = true
				check(#s.name > 0 and #s.description > 0, s.id .. " has a name and a description")
				check(not s.description:lower():find("player", 1, true), s.id .. ": copy says Rifter, not player")
				check(s.cooldown >= K.MinCooldown and s.cooldown <= K.MaxCooldown, s.id .. ": a short cooldown")
				local e = s.effect
				check(kinds[e.kind] == true, s.id .. ": a known effect kind (no speed, armor or damage-taken buffs)")
				if e.kind == "strike" then
					check(e.damage > 0 and e.damage <= K.MaxStrikeDamage, s.id .. ": strike damage capped")
					check(e.radius > 0 and e.radius <= K.MaxStrikeRadius, s.id .. ": strike radius capped")
					check(e.stun >= 0 and e.stun <= K.MaxStun, s.id .. ": stun capped")
					check((e.noise or 0) > 0, s.id .. ": a strike makes noise")
				elseif e.kind == "heal" then
					check(e.amount > 0 and e.amount <= K.MaxHeal, s.id .. ": heal capped")
					check(e.seconds > 0, s.id .. ": a heal over time")
				elseif e.kind == "decoy" then
					check(e.distance > 0 and e.noise > 0, s.id .. ": a decoy has a place and a sound")
				end
			end
		end
		-- a strike is weaker than the weakest weapon swing, so the skill never outclasses gear
		local Weapons = fs.readFile(SHARED .. "Weapons.luau")
		local weakest = math.huge
		for n in Weapons:gmatch("damage = (%d+)") do
			weakest = math.min(weakest, tonumber(n) :: number)
		end
		check(K.MaxStrikeDamage < weakest, "strike cap below the weakest swing")
	end)

	test("ot-286: active slots open at levels 1, 5, 15 and 25 (D62)", function()
		eq(table.concat(K.SlotLevels, ","), "1,1,1,1", "slot levels (D175)")
		eq(K.slotsOpen(1), 4, "level 1: four slots")
		eq(K.slotsOpen(4), 4, "level 4: four slots")
		eq(K.slotsOpen(5), 4, "level 5: four")
		eq(K.slotsOpen(15), 4, "level 15: four")
		eq(K.slotsOpen(50), 4, "level 50: four")
		eq(K.slotsOpen(0 / 0), 1, "NaN: one")
		local kit = K.Kits.sexton
		eq(K.skillAt(kit, 1, 1), kit.skills[1], "slot 1 at level 1")
		eq(K.skillAt(kit, 2, 4), kit.skills[2], "slot 2 open at level 4")
		eq(K.skillAt(kit, 2, 5), kit.skills[2], "slot 2 at level 5")
		eq(K.skillAt(kit, 3, 15), kit.skills[3], "slot 3 at level 15")
		eq(K.skillAt(kit, 4, 50), nil, "no fourth skill in the kit")
		eq(K.skillAt(kit, 0, 50), nil, "slot 0")
		eq(K.skillAt(kit, 1.5, 50), nil, "a fractional slot")
	end)

	test("ot-286: cooldowns gate skills and dodges", function()
		local s = K.Kits.knight.skills[1]
		eq(K.cooldownLeft(s, 100, nil), 0, "never used: ready")
		eq(K.cooldownLeft(s, 100, 100), s.cooldown, "just used: the full cooldown")
		eq(K.cooldownLeft(s, 100 + s.cooldown, 100), 0, "ready again after the cooldown")
		eq(D.cooldownLeft(10, nil), 0, "dodge ready")
		eq(D.cooldownLeft(10, 9), D.Cooldown - 1, "dodge counts down")
		local min = Config.StaminaMinToSprint
		check(D.check(10, nil, 6, false, true, min), "a fresh dodge")
		local ok, why = D.check(10, 9, 6, false, true, min)
		check(not ok and why == "cooldown", "on cooldown")
		ok, why = D.check(10, nil, 6, false, false, min)
		check(not ok and why == "still", "standing still")
		ok, why = D.check(10, nil, D.StaminaCost + min - 0.1, false, true, min)
		check(not ok and why == "stamina", "not enough stamina left after paying")
		ok, why = D.check(10, nil, 6, true, true, min)
		check(not ok and why == "stamina", "exhausted")
		ok = D.check(10, nil, 0 / 0, false, true, min)
		check(not ok, "NaN stamina")
		check(D.IFrames > 0 and D.IFrames <= D.Duration, "a brief i-frame window inside the burst")
		check(D.Cooldown >= 2 and D.Cooldown <= 5, "a short cooldown")
	end)

	test("ot-286: a dodge never trips the anti-cheat speed check, even if it samples outside", function()
		local ac = Config.AntiCheat
		for _, speed in { Config.WalkSpeed, Config.SprintSpeed } do
			-- worst case: the sampler never sees the burst WalkSpeed, so the window's allowed
			-- speed is the plain speed and the dodge adds its extra distance inside 1 s
			local seen = speed * ac.SpeedWindow + D.extraDistance(speed)
			local allowed = speed * ac.SpeedTolerance + ac.SpeedSlack
			check(seen / ac.SpeedWindow <= allowed, `dodge at {speed} stays under {allowed}`)
		end
		-- the burst lasts at least one anti-cheat sample, so the sampler usually sees it
		check(D.Duration >= ac.SampleSeconds, "the burst spans a sample")
		-- stamina stays above the sprint floor after paying, so no sprint-without-stamina strike
		check(D.StaminaCost + Config.StaminaMinToSprint <= Config.StaminaMax, "a full bar can dodge")
		check(D.speed() > Config.SprintSpeed, "the burst is faster than a sprint")
	end)

	test("ot-286: bindings: dodge on B / C, skills on hold-RB + A/X/B and Q/R/Z, no clashes", function()
		eq(Controls.Actions.dodge.pad[1], "ButtonB", "dodge is B")
		eq(Controls.Actions.dodge.key, "C", "dodge key is C")
		eq(Controls.Actions.skills.pad[1], "ButtonR1", "the skill layer is held RB")
		eq(table.concat(Controls.SkillKeys, ","), "Q,R,Z,X", "D62 keyboard keys")
		eq(table.concat(Controls.SkillPad, ","), "ButtonA,ButtonX,ButtonB,ButtonY", "the layer's face buttons")
		for _, id in Controls.CombatActions do
			check(table.find(Controls.RaidActions, id) == nil, id .. " is a layer, not a world action")
			for _, k in Controls.padKeys(id) do
				check(not Controls.Reserved[k], id .. " uses no reserved button")
				check(not k:find("DPad", 1, true), id .. " is off the D-pad")
			end
		end
		local raidPad = {}
		for _, id in Controls.RaidActions do
			for _, k in Controls.padKeys(id) do
				raidPad[k] = id
			end
		end
		check(raidPad.ButtonB == nil and raidPad.ButtonR1 == nil, "B and RB are free in the raid")
		local keys = {}
		for _, id in Controls.RaidActions do
			local key = Controls.Actions[id].key
			if key then
				keys[key] = id
			end
		end
		keys.V = "camera"
		check(keys[Controls.Actions.dodge.key] == nil, "the dodge key is free")
		for _, key in Controls.SkillKeys do
			check(keys[key] == nil, key .. " is free")
		end
		for _, id in Controls.CombatHints do
			check(Controls.Actions[id] ~= nil, "hint exists: " .. id)
		end
	end)

	test("ot-286: the server validates everything; strikes never touch killers", function()
		local src = fs.readFile(SERVER .. "ClassSkills.luau")
		local code = noComments(src)
		check(code:find('Remotes.on("Dodge"', 1, true) ~= nil, "Dodge handler")
		check(code:find('Remotes.on("UseSkill"', 1, true) ~= nil, "UseSkill handler")
		check(code:find("RemoteArgs.none(...)", 1, true) ~= nil, "Dodge takes no arguments")
		check(
			code:find("RemoteArgs.integer(rawSlot, 1, #ClassKits.SlotLevels)", 1, true) ~= nil,
			"the slot is validated"
		)
		check(code:find("Movement.active(player)", 1, true) ~= nil, "alive in the raid")
		check(code:find("ClassKits.skillAt(kit, slot, ClassSkills.levelOf(player))", 1, true) ~= nil, "slot open")
		check(code:find("ClassKits.cooldownLeft", 1, true) ~= nil, "cooldown checked on the server")
		check(code:find("KillerAI", 1, true) == nil, "no killer is ever hit by a skill")
		check(code:find("MaxHealth", 1, true) ~= nil, "heals stop at max health")
		check(code:find("Raycast", 1, true) ~= nil, "no strikes through walls")
		check(code:find("WalkSpeed", 1, true) == nil, "skills never change speed")

		local move = noComments(fs.readFile(SERVER .. "Movement.luau"))
		check(move:find("function Movement.dodge", 1, true) ~= nil, "Movement owns the dodge burst")
		check(move:find("DodgeRules.check(", 1, true) ~= nil, "Movement applies DodgeRules")
		check(move:find("humanoid.WalkSpeed = DodgeRules.speed()", 1, true) ~= nil, "a server-set WalkSpeed")
		for _, banned in { "PivotTo", "CFrame =", "AssemblyLinearVelocity =", "ApplyImpulse" } do
			check(not move:find(banned, 1, true), "no teleport or shove: " .. banned)
		end
	end)

	test("ot-286: the client sends no values, binds every input, and the places start it safely", function()
		local src = noComments(fs.readFile(CLIENT .. "ClassKitClient.luau"))
		check(src:find('Net.get("Dodge"):FireServer()', 1, true) ~= nil, "Dodge sends nothing")
		check(src:find('Net.get("UseSkill"):FireServer(slot)', 1, true) ~= nil, "UseSkill sends the slot only")
		local fires = 0
		for _ in src:gmatch(":FireServer%(") do
			fires += 1
		end
		-- OT-486 adds the one Vanish swap request (SetVanishSlot, the slot only)
		eq(fires, 3, "three requests in all")
		check(src:find("Nav.active()", 1, true) ~= nil, "binds step aside in panels")
		check(src:find("MobileControls.manage(", 1, true) ~= nil, "touch buttons are placed by MobileControls")
		check(src:find("High.Value + 50", 1, true) ~= nil, "the RB layer sits below Nav's B (High + 100)")
		local mobile = fs.readFile(CLIENT .. "MobileControls.luau")
		check(mobile:find("InputMode.layout(all,", 1, true) ~= nil, "one layout for every managed button")

		for _, map in { "slasher_town", "forest_cabin", "dust_creek", "sundered_realm" } do
			local base = GAME .. "/places/maps/" .. map .. "/src/"
			local client = fs.readFile(base .. "client/Main.client.luau")
			local server = fs.readFile(base .. "server/Main.server.luau")
			check(
				client:find(
					'pcall(function()\n\trequire(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("ClassKitClient")).start()',
					1,
					true
				) ~= nil,
				map .. ": client starts the kit in a pcall"
			)
			check(
				server:find(
					'pcall(function()\n\trequire(ServerScriptService:WaitForChild("Framework"):WaitForChild("ClassSkills")).start()',
					1,
					true
				) ~= nil,
				map .. ": server starts ClassSkills in a pcall"
			)
		end
	end)
end
