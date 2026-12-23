--!strict
-- Lootable container types (owner playtest t57u: "houses and other shelters need ... lootable
-- containers"). Pure data, read by the server (Containers.luau), map_budget and the tests.
--
-- A container wraps one of the map's EX_LootSpawn spots (see ContainerRules): the spot's loot
-- table is rolled on the server when a player finishes a hold-to-search, so containers move
-- loot behind a search instead of adding any (the economy sim is unchanged).
--   searchSeconds  hold time of the "Search" prompt
--   sound          optional opening sound key; unknown or unuploaded entries are silent
--   small          true when the prop is short enough to sit on a counter or shelf
--   parts          a PropBuilder spec; origin on the floor under the centre, front faces -Z
--   open           how the opened look moves parts: each entry swings `parts` about `pivot`
--                  by `rot` degrees (and/or slides them by `move`)
--   promptHeight   studs above the floor where the prompt sits (front face)
-- Colours: "main" and "accent" come from `colors`; palette names come from PropBuilder.
-- Budget: MaxParts parts per container, no Neon, no transparency, no lights.
local ContainerTypes = {}

ContainerTypes.MaxParts = 7

local B, C = "Block", "Cylinder"

export type OpenMove = { parts: { string }, pivot: { number }, rot: { number }?, move: { number }? }
export type ContainerType = {
	genres: { string },
	-- OT-179 (loot_layers.md 1.1): general loot this container favours (item -> weight factor).
	-- It changes which item a roll gives, never how many rolls (LootLayers.compose).
	affinity: { [string]: number }?,
	name: string,
	searchSeconds: number,
	sound: string?,
	small: boolean,
	promptHeight: number,
	colors: { main: { number }, accent: { number } },
	parts: { any },
	open: { OpenMove },
}

local types: { [string]: ContainerType } = {
	drawer = {
		genres = { "all" },
		affinity = { cloth = 1.5, paper = 1.5, battery = 1.5 },
		sound = "container_open_wood",
		name = "Drawers",
		searchSeconds = 1.5,
		small = false,
		promptHeight = 1.8,
		colors = { main = { 112, 80, 54 }, accent = { 92, 64, 44 } },
		parts = {
			{
				name = "Body",
				shape = B,
				size = { 2.4, 2.3, 1.5 },
				pos = { 0, 1.15, 0 },
				color = "main",
				material = "Wood",
			},
			{
				name = "Top",
				shape = B,
				size = { 2.6, 0.16, 1.66 },
				pos = { 0, 2.38, 0 },
				color = "darkwood",
				material = "Wood",
			},
			{
				name = "DrawerTop",
				shape = B,
				size = { 2.1, 0.85, 0.12 },
				pos = { 0, 1.7, -0.78 },
				color = "accent",
				material = "Wood",
			},
			{
				name = "KnobTop",
				shape = B,
				size = { 0.34, 0.12, 0.12 },
				pos = { 0, 1.7, -0.9 },
				color = "metal",
				material = "Metal",
			},
			{
				name = "DrawerLow",
				shape = B,
				size = { 2.1, 0.85, 0.12 },
				pos = { 0, 0.68, -0.78 },
				color = "accent",
				material = "Wood",
			},
			{
				name = "KnobLow",
				shape = B,
				size = { 0.34, 0.12, 0.12 },
				pos = { 0, 0.68, -0.9 },
				color = "metal",
				material = "Metal",
			},
		},
		open = { { parts = { "DrawerTop", "KnobTop" }, pivot = { 0, 0, 0 }, move = { 0, 0, -0.9 } } },
	},
	cabinet = {
		genres = { "all" },
		affinity = { glass = 1.5, chemicals = 1.5, bandage = 1.5, medkit = 1.5 },
		sound = "container_open_wood",
		name = "Cabinet",
		searchSeconds = 2,
		small = false,
		promptHeight = 2.4,
		colors = { main = { 150, 140, 118 }, accent = { 120, 110, 92 } },
		parts = {
			{
				name = "Body",
				shape = B,
				size = { 3, 4.2, 1.5 },
				pos = { 0, 2.1, 0 },
				color = "main",
				material = "Wood",
			},
			{
				name = "Top",
				shape = B,
				size = { 3.2, 0.16, 1.66 },
				pos = { 0, 4.28, 0 },
				color = "darkwood",
				material = "Wood",
			},
			{
				name = "DoorL",
				shape = B,
				size = { 1.44, 3.9, 0.12 },
				pos = { -0.74, 2.1, -0.8 },
				color = "accent",
				material = "Wood",
			},
			{
				name = "DoorR",
				shape = B,
				size = { 1.44, 3.9, 0.12 },
				pos = { 0.74, 2.1, -0.8 },
				color = "accent",
				material = "Wood",
			},
			{
				name = "HandleL",
				shape = B,
				size = { 0.1, 0.5, 0.12 },
				pos = { -0.2, 2.2, -0.92 },
				color = "metal",
				material = "Metal",
			},
			{
				name = "HandleR",
				shape = B,
				size = { 0.1, 0.5, 0.12 },
				pos = { 0.2, 2.2, -0.92 },
				color = "metal",
				material = "Metal",
			},
		},
		open = {
			{ parts = { "DoorL", "HandleL" }, pivot = { -1.46, 0, -0.8 }, rot = { 0, 100, 0 } },
			{ parts = { "DoorR", "HandleR" }, pivot = { 1.46, 0, -0.8 }, rot = { 0, -100, 0 } },
		},
	},
	crate = {
		genres = { "all" },
		affinity = { lumber = 1.5, scrap_metal = 1.5, canned_food = 1.5 },
		sound = "container_open_wood",
		name = "Crate",
		searchSeconds = 2.5,
		small = false,
		promptHeight = 1.6,
		colors = { main = { 138, 104, 66 }, accent = { 98, 72, 46 } },
		parts = {
			{
				name = "Body",
				shape = B,
				size = { 2.4, 2, 2.4 },
				pos = { 0, 1, 0 },
				color = "main",
				material = "WoodPlanks",
			},
			{
				name = "BandL",
				shape = B,
				size = { 0.26, 2.04, 2.44 },
				pos = { -0.85, 1.02, 0 },
				color = "accent",
				material = "Wood",
			},
			{
				name = "BandR",
				shape = B,
				size = { 0.26, 2.04, 2.44 },
				pos = { 0.85, 1.02, 0 },
				color = "accent",
				material = "Wood",
			},
			{
				name = "Lid",
				shape = B,
				size = { 2.56, 0.24, 2.56 },
				pos = { 0, 2.12, 0 },
				color = "accent",
				material = "WoodPlanks",
			},
		},
		open = { { parts = { "Lid" }, pivot = { 0, 2.0, 1.28 }, rot = { 100, 0, 0 } } },
	},
	locker = {
		genres = { "horror", "western", "postapoc" },
		affinity = { cloth = 1.5, battery = 1.5, bandage = 1.5 },
		sound = "container_open_metal",
		name = "Locker",
		searchSeconds = 2.5,
		small = false,
		promptHeight = 3,
		colors = { main = { 82, 98, 104 }, accent = { 62, 74, 80 } },
		parts = {
			{
				name = "Body",
				shape = B,
				size = { 1.9, 6, 1.6 },
				pos = { 0, 3, 0 },
				color = "accent",
				material = "Metal",
			},
			{
				name = "Door",
				shape = B,
				size = { 1.74, 5.7, 0.1 },
				pos = { 0, 3, -0.85 },
				color = "main",
				material = "Metal",
			},
			{
				name = "Vents",
				shape = B,
				size = { 1.1, 0.5, 0.12 },
				pos = { 0, 5.2, -0.9 },
				color = "dark",
				material = "Metal",
			},
			{
				name = "Handle",
				shape = B,
				size = { 0.12, 0.5, 0.12 },
				pos = { 0.6, 3, -0.92 },
				color = "metal",
				material = "Metal",
			},
		},
		open = { { parts = { "Door", "Vents", "Handle" }, pivot = { -0.87, 0, -0.85 }, rot = { 0, 100, 0 } } },
	},
	toolbox = {
		genres = { "all" },
		affinity = { scrap_metal = 1.5, wire = 1.5, mech_parts = 1.5, duct_tape = 1.5 },
		sound = "container_open_metal",
		name = "Toolbox",
		searchSeconds = 1.5,
		small = true,
		promptHeight = 0.9,
		colors = { main = { 168, 42, 36 }, accent = { 140, 34, 30 } },
		parts = {
			{
				name = "Body",
				shape = B,
				size = { 1.8, 0.8, 0.9 },
				pos = { 0, 0.4, 0 },
				color = "main",
				material = "Metal",
			},
			{
				name = "Lid",
				shape = B,
				size = { 1.86, 0.2, 0.96 },
				pos = { 0, 0.9, 0 },
				color = "accent",
				material = "Metal",
			},
			{
				name = "Handle",
				shape = B,
				size = { 1.0, 0.12, 0.14 },
				pos = { 0, 1.18, 0 },
				color = "dark",
				material = "Metal",
			},
			{
				name = "Latch",
				shape = B,
				size = { 0.24, 0.2, 0.06 },
				pos = { 0, 0.78, -0.48 },
				color = "metal",
				material = "Metal",
			},
		},
		open = { { parts = { "Lid", "Handle" }, pivot = { 0, 0.8, 0.48 }, rot = { 100, 0, 0 } } },
	},
	fridge = {
		genres = { "horror", "postapoc", "cartoon" },
		affinity = { canned_food = 1.5, plastic = 1.5 },
		sound = "container_open_metal",
		name = "Fridge",
		searchSeconds = 2,
		small = false,
		promptHeight = 2.6,
		colors = { main = { 214, 210, 198 }, accent = { 190, 186, 174 } },
		parts = {
			{
				name = "Body",
				shape = B,
				size = { 2.6, 5.6, 2.3 },
				pos = { 0, 2.8, 0 },
				color = "main",
				material = "Metal",
			},
			{
				name = "Freezer",
				shape = B,
				size = { 2.5, 1.6, 0.12 },
				pos = { 0, 4.7, -1.2 },
				color = "accent",
				material = "Metal",
			},
			{
				name = "Door",
				shape = B,
				size = { 2.5, 3.6, 0.12 },
				pos = { 0, 1.95, -1.2 },
				color = "accent",
				material = "Metal",
			},
			{
				name = "Handle",
				shape = B,
				size = { 0.12, 1.2, 0.15 },
				pos = { 1.0, 2.7, -1.33 },
				color = "steel",
				material = "Metal",
			},
			{ name = "Kick", shape = B, size = { 2.5, 0.12, 0.1 }, pos = { 0, 0.06, -1.18 }, color = "dark" },
		},
		open = { { parts = { "Door", "Handle" }, pivot = { 1.25, 0, -1.2 }, rot = { 0, -100, 0 } } },
	},
	safe = {
		genres = { "all" },
		affinity = { old_coin = 1.5, gold_watch = 1.5, gemstone = 1.5, precious_metal = 1.5 },
		sound = "container_safe_unlock",
		name = "Safe",
		searchSeconds = 4,
		small = true,
		promptHeight = 1.4,
		colors = { main = { 58, 62, 66 }, accent = { 44, 46, 50 } },
		parts = {
			{
				name = "Body",
				shape = B,
				size = { 2, 2.2, 2 },
				pos = { 0, 1.1, 0 },
				color = "main",
				material = "DiamondPlate",
			},
			{
				name = "Door",
				shape = B,
				size = { 1.7, 1.9, 0.15 },
				pos = { 0, 1.1, -1.06 },
				color = "accent",
				material = "Metal",
			},
			{
				name = "Dial",
				shape = C,
				size = { 0.12, 0.5, 0.5 },
				pos = { 0.3, 1.3, -1.18 },
				rot = { 0, 90, 0 },
				color = "metal",
				material = "Metal",
			},
			{
				name = "Handle",
				shape = B,
				size = { 0.5, 0.12, 0.12 },
				pos = { -0.3, 1.0, -1.18 },
				color = "gold",
				material = "Metal",
			},
		},
		open = { { parts = { "Door", "Dial", "Handle" }, pivot = { -0.85, 0, -1.06 }, rot = { 0, 100, 0 } } },
	},
	cash_box = {
		genres = { "horror", "western", "postapoc", "cartoon" },
		sound = "container_open_metal",
		name = "Cash Box",
		searchSeconds = 2,
		small = true,
		promptHeight = 0.6,
		colors = { main = { 62, 92, 70 }, accent = { 48, 72, 54 } },
		parts = {
			{
				name = "Body",
				shape = B,
				size = { 1.4, 0.55, 1.0 },
				pos = { 0, 0.275, 0 },
				color = "main",
				material = "Metal",
			},
			{
				name = "Lid",
				shape = B,
				size = { 1.46, 0.15, 1.06 },
				pos = { 0, 0.625, 0 },
				color = "accent",
				material = "Metal",
			},
			{
				name = "Lock",
				shape = B,
				size = { 0.26, 0.2, 0.08 },
				pos = { 0, 0.45, -0.53 },
				color = "gold",
				material = "Metal",
			},
		},
		open = { { parts = { "Lid" }, pivot = { 0, 0.55, 0.53 }, rot = { 100, 0, 0 } } },
	},
	reliquary_chest = {
		genres = { "fantasy" },
		sound = nil,
		name = "Reliquary Chest",
		searchSeconds = 3,
		small = false,
		promptHeight = 1.7,
		colors = { main = { 96, 66, 42 }, accent = { 186, 152, 68 } },
		parts = {
			{
				name = "Body",
				shape = B,
				size = { 2.5, 1.8, 1.8 },
				pos = { 0, 0.9, 0 },
				color = "main",
				material = "WoodPlanks",
			},
			{
				name = "Lid",
				shape = B,
				size = { 2.62, 0.3, 1.92 },
				pos = { 0, 1.95, 0 },
				color = "main",
				material = "WoodPlanks",
			},
			{
				name = "TrimL",
				shape = B,
				size = { 0.22, 2.08, 1.96 },
				pos = { -0.95, 1.04, 0 },
				color = "accent",
				material = "Metal",
			},
			{
				name = "TrimR",
				shape = B,
				size = { 0.22, 2.08, 1.96 },
				pos = { 0.95, 1.04, 0 },
				color = "accent",
				material = "Metal",
			},
			{
				name = "Clasp",
				shape = B,
				size = { 0.34, 0.36, 0.1 },
				pos = { 0, 1.72, -0.97 },
				color = "gold",
				material = "Metal",
			},
		},
		open = {
			{ parts = { "Lid", "TrimL", "TrimR" }, pivot = { 0, 1.8, 0.96 }, rot = { 100, 0, 0 } },
		},
	},
}

ContainerTypes.Types = types

-- Type ids in a stable order (analytics enum, tests, docs).
function ContainerTypes.ids(): { string }
	local ids = {}
	for id in types do
		table.insert(ids, id)
	end
	table.sort(ids)
	return ids
end

function ContainerTypes.get(id: any): ContainerType?
	return if type(id) == "string" then types[id] else nil
end

return ContainerTypes
