-- Tests: OT-104 hit feedback
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local MAPS_DIR = _ExtractTestCtx.MAPS_DIR
	local Net = _ExtractTestCtx.Net
	local buildEnv = _ExtractTestCtx.buildEnv
	local builtRoots = _ExtractTestCtx.builtRoots
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local mapDirs = _ExtractTestCtx.mapDirs
	local netServerToClient = _ExtractTestCtx.netServerToClient
	local roblox = _ExtractTestCtx.roblox
	local sourceFiles = _ExtractTestCtx.sourceFiles
	local test = _ExtractTestCtx.test

	-- OT-104: hit and damage feedback. Source checks for the wiring, and HitFx's pure helpers
	-- loaded with stub services (Lune has no camera, particles or tweens).
	test("OT-104: Net.HitConfirm is one server -> client event, fired by Melee only to the attacker", function()
		local count = 0
		for _, name in Net.Events do
			if name == "HitConfirm" then
				count += 1
			end
		end
		eq(count, 1, "HitConfirm is in Net.Events exactly once")
		check(table.find(netServerToClient, "HitConfirm") ~= nil, "in the server -> client section")
		local melee = fs.readFile(GAME .. "/shared/src/server/Melee.luau")
		local _, fires = string.gsub(melee, 'Remotes%.fire%("HitConfirm", player, ', "")
		eq(fires, 1, "one Remotes.fire to the swinging player covers killer and mob hits")
		check(string.find(melee, 'kind = if killer then "killer" else "mob"', 1, true) ~= nil, "kind is killer or mob")
		check(string.find(melee, 'fireAll("HitConfirm"', 1, true) == nil, "never broadcast")
		-- fired after an ignored hit has returned, so only a landed hit confirms
		local ignoredAt = string.find(melee, "if r.ignored then", 1, true)
		local fireAt = string.find(melee, 'Remotes.fire("HitConfirm"', 1, true)
		check(ignoredAt ~= nil and fireAt ~= nil and fireAt > ignoredAt, "only after the ignored-hit return")
		for _, path in sourceFiles() do
			if not string.find(path, "Melee.luau", 1, true) then
				local src = fs.readFile(path)
				check(
					string.find(src, 'Remotes.fire("HitConfirm"', 1, true) == nil,
					`{path}: only Melee fires HitConfirm`
				)
			end
		end
	end)

	test("OT-104: HitFx is client-only, tier-gated, asset-free and binds no render step", function()
		local src = fs.readFile(GAME .. "/shared/src/client/HitFx.luau")
		check(string.find(src, "--!strict", 1, true) == 1, "--!strict")
		check(string.find(src, 'require(Shared:WaitForChild("VisualQuality"))', 1, true) ~= nil, "uses VisualQuality")
		check(string.find(src, 'tier == "minimal"', 1, true) ~= nil, "sparks off on minimal")
		check(string.find(src, 'if tier ~= "low" then', 1, true) ~= nil, "no kick on low")
		for _, banned in { "rbxassetid", "http", "BindToRenderStep", "RenderStepped", "Heartbeat", "Debris" } do
			check(string.find(string.lower(src), string.lower(banned), 1, true) == nil, `HitFx: no {banned}`)
		end
		local _, emitters = string.gsub(src, 'Instance%.new%("ParticleEmitter"%)', "")
		eq(emitters, 1, "one reused ParticleEmitter")
		check(string.find(src, "emitter:Emit(BURST_COUNT)", 1, true) ~= nil, "bursts with Emit")
		check(string.find(src, "local BURST_COUNT = 10", 1, true) ~= nil, "ten sparks")
		check(string.find(src, "NumberRange.new(0.2, 0.35)", 1, true) ~= nil, "lifetime 0.2-0.35 s")
		check(string.find(src, "NumberRange.new(12, 20)", 1, true) ~= nil, "speed 12-20")
		check(string.find(src, "HealthChanged", 1, true) ~= nil, "watches the local Humanoid's health")
		check(string.find(src, '"ImageLabel"', 1, true) == nil, "the vignette has no ImageLabel")
		check(string.find(src, '"UIGradient"', 1, true) ~= nil, "edge gradients")
		check(
			string.find(src, "Remotes", 1, true) == nil and string.find(src, "FireServer", 1, true) == nil,
			"sends nothing"
		)
	end)

	test("OT-104: HitFx helpers: one burst per 0.1 s, a capped shake, and only well-formed payloads", function()
		local stub: any = setmetatable({}, {
			__index = function(t, _k)
				return function()
					return t
				end
			end,
		})
		local env = table.clone(buildEnv)
		env.game = {
			GetService = function()
				return stub
			end,
		}
		env.UserSettings = function()
			return stub
		end
		env.require = function()
			return stub
		end
		env.pcall, env.os, env.workspace, env.task = pcall, os, stub, stub
		local HitFx = loadModule(GAME .. "/shared/src/client/HitFx.luau", env)
		check(HitFx.burstAllowed(1.0, -math.huge), "the first burst")
		check(not HitFx.burstAllowed(1.05, 1.0), "not again within 0.1 s")
		check(HitFx.burstAllowed(1.1, 1.0), "again after 0.1 s")
		eq(HitFx.shakeStuds(0), 0, "no damage, no shake")
		eq(HitFx.shakeStuds(-5), 0, "healing, no shake")
		check(math.abs(HitFx.shakeStuds(5) - 0.15) < 1e-9, "5 damage: 0.15 studs")
		eq(HitFx.shakeStuds(100), HitFx.Limits.ShakeMax, "capped at 0.6 studs")
		eq(HitFx.shakeStuds(math.huge), HitFx.Limits.ShakeMax, "infinite damage is capped too")
		eq(HitFx.shakeStuds(0 / 0), 0, "NaN: no shake")
		eq(HitFx.Limits.ShakeSeconds, 0.15, "0.15 s shake")
		eq(HitFx.Limits.VignetteSeconds, 0.3, "0.3 s vignette")
		eq(HitFx.Limits.KickSeconds, 0.08, "0.08 s kick")
		local at, kind = HitFx.parse({ x = 1, y = 2, z = 3, kind = "mob" })
		check(at ~= nil and at.X == 1 and at.Z == 3 and kind == "mob", "a mob hit")
		check(select(2, HitFx.parse({ x = 0, y = 0, z = 0, kind = "killer" })) == "killer", "a killer hit")
		for _, bad in
			{
				{ x = 1, y = 2, z = 3, kind = "player" },
				{ x = 1, y = 2, kind = "mob" },
				{ x = 0 / 0, y = 2, z = 3, kind = "mob" },
				{ x = 1e9, y = 2, z = 3, kind = "mob" },
				"mob",
			}
		do
			eq(HitFx.parse(bad), nil, "a malformed payload is ignored")
		end
	end)

	test("OT-104: every map client starts HitFx inside a pcall after RaidHud.start()", function()
		for _, mapId in mapDirs do
			local main = fs.readFile(MAPS_DIR .. "/" .. mapId .. "/src/client/Main.client.luau")
			local hud = string.find(main, "RaidHud.start()", 1, true)
			local pcallAt = string.find(main, "local hitFxOk, hitFxErr = pcall(function()", 1, true)
			local startAt = string.find(main, ':WaitForChild("HitFx")).start()', 1, true)
			check(hud ~= nil, `{mapId}: the HUD starts`)
			check(pcallAt ~= nil and hud ~= nil and pcallAt > hud, `{mapId}: HitFx after the HUD`)
			check(startAt ~= nil and pcallAt ~= nil and startAt > pcallAt, `{mapId}: inside the pcall`)
			check(string.find(main, "[EX] hit effects failed", 1, true) ~= nil, `{mapId}: a failure only warns`)
		end
	end)

	test("OT-100 Slasher Town exteriors are varied and fit the mobile budgets", function()
		local path = MAPS_DIR .. "/slasher_town/src/map/"
		local manifest = loadModule(path .. "Manifest.luau")
		local build = loadModule(path .. "Build.luau", buildEnv)
		local function inspect()
			local scene = roblox.Instance.new("Folder")
			build(scene, manifest)
			local dressing = assert(scene.World:FindFirstChild("Town Dressing"), "new exterior group")
			local mats, rendered, layouts = {}, {}, {}
			local partCount, lights, neon, translucent = 0, 0, 0, 0
			for _, elem in scene:GetDescendants() do
				if elem:IsA("BasePart") then
					partCount += 1
					check(elem.Anchored, "map parts are anchored")
					if elem.Material == roblox.Enum.Material.Neon then
						neon += 1
					end
					if elem.Transparency > 0 then
						translucent += 1
					end
				elseif elem:IsA("Light") then
					lights += 1
				end
			end
			for _, elem in dressing:GetDescendants() do
				if elem:IsA("BasePart") then
					rendered[elem.Name] = (rendered[elem.Name] or 0) + 1
					mats[elem.Material.Name] = true
					check(elem.Material ~= roblox.Enum.Material.SmoothPlastic, "stock textured materials only")
					if elem.Size.Magnitude < 6 then
						check(not elem.CastShadow and not elem.CanTouch, "small decor is low cost")
					end
					if not elem.CanCollide then
						check(not elem.CanQuery, "visual details do not block rays")
					end
					table.insert(
						layouts,
						elem.Name .. tostring(elem.CFrame) .. tostring(elem.Size) .. tostring(elem.Color)
					)
				end
			end
			table.sort(layouts)
			return scene, rendered, mats, table.concat(layouts, "\n"), partCount, lights, neon, translucent
		end
		local scene, names, mats, layout, count, lights, neon, translucent = inspect()
		local second, _, _, layout2, count2 = inspect()
		eq(count2, count, "building twice keeps the part count")
		eq(layout2, layout, "building twice repeats positions, rotations and colors")
		check(count >= 1200 and count <= 4999, "within the 4,999 part cap including Forest Cabin (OT-334)")
		eq(lights, 19, "no new lights (18 in town + the Forest Cabin campfire, OT-334)")
		check(neon <= 29 and translucent <= 132, "map effects limits unchanged")
		eq(#scene.World["Town Dressing"]["Front Yards"]:GetChildren(), 8, "every house has its own front")
		eq(names["Porch Deck"], 8, "all eight porch floors")
		eq(names["Porch Step"], 16, "two rise steps per porch")
		eq(names["Swing Seat"], 1, "Maple's swing has a real seat")
		eq(names["Swing Chain"], 2, "its two chains run up to the awning")
		eq(names["Ribbed Trash Can"], 9, "nine complete bins")
		eq(names["Trash Can Rim"], 27, "three rings per bin")
		eq(names["Car Lower Body"], 4, "four car bodies")
		eq(names["Car Tire"], 16, "four wheels per car")
		eq(names["Bus Route Board"], 1, "shelter has an identifiable route board")
		eq(names["Bus Stop Flag"], 1, "stop has a sign visible on approach")
		eq(names["Pergola Slat"], 12, "two porches use open timber roofs")
		eq(names["Sagging Wire"], 70, "two continuous seven-segment lines across five spans")
		for _, name in
			{ "Lawn", "Picket", "Open Gate Rail", "Mailbox Shell", "Clipped Hedge", "Dry Leaf", "Discarded Paper" }
		do
			check(names[name], "dressing includes " .. name)
		end
		for _, mat in { "Grass", "Concrete", "WoodPlanks", "CorrodedMetal" } do
			check(mats[mat], "includes " .. mat)
		end
		scene:Destroy()
		second:Destroy()
	end)

	test("OT-100 Slasher Town exteriors protect markers, doors and driving lanes", function()
		local scene = assert(builtRoots.slasher_town, "Slasher Town was built")
		local dressing = assert(scene.World:FindFirstChild("Town Dressing"), "new exterior group")
		local zones, doorways = {}, {}
		local function projected(cf, size)
			local half = size / 2
			local radius = roblox.Vector3.zero
			for _, x in { -half.X, half.X } do
				for _, y in { -half.Y, half.Y } do
					for _, z in { -half.Z, half.Z } do
						local corner = cf:VectorToWorldSpace(roblox.Vector3.new(x, y, z))
						radius = roblox.Vector3.new(
							math.max(radius.X, math.abs(corner.X)),
							math.max(radius.Y, math.abs(corner.Y)),
							math.max(radius.Z, math.abs(corner.Z))
						)
					end
				end
			end
			return radius
		end
		for _, markerPart in scene.Markers:GetChildren() do
			if markerPart:IsA("BasePart") then
				local core = markerPart:HasTag("EX_LootSpawn")
					or markerPart:HasTag("EX_Extract")
					or markerPart:HasTag("EX_RaidSpawn")
					or markerPart:HasTag("EX_Hazard")
				table.insert(zones, {
					pos = markerPart.CFrame.Position,
					radius = projected(markerPart.CFrame, markerPart.Size),
					core = core,
				})
			end
		end
		for _, elem in scene.World:GetDescendants() do
			if elem:IsA("BasePart") and elem:HasTag("EX_Door") then
				table.insert(doorways, elem)
			end
		end
		check(#doorways >= 8, "checks the actual old doors")
		for _, elem in dressing:GetDescendants() do
			if elem:IsA("BasePart") then
				local pos = elem.CFrame.Position
				local radius = projected(elem.CFrame, elem.Size)
				local lowSurface = pos.Y + radius.Y <= 0.64
				local overhead = pos.Y - radius.Y >= 8.3
				for _, zone in zones do
					if zone.core or not (lowSurface or overhead) then
						local dx = math.max(0, math.abs(pos.X - zone.pos.X) - radius.X - zone.radius.X)
						local dz = math.max(0, math.abs(pos.Z - zone.pos.Z) - radius.Z - zone.radius.Z)
						check(
							math.sqrt(dx * dx + dz * dz) >= (if zone.core then 4 else 3) - 0.01,
							elem.Name .. " stays clear of marker"
						)
					end
				end
				if elem.CanCollide and not (lowSurface or overhead) then
					check(math.abs(pos.Z) - radius.Z >= 6 - 0.01, "Main Street keeps twelve clear studs")
					if pos.Z > -194 and pos.Z < 151 then
						check(math.abs(pos.X) - radius.X >= 6 - 0.01, "Elm Street keeps twelve clear studs")
					end
					for _, entry in doorways do
						local localCF = entry.CFrame:ToObjectSpace(elem.CFrame)
						local r = projected(localCF, elem.Size)
						check(
							math.abs(localCF.Position.X) >= entry.Size.X / 2 + 0.25 + r.X - 0.01
								or math.abs(localCF.Position.Z) >= 8.5 + r.Z - 0.01,
							elem.Name .. " keeps a door approach open"
						)
					end
				end
			end
		end
	end)
end
