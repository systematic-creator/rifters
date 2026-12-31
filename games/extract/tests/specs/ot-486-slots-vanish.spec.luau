-- Tests: OT-486 active slots at level 1 and Vanish as a slot skill, in slot 3 by default
-- (spec 04 sections 9 and 10, D175, D243, D319). Loaded by games/extract/tests/run.luau. Do
-- not run this file directly.
return function(ctx)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local SHARED = ctx.SHARED
	local K = ctx.loadModule(SHARED .. "ClassKits.luau")
	local StealthRules = ctx.loadModule(SHARED .. "StealthRules.luau")
	local SERVER = ctx.GAME .. "/shared/src/server/"
	local CLIENT = ctx.GAME .. "/shared/src/client/"

	local function noComments(src: string): string
		return (src:gsub("%-%-[^\n]*", ""))
	end

	test("OT-486 all four active slots open at level 1", function()
		eq(table.concat(K.SlotLevels, ","), "1,1,1,1", "SlotLevels")
		for _, level in { 1, 2, 5, 15, 25, 35, 100 } do
			eq(K.slotsOpen(level), 4, `level {level}: four active slots`)
		end
		local kit = K.forClass("knight")
		for slot = 1, 3 do
			check(K.slotSkill(kit, slot, 1, K.NoVanish) == kit.skills[slot], `slot {slot} is usable at level 1`)
		end
	end)

	test("OT-486 Vanish sits in slot 3 by default, replacing the third signature skill", function()
		eq(K.DefaultVanishSlot, 3, "default slot 3 (D319)")
		for id, kit in K.Kits do
			eq(K.slotSkill(kit, 3, 1, nil), K.Vanish, id .. ": Vanish in slot 3 by default")
			eq(K.slotSkill(kit, 1, 1, nil), kit.skills[1], id .. ": slot 1 keeps its signature skill")
			eq(K.slotSkill(kit, 2, 1, nil), kit.skills[2], id .. ": slot 2 keeps its signature skill")
			eq(K.slotSkill(kit, 4, 1, nil), nil, id .. ": Vanish is not a Movement skill (never slot 4)")
			-- the signature lookup itself is unchanged
			eq(K.skillAt(kit, 3, 1), kit.skills[3], id .. ": skillAt still returns the kit's own skill")
		end
		-- a Rifter without a class has two kit skills and Vanish in slot 3
		eq(K.slotSkill(K.Default, 3, 1, nil), K.Vanish, "Default kit: Vanish in slot 3")
		-- hostile or unknown placements fall back to the default
		for _, bad in { 4, -1, 1.5, "3", 0 / 0, true, {} } do
			eq(K.vanishSlot(bad), 3, "a bad placement is the default: " .. tostring(bad))
		end
	end)

	test("OT-486 Vanish can move to slots 1 to 3, and swaps back out", function()
		local kit = K.forClass("wayfarer")
		for _, at in { 1, 2, 3 } do
			for slot = 1, 3 do
				local want = if slot == at then K.Vanish else kit.skills[slot]
				eq(K.slotSkill(kit, slot, 1, at), want, `Vanish in {at}: slot {slot}`)
			end
		end
		-- swapped back: every slot casts its signature skill again
		for slot = 1, 3 do
			eq(K.slotSkill(kit, slot, 1, K.NoVanish), kit.skills[slot], `swapped back: slot {slot}`)
		end
		eq(K.vanishSlot(0), 0, "0 means swapped out")
		eq(table.concat(K.VanishSlots, ","), "1,2,3", "slots 1 to 3 only")
	end)

	test("OT-486 Vanish keeps its cooldown and stealth rules", function()
		eq(K.Vanish.cooldown, StealthRules.VanishCooldown, "the same 30 s cooldown")
		eq(K.Vanish.effect.kind, "vanish", "a vanish effect")
		eq(StealthRules.VanishSeconds, 2.5, "still 2.5 s unseen")
		check(table.isfrozen(K.Vanish), "frozen")
		local code = noComments(ctx.fs.readFile(SERVER .. "ClassSkills.luau"))
		local at = code:find("function ClassSkills.use(", 1, true) :: number
		local body = code:sub(at, code:find("function ClassSkills.dodge(", 1, true) :: number)
		check(body:find("ClassKits.slotSkill(kit, slot, ClassSkills.levelOf(player), s.vanishSlot)", 1, true), "slot")
		local vanishAt = body:find("Stealth.vanish(player)", 1, true)
		local spendAt = body:find("ClassResources.canSpend", 1, true)
		check(vanishAt ~= nil, "Vanish from its slot goes through Stealth (one cooldown for both controls)")
		check((vanishAt :: number) < (spendAt :: number), "Vanish costs no class resource, as before")
		-- the old Vanish control stays until the slot version ships (spec 04 section 10)
		local stealth = noComments(ctx.fs.readFile(SERVER .. "Stealth.luau"))
		check(stealth:find('Remotes.on("Vanish"', 1, true) ~= nil, "the old Vanish control is still there")
	end)

	test("OT-486 the server validates the swap and the client only draws it", function()
		local code = noComments(ctx.fs.readFile(SERVER .. "ClassSkills.luau"))
		local at = code:find("function ClassSkills.setVanishSlot(", 1, true)
		check(at ~= nil, "a server swap")
		local body = code:sub(at :: number, code:find("\nend\n", at :: number, true) :: number)
		check(body:find("ClassKits.VanishSlots", 1, true) ~= nil, "only slots 1 to 3")
		check(body:find("ClassKits.NoVanish", 1, true) ~= nil, "or swapped out")
		check(body:find('SetAttribute("VanishSlot"', 1, true) ~= nil, "published to the client")
		check(code:find("vanishSlot = ClassKits.DefaultVanishSlot", 1, true) ~= nil, "a new Rifter starts at slot 3")
		local client = noComments(ctx.fs.readFile(CLIENT .. "ClassKitClient.luau"))
		check(client:find('GetAttribute("VanishSlot")', 1, true) ~= nil, "the client reads the placement")
		check(client:find('SetAttribute("VanishSlot"', 1, true) == nil, "and never sets it")
		check(client:find("ClassKits.slotSkill(", 1, true) ~= nil, "the client draws the same slot rule")
		check(client:find('readyIn(player, "VanishReadyAt")', 1, true) ~= nil, "Vanish shows its shared cooldown")
	end)

	test("OT-486 one swap control walks every placement and comes back to slot 3", function()
		local seen = {}
		local at = K.DefaultVanishSlot
		for _ = 1, 4 do
			table.insert(seen, at)
			at = K.nextVanishSlot(at)
		end
		eq(table.concat(seen, ","), "3,2,1,0", "slot 3, 2, 1, then swapped out")
		eq(at, 3, "and back to the default")
		eq(K.nextVanishSlot(nil), 2, "an unset placement counts as slot 3")
		eq(K.nextVanishSlot("x"), 2, "so does a bad one")
		for _ = 1, 20 do
			at = K.nextVanishSlot(at)
			check(at == 0 or table.find(K.VanishSlots, at) ~= nil, "never outside 0 to 3: " .. at)
		end
	end)

	test("OT-486 the SetVanishSlot request is rate-limited, validated and keeps cooldowns", function()
		-- Net.luau needs the engine, so it is read as text (16-coverage checks the list itself)
		local net = ctx.fs.readFile(SHARED .. "Net.luau")
		local clientAt = net:find("-- client -> server", 1, true) :: number
		check(net:find('"SetVanishSlot"', clientAt, true) ~= nil, "a client -> server request")

		local code = noComments(ctx.fs.readFile(SERVER .. "ClassSkills.luau"))
		local at = code:find('Remotes.on("SetVanishSlot", 0.5,', 1, true)
		check(at ~= nil, "rate-limited to one swap every half second")
		local body = code:sub(at :: number, code:find("local function watch", at :: number, true) :: number)
		check(
			body:find(
				"RemoteArgs.integer(rawSlot, ClassKits.NoVanish, ClassKits.VanishSlots[#ClassKits.VanishSlots])",
				1,
				true
			) ~= nil,
			"only whole numbers 0 to 3"
		)
		check(body:find('select("#", ...) > 0', 1, true) ~= nil, "nothing else rides along")
		check(body:find('AntiCheat.flag(player, "bad_args", "SetVanishSlot")', 1, true) ~= nil, "bad args flagged")
		check(body:find("ClassSkills.setVanishSlot(player, slot)", 1, true) ~= nil, "goes through the swap rule")

		-- a swap republishes the running cooldowns; it never starts or clears one
		local swapAt = code:find("function ClassSkills.setVanishSlot(", 1, true) :: number
		local swap = code:sub(swapAt, code:find("\nend\n", swapAt, true) :: number)
		check(swap:find("publishReadyAt(player, s)", 1, true) ~= nil, "cooldowns are republished")
		check(swap:find("s.used", 1, true) == nil, "the swap never touches a skill's last use")
		check(swap:find("Stealth.", 1, true) == nil, "nor Vanish's own cooldown")
		local pubAt = code:find("local function publishReadyAt(", 1, true) :: number
		local pub = code:sub(pubAt, code:find("\nend\n", pubAt, true) :: number)
		check(pub:find("ClassKits.cooldownLeft(placed, now, s.used[placed.id])", 1, true) ~= nil, "skills keep theirs")
		check(pub:find('GetAttribute("VanishReadyAt")', 1, true) ~= nil, "Vanish keeps its shared one")
		check(not pub:find("s%.used%[[^%]]+%]%s*="), "and only reads them")
	end)

	test("OT-486 the swap works on phone, controller and keyboard", function()
		local client = noComments(ctx.fs.readFile(CLIENT .. "ClassKitClient.luau"))
		check(
			client:find(
				'Net.get("SetVanishSlot"):FireServer(ClassKits.nextVanishSlot(player:GetAttribute("VanishSlot")))',
				1,
				true
			) ~= nil,
			"the request carries the next slot only"
		)
		check(client:find("Move Vanish", 1, true) ~= nil, "a touch button in the Skills fan")
		check(client:find("ClassKitClient.SwapKey = Enum.KeyCode.H", 1, true) ~= nil, "H on a keyboard")
		check(client:find("else ClassKitClient.SwapKey.Name", 1, true) ~= nil, "the keyboard hint names the same key")
		local CameraRules = ctx.loadModule(SHARED .. "CameraRules.luau")
		check(CameraRules.KeyboardKey ~= "H", "the swap key is not the camera toggle")
		-- no other bind in the game uses H
		for _, dir in { ctx.GAME .. "/shared/src/client/", SHARED } do
			for _, name in ctx.fs.readDir(dir) do
				if name:match("%.luau$") and name ~= "ClassKitClient.luau" then
					local src = ctx.fs.readFile(dir .. name)
					check(
						not src:find("KeyCode.H", 1, true) and not src:find('Key = "H"', 1, true),
						"H is free: " .. name
					)
				end
			end
		end
		check(client:find("ClassKitClient.SwapPad = Enum.KeyCode.ButtonL1", 1, true) ~= nil, "RB + LB on a controller")
		check(client:find("ClassKitClient.SwapPad\n", 1, true) ~= nil, "LB is bound in the hold-RB layer")
		check(client:find('Device.glyph("ButtonL1")', 1, true) ~= nil, "an on-screen hint for the controller")
		-- no clash with the old Vanish control (T, RB + Y) or the other RB layers (LS, RS)
		local stealth = ctx.fs.readFile(CLIENT .. "StealthClient.luau")
		check(stealth:find("VanishKey = Enum.KeyCode.T", 1, true) ~= nil, "the old control keeps T")
		check(not stealth:find("ButtonL1", 1, true), "StealthClient's RB layer has no LB")
		check(not ctx.fs.readFile(CLIENT .. "MapClient.luau"):find("ButtonL1", 1, true), "nor the map's")
		check(stealth:find("Nav.active()", 1, true) ~= nil, "panels still win")
		local swapAt = client:find("ClassKitClient.SwapAction,", 1, true) :: number
		check(client:find("if Nav.active() then", swapAt, true) ~= nil, "no swap while a panel is open")
	end)
end
