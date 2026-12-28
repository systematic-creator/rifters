--!strict

return function(ctx: any)
	local factionIds = { "cartoon", "cyberpunk", "fantasy", "horror", "postapoc", "scifi", "western" }
	local factions = {}
	for _, factionId in factionIds do
		factions[factionId] = ctx.loadModule(ctx.SHARED .. "Factions/" .. factionId .. ".luau")
	end

	local function rewardItemsText(rewards: any): string
		if type(rewards) ~= "table" or type(rewards.items) ~= "table" then
			return ""
		end
		local keys = {}
		for key in rewards.items do
			table.insert(keys, tostring(key))
		end
		table.sort(keys)
		local parts = {}
		for _, key in keys do
			table.insert(parts, key .. "=" .. tostring(rewards.items[key]))
		end
		return table.concat(parts, ",")
	end

	local function questFingerprint(faction: any): string
		local rows = {}
		for _, quest in faction.quests do
			local items = if quest.items then table.concat(quest.items, ",") else ""
			local maps = if quest.maps then table.concat(quest.maps, ",") else ""
			local rewards = quest.rewards or {}
			table.insert(
				rows,
				table.concat({
					tostring(quest.id),
					tostring(quest.rotation),
					tostring(quest.kind),
					tostring(quest.count),
					items,
					maps,
					tostring(rewards.coins or ""),
					tostring(rewards.cp or ""),
					rewardItemsText(rewards),
				}, "|")
			)
		end
		return table.concat(rows, ";")
	end

	ctx.test("Faction quest texts use current boss wording", function()
		for _, factionId in factionIds do
			local faction = factions[factionId]
			ctx.check(faction ~= nil, "Missing faction: " .. factionId)
			for _, quest in faction.quests do
				ctx.check(
					not string.find(string.lower(quest.text), "killer", 1, true),
					"Outdated boss wording: " .. quest.text
				)
			end
		end
	end)

	ctx.test("Faction quest ids and objectives are unchanged", function()
		local expected: { [string]: string } = {
			cartoon = "pockets_full_of_prizes|daily|extract_items|5|carnival_token,carnival_ticket_stub||95|30|;costume_department|daily|deliver_items|6|cloth||85|28|;breakable_cast|daily|extract_items|2|porcelain_doll,porcelain_fragment||100|28|;exit_stage_left|daily|drive_off|1|||150|40|;box_office_week|weekly|extract_items|20|carnival_token,carnival_ticket_stub||450|155|;saturday_matinee|weekly|drive_off|3|||680|200|;picture_wrap|weekly|deliver_items|6|polaroid_photo,faded_playbill||420|155|",
			cyberpunk = "cold_storage|daily|extract_items|1|data_drive||135|35|;bench_stock|daily|deliver_items|3|electronics||125|34|;pocket_chrome|daily|extract_items|2|electronics,gold_watch||110|28|;clear_the_signal|daily|drive_off|1|||150|40|;dead_letter_cache|weekly|extract_items|4|data_drive,gemstone||620|180|;offline_archive|weekly|deliver_items|2|data_drive||530|165|;night_relay|weekly|drive_off|3|||680|215|",
			fantasy = "relic_hunt|daily|extract_items|1|gemstone,strange_idol||130|35|;old_coin_tribute|daily|deliver_items|5|old_coin||100|35|;monster_slayer|daily|drive_off|1|||150|40|;gilded_haul|daily|extract_items|2|gold_bar,gold_watch||120|30|;oathbound_raid|daily|survive_raids|1|||90|25|;tribute_of_kings|weekly|deliver_items|2|gemstone,gold_bar,strange_idol||600|250|;week_of_monsters|weekly|drive_off|3|||700|200|medkit=1;relic_keeper|weekly|extract_items|3|gemstone,strange_idol,gold_bar,gold_watch||450|160|",
			horror = "lost_footage|daily|extract_items|2|cassette_tape,unmarked_vhs_tape||120|30|;porcelain_pieces|daily|extract_items|4|porcelain_fragment,porcelain_doll||100|30|;night_shift|daily|survive_raids|1|||90|25|;lights_out|daily|drive_off|1|||150|40|;carnival_leftovers|daily|deliver_items|5|carnival_token,carnival_ticket_stub||60|35|battery=2;posted_bills|daily|extract_items|3|faded_playbill,polaroid_photo||110|30|;town_regular|weekly|survive_raids|5||slasher_town|600|150|;stand_your_ground|weekly|drive_off|3|||700|200|medkit=1;the_curator|weekly|deliver_items|1|cursed_film_reel,mourning_mirror,midnight_grandfather_clock||500|300|;keepsakes|weekly|extract_items|3|antique_locket,music_box,cursed_charm||450|160|;last_order|daily|extract_items|3|canned_food||95|26|;back_of_house|daily|extract_items|3|cloth,bandage||90|24|;wind_up_delivery|daily|deliver_items|1|music_box||150|40|;prize_counter|daily|extract_items|7|carnival_token,carnival_ticket_stub||125|34|;night_of_the_masks|weekly|drive_off|4|||700|220|;through_the_funhouse|weekly|extract_items|2|cursed_charm,antique_locket||440|160|;the_quiet_relic|weekly|deliver_items|1|mourning_mirror||520|235|",
			postapoc = "scrap_run|daily|extract_items|4|scrap_metal||95|25|;patch_the_tarps|daily|deliver_items|4|duct_tape,cloth||80|30|;pantry_run|daily|extract_items|3|canned_food||86|25|;clear_the_road|daily|drive_off|1|||145|40|;wagonload|weekly|extract_items|12|scrap_metal,electronics||530|175|;spare_circuits|weekly|deliver_items|6|electronics||490|165|;keep_the_route_open|weekly|drive_off|3|||650|200|",
			scifi = "salvage_run|daily|extract_items|3|electronics||110|30|;scrap_quota|daily|extract_items|8|scrap_metal||80|25|;power_couplings|daily|deliver_items|3|electronics||110|30|;hull_patch|daily|deliver_items|3|duct_tape||70|30|;hostile_contact|daily|drive_off|1|||140|40|;dock_shift|daily|survive_raids|1|||90|25|;black_box|weekly|deliver_items|1|data_drive||500|250|;deep_salvage|weekly|extract_items|10|electronics||550|180|;station_security|weekly|drive_off|3|||650|200|battery=3;long_haul|weekly|survive_raids|4|||600|160|",
			western = "trail_rations|daily|extract_items|3|canned_food||85|25|;old_toll|daily|deliver_items|2|old_coin||75|28|;timepiece_roundup|daily|extract_items|1|gold_watch||130|34|;deputys_notice|daily|drive_off|1|||150|40|;paydirt|weekly|extract_items|3|gold_bar,gold_watch||580|175|;assay_office|weekly|deliver_items|1|gold_bar||620|185|;keep_the_trail_clear|weekly|drive_off|3|||690|210|",
		}
		for _, factionId in factionIds do
			ctx.eq(questFingerprint(factions[factionId]), expected[factionId])
		end
	end)
end
