-- Tests: hub
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local factions = _ExtractTestCtx.factions
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	print("hub")

	test("hub: a booth with an NPC for every faction, inside the plaza, anchored", function()
		local FactionBooths = loadModule(GAME .. "/places/hub/src/server/FactionBooths.luau", buildEnv)
		local HubSocial = loadModule(GAME .. "/places/hub/src/server/HubSocial.luau", buildEnv)
		local root = roblox.Instance.new("Folder")
		local booths = FactionBooths.build(root, factions)
		HubSocial.build(root)
		for _, f in factions do
			local part = booths[f.id]
			check(part and part:IsA("BasePart"), "booth NPC part for " .. f.id)
		end
		local parts = 0
		for _, inst in root:GetDescendants() do
			if inst:IsA("BasePart") then
				parts += 1
				check(inst.Anchored, inst.Name .. " anchored")
				local p = inst.CFrame.Position
				check(math.abs(p.X) <= 120 and math.abs(p.Z) <= 120 and p.Y >= 0, inst.Name .. " inside the plaza")
			end
		end
		check(parts < 1500, "hub booths and social area stay under 1500 parts, got " .. parts)
		-- booths do not overlap each other (slot centres at least 20 studs apart)
		local centres = {}
		for id, part in booths do
			for other, c in centres do
				check((part.CFrame.Position - c).Magnitude >= 20, id .. " overlaps " .. other)
			end
			centres[id] = part.CFrame.Position
		end
	end)
end
