--!strict

local PlotTemplateSchema = if script ~= nil
	then require(script.Parent.Parent.shared.src.shared.PlotTemplateSchema)
	else require("../shared/src/shared/PlotTemplateSchema")
-- OT-216: the camp kit counts in every template's full and shell totals. Optional so a loader that only
-- provides the schema (older specs) still works.
local okKit, PlotCampKit: any = pcall(function(): any
	return if script ~= nil
		then require(script.Parent.Parent.shared.src.shared.PlotCampKit)
		else require("../shared/src/shared/PlotCampKit")
end)
if not okKit then
	PlotCampKit = nil
end
local process: any = if script == nil then require("@lune/process") else nil

export type TierBudgetReport = {
	tier: number,
	cumulativeParts: number,
	lodShellParts: number,
	neonParts: number,
	transparentParts: number,
	lightCount: number,
	emitterCount: number,
	outOfBoundsCount: number,
	passed: boolean,
	violations: { string },
}

export type DeviceWorstCaseReport = {
	deviceClass: "phone" | "xbox" | "pc",
	fullDetailPlots: number,
	lodShellPlots: number,
	worstCaseParts: number,
	capParts: number,
	passed: boolean,
}

export type TemplateBudgetReport = {
	templateId: string,
	passed: boolean,
	tiers: { TierBudgetReport },
	worstCaseViews: { DeviceWorstCaseReport },
}

export type BudgetSummary = {
	ok: boolean,
	templates: { TemplateBudgetReport },
	failures: { string },
}

local PlotBudget = {}

PlotBudget.CAPS = {
	maxPartsPerPlot = 300,
	maxLodShellParts = 24,
	maxNeonParts = 8,
	maxTransparentParts = 6,
	maxLights = 0,
	maxEmittersOwnPlot = 1,
	worstCasePhoneParts = 900,
	worstCaseXboxParts = 1200,
	worstCasePcParts = 1200,
	totalPlotSlots = 14,
}

local function isPartInsidePlotBox(part: PlotTemplateSchema.PrimitivePartSpec): boolean
	local halfW = PlotTemplateSchema.PLOT_BOX.widthX * 0.5
	local maxY = PlotTemplateSchema.PLOT_BOX.heightY
	local halfD = PlotTemplateSchema.PLOT_BOX.depthZ * 0.5

	local rx = math.abs(part.offset.x) + (part.size.x * 0.5)
	local ryTop = part.offset.y + (part.size.y * 0.5)
	local ryBottom = part.offset.y - (part.size.y * 0.5)
	local rz = math.abs(part.offset.z) + (part.size.z * 0.5)

	if rx > halfW + 1e-4 then
		return false
	end
	if rz > halfD + 1e-4 then
		return false
	end
	if ryTop > maxY + 1e-4 or ryBottom < -1e-4 then
		return false
	end
	return true
end

function PlotBudget.computeWorstCaseClientViews(
	maxFullPlotParts: number,
	maxLodShellParts: number
): { DeviceWorstCaseReport }
	-- From base_plots.md section 2.1:
	-- Own plot always full detail (1 plot), plus:
	--   phone: 1 other full detail + 12 LOD shells = 300 + 300 + 12 * 24 = 888 (cap 900)
	--   xbox/pc: 2 other full detail + 11 LOD shells = 300 + 600 + 11 * 24 = 1164 (cap 1200)
	local phoneParts = maxFullPlotParts + maxFullPlotParts + (12 * maxLodShellParts)
	local xboxParts = maxFullPlotParts + (2 * maxFullPlotParts) + (11 * maxLodShellParts)
	local pcParts = maxFullPlotParts + (2 * maxFullPlotParts) + (11 * maxLodShellParts)

	return {
		{
			deviceClass = "phone",
			fullDetailPlots = 2,
			lodShellPlots = 12,
			worstCaseParts = phoneParts,
			capParts = PlotBudget.CAPS.worstCasePhoneParts,
			passed = phoneParts <= PlotBudget.CAPS.worstCasePhoneParts,
		},
		{
			deviceClass = "xbox",
			fullDetailPlots = 3,
			lodShellPlots = 11,
			worstCaseParts = xboxParts,
			capParts = PlotBudget.CAPS.worstCaseXboxParts,
			passed = xboxParts <= PlotBudget.CAPS.worstCaseXboxParts,
		},
		{
			deviceClass = "pc",
			fullDetailPlots = 3,
			lodShellPlots = 11,
			worstCaseParts = pcParts,
			capParts = PlotBudget.CAPS.worstCasePcParts,
			passed = pcParts <= PlotBudget.CAPS.worstCasePcParts,
		},
	}
