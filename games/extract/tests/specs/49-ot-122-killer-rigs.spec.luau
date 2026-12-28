-- Tests: OT-122 killer rigs
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local ContainerRules = _ExtractTestCtx.ContainerRules
	local ContainerTypes = _ExtractTestCtx.ContainerTypes
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local KILLERS_DIR = _ExtractTestCtx.KILLERS_DIR
	local LightingPresets = _ExtractTestCtx.LightingPresets
	local LootTables = _ExtractTestCtx.LootTables
	local MAPS_DIR = _ExtractTestCtx.MAPS_DIR
	local PropBuilder = _ExtractTestCtx.PropBuilder
	local SHARED = _ExtractTestCtx.SHARED
	local Sounds = _ExtractTestCtx.Sounds
	local VisualPresets = _ExtractTestCtx.VisualPresets
	local buildEnv = _ExtractTestCtx.buildEnv
	local buildMapWithManifest = _ExtractTestCtx.buildMapWithManifest
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local lootSpots = _ExtractTestCtx.lootSpots
	local luau = _ExtractTestCtx.luau
	local roblox = _ExtractTestCtx.roblox
	local seeded = _ExtractTestCtx.seeded
	local test = _ExtractTestCtx.test

	-- OT-122: shared checks for an upright authored killer rig; returns the model and its extents.
	local function ot122Rig(id: string): (any, any, any)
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
		check(model:FindFirstChild("Head") ~= nil and model:FindFirstChild("Weapon") ~= nil, id .. " Head and Weapon")
		local parts, visible = 0, 0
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
		check(math.abs(lo.Y + 3) <= 0.05, `{id} rests on the ground ({lo.Y})`)
		check(math.abs((hi.Y - lo.Y) - k.look.height) <= 0.1, `{id} height {hi.Y - lo.Y} matches look.height`)
		-- not the generic block body: that one is only Body, Head, Mask, eye holes and Weapon
		check(model:FindFirstChild("ArmL") ~= nil and model:FindFirstChild("BootR") ~= nil, id .. " has limbs")
		local src = fs.readFile(SHARED .. "KillerRigs/" .. id .. ".luau")
		check(string.sub(src, 1, 9) == "--!strict", id .. " strict")
		for _, banned in { "rbxassetid", "http", "PointLight", "SpotLight", "Decal", "MeshPart", "Neon" } do
			check(not string.find(src, banned, 1, true), `{id} has no {banned}`)
		end
		return model, lo, hi
	end

	test("OT-122 the Butcher and the Trapper custom rigs are detailed, bounded and distinct", function()
		local butcher, bLo, bHi = ot122Rig("butcher")
		local trapper, tLo, tHi = ot122Rig("trapper")
		-- the Butcher reads as the larger of the two
		check(bHi.Y - bLo.Y > tHi.Y - tLo.Y + 1, "the Butcher is taller")
		check(bHi.X - bLo.X > tHi.X - tLo.X, "the Butcher is broader")
		-- a cleaver is a flat, tall blade; a hook has a curve and a tip
		local blade = butcher.Weapon
		check(blade.Size.Y > blade.Size.X * 4 and blade.Size.Z > blade.Size.X * 4, "the cleaver blade is flat and wide")
		for _, name in { "WeaponSpine", "WeaponHandle", "Apron", "Mask", "Hood" } do
			check(butcher:FindFirstChild(name) ~= nil, "Butcher landmark " .. name)
		end
		for _, name in { "HookCurve", "HookTip", "WeaponHandle", "TrapJaw", "Chain1", "Chain3", "Mask", "Coat" } do
			check(trapper:FindFirstChild(name) ~= nil, "Trapper landmark " .. name)
		end
		-- no glowing eyes on either; the Trapper must not have any part named Eye
		for _, model in { butcher, trapper } do
			for _, child in model:GetDescendants() do
				check(string.sub(child.Name, 1, 3) ~= "Eye", model.Name .. " has no Eye part")
				if child:IsA("BasePart") then
					check(child.Material ~= roblox.Enum.Material.Neon, child.Name .. " does not glow")
				end
			end
		end
		check(loadModule(KILLERS_DIR .. "/trapper.luau").look.eyes == nil, "Trapper data keeps no eyes")
		butcher:Destroy()
		trapper:Destroy()
		local registry = fs.readFile(SHARED .. "KillerRigs/init.luau")
		for _, id in { "butcher", "trapper" } do
			check(
				string.find(registry, `{id} = require(script:WaitForChild("{id}"))`, 1, true) ~= nil,
				"KillerRigs dispatches " .. id
			)
		end
	end)

	test("OT-130 Dust Creek doorway volumes stay clear with the hinged doors open", function()
		local dustRoot, dustManifest = buildMapWithManifest("dust_creek")
		local vec, frame = roblox.Vector3, roblox.CFrame
		local solids, support = {}, {}
		local function bounds(label, cf, size)
			local h = size / 2
			local ux, uy, uz = cf.XVector, cf.YVector, cf.ZVector
			local function extent(axis)
				return math.abs(ux[axis]) * h.X + math.abs(uy[axis]) * h.Y + math.abs(uz[axis]) * h.Z
			end
			local e = vec.new(extent("X"), extent("Y"), extent("Z"))
			return { label = label, lo = cf.Position - e, hi = cf.Position + e }
		end
		local lintels = {}
		local opened = 0
		for _, part in dustRoot:GetDescendants() do
			if not part:IsA("BasePart") then
				continue
			end
			local cf = part.CFrame
			if part.Name == "Lintel" then
				table.insert(lintels, part)
			end
			if part:HasTag("EX_Door") then
				-- Exercise the open-leaf pose used by Doors, not its closed threshold.
				local sign = if part:GetAttribute("HingeSide") == "right" then -1 else 1
				local hinge = frame.new(-sign * part.Size.X / 2, 0, 0)
				cf *= hinge * frame.Angles(0, sign * math.rad(100), 0) * hinge:Inverse()
				opened += 1
			end
			local shape = bounds(part:GetFullName(), cf, part.Size)
			if part.CanCollide then
				table.insert(solids, shape)
			end
			if not part:HasTag("EX_Door") and (part.CanCollide or part.CanQuery) and part.Transparency < 0.95 then
				table.insert(support, shape)
			end
		end
		eq(opened, 11, "all hinged leaves represented in their actual open pose")

		-- Include runtime-spawned container bodies and their protruding hardware.
		-- Like the server raycast, prefer the highest surface below each search spot.
		local _, spots = lootSpots(dustRoot)
		local matched, problems = ContainerRules.match(dustManifest.containers, spots)
		eq(#problems, 0, table.concat(problems, "; "))
		for i, placement in dustManifest.containers do
			local spot = spots[assert(matched[i], `Dust Creek container {i} has no matched spot`)]
			local y = -math.huge
			for _, shape in support do
				if
					shape.hi.Y <= spot.y + 0.5
					and shape.hi.Y > y
					and spot.x > shape.lo.X
					and spot.x < shape.hi.X
					and spot.z > shape.lo.Z
					and spot.z < shape.hi.Z
				then
					y = shape.hi.Y
				end
			end
			check(y > -math.huge, placement.type .. " has a support")
			local cf = frame.new(spot.x, y, spot.z) * frame.Angles(0, math.rad(placement.yaw or 0), 0)
			for _, part in ContainerTypes.Types[placement.type].parts do
				table.insert(
					solids,
					bounds(
						placement.type .. " " .. part.name,
						cf * PropBuilder.localCFrame(part),
						vec.new(table.unpack(part.size))
					)
				)
			end
		end
		local function clearRoute(label, x, z, intoX, intoZ, head)
			local sideX, sideZ = -intoZ * 1.75, intoX * 1.75
			-- 3.5 × 6 continuous volume, two studs outside and four inside.
			-- The low depot platform and shallow mine ramp are walkable surfaces.
			local lo = vec.new(
				math.min(x - 2 * intoX, x + 4 * intoX) - math.abs(sideX),
				0.4,
				math.min(z - 2 * intoZ, z + 4 * intoZ) - math.abs(sideZ)
			)
			local hi = vec.new(
				math.max(x - 2 * intoX, x + 4 * intoX) + math.abs(sideX),
				head or 5.6,
				math.max(z - 2 * intoZ, z + 4 * intoZ) + math.abs(sideZ)
			)
			for _, part in solids do
				check(
					not (
							part.lo.X < hi.X
							and part.hi.X > lo.X
							and part.lo.Y < hi.Y
							and part.hi.Y > lo.Y
							and part.lo.Z < hi.Z
							and part.hi.Z > lo.Z
						),
					label .. " obstructed by " .. part.label
				)
			end
		end

		-- Use the authored lintel centers, with an explicit inward direction for
		-- each façade and interior gate; a new lintel must be covered as well.
		local entrances = {
			{ "Saloon", -68, 8, 0, 1, "front door" },
			{ "Saloon", -51, 23, -1, 0, "side door" },
			{ "Bank", 37, 34, 0, 1, "front door" },
			{ "Bank", 30, 60, 0, -1, "rear exit" },
			{ "Bank", 47, 48, 1, 0, "vault" },
			{ "Sheriff", -108, -71, 0, 1, "front door" },
			{ "Sheriff", -88.5, -55, -1, 0, "side door" },
			{ "Depot", 130, -38.5, 0, 1, "front door" },
			{ "Depot", 151.5, -24, -1, 0, "east opening" },
			{ "Freight Shed", 158, -27, 0, 1, "front door" },
			{ "Freight Shed", 153, -24, 1, 0, "depot connection" },
			{ "Mine Entrance", 125, 127, 0, 1, "mine mouth" },
			{ "Mine Entrance", 123, 152, 0, -1, "north return" },
			{ "Mine Entrance", 129, 141, 1, 0, "assay door" },
			{ "Church", -115, 37.5, 0, 1, "front door" },
			{ "Church", -102, 50, -1, 0, "east opening" },
			{ "Church", -111, 59, 0, 1, "vestry door" },
		}
		eq(#lintels, #entrances, "every framed opening is covered")
		for _, route in entrances do
			local venue, x, z, intoX, intoZ, label = table.unpack(route)
			local lintel
			for _, part in lintels do
				local pos = part.CFrame.Position
				if part.Parent.Name == venue and math.abs(pos.X - x) < 0.01 and math.abs(pos.Z - z) < 0.01 then
					lintel = part
					break
				end
			end
			assert(lintel, venue .. " " .. label .. " has a lintel")
			check(lintel.Size.X >= 3.5, venue .. " " .. label .. " meets width")
			clearRoute(venue .. " " .. label, lintel.CFrame.Position.X, lintel.CFrame.Position.Z, intoX, intoZ)
		end

		-- The pump canopy is an open-faced work bay, without a lintel. The shell
		-- has lower headroom; the apron gives access under the roof, stopping
		-- just short of the bench rather than projecting a corridor through it.
		clearRoute("Pump Hut service approach", -138.95, 93.2, 0, 1, 4.7)
		dustRoot:Destroy()
	end)

	test("OT-120 the Carnival Clown custom rig is detailed, bounded and animation-compatible", function()
		local Rig = loadModule(SHARED .. "KillerRigs/carnival_clown.luau", buildEnv)
		local k = loadModule(KILLERS_DIR .. "/carnival_clown.luau")
		local model = Rig.build(k, roblox.Vector3.new(0, 3, 0))
		eq(model.Name, k.name, "model name")
		eq(model:GetAttribute("Killer"), "carnival_clown", "killer attribute")
		check(model:HasTag("EX_Killer"), "killer tag")
		eq(model.PrimaryPart.Name, "HumanoidRootPart", "primary part")
		local humanoid = assert(model:FindFirstChildOfClass("Humanoid"), "humanoid")
		eq(humanoid.RigType, roblox.Enum.HumanoidRigType.R15, "R15 rig")
		eq(humanoid.HipHeight, 2, "hip height")
		check(not humanoid.RequiresNeck and humanoid.MaxHealth == math.huge, "humanoid contract")
		eq(humanoid.DisplayDistanceType, roblox.Enum.HumanoidDisplayDistanceType.None, "hidden name")
		check(model:FindFirstChild("Head") ~= nil, "named head")
		check(model:FindFirstChild("Weapon") ~= nil and model:FindFirstChild("WeaponHandle") ~= nil, "named mallet")
		local parts, visible, eyes, top, bottom = 0, 0, 0, -math.huge, math.huge
		local rootY = model.PrimaryPart.CFrame.Position.Y
		for _, child in model:GetDescendants() do
			if child:IsA("BasePart") then
				parts += 1
				check(not (child:IsA("MeshPart") or child:IsA("UnionOperation")), child.Name .. " is primitive")
				eq(child.CanCollide, child.Name == "HumanoidRootPart", child.Name .. " collision")
				if child.Name ~= "HumanoidRootPart" then
					visible += 1
					eq(child.Transparency, 0, child.Name .. " is visible")
					local y = child.CFrame.Position.Y - rootY
					top, bottom = math.max(top, y + child.Size.Y / 2), math.min(bottom, y - child.Size.Y / 2)
					local weld = child:FindFirstChildOfClass("WeldConstraint")
					check(weld ~= nil and weld.Part0 == model.PrimaryPart, child.Name .. " welded to the root")
				end
				if child.Name == "Eye" then
					eyes += 1
					eq(child.Material, roblox.Enum.Material.Neon, "eyes glow (Neon)")
					local c = child.Color
					check(c.R > 0.9 and c.G > 0.7 and c.B < 0.5, "eyes are yellow")
				end
			elseif
				child:IsA("Light")
				or child:IsA("Decal")
				or child:IsA("Texture")
				or child:IsA("SpecialMesh")
				or child:IsA("SurfaceAppearance")
			then
				error("rig has an unexpected " .. child.ClassName)
			end
		end
		check(parts <= 28 and visible >= 10, `bounded detailed rig: {parts} parts, {visible} visible`)
		eq(eyes, 2, "two glowing Eye parts")
		-- 6.8 studs from the shoe soles (HipHeight 2 + half the root under it) to the hat
		check(math.abs(bottom + 3) <= 0.05, `shoes rest on the ground ({bottom})`)
		check(math.abs((top - bottom) - k.look.height) <= 0.1, `height {top - bottom} matches look.height`)
		-- clown landmarks, and nothing that reads as the Masked Slasher (coat, mask)
		for _, name in { "Ruff", "Nose", "Grin", "ShoeL", "ShoeR", "PomPom1", "HairL", "Hat" } do
			check(model:FindFirstChild(name) ~= nil, "clown landmark " .. name)
		end
		for _, name in { "Mask", "Coat", "CoatTail" } do
			check(model:FindFirstChild(name) == nil, "no Slasher " .. name)
		end
		-- silhouette distinct from the generic block body: a ruff wider than the torso and
		-- shoes longer than they are wide
		check(model.Ruff.Size.X > model.Body.Size.X, "ruff wider than the torso")
		check(model.ShoeL.Size.Z > model.ShoeL.Size.X * 1.5, "oversized shoes")
		check(model.Weapon.Size.Magnitude > 2, "oversized mallet head")
		model:Destroy()
		local src = fs.readFile(SHARED .. "KillerRigs/carnival_clown.luau")
		check(string.sub(src, 1, 9) == "--!strict", "strict")
		for _, banned in { "rbxassetid", "http", "PointLight", "SpotLight", "Decal", "MeshPart" } do
			check(not string.find(src, banned, 1, true), "no " .. banned)
		end
		local registry = fs.readFile(SHARED .. "KillerRigs/init.luau")
		check(
			string.find(registry, 'carnival_clown = require(script:WaitForChild("carnival_clown"))', 1, true) ~= nil,
			"KillerRigs dispatches the Clown"
		)
		check(string.find(registry, "masked_slasher = require", 1, true) ~= nil, "the Slasher rig is still registered")
	end)

	test("OT-125 Forest Cabin custom rigs preserve crawler and orb contracts", function()
		local rigDir = SHARED .. "MobRigs/"
		local rigEnv = table.clone(buildEnv)
		rigEnv.script = {
			WaitForChild = function(_, name)
				return name
			end,
		}
		local recipes = {
			thornling = loadModule(rigDir .. "thornling.luau", buildEnv),
			glimmer = loadModule(rigDir .. "glimmer.luau", buildEnv),
		}
		rigEnv.require = function(name)
			return assert(recipes[name], "unexpected recipe " .. tostring(name))
		end
		local rigs = loadModule(rigDir .. "init.luau", rigEnv)
		local function runtime(custom)
			local env = table.clone(buildEnv)
			local sharedTree = {
				WaitForChild = function(_, name)
					return name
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
			env.typeof = function(value)
				return if value == sharedTree and custom then "Instance" else typeof(value)
			end
			env.require = function(name)
				if name == "Config" then
					return Config
				end
				eq(name, "MobRigs", "server's static registry dispatch")
				return rigs
			end
			return loadModule(GAME .. "/shared/src/server/MobRuntime.luau", env)
		end
		local stock, custom = runtime(false), runtime(true)
		local budget = luau.load(fs.readFile(GAME .. "/tools/mob_budget.luau"))("module")
		local customStats = {}
		for _, row in
			{
				{
					"thornling",
					"crawler",
					1.8,
					0.19,
					17,
					"Body",
					{ "Head", "Heartwood", "LeafFanWest", "RootRearFork" },
				},
				{ "glimmer", "orb", 1.2, 0.42, 11, "Core", { "CrownVeil", "CurlTip", "VeilFinEast" } },
			}
		do
			local id, shape, height, hipRatio, expected, body, landmarks = table.unpack(row)
			local data = loadModule(SHARED .. "Mobs/" .. id .. ".luau")
			eq(data.look.shape, shape, id .. " shape")
			eq(data.look.height, height, id .. " height")
			local base = stock.buildRig(data)
			local model = custom.buildRig(data)
			local measured, old = budget.rigStats(model), budget.rigStats(base)
			eq(measured.parts, expected, id .. " authored part count")
			check(
				measured.parts <= Config.Mobs.MaxPartsPerMob and measured.parts > old.parts,
				id .. " richer but bounded"
			)
			eq(measured.unions, 0, id .. " no union")
			-- OT-091: a mob with look.light gets exactly one PointLight; the rest none
			eq(measured.lights, if data.look.light then 1 else 0, id .. " lights")
			local root = assert(model.PrimaryPart, id .. " primary root")
			local human = assert(model:FindFirstChildOfClass("Humanoid"), id .. " humanoid")
			eq(root.Name, "HumanoidRootPart", "stable root name")
			eq(root.Size, base.PrimaryPart.Size, "same movement footprint")
			check(root.CanCollide and root.CanQuery and not root.Massless, "the root owns physics")
			check(math.abs(human.HipHeight - height * hipRatio) < 1e-6, id .. " existing grounding")
			check(not human.RequiresNeck and not human.BreakJointsOnDeath, "reusable after death")
			check(model:FindFirstChild(body) ~= nil, id .. " animation body")
			for _, name in landmarks do
				check(model:FindFirstChild(name) ~= nil, id .. " landmark " .. name)
			end
			local joints = {}
			for _, p in root:GetChildren() do
				if p:IsA("Motor6D") then
					eq(p.Part0, root, "motor follows root")
					check(joints[p.Part1] == nil, "one motor per cosmetic part")
					joints[p.Part1] = p
				end
			end
			for _, p in model:GetDescendants() do
				check(
					not p:IsA("MeshPart") and not p:IsA("SpecialMesh") and not p:IsA("Decal") and not p:IsA("Texture"),
					"no asset-bearing geometry"
				)
				if p:IsA("BasePart") and p ~= root then
					check(joints[p] ~= nil, p.Name .. " stays motor-attached")
					check(
						not p.CanCollide and not p.CanQuery and not p.CanTouch and p.Massless,
						"cosmetics do not drive physics"
					)
					if shape == "crawler" then
						local center, half = p.CFrame.Position, p.Size / 2
						local axisY = math.abs(p.CFrame.XVector.Y) * half.X
							+ math.abs(p.CFrame.YVector.Y) * half.Y
							+ math.abs(p.CFrame.ZVector.Y) * half.Z
						check(center.Y + axisY < height * 0.58, p.Name .. " stays in the crouched silhouette")
					else
						check(
							not string.find(string.lower(p.Name), "leg", 1, true)
								and not string.find(string.lower(p.Name), "paw", 1, true),
							"orb has no legs or paws"
						)
					end
				end
			end
			customStats[id] = { parts = measured.parts, lights = measured.lights, sounds = budget.soundsForMob(data) }
			model:Destroy()
			base:Destroy()
		end
		local dummy = loadModule(SHARED .. "Mobs/training_dummy.luau")
		eq(rigs.build(dummy), nil, "unregistered ids use the stock fallback")
		local fallback, expected = custom.buildRig(dummy), stock.buildRig(dummy)
		eq(budget.rigStats(fallback).parts, budget.rigStats(expected).parts, "unregistered runtime unchanged")
		fallback:Destroy()
		expected:Destroy()
		local manifest = loadModule(MAPS_DIR .. "/forest_cabin/src/map/Manifest.luau")
		local worst = assert(budget.worstCase("forest_cabin", manifest, customStats, Config), "Forest Cabin mob pool")
		eq(#budget.checkMap(worst), 0, "real custom rigs meet the existing mobile limits")
		eq(worst.totalParts, 136, "eight slots at the 17-part worst case")
		-- OT-091: the Glimmer glow; syncLights lights at most Config.Mobs.MaxLitMobs at once
		eq(worst.totalLights, math.min(8, Config.Mobs.MaxLitMobs), "mob lights at the alive cap")
	end)

	test("OT-121 the Killer Doll custom rig is a low, detailed, bounded crawler", function()
		local Rig = loadModule(SHARED .. "KillerRigs/killer_doll.luau", buildEnv)
		local k = loadModule(KILLERS_DIR .. "/killer_doll.luau")
		check(k.look.crawl == true, "the Doll is still a crawler in its data")
		local model = Rig.build(k, roblox.Vector3.new(0, 3, 0))
		eq(model.Name, k.name, "model name")
		eq(model:GetAttribute("Killer"), "killer_doll", "killer attribute")
		check(model:HasTag("EX_Killer"), "killer tag")
		eq(model.PrimaryPart.Name, "HumanoidRootPart", "primary part")
		local humanoid = assert(model:FindFirstChildOfClass("Humanoid"), "humanoid")
		eq(humanoid.RigType, roblox.Enum.HumanoidRigType.R15, "R15 rig")
		eq(humanoid.HipHeight, 0.5, "crawl hip height")
		check(not humanoid.RequiresNeck and humanoid.MaxHealth == math.huge, "humanoid contract")
		eq(humanoid.DisplayDistanceType, roblox.Enum.HumanoidDisplayDistanceType.None, "hidden name")
		check(model:FindFirstChild("Head") ~= nil and model:FindFirstChild("Weapon") ~= nil, "Head and Weapon")
		local parts, visible, eyes = 0, 0, 0
		local lo = roblox.Vector3.new(math.huge, math.huge, math.huge)
		local hi = -lo
		local rootPos = model.PrimaryPart.CFrame.Position
		for _, child in model:GetDescendants() do
			if child:IsA("BasePart") then
				parts += 1
				check(not (child:IsA("MeshPart") or child:IsA("UnionOperation")), child.Name .. " is primitive")
				eq(child.CanCollide, child.Name == "HumanoidRootPart", child.Name .. " collision")
				if child.Name ~= "HumanoidRootPart" then
					visible += 1
					local weld = child:FindFirstChildOfClass("WeldConstraint")
					check(weld ~= nil and weld.Part0 == model.PrimaryPart, child.Name .. " welded to the root")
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
					eq(child.Material, roblox.Enum.Material.Neon, "eyes glow (Neon)")
					check(child.Color.B > child.Color.R, "eyes are glassy blue")
				end
			elseif
				child:IsA("Light")
				or child:IsA("Decal")
				or child:IsA("Texture")
				or child:IsA("SpecialMesh")
				or child:IsA("SurfaceAppearance")
			then
				error("rig has an unexpected " .. child.ClassName)
			end
		end
		check(parts <= 28 and visible >= 10, `bounded detailed rig: {parts} parts, {visible} visible`)
		eq(eyes, 2, "two glowing Eye parts")
		-- a crawler: rests on the floor (1.5 under the root), 2.5 tall, longer than it is tall
		check(math.abs(lo.Y + 1.5) <= 0.05, `rests on the floor ({lo.Y})`)
		check(math.abs((hi.Y - lo.Y) - k.look.height) <= 0.1, `height {hi.Y - lo.Y} matches look.height`)
		check(hi.Z - lo.Z > hi.Y - lo.Y, "longest axis is horizontal")
		local head = model.Head
		check(head.CFrame.Position.Y - rootPos.Y - lo.Y < 2, "the head stays low")
		check(head.CFrame.Position.Z - rootPos.Z < 0, "the head leads (forward is -Z)")
		for _, name in { "Dress", "Skirt", "SkirtHem", "Bow", "Crack", "HandL", "LegR", "CurlL", "Hair" } do
			check(model:FindFirstChild(name) ~= nil, "doll landmark " .. name)
		end
		model:Destroy()
		local src = fs.readFile(SHARED .. "KillerRigs/killer_doll.luau")
		check(string.sub(src, 1, 9) == "--!strict", "strict")
		for _, banned in { "rbxassetid", "http", "PointLight", "SpotLight", "Decal", "MeshPart" } do
			check(not string.find(src, banned, 1, true), "no " .. banned)
		end
		local registry = fs.readFile(SHARED .. "KillerRigs/init.luau")
		check(
			string.find(registry, 'killer_doll = require(script:WaitForChild("killer_doll"))', 1, true) ~= nil,
			"KillerRigs dispatches the Doll"
		)
	end)

	test("OT-128 Slasher Town doorway corridors remain clear across the fourteen buildings", function()
		local town, manifest = buildMapWithManifest("slasher_town")
		local vec, frame = roblox.Vector3, roblox.CFrame
		local parts, leaves, headers = {}, {}, {}
		local function bounds(name, cf, size)
			local p, h = cf.Position, size / 2
			local x, y, z = cf.XVector, cf.YVector, cf.ZVector
			local function extent(axis)
				return math.abs(x[axis]) * h.X + math.abs(y[axis]) * h.Y + math.abs(z[axis]) * h.Z
			end
			local e = vec.new(extent("X"), extent("Y"), extent("Z"))
			return { name = name, lo = p - e, hi = p + e }
		end
		local solids = town.World:GetDescendants()
		-- OT-334: Forest Cabin's containers stand on floors under Regions/forest_cabin.
		local forest = town:FindFirstChild("Regions") and town.Regions:FindFirstChild("forest_cabin")
		if forest then
			for _, part in forest:GetDescendants() do
				table.insert(solids, part)
			end
		end
		for _, part in solids do
			if not part:IsA("BasePart") then
				continue
			end
			if part:HasTag("EX_Door") then
				leaves[part] = true
			elseif part.CanCollide then
				table.insert(parts, bounds(part:GetFullName(), part.CFrame, part.Size))
			end
			if part.Name == "Lintel" then
				table.insert(headers, part)
			end
		end

		-- Manifest containers are assembled on the server, not by the authored map builder.
		-- Include their solid closed models at the matched spots and exact authored yaws.
		local _, spots = lootSpots(town)
		local matched, problems = ContainerRules.match(manifest.containers, spots)
		eq(#problems, 0, table.concat(problems, "; "))
		local fixed = table.clone(parts)
		for index, placement in manifest.containers do
			if placement.yaw == nil then
				continue -- the unchanged outdoor truck crate is not near an entrance
			end
			local spot = spots[assert(matched[index], "matched search placement")]
			local support = -math.huge
			for _, b in fixed do
				if
					b.hi.Y <= spot.y + 0.5
					and b.hi.Y > support
					and spot.x > b.lo.X
					and spot.x < b.hi.X
					and spot.z > b.lo.Z
					and spot.z < b.hi.Z
				then
					support = b.hi.Y
				end
			end
			check(support > -math.huge, "search has a solid support")
			local cf = frame.new(spot.x, support, spot.z) * frame.Angles(0, math.rad(placement.yaw), 0)
			for _, piece in ContainerTypes.Types[placement.type].parts do
				table.insert(
					parts,
					bounds(
						`container {index} {placement.type} {piece.name}`,
						cf * PropBuilder.localCFrame(piece),
						vec.new(table.unpack(piece.size))
					)
				)
			end
		end

		local hits = {}
		local function clear(label, threshold, width, outside, inside)
			-- Building bases are cardinal, so this is a continuous test, stronger
			-- than isolated half-stud samples. From floor + epsilon to floor + 6.
			local corridor = bounds(
				label,
				threshold * frame.new(0, 3.005, (inside - outside) / 2),
				vec.new(width, 5.99, outside + inside)
			)
			for _, solid in parts do
				if
					solid.lo.X < corridor.hi.X - 0.008
					and solid.hi.X > corridor.lo.X + 0.008
					and solid.lo.Y < corridor.hi.Y - 0.008
					and solid.hi.Y > corridor.lo.Y + 0.008
					and solid.lo.Z < corridor.hi.Z - 0.008
					and solid.hi.Z > corridor.lo.Z + 0.008
				then
					table.insert(hits, label .. " intersects " .. solid.name)
				end
			end
		end

		local checked = {}
		for _, lintel in headers do
			local venue = lintel.Parent
			check(not checked[venue.Name], "one front lintel per venue")
			checked[venue.Name] = true
			local floor = assert(venue:FindFirstChild("Floor"), venue.Name .. " floor")
			local base = floor.CFrame * frame.new(0, floor.Size.Y / 2, 0)
			local pos = base:PointToObjectSpace(lintel.CFrame.Position)
			check(pos.Z < 0 and lintel.Size.X >= 6, venue.Name .. " six-stud front gap")
			local leaf = venue:FindFirstChild("Door")
			if leaf then
				check(leaves[leaf], "front leaf has the EX_Door tag")
				leaves[leaf] = nil
			end
			clear(venue.Name .. " front", base * frame.new(pos.X, 0, pos.Z), 3.5, 2, 4)
			if string.sub(venue.Name, 1, 6) == "House_" then
				local divider = assert(venue:FindFirstChild("Divider"), "existing rear divider")
				local detail = assert(venue:FindFirstChild("Interior Details"))
				local header = assert(detail:FindFirstChild("BedroomHeader"), "new bedroom opening")
				local cp = base:PointToObjectSpace(header.CFrame.Position)
				check(header.Size.Z >= 3.5 and divider.CanCollide, "framed bedroom entry")
				clear(
					venue.Name .. " bedroom",
					base * frame.new(cp.X, 0, cp.Z) * frame.Angles(0, math.pi / 2, 0),
					3.5,
					2,
					4
				)
			end
		end
		eq(
			#headers,
			16,
			"all eight houses and six venues, plus Forest Cabin's cabin and shed (OT-334), have a checked entrance"
		)
		eq(next(leaves), nil, "every tagged door leaf was matched to a checked threshold")

		local function venueBase(name)
			assert(checked[name], name .. " front also checked")
			local floor = assert(town.World:FindFirstChild(name, true):FindFirstChild("Floor"))
			return floor.CFrame * frame.new(0, floor.Size.Y / 2, 0)
		end
		local diner = venueBase("StarliteDiner")
		clear("diner cross-aisle", diner * frame.new(0, 0, 3), 3.5, 2, 4)
		clear("diner kitchen", diner * frame.new(13, 0, 7.5), 3.5, 2, 4)
		local sheriff = venueBase("SheriffOffice")
		clear("first cell", sheriff * frame.new(-9.2, 0, 3.1), 3.5, 2, 4)
		clear("second cell", sheriff * frame.new(-3.1, 0, 3.1), 3.5, 2, 4)
		clear("evidence room", sheriff * frame.new(7.25, 0, 3.2), 3.5, 2, 4)
		local church = venueBase("Church")
		clear("vestry", church * frame.new(9.45, 0, 8.1), 3.5, 2, 4)
		local maze = venueBase("Funhouse")
		clear("funhouse first wing", maze * frame.new(1.75, 0, -6), 3.5, 2, 4)
		clear("funhouse second wing", maze * frame.new(-2, 0, -0.5), 3.5, 2, 4)
		clear("funhouse third wing", maze * frame.new(3.3, 0, 5), 3.5, 2, 4)

		check(#hits == 0, table.concat(hits, "\n"))
		town:Destroy()
	end)

	test("OT-143 genre metadata covers the existing catalogs without retuning content", function()
		local Genres = loadModule(SHARED .. "GenreTags.luau")
		local SoundGenres = loadModule(SHARED .. "SoundGenres.luau")
		local function tagged(label, entry)
			check(entry.genre ~= nil or entry.genres ~= nil, label .. " has explicit metadata")
			check(Genres.valid(Genres.tags(entry)), label .. " has known genre tags")
		end
		for _, folder in { "Mobs", "Killers" } do
			for _, file in fs.readDir(SHARED .. folder) do
				if file:sub(-5) == ".luau" then
					tagged(folder .. "/" .. file, loadModule(SHARED .. folder .. "/" .. file))
				end
			end
		end
		for id, entry in ItemDb.ById do
			tagged(id, entry)
		end
		for kind, entry in ContainerTypes.Types do
			tagged(kind, entry)
		end
		for id in PropBuilder.Shapes do
			tagged(id, assert(PropBuilder.KindGenres[id], "shape metadata"))
		end
		for name, loot in LootTables do
			tagged(name, loot)
			for _, row in loot.entries do
				tagged(name .. "/" .. tostring(row.item), row)
			end
		end
		for name, preset in LightingPresets do
			tagged(name, preset)
			tagged(name .. " visual layer", VisualPresets[name])
			eq(preset.genre, VisualPresets[name].genre, name .. " lighting agrees with sky")
			eq(rawget(preset, "genre"), nil, name .. " metadata is not an engine property")
			eq(rawget(VisualPresets[name], "genre"), nil, name .. " metadata is not a visual section")
		end
		for name in Sounds do
			tagged(name, assert(SoundGenres[name], "sound metadata"))
		end
		for name in SoundGenres do
			check(Sounds[name] ~= nil, name .. " still exists in Sounds")
		end

		eq(ItemDb.ById.bandage.value, 10, "bandage price stays the same")
		eq(ItemDb.ById.moonwell_draught.exclusiveTo, "fantasy", "faction access remains unchanged")
		eq(LootTables.common_room.rolls, 1, "same roll count")
		eq(LootTables.common_room.entries[1].weight, 25, "same empty-roll weight")
		eq(LootTables.common_room.entries[2].max, 3, "same drop range")
		check(Genres.matches(LootTables.horror_room, { "horror" }), "horror tables are horror")
		check(
			not Genres.matches(LootTables.horror_room, { "western" }),
			"horror table excluded from western-only selection"
		)
		check(Genres.matches(SoundGenres.chase_calliope, { "cartoon" }), "calliope can suit cartoon content")
		check(not Genres.matches(SoundGenres.mob_coyote_yip, { "horror" }), "coyotes are western")
	end)

	test("OT-143 genre resolver handles fallback, union and stable seeded selection", function()
		local G = loadModule(SHARED .. "GenreTags.luau")
		eq(table.concat(G.Genres, ","), "horror,western,postapoc,cartoon,fantasy", "only the five map genres")
		check(G.matches({}, { "fantasy" }), "untagged entries mean all")
		check(G.matches({ genre = "all" }, { "western" }), "explicit wildcard also means all")
		check(G.matches({ genres = { "horror", "western" } }, { "cartoon", "western" }), "selection is a union")
		check(not G.matches({ genre = "fantasy" }, { "horror", "western" }), "unrelated genre excluded")
		check(not G.matches({}, {}), "empty request is not a wildcard")
		check(not G.matches({}, { "space" }), "unknown request does not leak universal entries")
		check(not G.valid({ "all", "horror" }), "wildcard must stand alone")
		check(not G.valid({ "fantasy", "fantasy" }), "duplicate tags rejected")
		check(not G.valid({ [1] = "fantasy", [3] = "western" }), "sparse tags rejected")
		local keyedJunk: { [any]: any } = { "horror" }
		keyedJunk.horror = true
		check(not G.valid(keyedJunk), "keyed junk rejected")

		local a, b, c = { genre = "western" }, { genre = "horror" }, { id = "untagged" }
		local first = { z = c, a = a, m = b }
		local second = { m = b, a = a, z = c }
		local r1, r2 = seeded(20261207), seeded(20261207)
		for _ = 1, 12 do
			local left, leftKey = G.pick(first, { "western" }, r1)
			local right, rightKey = G.pick(second, { "western" }, r2)
			eq(left, right, "same output under seeded sampling")
			eq(leftKey, rightKey, "same canonical key")
			check(left == a or left == c, "only compatible entries")
		end
		eq(
			G.pick({ a, b }, { "horror" }, function()
				return 0
			end),
			b,
			"works with array catalogs"
		)
		eq(
			G.pick({ a, b }, { "cartoon" }, function()
				error("no candidates, no RNG use")
			end),
			nil,
			"no candidate"
		)
	end)

	test(
		"OT-126 the Dust Coyote and the Prospector Husk detailed mob rigs are bounded, animatable and distinct",
		function()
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
			local models = {}
			for id, spec in { dust_coyote = { "quadruped", 0.19 }, prospector_husk = { "biped", 0.35 } } do
				local data = loadModule(SHARED .. "Mobs/" .. id .. ".luau")
				eq(data.look.shape, spec[1], `{id} stays a {spec[1]}`)
				local model = custom.buildRig(data)
				local base = stock.buildRig(data)
				models[id] = model
				local root = model.PrimaryPart
				eq(root and root.Name, "HumanoidRootPart", id .. " root")
				local humanoid = assert(model:FindFirstChildOfClass("Humanoid"), id .. " humanoid")
				check(math.abs(humanoid.HipHeight - data.look.height * spec[2]) < 1e-6, id .. " HipHeight formula")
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
						check(
							not (child:IsA("MeshPart") or child:IsA("UnionOperation")),
							`{id} {child.Name} is primitive`
						)
						eq(child.CanCollide, child.Name == "HumanoidRootPart", `{id} {child.Name} collision`)
						if child ~= root then
							check(motors[child] == true, `{id} {child.Name} has a Motor6D from the root`)
							eq(child.Parent, model, `{id} {child.Name} is a direct child (the windup tell finds eyes)`)
							check(child.Material ~= roblox.Enum.Material.Neon, `{id} {child.Name}: no Neon at rest`)
							local y, half = child.CFrame.Position.Y - rootY, child.Size.Y / 2
							lo, hi = math.min(lo, y - half), math.max(hi, y + half)
						end
					elseif
						-- OT-091: the one shadowless MobLight on the lantern is the only light allowed
						(
							child:IsA("Light")
							and not (data.look.light and child:IsA("PointLight") and child.Name == "MobLight")
						)
						or child:IsA("Decal")
						or child:IsA("Texture")
						or child:IsA("SpecialMesh")
						or child:IsA("SurfaceAppearance")
					then
						error(`{id} rig has an unexpected {child.ClassName}`)
					end
				end
				check(parts <= Config.Mobs.MaxPartsPerMob, `{id}: {parts} parts within the mob cap`)
				check(visibleParts(model) > visibleParts(base), `{id}: more authored detail than the stock rig`)
				local ground = -(root.Size.Y / 2 + humanoid.HipHeight)
				check(math.abs(lo - ground) <= 0.05, `{id} stands on the ground ({lo} vs {ground})`)
				check(math.abs((hi - lo) - data.look.height) <= 0.15, `{id} height {hi - lo} matches look.height`)
				local src = fs.readFile(SHARED .. "MobRigs/" .. id .. ".luau")
				check(string.sub(src, 1, 9) == "--!strict", id .. " rig is strict")
				for _, banned in { "rbxassetid", "http", "Light", "Decal", "MeshPart", "Union", "Neon" } do
					check(not string.find(src, banned, 1, true), `{id} rig source has no {banned}`)
				end
				base:Destroy()
			end
			-- The coyote: four legs, a tail, a muzzle and ears; the husk: a pickaxe, a lantern, a hat.
			local coyote, husk = models.dust_coyote, models.prospector_husk
			for _, name in { "LegFL", "LegFR", "LegBL", "LegBR", "tail", "TailTip", "Muzzle", "EarL", "EarR" } do
				check(coyote:FindFirstChild(name) ~= nil, "Coyote landmark " .. name)
			end
			for _, name in { "pickaxe", "PickaxeHead", "lantern", "HatBrim", "Beard", "LegL", "LegR" } do
				check(husk:FindFirstChild(name) ~= nil, "Husk landmark " .. name)
				check(coyote:FindFirstChild(name) == nil, "the Coyote has no " .. name)
			end
			coyote:Destroy()
			husk:Destroy()
			local runtimeSrc = fs.readFile(GAME .. "/shared/src/server/MobRuntime.luau")
			check(string.find(runtimeSrc, 'require(Shared:WaitForChild("MobRigs"))', 1, true) ~= nil, "buildRig hook")
			local registry = fs.readFile(SHARED .. "MobRigs/init.luau")
			for _, id in { "dust_coyote", "prospector_husk" } do
				check(string.find(registry, `	{id} = true,`, 1, true) ~= nil, "MobRigs lists " .. id)
			end
		end
	)

	test("OT-133 the cartoon torn island has bounded landmarks and attached zones", function()
		local shared = {
			HubLayout = loadModule(SHARED .. "HubLayout.luau"),
			HubTerrainShape = loadModule(SHARED .. "HubTerrainShape.luau"),
		}
		local function token(children)
			return {
				WaitForChild = function(_, key)
					return assert(children[key], key)
				end,
			}
		end
		local env = table.clone(buildEnv)
		env.game = {
			GetService = function()
				return token({ Shared = token(shared) })
			end,
		}
		env.require = function(module)
			return module
		end
		local builder = loadModule(GAME .. "/places/hub/src/server/HubTornIslands.luau", env)
		local spec = loadModule(SHARED .. "HubTornSpecs/cartoon.luau")
		local root = roblox.Instance.new("Folder")
		local islands = roblox.Instance.new("Folder")
		islands.Name, islands.Parent = "Islands", root
		local cartoon = roblox.Instance.new("Model")
		cartoon.Name, cartoon.Parent = "cartoon", islands
		local x0, z0 = shared.HubLayout.ByFaction.cartoon.x, shared.HubLayout.ByFaction.cartoon.z
		local offset = roblox.Vector3.new(12, -1, -17)
		cartoon:SetAttribute("EvolvedOffset", offset)
		local result = builder.build(root, { cartoon = spec })
		eq(#result, 1, "only the registered cartoon island")
		eq(builder.build(root, { cartoon = spec })[1], result[1], "rebuilding is idempotent")
		eq(result[1].Parent, cartoon, "inherits the faction model's evolution translation")
		local themed = assert(result[1]:FindFirstChild("cartoon"))
		local wanted = { Mushroom = 2, Flower = 3, RainbowBlock = 4, CastleChunk = 1 }
		local have, parts, neon, transparent, orbit = {}, 0, 0, 0, 0
		for _, a in spec do
			local radius = math.sqrt(a.at[1] ^ 2 + a.at[3] ^ 2)
			if a.zone == "Rim" then
				check(radius >= 44 and radius <= 50, a.name .. " sits on the rim band")
			elseif a.zone == "Underside" then
				check(a.at[2] <= -2 and a.at[2] >= -28, a.name .. " hangs below the rim")
			else
				eq(a.zone, "Debris", "known third zone")
				check(radius >= 55 and radius <= 75, a.name .. " sits in the outer shell")
			end
			local assembly = assert(themed[a.zone]:FindFirstChild(a.name), a.name .. " assembled")
			for stem in wanted do
				if a.name:sub(1, #stem) == stem then
					have[stem] = (have[stem] or 0) + 1
				end
			end
			local phase
			for _, p in assembly:GetChildren() do
				check(p.ClassName == "Part" or p.ClassName == "WedgePart", p.Name .. " is a primitive")
				check(p.Anchored and not (p.CanCollide or p.CanTouch or p.CanQuery), p.Name .. " is decoration only")
				check(not p.CastShadow, p.Name .. " adds no shadow work")
				eq(#p:GetChildren(), 0, p.Name .. " has no assets, lights, or emitters")
				parts += 1
				neon += if p.Material == roblox.Enum.Material.Neon then 1 else 0
				transparent += if p.Transparency > 0 then 1 else 0
				eq(p:HasTag("EX_Orbit"), a.zone == "Debris", p.Name .. " orbit is debris only")
				if a.zone == "Debris" then
					local base = p:GetAttribute("EX_TornBase")
					local dx, dz = base.Position.X - x0, base.Position.Z - z0
					local r = math.sqrt(dx ^ 2 + dz ^ 2)
					check(r >= 55 and r <= 75, p.Name .. " also stays in the shell")
					check(
						(p.CFrame.Position - (base.Position + offset)).Magnitude < 0.01,
						"evolved orbit has correct base"
					)
					local nextPhase = p:GetAttribute("EX_TornPhase")
					check(type(nextPhase) == "number", "numeric phase")
					if phase then
						eq(nextPhase, phase, "all arc tiles bob together")
					end
					phase = nextPhase
					orbit += 1
				end
			end
		end
		for kind, target in wanted do
			check((have[kind] or 0) >= target, kind .. " landmark count")
		end
		check(
			#themed.Debris:GetChildren() >= 6 and #themed.Debris:GetChildren() <= 10,
			"six to ten drifting assemblies"
		)
		check(parts <= 90 and neon <= 6 and transparent <= 2 and orbit > 0, "render budget")
		root:Destroy()
	end)

	test("OT-132 post-apocalyptic rim keeps the rusted car half off the fractured road", function()
		local shared = {
			HubLayout = loadModule(SHARED .. "HubLayout.luau"),
			HubTerrainShape = loadModule(SHARED .. "HubTerrainShape.luau"),
		}
		local function token(children)
			return {
				WaitForChild = function(_, key)
					return assert(children[key], key)
				end,
			}
		end
		local env = table.clone(buildEnv)
		env.game = {
			GetService = function()
				return token({ Shared = token(shared) })
			end,
		}
		env.require = function(module)
			return module
		end
		local builder = loadModule(GAME .. "/places/hub/src/server/HubTornIslands.luau", env)
		local spec = loadModule(SHARED .. "HubTornSpecs/postapoc.luau")
		local root = roblox.Instance.new("Folder")
		local islands = roblox.Instance.new("Folder")
		islands.Name, islands.Parent = "Islands", root
		local island = roblox.Instance.new("Model")
		island.Name, island.Parent = "postapoc", islands
		local built = builder.build(root, { postapoc = spec })
		eq(#built, 1, "only the requested island")
		local themed = assert(built[1]:FindFirstChild("postapoc"))
		local layout = shared.HubLayout.ByFaction.postapoc
		local rim = themed.Rim
		local rad = function(pos)
			return ((pos.X - layout.x) ^ 2 + (pos.Z - layout.z) ^ 2) ^ 0.5
		end
		local road, car = rim.Asphalt, rim.RustedCar
		local center = rad(car.RustedBody.CFrame.Position)
		check(center >= 47 and center <= 53, "the car straddles the nominal cliff")
		check(road:FindFirstChild("FadedCenterlineEdge") ~= nil, "paint leads into the broken road edge")
		check(
			rim.ChainLink:FindFirstChild("Panel") ~= nil and rim.RoadSign:FindFirstChild("BentTop") ~= nil,
			"wire fence and bent sign"
		)
		check(rim:FindFirstChild("TyreA") ~= nil and rim:FindFirstChild("TyreB") ~= nil, "two loose tyres")
		for _, side in { "L", "R" } do
			local rear, front = car["WheelRear" .. side], car["WheelFront" .. side]
			local back, nose = rear.CFrame.Position, front.CFrame.Position
			local backOnRoad = road.InnerAsphalt.CFrame:PointToObjectSpace(back)
			check(
				math.abs(backOnRoad.X) < road.InnerAsphalt.Size.X / 2
					and math.abs(backOnRoad.Z) < road.InnerAsphalt.Size.Z / 2,
				"rear tyre rests above the asphalt slab"
			)
			check(
				math.abs(backOnRoad.Y - rear.Size.Y / 2 - road.InnerAsphalt.Size.Y / 2) < 0.05,
				"rear tyre meets road height"
			)
			check(shared.HubTerrainShape.inside(layout, back.X, back.Z), "rear tyre above land")
			check(not shared.HubTerrainShape.inside(layout, nose.X, nose.Z), "front tyre over open air")
			check(nose.Y < back.Y, "body pitches toward the broken edge")
		end
		local parts, lit, seeThrough, orbit, pipes = 0, 0, 0, 0, 0
		for _, assembly in spec do
			local r = (assembly.at[1] ^ 2 + assembly.at[3] ^ 2) ^ 0.5
			if assembly.zone == "Rim" then
				local outer = if assembly.name == "RustedCar" then 53 else 50
				check(r >= 44 and r <= outer, assembly.name .. " has a rim anchor")
			elseif assembly.zone == "Underside" then
				check(assembly.at[2] >= -28 and assembly.at[2] <= -2, assembly.name .. " hangs below the shelf")
			else
				eq(assembly.zone, "Debris", "known zone")
				check(r >= 55 and r <= 75, assembly.name .. " stays in the shell")
			end
			for _, part in themed[assembly.zone][assembly.name]:GetChildren() do
				check(part.ClassName == "Part" or part.ClassName == "WedgePart", "only primitives")
				check(
					part.Anchored and not (part.CanCollide or part.CanQuery or part.CanTouch),
					part.Name .. " is decoration only"
				)
				eq(#part:GetChildren(), 0, "no lights, emitters or assets")
				parts += 1
				lit += if part.Material == roblox.Enum.Material.Neon then 1 else 0
				seeThrough += if part.Transparency > 0 then 1 else 0
				pipes += if part.Name == "WastePipe" then 1 else 0
				eq(part:HasTag("EX_Orbit"), assembly.zone == "Debris", "only debris drifts")
				orbit += if part:HasTag("EX_Orbit") then 1 else 0
			end
		end
		check(parts <= 90 and lit <= 6 and seeThrough <= 2, "post-apocalyptic rim budget")
		check(6 <= orbit and orbit <= 10 and pipes == 3, "three attached pipes and seven separate drifting fragments")
		root:Destroy()
	end)

	test("OT-131 horror rim builds a grounded cemetery edge with one low-rate fog spill", function()
		local shared = {
			HubLayout = loadModule(SHARED .. "HubLayout.luau"),
			HubTerrainShape = loadModule(SHARED .. "HubTerrainShape.luau"),
		}
		local function token(children)
			return {
				WaitForChild = function(_, key)
					return assert(children[key], key)
				end,
			}
		end
		local env = table.clone(buildEnv)
		env.game = {
			GetService = function()
				return token({ Shared = token(shared) })
			end,
		}
		env.require = function(module)
			return module
		end
		local builder = loadModule(GAME .. "/places/hub/src/server/HubTornIslands.luau", env)
		local spec = loadModule(SHARED .. "HubTornSpecs/horror.luau")
		local root = roblox.Instance.new("Folder")
		local islands = roblox.Instance.new("Folder")
		islands.Name, islands.Parent = "Islands", root
		local island = roblox.Instance.new("Model")
		island.Name, island.Parent = "horror", islands
		local built = builder.build(root, { horror = spec })
		eq(#built, 1, "one decorated island")
		eq(builder.build(root, { horror = spec })[1], built[1], "rebuilding does not duplicate any fog or props")
		local themed = assert(built[1]:FindFirstChild("horror"))
		local layout = shared.HubLayout.ByFaction.horror
		local shape = shared.HubTerrainShape
		local function radius(dx, dz)
			return (dx * dx + dz * dz) ^ 0.5
		end
		local counts = { parts = 0, neon = 0, translucent = 0, fog = 0, trees = 0, graves = 0, pipes = 0 }
		for _, a in spec do
			local named = themed[a.zone][a.name]
			local ax, ay, az = a.at[1], a.at[2], a.at[3]
			local r = radius(ax, az)
			if a.zone == "Rim" then
				check(
					r >= 44 and r <= 50 and shape.inside(layout, layout.x + ax, layout.z + az),
					a.name .. " sits on the rim"
				)
			elseif a.zone == "Underside" then
				check(ay >= -28 and ay <= -2, a.name .. " is below the lip")
			else
				eq(a.zone, "Debris", "known zone")
				check(r >= 55 and r <= 75, a.name .. " anchor stays in the debris shell")
			end
			if a.name:match("^DeadTree") then
				counts.trees += 1
				check(
					named:FindFirstChild("Trunk")
						and named:FindFirstChild("LeftBough")
						and named:FindFirstChild("RightFork"),
					"tree silhouette"
				)
			elseif a.zone == "Rim" and a.name:match("^Gravestone") then
				counts.graves += 1
				local upright = named.SlantedStone.CFrame.UpVector
				local tilt = math.deg(math.acos(math.clamp(upright.Y, -1, 1)))
				check(tilt >= 5 and tilt <= 20, "actual built stone tilts 5 to 20 degrees")
			end
			for _, p in named:GetChildren() do
				local pos = p.CFrame.Position
				check(p.ClassName == "Part" or p.ClassName == "WedgePart", "only primitives")
				check(
					p.Anchored and not (p.CanCollide or p.CanTouch or p.CanQuery or p.CastShadow),
					p.Name .. " is decoration only"
				)
				eq(p:HasTag("EX_Orbit"), a.zone == "Debris", "only debris drifts")
				if a.zone == "Debris" then
					local pieceRadius = radius(pos.X - layout.x, pos.Z - layout.z)
					check(
						pieceRadius >= 55 and pieceRadius <= 75 and not shape.inside(layout, pos.X, pos.Z),
						"drift is outside terrain"
					)
					check(
						typeof(p:GetAttribute("EX_TornBase")) == "CFrame"
							and type(p:GetAttribute("EX_TornPhase")) == "number",
						"drift has a rest pose and phase"
					)
				elseif a.zone == "Underside" then
					check(pos.Y - layout.y >= -28 and pos.Y - layout.y <= -2, p.Name .. " is in the underside zone")
				end
				counts.parts += 1
				counts.neon += if p.Material == roblox.Enum.Material.Neon then 1 else 0
				counts.translucent += if p.Transparency > 0 then 1 else 0
				counts.pipes += if p.Name == "IronPipe" then 1 else 0
				for _, fx in p:GetChildren() do
					check(
						fx:IsA("ParticleEmitter") and fx.Name == "FogSpill" and a.name == "FogSpill",
						"no lights, assets or extra FX"
					)
					check(
						fx.Rate > 0 and fx.Rate <= 8 and fx.EmissionDirection == roblox.Enum.NormalId.Bottom,
						"fog is sparse and spills downward"
					)
					check(not shape.inside(layout, pos.X, pos.Z), "fog falls into open air, not through solid ground")
					counts.fog += 1
				end
			end
		end
		local rim = themed.Rim
		check(
			rim:FindFirstChild("PicketFenceStanding") and rim:FindFirstChild("PicketFenceBroken"),
			"intact and broken fence runs"
		)
		eq(
			rim.StreetLamp.LampHead.Material,
			roblox.Enum.Material.Neon,
			"one visible street-lamp head with no physical light"
		)
		check(counts.trees >= 2 and counts.trees <= 3 and counts.graves >= 3 and counts.graves <= 5, "landmark counts")
		check(counts.pipes >= 2 and counts.pipes <= 3, "old pipes under the rim")
		check(#themed.Debris:GetChildren() >= 6 and #themed.Debris:GetChildren() <= 10, "six to ten drifting groups")
		check(
			counts.parts <= 90 and counts.neon <= 6 and counts.translucent <= 2 and counts.fog == 1,
			"horror render budget"
		)
		root:Destroy()
	end)

	test("OT-146 western rim builds a budgeted mesa with a supported handcar and leaning water tower", function()
		local shared = {
			HubLayout = loadModule(SHARED .. "HubLayout.luau"),
			HubTerrainShape = loadModule(SHARED .. "HubTerrainShape.luau"),
		}
		local function token(children)
			return {
				WaitForChild = function(_, key)
					return assert(children[key], key)
				end,
			}
		end
		local env = table.clone(buildEnv)
		env.game = {
			GetService = function()
				return token({ Shared = token(shared) })
			end,
		}
		env.require = function(module)
			return module
		end
		local builder = loadModule(GAME .. "/places/hub/src/server/HubTornIslands.luau", env)
		local spec = loadModule(SHARED .. "HubTornSpecs/western.luau")
		local root = roblox.Instance.new("Folder")
		local islands = roblox.Instance.new("Folder")
		islands.Name, islands.Parent = "Islands", root
		local island = roblox.Instance.new("Model")
		island.Name, island.Parent = "western", islands
		local built = builder.build(root, { western = spec })
		eq(#built, 1, "one decorated western island")
		eq(builder.build(root, { western = spec })[1], built[1], "no duplicate geometry on rebuild")
		local themed = assert(built[1]:FindFirstChild("western"))
		local layout = shared.HubLayout.ByFaction.western
		local shape = shared.HubTerrainShape
		local function radius(dx, dz)
			return (dx * dx + dz * dz) ^ 0.5
		end
		local totals = { parts = 0, neon = 0, translucent = 0, timber = 0, rope = 0, rail = 0 }
		for _, assembly in spec do
			local r = radius(assembly.at[1], assembly.at[3])
			local group = themed[assembly.zone][assembly.name]
			if assembly.zone == "Rim" then
				check(r >= 44 and r <= 50, assembly.name .. " is on the rim")
				check(
					shape.inside(layout, layout.x + assembly.at[1], layout.z + assembly.at[3]),
					"rim anchor has terrain"
				)
			elseif assembly.zone == "Underside" then
				check(assembly.at[2] >= -28 and assembly.at[2] <= -2, assembly.name .. " is below the rim")
			else
				eq(assembly.zone, "Debris", "known zone")
				check(r >= 55 and r <= 75, "debris anchor stays in the shell")
			end
			for _, part in group:GetChildren() do
				check(part.ClassName == "Part" or part.ClassName == "WedgePart", "primitives only")
				check(
					part.Anchored and not (part.CanCollide or part.CanTouch or part.CanQuery or part.CastShadow),
					"only decoration"
				)
				eq(#part:GetChildren(), 0, "no attached assets, lights, or emitters")
				eq(part:HasTag("EX_Orbit"), assembly.zone == "Debris", "only debris drifts")
				local pos = part.CFrame.Position
				if assembly.zone == "Debris" then
					local fragmentRadius = radius(pos.X - layout.x, pos.Z - layout.z)
					check(
						fragmentRadius >= 55 and fragmentRadius <= 75 and not shape.inside(layout, pos.X, pos.Z),
						"debris is outside terrain"
					)
					check(typeof(part:GetAttribute("EX_TornBase")) == "CFrame", "orbit uses authored rest pose")
				elseif assembly.zone == "Underside" then
					check(pos.Y - layout.y >= -28 and pos.Y - layout.y <= -2, "hanging layers stay below the surface")
					totals.timber += if part.Name == "TwistedTimber" then 1 else 0
					totals.rope += if part.Name == "RopeDrop" then 1 else 0
					totals.rail += if part.Name == "BentRailTail" then 1 else 0
				end
				totals.parts += 1
				totals.neon += if part.Material == roblox.Enum.Material.Neon then 1 else 0
				totals.translucent += if part.Transparency > 0 then 1 else 0
			end
		end
		check(totals.parts <= 90 and totals.neon == 0 and totals.translucent == 0, "western render budget")
		check(totals.timber > 0 and totals.rope > 0 and totals.rail > 0, "torn material hangs below the mesa")
		eq(#themed.Debris:GetChildren(), 6, "six drifting fragments")
		local rim = themed.Rim
		check(
			rim.SaguaroTall:FindFirstChild("HighTip") and rim.SaguaroSmall:FindFirstChild("LowTip"),
			"two branched cacti"
		)
		check(
			rim.FalseFront:FindFirstChild("SteppedCrown") and rim.WagonWheel:FindFirstChild("IronRim7"),
			"false-front and open wheel"
		)
		local tank = rim.LeaningWaterTower.WaterCistern
		local towerTilt = math.deg(math.acos(math.clamp(tank.CFrame.UpVector.Y, -1, 1)))
		check(towerTilt >= 9 and towerTilt <= 15, "cistern leans instead of sitting upright")
		local track = rim.RailAndHandcar
		for side = 1, 2 do
			local rail = track["RailHead" .. side]
			for axle = 1, 2 do
				local wheel = track["HandcarWheel" .. side .. axle]
				local contact = rail.CFrame:PointToObjectSpace(wheel.CFrame.Position)
				check(
					math.abs(contact.X) < rail.Size.X / 2 and math.abs(contact.Z) < rail.Size.Z / 2,
					"wheel aligns with the rail"
				)
				check(math.abs(contact.Y - rail.Size.Y / 2 - wheel.Size.Y / 2) < 0.025, "wheel rests on the rail head")
			end
		end
		root:Destroy()
	end)

	test("OT-149 fantasy rim keeps the ruined keep, mossy arch, and rune glow within budget", function()
		local shared = {
			HubLayout = loadModule(SHARED .. "HubLayout.luau"),
			HubTerrainShape = loadModule(SHARED .. "HubTerrainShape.luau"),
		}
		local function token(children)
			return {
				WaitForChild = function(_, key)
					return assert(children[key], key)
				end,
			}
		end
		local env = table.clone(buildEnv)
		env.game = {
			GetService = function()
				return token({ Shared = token(shared) })
			end,
		}
		env.require = function(module)
			return module
		end
		local builder = loadModule(GAME .. "/places/hub/src/server/HubTornIslands.luau", env)
		local spec = loadModule(SHARED .. "HubTornSpecs/fantasy.luau")
		local root = roblox.Instance.new("Folder")
		local islands = roblox.Instance.new("Folder")
		islands.Name, islands.Parent = "Islands", root
		local island = roblox.Instance.new("Model")
		island.Name, island.Parent = "fantasy", islands
		local built = builder.build(root, { fantasy = spec })
		eq(#built, 1, "one decorated fantasy island")
		eq(builder.build(root, { fantasy = spec })[1], built[1], "rebuild does not stack a second keep")
		local themed = assert(built[1]:FindFirstChild("fantasy"))
		local layout = shared.HubLayout.ByFaction.fantasy
		local shape = shared.HubTerrainShape
		local function radius(dx, dz)
			return (dx * dx + dz * dz) ^ 0.5
		end
		local totals = { parts = 0, neon = 0, translucent = 0, roots = 0, banners = 0 }
		for _, a in spec do
			local ax, ay, az = a.at[1], a.at[2], a.at[3]
			local r = radius(ax, az)
			if a.zone == "Rim" then
				check(
					r >= 44 and r <= 50 and shape.inside(layout, layout.x + ax, layout.z + az),
					"rim anchors sit on terrain"
				)
			elseif a.zone == "Underside" then
				check(ay >= -28 and ay <= -2, "underside is below the island")
			else
				eq(a.zone, "Debris", "known zone")
				check(r >= 55 and r <= 75, "debris anchor stays in the shell")
			end
			for _, part in themed[a.zone][a.name]:GetChildren() do
				check(part.ClassName == "Part" or part.ClassName == "WedgePart", "only primitives")
				check(
					part.Anchored and not (part.CanCollide or part.CanQuery or part.CanTouch or part.CastShadow),
					"decoration only"
				)
				eq(#part:GetChildren(), 0, "no additional lights, emitters, or assets")
				eq(part:HasTag("EX_Orbit"), a.zone == "Debris", "only debris drifts")
				local pos = part.CFrame.Position
				if a.zone == "Debris" then
					local pieceRadius = radius(pos.X - layout.x, pos.Z - layout.z)
					check(
						pieceRadius >= 55 and pieceRadius <= 75 and not shape.inside(layout, pos.X, pos.Z),
						"drift stays clear of terrain"
					)
					check(typeof(part:GetAttribute("EX_TornBase")) == "CFrame", "drift has a rest pose")
				elseif a.zone == "Underside" then
					check(pos.Y - layout.y >= -28 and pos.Y - layout.y <= -2, "strata do not pierce the top")
					totals.roots += if part.Name == "HangingRoot" then 1 else 0
					totals.banners += if part.Name == "TrailingBanner" then 1 else 0
				end
				totals.parts += 1
				totals.translucent += if part.Transparency > 0 then 1 else 0
				if part.Material == roblox.Enum.Material.Neon then
					check(
						a.zone == "Rim" and a.name:match("^RuneStone") and part.Name:match("^Rune"),
						"only carved strokes glow"
					)
					totals.neon += 1
				end
			end
		end
		check(totals.parts <= 90 and totals.neon == 4 and totals.translucent == 0, "fantasy render budget")
		check(totals.roots >= 2 and totals.banners == 1, "roots and attached trailing banner")
		local rim = themed.Rim
		check(
			rim.BrokenTower:FindFirstChild("LastMerlon") and rim.CurtainWall:FindFirstChild("BrokenCourseEnd"),
			"fractured keep"
		)
		check(rim.TwistedOak:FindFirstChild("HookTrunk"), "twisted tree")
		check(
			rim.RuneStoneLow:FindFirstChild("RuneSpine") and rim.RuneStoneHigh:FindFirstChild("RuneBranch"),
			"two carved stones"
		)
		local gate = rim.MossyArch
		local center = gate.ArchBed.CFrame.Position
		local opening = center + roblox.Vector3.new(0, 2.25, 0)
		for _, part in gate:GetChildren() do
			local q = part.CFrame:PointToObjectSpace(opening)
			check(
				math.abs(q.X) > part.Size.X / 2 or math.abs(q.Y) > part.Size.Y / 2 or math.abs(q.Z) > part.Size.Z / 2,
				"void through the middle of the arch remains open"
			)
		end
		for i = 0, 6 do
			check(gate:FindFirstChild("ArchStone" .. i), "arch has all seven stone sections")
		end
		check(gate:FindFirstChild("MossOnCrown"), "arch moss")
		eq(#themed.Debris:GetChildren(), 6, "six drifting assemblies")
		check(
			themed.Debris.BrokenStair:FindFirstChild("StairTreadHigher")
				and themed.Debris.BannerOnPole:FindFirstChild("BrokenPole"),
			"stair and standard wreckage"
		)
		root:Destroy()
	end)
end
