--!strict
-- Default loot tables, referenced by name from LootSpawn markers (attribute "LootTable").
-- Maps may override or add tables in their manifest (lootTableOverrides). Pure data.
-- Same shape as Weighted.LootTable.
type LootTable = {
	genres: { string },
	rolls: number?,
	entries: { { genres: { string }, item: string?, weight: number, min: number?, max: number? } },
	epic: { string }?,
	legendary: { string }?,
	lesser: { string }?,
	-- OT-288: the chance (0..1) that one roll of this table also drops a piece of equippable
	-- gear (GearSlots). Rolled by LootSpawner on the server, only while GearSlots.DropsLive.
	gear: number?,
}

local tables: { [string]: LootTable } = {
	common_room = {
		genres = { "all" },
		rolls = 1,
		entries = {
			{ genres = { "all" }, item = nil, weight = 25 },
			{ genres = { "western", "postapoc" }, item = "scrap_metal", weight = 25, min = 1, max = 3 },
			{ genres = { "all" }, item = "cloth", weight = 20, min = 1, max = 3 },
			{ genres = { "all" }, item = "canned_food", weight = 15 },
			{ genres = { "all" }, item = "battery", weight = 10 },
			{ genres = { "all" }, item = "bandage", weight = 10 },
			{ genres = { "all" }, item = "old_coin", weight = 5, min = 1, max = 4 },
			-- OT-176: base components (low weight, priced near the table's average find)
			{ genres = { "all" }, item = "plastic", weight = 2, min = 2, max = 3 },
			{ genres = { "all" }, item = "paper", weight = 2, min = 2, max = 3 },
			{ genres = { "all" }, item = "rubber", weight = 2, min = 2, max = 3 },
			{ genres = { "all" }, item = "glass", weight = 2, min = 2, max = 3 },
		},
	},
	storage = {
		genres = { "all" },
		gear = 0.03, -- OT-288 equippable gear drop chance
		rolls = 2,
		entries = {
			{ genres = { "all" }, item = nil, weight = 15 },
			{ genres = { "western", "postapoc" }, item = "scrap_metal", weight = 25, min = 2, max = 5 },
			{ genres = { "postapoc" }, item = "electronics", weight = 15 },
			{ genres = { "all" }, item = "battery", weight = 12, min = 1, max = 2 },
			{ genres = { "all" }, item = "medkit", weight = 5 },
			{ genres = { "all" }, item = "canned_food", weight = 15, min = 1, max = 2 },
			-- OT-176: base components (low weight, priced near the table's average find)
			{ genres = { "all" }, item = "lumber", weight = 3, min = 2, max = 4 },
			{ genres = { "all" }, item = "wire", weight = 3, min = 2, max = 3 },
			{ genres = { "all" }, item = "mech_parts", weight = 2, min = 1, max = 2 },
			{ genres = { "all" }, item = "chemicals", weight = 2, min = 1, max = 2 },
		},
	},
	valuables = {
		genres = { "all" },
		gear = 0.04, -- OT-288 equippable gear drop chance
		rolls = 1,
		entries = {
			{ genres = { "all" }, item = nil, weight = 20 },
			{ genres = { "all" }, item = "old_coin", weight = 30, min = 2, max = 6 },
			{ genres = { "horror", "western" }, item = "gold_watch", weight = 20 },
			{ genres = { "postapoc" }, item = "data_drive", weight = 15 },
			{ genres = { "all" }, item = "gemstone", weight = 4 },
			{ genres = { "horror", "fantasy" }, item = "strange_idol", weight = 1 },
			-- OT-176: base components (low weight, priced near the table's average find)
			{ genres = { "all" }, item = "precious_metal", weight = 2, min = 2, max = 3 },
		},
	},
	rare_cache = {
		genres = { "all" },
		gear = 0.08, -- OT-288 equippable gear drop chance
		rolls = 1,
		entries = {
			{ genres = { "horror", "western" }, item = "gold_watch", weight = 40 },
			{ genres = { "postapoc" }, item = "data_drive", weight = 35 },
			{ genres = { "all" }, item = "gemstone", weight = 20 },
			{ genres = { "horror", "fantasy" }, item = "strange_idol", weight = 5 },
		},
	},
	-- Weapons: findable melee weapons. Common spots should rarely use these.
	weapons = {
		genres = { "all" },
		gear = 0.06, -- OT-288 equippable gear drop chance
		rolls = 1,
		entries = {
			{ genres = { "all" }, item = nil, weight = 30 },
			{ genres = { "all" }, item = "crowbar", weight = 30 },
			{ genres = { "horror" }, item = "nail_bat", weight = 18 },
			{ genres = { "horror" }, item = "machete", weight = 14 },
			{ genres = { "horror" }, item = "fire_axe", weight = 7 },
			{ genres = { "horror" }, item = "ritual_dagger", weight = 1 },
		},
	},
	-- Horror-themed spots (any horror map may use these).
	horror_room = {
		genres = { "horror" },
		rolls = 1,
		entries = {
			{ genres = { "horror" }, item = nil, weight = 25 },
			{ genres = { "horror" }, item = "cassette_tape", weight = 20 },
			{ genres = { "horror" }, item = "duct_tape", weight = 15, min = 1, max = 2 },
			{ genres = { "horror" }, item = "polaroid_photo", weight = 14, min = 1, max = 3 },
			{ genres = { "horror" }, item = "carnival_ticket_stub", weight = 10, min = 1, max = 3 },
			{ genres = { "horror" }, item = "faded_playbill", weight = 8 },
			{ genres = { "horror" }, item = "porcelain_fragment", weight = 8, min = 1, max = 2 },
			{ genres = { "horror" }, item = "unmarked_vhs_tape", weight = 6 },
			{ genres = { "horror" }, item = "porcelain_doll", weight = 6 },
			{ genres = { "horror" }, item = "bandage", weight = 8 },
			{ genres = { "horror" }, item = "battery", weight = 8 },
			{ genres = { "horror" }, item = "cursed_charm", weight = 2 },
			{ genres = { "horror" }, item = "antique_locket", weight = 2 },
		},
	},
	horror_cache = {
		genres = { "horror" },
		rolls = 1,
		entries = {
			{ genres = { "horror" }, item = "antique_locket", weight = 25 },
			{ genres = { "horror" }, item = "cursed_charm", weight = 20 },
			{ genres = { "horror" }, item = "music_box", weight = 20 },
			{ genres = { "horror" }, item = "gold_bar", weight = 12 },
			{ genres = { "horror" }, item = "cracked_mask", weight = 12 },
			{ genres = { "horror" }, item = "mourning_mirror", weight = 7 },
			{ genres = { "horror" }, item = "cursed_film_reel", weight = 3 },
			{ genres = { "horror" }, item = "midnight_grandfather_clock", weight = 2 },
		},
	},
	-- Western-themed spots; maps opt in without changing older loot tables.
	western_room = {
		genres = { "western" },
		rolls = 1,
		entries = {
			{ genres = { "western" }, item = nil, weight = 20 },
			{ genres = { "western" }, item = "saloon_token", weight = 16, min = 1, max = 2 },
			{ genres = { "western" }, item = "weathered_horseshoe", weight = 12 },
			{ genres = { "western" }, item = "prospector_pan", weight = 11 },
			{ genres = { "western" }, item = "bandage", weight = 11 },
			{ genres = { "western" }, item = "battery", weight = 10 },
			{ genres = { "western" }, item = "old_coin", weight = 8, min = 1, max = 2 },
			{ genres = { "western" }, item = "trail_badge", weight = 7 },
			{ genres = { "western" }, item = "mine_lantern", weight = 5 },
			-- OT-176: base components (low weight, priced near the table's average find)
			{ genres = { "all" }, item = "leather", weight = 2, min = 1, max = 2 },
		},
	},
	western_cache = {
		genres = { "western" },
		rolls = 1,
		entries = {
			{ genres = { "western" }, item = "gold_watch", weight = 36 },
			{ genres = { "western" }, item = "engraved_spurs", weight = 26 },
			{ genres = { "western" }, item = "railroad_pocket_watch", weight = 21 },
			{ genres = { "western" }, item = "gold_bar", weight = 9 },
			{ genres = { "western" }, item = "sealed_assay_ledger", weight = 8 },
		},
	},
	-- Rust Lands opt-in tables (OT-157); no map rolls these until one opts in (OT-144).
	postapoc_room = {
		genres = { "postapoc" },
		rolls = 1,
		entries = {
			{ genres = { "postapoc" }, item = nil, weight = 20 },
			{ genres = { "postapoc" }, item = "tin_can", weight = 18, min = 1, max = 3 },
			{ genres = { "postapoc" }, item = "fuel_can", weight = 15 },
			{ genres = { "postapoc" }, item = "scrap_metal", weight = 14, min = 1, max = 2 },
			{ genres = { "postapoc" }, item = "spare_tyre", weight = 10 },
			{ genres = { "postapoc" }, item = "electronics", weight = 8 },
			{ genres = { "postapoc" }, item = "medkit", weight = 6 },
			{ genres = { "postapoc" }, item = "shortwave_radio", weight = 6 },
			{ genres = { "postapoc" }, item = "scrap_toolkit", weight = 3 },
		},
	},
	postapoc_cache = {
		genres = { "postapoc" },
		rolls = 1,
		entries = {
			{ genres = { "postapoc" }, item = "shortwave_radio", weight = 30 },
			{ genres = { "postapoc" }, item = "scrap_toolkit", weight = 26 },
			{ genres = { "postapoc" }, item = "data_drive", weight = 20 },
			{ genres = { "postapoc" }, item = "electronics", weight = 14, min = 1, max = 2 },
			{ genres = { "postapoc" }, item = "medkit", weight = 10 },
		},
	},
	-- Fantasy-themed opt-in tables (OT-174); existing maps do not roll these until they opt in.
	fantasy_room = {
		genres = { "fantasy" },
		rolls = 1,
		entries = {
			{ genres = { "fantasy" }, item = nil, weight = 20 },
			{ genres = { "fantasy" }, item = "ritual_tallow_candle", weight = 16, min = 1, max = 2 },
			{ genres = { "fantasy" }, item = "silver_herald_token", weight = 15, min = 1, max = 2 },
			{ genres = { "fantasy" }, item = "moonleaf_resin", weight = 12, min = 1, max = 2 },
			{ genres = { "fantasy" }, item = "bandage", weight = 10 },
			{ genres = { "fantasy" }, item = "battery", weight = 10 },
			{ genres = { "fantasy" }, item = "old_coin", weight = 8, min = 1, max = 2 },
			{ genres = { "fantasy" }, item = "ward_scroll", weight = 6 },
			{ genres = { "fantasy" }, item = "wayfarer_runestone", weight = 5 },
		},
	},
	fantasy_cache = {
		genres = { "fantasy" },
		rolls = 1,
		entries = {
			{ genres = { "fantasy" }, item = "ward_scroll", weight = 24 },
			{ genres = { "fantasy" }, item = "wayfarer_runestone", weight = 22 },
			{ genres = { "fantasy" }, item = "oathsworn_crest_shield", weight = 18 },
			{ genres = { "fantasy" }, item = "astral_grimoire", weight = 16 },
			{ genres = { "fantasy" }, item = "gilded_relinquary_chalice", weight = 9 },
			{ genres = { "fantasy" }, item = "sunforged_astrolabe", weight = 8 },
			{ genres = { "fantasy" }, item = "sovereign_crown_relic", weight = 3 },
		},
	},
	fantasy_reliquary = {
		genres = { "fantasy" },
		rolls = 1,
		entries = {
			{ genres = { "fantasy" }, item = "oathsworn_crest_shield", weight = 26 },
			{ genres = { "fantasy" }, item = "astral_grimoire", weight = 26 },
			{ genres = { "fantasy" }, item = "gilded_relinquary_chalice", weight = 18 },
			{ genres = { "fantasy" }, item = "sunforged_astrolabe", weight = 16 },
			{ genres = { "fantasy" }, item = "gold_bar", weight = 8 },
			{ genres = { "fantasy" }, item = "sovereign_crown_relic", weight = 6 },
		},
	},
	-- Wacky World opt-in tables (OT-182): no map rolls them until a cartoon map opts in.
	cartoon_room = {
		genres = { "cartoon" },
		rolls = 1,
		entries = {
			{ genres = { "cartoon" }, item = nil, weight = 20 },
			{ genres = { "cartoon" }, item = "rubber_duck", weight = 18, min = 1, max = 2 },
			{ genres = { "cartoon" }, item = "party_popper", weight = 16, min = 1, max = 3 },
			{ genres = { "cartoon" }, item = "carnival_token", weight = 12, min = 1, max = 2 },
			{ genres = { "cartoon" }, item = "bandage", weight = 10 },
			{ genres = { "cartoon" }, item = "battery", weight = 8 },
			{ genres = { "cartoon" }, item = "plastic", weight = 4 },
			{ genres = { "cartoon" }, item = "wind_up_key", weight = 5 },
			{ genres = { "cartoon" }, item = "patchwork_plush", weight = 4 },
			{ genres = { "cartoon" }, item = "coil_spring", weight = 3 },
		},
	},
	cartoon_cache = {
		genres = { "cartoon" },
		rolls = 1,
		entries = {
			{ genres = { "cartoon" }, item = "wind_up_key", weight = 24 },
			{ genres = { "cartoon" }, item = "patchwork_plush", weight = 22 },
			{ genres = { "cartoon" }, item = "coil_spring", weight = 18 },
			{ genres = { "cartoon" }, item = "golden_kazoo", weight = 16 },
			{ genres = { "cartoon" }, item = "ringmaster_figurine", weight = 12 },
			{ genres = { "cartoon" }, item = "gumball_machine", weight = 8 },
		},
	},
	killer_slasher_town = {
		genres = { "horror" },
		entries = {
			{ genres = { "horror" }, item = "cracked_mask", weight = 1 },
			{ genres = { "horror" }, item = "cursed_film_reel", weight = 1 },
			{ genres = { "horror" }, item = "cursed_charm", weight = 1 },
			-- OT-176: this genre's essence, a reference row at weight 0: finish loot rolls the lists
			-- below, and adding the essence there is OT-180's (with its economy check)
			{ genres = { "horror" }, item = "essence_lantern_ash", weight = 0 },
		},
		epic = { "cracked_mask", "mourning_mirror", "ritual_dagger", "gold_bar", "gemstone" },
		legendary = { "cursed_film_reel", "midnight_grandfather_clock", "strange_idol" },
		lesser = { "cursed_charm", "antique_locket", "music_box", "gold_watch" },
	},
	killer_forest_cabin = {
		genres = { "horror" },
		entries = {
			{ genres = { "horror" }, item = "cracked_mask", weight = 1 },
			{ genres = { "horror" }, item = "cursed_film_reel", weight = 1 },
			{ genres = { "horror" }, item = "cursed_charm", weight = 1 },
			-- OT-176: this genre's essence, a reference row at weight 0: finish loot rolls the lists
			-- below, and adding the essence there is OT-180's (with its economy check)
			{ genres = { "horror" }, item = "essence_lantern_ash", weight = 0 },
		},
		epic = { "cracked_mask", "mourning_mirror", "ritual_dagger", "gold_bar", "gemstone" },
		legendary = { "cursed_film_reel", "midnight_grandfather_clock", "strange_idol" },
		lesser = { "cursed_charm", "antique_locket", "music_box", "gold_watch" },
	},
	killer_dust_creek = {
		genres = { "western" },
		entries = {
			{ genres = { "western" }, item = "sealed_assay_ledger", weight = 1 },
			{ genres = { "western" }, item = "strange_idol", weight = 1 },
			{ genres = { "western" }, item = "engraved_spurs", weight = 1 },
			-- OT-176: this genre's essence, a reference row at weight 0: finish loot rolls the lists
			-- below, and adding the essence there is OT-180's (with its economy check)
			{ genres = { "western" }, item = "essence_brass", weight = 0 },
		},
		epic = { "sealed_assay_ledger", "gold_bar", "gemstone" },
		legendary = { "strange_idol" },
		lesser = { "engraved_spurs", "railroad_pocket_watch", "gold_watch" },
	},
	-- OT-176: the essences of genres whose killers have no table yet. No map uses these until
	-- that genre's killers ship (OT-180 gives each killer its own loot pool).
	killer_postapoc = {
		genres = { "postapoc" },
		entries = {
			{ genres = { "postapoc" }, item = "essence_cell", weight = 0 },
		},
	},
	killer_cartoon = {
		genres = { "cartoon" },
		entries = {
			{ genres = { "cartoon" }, item = "essence_putty", weight = 0 },
		},
	},
	killer_fantasy = {
		genres = { "fantasy" },
		entries = {
			{ genres = { "fantasy" }, item = "essence_rune_dust", weight = 0 },
		},
	},
}

return tables
