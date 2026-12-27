-- Tests: OT-161, the cartoon mobs in data (the Jelly Heckler and the Clockwork Chick; roster
-- brief docs/rosters/cartoon.md). Loaded by games/extract/tests/run.luau. Do not run this file
-- directly.
return function(_ExtractTestCtx)
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local MAPS_DIR = _ExtractTestCtx.MAPS_DIR
	local SHARED = _ExtractTestCtx.SHARED
	local Sounds = _ExtractTestCtx.Sounds
	local Weapons = _ExtractTestCtx.Weapons
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	print("ot-161 cartoon mobs")

	local IDS = { "jelly_heckler", "clockwork_chick" }
	local MobSchema = loadModule(SHARED .. "MobSchema.luau")

	local function inBand(v: number, lo: number, hi: number, label: string)
		check(type(v) == "number" and v >= lo and v <= hi, `{label}: {v} in {lo}-{hi}`)
	end

	test("ot-161: both cartoon mobs validate with the roster brief's bands", function()
		local roster = fs.readFile(GAME .. "/docs/rosters/cartoon.md")
		local data = {}
		for _, id in IDS do
			local m = loadModule(SHARED .. "Mobs/" .. id .. ".luau")
			data[id] = m
			local ok, errs = MobSchema.validate(m, ItemDb, Sounds, Weapons, Config, MobSchema.BehaviorTypes)
			check(ok, id .. " validates: " .. table.concat(errs or {}, "; "))
			eq(m.id, id, id .. " id matches the file")
			check(string.find(roster, "`" .. id .. "`", 1, true) ~= nil, id .. " is the roster brief's id")
			eq(#m.genres, 1, id .. " one genre")
			eq(m.genres[1], "cartoon", id .. " is cartoon only")
			eq(m.look.shape, "biped", id .. " uses the biped HipHeight (height x 0.35)")
			eq(#m.attacks, 1, id .. " one attack")
			eq(m.attacks[1].effect, nil, id .. " no effect (no stun, knockback or theft)")
			eq(next(m.sounds), nil, id .. " sound slots stay empty until verified audio")
			eq(m.look.light, nil, id .. " no light")
			check(table.find(MobSchema.BehaviorTypes, m.behavior.type) ~= nil, id .. " an existing behavior")
			for _, e in m.loot.table.entries do
				local item = ItemDb.get(e.item)
				check(item ~= nil and (item.rarity == "common" or item.rarity == "uncommon"), `{id}: {e.item}`)
			end
			local text = string.lower(m.name .. " " .. m.description)
			for _, word in { "blood", "knife", "blade", "gun", "dead", "gore", "sharp" } do
				check(not string.find(text, word, 1, true), `{id}: no "{word}"`)
			end
		end
		-- ids stay distinct from the post-apocalyptic Scrapper and every other registered mob
		for _, id in IDS do
			check(id ~= "scrapper" and not string.find(id, "scrap", 1, true), id .. " is not the Scrapper")
		end
		local heckler, chick = data.jelly_heckler, data.clockwork_chick
		inBand(heckler.look.height, 1.7, 2.2, "Heckler height")
		inBand(heckler.stats.health, 18, 25, "Heckler health")
		inBand(heckler.stats.walkSpeed, 4, 5, "Heckler walk")
		inBand(heckler.stats.chaseSpeed, 6, 8, "Heckler chase")
		inBand(heckler.stats.fleeSpeed, 7, 9, "Heckler flee")
		local a = heckler.attacks[1]
		eq(a.kind, "slam", "Heckler: a soft body bounce")
		inBand(a.damage, 2, 4, "Heckler damage")
		inBand(a.range, 2.5, 3, "Heckler range")
		inBand(a.windup, 0.65, 0.85, "Heckler windup")
		inBand(a.recovery, 0.7, 0.9, "Heckler recovery")
		inBand(a.cooldown, 2.5, 3.2, "Heckler cooldown")
		eq(heckler.behavior.type, "guard", "Heckler guards its post")
		inBand(heckler.behavior.params.postLeash, 20, 26, "Heckler post leash")
		eq(heckler.pack, nil, "Heckler: one at a time")
		inBand(chick.look.height, 1.4, 1.8, "Chick height")
		inBand(chick.stats.health, 22, 32, "Chick health")
		inBand(chick.stats.walkSpeed, 6, 8, "Chick walk")
		inBand(chick.stats.chaseSpeed, 11, 14, "Chick chase")
		inBand(chick.stats.fleeSpeed, 12, 15, "Chick flee")
		local b = chick.attacks[1]
		eq(b.kind, "bite", "Chick: one blunt peck")
		inBand(b.damage, 3, 5, "Chick damage")
		inBand(b.range, 2, 2.5, "Chick range")
		inBand(b.windup, 0.5, 0.65, "Chick windup")
		inBand(b.recovery, 0.55, 0.8, "Chick recovery")
		inBand(b.cooldown, 2.6, 3.3, "Chick cooldown")
		eq(chick.behavior.type, "ambusher", "Chick ambushes")
		inBand(chick.behavior.params.triggerRange, 6, 8, "Chick notice trigger")
		inBand(chick.behavior.params.retreatDistance, 8, 12, "Chick retreat")
		inBand(chick.behavior.params.rearmSeconds, 5, 7, "Chick rearm")
		eq(chick.pack.max, 2, "Chick: a loose pair")
		inBand(chick.pack.tether, 16, 20, "Chick pack tether")
		inBand(chick.senses.leash, 28, 36, "Chick home leash")
	end)

	-- MobRigs with every recipe on disk, and MobRuntime with or without it (as OT-124's tests).
	local function loadRigs(): (any, any, any)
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
		return MobRigs, runtimeWith(MobRigs), runtimeWith(nil)
	end

	-- Vertical extent of a (possibly rotated) block part, relative to the root.
	local function span(p: any, rootY: number): (number, number)
		local half = p.Size / 2
		local cf = p.CFrame
		local axisY = math.abs(cf.XVector.Y) * half.X
			+ math.abs(cf.YVector.Y) * half.Y
			+ math.abs(cf.ZVector.Y) * half.Z
		local y = cf.Position.Y - rootY
		return y - axisY, y + axisY
	end

	test("ot-161: both rigs meet the mob contract and are not the block body", function()
		local _, custom, stock = loadRigs()
		local models, tops = {}, {}
		for _, id in IDS do
			local data = loadModule(SHARED .. "Mobs/" .. id .. ".luau")
			local model = custom.buildRig(data)
			local base = stock.buildRig(data)
			models[id] = model
			local root = model.PrimaryPart
			eq(root and root.Name, "HumanoidRootPart", id .. " root")
			local humanoid = assert(model:FindFirstChildOfClass("Humanoid"), id .. " humanoid")
			check(math.abs(humanoid.HipHeight - data.look.height * 0.35) < 1e-6, id .. " HipHeight = height x 0.35")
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
			local parts, visible, baseVisible = 0, 0, 0
			local lo, hi = math.huge, -math.huge
			local rootY = root.CFrame.Position.Y
			for _, child in model:GetDescendants() do
				if child:IsA("BasePart") then
					parts += 1
					check(not (child:IsA("MeshPart") or child:IsA("UnionOperation")), `{id} {child.Name} is primitive`)
					eq(child.CanCollide, child.Name == "HumanoidRootPart", `{id} {child.Name} collision`)
					if child ~= root then
						visible += 1
						check(motors[child] == true, `{id} {child.Name} has a Motor6D from the root`)
						eq(child.Parent, model, `{id} {child.Name} is a direct child (the windup tell finds eyes)`)
						check(child.Material ~= roblox.Enum.Material.Neon, `{id} {child.Name}: no Neon at rest`)
						eq(child.Transparency, 0, `{id} {child.Name} is opaque (not a slime or an orb)`)
						local a, b = span(child, rootY)
						lo, hi = math.min(lo, a), math.max(hi, b)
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
			for _, child in base:GetDescendants() do
				if child:IsA("BasePart") and child.Name ~= "HumanoidRootPart" then
					baseVisible += 1
				end
			end
			check(parts <= Config.Mobs.MaxPartsPerMob, `{id}: {parts} parts within the 18-part cap`)
			check(visible > baseVisible, `{id}: more visible parts ({visible}) than the stock rig ({baseVisible})`)
			local ground = -(root.Size.Y / 2 + humanoid.HipHeight)
			check(math.abs(lo - ground) <= 0.05, `{id} stands on the ground ({lo} vs {ground})`)
			check(math.abs((hi - lo) - data.look.height) <= 0.1, `{id} height {hi - lo} matches look.height`)
			tops[id] = hi - lo
			local src = fs.readFile(SHARED .. "MobRigs/" .. id .. ".luau")
			check(string.sub(src, 1, 9) == "--!strict", id .. " rig is strict")
			for _, banned in { "rbxassetid", "http", "Light", "Decal", "MeshPart", "Union", "Neon" } do
				check(not string.find(src, banned, 1, true), `{id} rig source has no {banned}`)
			end
			base:Destroy()
		end
		-- Landmarks: the Heckler's gumdrop dome, belly and wide flat feet; the Chick's beak, pin
		-- legs and blue flank plates. Neither borrows the other's.
		local heckler, chick = models.jelly_heckler, models.clockwork_chick
		for _, name in { "Belly", "FootL", "FootR", "Sugar1" } do
			check(heckler:FindFirstChild(name) ~= nil, "Heckler landmark " .. name)
		end
		for _, name in { "Beak", "LegL", "LegR", "FlankPlateL", "FlankPlateR", "tail" } do
			check(chick:FindFirstChild(name) ~= nil, "Chick landmark " .. name)
			check(heckler:FindFirstChild(name) == nil, "the Heckler has no " .. name)
		end
		eq(heckler.Head.Shape, roblox.Enum.PartType.Ball, "a rounded gumdrop dome")
		check(heckler.FootL.Size.X * heckler.FootL.Size.Z > 0.3, "wide flat feet")
		check(heckler.FootL.Size.Y < 0.25, "flat feet")
		eq(chick.Body.Shape, roblox.Enum.PartType.Ball, "a round egg body")
		check(chick.LegL.Size.X < 0.2 and chick.LegL.Size.Y >= 0.5, "pin legs")
		-- Distinct from each other: the Heckler is wider and taller, the Chick lemon and blue.
		check(heckler.Body.Size.X > chick.Body.Size.X, "the Heckler is the wider shape")
		check(tops.jelly_heckler > tops.clockwork_chick, "the Heckler stands taller")
		check(heckler.Body.Color ~= chick.Body.Color, "different body colours")
		heckler:Destroy()
		chick:Destroy()
	end)

	test("ot-161: MobRigs registers both and no map places them yet", function()
		local registry = fs.readFile(SHARED .. "MobRigs/init.luau")
		for _, id in IDS do
			check(string.find(registry, `	{id} = true,`, 1, true) ~= nil, "MobRigs lists " .. id)
		end
		for _, old in { "thornling = require", "glimmer = require", "dust_coyote = true", "gremlin = true" } do
			check(string.find(registry, old, 1, true) ~= nil, old .. " still registered")
		end
		for _, mapId in fs.readDir(MAPS_DIR) do
			local dir = MAPS_DIR .. "/" .. mapId
			if fs.isDir(dir) and fs.isDir(dir .. "/src") then
				for _, sub in { "/src/map/Manifest.luau", "/src/map/Build.luau" } do
					if fs.isFile(dir .. sub) then
						local src = fs.readFile(dir .. sub)
						for _, id in IDS do
							if mapId ~= "cartoon" then
								check(not string.find(src, id, 1, true), `{mapId}{sub} does not place {id}`)
							end
						end
					end
				end
			end
		end
	end)
end
