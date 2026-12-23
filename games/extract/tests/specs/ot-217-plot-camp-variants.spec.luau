--!strict
return function(ctx)
	local shared = ctx.GAME .. "/shared/src/shared/"
	local tags = ctx.loadModule(shared .. "GenreTags.luau")
	local variants = ctx.loadModule(shared .. "PlotCampVariants.luau")
	local env = table.clone(ctx.buildEnv)
	env.script = { Parent = { PlotCampVariants = variants } }
	env.require = function(module)
		return module
	end
	local kit = ctx.loadModule(shared .. "PlotCampKit.luau", env)
	local check, eq = ctx.check, ctx.eq
	local motifs = {
		horror = { "PicketTip1", "PorchHood", "Crooked sign" },
		western = { "PlankRail1", "CattleSkull", "Water" },
		postapoc = { "SheetSeam1", "FuelDrum", "Tarp" },
		cartoon = { "CandyStripe1", "MalletHead", "Bouncy tent" },
		fantasy = { "Branch1", "RuneStone1", "Banner" },
	}
	local function inspect(parts, names)
		local neon = 0
		for _, p in parts do
			names[p.name] = true
			check(
				p.partType == "Block" or p.partType == "Ball" or p.partType == "Cylinder" or p.partType == "Wedge",
				p.name
			)
			check(not p.isLight and not p.isEmitter, p.name)
			if p.material == "Neon" then
				neon += 1
			end
			local x, z = math.abs(p.offset.x), math.abs(p.offset.z)
			local w, d = p.size.x / 2, p.size.z / 2
			check(
				x + w <= 18.0001 and z + d <= 18.0001 and p.offset.y >= p.size.y / 2 and p.offset.y + p.size.y / 2 <= 40,
				p.name
			)
			check(x - w >= 13 or z - d >= 13, p.name .. " clear of build area")
			check(p.offset.z + d <= 13 or x - w >= 3, p.name .. " clear of gate")
		end
		check(neon <= 2, "Neon cap")
	end
	for _, genre in tags.Genres do
		ctx.test("OT-217 camp for " .. genre, function()
			check(variants[genre] ~= nil, genre)
			for tier = 0, 4 do
				local built = kit.build(tier, " Rin ", genre)
				local names = {}
				eq(#built.pieces, #kit.SLOTS, genre)
				for i, p in built.pieces do
					eq(p.slot, kit.SLOTS[i], genre)
					names[p.name] = true
					if p.slot == "sign" then
						eq(p.text, "Rin", genre)
					end
				end
				check(#built.parts <= 40 and #built.shellParts <= 8, genre)
				inspect(built.parts, names)
				inspect(built.shellParts, names)
				for name in names do
					for _, word in
						{
							"beer",
							"booze",
							"wine",
							"alcohol",
							"bottle",
							"keg",
							"barrel",
							"tavern",
							"bar",
							"blood",
							"gore",
							"wound",
						}
					do
						check(not string.find(string.lower(name), word, 1, true), name)
					end
				end
				if tier < 2 then
					for _, name in motifs[genre] do
						check(names[name], name)
					end
				end
			end
		end)
	end
	ctx.test("OT-217 unknown genre leaves the base kit unchanged", function()
		local function compare(a, b)
			if type(a) == "table" then
				for k, v in a do
					compare(v, b[k])
				end
				for k in b do
					check(a[k] ~= nil, tostring(k))
				end
			else
				eq(a, b, "base value")
			end
		end
		for tier = 0, 4 do
			compare(kit.build(tier, "Rin"), kit.build(tier, "Rin", "unknown"))
		end
	end)
end