end

function PlotBudget.evaluateTemplate(template: PlotTemplateSchema.PlotTemplateSpec): TemplateBudgetReport
	local tierReports: { TierBudgetReport } = {}
	local templatePassed = true
	local maxShellAcrossTiers = 0

	for tier = 1, PlotTemplateSchema.TIER_COUNT do
		local cumulativeParts = 0
		local neonParts = 0
		local transparentParts = 0
		local lightCount = 0
		local emitterCount = 0
		local outOfBoundsCount = 0
		local violations: { string } = {}

		for _, piece in ipairs(template.pieces) do
			if piece.tier <= tier then
				for _, part in ipairs(piece.parts) do
					cumulativeParts += 1
					if part.material == "Neon" then
						neonParts += 1
					end
					if (part.transparency or 0) > 0 then
						transparentParts += 1
					end
					if part.isLight == true then
						lightCount += 1
					end
					if part.isEmitter == true then
						emitterCount += 1
					end
					if not isPartInsidePlotBox(part) then
						outOfBoundsCount += 1
					end
				end
			end
		end

		local kitShellParts: { any } = {}
		if PlotCampKit ~= nil then
			local kit = PlotCampKit.build(tier - 1, nil)
			for _, part in ipairs(kit.parts) do
				cumulativeParts += 1
				if part.material == "Neon" then
					neonParts += 1
				end
				if (part.transparency or 0) > 0 then
					transparentParts += 1
				end
				if part.isLight == true then
					lightCount += 1
				end
				if part.isEmitter == true then
					emitterCount += 1
				end
				if not isPartInsidePlotBox(part) then
					outOfBoundsCount += 1
				end
			end
			kitShellParts = kit.shellParts
		end

		local shell = template.lodShells[tier]
		local lodShellParts = (if shell and shell.parts then #shell.parts else 0) + #kitShellParts
		if lodShellParts > maxShellAcrossTiers then
			maxShellAcrossTiers = lodShellParts
		end

		if shell and shell.parts then
			for _, part in ipairs(shell.parts) do
				if part.isLight == true then
					lightCount += 1
				end
				if part.isEmitter == true then
					emitterCount += 1
				end
				if not isPartInsidePlotBox(part) then
					outOfBoundsCount += 1
				end
			end
		end

		for _, part in ipairs(kitShellParts) do
			if part.isLight == true then
				lightCount += 1
			end
			if part.isEmitter == true then
				emitterCount += 1
			end
			if not isPartInsidePlotBox(part) then
				outOfBoundsCount += 1
			end
		end

		if cumulativeParts > PlotBudget.CAPS.maxPartsPerPlot then
			table.insert(
				violations,
				string.format(
					"[%s T%d] parts %d exceeds cap %d",
					template.id,
					tier,
					cumulativeParts,
					PlotBudget.CAPS.maxPartsPerPlot
				)
			)
		end

		if lodShellParts > PlotBudget.CAPS.maxLodShellParts then
			table.insert(
				violations,
				string.format(
					"[%s T%d] LOD shell parts %d exceeds cap %d",
					template.id,
					tier,
					lodShellParts,
					PlotBudget.CAPS.maxLodShellParts
				)
			)
		end

		if neonParts > PlotBudget.CAPS.maxNeonParts then
			table.insert(
				violations,
				string.format(
					"[%s T%d] Neon parts %d exceeds cap %d",
					template.id,
					tier,
					neonParts,
					PlotBudget.CAPS.maxNeonParts
				)
			)
		end

		if transparentParts > PlotBudget.CAPS.maxTransparentParts then
			table.insert(
				violations,
				string.format(
					"[%s T%d] transparent parts %d exceeds cap %d",
					template.id,
					tier,
					transparentParts,
					PlotBudget.CAPS.maxTransparentParts
				)
			)
		end

		if lightCount > PlotBudget.CAPS.maxLights then
			table.insert(
				violations,
				string.format(
					"[%s T%d] light count %d exceeds cap %d",
					template.id,
					tier,
					lightCount,
					PlotBudget.CAPS.maxLights
				)
			)
		end

		if emitterCount > PlotBudget.CAPS.maxEmittersOwnPlot then
			table.insert(
				violations,
				string.format(
					"[%s T%d] emitter count %d exceeds cap %d",
					template.id,
					tier,
					emitterCount,
					PlotBudget.CAPS.maxEmittersOwnPlot
				)
			)
		end

		if outOfBoundsCount > 0 then
			table.insert(
				violations,
				string.format("[%s T%d] %d part(s) outside 36x36x40 plot box", template.id, tier, outOfBoundsCount)
			)
		end

		local tierPassed = #violations == 0
		if not tierPassed then
			templatePassed = false
		end

		table.insert(tierReports, {
			tier = tier,
			cumulativeParts = cumulativeParts,
			lodShellParts = lodShellParts,
			neonParts = neonParts,
			transparentParts = transparentParts,
			lightCount = lightCount,
			emitterCount = emitterCount,
			outOfBoundsCount = outOfBoundsCount,
			passed = tierPassed,
			violations = violations,
		})
	end

	local worstCaseViews = PlotBudget.computeWorstCaseClientViews(PlotBudget.CAPS.maxPartsPerPlot, maxShellAcrossTiers)

	for _, view in ipairs(worstCaseViews) do
		if not view.passed then
			templatePassed = false
		end
	end

	return {
		templateId = template.id,
		passed = templatePassed,
		tiers = tierReports,
		worstCaseViews = worstCaseViews,
	}
end

function PlotBudget.run(templates: { PlotTemplateSchema.PlotTemplateSpec }?): BudgetSummary
	local list = templates or { PlotTemplateSchema.createFixtureTemplate() }
	local reports: { TemplateBudgetReport } = {}
	local allFailures: { string } = {}

	for _, tpl in ipairs(list) do
		local schemaCheck = PlotTemplateSchema.validate(tpl)
		if not schemaCheck.ok then
			for _, err in ipairs(schemaCheck.errors) do
				table.insert(allFailures, string.format("[%s] schema error: %s", tostring(tpl.id), err))
			end
		end

		local report = PlotBudget.evaluateTemplate(tpl)
		table.insert(reports, report)
		for _, tierReport in ipairs(report.tiers) do
			for _, v in ipairs(tierReport.violations) do
				table.insert(allFailures, v)
			end
		end
		for _, view in ipairs(report.worstCaseViews) do
			if not view.passed then
				table.insert(
					allFailures,
					string.format(
						"[%s] worst-case %s view %d parts exceeds cap %d",
						tpl.id,
						view.deviceClass,
						view.worstCaseParts,
						view.capParts
					)
				)
			end
		end
	end

	return {
		ok = #allFailures == 0,
		templates = reports,
		failures = allFailures,
	}
end

local function formatSummary(summary: BudgetSummary): string
	local lines: { string } = {}
	for _, tplReport in ipairs(summary.templates) do
		table.insert(
			lines,
			string.format("Template %s: %s", tplReport.templateId, if tplReport.passed then "PASS" else "FAIL")
		)
		for _, tierReport in ipairs(tplReport.tiers) do
			table.insert(
				lines,
				string.format(
					"  Tier %d: parts=%d/%d shell=%d/%d neon=%d/%d transp=%d/%d lights=%d oob=%d",
					tierReport.tier,
					tierReport.cumulativeParts,
					PlotBudget.CAPS.maxPartsPerPlot,
					tierReport.lodShellParts,
					PlotBudget.CAPS.maxLodShellParts,
					tierReport.neonParts,
					PlotBudget.CAPS.maxNeonParts,
					tierReport.transparentParts,
					PlotBudget.CAPS.maxTransparentParts,
					tierReport.lightCount,
					tierReport.outOfBoundsCount
				)
			)
		end
		for _, view in ipairs(tplReport.worstCaseViews) do
			table.insert(
				lines,
				string.format(
					"  Worst-case %s (%d full + %d shell): %d / %d",
					view.deviceClass,
					view.fullDetailPlots,
					view.lodShellPlots,
					view.worstCaseParts,
					view.capParts
				)
			)
		end
	end

	if not summary.ok then
		table.insert(lines, "Failures:")
		for _, failure in ipairs(summary.failures) do
			table.insert(lines, "  - " .. failure)
		end
	end

	return table.concat(lines, "\n")
end

-- CLI entry point when executed directly via Lune
local args = (if process and process.args then process.args else {}) :: { string }
local isCliMode = false
for _, arg in ipairs(args) do
	if arg == "--cli" or arg == "--check" then
		isCliMode = true
	end
end

if isCliMode then
	local summary = PlotBudget.run()
	print(formatSummary(summary))
	if not summary.ok and process and process.exit then
		process.exit(1)
	end
end

PlotBudget.formatSummary = formatSummary

return PlotBudget
