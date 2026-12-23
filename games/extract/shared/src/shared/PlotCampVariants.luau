--!strict
-- Each build owns fresh descriptors. Keep the base ids, tier ranges and filtered sign text.
-- Loose descriptor types: the kit passes its own KitPieceSpec / KitPartSpec tables (with literal
-- unions and extra fields), which exact structural types would reject.
type Part = any
type Piece = any
type Make = (...any) -> any
type Variant = ({ Piece }, { Part }, Make) -> ()
local variants: { [string]: Variant } = {}

-- Use the five continuous shell spans in place of eleven wall sections.
-- The saved parts go into the gate silhouette and props.
local function prepare(
	pieces: { Piece },
	shell: { Part },
	name: string,
	material: string,
	color: string,
	accent: string
)
	local slots: { [string]: Piece } = {}
	for _, piece in pieces do
		slots[piece.slot] = piece
	end
	local fence = slots.fence
	fence.name = name
	fence.parts = {}
	for i, p in shell do
		if string.sub(p.name, 1, 9) == "ShellWall" then
			p.material = material
			p.colorHex = if i == 2 or i == 3 then accent else color
			local span = table.clone(p)
			span.name = string.sub(p.name, 6)
			-- Recess front panels so trim stands proud on both faces.
			if span.offset.z == 17.5 then
				span.size = table.clone(p.size)
				span.size.z = 0.8
				span.offset = table.clone(p.offset)
			end
			table.insert(fence.parts, span)
		end
	end
	return slots
end

variants.horror = function(pieces, shell, make)
	local s = prepare(pieces, shell, "Picket fence", "WoodPlanks", "#68726E", "#515E5B")
	for _, p in s.fence.parts do
		p.size.y = 3
		p.offset.y = 1.5
	end
	for i, x in { -6, -4, 4, 6 } do
		local h = if i % 2 == 0 then 4 else 4.5
		table.insert(s.fence.parts, make("Picket" .. i, "Block", 0.8, h, 0.4, x, h / 2, 17.8, "Wood", "#B6B9A6"))
		table.insert(s.fence.parts, make("PicketTip" .. i, "Wedge", 0.8, 0.6, 0.4, x, h + 0.3, 17.8, "Wood", "#B6B9A6"))
	end
	s.lantern.name = "Porch lantern"
	table.insert(s.lantern.parts, make("PorchHood", "Wedge", 1, 0.5, 1, 14.1, 5.25, 15, "Metal", "#363C42"))
	s.sign.name = "Crooked sign"
	s.sign.parts[2].offset.x = -5
	s.sign.parts[2].partType = "Wedge"
end

variants.western = function(pieces, shell, make)
	local s = prepare(pieces, shell, "Adobe and plank palisade", "Sandstone", "#C68A5D", "#BA7954")
	for i, x in { -10.75, 10.75 } do
		table.insert(
			s.fence.parts,
			make("PlankRail" .. i, "Block", 14.5, 0.8, 1, x, 5.4, 17.5, "WoodPlanks", "#79472B")
		)
	end
	-- Carved ranch emblem, with a narrow muzzle and swept horns.
	table.insert(s.sign.parts, make("CattleSkull", "Wedge", 1.2, 1.3, 0.5, -5.5, 4.55, 16, "Wood", "#F4E0AF"))
	table.insert(s.sign.parts, make("Muzzle", "Block", 0.55, 0.5, 0.5, -5.5, 4.1, 16, "Wood", "#F4E0AF"))
	for i, x in { -6.5, -4.5 } do
		table.insert(s.sign.parts, make("Horn" .. i, "Wedge", 1, 0.6, 0.4, x, 5, 16.2, "Wood", "#E5C889"))
	end
	s.storage.name = "Water trough"
	s.storage.parts = {
		make("Trough", "Block", 3.6, 1.2, 1.8, -15, 0.6, 15, "WoodPlanks", "#845438"),
		make("Water", "Block", 3.2, 0.08, 1.4, -15, 1.24, 15, "Glass", "#679EA8"),
	}
