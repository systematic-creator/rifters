--!strict
-- UI strings (OT-030, docs/localization.md). Pure: no Roblox API.
-- Keys are dotted and grouped by screen ("settings.title"). Placeholders are `{name}`
-- (a plain identifier) and are filled by Strings.get(key, { name = ... }).
-- English is the source; `tools/strings_csv.luau` exports it as a Roblox Localization
-- Table CSV (docs/localization-en.csv). Only SettingsPanel uses this table so far; other
-- screens move here in a later task.

local Strings = {}

Strings.en = {
	-- Settings panel (client/SettingsPanel.luau)
	["settings.open"] = "⚙", -- gear button that opens the panel (an icon glyph)
	["settings.title"] = "Settings",
	["settings.subtitles"] = "Subtitles", -- OT-158: captions for key sounds
	["settings.colorblind_markers"] = "Colour-blind markers", -- OT-158: loot colours not green vs red
	["settings.popups"] = "Popups",
	["settings.popups_full"] = "Full",
	["settings.popups_reduced"] = "Reduced",
	["settings.popups_off"] = "Off",
	["settings.close"] = "X",
	["settings.decrease"] = "-",
	["settings.increase"] = "+",
	["settings.scale_value"] = "{name} {percent}%", -- e.g. "Buttons 100%"
	["settings.button_scale"] = "Buttons",
	["settings.hud_scale"] = "HUD",
	["settings.left_handed"] = "Left-handed",
	["settings.haptics"] = "Vibration",
	["settings.show_hints"] = "Button hints",
	["settings.brightness"] = "Brightness",
	["settings.brightness_value"] = "{name} {value}", -- e.g. "Brightness +0.3" (exposure stops)
	["settings.on"] = "On",
	["settings.off"] = "Off",
	["settings.restart_tutorial"] = "Restart tutorial",
	["hub.evolution.title"] = "The Convergence",
	["hub.evolution.close"] = "X",
	["hub.evolution.loading"] = "Loading Convergence...",
	["hub.evolution.objective"] = "Convergence · open objective",
	["hub.evolution.objective_done"] = "Convergence complete",
	["hub.evolution.none"] = "none",
	["hub.evolution.chapter_fronts"] = "Three Fronts: {progress}/{total}",
	["hub.evolution.chapter_hold"] = "Hold the Line: {progress}/{total}",
	["hub.evolution.chapter_tribute"] = "Tribute: {coins} Credits ({coinsHave}) and {items} rare items ({itemsHave})",
	["hub.evolution.start_reason"] = "Raise every open faction to the required stage first. Missing: {missing}",
	["hub.evolution.start"] = "Start Convergence",
	["hub.evolution.tribute"] = "Prepare tribute",
	["hub.evolution.tribute_confirm"] = "Give {coins} Credits and {items} rare items?",
	["hub.evolution.confirm"] = "Confirm tribute",
	["hub.evolution.cancel"] = "Cancel",
	["hub.evolution.ritual"] = "Ritual: {players} qualifying players present",
	["hub.evolution.complete"] = "Complete. The hub has evolved.",
	["hub.stage.title"] = "{name}",
	["hub.stage.level"] = "Stage {stage} of 5",
	["hub.stage.raised_by"] = "Raised by {name}",
	["hub.stage.soon"] = "OPENING SOON",
	-- Drop Select screen (client/DropSelect.luau, OT-206; docs/rift_points.md section 4)
	["drop.title"] = "Choose your drop: {map}",
	["drop.timer"] = "Dropping in {seconds}s",
	["drop.drop_in"] = "Drop in",
	["drop.leave"] = "Leave squad",
	["drop.waiting"] = "Waiting for {name} to choose",
	["drop.leader_fallback"] = "the leader",
	["drop.tag_default"] = "Default",
	["drop.tag_last"] = "Last drop",
	["drop.opens"] = "Locked · Opens {date}",
	["drop.opening_soon"] = "Locked · Opening soon",
	["drop.lock_icon"] = "🔒",
	["drop.no_rifts"] = "One drop point on this map",
	-- Rift points in the raid (client/RiftFx.luau, OT-207; docs/rift_points.md section 6)
	["rift.sealed"] = "Sealed",
	["rift.sealed_time"] = "Sealed {time}",
	["rift.open"] = "Open",
	["rift.closing"] = "Closing",
	["rift.field"] = "Exit",
	["rift.distance"] = "{studs} studs",
	-- Raid time of day on the raid loading screen (client/LoadingScreen.luau, OT-213)
	["time_of_day.dawn"] = "Dawn",
	["time_of_day.day"] = "Day",
	["time_of_day.dusk"] = "Dusk",
	["time_of_day.night"] = "Night",
}

-- Example values for strings with placeholders (the CSV's Example column).
Strings.examples = {
	["rift.sealed_time"] = { time = "0:42" },
	["rift.distance"] = { studs = 42 },
	["settings.scale_value"] = { name = "Buttons", percent = 100 },
	["settings.brightness_value"] = { name = "Brightness", value = "+0.3" },
	["drop.title"] = { map = "Dust Creek" },
	["drop.timer"] = { seconds = 14 },
	["drop.waiting"] = { name = "Alex" },
	["drop.opens"] = { date = "2027-01-15" },
}

-- Locales with a table here. Add one per language (docs/localization.md).
Strings.locales = { en = Strings.en } :: { [string]: { [string]: string } }
Strings.default = "en"

local current = Strings.default

-- The locale to use for a Roblox locale id (LocalizationService.RobloxLocaleId, e.g.
-- "en-us", "pt-br"): an exact table first, then the language part, then English.
function Strings.localeFor(robloxLocaleId: any): string
	if type(robloxLocaleId) ~= "string" then
		return Strings.default
	end
	local id = string.lower(robloxLocaleId)
	if Strings.locales[id] then
		return id
	end
	local lang = string.match(id, "^([a-z]+)")
	if lang and Strings.locales[lang] then
		return lang
	end
	return Strings.default
end

function Strings.setLocale(locale: string)
	current = if Strings.locales[locale] then locale else Strings.default
end

function Strings.locale(): string
	return current
end

-- Replaces each {name} with args[name]; a missing arg stays visible as {name}.
function Strings.format(text: string, args: { [string]: any }?): string
	if not args then
		return text
	end
	return (
		string.gsub(text, "{([%a_][%w_]*)}", function(name: string): string
			local v = (args :: { [string]: any })[name]
			if v == nil then
				return "{" .. name .. "}" -- keep it visible
			end
			return tostring(v)
		end)
	)
end

-- The string for `key` in `locale` (default: the current locale), falling back to English,
-- then to the key itself, with placeholders filled from `args`.
function Strings.get(key: string, args: { [string]: any }?, locale: string?): string
	local tbl = Strings.locales[locale or current]
	local text = (tbl and tbl[key]) or Strings.en[key] or key
	return Strings.format(text, args)
end

return Strings
