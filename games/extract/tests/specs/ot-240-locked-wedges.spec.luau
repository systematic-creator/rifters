--!strict
return function(ctx: any)
	local districts = ctx.loadModule(ctx.SHARED .. "HubDistricts.luau", {
		script = { Parent = { MapList = "MapList" } },
		require = function()
			return ctx.MapList
		end,
	})
	local layout = ctx.loadModule(ctx.SHARED .. "HubLayout.luau")
	local shape = ctx.loadModule(ctx.SHARED .. "HubTerrainShape.luau")
	local deps = { HubDistricts = districts, HubLayout = layout, HubTerrainShape = shape }
	local env = table.clone(ctx.buildEnv)
	env.game = {
		GetService = function()
			local shared = {
				WaitForChild = function(_, name)
					return name
				end,
			}
			return {
				WaitForChild = function()
					return shared
				end,
			}
		end,
	}
	env.require = function(name: string)
		return deps[name]
	end
	local wedges = ctx.loadModule(ctx.GAME .. "/places/hub/src/server/HubLockedWedges.luau", env)

	ctx.test("OT-240: only unregistered wedges get barriers; fog is opaque and non-interactive", function()
		local parent = ctx.roblox.Instance.new("Folder")
		local root = wedges.build(parent)
		ctx.eq(wedges.build(parent), root, "building twice reuses the same group")
		local expected = 0
		local parts = 0
		local plaza = layout.Plaza
		for _, wedge in districts.wedges do
			local model = root:FindFirstChild(wedge.name)
			if not wedge.locked then
				ctx.eq(model, nil, wedge.name .. " is open")
				continue
			end
			expected += 1
			ctx.eq(model:GetAttribute("Locked"), true, wedge.name)
			ctx.eq(model:GetAttribute("WedgeId"), wedge.id, "district ID comes from the catalog")
			local barriers = model:FindFirstChild("Blockers")
			ctx.check(#barriers:GetChildren() > 0, "walking routes into the lock are blocked")
			for _, barrier in barriers:GetChildren() do
				ctx.eq(barrier.CanCollide, true, "server barrier collides")
				ctx.eq(barrier.Transparency, 1, "server barrier is invisible")
				local position = barrier.CFrame.Position
				local dx, dz = position.X - plaza.x, position.Z - plaza.z
				ctx.check(dx * dx + dz * dz > (wedge.innerRadius + 20) ^ 2, "keep the core and approach open")
			end
			local visuals = model:FindFirstChild("FogVisuals")
			ctx.check(visuals:FindFirstChild("FogBank") ~= nil, "fog geometry")
			ctx.check(visuals:FindFirstChild("UnlitSilhouette") ~= nil, "silhouette geometry")
			for _, visual in visuals:GetChildren() do
				ctx.eq(visual.Transparency, 0, "no replicated partial transparency")
				ctx.eq(visual.CanCollide, false, "visuals cannot hold players after release")
				ctx.eq(visual.CanQuery, false, "visuals do not occlude server interaction")
				ctx.eq(visual.Material == ctx.roblox.Enum.Material.Neon, false, "unlit")
			end
			for _, object in model:GetDescendants() do
				ctx.check(not object:IsA("Light") and not object:IsA("ParticleEmitter"), "no extra effects")
				if object:IsA("BasePart") then
					parts += 1
				end
			end
		end
		ctx.eq(#root:GetChildren(), expected, "one model per locked wedge")
		ctx.check(parts <= 90, "leave space in the shared 160-part district budget for H8")
		parent:Destroy()
	end)

	ctx.test("OT-240: opening removes server blockers before the client fade; relocking is idempotent", function()
		local parent = ctx.roblox.Instance.new("Folder")
		local root = wedges.build(parent)
		for _, wedge in districts.wedges do
			if not wedge.locked then
				continue
			end
			local model = root:FindFirstChild(wedge.name)
			wedges.setLocked(model, wedge, false)
			ctx.eq(model:GetAttribute("Locked"), false, "client receives the release state")
			ctx.eq(model:FindFirstChild("Blockers"), nil, "no collision remains during the fade")
			ctx.check(model:FindFirstChild("FogVisuals") ~= nil, "keep the fade geometry replicated")
			wedges.setLocked(model, wedge, true)
			local blockers = model:FindFirstChild("Blockers")
			ctx.eq(model:GetAttribute("Locked"), true, "relock")
			ctx.check(blockers ~= nil, "relock restores collision")
			wedges.setLocked(model, wedge, true)
			ctx.eq(model:FindFirstChild("Blockers"), blockers, "no duplicate blockers")
		end
		parent:Destroy()
	end)

	ctx.test("OT-240: adjacent locked wedges keep zero overlap at the shared seams", function()
		local parent = ctx.roblox.Instance.new("Folder")
		local root = wedges.build(parent)
		local groups = {}
		for _, model in root:GetChildren() do
			local blockers = model:FindFirstChild("Blockers")
			local parts = {}
			if blockers then
				for _, b in blockers:GetChildren() do
					if b:IsA("BasePart") then
						table.insert(parts, b)
					end
				end
			end
			table.insert(groups, { name = model.Name, parts = parts })
		end
		ctx.check(#groups >= 2, "at least two locked wedges share seams")

		local function boxAxes(p)
			local cf = p.CFrame
			return { cf.RightVector, cf.UpVector, cf.LookVector }
		end

		-- Separating-axis test for two oriented boxes; returns the
		-- interpenetration depth (0 when the boxes do not overlap).
		local function penetration(a, b): number
			local aa, ba = boxAxes(a), boxAxes(b)
			local candidates = {}
			for _, v in aa do
				table.insert(candidates, v)
			end
			for _, v in ba do
				table.insert(candidates, v)
			end
			for _, u in aa do
				for _, v in ba do
					local c = u:Cross(v)
					if c.Magnitude > 1e-6 then
						table.insert(candidates, c.Unit)
					end
				end
			end
			local delta = b.CFrame.Position - a.CFrame.Position
			local halfA = { a.Size.X / 2, a.Size.Y / 2, a.Size.Z / 2 }
			local halfB = { b.Size.X / 2, b.Size.Y / 2, b.Size.Z / 2 }
			local smallest = math.huge
			for _, axis in candidates do
				local ra, rb = 0, 0
				for i = 1, 3 do
					ra += math.abs(aa[i]:Dot(axis)) * halfA[i]
					rb += math.abs(ba[i]:Dot(axis)) * halfB[i]
				end
				local overlap = ra + rb - math.abs(delta:Dot(axis))
				if overlap <= 1e-4 then
					return 0
				end
				smallest = math.min(smallest, overlap)
			end
			return smallest
		end

		local compared = 0
		local worst = 0
		for i = 1, #groups do
			for j = i + 1, #groups do
				for _, a in groups[i].parts do
					for _, b in groups[j].parts do
						compared += 1
						local depth = penetration(a, b)
						worst = math.max(worst, depth)
						ctx.check(
							depth <= 1e-3,
							string.format(
								"%s and %s blockers overlap by %.2f studs at their seam",
								groups[i].name,
								groups[j].name,
								depth
							)
						)
					end
				end
			end
		end
		ctx.check(compared > 0, "compared blockers across different locked wedges")
		ctx.check(worst <= 1e-3, string.format("zero blocker overlap at the wedge seams (worst %.2f)", worst))
		parent:Destroy()
	end)
end
