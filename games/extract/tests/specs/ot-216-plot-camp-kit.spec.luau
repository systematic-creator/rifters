--!strict
-- OT-216 frontier camp kit tests. Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx)
	local GAME = ctx.GAME
	local buildEnv = ctx.buildEnv
	local check = ctx.check
	local eq = ctx.eq
	local loadModule = ctx.loadModule
	local process = ctx.process
	local test = ctx.test

	local schema = loadModule(GAME .. "/shared/src/shared/PlotTemplateSchema.luau")
	local Kit = loadModule(GAME .. "/shared/src/shared/PlotCampKit.luau")

	local function loadBudget()
		local env = table.clone(buildEnv)
		env.process = process
		env.script = {
			Parent = {
				Parent = {
					shared = {
						src = { shared = { PlotTemplateSchema = "PlotTemplateSchema", PlotCampKit = "PlotCampKit" } },
					},
				},
			},
		}
		env.require = function(name: any): any
			if name == "PlotTemplateSchema" then
				return schema
			elseif name == "PlotCampKit" then
				return Kit
			end
			error("unexpected require " .. tostring(name))
		end
		return loadModule(GAME .. "/tools/plot_budget.luau", env)
	end

	local box = schema.PLOT_BOX
	local EPS = 1e-4

	local function extents(p: any)
		return p.offset.x - p.size.x / 2,
			p.offset.x + p.size.x / 2,
			p.offset.z - p.size.z / 2,
			p.offset.z + p.size.z / 2
	end

	test("OT-216 every kit piece is inside the plot box, tier 0 to 4, full and shell", function()
		for tier = 0, 4 do
			local kit = Kit.build(tier, "Rin")
			local all = table.clone(kit.parts)
			for _, p in ipairs(kit.shellParts) do
				table.insert(all, p)
			end
			for _, p in ipairs(all) do
				local x0, x1, z0, z1 = extents(p)
				check(x0 >= -box.widthX / 2 - EPS and x1 <= box.widthX / 2 + EPS, p.name .. " inside x")
				check(z0 >= -box.depthZ / 2 - EPS and z1 <= box.depthZ / 2 + EPS, p.name .. " inside z")
				check(
					p.offset.y - p.size.y / 2 >= -EPS and p.offset.y + p.size.y / 2 <= box.heightY + EPS,
					p.name .. " inside y"
				)
			end
		end
	end)

	test("OT-216 kit stays clear of the build area, the gate gap and the plot prompt", function()
		local half = Kit.BUILD_AREA_HALF
		for tier = 0, 4 do
			local kit = Kit.build(tier, "Rin")
			local all = table.clone(kit.parts)
			for _, p in ipairs(kit.shellParts) do
				table.insert(all, p)
			end
			for _, p in ipairs(all) do
				local x0, x1, z0, z1 = extents(p)
				local overlapsBuild = x1 > -half + EPS and x0 < half - EPS and z1 > -half + EPS and z0 < half - EPS
				check(not overlapsBuild, p.name .. " must not cover the template build area")
				-- gate gap: nothing between x -3 and 3 beyond the build area on the commons side
				local inGateX = x1 > -Kit.GATE_HALF_WIDTH + EPS and x0 < Kit.GATE_HALF_WIDTH - EPS
				check(not (inGateX and z1 > half), p.name .. " must leave the gate gap and plot prompt clear")
			end
		end
		eq(Kit.GATE_CENTER.x, 0, "prompt stays at the gate centre")
	end)

	test("OT-216 budgets: 40 full, 8 shell, 2 Neon, 0 lights, 0 transparent", function()
		for tier = 0, 4 do
			local kit = Kit.build(tier, "Rin")
			check(#kit.parts <= 40, "kit parts <= 40, got " .. #kit.parts)
			check(#kit.shellParts <= 8, "shell parts <= 8, got " .. #kit.shellParts)
			local neon, lights, trans, emitters = 0, 0, 0, 0
			for _, p in ipairs(kit.parts) do
				neon += if p.material == "Neon" then 1 else 0
				lights += if p.isLight == true then 1 else 0
				trans += if (p.transparency or 0) > 0 then 1 else 0
				emitters += if p.isEmitter == true then 1 else 0
				check(p.partType ~= nil and p.material ~= nil, p.name .. " is a primitive")
			end
			check(neon <= 2, "Neon <= 2")
			eq(lights, 0, "no lights")
			eq(trans, 0, "no transparent parts")
			eq(emitters, 0, "no emitters")
		end
	end)

	test("OT-216 tent at tier 0 and 1, cabin frame at tier 2 and up, every piece names a slot", function()
		local slots = {}
		for _, s in ipairs(Kit.SLOTS) do
			slots[s] = true
		end
		for tier = 0, 4 do
			local seen = {}
			for _, piece in ipairs(Kit.pieces(tier, "Rin")) do
				check(slots[piece.slot] == true, piece.id .. " has a valid slot")
				seen[piece.slot] = true
				if piece.slot == "shelter" then
					eq(piece.id, if tier >= 2 then "camp_cabin" else "camp_tent", "shelter at tier " .. tier)
				end
			end
			for _, s in ipairs(Kit.SLOTS) do
				check(seen[s] == true, "slot " .. s .. " present at tier " .. tier)
			end
		end
	end)

	test("OT-216 lantern is warm Neon glass with no Light; campfire has a pot and a Neon ember", function()
		local kit = Kit.build(0, "Rin")
		local glass, pot, ember
		for _, p in ipairs(kit.parts) do
			if p.name == "LanternGlass" then
				glass = p
			elseif p.name == "CookingPot" then
				pot = p
			elseif p.name == "FireEmber" then
				ember = p
			end
		end
		check(
			glass ~= nil and glass.material == "Neon" and glass.colorHex == "#FFC88C",
			"lantern glass 255,200,140 Neon"
		)
		eq(Kit.LANTERN_GLASS_RGB.r, 255, "r")
		eq(Kit.LANTERN_GLASS_RGB.g, 200, "g")
		eq(Kit.LANTERN_GLASS_RGB.b, 140, "b")
		check(pot ~= nil, "campfire has a cooking pot")
		check(ember ~= nil and ember.material == "Neon", "campfire has a Neon ember")
	end)

	test("OT-216 nothing is named or shaped as a drink container", function()
		local banned = {
			"barrel",
			"keg",
			"bottle",
			"cask",
			"jug",
			"flask",
			"mug",
			"tankard",
			"bar",
			"tavern",
			"saloon",
			"ale",
			"beer",
			"wine",
			"whiskey",
			"grog",
			"drink",
		}
		for tier = 0, 4 do
			local kit = Kit.build(tier, "Rin")
			local names = {}
			for _, piece in ipairs(kit.pieces) do
				table.insert(names, piece.id .. " " .. piece.name)
			end
			for _, p in ipairs(kit.parts) do
				table.insert(names, p.name)
				if p.partType == "Cylinder" then
					check(p.size.y <= p.size.x * 1.2, p.name .. " cylinder is a pot, not a tall bottle or keg")
				end
			end
			for _, p in ipairs(kit.shellParts) do
				table.insert(names, p.name)
			end
			for _, name in ipairs(names) do
				local lower = string.lower(name)
				for _, word in ipairs(banned) do
					check(string.find(lower, word, 1, true) == nil, name .. " must not contain " .. word)
				end
			end
		end
	end)

	test("OT-216 sign shows only the filtered owner name", function()
		for _, piece in ipairs(Kit.pieces(0, "Rin the Bold")) do
			if piece.slot == "sign" then
				eq(piece.text, "Rin the Bold", "sign text is the owner name")
			else
				eq(piece.text, nil, "only the sign carries text")
			end
		end
		eq(Kit.signText(nil), "Homestead", "missing name falls back")
		eq(Kit.signText(42), "Homestead", "non-string falls back")
		eq(Kit.signText("   "), "Homestead", "blank falls back")
		eq(Kit.signText("a\nb\tc"), "abc", "control characters stripped")
		eq(#Kit.signText(string.rep("x", 80)), 20, "long names are cut")
	end)

	test("OT-216 plot_budget counts the kit and every template still passes", function()
		local PlotBudget = loadBudget()
		local fixture = schema.createFixtureTemplate("ot216_fixture")
		local summary = PlotBudget.run({ fixture })
		check(summary.ok, "budget failures: " .. table.concat(summary.failures, "; "))
		local tier1 = summary.templates[1].tiers[1]
		local kit = Kit.build(0, nil)
		local base = 0
		for _, piece in ipairs(fixture.pieces) do
			if piece.tier <= 1 then
				base += #piece.parts
			end
		end
		eq(tier1.cumulativeParts, base + #kit.parts, "kit counted in full total")
		eq(tier1.lodShellParts, #fixture.lodShells[1].parts + #kit.shellParts, "kit counted in shell total")
		for _, t in ipairs(summary.templates[1].tiers) do
			check(t.cumulativeParts <= 300 and t.lodShellParts <= 24, "inside 300 / 24 caps")
		end
	end)
end
