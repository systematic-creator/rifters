-- Tests: OT-277 Wacky World enemy visuals (the Wind-Up Mayor, Jack, the Heckler and the Chick).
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

	-- Part counts before OT-277 (the floor); both cartoon killers keep two glowing Eye parts.
	local killers = { windup_mayor = 25, jack_in_the_box = 20 }

	test("OT-277 the cartoon killers keep the rig contract, the caps and their telegraphs", function()
		for id, before in killers do
			local Rig = loadModule(SHARED .. "KillerRigs/" .. id .. ".luau", buildEnv)
			local k = loadModule(KILLERS_DIR .. "/" .. id .. ".luau")
			local model = Rig.build(k, roblox.Vector3.new(0, 3, 0))
			local root = model.PrimaryPart
			eq(root and root.Name, "HumanoidRootPart", id .. " root")
			eq(root.Size, roblox.Vector3.new(2, 2, 1), id .. " hitbox unchanged")
			eq(assert(model:FindFirstChildOfClass("Humanoid"), id .. " humanoid").HipHeight, 2, id .. " hip height")
			check(model:FindFirstChild("Head") ~= nil and model:FindFirstChild("Weapon") ~= nil, id .. " Head, Weapon")
			local parts, eyes = 0, 0
			local lo, hi = math.huge, -math.huge
			local rootY = root.CFrame.Position.Y
			for _, child in model:GetDescendants() do
				if child:IsA("BasePart") then
					parts += 1
					eq(child.CanCollide, child == root, `{id} {child.Name}: only the root collides`)
					if child.Material == roblox.Enum.Material.Neon then
						eq(child.Name, "Eye", `{id}: only Eye parts glow ({child.Name})`)
						eyes += 1
					end
					if child ~= root then
						eq(child.Transparency, 0, `{id} {child.Name} opaque toy`)
						local weld = child:FindFirstChildOfClass("WeldConstraint")
						check(weld ~= nil and weld.Part0 == root, `{id} {child.Name} welded to the root`)
						local cf, h = child.CFrame, child.Size / 2
						local ext = math.abs(cf.XVector.Y) * h.X
							+ math.abs(cf.YVector.Y) * h.Y
							+ math.abs(cf.ZVector.Y) * h.Z
						local y = cf.Position.Y - rootY
						lo, hi = math.min(lo, y - ext), math.max(hi, y + ext)
					end
				elseif child:IsA("Light") or child:IsA("Decal") or child:IsA("SpecialMesh") then
					error(`{id} rig has an unexpected {child.ClassName}`)
				end
			end
			check(parts <= 28, `{id}: {parts} parts within the 28-part killer cap`)
			check(parts > before, `{id}: {parts} parts, more detail than before ({before})`)
			eq(eyes, 2, id .. " two glowing Eye parts")
			check(math.abs(lo + 3) <= 0.05, `{id} rests on the ground ({lo})`)
			check(math.abs((hi - lo) - k.look.height) <= 0.1, `{id} height {hi - lo} matches look.height`)
			model:Destroy()
		end
	end)

	test("OT-277 the new toy accents are where they belong", function()
		local Mayor = loadModule(SHARED .. "KillerRigs/windup_mayor.luau", buildEnv)
		local mayor = Mayor.build(loadModule(KILLERS_DIR .. "/windup_mayor.luau"), roblox.Vector3.new(0, 3, 0))
		for _, name in { "Moustache", "Sash", "HatBand" } do
			check(mayor:FindFirstChild(name) ~= nil, "Mayor accent " .. name)
		end
		mayor:Destroy()
		local Jack = loadModule(SHARED .. "KillerRigs/jack_in_the_box.luau", buildEnv)
		local jack = Jack.build(loadModule(KILLERS_DIR .. "/jack_in_the_box.luau"), roblox.Vector3.new(0, 3, 0))
		for _, name in { "BoxDiamond", "Crank", "CrankGrip", "Button1", "CheekL", "CheekR" } do
			check(jack:FindFirstChild(name) ~= nil, "Jack accent " .. name)
		end
		check(jack.Crank.CFrame.Position.X > jack.Box.Size.X / 2, "the crank sticks out of the box side")
		jack:Destroy()
	end)

	test("OT-277 the Heckler and the Chick stay opaque toys within the mob cap", function()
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
		local accents =
			{ jelly_heckler = { "BrowL", "BrowR", "Tongue" }, clockwork_chick = { "WinderKey", "Comb", "ChestPlate" } }
		for id, names in accents do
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
					if child ~= root then
						eq(child.Transparency, 0, `{id} {child.Name} opaque`)
					end
					if string.sub(child.Name, 1, 3) == "Eye" then
						eyes += 1
					end
				end
			end
			check(parts <= Config.Mobs.MaxPartsPerMob, `{id}: {parts} parts within the mob cap`)
			check(parts > 14, `{id}: {parts} parts, more detail than before (14)`)
			eq(eyes, 2, id .. " keeps two Eye parts for the windup tell")
			for _, name in names do
				check(model:FindFirstChild(name) ~= nil, `{id} accent {name}`)
			end
			model:Destroy()
		end
	end)
end
