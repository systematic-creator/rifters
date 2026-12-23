--!strict

export type Vec3Spec = {
	x: number,
	y: number,
	z: number,
}

export type PrimitivePartSpec = {
	name: string,
	partType: "Block" | "Wedge" | "CornerWedge" | "Cylinder" | "Ball",
	size: Vec3Spec,
	offset: Vec3Spec,
	material: string?,
	transparency: number?,
	colorHex: string?,
	isLight: boolean?,
	isEmitter: boolean?,
}

export type PieceCostSpec = {
	coins: number,
	components: number,
}

export type PlotPieceSpec = {
	id: string,
	name: string,
	tier: number,
	indexInTier: number,
	cost: PieceCostSpec,
	parts: { PrimitivePartSpec },
}

export type DecorSocketSpec = {
	id: string,
	tier: number,
	offset: Vec3Spec,
	maxParts: number,
}

export type LodShellSpec = {
	tier: number,
	parts: { PrimitivePartSpec },
}

export type PlotTemplateSpec = {
	id: string,
	genre: string,
	displayName: string,
	isAdvanced: boolean,
	pieces: { PlotPieceSpec },
	lodShells: { [number]: LodShellSpec },
	decorSockets: { DecorSocketSpec },
}

export type ValidationResult = {
	ok: boolean,
	errors: { string },
}

local PlotTemplateSchema = {}

PlotTemplateSchema.PLOT_BOX = {
	widthX = 36,
	heightY = 40,
	depthZ = 36,
}

PlotTemplateSchema.TIER_COUNT = 5
PlotTemplateSchema.PIECES_PER_TIER = 6
PlotTemplateSchema.TOTAL_PIECES = PlotTemplateSchema.TIER_COUNT * PlotTemplateSchema.PIECES_PER_TIER

local VALID_PART_TYPES: { [string]: boolean } = {
	Block = true,
	Wedge = true,
	CornerWedge = true,
	Cylinder = true,
	Ball = true,
}

local function isFiniteNumber(v: unknown): boolean
	return type(v) == "number" and v == v and v > -math.huge and v < math.huge
end

local function validateVec3(v: unknown, label: string, errors: { string })
	if type(v) ~= "table" then
		table.insert(errors, string.format("%s must be a table", label))
		return
	end
	local tbl = v :: { [string]: unknown }
	if not isFiniteNumber(tbl.x) or not isFiniteNumber(tbl.y) or not isFiniteNumber(tbl.z) then
		table.insert(errors, string.format("%s must have finite numeric x, y, z", label))
	end
end

local function validatePrimitivePart(part: unknown, label: string, errors: { string })
	if type(part) ~= "table" then
		table.insert(errors, string.format("%s must be a primitive part spec table", label))
		return
	end
	local p = part :: { [string]: unknown }
	if type(p.name) ~= "string" or #p.name == 0 then
		table.insert(errors, string.format("%s.name must be a non-empty string", label))
	end
	if type(p.partType) ~= "string" or not VALID_PART_TYPES[p.partType] then
		table.insert(errors, string.format("%s.partType is invalid: %s", label, tostring(p.partType)))
	end
	validateVec3(p.size, string.format("%s.size", label), errors)
	validateVec3(p.offset, string.format("%s.offset", label), errors)

	if type(p.size) == "table" then
		local sz = p.size :: { [string]: number }
		if isFiniteNumber(sz.x) and sz.x <= 0 then
			table.insert(errors, string.format("%s.size.x must be > 0", label))
		end
		if isFiniteNumber(sz.y) and sz.y <= 0 then
			table.insert(errors, string.format("%s.size.y must be > 0", label))
		end
		if isFiniteNumber(sz.z) and sz.z <= 0 then
			table.insert(errors, string.format("%s.size.z must be > 0", label))
		end
	end

	if p.transparency ~= nil then
		if not isFiniteNumber(p.transparency) then
			table.insert(errors, string.format("%s.transparency must be a number", label))
		else
			local tr = p.transparency :: number
			if tr < 0 or tr > 1 then
				table.insert(errors, string.format("%s.transparency must be between 0 and 1", label))
			end
		end
	end

	if p.material ~= nil and type(p.material) ~= "string" then
		table.insert(errors, string.format("%s.material must be a string", label))
	end

	if p.colorHex ~= nil and type(p.colorHex) ~= "string" then
		table.insert(errors, string.format("%s.colorHex must be a string", label))
	end

	if p.isLight ~= nil and type(p.isLight) ~= "boolean" then
		table.insert(errors, string.format("%s.isLight must be a boolean", label))
	end

	if p.isEmitter ~= nil and type(p.isEmitter) ~= "boolean" then
		table.insert(errors, string.format("%s.isEmitter must be a boolean", label))
	end
