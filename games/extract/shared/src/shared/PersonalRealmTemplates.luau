--!strict
-- Local studs, ground at y=0. Share OT-187's palette data so the preview and clearing agree.
local Templates = {}
type Point = { x: number, z: number }
export type Block = {
	name: string,
	x: number,
	y: number,
	z: number,
	w: number,
	h: number,
	d: number,
	color: string,
	material: string,
}

function Templates.layout(PlotState: any, palettes: any, text: any)
	local state = PlotState.decode(text)
	local realm = PlotState.RealmOf[state.theme]
	local p = palettes[realm]
	local tier = state.pocketTier
	local size = 48 + 16 * (tier - 1)
	local half = size / 2
	local parts: { Block } = {}
	local function block(
		name: string,
		x: number,
		y: number,
		z: number,
		w: number,
		h: number,
		d: number,
		color: string,
		material: string?
	)
		table.insert(parts, {
			name = name,
			x = x,
			y = y,
			z = z,
			w = w,
			h = h,
			d = d,
			color = color,
			material = material or "WoodPlanks",
		})
	end
	block("Clearing", 0, -1, 0, size, 2, size, p.ground, p.groundMaterial)
	block("Bedrock", 0, -4, 0, size - 6, 4, size - 6, p.hills, "Slate")
	block("Core", 0, -8, 0, size - 16, 4, size - 16, p.frame, "Slate")

	-- Each additional bay extends the open-front cabin by eight studs.
	local width = 24 + 8 * (tier - 1)
	block("Deck", 0, 0.25, -8, width, 0.5, 16, p.cabin)
	block("Back", 0, 6, -15.5, width, 11, 1, p.cabin)
	for bay = 1, width / 8 do
		local x = -width / 2 + 8 * bay - 4
		block("Roof", x, 12, -8, 8, 1, 19, p.roof, "Slate")
		block("Fascia", x, 11.25, 1, 8, 0.5, 1, p.frame, p.frameMaterial)
	end
	for _, sign in { -1, 1 } do
		local x = sign * (width / 2 - 0.5)
		block("Side", x, 6, -7.5, 1, 11, 15, p.cabin)
		block("Post", sign * 5, 5.75, -0.5, 1, 10.5, 1, p.frame, p.frameMaterial)
		block("Lantern", sign * 5, 8, 0.5, 1, 2, 1, p.glow, "Neon")
		block("Sill", sign * (width / 4 + 2.25), 2, -0.5, width / 2 - 6.5, 3, 1, p.frame, p.frameMaterial)
		for i = 1, tier + 1 do
			local height = 4 + 2 * i
			block("Outcrop", sign * (half - 3), height / 2, half - 12 * i, 5, height, 6, p.hills, "Slate")
		end
	end
	local stations = { stash = { x = -width / 2 + 4, z = -6 }, craft = { x = width / 2 - 4, z = -6 } }
	local s = stations.stash
	if state.stations.stash then
		block("Stash", s.x, 1.75, s.z, 5, 2.5, 3, p.frame)
		block("Lid", s.x, 3.25, s.z, 5, 0.5, 3, p.roof, "Metal")
		block("Latch", s.x, 2.75, s.z + 1.6, 0.8, 1, 0.2, p.glow, "Metal")
	end
	local c = stations.craft
	if state.stations.craft then
		for _, dx in { -2, 2 } do
			block("Leg", c.x + dx, 1.75, c.z, 1, 2.5, 3, p.frame)
		end
		block("Craft", c.x, 3.25, c.z, 6, 0.5, 3, p.cabin)
		block("Anvil", c.x, 4, c.z, 2, 1, 1, p.roof, "Metal")
	end
	local pedestals: { Point } = {}
	for i = 1, PlotState.MaxPedestals do
		local x = (i - (PlotState.MaxPedestals + 1) / 2) * 4
		table.insert(pedestals, { x = x, z = -13 })
		if i <= state.pedestals then
			block("Pedestal", x, 2, -13, 2, 3, 2, p.frame, "Marble")
			block("Cap", x, 3.75, -13, 2.5, 0.5, 2.5, p.glow, "Marble")
			local id = state.featured[i]
			if id then
				block("Trophy_" .. id, x, 5, -13, 1.5, 2, 1.5, "D4AF37", "Metal")
			end
		end
	end
	local riftZ = half - 5
	for _, sign in { -1, 1 } do
		block("Jamb", sign * 4, 5, riftZ, 1, 10, 1, p.frame, p.frameMaterial)
		block("Tear", sign * 3.25, 5, riftZ, 0.5, 10, 0.5, state.color, "Neon")
	end
	block("ReturnRift", 0, 10.5, riftZ, 9, 1, 1, p.frame, p.frameMaterial)
	block("Threshold", 0, 0.15, riftZ, 7, 0.3, 2, state.color, "Neon")
	return {
		tier = tier,
		size = size,
		realm = realm,
		palette = p,
		stations = stations,
		pedestals = pedestals,
		parts = parts,
		riftZ = riftZ,
	}
end
return Templates
