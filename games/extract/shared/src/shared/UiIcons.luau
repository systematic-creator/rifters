--!strict
-- Image ids of the uploaded art/ui-icons PNGs (Open Cloud Image assets owned by systemic_creator).
-- Set an id to nil to fall back to the text title. See art/ui-icons/README.md.
type Icon = { file: string, id: number? }

local icons: { [string]: Icon } = {
	tab_stash = { file = "tab_stash.png", id = 97435027691243 },
	tab_trader = { file = "tab_trader.png", id = 138920378958730 },
	tab_shop = { file = "tab_shop.png", id = 116814096183042 },
	tab_factions = { file = "tab_factions.png", id = 71015585158414 },
	settings = { file = "settings.png", id = 92375492848000 },
	close = { file = "close.png", id = 114848032986835 },
	back = { file = "back.png", id = 88518997699115 },
	coin = { file = "coin.png", id = 111267597474472 },
	level = { file = "level.png", id = 89159307948284 },
	weight = { file = "weight.png", id = 140419569136419 },
	slots = { file = "slots.png", id = 118129265924522 },
	battery = { file = "battery.png", id = 96986528063200 },
	stamina = { file = "stamina.png", id = 104805415118536 },
	squad = { file = "squad.png", id = 118906548422808 },
	leave = { file = "leave.png", id = 127844404051160 },
	deploy = { file = "deploy.png", id = 103807372348306 },
	extract = { file = "extract.png", id = 107594985413370 },
	timer = { file = "timer.png", id = 103722202170972 },
	hunted = { file = "hunted.png", id = 108163598532407 },
	toggle_on = { file = "toggle_on.png", id = 70512638999875 },
	toggle_off = { file = "toggle_off.png", id = 71704063265898 },
	pack = { file = "pack.png", id = 85485232882780 },
	unpack = { file = "unpack.png", id = 90911131247406 },
	sell = { file = "sell.png", id = 122519182966562 },
	buy = { file = "buy.png", id = 71552123525902 },
	cp = { file = "cp.png", id = 122629573099105 },
}

local UiIcons = { icons = icons }

function UiIcons.imageFor(name: string): string?
	local entry = icons[name]
	local id = if entry then entry.id else nil
	if type(id) ~= "number" or not (id > 0 and id < math.huge and id % 1 == 0) then
		return nil
	end
	return string.format("rbxassetid://%.0f", id)
end

return UiIcons