end

function PlotTemplateSchema.validate(template: unknown): ValidationResult
	local errors: { string } = {}
	if type(template) ~= "table" then
		return {
			ok = false,
			errors = { "Template must be a table" },
		}
	end

	local t = template :: { [string]: unknown }
	if type(t.id) ~= "string" or #t.id == 0 then
		table.insert(errors, "Template.id must be a non-empty string")
	end
	if type(t.genre) ~= "string" or #t.genre == 0 then
		table.insert(errors, "Template.genre must be a non-empty string")
	end
	if type(t.displayName) ~= "string" or #t.displayName == 0 then
		table.insert(errors, "Template.displayName must be a non-empty string")
	end
	if type(t.isAdvanced) ~= "boolean" then
		table.insert(errors, "Template.isAdvanced must be a boolean")
	end

	if type(t.pieces) ~= "table" then
		table.insert(errors, "Template.pieces must be a table")
	else
		local pieces = t.pieces :: { unknown }
		if #pieces ~= PlotTemplateSchema.TOTAL_PIECES then
			table.insert(
				errors,
				string.format(
					"Template.pieces must contain exactly %d pieces (5 tiers x 6), got %d",
					PlotTemplateSchema.TOTAL_PIECES,
					#pieces
				)
			)
		end

		local tierCounts: { [number]: number } = { 0, 0, 0, 0, 0 }
		for idx, piece in ipairs(pieces) do
			local label = string.format("Template.pieces[%d]", idx)
			if type(piece) ~= "table" then
				table.insert(errors, string.format("%s must be a table", label))
			else
				local p = piece :: { [string]: unknown }
				if type(p.id) ~= "string" or #p.id == 0 then
					table.insert(errors, string.format("%s.id must be a non-empty string", label))
				end
				if type(p.name) ~= "string" or #p.name == 0 then
					table.insert(errors, string.format("%s.name must be a non-empty string", label))
				end

				local tierNum = p.tier
				if
					type(tierNum) ~= "number"
					or tierNum < 1
					or tierNum > PlotTemplateSchema.TIER_COUNT
					or tierNum % 1 ~= 0
				then
					table.insert(
						errors,
						string.format(
							"%s.tier must be an integer between 1 and %d",
							label,
							PlotTemplateSchema.TIER_COUNT
						)
					)
				else
					tierCounts[tierNum] = (tierCounts[tierNum] or 0) + 1
				end

				local idxInTier = p.indexInTier
				if
					type(idxInTier) ~= "number"
					or idxInTier < 1
					or idxInTier > PlotTemplateSchema.PIECES_PER_TIER
					or idxInTier % 1 ~= 0
				then
					table.insert(
						errors,
						string.format(
							"%s.indexInTier must be an integer between 1 and %d",
							label,
							PlotTemplateSchema.PIECES_PER_TIER
						)
					)
				end

				if type(p.cost) ~= "table" then
					table.insert(errors, string.format("%s.cost must be a table", label))
				else
					local cost = p.cost :: { [string]: unknown }
					if not isFiniteNumber(cost.coins) or (cost.coins :: number) < 0 then
						table.insert(errors, string.format("%s.cost.coins must be a non-negative number", label))
					end
					if not isFiniteNumber(cost.components) or (cost.components :: number) < 0 then
						table.insert(errors, string.format("%s.cost.components must be a non-negative number", label))
					end
				end

				if type(p.parts) ~= "table" then
					table.insert(errors, string.format("%s.parts must be an array", label))
				else
					for partIdx, partSpec in ipairs(p.parts :: { unknown }) do
						validatePrimitivePart(partSpec, string.format("%s.parts[%d]", label, partIdx), errors)
					end
				end
			end
		end

		for tier = 1, PlotTemplateSchema.TIER_COUNT do
			if tierCounts[tier] ~= PlotTemplateSchema.PIECES_PER_TIER then
				table.insert(
					errors,
					string.format(
						"Tier %d must have exactly %d pieces, got %d",
						tier,
						PlotTemplateSchema.PIECES_PER_TIER,
						tierCounts[tier] or 0
					)
				)
			end
		end
	end

	if type(t.lodShells) ~= "table" then
		table.insert(errors, "Template.lodShells must be a table indexed by tier 1..5")
	else
		local shells = t.lodShells :: { [number]: unknown }
		for tier = 1, PlotTemplateSchema.TIER_COUNT do
			local shell = shells[tier]
			if type(shell) ~= "table" then
				table.insert(errors, string.format("Template.lodShells[%d] must be a table", tier))
			else
				local s = shell :: { [string]: unknown }
				if type(s.parts) ~= "table" then
					table.insert(errors, string.format("Template.lodShells[%d].parts must be an array", tier))
				else
					for partIdx, partSpec in ipairs(s.parts :: { unknown }) do
						validatePrimitivePart(
							partSpec,
							string.format("Template.lodShells[%d].parts[%d]", tier, partIdx),
							errors
						)
					end
				end
			end
		end
	end

	if type(t.decorSockets) ~= "table" then
		table.insert(errors, "Template.decorSockets must be an array")
	else
		for sockIdx, sock in ipairs(t.decorSockets :: { unknown }) do
			local label = string.format("Template.decorSockets[%d]", sockIdx)
			if type(sock) ~= "table" then
				table.insert(errors, string.format("%s must be a table", label))
			else
				local s = sock :: { [string]: unknown }
				if type(s.id) ~= "string" or #s.id == 0 then
					table.insert(errors, string.format("%s.id must be a non-empty string", label))
				end
				if
					type(s.tier) ~= "number"
					or s.tier < 1
					or s.tier > PlotTemplateSchema.TIER_COUNT
					or s.tier % 1 ~= 0
				then
					table.insert(errors, string.format("%s.tier must be an integer 1..5", label))
				end
				validateVec3(s.offset, string.format("%s.offset", label), errors)
				if not isFiniteNumber(s.maxParts) or (s.maxParts :: number) <= 0 or (s.maxParts :: number) > 12 then
					table.insert(errors, string.format("%s.maxParts must be in range 1..12", label))
				end
			end
		end
	end

	return {
		ok = #errors == 0,
		errors = errors,
	}
