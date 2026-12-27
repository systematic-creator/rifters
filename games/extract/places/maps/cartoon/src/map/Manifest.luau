--!strict
-- Wacky World (cartoon Realm). Region 1 is Sprinkle Square (OT-321, Part 1 of the
-- OT-145 split): a pastel town square ground plan with reserved landmark plots.
-- Part 2 builds the landmarks on those plots. The first region's id is the map id.
-- Note: ManifestSchema.Themes has no "cartoon" entry (theme is the legacy field), so
-- theme is "other" here while the region genre is "cartoon", as in the genre list.
return {
	id = "cartoon",
	name = "Wacky World",
	theme = "other",
	description = "A bright pastel square in the Wacky World Realm, with toy stalls and strange quiet corners.",
	author = "Rifters",
	version = "0.1.0",
	size = { x = 400, z = 400 },
	playerCap = 4,
	regions = {
		{
			id = "cartoon",
			name = "Sprinkle Square",
			genre = "cartoon",
			origin = { 0, 0, 0 },
			size = { 400, 400 },
			neighbors = {},
			unlock = { kind = "open" },
			tier = 1,
			levelBand = { 1, 8 },
			rifts = {
				{
					id = "cartoon_sprinkle_gate",
					name = "Sprinkle Gate",
					blurb = "The pastel arch in the south-west.",
					default = true,
				},
				{
					id = "cartoon_mushroom_gate",
					name = "Mushroom Gate",
					blurb = "Past the giant mushrooms, north-east.",
				},
			} :: { { id: string, name: string, blurb: string?, default: boolean? } },
		},
	} :: { any },
	raidSeconds = 660,
	extractSeconds = 10,
	lighting = "daylight",
	ambience = { "cartoon_xylophone_bed" },
	defaultLootTable = "cartoon_room",
	mobs = {
		cap = 8,
		raidTotalCap = 24,
		respawnSeconds = { 80, 130 },
		spawns = {
			{ mob = "jelly_heckler", weight = 3 },
			{ mob = "clockwork_chick", weight = 3 },
		},
	},
	containers = {
		{ type = "crate", at = { -60, -60 } },
		{ type = "crate", at = { 60, 100 } },
		{ type = "drawer", at = { -170, -40 } },
		{ type = "toolbox", at = { 170, 60 } },
		{ type = "cabinet", at = { 20, -170 } },
	} :: { { type: string, at: { number }, yaw: number? } },
	killers = {
		{ archetype = "windup_mayor", count = 1 },
		{ archetype = "jack_in_the_box", count = 1 },
	},
}
