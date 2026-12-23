--!strict
-- Image ids of the uploaded art/touch-icons PNGs (Open Cloud Image assets owned by systemic_creator).
-- Set an id to nil to fall back to the text title. See art/touch-icons/README.md.
type Icon = { file: string, id: number? }

local icons: { [string]: Icon } = {
	EX_Swing = { file = "hit.png", id = 74051855286315 }, -- art/touch-icons/hit.png, uploaded 2026-12-04
	EX_Sprint = { file = "run.png", id = 122844789990383 }, -- art/touch-icons/run.png, uploaded 2026-12-04
	EX_Flashlight = { file = "light.png", id = 98773369709818 }, -- art/touch-icons/light.png, uploaded 2026-12-04
	EX_Interact = { file = "use.png", id = 95772604705294 }, -- art/touch-icons/use.png, uploaded 2026-12-04
	EX_Drop = { file = "drop.png", id = 109403785863727 }, -- art/touch-icons/drop.png, uploaded 2026-12-04
	EX_Bag = { file = "bag.png", id = 138697358296974 }, -- art/touch-icons/bag.png, uploaded 2026-12-04
}

local TouchIcons = { icons = icons }

function TouchIcons.imageFor(actionName: string): string?
	local entry = icons[actionName]
	local id = if entry then entry.id else nil
	if type(id) ~= "number" or not (id > 0 and id < math.huge and id % 1 == 0) then
		return nil
	end
	return string.format("rbxassetid://%.0f", id)
end

return TouchIcons