end

local function makeBlock(
	name: string,
	sx: number,
	sy: number,
	sz: number,
	ox: number,
	oy: number,
	oz: number,
	material: string?,
	transparency: number?,
	colorHex: string?
): PrimitivePartSpec
	return {
		name = name,
		partType = "Block",
		size = { x = sx, y = sy, z = sz },
		offset = { x = ox, y = oy, z = oz },
		material = material or "WoodPlanks",
		transparency = transparency or 0,
		colorHex = colorHex or "#8B5A2B",
		isLight = false,
		isEmitter = false,
	}
end

local function buildFixturePieces(): { PlotPieceSpec }
	local pieces: { PlotPieceSpec } = {}
	local tierConfigs = {
		{
			tier = 1,
			coins = 350,
			components = 15,
			partsPerPiece = 4,
			yBase = 0.5,
			material = "WoodPlanks",
			color = "#8B5A2B",
		},
		{
			tier = 2,
			coins = 900,
			components = 30,
			partsPerPiece = 5,
			yBase = 1.5,
			material = "Cobblestone",
			color = "#7A746E",
		},
		{
			tier = 3,
			coins = 2200,
			components = 45,
			partsPerPiece = 6,
			yBase = 2.5,
			material = "Metal",
			color = "#6D7A82",
		},
		{
			tier = 4,
			coins = 4500,
			components = 60,
			partsPerPiece = 6,
			yBase = 3.5,
			material = "WoodPlanks",
			color = "#9C6B3B",
		},
		{
			tier = 5,
			coins = 7050,
			components = 75,
			partsPerPiece = 7,
			yBase = 4.5,
			material = "Neon",
			color = "#F5C26B",
		},
	}

	for _, cfg in ipairs(tierConfigs) do
		for idxInTier = 1, PlotTemplateSchema.PIECES_PER_TIER do
			local parts: { PrimitivePartSpec } = {}
			for pIdx = 1, cfg.partsPerPiece do
				local mat = cfg.material
				local tr = 0
				-- Keep Neon <= 8 and transparent <= 6 across the full 30-piece template
				if cfg.tier == 5 and idxInTier == 1 and pIdx <= 2 then
					mat = "Neon"
				else
					mat = if cfg.material == "Neon" then "WoodPlanks" else cfg.material
				end
				if cfg.tier == 3 and idxInTier == 1 and pIdx <= 2 then
					tr = 0.4
				end

				local xPos = -10 + ((idxInTier - 1) * 4) + ((pIdx - 1) * 0.4)
				local zPos = -10 + ((pIdx - 1) * 3.5)
				table.insert(
					parts,
					makeBlock(
						string.format("T%d_P%d_Part%d", cfg.tier, idxInTier, pIdx),
						2.5,
						1.0,
						2.5,
						xPos,
						cfg.yBase + (pIdx - 1) * 0.6,
						zPos,
						mat,
						tr,
						cfg.color
					)
				)
			end

			table.insert(pieces, {
				id = string.format("fixture_t%d_p%d", cfg.tier, idxInTier),
				name = string.format("Tier %d Piece %d", cfg.tier, idxInTier),
				tier = cfg.tier,
				indexInTier = idxInTier,
				cost = {
					coins = cfg.coins,
					components = cfg.components,
				},
				parts = parts,
			})
		end
	end

	return pieces
