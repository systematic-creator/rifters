--!strict
return function(ctx: any)
	ctx.test("OT-322 Emberfall builds a standalone walled town at an offset", function()
		local build =
			ctx.loadModule(ctx.GAME .. "/places/maps/sundered_realm/src/map/regions/emberfall.luau", ctx.buildEnv)
		local root = ctx.roblox.Instance.new("Folder")
		local v = ctx.roblox.Vector3.new
		local origin = v(880, 51, -440)
		build(root, origin, nil)
		local regions = root:FindFirstChild("Regions")
		local town = regions and regions:FindFirstChild("emberfall")
		ctx.check(town and town:IsA("Folder"), "Regions/emberfall")
		if not town then
			return
		end
		local minima = {
			EX_LootSpawn = 4,
			EX_Extract = 1,
			EX_RaidSpawn = 2,
			EX_MobSpawn = 2,
			EX_KillerSpawn = 2,
			EX_RiftPoint = 2,
		}
		local counts: { [string]: number } = {}
		local rifts: { BasePart } = {}
		local ids: { [string]: boolean } = {}
		local parts, lights, transparent, neon = 0, 0, 0, 0
		local doors = {
			{ center = v(-84, 5, -45), half = v(2, 4, 2) },
			{ center = v(84, 5, -45), half = v(2, 4, 2) },
			{ center = v(-166, 5, 0), half = v(11, 4, 2) },
			{ center = v(-166, 5, 96), half = v(5, 4, 2) },
		}
		for _, p in town:GetDescendants() do
			if p:IsA("Light") then
				lights += 1
			end
			if not p:IsA("BasePart") then
				continue
			end
			parts += 1
			if p.Transparency > 0 then
				transparent += 1
			end
			if p.Material == ctx.roblox.Enum.Material.Neon then
				neon += 1
			end
			local pos = p.CFrame.Position - origin
			local half = p.Size / 2
			ctx.check(
				math.abs(pos.X) + half.X <= 200 and math.abs(pos.Z) + half.Z <= 200,
				p.Name .. " outside footprint"
			)
			for _, word in { "flagon", "tankard", "goblet", "wine", "ale", "mug", "barrel of ale" } do
				ctx.check(not string.find(string.lower(p.Name), word, 1, true), p.Name)
			end
			if p.CanCollide then
				for _, door in doors do
					local delta = pos - door.center
					local extent = half + door.half
					ctx.check(
						math.abs(delta.X) >= extent.X or math.abs(delta.Y) >= extent.Y or math.abs(delta.Z) >= extent.Z,
						p.Name .. " blocks doorway"
					)
				end
			end
			for tag in minima do
				if p:HasTag(tag) then
					counts[tag] = (counts[tag] or 0) + 1
				end
			end
			if p:HasTag("EX_RiftPoint") then
				local id = p:GetAttribute("RiftId")
				ctx.check(
					type(id) == "string" and string.match(id, "^emberfall_.+") ~= nil and not ids[id],
					"unique rift id"
				)
				ids[id] = true
				ctx.check(
					p.Size.X >= 14 and p.Size.X <= 24 and p.Size.Z >= 14 and p.Size.Z <= 24 and pos.Y == half.Y,
					"grounded rift"
				)
				table.insert(rifts, p)
			end
		end
		for tag, n in minima do
			ctx.check((counts[tag] or 0) >= n, tag)
		end
		for _, rift in rifts do
			for _, p in town:GetDescendants() do
				if p == rift or not p:IsA("BasePart") then
					continue
				end
				local delta = p.CFrame.Position - rift.CFrame.Position
				local distance = math.sqrt(delta.X ^ 2 + delta.Z ^ 2)
				if p:HasTag("EX_RiftPoint") or p:HasTag("EX_KillerSpawn") then
					ctx.check(distance >= 60, "rift clearance")
				elseif p:HasTag("EX_MobSpawn") or p:HasTag("EX_Extract") or p:HasTag("EX_LootSpawn") then
					ctx.check(distance >= 40, "calm start")
				end
			end
		end
		print(`Emberfall: {parts} parts, {lights} lights, {transparent} transparent, {neon} Neon`)
		root:Destroy()
	end)
end
