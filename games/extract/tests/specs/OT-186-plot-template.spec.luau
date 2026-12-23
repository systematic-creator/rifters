--!strict
-- OT-186 plot template schema and plot_budget validation tests.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx)
	local GAME = ctx.GAME
	local buildEnv = ctx.buildEnv
	local check = ctx.check
	local eq = ctx.eq
	local loadModule = ctx.loadModule
	local process = ctx.process
	local test = ctx.test

	local schema = loadModule(GAME .. "/shared/src/shared/PlotTemplateSchema.luau")
	local function loadBudget()
		local env = table.clone(buildEnv)
		env.process = process
		env.script =
			{ Parent = { Parent = { shared = { src = { shared = { PlotTemplateSchema = "PlotTemplateSchema" } } } } } }
		env.require = function(name: any): any
			return if name == "PlotTemplateSchema" then schema else error("unexpected require " .. tostring(name))
		end
		return loadModule(GAME .. "/tools/plot_budget.luau", env)
	end

	test("OT-186 fixture schema and budget pass", function()
		local PlotBudget = loadBudget()
		local fixture = schema.createFixtureTemplate("ot186_fixture")
		local validation = schema.validate(fixture)
		check(validation.ok, "fixture schema errors: " .. table.concat(validation.errors, "; "))
		eq(#fixture.pieces, 30, "fixture has 30 pieces")
		local summary = PlotBudget.run({ fixture })
		check(summary.ok, "fixture budget failures: " .. table.concat(summary.failures, "; "))
		eq(#summary.failures, 0, "fixture has no budget failures")
	end)

	test("OT-186 over-budget fixture reports part and plot-box failures", function()
		local PlotBudget = loadBudget()
		local overBudget = schema.createFixtureTemplate("ot186_over_budget")
		for i = 1, 6 do
			local extraParts: { schema.PrimitivePartSpec } = {}
			for p = 1, 52 do
				table.insert(extraParts, {
					name = string.format("Extra_%d_%d", i, p),
					partType = "Block",
					size = { x = 1, y = 1, z = 1 },
					offset = { x = 0, y = 0.5, z = 0 },
					material = "SmoothPlastic",
					transparency = 0,
					colorHex = "#FFFFFF",
					isLight = false,
					isEmitter = false,
				})
			end
			overBudget.pieces[i].parts = extraParts
		end
		-- Keep one part outside the 36 x 36 x 40 box after replacing the tier parts.
		overBudget.pieces[1].parts[1].offset = { x = 25, y = 1, z = 0 }
		overBudget.pieces[1].parts[1].size = { x = 4, y = 2, z = 4 }
		local summary = PlotBudget.run({ overBudget })
		check(not summary.ok, "over-budget fixture should fail")
		local joined = table.concat(summary.failures, "\n")
		check(string.find(joined, "exceeds cap 300", 1, true) ~= nil, "reports part cap breach")
		check(string.find(joined, "outside 36x36x40 plot box", 1, true) ~= nil, "reports plot-box breach")
	end)

	test("OT-186 worst-case client view math matches base_plots", function()
		local PlotBudget = loadBudget()
		local views = PlotBudget.computeWorstCaseClientViews(300, 24)
		eq(#views, 3, "phone, xbox and pc views")
		eq(views[1].deviceClass, "phone", "phone first")
		eq(views[1].worstCaseParts, 888, "phone worst case")
		eq(views[1].capParts, 900, "phone cap")
		check(views[1].passed, "phone view passes")
		eq(views[2].deviceClass, "xbox", "xbox second")
		eq(views[2].worstCaseParts, 1164, "xbox worst case")
		eq(views[2].capParts, 1200, "xbox cap")
		check(views[2].passed, "xbox view passes")
		eq(views[3].deviceClass, "pc", "pc third")
		eq(views[3].worstCaseParts, 1164, "pc worst case")
		eq(views[3].capParts, 1200, "pc cap")
		check(views[3].passed, "pc view passes")
	end)
end
