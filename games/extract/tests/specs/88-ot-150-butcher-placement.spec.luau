-- Tests: OT-150 Butcher placement on Slasher Town
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local builtRoots = _ExtractTestCtx.builtRoots
	local check = _ExtractTestCtx.check
	local test = _ExtractTestCtx.test

	-- The Butcher on Slasher Town (OT-150): one spawn outdoors in the Starlite Diner back
	-- lot, an 80-stud territory (not the data default 220), and three patrol points in it.
	test("slasher_town: the Butcher spawns at the Starlite Diner back lot", function()
		local root = builtRoots.slasher_town
		check(root ~= nil, "slasher_town was built")
		if not root then
			return
		end
		local spawn = nil
		for _, inst in root:GetDescendants() do
			if inst:IsA("BasePart") and inst:HasTag("EX_KillerSpawn") and inst:GetAttribute("Killer") == "butcher" then
				spawn = inst
			end
		end
		check(spawn ~= nil, "no EX_KillerSpawn with Killer = butcher")
		if spawn then
			local p = spawn.CFrame.Position
			-- outdoors behind the diner shell (diner spans x 40-80, z 29-55), not inside it
			check(p.Z > 55, `Butcher spawn z = {p.Z}, inside or in front of the diner shell`)
			check(
				math.abs(p.X - 60) <= 10 and math.abs(p.Z - 62) <= 10,
				`Butcher spawn at ({p.X}, {p.Z}), expected near (60, 62)`
			)
		end
	end)

	test("slasher_town: the Butcher's TerritoryRadius is 70 to 90", function()
		local root = builtRoots.slasher_town
		check(root ~= nil, "slasher_town was built")
		if not root then
			return
		end
		local spawn = nil
		for _, inst in root:GetDescendants() do
			if inst:IsA("BasePart") and inst:HasTag("EX_KillerSpawn") and inst:GetAttribute("Killer") == "butcher" then
				spawn = inst
			end
		end
		check(spawn ~= nil, "no EX_KillerSpawn with Killer = butcher")
		if spawn then
			local radius = spawn:GetAttribute("TerritoryRadius")
			check(type(radius) == "number", "Butcher spawn has no TerritoryRadius")
			if type(radius) == "number" then
				check(radius >= 70 and radius <= 90, `Butcher TerritoryRadius is {radius}, expected 70 to 90`)
			end
		end
	end)

	test("slasher_town: at least three patrol points lie in the Butcher's territory", function()
		local root = builtRoots.slasher_town
		check(root ~= nil, "slasher_town was built")
		if not root then
			return
		end
		local spawn = nil
		local patrol = {}
		for _, inst in root:GetDescendants() do
			if inst:IsA("BasePart") then
				if inst:HasTag("EX_KillerSpawn") and inst:GetAttribute("Killer") == "butcher" then
					spawn = inst
				elseif inst:HasTag("EX_PatrolPoint") then
					table.insert(patrol, inst.CFrame.Position)
				end
			end
		end
		check(spawn ~= nil, "no EX_KillerSpawn with Killer = butcher")
		if spawn then
			local p = spawn.CFrame.Position
			local radius = spawn:GetAttribute("TerritoryRadius")
			check(type(radius) == "number", "Butcher spawn has no TerritoryRadius")
			if type(radius) == "number" then
				local inside = 0
				for _, q in patrol do
					if (q - p).Magnitude <= radius then
						inside += 1
					end
				end
				check(inside >= 3, `only {inside} patrol points in the Butcher's territory (< 3)`)
			end
		end
	end)
end
