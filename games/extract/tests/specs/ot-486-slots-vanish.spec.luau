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
end
