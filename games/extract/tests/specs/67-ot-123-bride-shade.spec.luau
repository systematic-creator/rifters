-- Tests: OT-123 the Bride shade
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local KILLERS_DIR = _ExtractTestCtx.KILLERS_DIR
	local SHARED = _ExtractTestCtx.SHARED
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	-- OT-123: shared checks for a ghostly authored killer rig; returns the model and its extents.
	local function ot123Rig(id: string): (any, any, any)
		local Rig = loadModule(SHARED .. "KillerRigs/" .. id .. ".luau", buildEnv)
		local k = loadModule(KILLERS_DIR .. "/" .. id .. ".luau")
		local model = Rig.build(k, roblox.Vector3.new(0, 3, 0))
		eq(model.Name, k.name, id .. " model name")
		eq(model:GetAttribute("Killer"), id, id .. " killer attribute")
		check(model:HasTag("EX_Killer"), id .. " killer tag")
		eq(model.PrimaryPart.Name, "HumanoidRootPart", id .. " primary part")
		local humanoid = assert(model:FindFirstChildOfClass("Humanoid"), id .. " humanoid")
		eq(humanoid.RigType, roblox.Enum.HumanoidRigType.R15, id .. " R15 rig")
		eq(humanoid.HipHeight, 2, id .. " hip height")
		check(not humanoid.RequiresNeck and humanoid.MaxHealth == math.huge, id .. " humanoid contract")
		eq(humanoid.DisplayDistanceType, roblox.Enum.HumanoidDisplayDistanceType.None, id .. " hidden name")
		check(model:FindFirstChild("Head") ~= nil, id .. " named head")
		eq(model.PrimaryPart.CanCollide, true, id .. " root collides")
		local parts, visible, eyes = 0, 0, 0
		local lo = roblox.Vector3.new(math.huge, math.huge, math.huge)
		local hi = -lo
		local rootPos = model.PrimaryPart.CFrame.Position
		for _, child in model:GetDescendants() do
			if child:IsA("BasePart") then
				parts += 1
				check(not (child:IsA("MeshPart") or child:IsA("UnionOperation")), child.Name .. " is primitive")
				eq(child.CanCollide, child.Name == "HumanoidRootPart", `{id} {child.Name} collision`)
				if child.Name ~= "HumanoidRootPart" then
					visible += 1
					check(child.Transparency < 0.9, `{id} {child.Name} is not invisible`)
					local weld = child:FindFirstChildOfClass("WeldConstraint")
					check(weld ~= nil and weld.Part0 == model.PrimaryPart, `{id} {child.Name} welded to the root`)
					local p, h = child.CFrame.Position - rootPos, child.Size / 2
					lo = roblox.Vector3.new(
						math.min(lo.X, p.X - h.X),
						math.min(lo.Y, p.Y - h.Y),
						math.min(lo.Z, p.Z - h.Z)
					)
					hi = roblox.Vector3.new(
						math.max(hi.X, p.X + h.X),
						math.max(hi.Y, p.Y + h.Y),
						math.max(hi.Z, p.Z + h.Z)
					)
				end
				if child.Name == "Eye" then
					eyes += 1
					eq(child.Material, roblox.Enum.Material.Neon, id .. " eyes glow (Neon)")
					eq(child.Transparency, 0, id .. " eyes are solid")
					check(child.Color.B > child.Color.R, id .. " eyes are cold blue")
				elseif child.Material == roblox.Enum.Material.Neon then
					error(id .. ": only Eye parts may be Neon, not " .. child.Name)
				end
			elseif
				child:IsA("Light")
				or child:IsA("Decal")
				or child:IsA("Texture")
				or child:IsA("SpecialMesh")
				or child:IsA("SurfaceAppearance")
			then
				error(id .. " rig has an unexpected " .. child.ClassName)
			end
		end
		check(parts <= 28 and visible >= 10, `{id}: bounded detailed rig, {parts} parts, {visible} visible`)
		eq(eyes, 2, id .. " has two Eye parts")
		check(math.abs(lo.Y + 3) <= 0.05, `{id} rests on the ground ({lo.Y})`)
		check(math.abs((hi.Y - lo.Y) - k.look.height) <= 0.1, `{id} height {hi.Y - lo.Y} matches look.height`)
		local src = fs.readFile(SHARED .. "KillerRigs/" .. id .. ".luau")
		check(string.sub(src, 1, 9) == "--!strict", id .. " strict")
		for _, banned in { "rbxassetid", "http", "PointLight", "SpotLight", "Decal", "MeshPart" } do
			check(not string.find(src, banned, 1, true), `{id} has no {banned}`)
		end
		return model, lo, hi
	end

	test("OT-123 the Phantom Bride and the Shade custom rigs are ghostly, bounded and distinct", function()
		local bride = ot123Rig("phantom_bride")
		local shade = ot123Rig("shade")
		-- only the Bride carries a weapon; the Shade has none in data and no Weapon part
		check(bride:FindFirstChild("Weapon") ~= nil, "the Bride has her bouquet as Weapon")
		check(loadModule(KILLERS_DIR .. "/shade.luau").look.weapon == nil, "Shade data has no weapon")
		for _, child in shade:GetDescendants() do
			check(string.sub(child.Name, 1, 6) ~= "Weapon", "the Shade has no Weapon part")
		end
		-- the bride reads as a bride; the Shade has none of it
		for _, name in { "Skirt", "SkirtHem", "Train", "Veil", "VeilTop", "Sash", "BloomA" } do
			check(bride:FindFirstChild(name) ~= nil, "Bride landmark " .. name)
			check(shade:FindFirstChild(name) == nil, "the Shade has no " .. name)
		end
		-- the Shade is barely solid; its eyes are its landmark and outsize the Bride's
		local seeThrough = 0
		for _, child in shade:GetChildren() do
			if child:IsA("BasePart") and child.Name ~= "HumanoidRootPart" and child.Transparency >= 0.25 then
				seeThrough += 1
			end
		end
		check(seeThrough >= 10, `the Shade's body is partly transparent ({seeThrough} parts)`)
		local function eyeSize(model: any): number
			local e = model:FindFirstChild("Eye")
			return e.Size.X * e.Size.Y
		end
		check(eyeSize(shade) > eyeSize(bride), "the Shade's eyes are bigger")
		for _, name in { "Wisp1", "Wisp3", "Neck", "Mouth", "ArmL", "LegR" } do
			check(shade:FindFirstChild(name) ~= nil, "Shade landmark " .. name)
		end
		-- not the generic block body (Body, Head, Mask, eye holes and Weapon only)
		check(bride:FindFirstChild("ArmL") ~= nil and shade:FindFirstChild("ArmR") ~= nil, "both have arms")
		check(bride:FindFirstChild("Mask") == nil and shade:FindFirstChild("Mask") == nil, "no block-body mask")
		bride:Destroy()
		shade:Destroy()
		local registry = fs.readFile(SHARED .. "KillerRigs/init.luau")
		for _, id in { "phantom_bride", "shade" } do
			check(
				string.find(registry, `{id} = require(script:WaitForChild("{id}"))`, 1, true) ~= nil,
				"KillerRigs dispatches " .. id
			)
		end
	end)
end
