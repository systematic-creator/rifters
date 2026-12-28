--!strict
-- Registered maps (one gateway each in the hub). The lead agent adds an entry when a
-- map is merged. Fields must match the map's manifest (tests check this).
-- OT-141 (docs/maps_genres.md section 2): `genre` is one of the five map genres (ManifestSchema.Genres;
-- `theme` stays for old content); `regions` lists the map's region ids, the first being the
-- default region (the map id), and must match the manifest's `regions` (a map without them has
-- one region, its id); optional `legacyIds` lists retired map ids that resolve to this map.
-- OT-191 (docs/enemy_levels.md section 2): `tier` is the map's entry tier, the lowest tier among
-- its open regions (ManifestSchema.entryTier; 1 when the manifest sets none).
-- OT-200 (docs/rift_points.md section 3.1): optional `rifts` mirrors each region's rift points
-- for the hub's Drop Select, keyed by region id: { [regionId] = { { id, name }, ... } } in the
-- manifest's order. When both sides have them they must match the manifest (tests check this).
-- The existing maps get theirs in OT-208 to OT-210. `default = true` marks the region's
-- default rift, as in the manifest, so Drop Select opens on the same rift the map server
-- would choose.
export type RiftInfo = { id: string, name: string, default: boolean? }
export type Entry = {
	id: string,
	name: string,
	theme: string,
	genre: string,
	playerCap: number,
	regions: { string },
	legacyIds: { string }?,
	tier: number?, -- OT-191: entry tier
	rifts: { [string]: { RiftInfo } }?,
	[string]: any,
}

local list: { Entry } = {
	{
		id = "slasher_town",
		-- OT-142 Part 3 (D119): the merged horror map is Lantern's Rest. Display name only;
		-- the internal id stays slasher_town.
		name = "Lantern's Rest",
		theme = "horror",
		genre = "horror",
		playerCap = 4,
		tier = 1,
		-- OT-334: Forest Cabin is region 2 of the joined map.
		regions = { "slasher_town", "forest_cabin" },
		-- The retired standalone Forest Cabin map id resolves to the joined map.
		legacyIds = { "forest_cabin" },
		-- OT-208 / OT-209: the rift mirror for Drop Select (ids and names, in the manifest's order)
		rifts = {
			slasher_town = {
				{ id = "elm_bus_stop", name = "Elm Street Bus Stop", default = true },
				{ id = "cornfield_road", name = "Cornfield Road" },
				{ id = "carnival_lane", name = "Carnival Lane" },
			},
			forest_cabin = {
				{ id = "forest_cabin_southwest_trail", name = "Southwest Trail", default = true },
				{ id = "forest_cabin_northwest_clearing", name = "North-West Clearing" },
			},
		},
	},
	{
		id = "dust_creek",
		name = "Rust Lands",
		theme = "adventure",
		genre = "western",
		playerCap = 4,
		tier = 1,
		regions = { "dust_creek", "rust_junction" },
		-- OT-210: the rift mirror for Drop Select (ids and names, in the manifest's order)
		rifts = {
			dust_creek = {
				{ id = "west_ridge", name = "West Ridge" },
				{ id = "sheriff_yard", name = "Sheriff Yard" },
				{ id = "south_track", name = "South Track", default = true },
				{ id = "rail_siding", name = "Rail Siding" },
			},
			rust_junction = {
				{ id = "rust_junction_interchange", name = "Interchange Ramp", default = true },
				{ id = "rust_junction_scrapyard", name = "Scrapyard Gate" },
				{ id = "rust_junction_convoy", name = "Convoy Halt" },
			},
		},
	},
}

return list
