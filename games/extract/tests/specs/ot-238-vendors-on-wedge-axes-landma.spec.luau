--!strict
-- OT-238 (H8): vendors on wedge axes, landmark seeds, rim bands, fog-line counters.
return function(ctx: any)
	local test, check, eq = ctx.test, ctx.check, ctx.eq
	local load, shared, gameDir = ctx.loadModule, ctx.SHARED, ctx.GAME
	local server = gameDir .. "/places/hub/src/server/"
	local factions = ctx.factions

	local districts = load(shared .. "HubDistricts.luau", {
		script = { Parent = { MapList = "MapList" } },
		require = function()
			return ctx.MapList
		end,
	})
	local landmarkSpec = load(shared .. "HubTornSpecs/landmarks.luau")
	local landmarks = load(server .. "HubLandmarks.luau", ctx.buildEnv)
	local booths = load(server .. "FactionBooths.luau", ctx.buildEnv)

	local function angleOf(p: any): number
		return math.deg(math.atan2(p.X, -p.Z)) % 360
	end
	local function angleDiff(a: number, b: number): number
		return math.abs((a - b + 180) % 360 - 180)
	end
	local function wedgeFor(genre: string): any
		for _, w in districts.wedges do
			if table.find(w.genreIds, genre) then
				return w
			end
		end
		return nil
	end

	test("OT-238: five landmark seeds of eight parts or fewer in the rim band", function()
		eq(#landmarkSpec.seeds, 5, "seed count")
		eq(landmarkSpec.maxPartsPerSeed, 8, "part cap")
		check(landmarkSpec.rimBand.innerRadius >= districts.innerRadius, "rim band outside camp")
		check(landmarkSpec.rimBand.outerRadius <= districts.outerRadius, "rim band inside ring")
		local seen = {}
		for _, seed in landmarkSpec.seeds do
			check(#seed.parts <= 8, seed.id .. " part count")
			check(not seen[seed.wedgeId], "one seed per wedge")
			seen[seed.wedgeId] = true
			check(wedgeFor(seed.genreIds[1]) ~= nil, seed.id .. " wedge exists")
			local neon = 0
			for _, p in seed.parts do
				if p.material == "Neon" then
					neon += 1
				end
			end
			check(neon <= 1, seed.id .. " neon budget")
		end
		for _, w in districts.wedges do
			check(seen[w.id] == true, "seed for wedge " .. w.id)
		end
	end)

	test("OT-238: HubLandmarks builds five seeds on wedge axes, no lights", function()
		local root = ctx.roblox.Instance.new("Folder")
		local built = landmarks.build(root, districts, landmarkSpec.seeds)
		check(built ~= nil and built.Name == "HubLandmarks", "landmarks folder")
		eq(#built:GetChildren(), 5, "five seed models")
		for _, model in built:GetChildren() do
			local parts = 0
			for _, inst in model:GetDescendants() do
				if inst:IsA("BasePart") then
					parts += 1
					check(inst.Anchored and not inst.CanCollide, "seed part is decoration")
					check(inst.Transparency == 0, "seed part opaque")
				else
					check(not inst:IsA("Light") and not inst:IsA("ParticleEmitter"), "no lights/emitters")
				end
			end
			check(parts <= 8, model.Name .. " built part count")
			local wedge = nil
			for _, w in districts.wedges do
				if w.id == model:GetAttribute("WedgeId") then
					wedge = w
				end
			end
			check(wedge ~= nil, "seed wedge attribute")
			local first = model:GetChildren()[1]
			local radius = math.sqrt(first.CFrame.Position.X ^ 2 + first.CFrame.Position.Z ^ 2)
			check(radius >= landmarkSpec.rimBand.innerRadius, "seed in rim band (inner)")
			check(radius <= landmarkSpec.rimBand.outerRadius + 20, "seed in rim band (outer)")
			check(angleDiff(angleOf(first.CFrame.Position), wedge.axis) < 12, "seed near wedge axis")
		end
		eq(landmarks.build(root, districts, landmarkSpec.seeds), built, "build is idempotent")
		eq(load(shared .. "Config.luau").Hub.LayoutV2, false, "V2 off by default")
	end)

	test("OT-238: legacy booth slots stay intact with V2 unreadable", function()
		local root = ctx.roblox.Instance.new("Folder")
		local built = booths.build(root, factions)
		for _, f in factions do
			check(built[f.id] ~= nil, "legacy torso for " .. f.id)
		end
		check(root:FindFirstChild("HubLandmarks") == nil, "no landmarks in legacy build")
		check(root:FindFirstChild("FogCounter_scifi") == nil, "no fog counter in legacy build")
	end)

	test("OT-238: V2 booths on axes, K-7 and Vex counters at the fog line", function()
		local root = ctx.roblox.Instance.new("Folder")
		local built = booths.buildV2(root, factions, districts)
		for _, f in factions do
			local torso = built[f.id]
			check(torso ~= nil and torso:IsA("BasePart"), "V2 torso for " .. f.id)
			local wedge = wedgeFor(f.genre)
			local radius = math.sqrt(torso.CFrame.Position.X ^ 2 + torso.CFrame.Position.Z ^ 2)
			if f.id == "scifi" or f.id == "cyberpunk" then
				check(root:FindFirstChild("FogCounter_" .. f.id) ~= nil, "fog counter for " .. f.id)
				check(radius >= 120 and radius <= 145, f.id .. " at the fog line, got " .. radius)
			else
				check(root:FindFirstChild("Booth_" .. f.id) ~= nil, "booth for " .. f.id)
				check(radius >= 80 and radius <= 115, f.id .. " on district ring, got " .. radius)
			end
			check(angleDiff(angleOf(torso.CFrame.Position), wedge.axis) < 15, f.id .. " near wedge axis")
		end
		-- Rustline keeps both vendors (Sheriff Hale and Mara Dusk) beside each other.
		local hale, mara = built.western, built.postapoc
		check((hale.CFrame.Position - mara.CFrame.Position).Magnitude >= 15, "Rustline vendors apart")
		check(
			angleDiff(angleOf(hale.CFrame.Position), angleOf(mara.CFrame.Position)) < 15,
			"Rustline vendors share the wedge"
		)
	end)
end
