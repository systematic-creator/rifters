-- Tests: OT-124 Gremlin and Hollowed
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	test("OT-124 the Gremlin and the Hollowed detailed mob rigs are bounded, animatable and distinct", function()
		local rigDir = SHARED .. "MobRigs/"
		local recipes = {}
		for _, file in fs.readDir(rigDir) do
			if file ~= "init.luau" and string.sub(file, -5) == ".luau" then
				recipes[string.sub(file, 1, -6)] = loadModule(rigDir .. file, buildEnv)
			end
		end
		local rigsEnv = table.clone(buildEnv)
		rigsEnv.script = {
			WaitForChild = function(_, key)
				return key
			end,
		}
		rigsEnv.require = function(key: any): any
			return assert(recipes[key], "unknown MobRigs recipe " .. tostring(key))
		end
		local MobRigs = loadModule(rigDir .. "init.luau", rigsEnv)
		eq(MobRigs.build(loadModule(SHARED .. "Mobs/training_dummy.luau")), nil, "no recipe: nil")
		-- MobRuntime dispatches to MobRigs only for a real Shared tree; stand one in for `custom`.
		local function runtimeWith(rigs: any): any
			local env = table.clone(buildEnv)
			local sharedTree = {
				WaitForChild = function(_, key)
					return key
				end,
			}
			env.game = {
				GetService = function()
					return {
						WaitForChild = function()
							return sharedTree
						end,
					}
				end,
			}
			env.typeof = function(value: any): string
				return if value == sharedTree and rigs then "Instance" else typeof(value)
			end
			env.require = function(key: any): any
				return if key == "MobRigs" then rigs else Config
			end
			return loadModule(GAME .. "/shared/src/server/MobRuntime.luau", env)
		end
		local custom, stock = runtimeWith(MobRigs), runtimeWith(nil)
		eq(Config.Mobs.MaxPartsPerMob, 18, "the mob part cap is unchanged")
		local tops = {}
		local models = {}
		for _, id in { "gremlin", "hollowed" } do
			local data = loadModule(SHARED .. "Mobs/" .. id .. ".luau")
			eq(data.look.shape, "biped", id .. " stays a biped")
			local model = custom.buildRig(data)
			local base = stock.buildRig(data)
			models[id] = model
			local root = model.PrimaryPart
			eq(root and root.Name, "HumanoidRootPart", id .. " root")
			local humanoid = assert(model:FindFirstChildOfClass("Humanoid"), id .. " humanoid")
			check(math.abs(humanoid.HipHeight - data.look.height * 0.35) < 1e-6, id .. " biped HipHeight formula")
			check(not humanoid.RequiresNeck and not humanoid.BreakJointsOnDeath, id .. " humanoid flags")
			for _, name in { "Body", "Head", "Eye-1", "Eye1" } do
				check(model:FindFirstChild(name) ~= nil, `{id} has {name}`)
			end
			local motors = {}
			for _, joint in root:GetChildren() do
				if joint:IsA("Motor6D") then
					eq(joint.Part0, root, `{id} {joint.Name} from the root`)
					motors[joint.Part1] = true
				end
			end
			local function visibleParts(m: any): number
				local n = 0
				for _, child in m:GetDescendants() do
					if child:IsA("BasePart") and child.Name ~= "HumanoidRootPart" then
						n += 1
					end
				end
				return n
			end
			local parts = 0
			local lo, hi = math.huge, -math.huge
			local rootY = root.CFrame.Position.Y
			for _, child in model:GetDescendants() do
				if child:IsA("BasePart") then
					parts += 1
					check(not (child:IsA("MeshPart") or child:IsA("UnionOperation")), `{id} {child.Name} is primitive`)
					eq(child.CanCollide, child.Name == "HumanoidRootPart", `{id} {child.Name} collision`)
					if child ~= root then
						check(motors[child] == true, `{id} {child.Name} has a Motor6D from the root`)
						eq(child.Parent, model, `{id} {child.Name} is a direct child (the windup tell finds eyes)`)
						check(child.Material ~= roblox.Enum.Material.Neon, `{id} {child.Name}: no Neon at rest`)
						local y, half = child.CFrame.Position.Y - rootY, child.Size.Y / 2
						lo, hi = math.min(lo, y - half), math.max(hi, y + half)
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
			check(parts <= Config.Mobs.MaxPartsPerMob, `{id}: {parts} parts within the mob cap`)
			check(visibleParts(model) > visibleParts(base), `{id}: more visible parts than the stock rig`)
			local ground = -(root.Size.Y / 2 + humanoid.HipHeight)
			check(math.abs(lo - ground) <= 0.05, `{id} stands on the ground ({lo} vs {ground})`)
			check(math.abs((hi - lo) - data.look.height) <= 0.15, `{id} height {hi - lo} matches look.height`)
			tops[id] = hi - lo
			local src = fs.readFile(SHARED .. "MobRigs/" .. id .. ".luau")
			check(string.sub(src, 1, 9) == "--!strict", id .. " rig is strict")
			for _, banned in { "rbxassetid", "http", "Light", "Decal", "MeshPart", "Union", "Neon" } do
				check(not string.find(src, banned, 1, true), `{id} rig source has no {banned}`)
			end
			base:Destroy()
		end
		-- Landmarks: the Gremlin's ears and sack; the Hollowed's lantern and townsfolk clothes.
		local gremlin, hollowed = models.gremlin, models.hollowed
		for _, name in { "EarL", "EarR", "sack", "Trinket" } do
			check(gremlin:FindFirstChild(name) ~= nil, "Gremlin landmark " .. name)
			check(hollowed:FindFirstChild(name) == nil, "the Hollowed has no " .. name)
		end
		for _, name in { "lantern", "LanternHandle", "Cap", "Waistcoat", "ShoeL" } do
			check(hollowed:FindFirstChild(name) ~= nil, "Hollowed landmark " .. name)
			check(gremlin:FindFirstChild(name) == nil, "the Gremlin has no " .. name)
		end
		check(tops.hollowed > tops.gremlin * 1.6, "the Hollowed is clearly taller than the Gremlin")
		gremlin:Destroy()
		hollowed:Destroy()
		local runtimeSrc = fs.readFile(GAME .. "/shared/src/server/MobRuntime.luau")
		check(string.find(runtimeSrc, 'require(Shared:WaitForChild("MobRigs"))', 1, true) ~= nil, "buildRig hook")
		local registry = fs.readFile(SHARED .. "MobRigs/init.luau")
		for _, id in { "gremlin", "hollowed" } do
			check(string.find(registry, `	{id} = true,`, 1, true) ~= nil, "MobRigs lists " .. id)
		end
	end)
end
