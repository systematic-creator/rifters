-- Tests: OT-276 Rust Lands enemy visuals (the Trapper, the Shade, the Coyote and the Husk).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	local Config = _ExtractTestCtx.Config
	local KILLERS_DIR = _ExtractTestCtx.KILLERS_DIR
	local SHARED = _ExtractTestCtx.SHARED
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	-- Part counts before OT-276 (the floor) and the glowing Eye parts each must keep.
	local killers = {
		trapper = { before = 27, eyes = 0, weapon = true },
		shade = { before = 18, eyes = 2, weapon = false },
	}

	test("OT-276 the Trapper and the Shade keep the rig contract, the caps and their telegraphs", function()
		for id, want in killers do
			local Rig = loadModule(SHARED .. "KillerRigs/" .. id .. ".luau", buildEnv)
			local k = loadModule(KILLERS_DIR .. "/" .. id .. ".luau")
			local model = Rig.build(k, roblox.Vector3.new(0, 3, 0))
			local root = model.PrimaryPart
			eq(root and root.Name, "HumanoidRootPart", id .. " root")
			eq(root.Size, roblox.Vector3.new(2, 2, 1), id .. " hitbox unchanged")
			eq(assert(model:FindFirstChildOfClass("Humanoid"), id .. " humanoid").HipHeight, 2, id .. " hip height")
			check(model:FindFirstChild("Head") ~= nil, id .. " Head")
			eq(model:FindFirstChild("Weapon") ~= nil, want.weapon, id .. " Weapon as before")
			local parts, eyes = 0, 0
			local lo, hi = math.huge, -math.huge
			local rootY = root.CFrame.Position.Y
			for _, child in model:GetDescendants() do
				if child:IsA("BasePart") then
					parts += 1
					check(not (child:IsA("MeshPart") or child:IsA("UnionOperation")), `{id} {child.Name} primitive`)
					eq(child.CanCollide, child == root, `{id} {child.Name}: only the root collides`)
					if child.Material == roblox.Enum.Material.Neon then
						eq(child.Name, "Eye", `{id}: only Eye parts glow ({child.Name})`)
						eyes += 1
					end
					if child ~= root then
						local weld = child:FindFirstChildOfClass("WeldConstraint")
						check(weld ~= nil and weld.Part0 == root, `{id} {child.Name} welded to the root`)
						local y, half = child.CFrame.Position.Y - rootY, child.Size.Y / 2
						lo, hi = math.min(lo, y - half), math.max(hi, y + half)
					end
				elseif child:IsA("Light") or child:IsA("Decal") or child:IsA("SpecialMesh") then
					error(`{id} rig has an unexpected {child.ClassName}`)
				end
			end
			check(parts <= 28, `{id}: {parts} parts within the 28-part killer cap`)
			check(parts > want.before, `{id}: {parts} parts, more detail than before ({want.before})`)
			eq(eyes, want.eyes, id .. " glowing Eye parts")
			check(math.abs(lo + 3) <= 0.05, `{id} rests on the ground ({lo})`)
			check(math.abs((hi - lo) - k.look.height) <= 0.1, `{id} height {hi - lo} matches look.height`)
			model:Destroy()
		end
	end)

	test("OT-276 the Shade's new wisps stay see-through and the Trapper's hood drape is leather", function()
		local Shade = loadModule(SHARED .. "KillerRigs/shade.luau", buildEnv)
		local shade = Shade.build(loadModule(KILLERS_DIR .. "/shade.luau"), roblox.Vector3.new(0, 3, 0))
		for _, name in { "Wisp4", "Wisp5", "HairWisp", "FingersL", "FingersR" } do
			local p = assert(shade:FindFirstChild(name), "Shade " .. name)
			check(p.Transparency >= 0.25, `Shade {name} is see-through`)
		end
		eq(shade:FindFirstChild("Brow").Transparency, 0, "the brow frames the eyes solidly")
		shade:Destroy()
		local Trapper = loadModule(SHARED .. "KillerRigs/trapper.luau", buildEnv)
		local trapper = Trapper.build(loadModule(KILLERS_DIR .. "/trapper.luau"), roblox.Vector3.new(0, 3, 0))
		eq(trapper:FindFirstChild("HoodDrape").Material, roblox.Enum.Material.Leather, "hood drape is leather")
		trapper:Destroy()
	end)

	test("OT-276 the Coyote and the Husk mob rigs stay within the mob cap with their tell eyes", function()
		local rigDir = SHARED .. "MobRigs/"
		local recipes = {}
		for _, file in fs.readDir(rigDir) do
			if file ~= "init.luau" and string.sub(file, -5) == ".luau" then
				recipes[string.sub(file, 1, -6)] = loadModule(rigDir .. file, buildEnv)
			end
		end
		local env = table.clone(buildEnv)
		env.script = {
			WaitForChild = function(_, key)
				return key
			end,
		}
		env.require = function(key: any): any
			return assert(recipes[key], "unknown MobRigs recipe " .. tostring(key))
		end
		local MobRigs = loadModule(rigDir .. "init.luau", env)
		for id, before in { dust_coyote = 17, prospector_husk = 18 } do
			local data = loadModule(SHARED .. "Mobs/" .. id .. ".luau")
			local model = assert(MobRigs.build(data), id .. " has an authored rig")
			local root = model.PrimaryPart
			local size = math.max(0.65, data.look.height * 0.22)
			check((root.Size - roblox.Vector3.new(size, size, size)).Magnitude < 1e-3, id .. " hitbox unchanged")
			local parts, eyes = 0, 0
			for _, child in model:GetDescendants() do
				if child:IsA("BasePart") then
					parts += 1
					eq(child.CanCollide, child == root, `{id} {child.Name}: only the root collides`)
					check(child.Material ~= roblox.Enum.Material.Neon, `{id} {child.Name}: no Neon at rest`)
					if string.sub(child.Name, 1, 3) == "Eye" then
						eyes += 1
					end
				end
			end
			check(parts <= Config.Mobs.MaxPartsPerMob, `{id}: {parts} parts within the mob cap`)
			check(parts >= before, `{id}: {parts} parts, at least as detailed as before ({before})`)
			eq(eyes, 2, id .. " keeps two Eye parts for the windup tell")
			model:Destroy()
		end
		local husk = loadModule(SHARED .. "Mobs/prospector_husk.luau")
		check(husk.look.light ~= nil, "the Husk keeps its OT-091 lantern light")
	end)
end
