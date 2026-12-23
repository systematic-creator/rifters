-- Tests: OT-275 Lantern's Rest enemy visuals (the Thornmother rig and killer accents).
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

	-- Part counts before OT-275 (the floor: at least as detailed as before) and the number of
	-- glowing Eye parts each rig must keep for stealth and KillerFx.
	local killers = {
		thornmother = { before = 0, eyes = 2 },
		phantom_bride = { before = 20, eyes = 2 },
		masked_slasher = { before = 19, eyes = 0 },
		carnival_clown = { before = 25, eyes = 2 },
		killer_doll = { before = 23, eyes = 2 },
		butcher = { before = 22, eyes = 0 },
	}

	local function buildKiller(id: string): (any, any)
		local Rig = loadModule(SHARED .. "KillerRigs/" .. id .. ".luau", buildEnv)
		local k = loadModule(KILLERS_DIR .. "/" .. id .. ".luau")
		return Rig.build(k, roblox.Vector3.new(0, 3, 0)), k
	end

	test("OT-275 Lantern's Rest killer rigs keep the rig contract, the caps and their telegraphs", function()
		for id, want in killers do
			local model, k = buildKiller(id)
			local root = model.PrimaryPart
			eq(root and root.Name, "HumanoidRootPart", id .. " root")
			eq(root.Size, roblox.Vector3.new(2, 2, 1), id .. " hitbox unchanged")
			local humanoid = assert(model:FindFirstChildOfClass("Humanoid"), id .. " humanoid")
			eq(humanoid.HipHeight, if k.look.crawl then 0.5 else 2, id .. " hip height")
			check(model:FindFirstChild("Head") ~= nil, id .. " Head")
			check(model:FindFirstChild("Weapon") ~= nil, id .. " Weapon")
			eq(model:GetAttribute("Killer"), id, id .. " killer attribute")
			check(model:HasTag("EX_Killer"), id .. " killer tag")
			local parts, eyes = 0, 0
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
					end
				elseif
					child:IsA("Light")
					or child:IsA("Decal")
					or child:IsA("Texture")
					or child:IsA("SpecialMesh")
					or child:IsA("SurfaceAppearance")
				then
					error(`{id} rig has an unexpected {child.ClassName}`)
				end
			end
			check(parts <= 28, `{id}: {parts} parts within the 28-part killer cap`)
			check(parts > want.before, `{id}: {parts} parts, more detail than before ({want.before})`)
			eq(eyes, want.eyes, id .. " glowing Eye parts")
			local src = fs.readFile(SHARED .. "KillerRigs/" .. id .. ".luau")
			check(string.sub(src, 1, 9) == "--!strict", id .. " strict")
			for _, banned in { "rbxassetid", "http", "PointLight", "SpotLight", "Decal", "MeshPart" } do
				check(not string.find(src, banned, 1, true), `{id} has no {banned}`)
			end
			model:Destroy()
		end
	end)

	test("OT-275 the Thornmother is a tall root-and-bark rig related to the Thornling", function()
		local model, k = buildKiller("thornmother")
		local rootPos = model.PrimaryPart.CFrame.Position
		local lo, hi = math.huge, -math.huge
		for _, child in model:GetDescendants() do
			if child:IsA("BasePart") and child ~= model.PrimaryPart then
				local y, half = child.CFrame.Position.Y - rootPos.Y, child.Size.Y / 2
				lo, hi = math.min(lo, y - half), math.max(hi, y + half)
			end
		end
		check(math.abs(lo + 3) <= 0.05, `the Thornmother rests on the ground ({lo})`)
		check(math.abs((hi - lo) - k.look.height) <= 0.1, `height {hi - lo} matches look.height {k.look.height}`)
		for _, name in { "Body", "RootSkirt", "Face", "Crown", "CrownSpire", "Heartwood", "ArmL", "BootR", "ClawL" } do
			check(model:FindFirstChild(name) ~= nil, "Thornmother landmark " .. name)
		end
		-- related to the Thornling (D124): the same amber eyes and bark brown
		local thornling = loadModule(SHARED .. "Mobs/thornling.luau")
		local eye = model:FindFirstChild("Eye")
		eq(
			eye.Color,
			roblox.Color3.fromRGB(thornling.look.eyes[1], thornling.look.eyes[2], thornling.look.eyes[3]),
			"amber eyes"
		)
		eq(
			model.Body.Color,
			roblox.Color3.fromRGB(thornling.look.body[1], thornling.look.body[2], thornling.look.body[3]),
			"bark brown"
		)
		-- the heavy root limb reads as wood, not a blade
		eq(model.Weapon.Material, roblox.Enum.Material.Wood, "root limb is wood")
		model:Destroy()
		local registry = fs.readFile(SHARED .. "KillerRigs/init.luau")
		check(
			string.find(registry, 'thornmother = require(script:WaitForChild("thornmother"))', 1, true) ~= nil,
			"KillerRigs dispatches thornmother"
		)
	end)

	test("OT-275 the four Lantern's Rest mob rigs stay within the mob cap with their tell eyes", function()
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
		for _, id in { "thornling", "glimmer", "gremlin", "hollowed" } do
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
					if string.sub(child.Name, 1, 3) == "Eye" then
						eyes += 1
					end
				end
			end
			check(parts <= Config.Mobs.MaxPartsPerMob, `{id}: {parts} parts within the mob cap`)
			if data.look.eyes then
				eq(eyes, 2, id .. " keeps two Eye parts for the windup tell")
			end
			model:Destroy()
		end
	end)
end
