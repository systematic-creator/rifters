--!strict

export type Cosmetic = {
	id: string,
	name: string,
	faction: string,
	kind: "beam",
	color: { number },
}

local list: { Cosmetic } = {
	{ id = "beam_amber", name = "Lantern Amber", faction = "horror", kind = "beam", color = { 255, 190, 95 } },
	{ id = "beam_moonsilver", name = "Moonsilver", faction = "fantasy", kind = "beam", color = { 200, 220, 255 } },
	{ id = "beam_ion", name = "Ion Cyan", faction = "scifi", kind = "beam", color = { 110, 230, 255 } },
	{ id = "beam_bubblegum", name = "Bubblegum", faction = "cartoon", kind = "beam", color = { 255, 140, 200 } },
	{ id = "beam_ember", name = "Ember Orange", faction = "postapoc", kind = "beam", color = { 255, 140, 60 } },
	{ id = "beam_minelamp", name = "Mine-Lamp Gold", faction = "western", kind = "beam", color = { 255, 215, 120 } },
	{ id = "beam_magenta", name = "Neon Magenta", faction = "cyberpunk", kind = "beam", color = { 255, 70, 220 } },
}

local byId: { [string]: Cosmetic } = {}
for _, cosmetic in list do
	byId[cosmetic.id] = cosmetic
end

local Cosmetics = {
	List = list,
	defaultBeam = { 255, 244, 205 },
}

function Cosmetics.get(id: string): Cosmetic?
	return byId[id]
end

function Cosmetics.isCosmetic(id: any): boolean
	return type(id) == "string" and byId[id] ~= nil
end

return Cosmetics