end

variants.postapoc = function(pieces, shell, make)
	local s = prepare(pieces, shell, "Sheet-metal fence", "CorrodedMetal", "#757D82", "#935C40")
	for i, x in { -15, -9, -4, 4, 9, 15 } do
		table.insert(s.fence.parts, make("SheetSeam" .. i, "Block", 0.3, 5.4, 1.1, x, 2.7, 17.45, "Metal", "#454C53"))
	end
	s.fire.name = "Steel fuel drum fire pit"
	-- Roblox cylinders run along X. Lay the drum on steel supports.
	s.fire.parts = {
		make("SteelSupport", "Block", 1.6, 0.4, 1.4, 15, 0.2, -15, "Metal", "#393D42"),
		make("FuelDrum", "Cylinder", 2, 1.6, 1.6, 15, 1.1, -15, "CorrodedMetal", "#874733"),
		make("FireOpening", "Block", 1.6, 0.2, 1, 15, 1.85, -15, "Metal", "#25292C"),
		make("FireEmber", "Block", 1.3, 0.1, 0.7, 15, 2, -15, "Neon", "#FF8A3C"),
	}
	local tent = s.shelter.id == "camp_tent"
	s.shelter.name = if tent then "Tarp tent" else "Tarp-roof cabin"
	local roof = s.shelter.parts[if tent then 2 else 3]
	roof.name = "Tarp"
	roof.material = "Fabric"
	roof.colorHex = "#456763"
	shell[6].colorHex = roof.colorHex
end

variants.cartoon = function(pieces, shell, make)
	local s = prepare(pieces, shell, "Candy-striped fence", "WoodPlanks", "#FFF1CE", "#ED4865")
	for i, x in { -16, -13, -10, -7, -4, 4, 7, 10, 13, 16 } do
		table.insert(s.fence.parts, make("CandyStripe" .. i, "Block", 1.4, 5.2, 1.1, x, 2.6, 17.45, "Wood", "#ED4865"))
	end
	s.sign.name = "Oversized mallet sign"
	s.sign.parts[2] = make("MalletHead", "Cylinder", 4, 2, 2, -5.5, 3.5, 15.9, "SmoothPlastic", "#FFAE32")
	s.sign.parts[1].colorHex = "#654ABD"
	local tent = s.shelter.id == "camp_tent"
	s.shelter.name = if tent then "Bouncy tent" else "Bubble cabin"
	local roof = s.shelter.parts[if tent then 2 else 3]
	roof.partType = "Ball"
	roof.colorHex = "#22BFD0"
	shell[6].colorHex = roof.colorHex
end

variants.fantasy = function(pieces, shell, make)
	local s = prepare(pieces, shell, "Living-branch fence", "Wood", "#574433", "#47372B")
	for i, x in { -5, 5 } do
		table.insert(s.fence.parts, make("Branch" .. i, "Wedge", 1, 2, 1, x, 6, 17.5, "Wood", "#634F36"))
		table.insert(s.fence.parts, make("Leaves" .. i, "Ball", 2, 1.6, 1, x, 7, 17.5, "Grass", "#417254"))
	end
	s.fire.name = "Rune-stone fire ring"
	for i = 1, 4 do
		local stone = s.fire.parts[i]
		stone.name = "RuneStone" .. i
		stone.size.y = 1.3
		stone.offset.y = 0.65
		table.insert(
			s.fire.parts,
			make("Rune" .. i, "Wedge", 0.35, 0.55, 0.1, stone.offset.x, 0.8, stone.offset.z + 0.43, "Marble", "#D5C386")
		)
	end
	s.sign.name = "Banner"
	s.sign.parts[2] = make("Banner", "Block", 2.6, 2.8, 0.15, -5.5, 2.5, 16.25, "Fabric", "#44356E")
	table.insert(s.sign.parts, make("BannerRod", "Block", 3, 0.2, 0.3, -5.5, 4, 16.2, "Metal", "#CFAC61"))
end

return table.freeze(variants)
