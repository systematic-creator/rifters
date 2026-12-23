--!strict
-- Image ids of the uploaded art/item-icons PNGs (Open Cloud Image assets owned by systemic_creator).
-- Source filenames stay in `files`. Omit an id (or leave it unset) to keep the initials fallback.
-- See art/item-icons/README.md. Never invent an id.
local icons: { [string]: number } = {
	scrap_metal = 116550904458017,
	cloth = 106764397978964,
	canned_food = 91192591869823,
	battery = 118539749113440,
	bandage = 120519823703902,
	electronics = 71923710248017,
	old_coin = 73895846380411,
	medkit = 125054174097833,
	gold_watch = 134382405544116,
	data_drive = 111679698167208,
	gemstone = 105803572977465,
	strange_idol = 109795307533243,
	duct_tape = 102410849306311,
	gold_bar = 75426989410551,
	cassette_tape = 87168497471245,
	carnival_token = 90362654741058,
	porcelain_doll = 132182565689227,
	polaroid_photo = 137204458938692,
	antique_locket = 94697898788081,
	music_box = 131515135912193,
	cracked_mask = 108682358878363,
	cursed_film_reel = 101139945750464,
	carnival_ticket_stub = 87472198574593,
	faded_playbill = 91727040893919,
	porcelain_fragment = 80808453732440,
	unmarked_vhs_tape = 120901804198830,
	cursed_charm = 132377353863573,
	mourning_mirror = 72928886027955,
	midnight_grandfather_clock = 85438556248973,
	weathered_horseshoe = 129104780289695,
	saloon_token = 110196169866425,
	prospector_pan = 110969298835843,
	trail_badge = 80238480804490,
	mine_lantern = 93047089138732,
	engraved_spurs = 76209971555507,
	railroad_pocket_watch = 133439946272909,
	sealed_assay_ledger = 97554069511135,
	crowbar = 117274656646258,
	nail_bat = 122840630021045,
	machete = 80549583632901,
	fire_axe = 129482985658081,
	ritual_dagger = 90744134591898,
	vigil_tonic = 100918527446847,
	moonwell_draught = 126510303909138,
	nano_patch = 119486363852006,
	zip_soda = 103186659881287,
	road_rations = 85098146241575,
	trail_canteen = 103708817400247,
	pocket_cell = 75307830332507,
	sexton_spade = 105121753753633,
	oath_blade = 122184779291191,
	arc_cutter = 71143969587589,
	squeak_mallet = 131336966951045,
	road_hook = 78539819170543,
	prospectors_pick = 136712309309303,
	neon_baton = 131271745876501,
	bramble_knot = 104273304371660,
	wisp_glass = 128529245632966,
	gnawed_button = 128898818915215,
	coyote_charm = 122641036161040,
	fuel_can = 119461700410290,
	spare_tyre = 100562983538667,
	tin_can = 132850731720630,
	shortwave_radio = 135916305312029,
	scrap_toolkit = 75117769484367,
	ritual_tallow_candle = 126696018562469,
	silver_herald_token = 79307155364262,
	moonleaf_resin = 124676351964182,
	ward_scroll = 73169712982472,
	wayfarer_runestone = 135943571754278,
	oathsworn_crest_shield = 91118117209886,
	astral_grimoire = 123502371398171,
	gilded_relinquary_chalice = 74414432387368,
	sunforged_astrolabe = 139447551006257,
	sovereign_crown_relic = 97690796387130,
}