end

local function buildFixtureLodShells(): { [number]: LodShellSpec }
	local shells: { [number]: LodShellSpec } = {}
	for tier = 1, PlotTemplateSchema.TIER_COUNT do
		local shellParts: { PrimitivePartSpec } = {}
		local count = math.min(4 + tier * 2, 16)
		for i = 1, count do
			table.insert(
				shellParts,
				makeBlock(
					string.format("LodShell_T%d_%d", tier, i),
					6.0,
					2.0 + tier * 1.2,
					6.0,
					-8 + ((i - 1) % 3) * 8,
					1.0 + tier * 0.6,
					-6 + math.floor((i - 1) / 3) * 5,
					"SmoothPlastic",
					0,
					"#7A6A58"
				)
			)
		end
		shells[tier] = {
			tier = tier,
			parts = shellParts,
		}
	end
	return shells
end

local function buildFixtureDecorSockets(): { DecorSocketSpec }
	local sockets: { DecorSocketSpec } = {}
	local socketCountsByTier = { 2, 2, 2, 3, 3 } -- total 12 sockets
	for tier = 1, PlotTemplateSchema.TIER_COUNT do
		local count = socketCountsByTier[tier]
		for i = 1, count do
			table.insert(sockets, {
				id = string.format("socket_t%d_%d", tier, i),
				tier = tier,
				offset = {
					x = -12 + i * 6,
					y = 0.5,
					z = -12 + tier * 4,
				},
				maxParts = 12,
			})
		end
	end
	return sockets
end

function PlotTemplateSchema.createFixtureTemplate(templateId: string?): PlotTemplateSpec
	return {
		id = templateId or "frontier_homestead_fixture",
		genre = "western",
		displayName = "Frontier Homestead (Fixture)",
		isAdvanced = false,
		pieces = buildFixturePieces(),
		lodShells = buildFixtureLodShells(),
		decorSockets = buildFixtureDecorSockets(),
	}
end

return PlotTemplateSchema
