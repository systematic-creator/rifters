-- Tests: OT-160, the cartoon killers in data (the Wind-Up Mayor and Jack-in-the-Box; roster brief
-- docs/rosters/cartoon.md, D134). Loaded by games/extract/tests/run.luau. Do not run this file
-- directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local KILLERS_DIR = _ExtractTestCtx.KILLERS_DIR
	local KillerSchema = _ExtractTestCtx.KillerSchema
	local MAPS_DIR = _ExtractTestCtx.MAPS_DIR
	local SHARED = _ExtractTestCtx.SHARED
	local Sounds = _ExtractTestCtx.Sounds
	local abilityIds = _ExtractTestCtx.abilityIds
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	print("ot-160 cartoon killers")

	local IDS = { "windup_mayor", "jack_in_the_box" }

	local function inBand(v: number, lo: number, hi: number, label: string)
		check(type(v) == "number" and v >= lo and v <= hi, `{label}: {v} in {lo}-{hi}`)
	end

	test("ot-160: both cartoon killers validate with the roster brief's bands", function()
		local roster = fs.readFile(GAME .. "/docs/rosters/cartoon.md")
		for _, id in IDS do
			local k = loadModule(KILLERS_DIR .. "/" .. id .. ".luau")
			local ok, errs = KillerSchema.validate(k, abilityIds, Sounds)
			check(ok, id .. " validates: " .. table.concat(errs or {}, "; "))
			eq(k.id, id, id .. " id matches the file")
			check(string.find(roster, "`" .. id .. "`", 1, true) ~= nil, id .. " is the roster brief's id")
			eq(#k.genres, 1, id .. " one genre")
			eq(k.genres[1], "cartoon", id .. " is cartoon only")
			eq(#k.attacks, 1, id .. " one attack treatment")
			eq(#k.abilities, 0, id .. " no ability modules (no new framework)")
			eq(k.sounds, nil, id .. " sound slots stay empty until verified audio")
			eq(k.look.crawl, false, id .. " walks")
			check(k.movement.runSpeed < 20, id .. " runs slower than a sprint")
		end
		local mayor = loadModule(KILLERS_DIR .. "/windup_mayor.luau")
		local a = mayor.attacks[1]
		inBand(mayor.look.height, 6.5, 7.0, "Mayor height")
		inBand(mayor.toughness.health, 900, 950, "Mayor health")
		inBand(mayor.movement.walkSpeed, 6, 7, "Mayor walk")
		inBand(mayor.movement.runSpeed, 14, 16, "Mayor run")
		inBand(mayor.movement.windupSpeed, 0, 2, "Mayor windup movement")
		eq(a.kind, "lunge", "Mayor: a short toy lunge")
		inBand(a.damage, 24, 29, "Mayor damage")
		inBand(a.triggerRange, 7, 8, "Mayor trigger")
		inBand(a.hitRange, 3, 4, "Mayor hit range")
		inBand(a.windup, 0.95, 1.15, "Mayor windup")
		inBand(a.recovery, 1.6, 2.0, "Mayor recovery")
		inBand(a.cooldown, 3.4, 4.2, "Mayor cooldown")
		inBand(a.lungeSpeed, 21, 23, "Mayor lunge speed")
		inBand(a.lungeTime, 0.25, 0.30, "Mayor lunge time")
		inBand(mayor.territory.radius, 80, 95, "Mayor territory")
		inBand(mayor.territory.leash, 1.4, 1.5, "Mayor leash")
		local jack = loadModule(KILLERS_DIR .. "/jack_in_the_box.luau")
		local j = jack.attacks[1]
		inBand(jack.look.height, 4.2, 4.8, "Jack height")
		inBand(jack.toughness.health, 900, 930, "Jack health")
		inBand(jack.movement.walkSpeed, 5, 6, "Jack walk")
		inBand(jack.movement.runSpeed, 13, 15, "Jack run")
		eq(j.kind, "swipe", "Jack: one close pop-out swipe")
		inBand(j.damage, 19, 24, "Jack damage")
		inBand(j.triggerRange, 5, 6, "Jack trigger")
		inBand(j.hitRange, 3, 4, "Jack hit range")
		inBand(j.windup, 0.7, 0.9, "Jack windup")
		inBand(j.recovery, 1.3, 1.7, "Jack recovery")
		inBand(j.cooldown, 2.9, 3.6, "Jack cooldown")
		inBand(jack.territory.radius, 45, 60, "Jack territory")
		inBand(jack.territory.leash, 1.3, 1.4, "Jack leash")
		check(jack.behavior.stalk.enabled, "Jack observes briefly before it approaches")
		eq(jack.behavior.stalk.freezeWhenWatched, false, "no freeze-when-watched (the Killer Doll's)")
		-- 13+ slapstick: nothing in the text reads as a real weapon or gore
		for _, k in { mayor, jack } do
			local text = string.lower(k.name .. " " .. k.description)
			for _, word in { "blood", "knife", "blade", "gun", "kill", "dead", "gore", "scissor" } do
				check(not string.find(text, word, 1, true), `{k.id}: no "{word}"`)
			end
		end
	end)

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

	local function measure(id: string): (any, any, { [string]: any })
		local Rig = loadModule(SHARED .. "KillerRigs/" .. id .. ".luau", buildEnv)
		local k = loadModule(KILLERS_DIR .. "/" .. id .. ".luau")
		local model = Rig.build(k, roblox.Vector3.new(0, 3, 0))
		local stats = { parts = 0, visible = 0, eyes = 0, top = -math.huge, bottom = math.huge, width = 0 }
		local rootY = model.PrimaryPart.CFrame.Position.Y
		for _, child in model:GetDescendants() do
			if child:IsA("BasePart") then
				stats.parts += 1
				check(not (child:IsA("MeshPart") or child:IsA("UnionOperation")), `{id} {child.Name} is primitive`)
				eq(child.CanCollide, child.Name == "HumanoidRootPart", `{id} {child.Name} collision`)
				if child.Name ~= "HumanoidRootPart" then
					stats.visible += 1
					eq(child.Transparency, 0, `{id} {child.Name} visible`)
					local lo, hi = span(child, rootY)
					stats.top, stats.bottom = math.max(stats.top, hi), math.min(stats.bottom, lo)
					stats.width = math.max(stats.width, math.abs(child.CFrame.Position.X) + child.Size.X / 2)
					local weld = child:FindFirstChildOfClass("WeldConstraint")
					check(weld ~= nil and weld.Part0 == model.PrimaryPart, `{id} {child.Name} welded to the root`)
				end
				if child.Name == "Eye" then
					stats.eyes += 1
					eq(child.Material, roblox.Enum.Material.Neon, `{id} eyes glow (Neon)`)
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
		return model, k, stats
	end

	test("ot-160: both rigs meet the killer contract and are not the block body", function()
		for _, id in IDS do
			local model, k, s = measure(id)
			eq(model.Name, k.name, id .. " model name")
			eq(model:GetAttribute("Killer"), id, id .. " Killer attribute")
			check(model:HasTag("EX_Killer"), id .. " EX_Killer tag")
			eq(model.PrimaryPart.Name, "HumanoidRootPart", id .. " primary part")
			local humanoid = assert(model:FindFirstChildOfClass("Humanoid"), id .. " humanoid")
			eq(humanoid.RigType, roblox.Enum.HumanoidRigType.R15, id .. " R15")
			eq(humanoid.HipHeight, 2, id .. " hip height 2")
			check(not humanoid.RequiresNeck and humanoid.MaxHealth == math.huge, id .. " humanoid contract")
			eq(humanoid.DisplayDistanceType, roblox.Enum.HumanoidDisplayDistanceType.None, id .. " hidden name")
			check(model:FindFirstChild("Head") ~= nil, id .. " named Head")
			check(model:FindFirstChild("Weapon") ~= nil, id .. " named Weapon (the tell)")
			check(s.parts <= 28 and s.visible >= 15, `{id}: {s.parts} parts, {s.visible} visible`)
			eq(s.eyes, 2, id .. " two Neon Eye parts")
			check(math.abs(s.bottom + 3) <= 0.05, `{id} stands on the ground ({s.bottom})`)
			check(math.abs((s.top - s.bottom) - k.look.height) <= 0.1, `{id} height {s.top - s.bottom}`)
			model:Destroy()
			local src = fs.readFile(SHARED .. "KillerRigs/" .. id .. ".luau")
			check(string.sub(src, 1, 9) == "--!strict", id .. " strict")
			for _, banned in { "rbxassetid", "http", "PointLight", "SpotLight", "Decal", "MeshPart", "Union" } do
				check(not string.find(src, banned, 1, true), `{id}: no {banned}`)
			end
		end
		-- The Mayor: a spool body, a stepped square hat and a key whose loops pass both shoulders.
		local mayor = measure("windup_mayor")
		eq(mayor.Body.Shape, roblox.Enum.PartType.Cylinder, "the spool is a cylinder")
		for _, name in { "HatBrim", "HatStep", "Hat", "LapelL", "KeyShaft", "KeyLoopL", "KeyLoopR", "ShoeL" } do
			check(mayor:FindFirstChild(name) ~= nil, "Mayor landmark " .. name)
		end
		check(mayor.HatBrim.Size.X > mayor.HatStep.Size.X and mayor.HatStep.Size.X > mayor.Hat.Size.X, "stepped hat")
		eq(mayor.Hat.Shape, roblox.Enum.PartType.Block, "a squared hat, not a cone")
		local shoulder = math.abs(mayor.ArmR.CFrame.Position.X) + mayor.ArmR.Size.X / 2
		check(math.abs(mayor.KeyLoopR.CFrame.Position.X) > shoulder, "the key loops show past the shoulders")
		check(mayor.Weapon.CFrame.Position.Z > mayor.Body.CFrame.Position.Z + 1, "the key is in his back")
		for _, name in { "Ruff", "Nose", "Grin", "PomPom1", "WeaponHandle" } do
			check(mayor:FindFirstChild(name) == nil, "no Clown " .. name)
		end
		mayor:Destroy()
		-- Jack: a low box, a crooked lid (tilted off-centre), uneven bellows, spring limbs.
		local jack = measure("jack_in_the_box")
		for _, name in { "Box", "BoxTrim", "BellowsLow", "BellowsHigh", "SpringArmL", "SpringArmR", "Cap", "Collar" } do
			check(jack:FindFirstChild(name) ~= nil, "Jack landmark " .. name)
		end
		check(math.abs(jack.Weapon.CFrame.YVector.Y) < 0.6, "the lid is propped open, not lying flat")
		check(math.abs(jack.Weapon.CFrame.Position.X) > 0.1, "the lid is off-centre (crooked)")
		check(jack.BellowsHigh.CFrame.Position.X ~= jack.BellowsLow.CFrame.Position.X, "an uneven stack")
		check(jack.Box.Size.X > jack.Box.Size.Y, "a low box, wider than it is tall")
		check(jack.SpringArmL.Size.Y > jack.Body.Size.Y, "lanky spring limbs, longer than its body")
		for _, name in { "Ruff", "Scissors", "Skirt", "Porcelain", "Mask" } do
			check(jack:FindFirstChild(name) == nil, "nothing of the Doll or Clown: " .. name)
		end
		jack:Destroy()
		-- Distinct at 20-30 studs: two studs apart in height, different outlines
		local _, km = measure("windup_mayor")
		local _, kj = measure("jack_in_the_box")
		check(km.look.height - kj.look.height >= 1.5, "the Mayor towers over Jack")
	end)

	test("ot-160: KillerRigs dispatches both and no map places them yet", function()
		local registry = fs.readFile(SHARED .. "KillerRigs/init.luau")
		for _, id in IDS do
			check(
				string.find(registry, `{id} = require(script:WaitForChild("{id}"))`, 1, true) ~= nil,
				"KillerRigs dispatches " .. id
			)
		end
		for _, old in
			{ "masked_slasher", "carnival_clown", "killer_doll", "butcher", "trapper", "phantom_bride", "shade" }
		do
			check(string.find(registry, old .. " = require", 1, true) ~= nil, old .. " still registered")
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
