--!strict
-- CollectionService tags and attributes that make up the map contract.
-- See games/extract/places/maps/README.md.
return {
	Tags = {
		RaidSpawn = "EX_RaidSpawn", -- Part: where players appear
		LootSpawn = "EX_LootSpawn", -- Part: attribute LootTable (string, default "common_room")
		Extract = "EX_Extract", -- Part (zone): attributes ExtractName (string), ExtractSeconds (number, optional)
		KillerSpawn = "EX_KillerSpawn", -- Part: attributes Killer (archetype id), TerritoryRadius (number, optional)
		MobSpawn = "EX_MobSpawn", -- optional Mob, Radius and PackSize attributes
		PatrolPoint = "EX_PatrolPoint", -- Part: optional wander waypoints for killers (used inside a territory)
		Hazard = "EX_Hazard", -- Part (zone): attributes Damage (per second), HazardName
		Door = "EX_Door", -- Part: a hinged door; attribute HingeSide ("left" | "right", default "left")
		RegionEntry = "EX_RegionEntry", -- Part: where a squad enters a region; attribute Region (region id). Optional: a one-region map uses its EX_RaidSpawn
		RiftPoint = "EX_RiftPoint", -- Part (zone): a drop point that is also an exfil; attributes in RiftAttributes (OT-200)
	},
	-- EX_RiftPoint attributes (docs/rift_points.md section 3.2): RiftId and RiftName match the
	-- manifest's regions[i].rifts entry; ExtractSeconds is optional, 6-12 (default Config.DefaultExtractSeconds).
	RiftAttributes = {
		RiftId = "RiftId",
		RiftName = "RiftName",
		ExtractSeconds = "ExtractSeconds",
	},
	-- OT-140 capture contracts (docs/quests.md section 2.2), read by the server only. These are
	-- Attachments on the map's ground part, not Parts (no extra parts, so the map budgets do not
	-- move), so they are kept apart from Tags, whose markers are all Parts.
	QuestTags = {
		Zone = "EX_QuestZone", -- Attachment: attributes ZoneId (lower_snake_case), Radius (6 to 14); 0-3 a map
		Item = "EX_QuestItem", -- Attachment: where the raid's one quest item spawns; 0 or 1 a map
	},
	MinCounts = {
		EX_RaidSpawn = 1,
		EX_LootSpawn = 4,
		EX_Extract = 1,
	},
}
