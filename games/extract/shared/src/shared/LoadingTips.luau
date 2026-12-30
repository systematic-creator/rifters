--!strict
type Tip = { text: string, place: string? }
type Card = { name: string, description: string }

local tips: { Tip } = {
	{ text = "A clear route out is worth more than one more loot pile." },
	{ text = "Keep a little pack space free for something worth extracting." },
	{ text = "Check your health before committing to another room." },
	{ text = "You can change HUD size in Settings." },
	{ text = "The flashlight is useful; a spare battery buys you more time with it." },
	{ text = "Take note of doors and corners on the way in. They can help on the way out." },
	{ text = "Stash anything you don't want to risk before you deploy.", place = "hub" },
	{ text = "Old Vesper has a starter kit if you're new to the hub.", place = "hub" },
	{ text = "Walk through a gateway to pick a map and join a squad.", place = "hub" },
	{ text = "Check the faction booths for contracts and gear.", place = "hub" },
	{ text = "Deliver quests take items from your stash.", place = "hub" },
	{ text = "You can restart the tutorial from Settings.", place = "hub" },
	{ text = "Budget time to reach an exit and finish its countdown.", place = "raid" },
	{ text = "Look for another way around a hazard instead of crossing it.", place = "raid" },
	{ text = "Use walls and corners to get out of the boss's view.", place = "raid" },
	{ text = "Save some stamina for the way back.", place = "raid" },
	{ text = "Hold the pickup prompt until it fills before moving away.", place = "raid" },
	{ text = "Sprint when you need distance. A quieter approach can save you a chase.", place = "raid" },
	{ text = "Use a bandage when you have a moment out of danger.", place = "raid" },
	{ text = "Only what you carry out of a raid reaches your stash.", place = "raid" },
	{ text = "Check the shed as well as the cabin before you head back into the trees.", place = "forest_cabin" },
	{ text = "The trees break up sight lines, so note your way back through them.", place = "forest_cabin" },
	{ text = "Main Street connects several shops, but it's exposed between buildings.", place = "slasher_town" },
	{ text = "The toy shop and carnival have different threats. Listen on approach.", place = "slasher_town" },
	{ text = "The Stagecoach is central, but its countdown is the longest.", place = "dust_creek" },
	{ text = "Use the dry trail around the mine to avoid the runoff.", place = "dust_creek" },
	{ text = "Switch off your flashlight near the Shade if you can still see the path.", place = "dust_creek" },
}

-- Map manifests are server-only. These mirrors include unpublished maps for Studio;
-- tests keep both name and description aligned with the matching manifest.
local mapCards: { [string]: Card } = {
	forest_cabin = {
		name = "Forest Cabin",
		description = "A foggy pine forest around an abandoned cabin and shed. Something walks between the trees.",
	},
	slasher_town = {
		name = "Lantern's Rest", -- OT-142 Part 3 (D119)
		description = "A small town gone quiet after dark: a diner, a toy shop, a shut-down carnival and the corn. Someone in a pale mask is still here.",
	},
	dust_creek = {
		name = "Rust Lands",
		description = "Pick through an abandoned gold-rush town, then get out with what you can carry.",
	},
	-- OT-229: the Sundered Realm stub place (not registered in MapList until the lead registers it)
	sundered_realm = {
		name = "Sundered Realm",
		description = "The high citadel has fallen. An ancient ward still burns above the Crown Gate.",
	},
	-- OT-321: Wacky World (not registered in MapList until the lead registers it)
	cartoon = {
		name = "Wacky World",
		description = "A bright pastel square in the Wacky World Realm, with toy stalls and strange quiet corners.",
	},
}

local LoadingTips = { tips = tips, mapCards = mapCards }

function LoadingTips.pick(place: string, seed: number): string
	local eligible: { string } = {}
	for _, tip in tips do
		if
			tip.place == nil
			or tip.place == place
			or (tip.place == "raid" and place ~= "hub")
			or (place == "slasher_town" and tip.place == "forest_cabin")
		then
			table.insert(eligible, tip.text)
		end
	end
	local index = if seed > -math.huge and seed < math.huge then math.floor(seed) else 0
	return eligible[index % #eligible + 1]
end

return LoadingTips