-- Source filenames are indexed separately so the existing uploaded ID lookup stays compatible.
local files: { [string]: string } = {
	scrap_metal = "scrap_metal.png",
	cloth = "cloth.png",
	canned_food = "canned_food.png",
	battery = "battery.png",
	bandage = "bandage.png",
	electronics = "electronics.png",
	old_coin = "old_coin.png",
	medkit = "medkit.png",
	gold_watch = "gold_watch.png",
	data_drive = "data_drive.png",
	gemstone = "gemstone.png",
	strange_idol = "strange_idol.png",
	duct_tape = "duct_tape.png",
	gold_bar = "gold_bar.png",
	cassette_tape = "cassette_tape.png",
	carnival_token = "carnival_token.png",
	porcelain_doll = "porcelain_doll.png",
	polaroid_photo = "polaroid_photo.png",
	antique_locket = "antique_locket.png",
	music_box = "music_box.png",
	cracked_mask = "cracked_mask.png",
	cursed_film_reel = "cursed_film_reel.png",
	carnival_ticket_stub = "carnival_ticket_stub.png",
	faded_playbill = "faded_playbill.png",
	porcelain_fragment = "porcelain_fragment.png",
	unmarked_vhs_tape = "unmarked_vhs_tape.png",
	cursed_charm = "cursed_charm.png",
	mourning_mirror = "mourning_mirror.png",
	midnight_grandfather_clock = "midnight_grandfather_clock.png",
	weathered_horseshoe = "weathered_horseshoe.png",
	saloon_token = "saloon_token.png",
	prospector_pan = "prospector_pan.png",
	trail_badge = "trail_badge.png",
	mine_lantern = "mine_lantern.png",
	engraved_spurs = "engraved_spurs.png",
	railroad_pocket_watch = "railroad_pocket_watch.png",
	sealed_assay_ledger = "sealed_assay_ledger.png",
	crowbar = "crowbar.png",
	nail_bat = "nail_bat.png",
	machete = "machete.png",
	fire_axe = "fire_axe.png",
	ritual_dagger = "ritual_dagger.png",
	vigil_tonic = "vigil_tonic.png",
	moonwell_draught = "moonwell_draught.png",
	nano_patch = "nano_patch.png",
	zip_soda = "zip_soda.png",
	road_rations = "road_rations.png",
	trail_canteen = "trail_canteen.png",
	pocket_cell = "pocket_cell.png",
	sexton_spade = "sexton_spade.png",
	oath_blade = "oath_blade.png",
	arc_cutter = "arc_cutter.png",
	squeak_mallet = "squeak_mallet.png",
	road_hook = "road_hook.png",
	prospectors_pick = "prospectors_pick.png",
	neon_baton = "neon_baton.png",
	bramble_knot = "bramble_knot.png",
	wisp_glass = "wisp_glass.png",
	gnawed_button = "gnawed_button.png",
	coyote_charm = "coyote_charm.png",
	fuel_can = "fuel_can.png",
	spare_tyre = "spare_tyre.png",
	tin_can = "tin_can.png",
	shortwave_radio = "shortwave_radio.png",
	scrap_toolkit = "scrap_toolkit.png",
	ritual_tallow_candle = "ritual_tallow_candle.png",
	silver_herald_token = "silver_herald_token.png",
	moonleaf_resin = "moonleaf_resin.png",
	ward_scroll = "ward_scroll.png",
	wayfarer_runestone = "wayfarer_runestone.png",
	oathsworn_crest_shield = "oathsworn_crest_shield.png",
	astral_grimoire = "astral_grimoire.png",
	gilded_relinquary_chalice = "gilded_relinquary_chalice.png",
	sunforged_astrolabe = "sunforged_astrolabe.png",
	sovereign_crown_relic = "sovereign_crown_relic.png",
}

local ItemIcons = { icons = icons, files = files }

-- rbxassetid for an item, or nil (the slot falls back to the initials).
function ItemIcons.imageFor(itemId: string): string?
	local id = icons[itemId]
	if type(id) ~= "number" or not (id > 0 and id < math.huge and id % 1 == 0) then
		return nil
	end
	return string.format("rbxassetid://%.0f", id)
end

-- One or two capital letters from an item name ("Gold Watch" -> "GW", "Cloth" -> "CL").
function ItemIcons.initials(name: string): string
	local words: { string } = {}
	for word in string.gmatch(name, "%a+") do
		table.insert(words, word)
	end
	if #words >= 2 then
		return string.upper(string.sub(words[1], 1, 1) .. string.sub(words[2], 1, 1))
	elseif #words == 1 then
		return string.upper(string.sub(words[1], 1, 2))
	end
	return "?"
end

return ItemIcons
