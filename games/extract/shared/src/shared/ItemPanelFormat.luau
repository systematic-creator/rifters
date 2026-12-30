--!strict
-- Shared presentation for grid cells, detail cards and extraction loot rows.
local ItemPanelFormat = {}

local markers: { [string]: { shape: string, glyph: string, tag: string } } = {
	common = { shape = "dot", glyph = "●", tag = "C" },
	uncommon = { shape = "diamond", glyph = "◆", tag = "U" },
	rare = { shape = "triangle", glyph = "▲", tag = "R" },
	epic = { shape = "star", glyph = "★", tag = "E" },
	legendary = { shape = "hexagon", glyph = "⬡", tag = "L" },
}

local qualities: { [string]: string } = {
	terrible = "Terrible",
	bad = "Bad",
	poor = "Poor",
	average = "Average",
	decent = "Decent",
	good = "Good",
	great = "Great",
}

-- Panels can draw the shape with primitives or use the complete text label.
function ItemPanelFormat.format(rarity: string, quality: string?)
	local marker = markers[string.lower(rarity)]
	local label = qualities[string.lower(quality or "")] or "Average"
	return {
		shape = marker.shape,
		tag = marker.tag,
		quality = label,
		text = marker.glyph .. " " .. marker.tag .. " " .. label,
	}
end

return ItemPanelFormat
